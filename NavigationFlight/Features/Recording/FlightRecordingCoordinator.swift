import Foundation
import Observation

@MainActor
@Observable
final class FlightRecordingCoordinator {
    enum CoordinationError: Error, Equatable, Sendable {
        case startLegPersistenceFailed
        case automaticPromotionPersistenceFailed
        case checkpointPersistenceFailed
        case noActiveRecording
        case commandInFlight
        case undoExpired
    }

    let arrivalShadow: ArrivalShadowController

    private let store: any FlightRecordingStore
    private let detectorPolicy: PhysicalFlightDetectionPolicy
    private let monotonicNow: @MainActor @Sendable () -> Duration
    private let wallClockNow: @MainActor @Sendable () -> Date
    private let recoveryCheckpointInterval: TimeInterval
    private let supplementalSensorSource: (any SupplementalSensorSource)?
    private var engine: FlightRecordingEngine?
    private var publishedFlight: Flight?
    private var publishedRecording: FlightRecording?
    private var locationConsumptionTask: Task<Void, Never>?
    private var recordingLocationHub: AircraftLocationService?
    private var completionCaptureHub: AircraftLocationService?
    private var continuationEndingID: UUID?
    private var continuationNow = Date.distantPast
    private var retainedCompletedCockpitDate: Date?
#if DEBUG
    private var continuationFixtureClock: (date: Date, monotonic: Duration)?
#endif
    private var recoveryCheckpointTask: Task<Void, Never>?
    private var supplementalConsumptionTask: Task<Void, Never>?
    private var phaseFreshnessTask: Task<Void, Never>?
    private var captureGeneration = UUID()
    private(set) var phaseSnapshot = FlightPhaseSnapshot.unknown
    private(set) var completionCandidate: FlightCompletionRecord.Candidate?
    private(set) var completionSuppressed = false
    private(set) var completionRequiresManualConfirmation = false
    private var completionGeneration = UUID()
    private(set) var completionSaving = false
    private(set) var completionFailed = false
    private(set) var pendingCompletionIntent: FlightCompletionIntent?

    var showsCompletionReminder: Bool {
        completionCandidate != nil && !completionSuppressed && !isNavigationCompletionCommitted
            && publishedRecording?.closure == nil
    }

    func completionIntent(_ action: FlightCompletionRecord.Action) -> FlightCompletionIntent? {
        guard let recording = publishedRecording else { return nil }
        if let pendingCompletionIntent {
            guard pendingCompletionIntent.flightID == recording.flightID,
                  pendingCompletionIntent.recordingID == recording.id,
                  pendingCompletionIntent.action == action else { return nil }
            // This is reconciliation, not a fresh continuation offer. The engine
            // checks durable outcome before deciding whether expiry rejects a retry.
            return pendingCompletionIntent
        }
        if action == .continueFlight {
            guard canContinueFlight(at: completionNow()), let continuationEndingID else { return nil }
            return .init(operationID: UUID(), flightID: recording.flightID, recordingID: recording.id,
                generation: completionGeneration, action: action, candidateID: nil,
                confirmedAt: completionNow(), endingOperationID: continuationEndingID)
        }
        guard recording.closure == nil else { return nil }
        return .init(operationID: UUID(), flightID: recording.flightID, recordingID: recording.id,
                     generation: completionGeneration, action: action, candidateID: completionCandidate?.id,
                     confirmedAt: wallClockNow())
    }

    var offersContinuation: Bool { canContinueFlight(at: continuationNow) }

    private func completionNow() -> Date {
#if DEBUG
        if let clock = continuationFixtureClock {
            let elapsed = monotonicNow() - clock.monotonic
            return clock.date.addingTimeInterval(Double(elapsed.components.seconds)
                + Double(elapsed.components.attoseconds) / 1e18)
        }
#endif
        return wallClockNow()
    }

    private func canContinueFlight(at now: Date) -> Bool {
        guard continuationEndingID != nil, let recording = publishedRecording,
              recording.flightID == publishedFlight?.id, let closure = recording.closure,
              recording.sourceSchemaVersion >= 8, closure.outcome == .complete else { return false }
        return now >= closure.closedAt && now.timeIntervalSince(closure.closedAt) < recording.recoveryWindowSeconds
    }

