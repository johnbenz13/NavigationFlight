import Foundation
import Observation

nonisolated struct RecoveryCandidate: Equatable, Sendable, Identifiable {
    let recordingID: UUID
    let flightPlanTitle: String
    let startedAt: Date
    let lastActivityAt: Date?
    let expiresAt: Date?

    var id: UUID { recordingID }

    init(
        recordingID: UUID,
        flightPlanTitle: String,
        startedAt: Date,
        lastActivityAt: Date? = nil,
        expiresAt: Date? = nil
    ) {
        self.recordingID = recordingID
        self.flightPlanTitle = flightPlanTitle
        self.startedAt = startedAt
        self.lastActivityAt = lastActivityAt
        self.expiresAt = expiresAt
    }
}

nonisolated enum UnavailableRecoveryPackage: Equatable, Sendable {
    case unsupported(id: UUID, schemaVersion: Int)
    case corrupt(id: UUID?)
}

nonisolated enum FlightRecoveryState: Equatable, Sendable {
    case loading
    case none
    case single(RecoveryCandidate)
    case selectionRequired([RecoveryCandidate])
    case reconciledExpired(count: Int)
    case unsupported(UnavailableRecoveryPackage)
    case failure(UnavailableRecoveryPackage)
    case amendmentUnavailable(RecoveryCandidate, routeName: String)
}

nonisolated struct RecoveredFlight: Equatable, Sendable {
    let flightPlan: FlightPlan
    let flight: Flight
    let recording: FlightRecording
    var cockpitContext: RecordingCockpitContext? = nil
    var lastAmendmentSequence: UInt64? = nil
    var cancelledAmendmentOperations: [UUID: UInt64] = [:]
}

nonisolated enum FlightRecoveryError: Error, Equatable, Sendable {
    case missingFlightPlanSnapshot
    case invalidFlightPlanSnapshot
    case invalidJournal
    case recoveryExpired
}

@MainActor
@Observable
final class FlightRecoveryCoordinator {
    private let store: any FlightRecordingStore
    private let monotonicUptime: () -> TimeInterval
    private let now: () -> Date
    private let defaultRecoveryWindow: TimeInterval
    private var bootstrapUptime: TimeInterval?
    private var persistedElapsedByRecordingID: [UUID: Duration] = [:]

    private(set) var state: FlightRecoveryState = .loading
    private(set) var unavailablePackages: [UnavailableRecoveryPackage] = []
    private(set) var selectedRecordingID: UUID?

    init(
        store: any FlightRecordingStore,
        monotonicUptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
        now: @escaping () -> Date = Date.init,
        defaultRecoveryWindow: TimeInterval = 300
    ) {
        self.store = store
        self.monotonicUptime = monotonicUptime
        self.now = now
        self.defaultRecoveryWindow = defaultRecoveryWindow
    }

