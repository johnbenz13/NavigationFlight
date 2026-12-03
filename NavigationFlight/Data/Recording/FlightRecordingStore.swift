import Foundation

nonisolated protocol FlightRecordingStore: Sendable {
    func create(_ seed: FlightRecordingSeed) async throws
    func appendEvent(
        _ event: RecordedFlightEvent,
        recordingID: UUID,
        synchronize: Bool
    ) async throws
    func commitRouteTransaction(_ transaction: FlightRouteTransaction) async throws
    func routeTransactionIsCommitted(_ transaction: FlightRouteTransaction) async throws -> Bool
    func commitCompletion(_ transaction: FlightCompletionTransaction) async throws
    func completionIsCommitted(_ transaction: FlightCompletionTransaction) async throws -> Bool
    func appendTrackBatch(_ batch: RecordedTrackBatch) async throws
    func synchronizeTrack(recordingID: UUID) async throws
    func updateRecoveryCheckpoint(recordingID: UUID, at timestamp: Date) async throws
    func packages() async -> [FlightRecordingPackageResult]
    func readSnapshot(id: UUID) async throws -> FlightRecordingReadSnapshot
    func close(id: UUID, closure: FlightRecordingClosure) async throws
    func remove(id: UUID) async throws
}

extension FlightRecordingStore {
    nonisolated static func validateContinuationTrack(_ batch: RecordedTrackBatch,
                                                     in snapshot: FlightRecordingReadSnapshot) throws {
        guard let correction = snapshot.events.reversed().compactMap({ event -> FlightCompletionRecord? in
            if case .flightCompletion(let record) = event.payload, record.action == .continueFlight { return record }
            return nil
        }).first else { return }
        let oldSegmentIDs = Set(snapshot.trackSegments.filter {
            $0.samples.contains { $0.observedAt < correction.confirmedAt }
        }.map(\.id))
        guard !oldSegmentIDs.contains(batch.segmentID),
              batch.samples.allSatisfy({ $0.observedAt >= correction.confirmedAt }) else {
            throw FlightRecordingStoreError.invalidEventSequence(id: batch.recordingID)
        }
    }

    nonisolated func commitCompletion(_ transaction: FlightCompletionTransaction) async throws {
        throw FlightRecordingStoreError.operationFailed(id: transaction.record.recordingID)
    }

    nonisolated func completionIsCommitted(_ transaction: FlightCompletionTransaction) async throws -> Bool {
        try transaction.isCommitted(in: await readSnapshot(id: transaction.record.recordingID))
    }

    nonisolated static func validateOrdinaryAppend(_ event: RecordedFlightEvent,
                                                 in snapshot: FlightRecordingReadSnapshot) throws {
        guard snapshot.recording.closure == nil else {
            throw FlightRecordingStoreError.recordingActive(id: snapshot.recording.id)
        }
        if case .flightCompletion = event.payload {
            throw FlightRecordingStoreError.invalidEventSequence(id: snapshot.recording.id)
        }
        guard case .reachUndone(let target) = event.payload else { return }
        let projection = try RouteBoundaryJournalProjection(recordingID: snapshot.recording.id,
            events: snapshot.events, schemaVersion: snapshot.recording.sourceSchemaVersion)
        // Boundary compensation must use the atomic route-write/schema-promotion seam.
        guard !projection.groups.values.contains(where: { $0.events.contains { $0.id == target } }) else {
            throw FlightRecordingStoreError.invalidEventSequence(id: snapshot.recording.id)
        }
    }

    nonisolated func commitRouteTransaction(_ transaction: FlightRouteTransaction) async throws {
        throw FlightRecordingStoreError.operationFailed(id: transaction.recordingID)
    }

    nonisolated func routeTransactionIsCommitted(_ transaction: FlightRouteTransaction) async throws -> Bool {
        let snapshot = try await readSnapshot(id: transaction.recordingID)
        return try transaction.isCommitted(in: snapshot.events)
    }
}