    func completeFlight(_ proposedIntent: FlightCompletionIntent) async {
        guard !isCommitting, let engine, publishedRecording?.flightID == proposedIntent.flightID,
              publishedRecording?.id == proposedIntent.recordingID else { return }
        let intent: FlightCompletionIntent
        if let pendingCompletionIntent {
            guard pendingCompletionIntent.flightID == proposedIntent.flightID,
                  pendingCompletionIntent.recordingID == proposedIntent.recordingID,
                  pendingCompletionIntent.action == proposedIntent.action else { return }
            // An alternate entry point must never replace an unresolved operation.
            intent = pendingCompletionIntent
        } else {
            intent = proposedIntent
        }
        let generation = captureGeneration
        isCommitting = true
        completionSaving = true
        completionFailed = false
        pendingCompletionIntent = intent
        defer { isCommitting = false; completionSaving = false }
        do {
            let committed = try await engine.commitCompletion(intent, at: monotonicNow(), now: completionNow())
            guard self.engine === engine, captureGeneration == generation else { return }
            publishedFlight = committed.flight
            publishedRecording = committed.recording
            presentationWriteFailed = false
            updateCompletion(committed)
            pendingCompletionIntent = nil
            status = committed.recording.map { Self.status(for: $0, degradations: storageDegradations) } ?? status
            if let closure = committed.recording?.closure {
                retainedCompletedCockpitDate = retainedCompletedCockpitDate ?? closure.closedAt
                arrivalShadow.productionClosed(closure, flightID: committed.flight.id)
                if intent.action == .manualEnd {
                    await arrivalShadow.stop(reason: "Pilot ended recording", expectedFlightID: committed.flight.id)
                    guard self.engine === engine, captureGeneration == generation else { return }
                }
                recoveryCheckpointTask?.cancel()
                recoveryCheckpointTask = nil
                await stopRecordingLocationCapture(preservingContinuation: true)
            } else if intent.action == .continueFlight {
                startRecoveryCheckpointing()
                startSupplementalCapture()
                startPhaseFreshness()
                phaseSnapshot = .unknown
                if let hub = completionCaptureHub {
                    await startRecordingCapture(hub: hub, expectedEngine: engine, generation: generation)
                }
            }
        } catch {
            guard self.engine === engine, captureGeneration == generation else { return }
            if error as? FlightRecordingEngine.EngineError == .staleCompletion {
                // A rejected stale action has no unresolved write to retry. Refresh
                // authority so Recording can offer a fresh manual confirmation.
                let current = await engine.snapshot()
                guard self.engine === engine, captureGeneration == generation else { return }
                updateCompletion(current)
                pendingCompletionIntent = nil
                completionFailed = false
            } else {
                completionFailed = true
            }
        }
    }

    private func updateCompletion(_ snapshot: FlightRecordingEngineSnapshot) {
        completionCandidate = snapshot.completionCandidate
        completionSuppressed = snapshot.completionSuppressed
        completionRequiresManualConfirmation = snapshot.completionRequiresManualConfirmation
        completionGeneration = snapshot.completionGeneration
        continuationEndingID = snapshot.continuationEndingID
        continuationNow = completionNow()
    }

    private(set) var presentationWriteFailed = false
    private(set) var status = RecordingStatus.ready
    private(set) var lastError: CoordinationError?
    private(set) var isCommitting = false
    struct BoundaryUndoOperation {
        let undo: CockpitFeatureState.PendingReachUndo
        let timestamp: Date
        let elapsed: Duration
        let eventID: UUID
        let navigationGeneration: UUID?
        var isOutcomeUncertain = false
    }

    private(set) var pendingBoundaryUndo: BoundaryUndoOperation?
    struct RouteBoundaryReport {
        let command: RecordedNavigationCommand
        let checklist: StartChecklistSelection
        let target: NavigationTimingTargetKey
        let navigationGeneration: UUID?
        let isRejoin: Bool
        let undo: CockpitFeatureState.PendingReachUndo
    }

    var pendingRouteBoundaryReport: RouteBoundaryReport?
    var isRouteBoundaryOutcomeUncertain = false
    private(set) var storageDegradations: Set<RecordingStorageDegradation> = []

    var effectiveStatus: RecordingStatus {
        guard publishedRecording?.closure == nil else { return status }
        if storageDegradations.contains(.lowStorage) { return .recordingLowStorage }
        if !storageDegradations.isEmpty { return .recordingDegraded }
        if presentationWriteFailed { return .checklistPersistenceFailed }
        return status
    }

    var activeRecordingID: UUID? {
        guard publishedRecording?.closure == nil else { return nil }
        return publishedRecording?.id
    }

    var completionClosedAt: Date? { publishedRecording?.closure?.closedAt }
    var completedCockpitDate: Date? { retainedCompletedCockpitDate ?? completionClosedAt }

    var completedRecording: FlightRecording? {
        guard publishedRecording?.closure?.outcome == .complete else { return nil }
        return publishedRecording
    }

    var isNavigationCompletionCommitted: Bool {
        publishedRecording?.navigationState == .complete
    }