    func bootstrap() async {
        let packages = await store.packages()
        bootstrapUptime = monotonicUptime()
        persistedElapsedByRecordingID = packages.reduce(into: [:]) { elapsedByID, result in
            guard case .available(let snapshot) = result,
                  snapshot.recording.closure == nil else { return }
            elapsedByID[snapshot.recording.id] = snapshot.events.map(\.elapsed).max() ?? .zero
        }
        var candidates: [RecoveryCandidate] = []
        var invalidAvailablePackages: [UnavailableRecoveryPackage] = []
        var expiredCount = 0
        var unavailableAmendments: [(RecoveryCandidate, String)] = []
        for result in packages {
            guard case .available(let snapshot) = result,
                  snapshot.recording.closure == nil else { continue }
            do {
                let evidenceAt = snapshot.latestDurableEvidenceAt
                guard evidenceAt <= now() else {
                    invalidAvailablePackages.append(.corrupt(id: snapshot.recording.id))
                    continue
                }
                guard now().timeIntervalSince(evidenceAt) < recoveryWindow(for: snapshot.recording) else {
                    try await closeForRecovery(
                        snapshot: snapshot,
                        at: evidenceAt,
                        cause: .recoveryExpired
                    )
                    expiredCount += 1
                    continue
                }
                candidates.append(try validatedCandidate(for: snapshot))
            } catch {
                if let amendment = snapshot.events.compactMap({ event -> PendingRouteAmendment? in
                    if case .pendingRouteAmendmentConfirmed(let amendment) = event.payload { return amendment }
                    return nil
                }).first {
                    let candidate = RecoveryCandidate(
                        recordingID: snapshot.recording.id,
                        flightPlanTitle: snapshot.recording.flightPlanSnapshot.title,
                        startedAt: snapshot.recording.startedAt
                    )
                    let name = amendment.replacementLegs.last.flatMap { last in
                        amendment.departureStop.map { RouteAmendmentRoute.legName(from: $0.name, to: last.to.name) }
                    } ?? candidate.flightPlanTitle
                    unavailableAmendments.append((candidate, name))
                } else {
                    invalidAvailablePackages.append(.corrupt(id: snapshot.recording.id))
                }
            }
        }
        candidates.sort { lhs, rhs in
            if lhs.startedAt != rhs.startedAt { return lhs.startedAt > rhs.startedAt }
            return lhs.recordingID.uuidString < rhs.recordingID.uuidString
        }

        unavailablePackages = packages.compactMap { result in
            guard case .unsupported(let id, let schemaVersion) = result else { return nil }
            return .unsupported(id: id, schemaVersion: schemaVersion)
        } + packages.compactMap { result in
            guard case .corrupt(let id) = result else { return nil }
            return .corrupt(id: id)
        } + invalidAvailablePackages
        selectedRecordingID = nil
        if candidates.isEmpty, let unavailable = unavailableAmendments.max(by: { $0.0.startedAt < $1.0.startedAt }) {
            state = .amendmentUnavailable(unavailable.0, routeName: unavailable.1)
            return
        }
        switch candidates.count {
        case 0:
            if expiredCount > 0 {
                state = .reconciledExpired(count: expiredCount)
            } else if let unsupported = unavailablePackages.first(where: {
                if case .unsupported = $0 { return true }
                return false
            }) {
                state = .unsupported(unsupported)
            } else if let corrupt = unavailablePackages.first {
                state = .failure(corrupt)
            } else {
                state = .none
            }
        case 1:
            state = .single(candidates[0])
        default:
            state = .selectionRequired(candidates)
        }
    }

    private func recoveryWindow(for recording: FlightRecording) -> TimeInterval {
        recording.recoveryWindowSeconds > 0
            ? recording.recoveryWindowSeconds
            : defaultRecoveryWindow
    }

    private func closeForRecovery(
        snapshot: FlightRecordingReadSnapshot,
        at timestamp: Date,
        cause: FlightRecordingClosure.Cause
    ) async throws {
        if let last = snapshot.events.last,
           last.payload == .recordingClosed(outcome: .incomplete, cause: cause) {
            try await store.close(
                id: snapshot.recording.id,
                closure: FlightRecordingClosure(
                    outcome: .incomplete,
                    cause: cause,
                    closedAt: last.occurredAt,
                    elapsed: last.elapsed,
                    landingEvidenceAvailable: false
                )
            )
            return
        }
        var recording = snapshot.recording
        let elapsed = Duration.seconds(max(0, timestamp.timeIntervalSince(recording.startedAt)))
        let event = try recording.closeDuringRecovery(
            at: timestamp,
            elapsed: elapsed,
            cause: cause,
            eventID: UUID()
        )
        try await store.appendEvent(event, recordingID: recording.id, synchronize: true)
        guard let closure = recording.closure else {
            throw FlightRecordingStoreError.operationFailed(id: recording.id)
        }
        try await store.close(id: recording.id, closure: closure)
    }

    private func validatedCandidate(
        for snapshot: FlightRecordingReadSnapshot
    ) throws -> RecoveryCandidate {
        guard let sourceData = snapshot.recording.flightPlanSnapshot.sourceData else {
            throw FlightRecoveryError.missingFlightPlanSnapshot
        }
        let flightPlan: FlightPlan
        do {
            flightPlan = try FPLNavDecoder().decode(sourceData)
        } catch {
            throw FlightRecoveryError.invalidFlightPlanSnapshot
        }
        _ = try replayFlight(snapshot: snapshot, flightPlan: flightPlan)
        return RecoveryCandidate(
            recordingID: snapshot.recording.id,
            flightPlanTitle: snapshot.recording.flightPlanSnapshot.title,
            startedAt: snapshot.recording.startedAt,
            lastActivityAt: snapshot.latestDurableEvidenceAt,
            expiresAt: snapshot.latestDurableEvidenceAt.addingTimeInterval(
                recoveryWindow(for: snapshot.recording)
            )
        )
    }

