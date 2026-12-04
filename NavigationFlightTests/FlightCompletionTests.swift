import Foundation
import FlightEvidenceCore
import Synchronization
import Testing
@testable import NavigationFlight

@Suite("Flight completion")
struct FlightCompletionTests {
    private let start = Date(timeIntervalSince1970: 1_000)

    @Test("Manual ending confirms both conditions without fabricating route reports; retries and walking do not rearm")
    func manualEnding() async throws {
        let (engine, store, original) = try await fixture()
        let initial = await engine.snapshot()
        let intent = try makeIntent(initial, action: .manualEnd)
        let completed = try await engine.commitCompletion(intent, at: .seconds(10))
        #expect(completed.flight == original)
        #expect(completed.recording?.navigationState == .complete)
        #expect(completed.recording?.closure?.outcome == .complete)
        #expect(completed.recording?.closure?.cause == .manual)
        #expect(completed.recording?.closure?.landingEvidenceAvailable == false)
        let id = try #require(completed.recording?.id)
        let snapshot = try await store.readSnapshot(id: id)
        #expect(snapshot.events.count == 3)
        let library = FlightRecordingLibrary(store: store)
        #expect(await library.recordings().first?.status == .complete)
        let detail = try await library.detail(id: id)
        #expect(detail.status == .complete)
        #expect(detail.pilotConfirmedCompletion)
        #expect(!snapshot.events.contains { if case .waypointReached = $0.payload { return true }; return false })
        #expect(try await engine.commitCompletion(intent, at: .seconds(11)) == completed)
        let walking = sample(at: start.addingTimeInterval(50), speed: 2)
        #expect(await engine.ingest(.sample(walking, receivedAt: walking.observedAt), monotonicTime: .seconds(50)) == .none)
        #expect(try await store.readSnapshot(id: id).events == snapshot.events)
        #expect(try await store.readSnapshot(id: id).trackSegments.isEmpty)
        let bundle = try FlightEvidenceMapper().bundle(from: .init(capturedAt: start.addingTimeInterval(100),
            recording: snapshot, context: .init(appVersion: "test", appBuild: "1", platform: "iOS", osVersion: "test")))
        #expect(bundle.schemaVersion == 2)
        #expect(try DiagnosticBundleCodec().decode(DiagnosticBundleCodec().encode(bundle)) == bundle)
    }

    @Test("Late navigation confirmation retains estimates and records the actual later pilot time")
    func landingFirst() async throws {
        let (engine, store, original) = try await fixture()
        let candidate = candidate()
        try await engine.installCompletionCandidateForTesting(candidate, receivedAt: .seconds(10))
        let offered = await engine.snapshot()
        let intent = try makeIntent(offered, action: .detectedEnd)
        let ended = try await engine.commitCompletion(intent, at: .seconds(11))
        #expect(ended.flight == original)
        #expect(ended.recording?.closure?.cause == .automatic)
        let snapshot = try await store.readSnapshot(id: intent.recordingID)
        guard case .flightCompletion(let record) = snapshot.events.last?.payload else { Issue.record("Missing ending"); return }
        #expect(record.candidate == candidate)
        let decoded = try FlightRecordingCoding.decoder.decode(FlightCompletionRecord.self,
            from: FlightRecordingCoding.encoder.encode(record))
        #expect(decoded == record)
        #expect(record.confirmedAt == start.addingTimeInterval(30))
        #expect(record.confirmsNavigation)
        #expect(snapshot.events.last?.origin == .pilot)
    }

    @Test("Navigation first preserves capture until a test-gated qualified stop; advisory Stopped never closes")
    func navigationFirst() async throws {
        let (engine, store, _) = try await fixture()
        try await engine.completeNavigationForTesting(at: start.addingTimeInterval(1))
        await engine.installPhaseForTesting(.init(phase: .stopped, gps: .receiving))
        #expect(await engine.snapshot().recording?.closure == nil)
        try await engine.installCompletionCandidateForTesting(candidate(), receivedAt: .seconds(10))
        let ended = await engine.snapshot()
        #expect(ended.recording?.closure?.outcome == .complete)
        let id = try #require(ended.recording?.id)
        #expect(try await store.readSnapshot(id: id).events.last?.origin == .automatic)
    }