    var snapshot: FlightRecordingEngineSnapshot {
        guard let publishedFlight else {
            preconditionFailure("A recording snapshot is unavailable before a Flight is coordinated")
        }
        return FlightRecordingEngineSnapshot(
            flight: publishedFlight,
            recording: publishedRecording,
            storageDegradations: storageDegradations,
            phase: phaseSnapshot,
            completionCandidate: completionCandidate,
            completionSuppressed: completionSuppressed,
            completionRequiresManualConfirmation: completionRequiresManualConfirmation,
            completionGeneration: completionGeneration,
            continuationEndingID: continuationEndingID
        )
    }

    init(
        store: any FlightRecordingStore,
        detectorPolicy: PhysicalFlightDetectionPolicy = .production,
        monotonicNow: @escaping @MainActor @Sendable () -> Duration = {
            .seconds(ProcessInfo.processInfo.systemUptime)
        },
        wallClockNow: @escaping @MainActor @Sendable () -> Date = Date.init,
        recoveryCheckpointInterval: TimeInterval = 30,
        supplementalSensorSource: (any SupplementalSensorSource)? = nil,
        arrivalShadowDirectory: URL? = nil
    ) {
        self.arrivalShadow = ArrivalShadowController(directory: arrivalShadowDirectory)
        self.store = store
        self.detectorPolicy = detectorPolicy
        self.monotonicNow = monotonicNow
        self.wallClockNow = wallClockNow
        self.recoveryCheckpointInterval = recoveryCheckpointInterval
        self.supplementalSensorSource = supplementalSensorSource
    }

