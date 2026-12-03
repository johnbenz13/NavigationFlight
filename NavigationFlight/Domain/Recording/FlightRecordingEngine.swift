import Foundation

nonisolated enum RecordedNavigationCommand: Sendable {
    case startLeg(at: Date, recordingID: UUID, eventIDs: [UUID])
    case confirmPendingAmendment(PendingRouteAmendment, plan: FlightPlan, at: Date, elapsed: Duration)
    case managePendingAmendment(PendingAmendmentChange, plan: FlightPlan, at: Date, elapsed: Duration, eventID: UUID)
    case startAmendmentNow(PendingRouteAmendment, plan: FlightPlan, at: Date, elapsed: Duration, eventIDs: [UUID])
    case identifyDestination(at: Date, elapsed: Duration, eventID: UUID, targetID: UUID? = nil)
    case reachIdentificationPoint(
        key: IdentificationPointKey,
        orderedActiveLegPointKeys: [IdentificationPointKey],
        at: Date,
        elapsed: Duration,
        eventID: UUID,
        nextETATarget: NavigationTimingTargetKey?,
        nextETAPlannedElapsedSeconds: Int?
    )
    case reachCurrentWaypoint(
        orderedActiveLegPointKeys: [IdentificationPointKey],
        at: Date,
        elapsed: Duration,
        eventIDs: [UUID],
        expectedLegID: UUID? = nil,
        expectedTargetID: UUID? = nil
    )
    case completeNavigation(at: Date, elapsed: Duration, eventID: UUID)
    case automaticLegRecovery(legID: UUID, at: Date, elapsed: Duration, eventID: UUID)
    case reviseETA(
        target: NavigationTimingTargetKey,
        plannedElapsedSeconds: Int,
        committedSeconds: Int,
        at: Date,
        elapsed: Duration,
        eventID: UUID
    )
    case reviseHeading(
        legID: UUID,
        baselineDegrees: Int,
        committedDegrees: Int,
        at: Date,
        elapsed: Duration,
        eventID: UUID
    )
    case undoReach(
        originalEventID: UUID,
        restoredFlight: Flight,
        at: Date,
        elapsed: Duration,
        eventID: UUID,
        retryAt: Date? = nil,
        window: ReachUndoWindow? = nil
    )
    case requestPositionCheck(at: Date, elapsed: Duration, eventID: UUID)
    case endPositionCheck(outcome: PositionCheckRecordedOutcome, at: Date, elapsed: Duration, eventID: UUID)
    case recordStorageDegradation(reason: RecordingStorageDegradation, at: Date, elapsed: Duration, eventID: UUID)
}

nonisolated struct CommittedNavigationTransition: Equatable, Sendable {
    let flight: Flight
    let recording: FlightRecording
    let eventIDs: [UUID]
    var cockpitContext: RecordingCockpitContext? = nil
}

nonisolated struct FlightRecordingEngineSnapshot: Equatable, Sendable {
    let flight: Flight
    let recording: FlightRecording?
    let storageDegradations: Set<RecordingStorageDegradation>
    var phase: FlightPhaseSnapshot = .unknown
    var completionCandidate: FlightCompletionRecord.Candidate? = nil
    var completionSuppressed = false
    var completionRequiresManualConfirmation = false
    var completionGeneration = UUID()
    var continuationEndingID: UUID? = nil
}

nonisolated enum FlightRecordingLocationOutcome: Equatable, Sendable {
    case none
    case provisionalBegan
    case provisionalDiscarded
    case promoted(FlightRecording, partial: Bool)
    case physicalStateChanged(FlightRecording)
    case physicalStateCorrected(FlightRecording)
    case closed(FlightRecording)
    case promotionPersistenceFailed
    case trackPersistenceFailed
}