    func dismissUnavailableRecovery() {
        state = .none
        selectedRecordingID = nil
    }

    func rebasedElapsed(for id: UUID) -> Duration {
        let persisted = persistedElapsedByRecordingID[id] ?? .zero
        guard let bootstrapUptime else { return persisted }
        return persisted + .seconds(max(0, monotonicUptime() - bootstrapUptime))
    }

    func endAsIncomplete(
        id: UUID,
        at timestamp: Date,
        elapsed: Duration,
        eventIDs: [UUID]
    ) async throws {
        let snapshot = try await store.readSnapshot(id: id)
        if snapshot.events.last?.payload == .recordingClosed(outcome: .incomplete, cause: .endedDuringRecovery) {
            try await closeForRecovery(snapshot: snapshot, at: timestamp, cause: .endedDuringRecovery)
            await bootstrap()
            return
        }
        var recording = snapshot.recording
        guard eventIDs.count == 2, let eventID = eventIDs.first else {
            throw FlightRecording.TransitionError.invalidEventIdentifierCount
        }
        let event = try recording.closeDuringRecovery(
            at: timestamp,
            elapsed: elapsed,
            cause: .endedDuringRecovery,
            eventID: eventID
        )
        try await store.appendEvent(event, recordingID: id, synchronize: true)
        guard let closure = recording.closure else {
            throw FlightRecordingStoreError.operationFailed(id: id)
        }
        try await store.close(id: id, closure: closure)
        await bootstrap()
    }

    func continueFlight(
        id: UUID,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) async throws -> RecoveredFlight {
        let snapshot = try await store.readSnapshot(id: id)
        let evidenceAt = snapshot.latestDurableEvidenceAt
        guard evidenceAt <= now(), now().timeIntervalSince(evidenceAt) < recoveryWindow(for: snapshot.recording) else {
            if evidenceAt <= now() {
                try await closeForRecovery(snapshot: snapshot, at: evidenceAt, cause: .recoveryExpired)
            }
            throw FlightRecoveryError.recoveryExpired
        }
        guard let sourceData = snapshot.recording.flightPlanSnapshot.sourceData else {
            throw FlightRecoveryError.missingFlightPlanSnapshot
        }
        let flightPlan: FlightPlan
        do {
            flightPlan = try FPLNavDecoder().decode(sourceData)
        } catch {
            throw FlightRecoveryError.invalidFlightPlanSnapshot
        }
        let flight = try replayFlight(snapshot: snapshot, flightPlan: flightPlan)
        var recording = snapshot.recording
        if recording.navigationState != .complete {
            let navigationState: RecordedNavigationState = switch flight.legState {
            case .active: .active
            case .ready: .ready
            case .completed: .reachedFinalWaypoint
            }
            recording = recording.restoring(navigationState: navigationState, nextEventSequence: recording.nextEventSequence)
        }
        let event = try recording.recordRecoveryContinuation(
            at: timestamp,
            elapsed: elapsed,
            eventID: eventID
        )
        try await store.appendEvent(event, recordingID: id, synchronize: true)
        for result in await store.packages() {
            guard case .available(let other) = result,
                  other.recording.id != id,
                  other.recording.closure == nil else { continue }
            try await closeForRecovery(
                snapshot: other,
                at: other.latestDurableEvidenceAt,
                cause: .supersededDuringRecovery
            )
        }
        state = .none
        selectedRecordingID = nil
        return RecoveredFlight(
            flightPlan: flightPlan,
            flight: flight,
            recording: recording,
            cockpitContext: try replayCockpitContext(snapshot: snapshot, flight: flight),
            lastAmendmentSequence: snapshot.events.compactMap { event -> UInt64? in
                switch event.payload {
                case .pendingRouteAmendmentConfirmed, .pendingRouteAmendmentReplaced,
                     .pendingRouteAmendmentCancelled, .routeAmendmentActivated, .routeAmendmentRejoined:
                    event.sequence
                default: nil
                }
            }.max(),
            cancelledAmendmentOperations: Dictionary(uniqueKeysWithValues: snapshot.events.compactMap { event in
                if case .pendingRouteAmendmentCancelled = event.payload { return (event.id, event.sequence) }
                return nil
            })
        )
    }