    func arm(flight: Flight, flightPlanSnapshot: RecordedFlightPlanSnapshot, context: RecordingCockpitContext? = nil) async {
        guard publishedFlight?.id != flight.id || engine == nil else { return }
        invalidatePhaseCapture()
        retainedCompletedCockpitDate = nil
        let generation = captureGeneration
        var retainedPlan = flightPlanSnapshot
#if DEBUG
        if ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_SUMMARY_GEOGRAPHY"] == "unavailable" {
            retainedPlan = .init(id: flightPlanSnapshot.id, title: flightPlanSnapshot.title,
                                 legIDs: flightPlanSnapshot.legIDs)
        }
#endif
        let candidate = FlightRecordingEngine(
            store: store,
            flight: flight,
            flightPlanSnapshot: retainedPlan,
            detectorPolicy: detectorPolicy,
            initialCockpitContext: context
        )
        await candidate.arm()
        let completion = await candidate.snapshot()
        guard generation == captureGeneration, !Task.isCancelled else { return }
        engine = candidate
        updateCompletion(completion)
        pendingBoundaryUndo = nil
        pendingRouteBoundaryReport = nil
        isRouteBoundaryOutcomeUncertain = false
        publishedFlight = flight
        publishedRecording = nil
        status = .prepared
        presentationWriteFailed = false
        lastError = nil
        startSupplementalCapture()
        startPhaseFreshness()
    }

    func arm(
        flight: Flight,
        flightPlanSnapshot: RecordedFlightPlanSnapshot,
        locationHub: AircraftLocationService,
        context: RecordingCockpitContext? = nil
    ) async {
        await arm(flight: flight, flightPlanSnapshot: flightPlanSnapshot, context: context)
        guard publishedFlight?.id == flight.id, let expectedEngine = engine else { return }
        let generation = captureGeneration
        await arrivalShadow.configure(flightID: flight.id, hub: locationHub, productionPolicy: .init(policy: detectorPolicy))
        guard captureGeneration == generation, engine === expectedEngine, !Task.isCancelled else { return }
        await startRecordingCapture(hub: locationHub, expectedEngine: expectedEngine, generation: generation)
    }

    private func startRecordingCapture(hub locationHub: AircraftLocationService,
                                       expectedEngine: FlightRecordingEngine, generation: UUID) async {
        locationConsumptionTask?.cancel()
        let updates = await locationHub.recordingUpdates()
        guard captureGeneration == generation, engine === expectedEngine, !Task.isCancelled else { return }
        await locationHub.startMonitoring(scope: .recording)
        guard captureGeneration == generation, engine === expectedEngine, !Task.isCancelled else { return }
        recordingLocationHub = locationHub
        locationConsumptionTask = Task { [weak self] in
            for await event in updates {
                if Task.isCancelled { return }
                guard let self, self.captureGeneration == generation, self.engine === expectedEngine else { return }
                await self.handleLocationEvent(event)
            }
        }
    }

    func restore(_ recovered: RecoveredFlight) async throws {
        invalidatePhaseCapture()
        retainedCompletedCockpitDate = nil
        let generation = captureGeneration
        await arrivalShadow.configure(flightID: nil, hub: nil)
        locationConsumptionTask?.cancel()
        locationConsumptionTask = nil
        recordingLocationHub = nil
        // Do not publish a recovered reminder if its package became unreadable during handoff.
        let stored = try await store.readSnapshot(id: recovered.recording.id)
        let degradations: Set<RecordingStorageDegradation> = Set(stored.events.compactMap { event in
            guard case .storageDegraded(let reason) = event.payload else { return nil }
            return reason
        })
        let candidate = FlightRecordingEngine(
            store: store,
            recoveredFlight: recovered.flight,
            recoveredRecording: recovered.recording,
            detectorPolicy: detectorPolicy,
            detectorPolicySnapshot: stored.detectorPolicy,
            storageDegradations: degradations,
            recoveredCockpitContext: recovered.cockpitContext,
            recoveredCompletionRecord: recovered.completionRecord
        )
        await candidate.arm()
        let completion = await candidate.snapshot()
        guard generation == captureGeneration, !Task.isCancelled else { return }
        engine = candidate
        updateCompletion(completion)
        publishedFlight = recovered.flight
        pendingBoundaryUndo = nil
        pendingRouteBoundaryReport = nil
        isRouteBoundaryOutcomeUncertain = false
        publishedRecording = recovered.recording
        startRecoveryCheckpointing()
        storageDegradations = degradations
        presentationWriteFailed = false
        status = Self.status(for: recovered.recording, degradations: degradations)
        lastError = nil
        startSupplementalCapture()
        startPhaseFreshness()
    }

    func disarm() async {
        invalidatePhaseCapture()
        retainedCompletedCockpitDate = nil
        await arrivalShadow.configure(flightID: nil, hub: nil)
        recoveryCheckpointTask?.cancel()
        recoveryCheckpointTask = nil
        locationConsumptionTask?.cancel()
        locationConsumptionTask = nil
        supplementalConsumptionTask?.cancel()
        supplementalConsumptionTask = nil
        recordingLocationHub = nil
        await engine?.disarm()
        engine = nil
        publishedFlight = nil
        publishedRecording = nil
        status = .ready
        presentationWriteFailed = false
    }

    private func startSupplementalCapture() {
        supplementalConsumptionTask?.cancel()
        guard let supplementalSensorSource, let engine else {
            supplementalConsumptionTask = nil
            return
        }
        let updates = supplementalSensorSource.updates()
        supplementalConsumptionTask = Task { [weak self] in
            do {
                for try await event in updates {
                    if Task.isCancelled { return }
                    guard let self, self.engine === engine else { return }
                    self.arrivalShadow.ingestSupplemental(event)
                    await engine.ingestSupplemental(event)
                }
            } catch is CancellationError {
                return
            } catch {
                // Supplemental evidence is best effort and never changes GPS recording state.
            }
        }
    }


    func disarm(locationHub: AircraftLocationService) async {
        await disarm()
        await locationHub.stopMonitoring(scope: .recording)
    }

    func handleLocationEvent(_ event: LocationSourceEvent) async {
        guard let engine else { return }
        let generation = captureGeneration
        let outcome = await engine.ingest(event, monotonicTime: monotonicNow())
        guard self.engine === engine, generation == captureGeneration, !Task.isCancelled else { return }
        let phase = await engine.phaseSnapshot(at: monotonicNow())
        guard self.engine === engine, generation == captureGeneration, !Task.isCancelled else { return }
        let completion = await engine.snapshot()
        guard self.engine === engine, generation == captureGeneration, !Task.isCancelled else { return }
        phaseSnapshot = phase
        updateCompletion(completion)
        if case .promoted(let recording, let partial) = outcome {
            publishedRecording = recording
            startRecoveryCheckpointing()
            status = partial ? .partialRecording : .recording
            return
        }
        if outcome == .promotionPersistenceFailed {
            lastError = .automaticPromotionPersistenceFailed
            status = .prepared
            return
        }
        switch outcome {
        case .physicalStateChanged(let recording):
            publishedRecording = recording
            status = recording.physicalState == .landedAwaitingStop ? .landedAwaitingStop : .recording
            return
        case .physicalStateCorrected(let recording):
            publishedRecording = recording
            status = .physicalPhaseCorrected
            return
        case .closed(let recording):
            arrivalShadow.productionClosed(recording.closure, flightID: recording.flightID)
            recoveryCheckpointTask?.cancel()
            recoveryCheckpointTask = nil
            publishedRecording = recording
            status = recording.closure?.outcome == .complete ? .closedComplete : .closedIncomplete
            await stopRecordingLocationCapture()
            return
        case .trackPersistenceFailed:
            status = .recordingDegraded
            return
        case .none, .provisionalBegan, .provisionalDiscarded, .promoted, .promotionPersistenceFailed:
            break
        }
        guard publishedRecording != nil else { return }
        if let closure = publishedRecording?.closure {
            status = closure.outcome == .complete ? .closedComplete : .closedIncomplete
            return
        }
        if publishedRecording?.navigationState == .complete {
            status = .navigationCompleteRecordingContinues
            return
        }
        switch event {
        case .sample:
            status = status == .gpsGap ? .gpsResumed : .recording
        case .servicesDisabled, .signalLost, .authorization(.denied), .authorization(.restricted):
            status = .gpsGap
        case .authorization(.notDetermined), .authorization(.whenInUse):
            break
        }
    }