    @Test("Keep Recording persists suppression; new candidates can remind; expired and moving candidates cannot confirm")
    func suppressionAndStaleCandidates() async throws {
        let (engine, store, _) = try await fixture()
        try await engine.installCompletionCandidateForTesting(candidate(), receivedAt: .seconds(10))
        let keep = try makeIntent(await engine.snapshot(), action: .keepRecording)
        let retained = try await engine.commitCompletion(keep, at: .seconds(11))
        #expect(retained.completionSuppressed)
        #expect(retained.recording?.closure == nil)
        let snapshot = try await store.readSnapshot(id: keep.recordingID)
        guard case .flightCompletion(let saved) = snapshot.events.last?.payload else { Issue.record("Suppression missing"); return }
        #expect(saved.action == .keepRecording)
        let old = try makeIntent(retained, action: .detectedEnd)
        _ = await engine.phaseSnapshot(at: .seconds(16))
        await #expect(throws: FlightRecordingEngine.EngineError.staleCompletion) {
            try await engine.commitCompletion(old, at: .seconds(16))
        }
        try await engine.installCompletionCandidateForTesting(candidate(), receivedAt: .seconds(20))
        #expect(await engine.snapshot().completionSuppressed == false)
        let moving = try makeIntent(await engine.snapshot(), action: .detectedEnd)
        let observation = sample(at: start.addingTimeInterval(22), speed: 4)
        _ = await engine.ingest(.sample(observation, receivedAt: observation.observedAt), monotonicTime: .seconds(21))
        await #expect(throws: FlightRecordingEngine.EngineError.staleCompletion) {
            try await engine.commitCompletion(moving, at: .seconds(21))
        }
    }

    @Test("Disk barriers reconcile a single operation without partial navigation or duplicate endings",
           arguments: ["beforeJournal", "afterJournal", "beforeManifest", "afterManifest"])
    func diskBarriers(_ barrier: String) async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let fail = Mutex(true)
        let store = DiskFlightRecordingStore(rootDirectory: root, completionBarrier: { reached in
            if reached == barrier, fail.withLock({ value in defer { value = false }; return value }) {
                throw FlightRecordingStoreError.operationFailed(id: nil)
            }
        })
        let (engine, _, original) = try await fixture(store: store)
        let baseIntent = try makeIntent(await engine.snapshot(), action: .manualEnd)
        let intent = FlightCompletionIntent(operationID: baseIntent.operationID, flightID: baseIntent.flightID,
            recordingID: baseIntent.recordingID, generation: baseIntent.generation, action: .manualEnd,
            candidateID: nil, confirmedAt: start.addingTimeInterval(30.123456789))
        if barrier == "beforeJournal" {
            await #expect(throws: (any Error).self) { try await engine.commitCompletion(intent, at: .seconds(10)) }
            #expect(await engine.snapshot().recording?.closure == nil)
        } else {
            // Failed acknowledgements after installation are reconciled durably.
            #expect(try await engine.commitCompletion(intent, at: .seconds(10)).recording?.closure?.outcome == .complete)
        }
        let disk = try await store.readSnapshot(id: intent.recordingID)
        #expect((disk.recording.closure != nil) == (barrier != "beforeJournal"))
        #expect((disk.recording.navigationState == .complete) == (barrier != "beforeJournal"))
        let ended = try await engine.commitCompletion(intent, at: .seconds(11))
        #expect(ended.flight == original)
        #expect(ended.recording?.closure?.outcome == .complete)
        let restored = try await DiskFlightRecordingStore(rootDirectory: root).readSnapshot(id: intent.recordingID)
        #expect(restored.events.count == 3)
        #expect(restored.recording.sourceSchemaVersion == 8)
        #expect(restored.recording.closure == ended.recording?.closure)
        #expect(try await engine.commitCompletion(intent, at: .seconds(12)) == ended)
        await #expect(throws: (any Error).self) {
            try await store.appendTrackBatch(.init(recordingID: intent.recordingID, segmentID: UUID(),
                samples: [try #require(RecordedTrackSample(sample(at: start, speed: 1)))]))
        }
    }

    @Test("Uncertain write outcomes stay unpublished until identical retry can reconcile")
    func uncertainOutcome() async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let blocked = Mutex(true)
        let store = DiskFlightRecordingStore(rootDirectory: root, completionBarrier: { stage in
            if ["afterJournal", "reconcile"].contains(stage), blocked.withLock({ $0 }) {
                throw FlightRecordingStoreError.operationFailed(id: nil)
            }
        })
        let (engine, _, _) = try await fixture(store: store)
        let intent = try makeIntent(await engine.snapshot(), action: .manualEnd)
        await #expect(throws: (any Error).self) { try await engine.commitCompletion(intent, at: .seconds(10)) }
        #expect(await engine.snapshot().recording?.closure == nil)
        await #expect(throws: (any Error).self) { try await engine.commitCompletion(intent, at: .seconds(11)) }
        #expect(await engine.snapshot().recording?.closure == nil)
        blocked.withLock { $0 = false }
        let ended = try await engine.commitCompletion(intent, at: .seconds(12))
        #expect(ended.recording?.closure?.outcome == .complete)
        #expect(try await store.readSnapshot(id: intent.recordingID).events.count == 3)
    }

    @Test("An uncertain candidate ending rejects a retry with changed candidate identity")
    func uncertainCandidateIdentity() async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let blocked = Mutex(false)
        let store = DiskFlightRecordingStore(rootDirectory: root, completionBarrier: { stage in
            if ["afterJournal", "reconcile"].contains(stage), blocked.withLock({ $0 }) {
                throw FlightRecordingStoreError.operationFailed(id: nil)
            }
        })
        let (engine, _, _) = try await fixture(store: store)
        try await engine.installCompletionCandidateForTesting(candidate(), receivedAt: .seconds(10))
        let intent = try makeIntent(await engine.snapshot(), action: .detectedEnd)
        blocked.withLock { $0 = true }
        await #expect(throws: (any Error).self) { try await engine.commitCompletion(intent, at: .seconds(11)) }
        let changed = FlightCompletionIntent(operationID: intent.operationID, flightID: intent.flightID,
            recordingID: intent.recordingID, generation: intent.generation, action: intent.action,
            candidateID: UUID(), confirmedAt: intent.confirmedAt)
        await #expect(throws: FlightRecordingEngine.EngineError.completionOutcomeUncertain) {
            try await engine.commitCompletion(changed, at: .seconds(12))
        }
        #expect(await engine.snapshot().recording?.closure == nil)
        blocked.withLock { $0 = false }
        #expect(try await engine.commitCompletion(intent, at: .seconds(12)).recording?.closure?.outcome == .complete)
    }

    @Test("Identity and generation mismatches leave completion unchanged")
    func staleIdentity() async throws {
        let (engine, _, _) = try await fixture()
        let snapshot = await engine.snapshot()
        let id = try #require(snapshot.recording?.id)
        let stale = FlightCompletionIntent(operationID: UUID(), flightID: snapshot.flight.id,
            recordingID: id, generation: UUID(), action: .manualEnd, candidateID: nil, confirmedAt: start.addingTimeInterval(30))
        await #expect(throws: FlightRecordingEngine.EngineError.staleCompletion) {
            try await engine.commitCompletion(stale, at: .seconds(10))
        }
        #expect(await engine.snapshot() == snapshot)
    }

    private func fixture(store suppliedStore: (any FlightRecordingStore)? = nil) async throws -> (FlightRecordingEngine, any FlightRecordingStore, Flight) {
        let store = suppliedStore ?? InMemoryFlightRecordingStore()
        let planID = UUID(), legID = UUID()
        let flight = await MainActor.run { Flight(flightPlanID: planID, legIDs: [legID], activeLegIndex: 0, executionMode: .noWind) }
        let engine = FlightRecordingEngine(store: store, flight: flight,
            flightPlanSnapshot: .init(id: planID, title: "Synthetic completion", legIDs: [legID]))
        await engine.arm()
        let promoted = try await engine.promoteForStartLeg(at: start, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        return (engine, store, promoted.flight)
    }

    private func makeIntent(_ snapshot: FlightRecordingEngineSnapshot, action: FlightCompletionRecord.Action) throws -> FlightCompletionIntent {
        let recording = try #require(snapshot.recording)
        return .init(operationID: UUID(), flightID: recording.flightID, recordingID: recording.id,
                     generation: snapshot.completionGeneration, action: action,
                     candidateID: action == .manualEnd ? nil : snapshot.completionCandidate?.id,
                     confirmedAt: start.addingTimeInterval(30))
    }

    private func candidate() -> FlightCompletionRecord.Candidate {
        .init(id: UUID(), landingEstimate: start.addingTimeInterval(5.125),
              landingConfirmedAt: start.addingTimeInterval(10.25), stopEstimate: start.addingTimeInterval(15.5),
              stopConfirmedAt: start.addingTimeInterval(20.75), policyVersion: "synthetic")
    }

    private func sample(at date: Date, speed: Double) -> AircraftLocationSample {
        .init(coordinate: .init(latitudeDegrees: 32, longitudeDegrees: 34.8), observedAt: date,
              horizontalAccuracyMeters: 3, altitudeMeters: 100, verticalAccuracyMeters: 5,
              trueCourseDegrees: nil, courseAccuracyDegrees: nil, groundSpeedMetersPerSecond: speed,
              speedAccuracyMetersPerSecond: 0.2)
    }
}