    func endAllAsIncomplete() async throws {
        for result in await store.packages() {
            guard case .available(let snapshot) = result,
                  snapshot.recording.closure == nil else { continue }
            try await closeForRecovery(
                snapshot: snapshot,
                at: snapshot.latestDurableEvidenceAt,
                cause: .endedDuringRecovery
            )
        }
        state = .none
        selectedRecordingID = nil
    }

    private func replayFlight(
        snapshot: FlightRecordingReadSnapshot,
        flightPlan: FlightPlan
    ) throws -> Flight {
        guard snapshot.recording.flightPlanSnapshot.id == flightPlan.id,
              snapshot.recording.flightPlanSnapshot.legIDs == flightPlan.legs.map(\.id),
              flightPlan.plannedNavigation.plannedNavigation != nil else {
            throw FlightRecoveryError.invalidFlightPlanSnapshot
        }
        let undoneEventIDs = try replayUndoLinks(in: snapshot, originalLegIDs: flightPlan.legs.map(\.id))
        let firstStartedLegID = snapshot.events.lazy.compactMap { event -> UUID? in
            guard case .legStarted(let legID) = event.payload else { return nil }
            return legID
        }.first
        let initialIndex = firstStartedLegID.flatMap { id in
            flightPlan.legs.firstIndex { $0.id == id }
        } ?? 0
        let capturedMode = snapshot.events.lazy.compactMap { event -> NavigationMode? in
            if case .pendingRouteAmendmentConfirmed(let amendment) = event.payload { return amendment.executionMode }
            return nil
        }.first
        var flight = Flight(
            id: snapshot.recording.flightID,
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: initialIndex,
            executionMode: capturedMode ?? .noWind,
            progressionPolicy: snapshot.recording.recordedProgression == .manual ? .manualNextLeg : .automaticNextLeg
        )
        do {
            var routeEvidenceIDs = Set<UUID>()
            for (index, event) in snapshot.events.enumerated()
            where !undoneEventIDs.contains(event.id) && !routeEvidenceIDs.contains(event.id) {
                switch event.payload {
                case .legStarted(let legID):
                    guard let index = flight.legIDs.firstIndex(of: legID) else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    if flight.legState == .ready, flight.activeLegIndex != index {
                        try flight.selectReadyLeg(index: index, mode: flight.executionMode)
                    }
                    if flight.legState == .ready {
                        try flight.startLeg(at: event.occurredAt)
                    }
                case .pendingRouteAmendmentConfirmed(let amendment):
                    guard event.id == amendment.id, event.origin == .pilot else { throw FlightRecoveryError.invalidJournal }
                    try flight.installPendingAmendment(amendment, in: flightPlan)
                case .pendingRouteAmendmentReplaced(let previousID, let amendment):
                    guard event.id == amendment.id, event.origin == .pilot else { throw FlightRecoveryError.invalidJournal }
                    try flight.installPendingAmendment(amendment, in: flightPlan, replacing: previousID)
                case .pendingRouteAmendmentCancelled(let pendingID, let report, _):
                    guard event.origin == .pilot else { throw FlightRecoveryError.invalidJournal }
                    if let report {
                        try flight.cancelForOriginalDestination(report, in: flightPlan)
                    } else {
                        try flight.cancelPendingAmendment(id: pendingID)
                    }
                case .routeAmendmentActivated(let departure):
                    guard let pending = flight.pendingRouteAmendment, pending.id == departure.amendmentID else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    let immediate = pending.startsImmediately == true
                    let companions = RecordedFlightEventPayload.routeActivationCompanions(departure, immediate: immediate)
                    let firstIndex = immediate ? index - 1 : index
                    guard firstIndex >= 0, index + companions.count < snapshot.events.count else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    let events = Array(snapshot.events[firstIndex...(index + companions.count)])
                    try FlightRouteTransaction(
                        recordingID: snapshot.recording.id, expectedSequence: events[0].sequence, events: events
                    ).validate()
                    let evidence = events.suffix(companions.count)
                    guard evidence.allSatisfy({ !undoneEventIDs.contains($0.id) }) else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    routeEvidenceIDs.formUnion(evidence.map(\.id))
                    _ = try flight.activateAmendment(
                        id: departure.amendmentID, expectedLegID: departure.sourceLegID,
                        targetID: departure.targetID, at: event.occurredAt, replaying: departure
                    )
                case .routeAmendmentRejoined(let rejoin):
                    let companionCount = RecordedFlightEventPayload.rejoinCompanions(rejoin).count
                    guard flight.amendmentRejoin == rejoin, index + companionCount < snapshot.events.count else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    let events = Array(snapshot.events[index...(index + companionCount)])
                    try FlightRouteTransaction(
                        recordingID: snapshot.recording.id, expectedSequence: event.sequence, events: events
                    ).validate()
                    let evidence = events.dropFirst()
                    guard evidence.allSatisfy({ !undoneEventIDs.contains($0.id) }) else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    routeEvidenceIDs.formUnion(evidence.map(\.id))
                    try flight.reachCurrentWaypoint(at: event.occurredAt)
                case .amendmentDepartureIdentified(let legID, let targetID):
                    guard flight.legIDs[flight.activeLegIndex] == legID,
                          flight.activePartwayDeparture?.departureStop?.id == targetID else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    try flight.identifyDestination(at: event.occurredAt)
                case .destinationIdentified(let legID):
                    guard flight.legIDs[flight.activeLegIndex] == legID, flight.activePartwayDeparture == nil else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    try flight.identifyDestination(at: event.occurredAt)
                case .identificationPointReached(let key):
                    try flight.reachIdentificationPoint(
                        key: key,
                        orderedActiveLegPointKeys: flight.orderedIdentificationPointKeys(in: flightPlan),
                        at: event.occurredAt
                    )
                case .waypointReached(let legID):
                    guard !flight.awaitsAmendmentRejoin, flight.activeLegID == legID else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    try flight.reachCurrentWaypoint(
                        orderedActiveLegPointKeys: flight.orderedIdentificationPointKeys(in: flightPlan),
                        at: event.occurredAt
                    )
                case .etaRevised(let target, let priorSeconds, let committedSeconds):
                    flight.initializePilotETA(
                        targetKey: target,
                        plannedElapsedSeconds: priorSeconds ?? committedSeconds
                    )
                    if priorSeconds != nil { flight.beginEditingPilotETA(targetKey: target) }
                    let draft = flight.pilotETAState(targetKey: target)?.draftSeconds ?? committedSeconds
                    flight.adjustPilotETA(targetKey: target, by: committedSeconds - draft)
                    _ = flight.commitPilotETA(targetKey: target)
                case .headingRevised(let legID, let priorDegrees, let committedDegrees):
                    guard flight.legIDs[flight.activeLegIndex] == legID else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    flight.openPilotHeadingEditor(baselineDegrees: priorDegrees)
                    let draft = flight.pilotHeadingState(for: legID)?.draftDegrees ?? committedDegrees
                    flight.adjustPilotHeading(by: committedDegrees - draft)
                    flight.commitPilotHeading()
                case .cockpitPresentationChanged, .recordingStarted, .automaticNextLegTransition, .finalWaypointReached,
                     .automaticLegRecovery, .reachUndone, .positionCheckRequested,
                     .positionCheckEnded, .storageDegraded, .locationAvailabilityChanged,
                     .physicalStateChanged, .physicalStateCorrected, .navigationCompleted,
                     .recoveryContinued, .manualEnd, .recordingClosed:
                    break
                }
            }
        } catch let error as FlightRecoveryError {
            throw error
        } catch {
            throw FlightRecoveryError.invalidJournal
        }
        guard flight.pendingRouteAmendment?.startsImmediately != true else {
            throw FlightRecoveryError.invalidJournal
        }
        _ = try replayCockpitContext(snapshot: snapshot, flight: flight)
        return flight
    }

