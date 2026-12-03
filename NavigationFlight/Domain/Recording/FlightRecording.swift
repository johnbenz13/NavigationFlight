import Foundation

nonisolated struct RecordedFlightPlanSnapshot: Equatable, Sendable {
    let id: UUID
    let title: String
    let legIDs: [UUID]
    let sourceData: Data?

    init(
        id: UUID,
        title: String,
        legIDs: [UUID],
        sourceData: Data? = nil
    ) {
        self.id = id
        self.title = title
        self.legIDs = legIDs
        self.sourceData = sourceData
    }
}

nonisolated enum RecordedNavigationState: Equatable, Sendable {
    case ready
    case active
    case reachedFinalWaypoint
    case complete
}

nonisolated enum GPSCoverageState: Equatable, Sendable {
    case available
    case partial
    case unavailable
}

nonisolated struct FlightRecordingClosure: Equatable, Sendable {
    enum Outcome: Equatable, Sendable {
        case complete
        case incomplete
    }

    enum Cause: Equatable, Sendable {
        case automatic
        case manual
        case recoveryExpired
        case endedDuringRecovery
        case supersededDuringRecovery
    }

    let outcome: Outcome
    let cause: Cause
    let closedAt: Date
    let elapsed: Duration
    let landingEvidenceAvailable: Bool
}

nonisolated struct FlightRecordingPromotion: Equatable, Sendable {
    var recording: FlightRecording
    var events: [RecordedFlightEvent]
}

