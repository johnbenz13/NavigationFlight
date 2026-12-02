import Foundation
import Synchronization
import Testing
@testable import NavigationFlight

@Suite("Completion reminder recovery")
@MainActor
struct FlightCompletionRecoveryTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("Continue restores pending evidence and suppression without granting current stop authority",
           arguments: ["pending", "suppressed"])
    func restoresReminder(_ scenario: String) async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await CompletionRecoveryFixture.populateIfNeeded(store: store, sourceData: source(),
                                                             scenario: scenario, now: now)
        let original = try #require(await store.packages().first?.snapshot)
        let recovery = FlightRecoveryCoordinator(store: DiskFlightRecordingStore(rootDirectory: root), now: { now })
        await recovery.bootstrap()
        let before = try await store.readSnapshot(id: original.recording.id)
        await recovery.bootstrap()
        #expect(try await store.readSnapshot(id: original.recording.id) == before)
        let restored = try await recovery.continueFlight(id: original.recording.id, at: now,
                                                         elapsed: .seconds(120), eventID: UUID())
        #expect(restored.completionRecord == original.pendingCompletionRecord)
        #expect(restored.recording.recoveryWindowSeconds == original.recording.recoveryWindowSeconds)
        #expect(recovery.state != .none)
        let runtime = FlightRecordingCoordinator(store: store, monotonicNow: { .seconds(1_000) },
                                                 wallClockNow: { now })
        try await runtime.restore(restored)
        #expect(runtime.completionCandidate == original.pendingCompletionRecord?.candidate)
        #expect(runtime.completionSuppressed == (scenario == "suppressed"))
        #expect(runtime.showsCompletionReminder == (scenario == "pending"))
        #expect(runtime.completionRequiresManualConfirmation)
        #expect(runtime.snapshot.phase.phase == .unknown)
        #expect(runtime.snapshot.recording?.navigationState != .complete)
        recovery.finishRestoration(id: UUID())
        #expect(recovery.state != .none)
        recovery.finishRestoration(id: restored.recording.id)
        #expect(recovery.state == .none)
        await runtime.refreshPhase()
        #expect(runtime.completionCandidate == original.pendingCompletionRecord?.candidate)
        #expect(runtime.completionSuppressed == (scenario == "suppressed"))
        let historical = try #require(runtime.completionIntent(.detectedEnd))
        await runtime.completeFlight(historical)
        #expect(runtime.snapshot.recording?.closure == nil)
        let manual = try #require(runtime.completionIntent(.manualEnd))
        await runtime.completeFlight(manual)
        let ended = try await store.readSnapshot(id: restored.recording.id)
        #expect(ended.recording.closure?.outcome == .complete)
        #expect(ended.recording.closure?.cause == .manual)
        #expect(ended.events.compactMap { event -> FlightCompletionRecord? in
            if case .flightCompletion(let record) = event.payload { return record }; return nil
        }.first?.candidate == original.pendingCompletionRecord?.candidate)
        #expect(ended.events.last?.occurredAt == now)
        #expect(ended.events.filter { if case .flightCompletion(let record) = $0.payload { return record.endsFlight }; return false }.count == 1)
        #expect(!ended.events.contains { if case .waypointReached = $0.payload { return true }; return false })
    }

    @Test("Gate reads do not extend captured expiry; silence closes Incomplete once", arguments: ["pending", "suppressed"])
    func expiry(_ scenario: String) async throws {
        let store = InMemoryFlightRecordingStore()
        try await CompletionRecoveryFixture.populateIfNeeded(store: store, sourceData: source(),
                                                             scenario: scenario, now: now)
        let initial = try #require(await store.packages().first?.snapshot)
        let deadline = initial.latestDurableEvidenceAt.addingTimeInterval(initial.recording.recoveryWindowSeconds)
        let recovery = FlightRecoveryCoordinator(store: store, now: { deadline })
        await recovery.bootstrap()
        #expect(recovery.state == .reconciledExpired(count: 1))
        let ended = try await store.readSnapshot(id: initial.recording.id)
        #expect(ended.recording.closure?.outcome == .incomplete)
        #expect(ended.recording.closure?.cause == .recoveryExpired)
        #expect(ended.recording.navigationState != .complete)
        #expect(ended.recording.closure?.closedAt == initial.latestDurableEvidenceAt)
        await recovery.bootstrap()
        #expect(try await store.readSnapshot(id: initial.recording.id) == ended)
        await #expect(throws: (any Error).self) {
            try await recovery.continueFlight(id: initial.recording.id, at: deadline,
                                               elapsed: .seconds(400), eventID: UUID())
        }
    }

    @Test("Process death at completion barriers resolves one journal operation before recovery publishes",
           arguments: ["beforeJournal", "afterJournal", "beforeManifest", "afterManifest"])
    func interruptedWrite(_ stage: String) async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let clean = DiskFlightRecordingStore(rootDirectory: root)
        try await CompletionRecoveryFixture.populateIfNeeded(store: clean, sourceData: source(),
                                                             scenario: "pending", now: now)
        let initial = try #require(await clean.packages().first?.snapshot)
        let recording = initial.recording
        let ending = FlightCompletionRecord(operationID: UUID(), recordingID: recording.id,
            flightID: recording.flightID, generation: UUID(), expectedSequence: recording.nextEventSequence,
            action: .manualEnd, confirmedAt: now, confirmsNavigation: true, candidate: nil)
        let reached = Mutex(false)
        let crashing: any FlightRecordingStore = DiskFlightRecordingStore(rootDirectory: root, completionBarrier: { barrier in
            if barrier == stage {
                reached.withLock { $0 = true }
                throw FlightRecordingStoreError.operationFailed(id: nil)
            }
        })
        await #expect(throws: (any Error).self) {
            try await crashing.commitCompletion(.init(record: ending, startedAt: recording.startedAt))
        }
        #expect(reached.withLock { $0 })
        let reopened: any FlightRecordingStore = DiskFlightRecordingStore(rootDirectory: root)
        let recovery = FlightRecoveryCoordinator(store: reopened, now: { now })
        await recovery.bootstrap()
        let snapshot = try await reopened.readSnapshot(id: recording.id)
        if stage == "beforeJournal" {
            #expect(snapshot.recording.closure == nil)
            #expect(snapshot.pendingCompletionRecord == initial.pendingCompletionRecord)
            #expect(recovery.state != .none)
        } else {
            #expect(recovery.state == .none)
            #expect(snapshot.recording.closure?.outcome == .complete)
            #expect(snapshot.events.filter { $0.id == ending.operationID }.count == 1)
            try await reopened.commitCompletion(.init(record: ending, startedAt: recording.startedAt))
            #expect(try await reopened.readSnapshot(id: recording.id) == snapshot)
        }
    }

    @Test("A package lost or unreadable during runtime handoff never publishes a reminder",
           arguments: [false, true])
    func unreadableRuntimeHandoff(_ readFailure: Bool) async throws {
        let store = InMemoryFlightRecordingStore()
        try await CompletionRecoveryFixture.populateIfNeeded(store: store, sourceData: source(),
                                                             scenario: "pending", now: now)
        let snapshot = try #require(await store.packages().first?.snapshot)
        let recovery = FlightRecoveryCoordinator(store: store, now: { now })
        await recovery.bootstrap()
        let recovered = try await recovery.continueFlight(id: snapshot.recording.id, at: now,
                                                           elapsed: .seconds(120), eventID: UUID())
        let unavailable = InMemoryFlightRecordingStore(failReadOnCall: readFailure ? 1 : nil,
            packageResults: readFailure ? [.available(snapshot)] : [])
        let runtime = FlightRecordingCoordinator(store: unavailable)
        await #expect(throws: (any Error).self) { try await runtime.restore(recovered) }
        #expect(runtime.activeRecordingID == nil)
        #expect(runtime.completionCandidate == nil)
        #expect(!runtime.showsCompletionReminder)
        #expect(recovery.state != .none)
    }

    @Test("Reconciled completion evidence stays available without directory writes",
           arguments: ["pending", "suppressed", "completed-quarter", "completed-near-second"])
    func reconciledReadWithoutWrites(_ scenario: String) async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await CompletionRecoveryFixture.populateIfNeeded(store: store, sourceData: source(),
                                                             scenario: scenario, now: now)
        let seeded = try #require(await store.packages().first?.snapshot)
        let confirmedAt = now.addingTimeInterval(scenario == "completed-quarter" ? 0.25 : 0.999)
        if scenario.hasPrefix("completed") {
            let recording = seeded.recording
            let ending = FlightCompletionRecord(operationID: UUID(), recordingID: recording.id,
                flightID: recording.flightID, generation: UUID(), expectedSequence: recording.nextEventSequence,
                action: .manualEnd, confirmedAt: confirmedAt, confirmsNavigation: true, candidate: nil)
            let writer: any FlightRecordingStore = store
            try await writer.commitCompletion(.init(record: ending, startedAt: recording.startedAt))
        }
        let original = try await store.readSnapshot(id: seeded.recording.id)
        if scenario.hasPrefix("completed") {
            #expect(original.recording.closure?.closedAt == confirmedAt)
        }
        let directory = root.appending(path: original.recording.id.uuidString.lowercased())
        let manifestURL = directory.appending(path: "manifest.json")
        let manifest = try Data(contentsOf: manifestURL)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: directory.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path) }
        // Prove replacement is unavailable rather than assuming chmod has effect.
        #expect(throws: (any Error).self) {
            try Data().write(to: directory.appending(path: "unavailable-write.tmp"))
        }
        let reopened = DiskFlightRecordingStore(rootDirectory: root)
        #expect(try await reopened.readSnapshot(id: original.recording.id) == original)
        let available = try #require(await reopened.packages().first?.snapshot)
        #expect(available == original)
        #expect(try Data(contentsOf: manifestURL) == manifest)
    }

    private func source() throws -> Data {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        return try Data(contentsOf: root.appending(path: "Fixtures/FPLNav/V7/Official/representative-v7.fplnav"))
    }
}

private extension FlightRecordingPackageResult {
    var snapshot: FlightRecordingReadSnapshot? {
        if case .available(let snapshot) = self { return snapshot }
        return nil
    }
}