#if DEBUG
    private var phaseFixtureIndex = 0

    func advancePhaseDisclosureFixture() async {
        let environment = ProcessInfo.processInfo.environment
        guard environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] != nil,
              let mode = environment["NAVIGATION_FLIGHT_UI_TEST_PHASE_DISCLOSURE"],
              let engine else { return }
        let generation = captureGeneration
        if mode == "prepared" {
            // Exercise the real armed engine before Start Leg. Ground support
            // accumulates in real time; never override phase/status or create a package.
            let index = phaseFixtureIndex
            phaseFixtureIndex += 1
            guard index < 2 else { return }
            let count = index == 0 ? 1 : 22
            for offset in 0..<count {
                guard self.engine === engine, generation == captureGeneration,
                      status == .prepared, !Task.isCancelled else { return }
                let date = wallClockNow()
                let sample = AircraftLocationSample(
                    coordinate: .init(latitudeDegrees: 32, longitudeDegrees: 34.8),
                    observedAt: date, horizontalAccuracyMeters: 3, altitudeMeters: 100,
                    verticalAccuracyMeters: 5, trueCourseDegrees: nil, courseAccuracyDegrees: nil,
                    groundSpeedMetersPerSecond: index == 0 ? 0 : 4, speedAccuracyMetersPerSecond: 0.2
                )
                await handleLocationEvent(.sample(sample, receivedAt: date))
                if offset + 1 < count {
                    do { try await Task.sleep(for: .seconds(1)) }
                    catch { return }
                }
            }
            return
        }
        if mode == "expiry" {
            if phaseFixtureIndex == 0 {
                let date = wallClockNow()
                let sample = AircraftLocationSample(
                    coordinate: .init(latitudeDegrees: 32, longitudeDegrees: 34.8),
                    observedAt: date, horizontalAccuracyMeters: 3, altitudeMeters: 100,
                    verticalAccuracyMeters: 5, trueCourseDegrees: nil, courseAccuracyDegrees: nil,
                    groundSpeedMetersPerSecond: 0, speedAccuracyMetersPerSecond: 0.2
                )
                await handleLocationEvent(.sample(sample, receivedAt: date))
            }
        } else {
            let (snapshot, status) = PhaseDisclosureFixture.state(
                index: mode == "compact" ? [5, 9, 13][phaseFixtureIndex % 3] : phaseFixtureIndex % 14,
                receivedAt: monotonicNow()
            )
            await engine.installPhaseForTesting(snapshot)
            guard self.engine === engine, generation == captureGeneration, !Task.isCancelled else { return }
            phaseSnapshot = snapshot
            self.status = status
        }
        phaseFixtureIndex += 1
    }
#endif

#if DEBUG
    func overrideStatusForTesting(_ status: RecordingStatus) {
        self.status = status
    }