actor FlightRecordingEngine {
    private struct BoundaryUndoAuthority {
        let eventID: UUID
        let flight: Flight
        let context: RecordingCockpitContext?
    }

    private var boundaryUndoAuthority: BoundaryUndoAuthority?
    enum EngineError: Error, Equatable, Sendable {
        case navigationNotReadyForCompletion
        case routeOutcomeUncertain
        case staleCompletion
        case completionOutcomeUncertain
    }

    private let store: any FlightRecordingStore
    private let flightPlanSnapshot: RecordedFlightPlanSnapshot
    private let detectorPolicySnapshot: PhysicalFlightDetectionPolicySnapshot
    private var detector: PhysicalFlightDetector
    private var phaseDetector = FlightPhaseDetector()
    private var flight: Flight
    private var unresolvedRouteWrite: (transaction: FlightRouteTransaction, transition: CommittedNavigationTransition)?
    private var lastRouteTransition: CommittedNavigationTransition?
    private var mutationInProgress = false
    private var mutationWaiters: [CheckedContinuation<Void, Never>] = []
    var queuedMutationCount: Int { mutationWaiters.count }
    private var cockpitContext: RecordingCockpitContext?
    private var recording: FlightRecording?
    private var storageDegradations: Set<RecordingStorageDegradation> = []
    private var isArmed = false
    private var completionGeneration = UUID()
    private var completionCandidate: FlightCompletionRecord.Candidate?
    private var completionCandidateReceivedAt: Duration?
    private var completionSuppressed = false
    private var pendingCompletion: FlightCompletionTransaction?
    private var pendingCompletionIsAbsent = false
    private var lastCompletion: FlightCompletionTransaction?
    private var rollingBuffer: [RecordedTrackSample] = []
    private var deliveredSamples: [RecordedTrackSample] = []
    private var activeSegmentID: UUID?
    private var segmentNeedsReopening = false
    private var lastPhysicalTransitionEventID: UUID?
    private var latestRelativeBarometricAltitude: (meters: Double, observedAt: Date)?
    private var latestDeviceHeading: (degrees: Double, accuracyDegrees: Double?, observedAt: Date)?
    private var barometricAltitudeAnchorOffsetMeters: Double?
    private static let supplementalFreshnessInterval: TimeInterval = 5

    init(
        store: any FlightRecordingStore,
        flight: Flight,
        flightPlanSnapshot: RecordedFlightPlanSnapshot,
        detectorPolicy: PhysicalFlightDetectionPolicy = .production,
        initialCockpitContext: RecordingCockpitContext? = nil
    ) {
        self.store = store
        cockpitContext = initialCockpitContext
        self.flight = flight
        self.flightPlanSnapshot = flightPlanSnapshot
        detectorPolicySnapshot = PhysicalFlightDetectionPolicySnapshot(policy: detectorPolicy)
        detector = PhysicalFlightDetector(policy: detectorPolicySnapshot.policy)
        phaseDetector = FlightPhaseDetector(entryPolicy: detectorPolicySnapshot.policy)
    }

    init(
        store: any FlightRecordingStore,
        recoveredFlight: Flight,
        recoveredRecording: FlightRecording,
        detectorPolicy: PhysicalFlightDetectionPolicy = .production,
        detectorPolicySnapshot: PhysicalFlightDetectionPolicySnapshot? = nil,
        storageDegradations: Set<RecordingStorageDegradation> = [],
        recoveredCockpitContext: RecordingCockpitContext? = nil,
        recoveredCompletionRecord: FlightCompletionRecord? = nil
    ) {
        self.store = store
        flight = recoveredFlight
        flightPlanSnapshot = recoveredRecording.flightPlanSnapshot
        recording = recoveredRecording
        cockpitContext = recoveredCockpitContext
        // A recovered reminder is durable history, never fresh automatic stop authority.
        completionCandidate = recoveredCompletionRecord?.candidate
        completionSuppressed = recoveredCompletionRecord?.action == .keepRecording
        self.storageDegradations = storageDegradations
        let restoredPolicy = detectorPolicySnapshot
            ?? PhysicalFlightDetectionPolicySnapshot(policy: detectorPolicy)
        self.detectorPolicySnapshot = restoredPolicy
        detector = PhysicalFlightDetector(policy: restoredPolicy.policy)
        phaseDetector = FlightPhaseDetector(entryPolicy: restoredPolicy.policy)
        segmentNeedsReopening = true
    }

    func arm() {
        isArmed = true
    }

    func disarm() {
        phaseDetector.interrupt()
        isArmed = false
        rollingBuffer.removeAll()
        deliveredSamples.removeAll()
        activeSegmentID = nil
        segmentNeedsReopening = false
        latestRelativeBarometricAltitude = nil
        latestDeviceHeading = nil
        barometricAltitudeAnchorOffsetMeters = nil
    }

    func ingestSupplemental(_ event: SupplementalSensorEvent) {
        switch event {
        case .relativeBarometricAltitude(let meters, let observedAt, _):
            guard meters.isFinite, observedAt.timeIntervalSinceReferenceDate.isFinite else { return }
            latestRelativeBarometricAltitude = (meters, observedAt)
        case .deviceHeading(let degrees, let accuracyDegrees, let observedAt):
            guard degrees.isFinite, (0..<360).contains(degrees),
                  observedAt.timeIntervalSinceReferenceDate.isFinite,
                  accuracyDegrees.map({ $0.isFinite && $0 >= 0 }) ?? true else { return }
            latestDeviceHeading = (degrees, accuracyDegrees, observedAt)
        }
    }

#if DEBUG
    func installPhaseForTesting(_ snapshot: FlightPhaseSnapshot) {
        phaseDetector.installSnapshotForTesting(snapshot)
    }
#endif

    func phaseSnapshot(at time: Duration) -> FlightPhaseSnapshot {
        phaseDetector.advanceTime(time)
        expireCompletion(at: time)
        return phaseDetector.snapshot
    }

    func ingest(_ event: LocationSourceEvent, monotonicTime: Duration) async -> FlightRecordingLocationOutcome {
        await acquireMutation()
        defer { releaseMutation() }
        guard isArmed, !Task.isCancelled else { return .none }
        expireCompletion(at: monotonicTime)
        switch event {
        case .sample(let sample, let receivedAt):
            if abs(receivedAt.timeIntervalSince(sample.observedAt)) > 5
                || !sample.horizontalAccuracyMeters.isFinite || sample.horizontalAccuracyMeters < 0
                || sample.groundSpeedMetersPerSecond.map({ !$0.isFinite || $0 > 1.5 || $0 < 0 }) ?? true {
                invalidateCompletionCandidate()
            }
        case .signalLost, .servicesDisabled, .authorization(.denied), .authorization(.restricted):
            invalidateCompletionCandidate()
        default: break
        }
        // Preserve capture after a proven absent commit. Journal mutation stays reserved
        // for an identical retry; an uncertain ending requires reconciliation first.
        if pendingCompletion != nil {
            if pendingCompletionIsAbsent, let recording, recording.closure == nil,
               case .sample(let sample, _) = event, let retained = RecordedTrackSample(sample) {
                try? await appendTrackSample(retained, recordingID: recording.id)
            }
            return .none
        }
        guard recording?.closure == nil else { return .none }
        // Advisory processing precedes persistence and accepts invalid observations only
        // to revoke their current phase. It cannot change the durable detector policy.
        switch event {
        case .sample(let sample, let receivedAt):
            phaseDetector.process(.init(
                sample: sample, receivedAt: receivedAt, monotonicTime: monotonicTime,
                barometer: latestRelativeBarometricAltitude.map {
                    .init(relativeAltitudeMeters: $0.meters, observedAt: $0.observedAt)
                }
            ))
        case .servicesDisabled, .signalLost, .authorization(.denied), .authorization(.restricted):
            phaseDetector.interrupt()
        case .authorization(.notDetermined), .authorization(.whenInUse): break
        }
        let routeWriteUnresolved = unresolvedRouteWrite != nil
        switch event {
        case .sample(let sourceSample, _):
            guard let baseSample = RecordedTrackSample(sourceSample) else { return .none }
            let sample = associateSupplemental(with: baseSample)
            guard !deliveredSamples.contains(sample) else { return .none }
            deliveredSamples.append(sample)
            if routeWriteUnresolved {
                guard let recording, !storageDegradations.contains(.lowStorage) else {
                    return .trackPersistenceFailed
                }
                do {
                    try await appendTrackSample(sample, recordingID: recording.id)
                } catch {
                    // Keep the gap visible without appending journal events while its
                    // route transaction is uncertain.
                    segmentNeedsReopening = true
                    return .trackPersistenceFailed
                }
                return .none
            }
            if recording == nil {
                rollingBuffer.append(sample)
                let cutoff = sample.observedAt.addingTimeInterval(-120)
                rollingBuffer.removeAll { $0.observedAt < cutoff }
                let events = detector.process(sourceSample, monotonicTime: monotonicTime)
                if events.contains(.provisionalTimedOut) {
                    rollingBuffer.removeAll()
                    return .provisionalDiscarded
                }
                if events.contains(.takeoffDetected) || events.contains(.partialStartDetected) {
                    let partial = events.contains(.partialStartDetected)
                    var promotion = FlightRecording.promoteAutomatically(
                        id: UUID(),
                        flightID: flight.id,
                        flightPlanSnapshot: flightPlanSnapshot,
                        startedAt: rollingBuffer.first?.observedAt ?? sourceSample.observedAt,
                        promotedAt: sourceSample.observedAt,
                        partial: partial,
                        eventID: UUID()
                    )
                    let currentFlight = flight
                    promotion.recording.sourceSchemaVersion = 3
                    promotion.recording.recordedProgression = await MainActor.run {
                        currentFlight.progressionPolicy == .automaticNextLeg ? .automatic : .manual
                    }
                    let initialContext = cockpitContext ?? RecordingCockpitContext(flightID: flight.id, checklists: [:], areDriftLinesVisible: true)
                    promotion.events[0].cockpitContext = initialContext
                    let segmentID = UUID()
                    activeSegmentID = segmentID
                    do {
                        try await store.create(FlightRecordingSeed(
                            recording: promotion.recording,
                            events: promotion.events,
                            trackSegments: [RecordedTrackSegment(id: segmentID, samples: rollingBuffer)],
                            detectorPolicy: detectorPolicySnapshot
                        ))
                    } catch {
                        activeSegmentID = nil
                        return .promotionPersistenceFailed
                    }
                    recording = promotion.recording
                    lastPhysicalTransitionEventID = promotion.events.last?.id
                    return .promoted(promotion.recording, partial: partial)
                }
                if events.contains(.groundMovementBegan) {
                    return .provisionalBegan
                }
            } else if let currentRecording = recording {
                if segmentNeedsReopening {
                    var resumedRecording = currentRecording
                    let elapsed = Duration.seconds(max(0, sourceSample.observedAt.timeIntervalSince(resumedRecording.startedAt)))
                    if let event = try? resumedRecording.recordLocationAvailabilityChange(
                        .resumed,
                        at: sourceSample.observedAt,
                        elapsed: elapsed,
                        eventID: UUID()
                    ), (try? await store.appendEvent(
                        event,
                        recordingID: resumedRecording.id,
                        synchronize: true
                    )) != nil {
                        recording = resumedRecording
                        if storageDegradations.contains(.lowStorage) {
                            segmentNeedsReopening = false
                        }
                    }
                }
                if !storageDegradations.contains(.lowStorage) {
                    try? await appendTrackSample(sample, recordingID: currentRecording.id)
                }
                var candidateDetector = detector
                let physicalEvents = candidateDetector.process(sourceSample, monotonicTime: monotonicTime)
                guard let physicalEvent = physicalEvents.first else {
                    detector = candidateDetector
                    break
                }
                var candidateRecording = currentRecording
                let elapsed = Duration.seconds(max(0, sourceSample.observedAt.timeIntervalSince(candidateRecording.startedAt)))
                do {
                    switch physicalEvent {
                    case .landingDetected:
                        let event = try candidateRecording.recordPhysicalTransition(
                            to: .landedAwaitingStop,
                            at: sourceSample.observedAt,
                            elapsed: elapsed,
                            eventID: UUID()
                        )
                        try await store.appendEvent(event, recordingID: candidateRecording.id, synchronize: true)
                        lastPhysicalTransitionEventID = event.id
                        detector = candidateDetector
                        recording = candidateRecording
                        return .physicalStateChanged(candidateRecording)
                    case .sustainedStopDetected:
                        let transition = try candidateRecording.recordPhysicalTransition(
                            to: .stopped,
                            at: sourceSample.observedAt,
                            elapsed: elapsed,
                            eventID: UUID()
                        )
                        try await store.appendEvent(transition, recordingID: candidateRecording.id, synchronize: true)
                        // Owner decision #269: legacy arrival never closes a Flight.
                        // Candidate-driven release requires #273's evidence/acceptance.
                        lastPhysicalTransitionEventID = transition.id
                        detector = candidateDetector
                        recording = candidateRecording
                        return .physicalStateChanged(candidateRecording)
                    case .correction(let previous, let corrected):
                        guard let originalEventID = lastPhysicalTransitionEventID else { break }
                        let event = try candidateRecording.recordPhysicalCorrection(
                            originalEventID: originalEventID,
                            from: previous,
                            to: corrected,
                            at: sourceSample.observedAt,
                            elapsed: elapsed,
                            eventID: UUID()
                        )
                        try await store.appendEvent(event, recordingID: candidateRecording.id, synchronize: true)
                        detector = candidateDetector
                        recording = candidateRecording
                        return .physicalStateCorrected(candidateRecording)
                    case .groundMovementBegan, .takeoffDetected, .partialStartDetected:
                        let state: PhysicalFlightState = physicalEvent == .groundMovementBegan ? .groundMovement : .airborne
                        let event = try candidateRecording.recordPhysicalTransition(
                            to: state,
                            at: sourceSample.observedAt,
                            elapsed: elapsed,
                            eventID: UUID()
                        )
                        try await store.appendEvent(event, recordingID: candidateRecording.id, synchronize: true)
                        lastPhysicalTransitionEventID = event.id
                        detector = candidateDetector
                        recording = candidateRecording
                        return .physicalStateChanged(candidateRecording)
                    case .provisionalTimedOut:
                        break
                    }
                } catch {
                    return .none
                }
            }
        case .servicesDisabled, .signalLost, .authorization(.denied), .authorization(.restricted):
            if routeWriteUnresolved {
                segmentNeedsReopening = true
                return .none
            }
            if var recording, !segmentNeedsReopening {
                let availability: RecordingLocationAvailability
                switch event {
                case .servicesDisabled: availability = .servicesDisabled
                case .signalLost: availability = .signalLost
                case .authorization(.denied): availability = .permissionDenied
                case .authorization(.restricted): availability = .permissionRestricted
                case .sample, .authorization(.notDetermined), .authorization(.whenInUse): return .none
                }
                let timestamp = Date.now
                let elapsed = Duration.seconds(max(0, timestamp.timeIntervalSince(recording.startedAt)))
                if let availabilityEvent = try? recording.recordLocationAvailabilityChange(
                    availability,
                    at: timestamp,
                    elapsed: elapsed,
                    eventID: UUID()
                ), (try? await store.appendEvent(
                    availabilityEvent,
                    recordingID: recording.id,
                    synchronize: true
                )) != nil {
                    self.recording = recording.restoring(gpsCoverage: .partial)
                }
                segmentNeedsReopening = true
            }
        case .authorization(.notDetermined), .authorization(.whenInUse):
            break
        }
        return .none
    }

    private func appendTrackSample(_ sample: RecordedTrackSample, recordingID: UUID) async throws {
        let segmentID = segmentNeedsReopening ? UUID() : activeSegmentID ?? UUID()
        activeSegmentID = segmentID
        segmentNeedsReopening = false
        try await store.appendTrackBatch(.init(recordingID: recordingID, segmentID: segmentID, samples: [sample]))
    }

    private func associateSupplemental(with sample: RecordedTrackSample) -> RecordedTrackSample {
        let relativeAltitude = latestRelativeBarometricAltitude.flatMap { evidence -> Double? in
            guard abs(sample.observedAt.timeIntervalSince(evidence.observedAt)) <= Self.supplementalFreshnessInterval else {
                return nil
            }
            if barometricAltitudeAnchorOffsetMeters == nil, let gpsAltitude = sample.altitudeMeters, gpsAltitude.isFinite {
                barometricAltitudeAnchorOffsetMeters = gpsAltitude - evidence.meters
            }
            return barometricAltitudeAnchorOffsetMeters.map { evidence.meters + $0 }
        }
        let heading = latestDeviceHeading.flatMap { evidence in
            abs(sample.observedAt.timeIntervalSince(evidence.observedAt)) <= Self.supplementalFreshnessInterval
                ? evidence
                : nil
        }
        return sample.addingSupplemental(
            barometricAltitudeMeters: relativeAltitude,
            deviceHeadingDegrees: heading?.degrees,
            deviceHeadingAccuracyDegrees: heading?.accuracyDegrees
        )
    }

    @discardableResult
    func ingest(_ event: LocationSourceEvent) async -> FlightRecordingLocationOutcome {
        let timestamp: Date
        switch event {
        case .sample(_, let receivedAt):
            timestamp = receivedAt
        case .servicesDisabled, .signalLost, .authorization:
            timestamp = .distantPast
        }
        return await ingest(
            event,
            monotonicTime: .seconds(timestamp.timeIntervalSinceReferenceDate)
        )
    }

    func promoteForStartLeg(
        at timestamp: Date,
        recordingID: UUID,
        eventIDs: [UUID],
        context: RecordingCockpitContext? = nil,
        checklistSelection: StartChecklistSelection = .tzeKivun
    ) async throws -> CommittedNavigationTransition {
        try await commit(
            .startLeg(at: timestamp, recordingID: recordingID, eventIDs: eventIDs),
            context: context, checklistSelection: checklistSelection
        )
    }

    func commit(
        _ command: RecordedNavigationCommand,
        context: RecordingCockpitContext? = nil,
        checklistSelection: StartChecklistSelection = .tzeKivun
    ) async throws -> CommittedNavigationTransition {
        await acquireMutation()
        defer { releaseMutation() }
        guard pendingCompletion == nil else { throw EngineError.completionOutcomeUncertain }
        guard recording?.closure == nil else { throw FlightRecording.TransitionError.recordingAlreadyClosed }
        if unresolvedRouteWrite != nil {
            switch command {
            case .confirmPendingAmendment, .managePendingAmendment, .startAmendmentNow, .reachCurrentWaypoint, .undoReach: break
            default: throw EngineError.routeOutcomeUncertain
            }
        }
        switch command {
        case .confirmPendingAmendment(let amendment, let plan, let timestamp, let elapsed):
            return try await confirmPendingAmendment(amendment, plan: plan, at: timestamp, elapsed: elapsed, context: context)
        case .managePendingAmendment(let change, let plan, let timestamp, let elapsed, let eventID):
            return try await commitPendingAmendmentChange(
                change, in: plan, at: timestamp, elapsed: elapsed, eventID: eventID, context: context,
                checklistSelection: checklistSelection
            )
        case .startAmendmentNow(let amendment, let plan, let timestamp, let elapsed, let eventIDs):
            guard amendment.startsImmediately == true, let targetID = amendment.departureStop?.id else {
                throw PendingRouteAmendment.Validation.unavailableDeparture
            }
            let legID = await flight.activeLegID
            return try await activateRouteAmendment(
                id: amendment.id, expectedLegID: legID, targetID: targetID,
                confirmation: amendment, in: plan, at: timestamp, elapsed: elapsed,
                eventIDs: [amendment.id] + eventIDs, context: context, selection: checklistSelection
            )
        case .startLeg(let timestamp, let recordingID, let eventIDs):
            let currentFlight = flight
            let candidateFlight = try await MainActor.run {
                var candidate = currentFlight
                try candidate.startLeg(at: timestamp)
                return candidate
            }
            let legID = await candidateFlight.activeLegID
            if var candidateRecording = recording {
                guard eventIDs.count == 1 else {
                    throw FlightRecording.TransitionError.invalidEventIdentifierCount
                }
                let elapsed = Duration.seconds(max(0, timestamp.timeIntervalSince(candidateRecording.startedAt)))
                let operationalLegIDs = await candidateFlight.legIDs
                var event = try candidateRecording.startLeg(
                    legID: legID, at: timestamp, elapsed: elapsed, eventID: eventIDs[0],
                    operationalLegIDs: operationalLegIDs
                )
                event.cockpitContext = await transitionContext(context, flight: candidateFlight, payload: event.payload, selection: checklistSelection)
                try await store.appendEvent(event, recordingID: candidateRecording.id, synchronize: true)
                cockpitContext = event.cockpitContext
                flight = candidateFlight
                recording = candidateRecording
                return CommittedNavigationTransition(
                    flight: candidateFlight,
                    recording: candidateRecording,
                    eventIDs: [event.id], cockpitContext: event.cockpitContext
                )
            }
            var promotion = try FlightRecording.promoteForStartLeg(
                id: recordingID,
                flightID: candidateFlight.id,
                flightPlanSnapshot: flightPlanSnapshot,
                legID: legID,
                startedAt: timestamp,
                eventIDs: eventIDs
            )

            promotion.recording.sourceSchemaVersion = 3
            promotion.recording.recordedProgression = await MainActor.run {
                candidateFlight.progressionPolicy == .automaticNextLeg ? .automatic : .manual
            }
            let startedContext = await transitionContext(context, flight: candidateFlight,
                                                         payload: .legStarted(legID: legID), selection: checklistSelection)
            for index in promotion.events.indices {
                promotion.events[index].cockpitContext = startedContext
            }
            let bufferedSegment: [RecordedTrackSegment]
            if rollingBuffer.isEmpty {
                bufferedSegment = []
            } else {
                let segmentID = UUID()
                activeSegmentID = segmentID
                bufferedSegment = [RecordedTrackSegment(id: segmentID, samples: rollingBuffer)]
            }
            if !bufferedSegment.isEmpty {
                promotion.recording = promotion.recording.restoring(gpsCoverage: .available)
            }
            try await store.create(FlightRecordingSeed(
                recording: promotion.recording,
                events: promotion.events,
                trackSegments: bufferedSegment,
                detectorPolicy: detectorPolicySnapshot
            ))
            cockpitContext = startedContext
            flight = candidateFlight
            recording = promotion.recording
            return CommittedNavigationTransition(
                flight: candidateFlight,
                recording: promotion.recording,
                eventIDs: promotion.events.map(\.id), cockpitContext: startedContext
            )
        case .identifyDestination(let timestamp, let elapsed, let eventID, let targetID):
            return try await commitExistingRecording(at: timestamp, elapsed: elapsed, eventIDs: [eventID], context: context, selection: checklistSelection) { candidate in
                let legID = candidate.legIDs[candidate.activeLegIndex]
                if let departure = candidate.activePartwayDeparture?.departureStop {
                    guard targetID == departure.id else { throw PendingRouteAmendment.Validation.unavailableDeparture }
                    try candidate.identifyDestination(at: timestamp)
                    return ([(.pilot, .amendmentDepartureIdentified(legID: legID, targetID: departure.id))], nil)
                }
                if let amendmentLeg = candidate.amendmentLeg, targetID != amendmentLeg.to.id {
                    throw PendingRouteAmendment.Validation.unavailableDeparture
                }
                try candidate.identifyDestination(at: timestamp)
                return ([(.pilot, .destinationIdentified(legID: legID))], nil)
            }
        case .reachIdentificationPoint(
            let key,
            let orderedKeys,
            let timestamp,
            let elapsed,
            let eventID,
            let nextETATarget,
            let nextETAPlannedElapsedSeconds
        ):
            return try await commitExistingRecording(at: timestamp, elapsed: elapsed, eventIDs: [eventID], context: context, selection: checklistSelection) { candidate in
                try candidate.reachIdentificationPoint(
                    key: key,
                    orderedActiveLegPointKeys: orderedKeys,
                    at: timestamp
                )
                if let nextETATarget, let nextETAPlannedElapsedSeconds {
                    candidate.initializePilotETA(
                        targetKey: nextETATarget,
                        plannedElapsedSeconds: nextETAPlannedElapsedSeconds
                    )
                }
                return ([(.pilot, .identificationPointReached(key: key))], nil)
            }
        case .reachCurrentWaypoint(let orderedKeys, let timestamp, let elapsed, let eventIDs, let expectedLegID, let expectedTargetID):
            if let lastRouteTransition, let operationID = eventIDs.first,
               lastRouteTransition.eventIDs.first == operationID,
               lastRouteTransition.recording.nextEventSequence == recording?.nextEventSequence {
                return lastRouteTransition
            }
            let current = flight
            let departure = await MainActor.run {
                current.pendingRouteAmendment.flatMap { $0.departure.legID == current.activeLegID ? $0 : nil }
            }
            if let departure, let expectedLegID, let expectedTargetID {
                return try await activateRouteAmendment(
                    id: departure.id, expectedLegID: expectedLegID, targetID: expectedTargetID,
                    confirmation: nil, in: nil, at: timestamp, elapsed: elapsed, eventIDs: eventIDs,
                    context: context, selection: checklistSelection
                )
            }
            let rejoin = await MainActor.run { current.amendmentRejoin }
            if let rejoin {
                guard expectedLegID == rejoin.replacementLegID, expectedTargetID == rejoin.targetID else {
                    throw PendingRouteAmendment.Validation.invalidGeometry
                }
                if let outstanding = unresolvedRouteWrite {
                    guard outstanding.transaction.event.id == eventIDs.first else { throw EngineError.routeOutcomeUncertain }
                    if try await reconcileRouteWrite(outstanding.transaction) {
                        let committed = publishRouteWrite(outstanding.transition)
                        lastRouteTransition = committed
                        return committed
                    }
                    unresolvedRouteWrite = nil
                }
            }
            try requireResolvedRouteWrite()
            return try await commitExistingRecording(at: timestamp, elapsed: elapsed, eventIDs: eventIDs, context: context, selection: checklistSelection) { candidate in
                let departingLegID = candidate.legIDs[candidate.activeLegIndex]
                guard expectedLegID == nil || expectedLegID == departingLegID else {
                    throw PendingRouteAmendment.Validation.unavailableDeparture
                }
                try candidate.reachCurrentWaypoint(orderedActiveLegPointKeys: orderedKeys, at: timestamp)
                if let rejoin {
                    let companions = RecordedFlightEventPayload.rejoinCompanions(rejoin)
                    return ([(.pilot, .routeAmendmentRejoined(rejoin))] + companions.map { ($0.origin, $0.payload) },
                            rejoin.navigationState)
                }
                return Self.waypointReachEvents(from: departingLegID, after: candidate)
            }
        case .completeNavigation(let timestamp, let elapsed, let eventID):
            guard var candidateRecording = recording else {
                throw EngineError.navigationNotReadyForCompletion
            }
            let currentFlight = flight
            let isComplete = await MainActor.run { currentFlight.legState == .completed }
            guard isComplete else { throw EngineError.navigationNotReadyForCompletion }
            let event = try candidateRecording.completeNavigation(
                at: timestamp,
                elapsed: elapsed,
                eventID: eventID
            )
            try await store.appendEvent(event, recordingID: candidateRecording.id, synchronize: true)
            recording = candidateRecording
            return CommittedNavigationTransition(
                flight: flight,
                recording: candidateRecording,
                eventIDs: [eventID]
            )
        case .automaticLegRecovery(let legID, let timestamp, let elapsed, let eventID):
            return try await commitExistingRecording(at: timestamp, elapsed: elapsed, eventIDs: [eventID], context: context, selection: checklistSelection) { candidate in
                guard candidate.legState == .active,
                      candidate.legIDs[candidate.activeLegIndex] == legID else {
                    throw Flight.TransitionError.legNotActive
                }
                return ([(.recovery, .automaticLegRecovery(legID: legID))], nil)
            }
        case .reviseETA(
            let target,
            let plannedElapsedSeconds,
            let committedSeconds,
            let timestamp,
            let elapsed,
            let eventID
        ):
            return try await commitExistingRecording(at: timestamp, elapsed: elapsed, eventIDs: [eventID], context: context, selection: checklistSelection) { candidate in
                let prior = candidate.committedPilotETA(targetKey: target)
                candidate.initializePilotETA(
                    targetKey: target,
                    plannedElapsedSeconds: prior ?? plannedElapsedSeconds
                )
                if prior != nil {
                    candidate.beginEditingPilotETA(targetKey: target)
                }
                candidate.adjustPilotETA(
                    targetKey: target,
                    by: committedSeconds - (candidate.pilotETAState(targetKey: target)?.draftSeconds ?? committedSeconds)
                )
                guard candidate.commitPilotETA(targetKey: target) == nil,
                      candidate.committedPilotETA(targetKey: target) == committedSeconds,
                      prior != committedSeconds else {
                    throw Flight.TransitionError.legNotActive
                }
                return ([(.pilot, .etaRevised(
                    target: target,
                    priorSeconds: prior,
                    committedSeconds: committedSeconds
                ))], nil)
            }
        case .reviseHeading(
            let legID,
            let baselineDegrees,
            let committedDegrees,
            let timestamp,
            let elapsed,
            let eventID
        ):
            return try await commitExistingRecording(at: timestamp, elapsed: elapsed, eventIDs: [eventID], context: context, selection: checklistSelection) { candidate in
                guard candidate.legIDs[candidate.activeLegIndex] == legID else {
                    throw Flight.TransitionError.legNotActive
                }
                let prior = candidate.pilotHeadingState(for: legID)?.operationalDegrees
                    ?? Flight.normalizedHeading(baselineDegrees)
                guard prior != Flight.normalizedHeading(committedDegrees) else {
                    throw Flight.TransitionError.legNotActive
                }
                candidate.openPilotHeadingEditor(baselineDegrees: baselineDegrees)
                candidate.adjustPilotHeading(by: committedDegrees - (candidate.pilotHeadingState(for: legID)?.draftDegrees ?? committedDegrees))
                candidate.commitPilotHeading()
                return ([(.pilot, .headingRevised(
                    legID: legID,
                    priorDegrees: prior,
                    committedDegrees: Flight.normalizedHeading(committedDegrees)
                ))], nil)
            }
        case .undoReach(let originalEventID, let restoredFlight, let timestamp, let elapsed, let eventID, let retryAt, let window):
            if boundaryUndoAuthority?.eventID != originalEventID, let window, !window.contains(timestamp) {
                throw Flight.TransitionError.legNotActive
            }
            if boundaryUndoAuthority?.eventID == originalEventID {
                return try await undoRouteBoundary(originalEventID: originalEventID,
                                                   at: timestamp, elapsed: elapsed, eventID: eventID, retryAt: retryAt, window: window)
            }
            if let recording {
                let journal = try await store.readSnapshot(id: recording.id)
                let projection = try RouteBoundaryJournalProjection(
                    recordingID: recording.id, events: journal.events,
                    schemaVersion: journal.recording.sourceSchemaVersion, originalLegIDs: flight.sourceLegIDs
                )
                guard !projection.groups.values.contains(where: { $0.events.contains { $0.id == originalEventID } }) else {
                    throw PendingRouteAmendment.Validation.unavailableDeparture
                }
            }
            let current = flight
            let routeMatches = await MainActor.run {
                current.activatedRouteAmendment == restoredFlight.activatedRouteAmendment
            }
            guard routeMatches else { throw PendingRouteAmendment.Validation.unavailableDeparture }
            let pendingRouteChanged = current.pendingRouteAmendment != restoredFlight.pendingRouteAmendment
            if pendingRouteChanged {
                try await validateUndoOfOriginalDestinationReach(originalEventID, restoring: restoredFlight)
            }
            guard restoredFlight.id == flight.id,
                  restoredFlight.flightPlanID == flight.flightPlanID,
                  restoredFlight.sourceLegIDs == flight.sourceLegIDs else {
                throw Flight.TransitionError.legNotActive
            }
            var restoredContext = context
            restoredContext?.navigationGeneration = UUID()
            let transition = try await appendOperationalEvent(
                .reachUndone(originalEventID: originalEventID),
                origin: .pilot,
                at: timestamp,
                elapsed: elapsed,
                eventID: eventID, context: restoredContext, navigationState: .active
            )
            flight = restoredFlight
            return CommittedNavigationTransition(
                flight: restoredFlight,
                recording: transition.recording,
                eventIDs: transition.eventIDs, cockpitContext: restoredContext
            )
        case .requestPositionCheck(let timestamp, let elapsed, let eventID):
            return try await appendOperationalEvent(
                .positionCheckRequested,
                origin: .pilot,
                at: timestamp,
                elapsed: elapsed,
                eventID: eventID
            )
        case .endPositionCheck(let outcome, let timestamp, let elapsed, let eventID):
            return try await appendOperationalEvent(
                .positionCheckEnded(outcome: outcome),
                origin: .system,
                at: timestamp,
                elapsed: elapsed,
                eventID: eventID
            )
        case .recordStorageDegradation(let reason, let timestamp, let elapsed, let eventID):
            let transition = try await appendOperationalEvent(
                .storageDegraded(reason: reason),
                origin: .system,
                at: timestamp,
                elapsed: elapsed,
                eventID: eventID
            )
            storageDegradations.insert(reason)
            return transition
        }
    }

    private func confirmPendingAmendment(
        _ amendment: PendingRouteAmendment,
        plan: FlightPlan,
        at timestamp: Date,
        elapsed: Duration,
        context: RecordingCockpitContext?
    ) async throws -> CommittedNavigationTransition {
        guard amendment.startsImmediately != true else { throw PendingRouteAmendment.Validation.unavailableDeparture }
        if let outstanding = unresolvedRouteWrite {
            guard outstanding.transaction.event.payload == .pendingRouteAmendmentConfirmed(amendment) else {
                throw EngineError.routeOutcomeUncertain
            }
            if try await reconcileRouteWrite(outstanding.transaction) {
                return publishRouteWrite(outstanding.transition)
            }
            unresolvedRouteWrite = nil
        }
        if flight.pendingRouteAmendment == amendment, let recording {
            return .init(flight: flight, recording: recording, eventIDs: [amendment.id], cockpitContext: cockpitContext)
        }
        guard var candidate = recording else { throw FlightRecording.TransitionError.recordingAlreadyClosed }
        let expectedSequence = candidate.nextEventSequence
        let current = flight
        let changedFlight = try await MainActor.run {
            var next = current
            try next.installPendingAmendment(amendment, in: plan)
            return next
        }
        var capturedContext = context?.navigationGeneration == cockpitContext?.navigationGeneration ? context : nil
        capturedContext = capturedContext ?? cockpitContext
        guard var capturedContext else {
            throw FlightRecordingStoreError.operationFailed(id: candidate.id)
        }
        try capturedContext.validate(flightID: current.id, legIDs: flightPlanSnapshot.legIDs)
        capturedContext.navigationGeneration = amendment.id
        var event = try candidate.confirmPendingAmendment(amendment, at: timestamp, elapsed: elapsed)
        event.cockpitContext = capturedContext
        if candidate.sourceSchemaVersion < 3 {
            candidate.cockpitContextStartSequence = expectedSequence
        }
        candidate.sourceSchemaVersion = max(4, candidate.sourceSchemaVersion)
        let transaction = FlightRouteTransaction(recordingID: candidate.id, expectedSequence: expectedSequence, event: event)
        let transition = CommittedNavigationTransition(
            flight: changedFlight, recording: candidate, eventIDs: [event.id], cockpitContext: capturedContext
        )
        return try await persistRouteWrite(transaction, transition: transition)
    }

    private func activateRouteAmendment(
        id: UUID, expectedLegID: UUID, targetID: UUID,
        confirmation: PendingRouteAmendment?, in plan: FlightPlan?,
        at timestamp: Date, elapsed: Duration, eventIDs: [UUID],
        context: RecordingCockpitContext?, selection: StartChecklistSelection
    ) async throws -> CommittedNavigationTransition {
        guard let operationID = eventIDs.first else {
            throw FlightRecording.TransitionError.invalidEventIdentifierCount
        }
        if let lastRouteTransition, lastRouteTransition.eventIDs.first == operationID,
           lastRouteTransition.recording.nextEventSequence == recording?.nextEventSequence {
            return lastRouteTransition
        }
        if let outstanding = unresolvedRouteWrite {
            guard outstanding.transaction.event.id == operationID else { throw EngineError.routeOutcomeUncertain }
            if try await reconcileRouteWrite(outstanding.transaction) {
                let committed = publishRouteWrite(outstanding.transition)
                lastRouteTransition = committed
                return committed
            }
            unresolvedRouteWrite = nil
        }
        guard var candidate = recording else { throw FlightRecording.TransitionError.recordingAlreadyClosed }
        let current = flight
        let (changedFlight, departure) = try await MainActor.run {
            var next = current
            if let confirmation, let plan { try next.installPendingAmendment(confirmation, in: plan) }
            let departure = try next.activateAmendment(
                id: id, expectedLegID: expectedLegID, targetID: targetID, at: timestamp
            )
            return (next, departure)
        }
        let expectedSequence = candidate.nextEventSequence
        let sourceContext = context?.navigationGeneration == cockpitContext?.navigationGeneration ? context : nil
        var capturedContext = await transitionContext(
            sourceContext, flight: changedFlight, payload: .routeAmendmentActivated(departure), selection: selection
        )
        capturedContext.navigationGeneration = operationID
        let affectedLegIDs = await changedFlight.legIDs
        try capturedContext.validate(flightID: changedFlight.id, legIDs: affectedLegIDs)
        var events = try candidate.recordRouteActivation(
            at: timestamp, elapsed: elapsed, departure: departure, confirmation: confirmation, eventIDs: eventIDs
        )
        for index in events.indices { events[index].cockpitContext = capturedContext }
        if candidate.sourceSchemaVersion < 3 {
            candidate.cockpitContextStartSequence = expectedSequence
        }
        candidate.sourceSchemaVersion = max(4, candidate.sourceSchemaVersion)
        let transaction = FlightRouteTransaction(recordingID: candidate.id, expectedSequence: expectedSequence, events: events)
        let transition = CommittedNavigationTransition(
            flight: changedFlight, recording: candidate, eventIDs: events.map(\.id), cockpitContext: capturedContext
        )
        if confirmation == nil {
            try await captureBoundaryUndoAuthority(eventID: events[0].id, prior: current, context: sourceContext)
        }
        let committed = try await persistRouteWrite(transaction, transition: transition)
        lastRouteTransition = committed
        return committed
    }

    private func commitPendingAmendmentChange(
        _ change: PendingAmendmentChange,
        in plan: FlightPlan,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID,
        context: RecordingCockpitContext?,
        checklistSelection: StartChecklistSelection
    ) async throws -> CommittedNavigationTransition {
        let payload = change.eventPayload
        if let outstanding = unresolvedRouteWrite {
            guard outstanding.transaction.event.id == eventID,
                  outstanding.transaction.event.payload == payload else { throw EngineError.routeOutcomeUncertain }
            if try await reconcileRouteWrite(outstanding.transaction) {
                return publishRouteWrite(outstanding.transition)
            }
            unresolvedRouteWrite = nil
        }
        guard var candidate = recording else { throw FlightRecording.TransitionError.recordingAlreadyClosed }
        if flight.pendingRouteAmendment?.id != change.expectedPendingID {
            // A caller may repeat the operation after publication. A matching journal tail
            // establishes the same result without applying any route or reach effect again.
            let saved = try await store.readSnapshot(id: candidate.id)
            if let index = saved.events.firstIndex(where: { $0.id == eventID && $0.payload == payload }) {
                let tail = saved.events[index...]
                if tail.map(\.id) == Array(change.eventIDs(startingWith: eventID).prefix(tail.count)) {
                    return .init(flight: flight, recording: candidate, eventIDs: tail.map(\.id), cockpitContext: cockpitContext)
                }
            }
            throw PendingRouteAmendment.Validation.stalePendingAmendment
        }
        let current = flight
        let result = try await MainActor.run {
            var next = current
            var entries: [(RecordedFlightEvent.Origin, RecordedFlightEventPayload)] = [(.pilot, payload)]
            var navigationState: RecordedNavigationState?
            switch change {
            case .replace(let pendingID, let amendment):
                try next.installPendingAmendment(amendment, in: plan, replacing: pendingID)
            case .cancel(let pendingID):
                try next.cancelPendingAmendment(id: pendingID)
            case .reportOriginalDestination(let report, _, _):
                try next.cancelForOriginalDestination(report, in: plan)
                let keys = plan.identificationPoints.lazy.filter { $0.legID == report.legID }
                    .map { IdentificationPointKey(legID: $0.legID, identificationPointID: $0.id) }
                try next.reachCurrentWaypoint(orderedActiveLegPointKeys: Array(keys), at: timestamp)
                let reach = Self.waypointReachEvents(from: report.legID, after: next)
                entries += reach.entries
                navigationState = reach.navigationState
            }
            return (flight: next, entries: entries, navigationState: navigationState)
        }
        let expectedSequence = candidate.nextEventSequence
        var events = try candidate.recordNavigationEvents(
            at: timestamp, elapsed: elapsed, entries: result.entries,
            eventIDs: Array(change.eventIDs(startingWith: eventID).prefix(result.entries.count)),
            navigationState: result.navigationState
        )
        let supplied = context?.navigationGeneration == cockpitContext?.navigationGeneration ? context : nil
        var captured = supplied ?? cockpitContext
        if case .reportOriginalDestination(let report, _, _) = change {
            captured = await transitionContext(supplied, flight: result.flight,
                                               payload: .waypointReached(legID: report.legID), selection: checklistSelection)
        }
        guard var captured else { throw FlightRecordingStoreError.operationFailed(id: candidate.id) }
        try captured.validate(flightID: current.id, legIDs: current.legIDs)
        captured.navigationGeneration = eventID
        for index in events.indices { events[index].cockpitContext = captured }
        if candidate.sourceSchemaVersion < 3 { candidate.cockpitContextStartSequence = expectedSequence }
        candidate.sourceSchemaVersion = max(4, candidate.sourceSchemaVersion)
        let transaction = FlightRouteTransaction(recordingID: candidate.id, expectedSequence: expectedSequence, events: events)
        let transition = CommittedNavigationTransition(
            flight: result.flight, recording: candidate, eventIDs: events.map(\.id), cockpitContext: captured
        )
        return try await persistRouteWrite(transaction, transition: transition)
    }

    @MainActor
    private static func waypointReachEvents(from departingLegID: UUID, after candidate: Flight) -> (
        entries: [(RecordedFlightEvent.Origin, RecordedFlightEventPayload)], navigationState: RecordedNavigationState?
    ) {
        let reach: (RecordedFlightEvent.Origin, RecordedFlightEventPayload) = (.pilot, .waypointReached(legID: departingLegID))
        switch candidate.legState {
        case .completed:
            return ([reach, (.automatic, .finalWaypointReached(legID: departingLegID))], .reachedFinalWaypoint)
        case .ready:
            return ([reach], .ready)
        case .active:
            let nextLegID = candidate.legIDs[candidate.activeLegIndex]
            return ([reach, (.automatic, .automaticNextLegTransition(fromLegID: departingLegID, toLegID: nextLegID))], nil)
        }
    }

    private func validateUndoOfOriginalDestinationReach(_ reachEventID: UUID, restoring restored: Flight) async throws {
        let restoredIsActive = await MainActor.run { restored.legState == .active }
        guard let recording, let pendingID = restored.pendingRouteAmendment?.id,
              flight.pendingRouteAmendment == nil, restoredIsActive else {
            throw PendingRouteAmendment.Validation.stalePendingAmendment
        }
        let history = try await store.readSnapshot(id: recording.id).events
        guard let cancellationIndex = history.lastIndex(where: {
            switch $0.payload {
            case .pendingRouteAmendmentCancelled, .pendingRouteAmendmentReplaced, .pendingRouteAmendmentConfirmed: true
            default: false
            }
        }), case .pendingRouteAmendmentCancelled(let cancelledID, let destination?, let linkedReachID) = history[cancellationIndex].payload,
              cancelledID == pendingID, linkedReachID == reachEventID,
              restored.legIDs[restored.activeLegIndex] == destination.legID,
              let reach = history.dropFirst(cancellationIndex + 1).first,
              reach.id == reachEventID, reach.payload == .waypointReached(legID: destination.legID),
              !history.dropFirst(cancellationIndex + 2).contains(where: {
                  switch $0.payload {
                  case .waypointReached, .identificationPointReached, .reachUndone, .legStarted, .navigationCompleted: true
                  default: false
                  }
              }) else {
            throw PendingRouteAmendment.Validation.stalePendingAmendment
        }
    }

    private func persistRouteWrite(
        _ transaction: FlightRouteTransaction, transition: CommittedNavigationTransition
    ) async throws -> CommittedNavigationTransition {
        unresolvedRouteWrite = (transaction, transition)
        do {
            try await store.commitRouteTransaction(transaction)
        } catch {
            // Leave the write fenced if durable state itself cannot be read.
            if try await reconcileRouteWrite(transaction) {
                return publishRouteWrite(transition)
            }
            unresolvedRouteWrite = nil
            throw error
        }
        return publishRouteWrite(transition)
    }

    private func captureBoundaryUndoAuthority(eventID: UUID, prior: Flight,
                                              context: RecordingCockpitContext?) async throws {
        guard boundaryUndoAuthority?.eventID != eventID else { return }
        let priorContext = context ?? cockpitContext
        let priorLegIDs = await prior.legIDs
        try priorContext?.validate(flightID: prior.id, legIDs: priorLegIDs)
        boundaryUndoAuthority = .init(eventID: eventID, flight: prior, context: priorContext)
    }

    private func undoRouteBoundary(originalEventID: UUID, at timestamp: Date,
                                   elapsed: Duration, eventID: UUID, retryAt: Date?, window: ReachUndoWindow?) async throws -> CommittedNavigationTransition {
        if let lastRouteTransition, lastRouteTransition.eventIDs == [eventID],
           lastRouteTransition.recording.nextEventSequence == recording?.nextEventSequence {
            return lastRouteTransition
        }
        // Reconciliation resolves an already admitted command, even after its offer
        // expires. It cannot be replaced with a new command or a new timestamp.
        if let outstanding = unresolvedRouteWrite {
            guard outstanding.transaction.event.id == eventID,
                  outstanding.transaction.event.payload == .reachUndone(originalEventID: originalEventID) else {
                throw EngineError.routeOutcomeUncertain
            }
            if try await reconcileRouteWrite(outstanding.transaction) {
                let committed = publishRouteWrite(outstanding.transition)
                lastRouteTransition = committed
                return committed
            }
            unresolvedRouteWrite = nil
        }
        guard let authority = boundaryUndoAuthority, authority.eventID == originalEventID,
              var candidate = recording, candidate.closure == nil,
              candidate.navigationState != .complete else {
            throw Flight.TransitionError.legNotActive
        }
        let snapshot = try await store.readSnapshot(id: candidate.id)
        let projection = try RouteBoundaryJournalProjection(
            recordingID: candidate.id, events: snapshot.events,
            schemaVersion: snapshot.recording.sourceSchemaVersion, originalLegIDs: flight.sourceLegIDs
        )
        guard let group = projection.groups[originalEventID], group.isScheduled,
              (window.map { $0.availableAt >= group.root.occurredAt && $0.contains(retryAt ?? timestamp) }
                ?? ((retryAt ?? timestamp) < group.root.occurredAt.addingTimeInterval(20))) else {
            throw PendingRouteAmendment.Validation.unavailableDeparture
        }
        let expectedSequence = candidate.nextEventSequence
        var context = authority.context
        context?.navigationGeneration = eventID
        var events = try candidate.recordNavigationEvents(
            at: timestamp, elapsed: elapsed, entries: [(.pilot, .reachUndone(originalEventID: originalEventID))],
            eventIDs: [eventID], navigationState: .active
        )
        events[0].cockpitContext = context
        events[0].reachUndoWindow = window
        let schemaVersion = max(candidate.sourceSchemaVersion, window == nil ? 5 : 6)
        // Validate expiry, intervening actions and the complete original group before
        // promoting the recording or attempting any durable write.
        _ = try RouteBoundaryJournalProjection(recordingID: candidate.id, events: snapshot.events + events,
                                               schemaVersion: schemaVersion, originalLegIDs: flight.sourceLegIDs)
        candidate.sourceSchemaVersion = max(schemaVersion, candidate.sourceSchemaVersion)
        let transaction = FlightRouteTransaction(recordingID: candidate.id, expectedSequence: expectedSequence, events: events)
        let transition = CommittedNavigationTransition(flight: authority.flight, recording: candidate,
                                                       eventIDs: [eventID], cockpitContext: context)
        let committed = try await persistRouteWrite(transaction, transition: transition)
        lastRouteTransition = committed
        return committed
    }

    private func reconcileRouteWrite(_ transaction: FlightRouteTransaction) async throws -> Bool {
        do { return try await store.routeTransactionIsCommitted(transaction) }
        catch { throw EngineError.routeOutcomeUncertain }
    }

    private func publishRouteWrite(_ transition: CommittedNavigationTransition) -> CommittedNavigationTransition {
        flight = transition.flight
        recording = transition.recording
        cockpitContext = transition.cockpitContext
        unresolvedRouteWrite = nil
        return transition
    }

    private func requireResolvedRouteWrite() throws {
        guard pendingCompletion == nil else { throw EngineError.completionOutcomeUncertain }
        if let unresolvedRouteWrite {
            throw FlightRecordingStoreError.operationFailed(id: unresolvedRouteWrite.transaction.recordingID)
        }
    }

    func checkpoint(recordingID: UUID, at timestamp: Date) async throws {
        await acquireMutation()
        defer { releaseMutation() }
        try requireResolvedRouteWrite()
        guard recording?.id == recordingID, recording?.closure == nil else { return }
        try await store.updateRecoveryCheckpoint(recordingID: recordingID, at: timestamp)
        recording = recording?.restoringRecoveryCheckpoint(at: timestamp)
    }

    func expireRecoveryCheckpoint(recordingID: UUID, at timestamp: Date) async throws -> FlightRecording? {
        await acquireMutation()
        defer { releaseMutation() }
        try requireResolvedRouteWrite()
        guard var candidate = recording, candidate.id == recordingID, candidate.closure == nil else { return nil }
        let snapshot = try await store.readSnapshot(id: recordingID)
        let lastActivity = snapshot.latestDurableEvidenceAt
        guard snapshot.recording.closure == nil,
              timestamp.timeIntervalSince(lastActivity) >= candidate.recoveryWindowSeconds else { return nil }
        let event = try candidate.closeDuringRecovery(
            at: lastActivity, elapsed: .seconds(max(0, lastActivity.timeIntervalSince(candidate.startedAt))),
            cause: .recoveryExpired, eventID: UUID()
        )
        try await store.appendEvent(event, recordingID: recordingID, synchronize: true)
        guard let closure = candidate.closure else { return nil }
        try await store.close(id: recordingID, closure: closure)
        recording = candidate
        return candidate
    }

    private func commitExistingRecording(
        at timestamp: Date,
        elapsed: Duration,
        eventIDs: [UUID],
        context: RecordingCockpitContext?,
        selection: StartChecklistSelection,
        transition: @MainActor (inout Flight) throws -> (
            entries: [(RecordedFlightEvent.Origin, RecordedFlightEventPayload)],
            navigationState: RecordedNavigationState?
        )
    ) async throws -> CommittedNavigationTransition {
        guard var candidateRecording = recording else {
            throw FlightRecording.TransitionError.recordingAlreadyClosed
        }
        let currentFlight = flight
        let result = try await MainActor.run {
            var candidateFlight = currentFlight
            let output = try transition(&candidateFlight)
            return (candidateFlight, output)
        }
        let isRejoin: Bool
        if case .routeAmendmentRejoined? = result.1.entries.first?.1 {
            isRejoin = true
        } else {
            isRejoin = false
        }
        let expectedSequence = candidateRecording.nextEventSequence
        let ids = isRejoin ? Array(eventIDs.prefix(result.1.entries.count)) : eventIDs
        var events = try candidateRecording.recordNavigationEvents(
            at: timestamp,
            elapsed: elapsed,
            entries: result.1.entries,
            eventIDs: ids,
            navigationState: result.1.navigationState
        )
        let sourceContext = isRejoin && context?.navigationGeneration != cockpitContext?.navigationGeneration ? nil : context
        var capturedContext = await transitionContext(sourceContext, flight: result.0,
                                                       payload: events[0].payload, selection: selection)
        if isRejoin { capturedContext.navigationGeneration = events[0].id }
        for index in events.indices { events[index].cockpitContext = capturedContext }
        if isRejoin {
            let transaction = FlightRouteTransaction(
                recordingID: candidateRecording.id, expectedSequence: expectedSequence, events: events
            )
            let transition = CommittedNavigationTransition(
                flight: result.0, recording: candidateRecording, eventIDs: ids, cockpitContext: capturedContext
            )
            try await captureBoundaryUndoAuthority(eventID: events[0].id, prior: currentFlight, context: sourceContext)
            let committed = try await persistRouteWrite(transaction, transition: transition)
            lastRouteTransition = committed
            return committed
        }
        for (index, event) in events.enumerated() {
            try await store.appendEvent(
                event,
                recordingID: candidateRecording.id,
                synchronize: index == events.indices.last
            )
        }
        cockpitContext = capturedContext
        flight = result.0
        recording = candidateRecording
        return CommittedNavigationTransition(
            flight: result.0,
            recording: candidateRecording,
            eventIDs: events.map(\.id), cockpitContext: capturedContext
        )
    }

    private func acquireMutation() async {
        if mutationInProgress {
            await withCheckedContinuation { mutationWaiters.append($0) }
        } else { mutationInProgress = true }
    }

    private func releaseMutation() {
        if mutationWaiters.isEmpty { mutationInProgress = false }
        else { mutationWaiters.removeFirst().resume() }
    }

    private func transitionContext(
        _ supplied: RecordingCockpitContext?, flight: Flight,
        payload: RecordedFlightEventPayload, selection: StartChecklistSelection
    ) async -> RecordingCockpitContext {
        let prior = supplied ?? cockpitContext
        return await MainActor.run {
            var result = prior ?? RecordingCockpitContext(flightID: flight.id, checklists: [:], areDriftLinesVisible: true)
            switch payload {
            case .destinationIdentified(let legID), .amendmentDepartureIdentified(let legID, _), .waypointReached(let legID):
                result.checklists[legID]?.phaseState = .hiddenForPhase
            case .routeAmendmentActivated(let departure):
                result.checklists[departure.sourceLegID]?.phaseState = .hiddenForPhase
            case .routeAmendmentRejoined(let rejoin):
                result.checklists[rejoin.replacementLegID]?.phaseState = .hiddenForPhase
            default: break
            }
            if flight.legState == .active {
                result = result.starting(legID: flight.legIDs[flight.activeLegIndex], selection: selection)
            }
            result.navigationGeneration = UUID()
            return result
        }
    }

    @discardableResult
    func recordPresentation(_ context: RecordingCockpitContext, at timestamp: Date) async throws -> Bool {
        await acquireMutation()
        defer { releaseMutation() }
        try requireResolvedRouteWrite()
        let currentLegIDs = await flight.legIDs
        try context.validate(flightID: flight.id, legIDs: currentLegIDs)
        // Check after acquiring the gate: navigation may have committed while this
        // snapshot was queued, including an undo back to otherwise identical values.
        guard context.navigationGeneration == cockpitContext?.navigationGeneration else { return false }
        guard var candidate = recording else {
            cockpitContext = context
            return true
        }
        // Returning to an ended cockpit is presentation only. A queued UI snapshot
        // must not turn a successful ending into a checklist persistence error.
        guard candidate.closure == nil else { return true }
        guard context != cockpitContext else { return true }
        let elapsed = Duration.seconds(max(0, timestamp.timeIntervalSince(candidate.startedAt)))
        var events = try candidate.recordNavigationEvents(at: timestamp, elapsed: elapsed,
                                                          entries: [(.pilot, .cockpitPresentationChanged)], eventIDs: [UUID()])
        events[0].cockpitContext = context
        try await store.appendEvent(events[0], recordingID: candidate.id, synchronize: true)
        recording = candidate
        cockpitContext = context
        return true
    }

    private func appendOperationalEvent(
        _ payload: RecordedFlightEventPayload,
        origin: RecordedFlightEvent.Origin,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID,
        context: RecordingCockpitContext? = nil,
        navigationState: RecordedNavigationState? = nil
    ) async throws -> CommittedNavigationTransition {
        guard var candidateRecording = recording else {
            throw FlightRecording.TransitionError.recordingAlreadyClosed
        }
        var events = try candidateRecording.recordNavigationEvents(
            at: timestamp,
            elapsed: elapsed,
            entries: [(origin, payload)],
            eventIDs: [eventID],
            navigationState: navigationState
        )
        events[0].cockpitContext = context
        try await store.appendEvent(events[0], recordingID: candidateRecording.id, synchronize: true)
        if let context { cockpitContext = context }
        recording = candidateRecording
        return CommittedNavigationTransition(
            flight: flight,
            recording: candidateRecording,
            eventIDs: [eventID]
        )
    }

    func endManually(
        at timestamp: Date,
        elapsed: Duration,
        eventIDs: [UUID],
        forcedOutcome: FlightRecordingClosure.Outcome? = nil
    ) async throws -> FlightRecordingEngineSnapshot {
        await acquireMutation()
        defer { releaseMutation() }
        try requireResolvedRouteWrite()
        guard var candidate = recording else {
            throw FlightRecording.TransitionError.recordingAlreadyClosed
        }
        let events = try candidate.endManually(
            at: timestamp,
            elapsed: elapsed,
            eventIDs: eventIDs,
            forcedOutcome: forcedOutcome
        )
        for event in events {
            try await store.appendEvent(
                event,
                recordingID: candidate.id,
                synchronize: true
            )
        }
        guard let closure = candidate.closure else {
            throw FlightRecording.TransitionError.recordingAlreadyClosed
        }
        try await store.close(id: candidate.id, closure: closure)
        recording = candidate
        return snapshot()
    }

    func completeNavigation(
        flight completedFlight: Flight,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) async throws -> FlightRecordingEngineSnapshot {
        await acquireMutation()
        defer { releaseMutation() }
        try requireResolvedRouteWrite()
        let currentFlightID = flight.id
        let isReadyForCompletion = await MainActor.run {
            completedFlight.id == currentFlightID && completedFlight.legState == .completed
        }
        guard isReadyForCompletion, var candidate = recording else {
            throw EngineError.navigationNotReadyForCompletion
        }
        let event = try candidate.completeNavigation(
            at: timestamp,
            elapsed: elapsed,
            eventID: eventID
        )
        try await store.appendEvent(event, recordingID: candidate.id, synchronize: true)
        flight = completedFlight
        recording = candidate
        return snapshot()
    }

    func snapshot() -> FlightRecordingEngineSnapshot {
        FlightRecordingEngineSnapshot(
            flight: flight,
            recording: recording,
            storageDegradations: storageDegradations,
            phase: phaseDetector.snapshot,
            completionCandidate: recording?.closure == nil ? completionCandidate : nil,
            completionSuppressed: completionSuppressed,
            completionRequiresManualConfirmation: completionCandidate != nil && completionCandidateReceivedAt == nil,
            completionGeneration: completionGeneration,
            continuationEndingID: recording?.sourceSchemaVersion ?? 0 >= 8 && recording?.closure != nil
                ? lastCompletion?.record.operationID : nil
        )
    }

    private func expireCompletion(at time: Duration) {
        if let received = completionCandidateReceivedAt, time < received || time - received > .seconds(5) {
            invalidateCompletionCandidate()
        }
    }

    private func invalidateCompletionCandidate() {
        guard completionCandidateReceivedAt != nil else { return }
        // Revoke current authorization without erasing an unanswered reminder or suppression.
        completionCandidateReceivedAt = nil
        completionGeneration = UUID()
    }

    func commitCompletion(_ intent: FlightCompletionIntent, at monotonicTime: Duration, now: Date? = nil) async throws -> FlightRecordingEngineSnapshot {
        await acquireMutation()
        defer { releaseMutation() }
        expireCompletion(at: monotonicTime)
        if let lastCompletion, lastCompletion.record.operationID == intent.operationID {
            guard lastCompletion.record.action == intent.action, lastCompletion.record.flightID == intent.flightID,
                  lastCompletion.record.recordingID == intent.recordingID,
                  lastCompletion.record.generation == intent.generation,
                  lastCompletion.record.confirmedAt == intent.confirmedAt,
                  lastCompletion.record.correctedEndingID == intent.endingOperationID,
                  lastCompletion.record.candidate?.id == intent.candidateID || intent.action == .manualEnd || intent.action == .continueFlight else { throw EngineError.staleCompletion }
            return snapshot()
        }
        if let pendingCompletion {
            guard pendingCompletion.record.operationID == intent.operationID,
                  pendingCompletion.record.flightID == intent.flightID,
                  pendingCompletion.record.recordingID == intent.recordingID,
                  pendingCompletion.record.generation == intent.generation,
                  pendingCompletion.record.action == intent.action,
                  pendingCompletion.record.confirmedAt == intent.confirmedAt,
                  pendingCompletion.record.candidate?.id == intent.candidateID || intent.action == .manualEnd || intent.action == .continueFlight else {
                throw EngineError.completionOutcomeUncertain
            }
            guard pendingCompletion.record.correctedEndingID == intent.endingOperationID else { throw EngineError.staleCompletion }
            if try await store.completionIsCommitted(pendingCompletion) {
                return try publishCompletion(pendingCompletion)
            }
            guard intent.generation == completionGeneration,
                  intent.action == .manualEnd || intent.action == .continueFlight || intent.candidateID == completionCandidate?.id else {
                self.pendingCompletion = nil
                throw EngineError.staleCompletion
            }
            try validateContinuationTime(intent, now: now ?? intent.confirmedAt)
            return try await writeCompletion(pendingCompletion)
        }
        try requireResolvedRouteWrite()
        if intent.action == .continueFlight {
            guard let recording, recording.closure != nil, recording.sourceSchemaVersion >= 8,
                  intent.recordingID == recording.id, intent.flightID == recording.flightID,
                  intent.generation == completionGeneration,
                  intent.endingOperationID == lastCompletion?.record.operationID,
                  lastCompletion?.record.endsFlight == true else { throw EngineError.staleCompletion }
            try validateContinuationTime(intent, now: now ?? intent.confirmedAt)
            let correction = FlightCompletionRecord(operationID: intent.operationID,
                recordingID: recording.id, flightID: recording.flightID, generation: completionGeneration,
                expectedSequence: recording.nextEventSequence, action: .continueFlight,
                confirmedAt: intent.confirmedAt, confirmsNavigation: false, candidate: nil,
                correctedEndingID: intent.endingOperationID, captureSegmentID: UUID())
            return try await writeCompletion(.init(record: correction, startedAt: recording.startedAt))
        }
        guard let recording, recording.closure == nil, intent.recordingID == recording.id,
              intent.flightID == recording.flightID, intent.generation == completionGeneration,
              intent.action == .manualEnd || (intent.candidateID != nil && intent.candidateID == completionCandidate?.id),
              intent.action != .candidateAvailable,
              intent.action != .detectedEnd || completionCandidateReceivedAt != nil else { throw EngineError.staleCompletion }
        let record = FlightCompletionRecord(
            operationID: intent.operationID, recordingID: recording.id, flightID: recording.flightID,
            generation: completionGeneration, expectedSequence: recording.nextEventSequence, action: intent.action,
            confirmedAt: intent.confirmedAt,
            confirmsNavigation: intent.action != .keepRecording && recording.navigationState != .complete,
            candidate: intent.action == .manualEnd ? nil : completionCandidate
        )
        return try await writeCompletion(.init(record: record, startedAt: recording.startedAt))
    }

    private func validateContinuationTime(_ intent: FlightCompletionIntent, now: Date) throws {
        guard intent.action == .continueFlight else { return }
        guard let recording, let closure = recording.closure,
              now >= intent.confirmedAt, now >= closure.closedAt,
              now.timeIntervalSince(closure.closedAt) < recording.recoveryWindowSeconds else {
            throw EngineError.staleCompletion
        }
    }

    private func writeCompletion(_ transaction: FlightCompletionTransaction) async throws -> FlightRecordingEngineSnapshot {
        guard let recording else { throw EngineError.staleCompletion }
        _ = try transaction.record.applying(to: recording)
        pendingCompletion = transaction
        pendingCompletionIsAbsent = false
        do {
            try await store.synchronizeTrack(recordingID: recording.id)
            try await store.commitCompletion(transaction)
            return try publishCompletion(transaction)
        } catch {
            // A failed response may have installed the journal. Reconciliation establishes
            // directory/manifest durability before publishing success. If it cannot resolve
            // the outcome, retain this exact operation for Retry and suspend new writes.
            if let committed = try? await store.completionIsCommitted(transaction) {
                if committed { return try publishCompletion(transaction) }
                pendingCompletionIsAbsent = true
            }
            throw error
        }
    }

    private func publishCompletion(_ transaction: FlightCompletionTransaction) throws -> FlightRecordingEngineSnapshot {
        guard let recording else { throw EngineError.staleCompletion }
        self.recording = try transaction.record.applying(to: recording)
        self.recording?.sourceSchemaVersion = 8
        lastCompletion = transaction
        pendingCompletion = nil
        pendingCompletionIsAbsent = false
        if transaction.record.action == .keepRecording { completionSuppressed = true }
        if transaction.record.action == .continueFlight {
            isArmed = true
            detector = PhysicalFlightDetector(policy: detectorPolicySnapshot.policy)
            phaseDetector = FlightPhaseDetector(entryPolicy: detectorPolicySnapshot.policy)
            completionCandidate = nil
            completionCandidateReceivedAt = nil
            completionSuppressed = false
            completionGeneration = UUID()
            rollingBuffer.removeAll()
            deliveredSamples.removeAll()
            activeSegmentID = transaction.record.captureSegmentID
            segmentNeedsReopening = false
            lastPhysicalTransitionEventID = nil
            latestRelativeBarometricAltitude = nil
            latestDeviceHeading = nil
            barometricAltitudeAnchorOffsetMeters = nil
        }
        if transaction.record.endsFlight {
            isArmed = false
            invalidateCompletionCandidate()
        }
        return snapshot()
    }

#if DEBUG
    /// Only synthetic callers can supply candidate authority before #273 release.
    func refreshCompletionFixture(at time: Duration) {
        if completionCandidateReceivedAt != nil { completionCandidateReceivedAt = time }
        if phaseDetector.snapshot.phase == .stopped {
            var phase = phaseDetector.snapshot
            phase.receivedAt = time
            phaseDetector.installSnapshotForTesting(phase)
        }
    }

    func completeNavigationForTesting(at date: Date) async throws {
        await acquireMutation()
        defer { releaseMutation() }
        guard var recording else { throw EngineError.staleCompletion }
        let event = try recording.completeNavigation(at: date, elapsed: .seconds(date.timeIntervalSince(recording.startedAt)), eventID: UUID())
        try await store.appendEvent(event, recordingID: recording.id, synchronize: true)
        self.recording = recording
    }

    func installCompletionCandidateForTesting(_ candidate: FlightCompletionRecord.Candidate, receivedAt: Duration) async throws {
        await acquireMutation()
        defer { releaseMutation() }
        try requireResolvedRouteWrite()
        guard let recording, recording.closure == nil else { throw EngineError.staleCompletion }
        let record = FlightCompletionRecord(operationID: UUID(), recordingID: recording.id,
            flightID: recording.flightID, generation: completionGeneration, expectedSequence: recording.nextEventSequence,
            action: .candidateAvailable, confirmedAt: candidate.stopConfirmedAt, confirmsNavigation: false, candidate: candidate)
        _ = try await writeCompletion(.init(record: record, startedAt: recording.startedAt))
        completionCandidate = candidate
        completionCandidateReceivedAt = receivedAt
        completionSuppressed = false
        if self.recording?.navigationState == .complete, let current = self.recording {
            let ending = FlightCompletionRecord(operationID: UUID(), recordingID: current.id,
                flightID: current.flightID, generation: completionGeneration, expectedSequence: current.nextEventSequence,
                action: .detectedEnd, confirmedAt: candidate.stopConfirmedAt, confirmsNavigation: false, candidate: candidate)
            _ = try await writeCompletion(.init(record: ending, startedAt: current.startedAt))
        }
    }
#endif
}
