import Foundation
import Testing
@testable import NavigationFlight

@MainActor
@Suite("Flight recording application coordination")
struct FlightRecordingCoordinatorTests {
    @Test("Manual completion closes diagnostics, stops both scopes and rejects restart")
    func manualCompletionStopsShadow() async throws {
        let fixture = makeFixture()
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = CompletionLocationSource()
        let hub = AircraftLocationService(source: source)
        let coordinator = FlightRecordingCoordinator(store: InMemoryFlightRecordingStore(),
            wallClockNow: { fixture.startedAt.addingTimeInterval(30) }, arrivalShadowDirectory: directory)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot, locationHub: hub)
        _ = try await coordinator.startLeg(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        await coordinator.arrivalShadow.start()
        #expect(coordinator.arrivalShadow.isCapturing)
        await coordinator.refreshPhase()
        await coordinator.completeFlight(try #require(coordinator.completionIntent(.manualEnd)))
        #expect(coordinator.status == .closedComplete)
        #expect(coordinator.arrivalShadow.productionHasClosed)
        #expect(!coordinator.arrivalShadow.isCapturing)
        #expect(await source.recordingStops == 1)
        #expect(await source.shadowStops == 1)
        await coordinator.arrivalShadow.start()
        #expect(!coordinator.arrivalShadow.isCapturing)
        #expect(await source.shadowStarts == 1)
    }

    @Test("Late location callbacks cannot replace a committed ended status")
    func closedStatusSurvivesLateCallbacks() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let coordinator = FlightRecordingCoordinator(store: store,
            wallClockNow: { fixture.startedAt.addingTimeInterval(30) })
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        _ = try await coordinator.startLeg(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        await coordinator.refreshPhase()
        let intent = try #require(coordinator.completionIntent(.manualEnd))
        await coordinator.completeFlight(intent)
        #expect(coordinator.status == .closedComplete)
        await coordinator.handleLocationEvent(.signalLost)
        let observation = sample(speed: 2, altitude: 30, at: fixture.startedAt.addingTimeInterval(50))
        await coordinator.handleLocationEvent(.sample(observation, receivedAt: observation.observedAt))
        #expect(coordinator.status == .closedComplete)
        #expect(coordinator.activeRecordingID == nil)
        #expect(coordinator.snapshot.recording?.closure?.cause == .manual)
    }

    @Test("Rejected stale completion releases retry and permits a fresh manual confirmation")
    func staleCompletionCanReopen() async throws {
        let fixture = makeFixture()
        let coordinator = FlightRecordingCoordinator(store: InMemoryFlightRecordingStore(),
            wallClockNow: { fixture.startedAt.addingTimeInterval(30) })
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        _ = try await coordinator.startLeg(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        let original = try #require(coordinator.completionIntent(.manualEnd))
        let stale = FlightCompletionIntent(operationID: original.operationID, flightID: original.flightID,
            recordingID: original.recordingID, generation: UUID(), action: .manualEnd,
            candidateID: nil, confirmedAt: original.confirmedAt)
        await coordinator.completeFlight(stale)
        #expect(coordinator.pendingCompletionIntent == nil)
        #expect(!coordinator.completionSaving)
        #expect(!coordinator.completionFailed)
        #expect(coordinator.snapshot.recording?.closure == nil)
        await coordinator.completeFlight(try #require(coordinator.completionIntent(.manualEnd)))
        #expect(coordinator.status == .closedComplete)
    }

    @Test("Loaded Flight arms capture and publishes prepared without creating a package")
    func loadedFlightArmsCapture() async {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let coordinator = FlightRecordingCoordinator(store: store)

        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)

        #expect(coordinator.status == .prepared)
        #expect(await store.packages().isEmpty)
    }

    @Test("Supplemental source failure does not block GPS recording")
    func supplementalFailureDoesNotBlockGPSRecording() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let source = SupplementalSensorFixtureSource(
            events: [
                .deviceHeading(degrees: 90, accuracyDegrees: 2, observedAt: fixture.startedAt)
            ],
            shouldFail: true
        )
        let coordinator = FlightRecordingCoordinator(
            store: store,
            detectorPolicy: .fixture,
            supplementalSensorSource: source
        )

        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        await Task.yield()
        let location = sample(speed: 10, altitude: 100, at: fixture.startedAt)
        await coordinator.handleLocationEvent(.sample(location, receivedAt: location.observedAt))
        let started = try await coordinator.startLeg(
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        let snapshot = try await store.readSnapshot(id: started.recording.id)
        #expect(snapshot.trackSegments.flatMap(\.samples).count == 1)
        #expect(snapshot.detectorPolicy == PhysicalFlightDetectionPolicySnapshot(policy: .fixture))
        #expect(coordinator.status == .recording)
        #expect(coordinator.lastError == nil)
    }

    @Test("Ground movement remains hidden and timeout leaves no incomplete package")
    func provisionalMovementRemainsHidden() async {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let clock = ManualMonotonicClock()
        let coordinator = FlightRecordingCoordinator(store: store, detectorPolicy: .fixture, monotonicNow: clock.now)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)

        await coordinator.handleLocationEvent(.sample(sample(speed: 4, altitude: 30, at: fixture.startedAt), receivedAt: fixture.startedAt))
        clock.advance(by: .seconds(5))
        await coordinator.handleLocationEvent(.sample(sample(speed: 4, altitude: 30, at: fixture.startedAt.addingTimeInterval(5)), receivedAt: fixture.startedAt.addingTimeInterval(5)))

        #expect(coordinator.status == .prepared)
        #expect(await store.packages().isEmpty)
        #expect(coordinator.snapshot.flight == fixture.flight)

        clock.advance(by: .seconds(30))
        await coordinator.handleLocationEvent(.sample(sample(speed: 0, altitude: 30, at: fixture.startedAt.addingTimeInterval(35)), receivedAt: fixture.startedAt.addingTimeInterval(35)))
        #expect(await store.packages().isEmpty)
        #expect(coordinator.snapshot.recording == nil)
    }

    @Test("Credible takeoff promotes the complete buffer without changing navigation")
    func takeoffPromotesBufferedRecording() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let clock = ManualMonotonicClock()
        let coordinator = FlightRecordingCoordinator(store: store, detectorPolicy: .fixture, monotonicNow: clock.now)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot,
            context: .init(flightID: fixture.flight.id, checklists: [:], areDriftLinesVisible: false))