    private func replayUndoLinks(in snapshot: FlightRecordingReadSnapshot, originalLegIDs: [UUID]) throws -> Set<UUID> {
        let events = snapshot.events
        let hasAmendment = events.contains {
            if case .pendingRouteAmendmentConfirmed = $0.payload { return true }
            return false
        }
        if !hasAmendment {
            return Set(events.compactMap { event in
                guard case .reachUndone(let target) = event.payload else { return nil }
                return target
            })
        }

        var seen = Set<UUID>()
        var candidateReaches = Set<UUID>()
        var departureArrivalEvidence: (legID: UUID, sequence: UInt64)?
        var undone = Set<UUID>()
        var linkedCancellations: [UUID: UUID] = [:]
        for (index, event) in events.enumerated() {
            guard seen.insert(event.id).inserted else { throw FlightRecoveryError.invalidJournal }
            switch event.payload {
            case .waypointReached(let legID):
                if departureArrivalEvidence?.legID != legID || departureArrivalEvidence?.sequence != event.sequence {
                    candidateReaches.insert(event.id)
                }
            case .identificationPointReached:
                candidateReaches.insert(event.id)
            case .routeAmendmentActivated(let departure):
                candidateReaches.removeAll()
                if departure.recordedOriginalArrival {
                    departureArrivalEvidence = (departure.sourceLegID, event.sequence + 1)
                }
            case .routeAmendmentRejoined(let rejoin):
                candidateReaches.removeAll()
                departureArrivalEvidence = (rejoin.replacementLegID, event.sequence + 1)
            case .pendingRouteAmendmentConfirmed, .pendingRouteAmendmentReplaced:
                candidateReaches.removeAll()
            case .pendingRouteAmendmentCancelled(let pendingID, let report, let reachEventID):
                candidateReaches.removeAll()
                if let report, let reachEventID {
                    guard report.amendmentID == pendingID,
                          let legIndex = originalLegIDs.firstIndex(of: report.legID) else {
                        throw FlightRecoveryError.invalidJournal
                    }
                    let successorIndex = legIndex + 1
                    let progression: RecordedFlightEventPayload?
                    if !originalLegIDs.indices.contains(successorIndex) {
                        progression = .finalWaypointReached(legID: report.legID)
                    } else if snapshot.recording.recordedProgression == .automatic {
                        progression = .automaticNextLegTransition(fromLegID: report.legID, toLegID: originalLegIDs[successorIndex])
                    } else {
                        progression = nil
                    }
                    let group = Array(events.dropFirst(index).prefix(progression == nil ? 2 : 3))
                    let transaction = FlightRouteTransaction(
                        recordingID: snapshot.recording.id, expectedSequence: event.sequence, events: group
                    )
                    do { try transaction.validate() }
                    catch { throw FlightRecoveryError.invalidJournal }
                    if let progression, group.last?.payload != progression { throw FlightRecoveryError.invalidJournal }
                    linkedCancellations[reachEventID] = event.id
                } else if report != nil || reachEventID != nil {
                    throw FlightRecoveryError.invalidJournal
                }
            case .reachUndone(let target):
                guard candidateReaches.remove(target) != nil else { throw FlightRecoveryError.invalidJournal }
                undone.insert(target)
                if let cancellation = linkedCancellations[target] { undone.insert(cancellation) }
            default:
                break
            }
        }
        return undone
    }