nonisolated struct FlightRecording: Equatable, Sendable, Identifiable {
    enum TransitionError: Error, Equatable, Sendable {
        case invalidEventIdentifierCount
        case legNotInFlightPlan(UUID)
        case navigationAlreadyActive
        case recordingAlreadyClosed
        case physicalStopRequired
        case timestampPrecedesStart
    }

    var recordedProgression: AppPreferences.Progression = .automatic
    var sourceSchemaVersion = 2
    var cockpitContextStartSequence: UInt64 = 0
    let id: UUID
    let flightID: UUID
    let flightPlanSnapshot: RecordedFlightPlanSnapshot
    let startedAt: Date
    private(set) var physicalState: PhysicalFlightState
    private(set) var navigationState: RecordedNavigationState
    private(set) var gpsCoverage: GPSCoverageState
    private(set) var closure: FlightRecordingClosure?
    private(set) var nextEventSequence: UInt64
    private(set) var recoveryWindowSeconds: TimeInterval = 300
    private(set) var lastRecoveryCheckpointAt: Date? = nil

    static func promoteForStartLeg(
        id: UUID,
        flightID: UUID,
        flightPlanSnapshot: RecordedFlightPlanSnapshot,
        legID: UUID,
        startedAt: Date,
        eventIDs: [UUID],
        recoveryWindowSeconds: TimeInterval = 300
    ) throws -> FlightRecordingPromotion {
        guard eventIDs.count == 2 else { throw TransitionError.invalidEventIdentifierCount }
        var recording = FlightRecording(
            id: id,
            flightID: flightID,
            flightPlanSnapshot: flightPlanSnapshot,
            startedAt: startedAt,
            physicalState: .unavailable,
            navigationState: .ready,
            gpsCoverage: .unavailable,
            closure: nil,
            nextEventSequence: 0,
            recoveryWindowSeconds: recoveryWindowSeconds
        )
        let recordingStarted = recording.makeEvent(
            id: eventIDs[0],
            occurredAt: startedAt,
            elapsed: .zero,
            origin: .pilot,
            payload: .recordingStarted(cause: .startLegWithoutLocation)
        )
        let legStarted = try recording.startLeg(
            legID: legID,
            at: startedAt,
            elapsed: .zero,
            eventID: eventIDs[1]
        )
        return FlightRecordingPromotion(
            recording: recording,
            events: [recordingStarted, legStarted]
        )
    }

    static func promoteAutomatically(
        id: UUID,
        flightID: UUID,
        flightPlanSnapshot: RecordedFlightPlanSnapshot,
        startedAt: Date,
        promotedAt: Date,
        partial: Bool,
        eventID: UUID,
        recoveryWindowSeconds: TimeInterval = 300
    ) -> FlightRecordingPromotion {
        var recording = FlightRecording(
            id: id,
            flightID: flightID,
            flightPlanSnapshot: flightPlanSnapshot,
            startedAt: startedAt,
            physicalState: .airborne,
            navigationState: .ready,
            gpsCoverage: .available,
            closure: nil,
            nextEventSequence: 0,
            recoveryWindowSeconds: recoveryWindowSeconds
        )
        let elapsed = Duration.seconds(max(0, promotedAt.timeIntervalSince(startedAt)))
        let event = recording.makeEvent(
            id: eventID,
            occurredAt: promotedAt,
            elapsed: elapsed,
            origin: .system,
            payload: .recordingStarted(cause: partial ? .partialStart : .automaticTakeoff)
        )
        return FlightRecordingPromotion(recording: recording, events: [event])
    }

    mutating func startLeg(
        legID: UUID,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID,
        operationalLegIDs: [UUID]? = nil
    ) throws -> RecordedFlightEvent {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard navigationState == .ready else { throw TransitionError.navigationAlreadyActive }
        guard (operationalLegIDs ?? flightPlanSnapshot.legIDs).contains(legID) else {
            throw TransitionError.legNotInFlightPlan(legID)
        }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }

        navigationState = .active
        return makeEvent(
            id: eventID,
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .pilot,
            payload: .legStarted(legID: legID)
        )
    }

    mutating func endManually(
        at timestamp: Date,
        elapsed: Duration,
        eventIDs: [UUID],
        forcedOutcome: FlightRecordingClosure.Outcome? = nil
    ) throws -> [RecordedFlightEvent] {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard eventIDs.count == 2 else { throw TransitionError.invalidEventIdentifierCount }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }

        let manualEnd = makeEvent(
            id: eventIDs[0],
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .pilot,
            payload: .manualEnd
        )
        let landingEvidenceAvailable = physicalState == .landedAwaitingStop || physicalState == .stopped
        let isActionOnly = gpsCoverage == .unavailable
        let closure = FlightRecordingClosure(
            outcome: forcedOutcome ?? (
                navigationState == .complete && (landingEvidenceAvailable || isActionOnly)
                    ? .complete
                    : .incomplete
            ),
            cause: .manual,
            closedAt: timestamp,
            elapsed: elapsed,
            landingEvidenceAvailable: landingEvidenceAvailable
        )
        let closed = makeEvent(
            id: eventIDs[1],
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .system,
            payload: .recordingClosed(outcome: closure.outcome, cause: closure.cause)
        )
        self.closure = closure
        return [manualEnd, closed]
    }

    mutating func recordRecoveryContinuation(
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) throws -> RecordedFlightEvent {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }
        return makeEvent(
            id: eventID,
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .recovery,
            payload: .recoveryContinued
        )
    }

    mutating func closeDuringRecovery(
        at timestamp: Date,
        elapsed: Duration,
        cause: FlightRecordingClosure.Cause,
        eventID: UUID
    ) throws -> RecordedFlightEvent {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }
        let closure = FlightRecordingClosure(
            outcome: .incomplete,
            cause: cause,
            closedAt: timestamp,
            elapsed: elapsed,
            landingEvidenceAvailable: false
        )
        let event = makeEvent(
            id: eventID,
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .system,
            payload: .recordingClosed(outcome: .incomplete, cause: cause)
        )
        self.closure = closure
        return event
    }

    mutating func recordPhysicalTransition(
        to state: PhysicalFlightState,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) throws -> RecordedFlightEvent {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }
        let previous = physicalState
        physicalState = state
        return makeEvent(
            id: eventID,
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .automatic,
            payload: .physicalStateChanged(from: previous, to: state)
        )
    }

    mutating func recordPhysicalCorrection(
        originalEventID: UUID,
        from previous: PhysicalFlightState,
        to corrected: PhysicalFlightState,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) throws -> RecordedFlightEvent {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }
        physicalState = corrected
        return makeEvent(
            id: eventID,
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .automatic,
            payload: .physicalStateCorrected(
                originalEventID: originalEventID,
                from: previous,
                to: corrected
            )
        )
    }

    mutating func closeAutomatically(
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) throws -> RecordedFlightEvent {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard physicalState == .stopped else { throw TransitionError.physicalStopRequired }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }
        let outcome: FlightRecordingClosure.Outcome = navigationState == .complete ? .complete : .incomplete
        let closure = FlightRecordingClosure(
            outcome: outcome,
            cause: .automatic,
            closedAt: timestamp,
            elapsed: elapsed,
            landingEvidenceAvailable: true
        )
        let event = makeEvent(
            id: eventID,
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .system,
            payload: .recordingClosed(outcome: outcome, cause: .automatic)
        )
        self.closure = closure
        return event
    }

    mutating func completeNavigation(
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) throws -> RecordedFlightEvent {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard navigationState == .active || navigationState == .reachedFinalWaypoint else {
            throw TransitionError.navigationAlreadyActive
        }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }

        navigationState = .complete
        return makeEvent(
            id: eventID,
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .pilot,
            payload: .navigationCompleted
        )
    }

    mutating func confirmPendingAmendment(
        _ amendment: PendingRouteAmendment,
        at timestamp: Date,
        elapsed: Duration
    ) throws -> RecordedFlightEvent {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }
        return makeEvent(id: amendment.id, occurredAt: timestamp, elapsed: elapsed, origin: .pilot,
                         payload: .pendingRouteAmendmentConfirmed(amendment))
    }

    mutating func recordNavigationEvents(
        at timestamp: Date,
        elapsed: Duration,
        entries: [(origin: RecordedFlightEvent.Origin, payload: RecordedFlightEventPayload)],
        eventIDs: [UUID],
        navigationState: RecordedNavigationState? = nil
    ) throws -> [RecordedFlightEvent] {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        if self.navigationState == .ready {
            switch entries.first?.payload {
            case .pendingRouteAmendmentReplaced, .pendingRouteAmendmentCancelled, .reachUndone: break
            default: throw TransitionError.navigationAlreadyActive
            }
        }
        guard entries.count == eventIDs.count else { throw TransitionError.invalidEventIdentifierCount }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }

        let events = zip(entries, eventIDs).map { entry, id in
            makeEvent(
                id: id,
                occurredAt: timestamp,
                elapsed: elapsed,
                origin: entry.origin,
                payload: entry.payload
            )
        }
        if let navigationState {
            self.navigationState = navigationState
        }
        return events
    }

    mutating func recordRouteActivation(
        at timestamp: Date, elapsed: Duration, departure: ActivatedRouteAmendment.Departure,
        confirmation: PendingRouteAmendment?, eventIDs: [UUID]
    ) throws -> [RecordedFlightEvent] {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }
        var entries: [(RecordedFlightEvent.Origin, RecordedFlightEventPayload)] = [(.pilot, .routeAmendmentActivated(departure))]
        if let confirmation {
            entries.insert((.pilot, .pendingRouteAmendmentConfirmed(confirmation)), at: 0)
        }
        entries += RecordedFlightEventPayload.routeActivationCompanions(departure, immediate: confirmation != nil)
            .map { ($0.origin, $0.payload) }
        guard eventIDs.count >= entries.count else { throw TransitionError.invalidEventIdentifierCount }
        navigationState = departure.startsReplacement ? .active : .ready
        return zip(entries, eventIDs).map { entry, id in
            makeEvent(id: id, occurredAt: timestamp, elapsed: elapsed, origin: entry.0, payload: entry.1)
        }
    }

    mutating func recordLocationAvailabilityChange(
        _ availability: RecordingLocationAvailability,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) throws -> RecordedFlightEvent {
        guard closure == nil else { throw TransitionError.recordingAlreadyClosed }
        guard timestamp >= startedAt else { throw TransitionError.timestampPrecedesStart }

        return makeEvent(
            id: eventID,
            occurredAt: timestamp,
            elapsed: elapsed,
            origin: .system,
            payload: .locationAvailabilityChanged(availability)
        )
    }

    private mutating func makeEvent(
        id: UUID,
        occurredAt: Date,
        elapsed: Duration,
        origin: RecordedFlightEvent.Origin,
        payload: RecordedFlightEventPayload
    ) -> RecordedFlightEvent {
        defer { nextEventSequence += 1 }
        return RecordedFlightEvent(
            id: id,
            sequence: nextEventSequence,
            occurredAt: occurredAt,
            elapsed: elapsed,
            origin: origin,
            payload: payload
        )
    }

    /// Explicit correction retains identity and navigation; old endings remain in the journal.
    func continuing(at timestamp: Date, nextEventSequence: UInt64) -> FlightRecording {
        FlightRecording(
            recordedProgression: recordedProgression, sourceSchemaVersion: 8,
            cockpitContextStartSequence: cockpitContextStartSequence,
            id: id, flightID: flightID, flightPlanSnapshot: flightPlanSnapshot,
            startedAt: startedAt, physicalState: .unavailable,
            navigationState: navigationState, gpsCoverage: .partial, closure: nil,
            nextEventSequence: nextEventSequence, recoveryWindowSeconds: recoveryWindowSeconds,
            lastRecoveryCheckpointAt: max(timestamp, lastRecoveryCheckpointAt ?? timestamp)
        )
    }

    func restoring(
        closure: FlightRecordingClosure,
        nextEventSequence: UInt64? = nil
    ) -> FlightRecording {
        FlightRecording(
            recordedProgression: recordedProgression,
            sourceSchemaVersion: sourceSchemaVersion,
            cockpitContextStartSequence: cockpitContextStartSequence,
            id: id,
            flightID: flightID,
            flightPlanSnapshot: flightPlanSnapshot,
            startedAt: startedAt,
            physicalState: physicalState,
            navigationState: navigationState,
            gpsCoverage: gpsCoverage,
            closure: closure,
            nextEventSequence: nextEventSequence ?? self.nextEventSequence,
            recoveryWindowSeconds: recoveryWindowSeconds,
            lastRecoveryCheckpointAt: lastRecoveryCheckpointAt
        )
    }

    func restoring(
        navigationState: RecordedNavigationState,
        nextEventSequence: UInt64
    ) -> FlightRecording {
        FlightRecording(
            recordedProgression: recordedProgression,
            sourceSchemaVersion: sourceSchemaVersion,
            cockpitContextStartSequence: cockpitContextStartSequence,
            id: id,
            flightID: flightID,
            flightPlanSnapshot: flightPlanSnapshot,
            startedAt: startedAt,
            physicalState: physicalState,
            navigationState: navigationState,
            gpsCoverage: gpsCoverage,
            closure: closure,
            nextEventSequence: nextEventSequence,
            recoveryWindowSeconds: recoveryWindowSeconds,
            lastRecoveryCheckpointAt: lastRecoveryCheckpointAt
        )
    }

    func restoring(
        physicalState: PhysicalFlightState,
        nextEventSequence: UInt64
    ) -> FlightRecording {
        FlightRecording(
            recordedProgression: recordedProgression,
            sourceSchemaVersion: sourceSchemaVersion,
            cockpitContextStartSequence: cockpitContextStartSequence,
            id: id,
            flightID: flightID,
            flightPlanSnapshot: flightPlanSnapshot,
            startedAt: startedAt,
            physicalState: physicalState,
            navigationState: navigationState,
            gpsCoverage: gpsCoverage,
            closure: closure,
            nextEventSequence: nextEventSequence,
            recoveryWindowSeconds: recoveryWindowSeconds,
            lastRecoveryCheckpointAt: lastRecoveryCheckpointAt
        )
    }

    func restoring(gpsCoverage: GPSCoverageState) -> FlightRecording {
        FlightRecording(
            recordedProgression: recordedProgression,
            sourceSchemaVersion: sourceSchemaVersion,
            cockpitContextStartSequence: cockpitContextStartSequence,
            id: id,
            flightID: flightID,
            flightPlanSnapshot: flightPlanSnapshot,
            startedAt: startedAt,
            physicalState: physicalState,
            navigationState: navigationState,
            gpsCoverage: gpsCoverage,
            closure: closure,
            nextEventSequence: nextEventSequence,
            recoveryWindowSeconds: recoveryWindowSeconds,
            lastRecoveryCheckpointAt: lastRecoveryCheckpointAt
        )
    }

    func restoringRecoveryCheckpoint(at timestamp: Date) -> FlightRecording {
        FlightRecording(
            recordedProgression: recordedProgression,
            sourceSchemaVersion: sourceSchemaVersion,
            cockpitContextStartSequence: cockpitContextStartSequence,
            id: id,
            flightID: flightID,
            flightPlanSnapshot: flightPlanSnapshot,
            startedAt: startedAt,
            physicalState: physicalState,
            navigationState: navigationState,
            gpsCoverage: gpsCoverage,
            closure: closure,
            nextEventSequence: nextEventSequence,
            recoveryWindowSeconds: recoveryWindowSeconds,
            lastRecoveryCheckpointAt: timestamp
        )
    }
}