        await coordinator.handleLocationEvent(.sample(sample(speed: 4, altitude: 30, at: fixture.startedAt), receivedAt: fixture.startedAt))
        clock.advance(by: .seconds(5))
        await coordinator.handleLocationEvent(.sample(sample(speed: 4, altitude: 30, at: fixture.startedAt.addingTimeInterval(5)), receivedAt: fixture.startedAt.addingTimeInterval(5)))
        clock.advance(by: .seconds(1))
        await coordinator.handleLocationEvent(.sample(sample(speed: 24, altitude: 55, at: fixture.startedAt.addingTimeInterval(6)), receivedAt: fixture.startedAt.addingTimeInterval(6)))
        clock.advance(by: .seconds(5))
        await coordinator.handleLocationEvent(.sample(sample(speed: 24, altitude: 60, at: fixture.startedAt.addingTimeInterval(11)), receivedAt: fixture.startedAt.addingTimeInterval(11)))

        let package = try #require(await store.packages().first)
        guard case .available(let snapshot) = package else {
            Issue.record("Expected an available promoted package")
            return
        }
        #expect(snapshot.trackSegments.flatMap(\.samples).count == 4)
        #expect(snapshot.recording.navigationState == .ready)
        #expect(snapshot.recording.physicalState == .airborne)
        #expect(coordinator.snapshot.flight == fixture.flight)
        #expect(coordinator.status == .recording)
        let captured = try await store.readSnapshot(id: #require(coordinator.activeRecordingID))
        #expect(captured.events.first?.cockpitContext?.areDriftLinesVisible == false)
        #expect(captured.events.first?.cockpitContext?.checklists.isEmpty == true)

    }