nonisolated struct FlightRouteTransaction: Sendable {
    let recordingID: UUID
    let expectedSequence: UInt64
    let events: [RecordedFlightEvent]

    var event: RecordedFlightEvent { events[0] }

    init(recordingID: UUID, expectedSequence: UInt64, events: [RecordedFlightEvent]) {
        self.recordingID = recordingID
        self.expectedSequence = expectedSequence
        self.events = events
    }

    init(recordingID: UUID, expectedSequence: UInt64, event: RecordedFlightEvent) {
        self.init(recordingID: recordingID, expectedSequence: expectedSequence, events: [event])
    }

    func validate() throws {
        let invalid = FlightRecordingStoreError.invalidEventSequence(id: recordingID)
        guard let first = events.first, let context = first.cockpitContext,
              Set(events.map(\.id)).count == events.count,
              events.enumerated().allSatisfy({ offset, event in
                  event.sequence >= expectedSequence && event.sequence - expectedSequence == UInt64(offset) &&
                      event.occurredAt == first.occurredAt && event.elapsed == first.elapsed &&
                      event.cockpitContext == context
              }) else { throw invalid }
        if case .routeAmendmentRejoined(let rejoin) = first.payload {
            let companions = RecordedFlightEventPayload.rejoinCompanions(rejoin)
            guard first.origin == .pilot, context.checklists[rejoin.replacementLegID] != nil,
                  events.count == companions.count + 1,
                  zip(events.dropFirst(), companions).allSatisfy({ $0.origin == $1.origin && $0.payload == $1.payload }),
                  !rejoin.startsRetainedLeg || rejoin.retainedLegID.flatMap({ context.checklists[$0] }) != nil else {
                throw invalid
            }
            return
        }
        if case .reachUndone = first.payload {
            guard events.count == 1, first.origin == .pilot else { throw invalid }
            return
        }
        let activationIndex: Int
        let immediate: Bool
        switch first.payload {
        case .pendingRouteAmendmentConfirmed(let amendment):
            guard amendment.id == first.id, context.flightID == amendment.flightID, first.origin == .pilot else {
                throw invalid
            }
            immediate = amendment.startsImmediately == true
            if !immediate {
                guard events.count == 1 else { throw invalid }
                return
            }
            activationIndex = 1
            guard events.indices.contains(activationIndex),
                  case .routeAmendmentActivated(let departure) = events[activationIndex].payload,
                  departure.amendmentID == amendment.id else { throw invalid }
        case .routeAmendmentActivated:
            activationIndex = 0
            immediate = false
        case .pendingRouteAmendmentReplaced(let previousID, let amendment):
            guard events.count == 1, amendment.id == first.id, amendment.flightID == context.flightID,
                  previousID != amendment.id, first.origin == .pilot, amendment.startsImmediately != true else { throw FlightRecordingStoreError.invalidEventSequence(id: recordingID) }
            return
        case .pendingRouteAmendmentCancelled(let id, let destination?, let reachID?):
            guard first.origin == .pilot, destination.amendmentID == id, (2...3).contains(events.count), events[1].id == reachID,
                  events[1].origin == .pilot, events[1].payload == .waypointReached(legID: destination.legID) else {
                throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
            }
            if events.count == 3 {
                switch events[2].payload {
                case .automaticNextLegTransition(let legID, _), .finalWaypointReached(let legID):
                    guard legID == destination.legID, events[2].origin == .automatic else {
                        throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
                    }
                default: throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
                }
            }
            return
        case .pendingRouteAmendmentCancelled(_, nil, nil):
            guard events.count == 1, first.origin == .pilot else { throw FlightRecordingStoreError.invalidEventSequence(id: recordingID) }
            return
        default:
            throw invalid
        }
        guard case .routeAmendmentActivated(let departure) = events[activationIndex].payload,
              events[activationIndex].origin == .pilot,
              immediate == false || (departure.startsReplacement && !departure.recordedOriginalArrival) else {
            throw invalid
        }
        let following = events.dropFirst(activationIndex + 1)
        let companions = RecordedFlightEventPayload.routeActivationCompanions(departure, immediate: immediate)
        guard following.count == companions.count,
              zip(following, companions).allSatisfy({ $0.origin == $1.origin && $0.payload == $1.payload }) else {
            throw invalid
        }
        if departure.startsReplacement {
            guard context.checklists[departure.firstReplacementLegID] != nil else { throw invalid }
        }
    }

    func isCommitted(in journal: [RecordedFlightEvent]) throws -> Bool {
        guard let first = events.first else { throw FlightRecordingStoreError.invalidEventSequence(id: recordingID) }
        guard let offset = journal.firstIndex(where: { $0.id == first.id }) else {
            let identifiers = Set(events.map(\.id))
            guard !journal.contains(where: { identifiers.contains($0.id) }) else {
                throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
            }
            return false
        }
        // Use the journal representation, including its date precision.
        let persisted = journal.dropFirst(offset).prefix(events.count)
        guard persisted.count == events.count,
              try zip(persisted, events).allSatisfy({ recorded, candidate in
                  try FlightRecordingCoding.encoder.encode(RecordedFlightEventDTO(event: recorded))
                      == FlightRecordingCoding.encoder.encode(RecordedFlightEventDTO(event: candidate))
              }) else {
            throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
        }
        return true
    }

    func validatePendingIdentity(in journal: [RecordedFlightEvent], schemaVersion: Int) throws {
        let projection = try RouteBoundaryJournalProjection(recordingID: recordingID, events: journal, schemaVersion: schemaVersion)
        let currentID = projection.pendingAmendmentID
        let awaitingRejoinID = projection.awaitingRejoinID

        if case .reachUndone(let target) = event.payload {
            guard projection.groups[target]?.isScheduled == true else {
                throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
            }
            _ = try RouteBoundaryJournalProjection(recordingID: recordingID, events: journal + events, schemaVersion: max(schemaVersion, requiredSchemaVersion))
            return
        }

        let expectedID: UUID?
        switch event.payload {
        case .pendingRouteAmendmentReplaced(let previousID, _),
             .pendingRouteAmendmentCancelled(let previousID, _, _):
            expectedID = previousID
        case .routeAmendmentActivated(let departure):
            expectedID = departure.amendmentID
        case .routeAmendmentRejoined(let rejoin):
            guard awaitingRejoinID == rejoin.amendmentID else {
                throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
            }
            return
        default: expectedID = nil
        }
        guard expectedID == currentID else {
            throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
        }
    }

    var requiredSchemaVersion: Int {
        if case .reachUndone = events.first?.payload { return events.first?.reachUndoWindow == nil ? 5 : 6 }
        return 4
    }
}

