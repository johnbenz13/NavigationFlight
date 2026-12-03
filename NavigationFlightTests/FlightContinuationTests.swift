import Foundation
import FlightEvidenceCore
import Synchronization
import Testing
@testable import NavigationFlight

@MainActor
@Suite("Mistaken ending continuation")
struct FlightContinuationTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("Same identity, append-only correction, separate segment and immutable exports", arguments: [false, true])
    func historyAndReaders(disk: Bool) async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store: any FlightRecordingStore = disk ? DiskFlightRecordingStore(rootDirectory: root) : InMemoryFlightRecordingStore()
        let (engine, before) = try await endedFixture(store: store)
        let originalFlight = await engine.snapshot().flight
        let codec = DiagnosticBundleCodec()
        let oldBundle = try bundle(before, state: .closed)
        let oldData = try codec.encode(oldBundle)
        let exporter = GPXExporter(temporaryDirectory: root.appending(path: "exports"))
        let oldGPX = try await exporter.export(snapshot: before)
        let oldXML = try Data(contentsOf: oldGPX.fileURL)
        let library = FlightRecordingLibrary(store: store)
        _ = try await library.completionSummary(id: before.recording.id)
        _ = try await library.debriefEvidence(id: before.recording.id, sourceState: .closed)
        let offered = await engine.snapshot()
        let intent = try continuationIntent(offered)
        let continued = try await engine.commitCompletion(intent, at: .seconds(40))
        #expect(continued.flight == originalFlight)
        #expect(continued.recording?.id == before.recording.id)
        #expect(continued.recording?.navigationState == .complete)
        #expect(continued.recording?.closure == nil)
        #expect(continued.phase.phase == .unknown)
        let after = try await store.readSnapshot(id: before.recording.id)
        #expect(Array(after.events.dropLast()) == before.events)
        guard case .flightCompletion(let correction) = after.events.last?.payload else { Issue.record("Missing correction"); return }
        #expect(correction.action == .continueFlight)
        #expect(correction.correctedEndingID == before.events.last?.id)
        #expect(after.trackSegments.contains { $0.id == correction.captureSegmentID && $0.samples.isEmpty })
        #expect(after.recording.gpsCoverage == .partial)
        #expect(FlightCompletionSummaryProjector().project(after) == nil)
        #expect(try await library.detail(id: before.recording.id).closureOutcome == nil)
        let evidence = try await library.debriefEvidence(id: before.recording.id, sourceState: .active)
        #expect(evidence.recording.events == after.events)
        #expect(try codec.encode(oldBundle) == oldData)
        #expect(try codec.decode(oldData).closure != nil)
        let newBundle = try bundle(after, state: .active)
        #expect(newBundle.schemaVersion == 3)
        #expect(try codec.decode(codec.encode(newBundle)) == newBundle)
        #expect(try await engine.commitCompletion(intent, at: .seconds(41)) == continued)
        let sample = track(at: 50, latitude: 32.4)
        _ = await engine.ingest(.sample(.init(coordinate: sample.coordinate, observedAt: sample.observedAt,
            horizontalAccuracyMeters: 5, altitudeMeters: 100, verticalAccuracyMeters: 5,
            trueCourseDegrees: nil, courseAccuracyDegrees: nil, groundSpeedMetersPerSecond: 2,
            speedAccuracyMetersPerSecond: 1), receivedAt: sample.observedAt), monotonicTime: .seconds(50))
        let captured = try await store.readSnapshot(id: before.recording.id)
        #expect(captured.trackSegments.contains { $0.id == correction.captureSegmentID && $0.samples == [sample] })
        #expect(captured.events.filter { if case .waypointReached = $0.payload { return true }; return false }.isEmpty)
        await #expect(throws: (any Error).self) {
            try await store.appendTrackBatch(.init(recordingID: before.recording.id,
                segmentID: before.trackSegments[0].id, samples: [sample]))
        }
        let distance = FlightRecordingSummaryProjector().project(snapshot: captured).distanceMeters
        #expect(distance == FlightRecordingSummaryProjector().project(snapshot: before).distanceMeters)
        try await store.updateRecoveryCheckpoint(recordingID: before.recording.id, at: start.addingTimeInterval(70))
        #expect(try await store.readSnapshot(id: before.recording.id).recording.lastRecoveryCheckpointAt == start.addingTimeInterval(70))
        let active = await engine.snapshot()
        _ = try await engine.commitCompletion(.init(operationID: UUID(), flightID: originalFlight.id,
            recordingID: before.recording.id, generation: active.completionGeneration,
            action: .manualEnd, candidateID: nil, confirmedAt: start.addingTimeInterval(80)), at: .seconds(80))
        let secondEnding = try await store.readSnapshot(id: before.recording.id)
        let newGPX = try await exporter.export(snapshot: secondEnding)
        #expect(newGPX.fileURL != oldGPX.fileURL)
        #expect(try Data(contentsOf: oldGPX.fileURL) == oldXML)
        #expect(secondEnding.events.filter { if case .flightCompletion(let record) = $0.payload { return record.endsFlight }; return false }.count == 2)
        #expect(try await library.completionSummary(id: before.recording.id)?.revision == secondEnding.recording.nextEventSequence)
    }

    @Test("Every continuation write barrier reconciles exactly once after relaunch",
          arguments: ["beforeJournal", "afterJournal", "beforeManifest", "afterManifest"])
    func barriers(stage: String) async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let enabled = Mutex(false)
        let store = DiskFlightRecordingStore(rootDirectory: root, completionBarrier: { barrier in
            if barrier == stage, enabled.withLock({ value in defer { value = false }; return value }) {
                throw FlightRecordingStoreError.operationFailed(id: nil)
            }
        })
        let (engine, before) = try await endedFixture(store: store)
        let intent = try continuationIntent(await engine.snapshot())
        enabled.withLock { $0 = true }
        if stage == "beforeJournal" {
            await #expect(throws: (any Error).self) { try await engine.commitCompletion(intent, at: .seconds(40)) }
            #expect(await engine.snapshot().recording?.closure != nil)
        } else {
            #expect(try await engine.commitCompletion(intent, at: .seconds(40)).recording?.closure == nil)
        }
        let coldStore = DiskFlightRecordingStore(rootDirectory: root)
        let cold = try await coldStore.readSnapshot(id: before.recording.id)
        #expect((cold.recording.closure != nil) == (stage == "beforeJournal"))
        let recovery = FlightRecoveryCoordinator(store: coldStore, now: { start.addingTimeInterval(50) })
        await recovery.bootstrap()
        if stage == "beforeJournal" {
            #expect(recovery.state == .none)
        } else {
            guard case .single(let candidate) = recovery.state else { Issue.record("Committed continuation not recoverable"); return }
            #expect(candidate.recordingID == before.recording.id)
            let restored = try await recovery.continueFlight(id: candidate.recordingID,
                at: start.addingTimeInterval(50), elapsed: .seconds(50), eventID: UUID())
            #expect(restored.recording.navigationState == .complete)
        }
        _ = try await engine.commitCompletion(intent, at: .seconds(41))
        _ = try await engine.commitCompletion(intent, at: .seconds(42))
        let final = try await coldStore.readSnapshot(id: before.recording.id)
        #expect(final.events.filter { $0.id == intent.operationID }.count == 1)
        #expect(final.events.contains { $0.id == before.events.last?.id })
        #expect(final.recording.closure == nil)
    }

    @Test("Recovery expiry closes a continued recording durably")
    func continuedRecoveryExpiry() async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = DiskFlightRecordingStore(rootDirectory: root)
        let (engine, before) = try await endedFixture(store: store)
        _ = try await engine.commitCompletion(continuationIntent(await engine.snapshot()), at: .seconds(40))
        let recovery = FlightRecoveryCoordinator(store: store, now: { start.addingTimeInterval(400) })
        await recovery.bootstrap()
        let cold = try await DiskFlightRecordingStore(rootDirectory: root).readSnapshot(id: before.recording.id)
        #expect(cold.recording.closure?.cause == .recoveryExpired)
        #expect(cold.recording.closure?.outcome == .incomplete)
        let count = cold.events.count
        await recovery.bootstrap()
        #expect(try await store.readSnapshot(id: before.recording.id).events.count == count)
    }

    @Test("An uncertain continuation cannot capture until reconciliation resolves")
    func uncertainOutcome() async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let enabled = Mutex(false)
        let store = DiskFlightRecordingStore(rootDirectory: root, completionBarrier: { stage in
            if ["afterJournal", "reconcile"].contains(stage), enabled.withLock({ $0 }) {
                throw FlightRecordingStoreError.operationFailed(id: nil)
            }
        })
        let (engine, before) = try await endedFixture(store: store)
        let intent = try continuationIntent(await engine.snapshot())
        enabled.withLock { $0 = true }
        await #expect(throws: (any Error).self) { try await engine.commitCompletion(intent, at: .seconds(40)) }
        #expect(await engine.snapshot().recording?.closure != nil)
        await #expect(throws: FlightRecordingStoreError.recordingActive(id: before.recording.id)) {
            try await store.remove(id: before.recording.id)
        }
        var changed = intent
        changed.endingOperationID = UUID()
        await #expect(throws: FlightRecordingEngine.EngineError.staleCompletion) {
            try await engine.commitCompletion(changed, at: .seconds(41))
        }
        enabled.withLock { $0 = false }
        #expect(try await engine.commitCompletion(intent, at: .seconds(42)).recording?.closure == nil)
        #expect(try await store.readSnapshot(id: before.recording.id).events.filter { $0.id == intent.operationID }.count == 1)
    }

    @Test("Captured window, closure identity, generation and schema are authoritative")
    func rejectedContinuation() async throws {
        let store = InMemoryFlightRecordingStore()
        let (engine, before) = try await endedFixture(store: store)
        let intent = try continuationIntent(await engine.snapshot())
        await #expect(throws: FlightRecordingEngine.EngineError.staleCompletion) {
            try await engine.commitCompletion(intent, at: .seconds(340), now: start.addingTimeInterval(330))
        }
        let stale = FlightCompletionIntent(operationID: UUID(), flightID: before.recording.flightID,
            recordingID: before.recording.id, generation: UUID(), action: .continueFlight,
            candidateID: nil, confirmedAt: start.addingTimeInterval(40), endingOperationID: intent.endingOperationID)
        await #expect(throws: FlightRecordingEngine.EngineError.staleCompletion) {
            try await engine.commitCompletion(stale, at: .seconds(40))
        }
        await #expect(throws: (any Error).self) {
            try await store.appendEvent(.init(id: UUID(), sequence: before.recording.nextEventSequence,
                occurredAt: start.addingTimeInterval(40), elapsed: .seconds(40), origin: .pilot,
                payload: .recoveryContinued), recordingID: before.recording.id, synchronize: true)
        }
        var legacy = before.recording
        legacy.sourceSchemaVersion = 7
        let record = FlightCompletionRecord(operationID: UUID(), recordingID: legacy.id, flightID: legacy.flightID,
            generation: UUID(), expectedSequence: legacy.nextEventSequence, action: .continueFlight,
            confirmedAt: start.addingTimeInterval(40), confirmsNavigation: false, candidate: nil,
            correctedEndingID: before.events.last?.id, captureSegmentID: UUID())
        #expect(throws: (any Error).self) { try record.applying(to: legacy) }
        #expect(try await store.readSnapshot(id: before.recording.id) == before)
    }

    @Test("Read-only review never refreshes eligibility; expiry and replacement revoke the action")
    func coordinatorEligibility() async throws {
        let store = InMemoryFlightRecordingStore()
        let data = try source()
        let plan = try FPLNavDecoder().decode(data)
        let flight = Flight(flightPlanID: plan.id, legIDs: plan.legs.map(\.id), activeLegIndex: 0, executionMode: .noWind)
        let clock = ContinuationTestClock(now: start.addingTimeInterval(30))
        let coordinator = FlightRecordingCoordinator(store: store, wallClockNow: { clock.now })
        let snapshot = RecordedFlightPlanSnapshot(id: plan.id, title: plan.title, legIDs: plan.legs.map(\.id), sourceData: data)
        await coordinator.arm(flight: flight, flightPlanSnapshot: snapshot)
        _ = try await coordinator.startLeg(flight: flight, flightPlanSnapshot: snapshot, at: start,
            recordingID: UUID(), eventIDs: [UUID(), UUID()])
        await coordinator.completeFlight(try #require(coordinator.completionIntent(.manualEnd)))
        let closed = try #require(coordinator.completedRecording)
        let old = try #require(coordinator.completionIntent(.continueFlight))
        #expect(coordinator.offersContinuation)
        let library = FlightRecordingLibrary(store: store)
        _ = try await library.completionSummary(id: closed.id)
        _ = try await library.debriefEvidence(id: closed.id, sourceState: .closed)
        clock.now = start.addingTimeInterval(330)
        await coordinator.refreshPhase()
        #expect(!coordinator.offersContinuation)
        #expect(coordinator.completionIntent(.continueFlight) == nil)
        #expect(coordinator.completedRecording?.closure == closed.closure)
        let replacement = Flight(flightPlanID: plan.id, legIDs: plan.legs.map(\.id), activeLegIndex: 0, executionMode: .noWind)
        await coordinator.arm(flight: replacement, flightPlanSnapshot: snapshot)
        await coordinator.completeFlight(old)
        #expect(coordinator.snapshot.flight.id == replacement.id)
        #expect(coordinator.activeRecordingID == nil)
        #expect(!coordinator.offersContinuation)
        await coordinator.disarm()
    }

    private func endedFixture(store: any FlightRecordingStore) async throws -> (FlightRecordingEngine, FlightRecordingReadSnapshot) {
        let data = try source()
        let plan = try FPLNavDecoder().decode(data)
        let flight = Flight(flightPlanID: plan.id, legIDs: plan.legs.map(\.id), activeLegIndex: 0, executionMode: .noWind)
        let engine = FlightRecordingEngine(store: store, flight: flight,
            flightPlanSnapshot: .init(id: plan.id, title: plan.title, legIDs: plan.legs.map(\.id), sourceData: data))
        await engine.arm()
        let started = try await engine.promoteForStartLeg(at: start, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        try await store.appendTrackBatch(.init(recordingID: started.recording.id, segmentID: UUID(),
                                              samples: [track(at: 1), track(at: 2, latitude: 32.01)]))
        let current = await engine.snapshot()
        _ = try await engine.commitCompletion(.init(operationID: UUID(), flightID: started.flight.id,
            recordingID: started.recording.id, generation: current.completionGeneration, action: .manualEnd,
            candidateID: nil, confirmedAt: start.addingTimeInterval(30)), at: .seconds(30))
        return (engine, try await store.readSnapshot(id: started.recording.id))
    }

    @Test("Return and another Continue retain the unresolved correction, including late reconciliation",
          arguments: ["absent", "uncertain", "expired-absent", "expired-committed"])
    func returnedContinuationRetry(outcome: String) async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let blocked = Mutex(false)
        let operations = Mutex<[UUID]>([])
        let uncertain = outcome == "uncertain" || outcome == "expired-committed"
        let store = DiskFlightRecordingStore(rootDirectory: root, beforeAppend: { event in
            if case .flightCompletion(let record) = event.payload, record.action == .continueFlight {
                operations.withLock { $0.append(record.operationID) }
            }
        }, completionBarrier: { stage in
            if blocked.withLock({ $0 }), (uncertain ? ["afterJournal", "reconcile"] : ["beforeJournal"]).contains(stage) {
                throw FlightRecordingStoreError.operationFailed(id: nil)
            }
        })
        let data = try source()
        let plan = try FPLNavDecoder().decode(data)
        let flight = Flight(flightPlanID: plan.id, legIDs: plan.legs.map(\.id), activeLegIndex: 0, executionMode: .noWind)
        let clock = ContinuationTestClock(now: start.addingTimeInterval(30))
        let coordinator = FlightRecordingCoordinator(store: store, wallClockNow: { clock.now })
        let planSnapshot = RecordedFlightPlanSnapshot(id: plan.id, title: plan.title,
            legIDs: plan.legs.map(\.id), sourceData: data)
        await coordinator.arm(flight: flight, flightPlanSnapshot: planSnapshot)
        _ = try await coordinator.startLeg(flight: flight, flightPlanSnapshot: planSnapshot, at: start,
            recordingID: UUID(), eventIDs: [UUID(), UUID()])
        let id = try #require(coordinator.activeRecordingID)
        try await store.appendTrackBatch(.init(recordingID: id, segmentID: UUID(), samples: [track(at: 1), track(at: 2)]))
        await coordinator.completeFlight(try #require(coordinator.completionIntent(.manualEnd)))
        let ended = try await store.readSnapshot(id: id)
        let original = try #require(coordinator.completionIntent(.continueFlight))
        blocked.withLock { $0 = true }
        await coordinator.completeFlight(original)
        #expect(coordinator.completionFailed)
        #expect(coordinator.pendingCompletionIntent == original)
        // Returning/dismissing is presentation only; another entry must reconcile A.
        #expect(coordinator.completionIntent(.continueFlight) == original)
        let competing = FlightCompletionIntent(operationID: UUID(), flightID: original.flightID,
            recordingID: original.recordingID, generation: original.generation, action: .continueFlight,
            candidateID: nil, confirmedAt: original.confirmedAt, endingOperationID: original.endingOperationID)
        await coordinator.completeFlight(competing)
        #expect(coordinator.pendingCompletionIntent == original)
        #expect(coordinator.completedRecording != nil)
        clock.now = start.addingTimeInterval(outcome.hasPrefix("expired") ? 330 : 40)
        await coordinator.refreshPhase()
        #expect(coordinator.offersContinuation == !outcome.hasPrefix("expired"))
        #expect(coordinator.completionIntent(.continueFlight) == original)
        blocked.withLock { $0 = false }
        await coordinator.completeFlight(try #require(coordinator.pendingCompletionIntent))
        let final = try await store.readSnapshot(id: id)
        let expectedCount = outcome == "expired-absent" ? 0 : 1
        let corrections = final.events.filter { if case .flightCompletion(let record) = $0.payload { return record.action == .continueFlight }; return false }
        #expect(corrections.count == expectedCount)
        #expect(final.trackSegments.count == ended.trackSegments.count + expectedCount)
        #expect(final.events.starts(with: ended.events))
        #expect(Set(operations.withLock { $0 }).isSubset(of: [original.operationID]))
        #expect(coordinator.pendingCompletionIntent == nil)
        #expect(!coordinator.completionFailed)
        #expect((coordinator.snapshot.recording?.closure == nil) == (expectedCount == 1))
        #expect(coordinator.snapshot.recording?.navigationState == .complete)
        if expectedCount == 1 {
            await coordinator.completeFlight(original)
            #expect(try await store.readSnapshot(id: id).events.filter { $0.id == original.operationID }.count == 1)
        }
        await coordinator.disarm()
    }

    private func continuationIntent(_ snapshot: FlightRecordingEngineSnapshot) throws -> FlightCompletionIntent {
        let recording = try #require(snapshot.recording)
        return .init(operationID: UUID(), flightID: recording.flightID, recordingID: recording.id,
            generation: snapshot.completionGeneration, action: .continueFlight, candidateID: nil,
            confirmedAt: start.addingTimeInterval(40), endingOperationID: try #require(snapshot.continuationEndingID))
    }

    private func track(at seconds: Double, latitude: Double = 32) -> RecordedTrackSample {
        .init(coordinate: .init(latitudeDegrees: latitude, longitudeDegrees: 34.8),
            observedAt: start.addingTimeInterval(seconds), horizontalAccuracyMeters: 5,
            altitudeMeters: 100, verticalAccuracyMeters: 5, groundSpeedMetersPerSecond: 2,
            speedAccuracyMetersPerSecond: 1, courseDegrees: nil, courseAccuracyDegrees: nil)
    }

    private func bundle(_ snapshot: FlightRecordingReadSnapshot, state: FlightEvidenceBundleV1.SourceState) throws -> FlightEvidenceBundleV1 {
        try FlightEvidenceMapper().bundle(from: .init(capturedAt: start.addingTimeInterval(60), sourceState: state,
            recording: snapshot, context: .init(appVersion: "test", appBuild: "1", platform: "iOS", osVersion: "test")))
    }

    private func source() throws -> Data {
        try Data(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "Fixtures/FPLNav/V7/Official/representative-v7.fplnav"))
    }
}

@MainActor
private final class ContinuationTestClock {
    var now: Date
    init(now: Date) { self.now = now }
}