    private func replayCockpitContext(snapshot: FlightRecordingReadSnapshot, flight: Flight) throws -> RecordingCockpitContext? {
        var result: RecordingCockpitContext?
        for event in snapshot.events {
            if let context = event.cockpitContext {
                try context.validate(flightID: flight.id, legIDs: flight.legIDs)
                switch event.payload {
                case .legStarted(let legID):
                    guard context.checklists[legID] != nil else { throw FlightRecoveryError.invalidJournal }
                case .automaticNextLegTransition(_, let successorID):
                    guard context.checklists[successorID] != nil else { throw FlightRecoveryError.invalidJournal }
                default: break
                }
                result = context
            } else if snapshot.recording.sourceSchemaVersion >= 3,
                      event.sequence >= snapshot.recording.cockpitContextStartSequence {
                switch event.payload {
                case .legStarted, .waypointReached, .reachUndone, .destinationIdentified, .cockpitPresentationChanged,
                     .pendingRouteAmendmentConfirmed, .pendingRouteAmendmentReplaced, .pendingRouteAmendmentCancelled,
                     .amendmentDepartureIdentified, .routeAmendmentActivated, .routeAmendmentRejoined:
                    throw FlightRecoveryError.invalidJournal
                default: break
                }
            }
        }
        if let result, flight.legState == .active {
            guard result.checklists[flight.legIDs[flight.activeLegIndex]] != nil else {
                throw FlightRecoveryError.invalidJournal
            }
        }
        return result
    }

}