nonisolated struct FlightRecordingSeed: Equatable, Sendable {
    let recording: FlightRecording
    let events: [RecordedFlightEvent]
    let trackSegments: [RecordedTrackSegment]
    let detectorPolicy: PhysicalFlightDetectionPolicySnapshot

    init(
        recording: FlightRecording,
        events: [RecordedFlightEvent],
        trackSegments: [RecordedTrackSegment] = [],
        detectorPolicy: PhysicalFlightDetectionPolicySnapshot = .production
    ) {
        self.recording = recording
        self.events = events
        self.trackSegments = trackSegments
        self.detectorPolicy = detectorPolicy
    }
}

nonisolated struct FlightRecordingReadSnapshot: Equatable, Sendable {
    let recording: FlightRecording
    let events: [RecordedFlightEvent]
    var trackSegments: [RecordedTrackSegment]
    let approximateSizeBytes: Int64?
    let evidenceSummary: FlightRecordingEvidenceSummary
    let detectorPolicy: PhysicalFlightDetectionPolicySnapshot?

    /// The journal is authority. Historical reminder evidence survives loss of live stop eligibility.
    var pendingCompletionRecord: FlightCompletionRecord? {
        guard recording.closure == nil else { return nil }
        return events.reversed().compactMap { event in
            if case .flightCompletion(let record) = event.payload { return record }
            return nil
        }.first
    }

    var latestDurableEvidenceAt: Date {
        max(
            recording.startedAt,
            recording.lastRecoveryCheckpointAt ?? recording.startedAt,
            events.lazy.map(\.occurredAt).max() ?? recording.startedAt,
            trackSegments.lazy.flatMap(\.samples).map(\.observedAt).max() ?? recording.startedAt
        )
    }

    init(
        recording: FlightRecording,
        events: [RecordedFlightEvent],
        trackSegments: [RecordedTrackSegment] = [],
        approximateSizeBytes: Int64? = nil,
        evidenceSummary: FlightRecordingEvidenceSummary? = nil,
        detectorPolicy: PhysicalFlightDetectionPolicySnapshot? = nil
    ) {
        self.recording = recording
        self.events = events
        self.trackSegments = trackSegments
        self.approximateSizeBytes = approximateSizeBytes
        self.detectorPolicy = detectorPolicy
        self.evidenceSummary = evidenceSummary ?? FlightRecordingSummaryProjector().project(
            trackSegments: trackSegments,
            startedAt: recording.startedAt,
            endedAt: recording.closure?.closedAt
                ?? (events.map(\.occurredAt) + trackSegments.flatMap(\.samples).map(\.observedAt)).max(),
            knownGapIntervals: []
        )
    }
}

nonisolated enum FlightRecordingPackageResult: Equatable, Sendable {
    case available(FlightRecordingReadSnapshot)
    case unsupported(id: UUID, schemaVersion: Int)
    case corrupt(id: UUID?)
}

nonisolated enum FlightRecordingStoreError: Error, Equatable, Sendable {
    case duplicatePackage(id: UUID)
    case invalidEventSequence(id: UUID)
    case unsupportedVersion(id: UUID, schemaVersion: Int)
    case corruptPackage(id: UUID?)
    case operationFailed(id: UUID?)
    case recordingActive(id: UUID)
}