#endif

    func startLeg(
        flight: Flight,
        flightPlanSnapshot: RecordedFlightPlanSnapshot,
        at timestamp: Date,
        recordingID: UUID,
        eventIDs: [UUID],
        context: RecordingCockpitContext? = nil,
        checklistSelection: StartChecklistSelection = .tzeKivun
    ) async throws -> CommittedNavigationTransition {
        guard !isCommitting else { throw CoordinationError.commandInFlight }
        let priorPublishedRecording = publishedRecording
        let priorPublishedFlightID = publishedFlight?.id
        publishedFlight = flight
        lastError = nil
        isCommitting = true
        defer { isCommitting = false }

        let candidateEngine: FlightRecordingEngine
        if let engine, priorPublishedFlightID == flight.id {
            candidateEngine = engine
        } else {
            candidateEngine = FlightRecordingEngine(
                store: store,
                flight: flight,
                flightPlanSnapshot: flightPlanSnapshot,
                detectorPolicy: detectorPolicy
            )
        }
        do {
            let startEventIDs = publishedRecording == nil
                ? eventIDs
                : Array(eventIDs.prefix(1))
            let transition = try await candidateEngine.promoteForStartLeg(
                at: timestamp,
                recordingID: recordingID,
                eventIDs: startEventIDs, context: context, checklistSelection: checklistSelection
            )
            let completion = await candidateEngine.snapshot()
            engine = candidateEngine
            updateCompletion(completion)
            publishedFlight = transition.flight
            publishedRecording = transition.recording
            // An armed Flight already owns its supplemental stream. Replacing it
            // during Start Leg would unnecessarily stop and restart that source.
            if supplementalConsumptionTask == nil { startSupplementalCapture() }
            startPhaseFreshness()
            let stored = try? await store.readSnapshot(id: transition.recording.id)
            status = stored?.trackSegments.isEmpty == false ? .recording : .recordingGPSUnavailable
            return transition
        } catch {
            publishedRecording = priorPublishedRecording
            lastError = .startLegPersistenceFailed
            status = priorPublishedRecording == nil ? (engine == nil ? .ready : .prepared) : .recording
            throw error
        }
    }

    func endManually(
        at timestamp: Date,
        elapsed: Duration,
        eventIDs: [UUID]
    ) async throws {
        guard let engine else { throw CoordinationError.noActiveRecording }
        let committed = try await engine.endManually(
            at: timestamp,
            elapsed: elapsed,
            eventIDs: eventIDs
        )
        publishedFlight = committed.flight
        publishedRecording = committed.recording
        status = committed.recording?.closure?.outcome == .complete
            ? .closedComplete
            : .closedIncomplete
        arrivalShadow.productionClosed(committed.recording?.closure, flightID: committed.flight.id)
        await arrivalShadow.stop(reason: "Pilot ended recording", expectedFlightID: committed.flight.id)
        await stopRecordingLocationCapture()
    }

    private func stopRecordingLocationCapture(preservingContinuation: Bool = false) async {
        let retainedEnding = continuationEndingID
        let retainedHub = recordingLocationHub ?? completionCaptureHub
        let expectedEngine = engine
        invalidatePhaseCapture()
        let generation = captureGeneration
        supplementalConsumptionTask?.cancel()
        supplementalConsumptionTask = nil
        locationConsumptionTask?.cancel()
        locationConsumptionTask = nil
        if let recordingLocationHub {
            await recordingLocationHub.stopMonitoring(scope: .recording)
            if captureGeneration == generation { self.recordingLocationHub = nil }
        }
        if preservingContinuation, captureGeneration == generation, engine === expectedEngine {
            continuationEndingID = retainedEnding
            completionCaptureHub = retainedHub
            continuationNow = completionNow()
            startPhaseFreshness()
        }
    }

    private static func status(
        for recording: FlightRecording,
        degradations: Set<RecordingStorageDegradation>
    ) -> RecordingStatus {
        if let closure = recording.closure {
            return closure.outcome == .complete ? .closedComplete : .closedIncomplete
        }
        if degradations.contains(.lowStorage) { return .recordingLowStorage }
        if !degradations.isEmpty { return .recordingDegraded }
        if recording.navigationState == .complete { return .navigationCompleteRecordingContinues }
        if recording.physicalState == .landedAwaitingStop { return .landedAwaitingStop }
        return switch recording.gpsCoverage {
        case .available: .recording
        case .partial: .partialRecording
        case .unavailable: .recordingGPSUnavailable
        }
    }

    func completeNavigation(
        flight: Flight,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) async throws {
        guard let engine else { throw CoordinationError.noActiveRecording }
        _ = flight
        let transition = try await engine.commit(.completeNavigation(
            at: timestamp,
            elapsed: elapsed,
            eventID: eventID
        ))
        publishedFlight = transition.flight
        publishedRecording = transition.recording
        if transition.recording.closure?.outcome == .complete {
            recoveryCheckpointTask?.cancel()
            recoveryCheckpointTask = nil
            status = .closedComplete
            retainedCompletedCockpitDate = transition.recording.closure?.closedAt
            arrivalShadow.productionClosed(transition.recording.closure, flightID: transition.recording.flightID)
            await stopRecordingLocationCapture()
        } else {
            status = .navigationCompleteRecordingContinues
        }
    }

    func commitNavigation(
        _ command: RecordedNavigationCommand,
        context: RecordingCockpitContext? = nil,
        checklistSelection: StartChecklistSelection = .tzeKivun
    ) async throws -> CommittedNavigationTransition {
        guard !isCommitting else { throw CoordinationError.commandInFlight }
        guard let engine else { throw CoordinationError.noActiveRecording }
        let expectedFlightID = publishedFlight?.id
        lastError = nil
        isCommitting = true
        defer { isCommitting = false }

        let committed = try await engine.commit(command, context: context, checklistSelection: checklistSelection)
        guard self.engine === engine, publishedFlight?.id == expectedFlightID else {
            throw CoordinationError.noActiveRecording
        }
        publishedFlight = committed.flight
        publishedRecording = committed.recording
        if committed.recording.closure != nil { arrivalShadow.productionClosed(committed.recording.closure, flightID: committed.recording.flightID) }
        switch command {
        case .startLeg, .confirmPendingAmendment, .managePendingAmendment, .startAmendmentNow,
             .identifyDestination, .reachIdentificationPoint, .reachCurrentWaypoint,
             .completeNavigation, .reviseETA, .reviseHeading:
            pendingBoundaryUndo = nil
            pendingRouteBoundaryReport = nil
            isRouteBoundaryOutcomeUncertain = false
        default: break
        }
        // A carried-forward durable context does not include unsaved Cockpit edits.
        // Clear the warning only when this command supplied presentation to save.
        if context != nil, committed.cockpitContext != nil { presentationWriteFailed = false }
        return committed
    }

    func commitBoundaryUndo(_ undo: CockpitFeatureState.PendingReachUndo, at now: Date,
                            elapsed: Duration, generation: UUID?) async throws -> CommittedNavigationTransition {
        guard let originalID = undo.originalEventID, publishedFlight?.id == undo.flight.id else {
            throw CoordinationError.noActiveRecording
        }
        if pendingBoundaryUndo?.undo.originalEventID != originalID {
            pendingBoundaryUndo = BoundaryUndoOperation(undo: undo, timestamp: now, elapsed: elapsed,
                                                        eventID: UUID(), navigationGeneration: generation)
        }
        guard let operation = pendingBoundaryUndo,
              operation.isOutcomeUncertain || now < operation.undo.expiresAt else {
            pendingBoundaryUndo = nil
            throw CoordinationError.undoExpired
        }
        do {
            let result = try await commitNavigation(.undoReach(
                originalEventID: originalID, restoredFlight: operation.undo.flight,
                at: operation.timestamp, elapsed: operation.elapsed, eventID: operation.eventID, retryAt: now, window: operation.undo.window
            ))
            pendingBoundaryUndo = nil
            return result
        } catch {
            if publishedFlight?.id == operation.undo.flight.id {
                pendingBoundaryUndo?.isOutcomeUncertain = error as? FlightRecordingEngine.EngineError == .routeOutcomeUncertain
            } else {
                pendingBoundaryUndo = nil
            }
            throw error
        }
    }

    func abandonConfirmedAbsentBoundaryUndo() {
        if pendingBoundaryUndo?.isOutcomeUncertain == false { pendingBoundaryUndo = nil }
    }

    func recordPresentation(_ context: RecordingCockpitContext, at timestamp: Date = .now) async {
        guard let engine, publishedFlight?.id == context.flightID else { return }
        do {
            if try await engine.recordPresentation(context, at: timestamp) {
                presentationWriteFailed = false
            }
        } catch {
            presentationWriteFailed = true
        }
    }

    func recordStorageDegradation(
        _ reason: RecordingStorageDegradation,
        at timestamp: Date,
        elapsed: Duration,
        eventID: UUID
    ) async throws {
        storageDegradations.insert(reason)
        status = reason == .lowStorage ? .recordingLowStorage : .recordingDegraded
        _ = try await commitNavigation(.recordStorageDegradation(
            reason: reason,
            at: timestamp,
            elapsed: elapsed,
            eventID: eventID
        ))
    }

    func prepareForFlightReplacement(
        at timestamp: Date,
        eventIDs: [UUID]
    ) async throws {
        if let recording = publishedRecording,
           recording.closure == nil,
           let engine {
            let elapsed = Duration.seconds(max(0, timestamp.timeIntervalSince(recording.startedAt)))
            _ = try await engine.endManually(
                at: timestamp,
                elapsed: elapsed,
                eventIDs: eventIDs,
                forcedOutcome: .incomplete
            )
        }
        invalidatePhaseCapture()
        locationConsumptionTask?.cancel()
        locationConsumptionTask = nil
        supplementalConsumptionTask?.cancel()
        supplementalConsumptionTask = nil
        recoveryCheckpointTask?.cancel()
        recoveryCheckpointTask = nil
        await arrivalShadow.configure(flightID: nil, hub: nil)
        engine = nil
        publishedFlight = nil
        publishedRecording = nil
        storageDegradations = []
        status = .ready
        lastError = nil
    }

    private func invalidatePhaseCapture() {
        captureGeneration = UUID()
        phaseFreshnessTask?.cancel()
        phaseFreshnessTask = nil
        phaseSnapshot = .unknown
        continuationEndingID = nil
        completionCaptureHub = nil
        completionCandidate = nil
        completionSuppressed = false
        completionRequiresManualConfirmation = false
        completionFailed = false
        pendingCompletionIntent = nil
    }

    /// Injected monotonic clock also makes callback-free expiry deterministic in tests.
    func refreshPhase() async {
        guard let engine else { return }
        let generation = captureGeneration
#if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] != nil,
           let mode = environment["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS"], mode != "stale" {
            await engine.refreshCompletionFixture(at: monotonicNow())
        }
#endif
        let phase = await engine.phaseSnapshot(at: monotonicNow())
        let completion = await engine.snapshot()
        guard self.engine === engine, generation == captureGeneration, !Task.isCancelled else { return }
        phaseSnapshot = phase
        updateCompletion(completion)
    }