    @Test("Legacy landing and stop preserve recording until explicit ending or validated candidate release")
    func legacyPhysicalStopDoesNotClose() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let clock = ManualMonotonicClock()
        let coordinator = FlightRecordingCoordinator(store: store, detectorPolicy: .fixture, monotonicNow: clock.now)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)

        for (time, speed, altitude) in [
            (0.0, 4.0, 30.0), (5, 4, 30), (6, 24, 55), (11, 24, 60),
            (12, 8, 40), (17, 8, 36), (18, 0, 31), (23, 0, 31)
        ] {
            clock.advance(by: .seconds(time - Double(clock.seconds)))
            let date = fixture.startedAt.addingTimeInterval(time)
            await coordinator.handleLocationEvent(.sample(
                sample(speed: speed, altitude: altitude, at: date),
                receivedAt: date
            ))
        }

        let recording = try #require(coordinator.snapshot.recording)
        #expect(coordinator.status == .recording)
        #expect(recording.physicalState == .stopped)
        #expect(recording.closure == nil)
        let stored = try await store.readSnapshot(id: recording.id)
        #expect(stored.events.suffix(2).map(\.payload) == [
            .physicalStateChanged(from: .airborne, to: .landedAwaitingStop),
            .physicalStateChanged(from: .landedAwaitingStop, to: .stopped)
        ])
    }

    @Test("Already-airborne launch publishes an explicit partial recording")
    func airborneLaunchPublishesPartialStatus() async {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let clock = ManualMonotonicClock()
        let coordinator = FlightRecordingCoordinator(store: store, detectorPolicy: .fixture, monotonicNow: clock.now)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)

        await coordinator.handleLocationEvent(.sample(sample(speed: 24, altitude: 500, at: fixture.startedAt), receivedAt: fixture.startedAt))
        clock.advance(by: .seconds(8))
        await coordinator.handleLocationEvent(.sample(sample(speed: 25, altitude: 505, at: fixture.startedAt.addingTimeInterval(8)), receivedAt: fixture.startedAt.addingTimeInterval(8)))

        #expect(coordinator.status == .partialRecording)
        #expect(await store.packages().count == 1)
        #expect(coordinator.snapshot.flight == fixture.flight)
    }

    @Test("Start Leg after automatic promotion uses the existing recording")
    func startLegAfterAutomaticPromotion() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let clock = ManualMonotonicClock()
        let coordinator = FlightRecordingCoordinator(store: store, detectorPolicy: .fixture, monotonicNow: clock.now)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        await coordinator.handleLocationEvent(.sample(sample(speed: 4, altitude: 30, at: fixture.startedAt), receivedAt: fixture.startedAt))
        clock.advance(by: .seconds(5))
        await coordinator.handleLocationEvent(.sample(sample(speed: 4, altitude: 30, at: fixture.startedAt.addingTimeInterval(5)), receivedAt: fixture.startedAt.addingTimeInterval(5)))
        clock.advance(by: .seconds(1))
        await coordinator.handleLocationEvent(.sample(sample(speed: 24, altitude: 55, at: fixture.startedAt.addingTimeInterval(6)), receivedAt: fixture.startedAt.addingTimeInterval(6)))
        clock.advance(by: .seconds(5))
        await coordinator.handleLocationEvent(.sample(sample(speed: 24, altitude: 60, at: fixture.startedAt.addingTimeInterval(11)), receivedAt: fixture.startedAt.addingTimeInterval(11)))
        let recordingID = try #require(coordinator.snapshot.recording?.id)

        let transition = try await coordinator.startLeg(
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt.addingTimeInterval(12),
            recordingID: UUID(),
            eventIDs: [UUID()]
        )

        #expect(transition.recording.id == recordingID)
        #expect(transition.flight.legState == .active)
        #expect(await store.packages().count == 1)
    }

    @Test("Manual successor leg reuses the recording with one durable start event")
    func manualSuccessorLegReusesRecording() async throws {
        let planID = UUID()
        let legIDs = [UUID(), UUID()]
        let startedAt = Date(timeIntervalSince1970: 1_000)
        let flight = Flight(
            flightPlanID: planID,
            legIDs: legIDs,
            activeLegIndex: 0,
            executionMode: .noWind,
            progressionPolicy: .manualNextLeg
        )
        let snapshot = RecordedFlightPlanSnapshot(
            id: planID,
            title: "Two-leg training flight",
            legIDs: legIDs
        )
        let store = InMemoryFlightRecordingStore()
        let coordinator = FlightRecordingCoordinator(store: store)
        let first = try await coordinator.startLeg(
            flight: flight,
            flightPlanSnapshot: snapshot,
            at: startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        let reached = try await coordinator.commitNavigation(.reachCurrentWaypoint(
            orderedActiveLegPointKeys: [],
            at: startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            eventIDs: [UUID()]
        ))

        let second = try await coordinator.startLeg(
            flight: reached.flight,
            flightPlanSnapshot: snapshot,
            at: startedAt.addingTimeInterval(90),
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        #expect(second.recording.id == first.recording.id)
        #expect(second.flight.activeLegIndex == 1)
        #expect(second.flight.legState == .active)
        #expect(await store.packages().count == 1)
    }

    @Test("Failed automatic promotion never publishes a non-durable recording")
    func automaticPromotionFailureRemainsPrepared() async {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore(failure: .create)
        let clock = ManualMonotonicClock()
        let coordinator = FlightRecordingCoordinator(store: store, detectorPolicy: .fixture, monotonicNow: clock.now)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        await coordinator.handleLocationEvent(.sample(sample(speed: 4, altitude: 30, at: fixture.startedAt), receivedAt: fixture.startedAt))
        clock.advance(by: .seconds(5))
        await coordinator.handleLocationEvent(.sample(sample(speed: 4, altitude: 30, at: fixture.startedAt.addingTimeInterval(5)), receivedAt: fixture.startedAt.addingTimeInterval(5)))
        clock.advance(by: .seconds(1))
        await coordinator.handleLocationEvent(.sample(sample(speed: 24, altitude: 55, at: fixture.startedAt.addingTimeInterval(6)), receivedAt: fixture.startedAt.addingTimeInterval(6)))
        clock.advance(by: .seconds(5))
        await coordinator.handleLocationEvent(.sample(sample(speed: 24, altitude: 60, at: fixture.startedAt.addingTimeInterval(11)), receivedAt: fixture.startedAt.addingTimeInterval(11)))

        #expect(coordinator.snapshot.recording == nil)
        #expect(coordinator.status == .prepared)
        #expect(coordinator.lastError == .automaticPromotionPersistenceFailed)
        #expect(await store.packages().isEmpty)
    }

    @Test("Buffered GPS, gap, and resumed delivery publish distinct recording states")
    func gpsLifecyclePresentation() async throws {
        let fixture = makeFixture()
        let coordinator = FlightRecordingCoordinator(store: InMemoryFlightRecordingStore())
        let first = sample(at: fixture.startedAt)
        let resumed = sample(at: fixture.startedAt.addingTimeInterval(10))
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        await coordinator.handleLocationEvent(.sample(first, receivedAt: first.observedAt))
        _ = try await coordinator.startLeg(
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        #expect(coordinator.status == .recording)
        await coordinator.handleLocationEvent(.signalLost)
        #expect(coordinator.status == .gpsGap)
        await coordinator.handleLocationEvent(.sample(resumed, receivedAt: resumed.observedAt))
        #expect(coordinator.status == .gpsResumed)
    }

    @Test("GPS samples do not re-enable Navigation Complete after it commits")
    func navigationCompletionSurvivesGPSUpdates() async throws {
        let fixture = makeFixture()
        let coordinator = FlightRecordingCoordinator(store: InMemoryFlightRecordingStore())
        let first = sample(at: fixture.startedAt)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        await coordinator.handleLocationEvent(.sample(first, receivedAt: first.observedAt))
        _ = try await coordinator.startLeg(
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        let reached = try await coordinator.commitNavigation(.reachCurrentWaypoint(
            orderedActiveLegPointKeys: [],
            at: fixture.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            eventIDs: [UUID(), UUID()]
        ))
        try await coordinator.completeNavigation(
            flight: reached.flight,
            at: fixture.startedAt.addingTimeInterval(61),
            elapsed: .seconds(61),
            eventID: UUID()
        )
        #expect(coordinator.status == .navigationCompleteRecordingContinues)

        let later = sample(at: fixture.startedAt.addingTimeInterval(62))
        await coordinator.handleLocationEvent(.sample(later, receivedAt: later.observedAt))

        #expect(coordinator.status == .navigationCompleteRecordingContinues)
        #expect(coordinator.snapshot.recording?.navigationState == .complete)

        try await coordinator.endManually(
            at: fixture.startedAt.addingTimeInterval(63),
            elapsed: .seconds(63),
            eventIDs: [UUID(), UUID()]
        )

        #expect(coordinator.status == .closedIncomplete)
        #expect(coordinator.isNavigationCompletionCommitted)
    }
    @Test("Successful Start Leg commit publishes the committed transition and recording status")
    func successfulStartLegCommit() async throws {
        let fixture = makeFixture()
        let coordinator = FlightRecordingCoordinator(store: InMemoryFlightRecordingStore())

        let transition = try await coordinator.startLeg(
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        #expect(transition.flight.legState == .active)
        #expect(coordinator.snapshot.recording == transition.recording)
        #expect(coordinator.status == .recordingGPSUnavailable)
        #expect(coordinator.lastError == nil)
    }

    @Test("Failed Start Leg commit preserves the ready Flight and exposes a restrained error")
    func failedStartLegCommit() async throws {
        let fixture = makeFixture()
        let coordinator = FlightRecordingCoordinator(
            store: InMemoryFlightRecordingStore(failure: .create)
        )

        await #expect(throws: FlightRecordingStoreError.operationFailed(id: nil)) {
            try await coordinator.startLeg(
                flight: fixture.flight,
                flightPlanSnapshot: fixture.snapshot,
                at: fixture.startedAt,
                recordingID: UUID(),
                eventIDs: [UUID(), UUID()]
            )
        }

        #expect(coordinator.snapshot.flight == fixture.flight)
        #expect(coordinator.snapshot.recording == nil)
        #expect(coordinator.status == .ready)
        #expect(coordinator.lastError == .startLegPersistenceFailed)
    }

    @Test("Replacing an ended Flight resets recording state and allows a fresh recording")
    func endedFlightCanRestartRecording() async throws {
        let fixture = makeFixture()
        let coordinator = FlightRecordingCoordinator(store: InMemoryFlightRecordingStore())
        _ = try await coordinator.startLeg(
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        try await coordinator.endManually(
            at: fixture.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            eventIDs: [UUID(), UUID()]
        )

        try await coordinator.prepareForFlightReplacement(
            at: fixture.startedAt.addingTimeInterval(61),
            eventIDs: [UUID(), UUID()]
        )
        let restartedFlight = Flight(
            id: UUID(),
            flightPlanID: fixture.flight.flightPlanID,
            legIDs: fixture.flight.legIDs,
            activeLegIndex: 0,
            executionMode: .noWind
        )
        let transition = try await coordinator.startLeg(
            flight: restartedFlight,
            flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt.addingTimeInterval(120),
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        #expect(coordinator.status == .recordingGPSUnavailable)
        #expect(transition.recording.flightID == restartedFlight.id)
        #expect(transition.recording.closure == nil)
    }

    @Test("Storage degradation projects a warning without disabling navigation commits")
    func storageDegradationWarnsWithoutBlockingNavigation() async throws {
        let fixture = makeFixture()
        let coordinator = FlightRecordingCoordinator(store: InMemoryFlightRecordingStore())
        _ = try await coordinator.startLeg(
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        try await coordinator.recordStorageDegradation(
            .trackWriteFailed,
            at: fixture.startedAt.addingTimeInterval(5),
            elapsed: .seconds(5),
            eventID: UUID()
        )

        #expect(coordinator.status == .recordingDegraded)
        #expect(coordinator.snapshot.storageDegradations == [.trackWriteFailed])
        let transition = try await coordinator.commitNavigation(.identifyDestination(
            at: fixture.startedAt.addingTimeInterval(6),
            elapsed: .seconds(6),
            eventID: UUID()
        ))
        #expect(transition.flight.destinationIdentifiedAt != nil)
        let presentation = RecordingStatusPresentation(status: coordinator.status)
        #expect(presentation.compactTitle == "REC · WARNING")
        #expect(presentation.showsEndRecordingAction)
    }

    @Test("Low storage has explicit symbol-and-text status semantics")
    func lowStorageHasExplicitStatusSemantics() async throws {
        let fixture = makeFixture()
        let coordinator = FlightRecordingCoordinator(store: InMemoryFlightRecordingStore())
        _ = try await coordinator.startLeg(
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot,
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        try await coordinator.recordStorageDegradation(
            .lowStorage,
            at: fixture.startedAt.addingTimeInterval(5),
            elapsed: .seconds(5),
            eventID: UUID()
        )

        #expect(coordinator.status == .recordingLowStorage)
        let presentation = RecordingStatusPresentation(status: coordinator.status)
        #expect(presentation.title == "Recording · Low Storage")
        #expect(presentation.compactTitle == "REC · LOW STORAGE")
        #expect(presentation.systemImage == "externaldrive.badge.exclamationmark")
        #expect(presentation.detail == "New GPS track samples are paused. Saved evidence is preserved and navigation actions continue to be recorded when possible.")
    }

    @Test("Phase expires without callbacks; Flight replacement and disarm revoke publication")
    func phaseLifecycle() async {
        let fixture = makeFixture()
        let clock = ManualMonotonicClock()
        let coordinator = FlightRecordingCoordinator(store: InMemoryFlightRecordingStore(), monotonicNow: clock.now)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        await coordinator.handleLocationEvent(.sample(sample(speed: 0, altitude: 100, at: fixture.startedAt), receivedAt: fixture.startedAt))
        #expect(coordinator.phaseSnapshot.phase == .preparing)
        clock.advance(by: .seconds(6))
        await coordinator.refreshPhase()
        #expect(coordinator.phaseSnapshot.phase == .unknown)
        #expect(coordinator.phaseSnapshot.gps == .stale)
        let next = makeFixture()
        await coordinator.arm(flight: next.flight, flightPlanSnapshot: next.snapshot)
        #expect(coordinator.phaseSnapshot == .unknown)
        await coordinator.disarm()
        await coordinator.refreshPhase()
        #expect(coordinator.phaseSnapshot == .unknown)
        #expect(coordinator.status == .ready)
    }

    @Test("Prepared sensing discloses ground phases and expiry without starting recording")
    func preparedPhaseDisclosure() async {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let clock = ManualMonotonicClock()
        let coordinator = FlightRecordingCoordinator(store: store, monotonicNow: clock.now)
        await coordinator.arm(flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        #expect(coordinator.phaseSnapshot.phase == .unknown)
        await coordinator.handleLocationEvent(.sample(sample(speed: 0, altitude: 100, at: fixture.startedAt), receivedAt: fixture.startedAt))
        #expect(coordinator.phaseSnapshot.phase == .preparing)
        for second in 1...22 {
            clock.advance(by: .seconds(1))
            let date = fixture.startedAt.addingTimeInterval(Double(second))
            await coordinator.handleLocationEvent(.sample(sample(speed: 4, altitude: 100, at: date), receivedAt: date))
        }
        #expect(coordinator.phaseSnapshot.phase == .taxiing)
        #expect(coordinator.phaseSnapshot.gps == .receiving)
        clock.advance(by: .seconds(6))
        await coordinator.refreshPhase()
        #expect(coordinator.phaseSnapshot.phase == .unknown)
        #expect(coordinator.phaseSnapshot.gps == .stale)
        #expect(coordinator.effectiveStatus == .prepared)
        #expect(coordinator.snapshot.recording == nil)
        #expect(coordinator.snapshot.flight == fixture.flight)
        #expect(await store.packages().isEmpty)
        await coordinator.disarm()
    }

    @Test("Suspended old capture cannot publish after cancellation or Flight replacement", arguments: ["cancel", "replace", "disarm"])
    func staleCapturePublication(action: String) async {
        let old = makeFixture()
        let next = makeFixture()
        let store = ControlledFlightRecordingStore()
        let clock = ManualMonotonicClock()
        let coordinator = FlightRecordingCoordinator(store: store, detectorPolicy: .fixture, monotonicNow: clock.now)
        await coordinator.arm(flight: old.flight, flightPlanSnapshot: old.snapshot)
        await coordinator.handleLocationEvent(.sample(sample(speed: 35, altitude: 500, at: old.startedAt), receivedAt: old.startedAt))
        clock.advance(by: .seconds(8))
        let task = Task {
            await coordinator.handleLocationEvent(.sample(sample(speed: 35, altitude: 500, at: old.startedAt.addingTimeInterval(8)),
                                                           receivedAt: old.startedAt.addingTimeInterval(8)))
        }
        await store.waitForCreateStart()
        if action == "replace" { await coordinator.arm(flight: next.flight, flightPlanSnapshot: next.snapshot) }
        else if action == "disarm" { await coordinator.disarm() }
        else { task.cancel() }
        let before = coordinator.phaseSnapshot
        await store.releaseCreate()
        await task.value
        #expect(coordinator.phaseSnapshot == before)
        #expect(coordinator.activeRecordingID == nil)
        #expect(coordinator.status == (action == "disarm" ? .ready : .prepared))
        await coordinator.disarm()
    }

    private func makeFixture() -> (flight: Flight, snapshot: RecordedFlightPlanSnapshot, startedAt: Date) {
        let planID = UUID()
        let legID = UUID()
        return (
            Flight(
                flightPlanID: planID,
                legIDs: [legID],
                activeLegIndex: 0,
                executionMode: .noWind
            ),
            RecordedFlightPlanSnapshot(id: planID, title: "Training flight", legIDs: [legID]),
            Date(timeIntervalSince1970: 1_000)
        )
    }

    private func sample(at date: Date) -> AircraftLocationSample {
        sample(speed: 10, altitude: nil, at: date)
    }

    private func sample(speed: Double, altitude: Double?, at date: Date) -> AircraftLocationSample {
        AircraftLocationSample(
            coordinate: WGS84Coordinate(latitudeDegrees: 32, longitudeDegrees: 34.8),
            observedAt: date,
            horizontalAccuracyMeters: 10,
            altitudeMeters: altitude,
            verticalAccuracyMeters: altitude == nil ? nil : 5,
            trueCourseDegrees: 90,
            courseAccuracyDegrees: 5,
            groundSpeedMetersPerSecond: speed,
            speedAccuracyMetersPerSecond: 0.5
        )
    }
}

@MainActor
private final class ManualMonotonicClock {
    private var value = Duration.zero

    var now: @MainActor @Sendable () -> Duration {
        { [weak self] in self?.value ?? .zero }
    }

    var seconds: Int64 { value.components.seconds }

    func advance(by duration: Duration) {
        value += duration
    }
}

private extension PhysicalFlightDetectionPolicy {
    static let fixture = PhysicalFlightDetectionPolicy(
        maximumHorizontalAccuracyMeters: 50,
        maximumSpeedAccuracyMetersPerSecond: 2,
        groundMovementSpeedMetersPerSecond: 3,
        groundMovementWindow: .seconds(5),
        candidateInterruptionTolerance: .seconds(1),
        takeoffSpeedMetersPerSecond: 20,
        takeoffAltitudeGainMeters: 20,
        takeoffWindow: .seconds(5),
        landingSpeedMetersPerSecond: 10,
        landingAltitudeToleranceMeters: 15,
        landingWindow: .seconds(5),
        stoppedSpeedMetersPerSecond: 1,
        stoppedWindow: .seconds(5),
        provisionalTimeout: .seconds(30),
        airborneLaunchWindow: .seconds(8)
    )
}

private actor CompletionLocationSource: AircraftLocationSource {
    private(set) var recordingStops = 0
    private(set) var shadowStops = 0
    private(set) var shadowStarts = 0
    nonisolated func updates() -> AsyncThrowingStream<LocationSourceEvent, Error> {
        AsyncThrowingStream { _ in }
    }
    func requestWhenInUseAuthorization() async {}
    func endRecordingActivity() { recordingStops += 1 }
    func beginShadowActivity() { shadowStarts += 1 }
    func endShadowActivity() { shadowStops += 1 }
}