#if DEBUG
    func configureCompletionFixture() async throws {
        let environment = ProcessInfo.processInfo.environment
        guard environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] != nil,
              let mode = environment["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS"],
              let engine, let recording = publishedRecording else { return }
        let generation = captureGeneration
        if let summaryMode = environment["NAVIGATION_FLIGHT_UI_TEST_COMPLETED_SUMMARY"] {
            let completed = try await CompletedFlightSummaryFixture.prepare(mode: summaryMode, engine: engine,
                store: store, recording: recording, receivedAt: monotonicNow())
            guard self.engine === engine, captureGeneration == generation else { return }
            publishedRecording = completed.recording
            publishedFlight = completed.flight
            if let scenario = environment["NAVIGATION_FLIGHT_UI_TEST_CONTINUATION"],
               let closure = completed.recording?.closure {
                continuationFixtureClock = (closure.closedAt.addingTimeInterval(
                    scenario == "expired" ? recording.recoveryWindowSeconds : 10), monotonicNow())
            }
            updateCompletion(completed)
            status = .closedComplete
            retainedCompletedCockpitDate = completed.recording?.closure?.closedAt
            recoveryCheckpointTask?.cancel()
            recoveryCheckpointTask = nil
            await stopRecordingLocationCapture(preservingContinuation: true)
            return
        }
        let now = wallClockNow()
        if mode == "navigation-first" {
            try await engine.completeNavigationForTesting(at: now)
        } else if !["manual", "failure"].contains(mode) {
            try await engine.installCompletionCandidateForTesting(.init(id: UUID(),
                landingEstimate: recording.startedAt, landingConfirmedAt: recording.startedAt,
                stopEstimate: nil, stopConfirmedAt: now, policyVersion: "synthetic-completion-actions"),
                receivedAt: monotonicNow())
        }
        let phase = FlightPhaseSnapshot(phase: ["manual", "failure", "navigation-first"].contains(mode) ? .unknown : .stopped,
            gps: ["manual", "failure"].contains(mode) ? .unavailable : .receiving,
            observedAt: now, receivedAt: monotonicNow())
        await engine.installPhaseForTesting(phase)
        let snapshot = await engine.snapshot()
        guard self.engine === engine, generation == captureGeneration else { return }
        publishedRecording = snapshot.recording
        phaseSnapshot = phase
        updateCompletion(snapshot)
        if mode == "navigation-first" { status = .navigationCompleteRecordingContinues }
    }
#endif

    private func startPhaseFreshness() {
        phaseFreshnessTask?.cancel()
        guard engine != nil, publishedRecording?.closure == nil || continuationEndingID != nil else { return }
        let generation = captureGeneration
        phaseFreshnessTask = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) }
                catch { return }
                guard let self, self.captureGeneration == generation, !Task.isCancelled else { return }
                await self.refreshPhase()
                if self.publishedRecording?.closure != nil && !self.offersContinuation { return }
            }
        }
    }

    private func startRecoveryCheckpointing() {
        recoveryCheckpointTask?.cancel()
        guard let recording = publishedRecording, recording.closure == nil else { return }
        let recordingID = recording.id
        let interval = recoveryCheckpointInterval
        recoveryCheckpointTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(interval))
                } catch {
                    return
                }
                guard let self, !Task.isCancelled else { return }
                let timestamp = self.wallClockNow()
                do {
                    guard let engine = self.engine else { return }
                    try await engine.checkpoint(
                        recordingID: recordingID,
                        at: timestamp
                    )
                    if self.publishedRecording?.id == recordingID {
                        self.publishedRecording = self.publishedRecording?.restoringRecoveryCheckpoint(
                            at: timestamp
                        )
                    }
                } catch {
                    self.lastError = .checkpointPersistenceFailed
                    await self.failClosedIfCheckpointExpired(
                        recordingID: recordingID,
                        observedAt: timestamp
                    )
                }
            }
        }
    }

    private func failClosedIfCheckpointExpired(
        recordingID: UUID,
        observedAt: Date
    ) async {
        guard let engine, publishedRecording?.id == recordingID else { return }
        do {
            guard let closed = try await engine.expireRecoveryCheckpoint(recordingID: recordingID, at: observedAt) else {
                status = .recordingDegraded
                return
            }
            publishedRecording = closed
            arrivalShadow.productionClosed(closed.closure, flightID: closed.flightID)
            status = .closedIncomplete
            recoveryCheckpointTask?.cancel()
            recoveryCheckpointTask = nil
        } catch {
            status = .recordingDegraded
        }
    }
}
