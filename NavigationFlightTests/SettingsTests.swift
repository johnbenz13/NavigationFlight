import Foundation
import Testing
@testable import NavigationFlight

@MainActor
@Suite("Device Settings")
struct SettingsTests {
    @Test("Foundation preferences round-trip without resetting the checklist", arguments: [
        PreferenceChange.phoneConsoleCollapsed(false), .phoneConsoleCollapsed(true),
        .toolbarVisibility(.alwaysVisible), .toolbarVisibility(.onMapTap),
        .showDriftLines(false), .progression(.manual),
        .destinationReporting(.identifyThenReached), .destinationReporting(.reachedOnly),
        .undoDuration(.none), .undoDuration(.fiveSeconds), .undoDuration(.tenSeconds), .undoDuration(.twentySeconds),
        .recoveryWindow(.oneMinute), .recoveryWindow(.twoMinutes),
        .recoveryWindow(.fiveMinutes), .recoveryWindow(.tenMinutes)
    ])
    func typedFoundationValues(_ change: PreferenceChange) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskSettingsStore(directory: directory)
        try await store.save(.startChecklist(.establishHeading))
        try await store.save(change)
        var expected = AppPreferences(startChecklist: .establishHeading)
        expected.apply(change)
        #expect(await DiskSettingsStore(directory: directory).load().preferences == expected)
    }

    @Test("Toolbar missing, unknown and malformed values fall back independently", arguments: [
        "{}", "invalid", "{\"version\":1,\"value\":\"unknown\"}", "{\"version\":99,\"value\":\"onMapTap\"}"
    ])
    func toolbarFallback(_ invalid: String) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskSettingsStore(directory: directory)
        #expect(await store.load().preferences.toolbarVisibility == .alwaysVisible)
        try await store.save(.showDriftLines(false))
        try Data(invalid.utf8).write(to: directory.appending(path: "cockpit.toolbarVisibility.json"))
        let result = await store.load().preferences
        #expect(result.toolbarVisibility == .alwaysVisible)
        #expect(!result.showDriftLines)
    }

    @Test("Toolbar failed write retains durable and effective choice; Retry succeeds")
    func toolbarSaveFailure() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let controller = SettingsController(store: DiskSettingsStore(directory: directory, failNextSaves: 1))
        await controller.bootstrap()
        controller.change(.toolbarVisibility(.onMapTap))
        await controller.waitForPendingChanges()
        #expect(controller.preferences.toolbarVisibility == .alwaysVisible)
        #expect(await DiskSettingsStore(directory: directory).load().preferences.toolbarVisibility == .alwaysVisible)
        #expect(controller.failedAttempt?.change == .toolbarVisibility(.onMapTap))
        controller.retry()
        await controller.waitForPendingChanges()
        #expect(controller.preferences.toolbarVisibility == .onMapTap)
        #expect(await DiskSettingsStore(directory: directory).load().preferences.toolbarVisibility == .onMapTap)
        #expect(controller.failedAttempt == nil)
    }

    @Test("Phone console defaults expanded and invalid values fall back independently", arguments: [
        "{}", "invalid", "{\"version\":1,\"value\":\"collapsed\"}", "{\"version\":99,\"value\":true}"
    ])
    func phoneConsoleFallback(_ invalid: String) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskSettingsStore(directory: directory)
        #expect(await store.load().preferences.phoneConsoleCollapsed == false)
        try await store.save(.showDriftLines(false))
        try Data(invalid.utf8).write(to: directory.appending(path: "cockpit.phoneConsoleCollapsed.json"))
        let result = await store.load().preferences
        #expect(!result.phoneConsoleCollapsed)
        #expect(!result.showDriftLines)
    }

    @Test("Phone console failed writes preserve effective/durable choice until Retry", arguments: [false, true])
    func phoneConsoleSaveFailure(_ prior: Bool) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try await DiskSettingsStore(directory: directory).save(.phoneConsoleCollapsed(prior))
        let controller = SettingsController(store: DiskSettingsStore(directory: directory, failNextSaves: 1))
        await controller.bootstrap()
        controller.change(.phoneConsoleCollapsed(!prior))
        #expect(controller.hasPendingChanges)
        #expect(controller.preferences.phoneConsoleCollapsed == prior)
        await controller.waitForPendingChanges()
        #expect(!controller.hasPendingChanges)
        #expect(controller.preferences.phoneConsoleCollapsed == prior)
        #expect(await DiskSettingsStore(directory: directory).load().preferences.phoneConsoleCollapsed == prior)
        #expect(controller.failedAttempt?.change == .phoneConsoleCollapsed(!prior))
        controller.retry()
        await controller.waitForPendingChanges()
        #expect(controller.preferences.phoneConsoleCollapsed == !prior)
        #expect(await DiskSettingsStore(directory: directory).load().preferences.phoneConsoleCollapsed == !prior)
        #expect(controller.failedAttempt == nil)
        let reloaded = SettingsController(store: DiskSettingsStore(directory: directory))
        await reloaded.bootstrap()
        #expect(reloaded.preferences.phoneConsoleCollapsed == !prior)
    }

    @Test("Undo missing and invalid values default independently to five seconds", arguments: [
        "{}", "invalid", "{\"version\":1,\"value\":7}", "{\"version\":99,\"value\":20}"
    ])
    func undoFallback(_ invalid: String) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskSettingsStore(directory: directory)
        #expect(await store.load().preferences.undoDuration == .fiveSeconds)
        try await store.save(.showDriftLines(false))
        try Data(invalid.utf8).write(to: directory.appending(path: "cockpit.undoDurationSeconds.json"))
        let result = await store.load().preferences
        #expect(result.undoDuration == .fiveSeconds)
        #expect(!result.showDriftLines)
    }

    @Test("Undo save failure preserves choice and retry/dismiss semantics", arguments: [false, true])
    func undoSaveFailure(retry: Bool) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let controller = SettingsController(store: DiskSettingsStore(directory: directory, failNextSaves: 1))
        await controller.bootstrap()
        controller.change(.undoDuration(.twentySeconds))
        await controller.waitForPendingChanges()
        #expect(controller.preferences.undoDuration == .fiveSeconds)
        #expect(controller.failedAttempt?.change == .undoDuration(.twentySeconds))
        #expect(await DiskSettingsStore(directory: directory).load().preferences.undoDuration == .fiveSeconds)
        if retry { controller.retry() } else { controller.dismissFailure() }
        await controller.waitForPendingChanges()
        #expect(controller.failedAttempt == nil)
        #expect(controller.preferences.undoDuration == (retry ? .twentySeconds : .fiveSeconds))
        #expect(await DiskSettingsStore(directory: directory).load().preferences.undoDuration == controller.preferences.undoDuration)
    }

    @Test("Every checklist choice survives independent store reload", arguments: StartChecklistSelection.allCases)
    func checklistRelaunch(_ choice: StartChecklistSelection) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskSettingsStore(directory: directory)
        try await store.save(.showDriftLines(false))
        try await store.save(.startChecklist(choice))
        let reloaded = await DiskSettingsStore(directory: directory).load().preferences
        #expect(reloaded.startChecklist == choice)
        #expect(!reloaded.showDriftLines)
        #expect(reloaded.progression == .automatic)
        #expect(reloaded.recoveryWindow == .fiveMinutes)
    }

    @Test("Missing, malformed, unknown and future values fall back independently", arguments: [
        "{}", "invalid", "{\"version\":1,\"value\":\"unknown\"}", "{\"version\":99,\"value\":\"none\"}"
    ])
    func independentFallback(_ invalid: String) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskSettingsStore(directory: directory)
        try await store.save(.showDriftLines(false))
        let file = directory.appending(path: "cockpit.startChecklist.json")
        try Data(invalid.utf8).write(to: file)
        let unknownFile = directory.appending(path: "future.json")
        try Data("preserve".utf8).write(to: unknownFile)
        let result = await store.load().preferences
        #expect(result.startChecklist == .tzeKivun)
        #expect(!result.showDriftLines)
        #expect(try Data(contentsOf: file) == Data(invalid.utf8))
        #expect(try Data(contentsOf: unknownFile) == Data("preserve".utf8))
    }

    @Test("Failed first creation and replacement retain effective and saved values", arguments: [false, true])
    func failedWriteRetainsValue(_ existing: Bool) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        if existing { try await DiskSettingsStore(directory: directory).save(.startChecklist(.establishHeading)) }
        let controller = SettingsController(store: DiskSettingsStore(directory: directory, failNextSaves: 1))
        await controller.bootstrap()
        let prior = controller.preferences
        controller.change(.startChecklist(.none))
        await controller.waitForPendingChanges()
        #expect(controller.preferences == prior)
        #expect(controller.failedAttempt?.change == .startChecklist(.none))
        #expect(await DiskSettingsStore(directory: directory).load().preferences == prior)
        controller.retry()
        await controller.waitForPendingChanges()
        #expect(controller.preferences.startChecklist == .none)
        #expect(controller.failedAttempt == nil)
    }

    @Test("Legacy settings default to Manual and a failed save preserves that choice")
    func amendmentModeDefaultsAndSavesIndependently() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try await DiskSettingsStore(directory: directory).save(.showDriftLines(false))
        let controller = SettingsController(store: DiskSettingsStore(directory: directory, failNextSaves: 1))
        await controller.bootstrap()
        #expect(controller.preferences.routeAmendmentMode == .manual)
        controller.change(.routeAmendmentMode(.assisted))
        await controller.waitForPendingChanges()
        #expect(controller.preferences.routeAmendmentMode == .manual)
        #expect(controller.failedAttempt?.change == .routeAmendmentMode(.assisted))
        #expect(await DiskSettingsStore(directory: directory).load().preferences.routeAmendmentMode == .manual)
        controller.retry()
        await controller.waitForPendingChanges()
        #expect(controller.preferences.routeAmendmentMode == .assisted)
        let reloaded = await DiskSettingsStore(directory: directory).load().preferences
        #expect(reloaded.routeAmendmentMode == .assisted)
        #expect(!reloaded.showDriftLines)
    }

    @Test("Dismiss never retries or changes effective value")
    func dismissFailure() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let controller = SettingsController(store: DiskSettingsStore(directory: directory, failNextSaves: 1))
        await controller.bootstrap()
        controller.change(.startChecklist(.none))
        await controller.waitForPendingChanges()
        controller.dismissFailure()
        #expect(controller.failedAttempt == nil)
        #expect(controller.preferences.startChecklist == .tzeKivun)
    }

    @Test("Queued choices commit in order and preserve unrelated changes")
    func queuedChoices() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let controller = SettingsController(store: DiskSettingsStore(directory: directory, failNextSaves: 1))
        controller.change(.startChecklist(.none))
        controller.change(.showDriftLines(false))
        controller.change(.startChecklist(.establishHeading))
        await controller.waitForPendingChanges()
        #expect(controller.failedAttempt == nil)
        #expect(controller.preferences.startChecklist == .establishHeading)
        #expect(!controller.preferences.showDriftLines)
        #expect(await DiskSettingsStore(directory: directory).load().preferences == controller.preferences)
    }

    @Test("Destination reporting is a presentation projection of genuine identification")
    func destinationReportingProjection() {
        #expect(DestinationReportingMode.identifyThenReached.requiresIdentification(hasIdentification: false))
        #expect(!DestinationReportingMode.identifyThenReached.requiresIdentification(hasIdentification: true))
        #expect(!DestinationReportingMode.reachedOnly.requiresIdentification(hasIdentification: false))
        #expect(!DestinationReportingMode.reachedOnly.requiresIdentification(hasIdentification: true))
    }

    @Test("Destination reporting failures preserve the effective mode through dismiss and retry")
    func destinationReportingFailure() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let controller = SettingsController(store: DiskSettingsStore(directory: directory, failNextSaves: 1))
        await controller.bootstrap()
        #expect(controller.preferences.destinationReporting == .identifyThenReached)
        controller.change(.destinationReporting(.reachedOnly))
        await controller.waitForPendingChanges()
        #expect(controller.preferences.destinationReporting == .identifyThenReached)
        #expect(controller.failedAttempt?.change == .destinationReporting(.reachedOnly))
        controller.dismissFailure()
        #expect(controller.failedAttempt == nil)
        #expect(controller.preferences.destinationReporting == .identifyThenReached)
        controller.change(.destinationReporting(.reachedOnly))
        await controller.waitForPendingChanges()
        #expect(controller.preferences.destinationReporting == .reachedOnly)
        #expect(await DiskSettingsStore(directory: directory).load().preferences.destinationReporting == .reachedOnly)
    }

    @Test("Invalid destination reporting falls back independently", arguments: [
        "invalid", "{\"version\":1,\"value\":\"unknown\"}", "{\"version\":99,\"value\":\"reachedOnly\"}"
    ])
    func destinationReportingFallback(_ invalid: String) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskSettingsStore(directory: directory)
        try await store.save(.showDriftLines(false))
        try Data(invalid.utf8).write(to: directory.appending(path: "cockpit.destinationReporting.json"))
        let preferences = await store.load().preferences
        #expect(preferences.destinationReporting == .identifyThenReached)
        #expect(!preferences.showDriftLines)
    }

    @Test("A destination choice supersedes an older suspended failure without optimistic publication")
    func destinationReportingSaveOrdering() async {
        let store = SuspendedSettingsStore()
        let controller = SettingsController(store: store)
        await controller.bootstrap()
        controller.change(.destinationReporting(.reachedOnly))
        await store.waitUntilSuspended()
        #expect(controller.preferences.destinationReporting == .identifyThenReached)
        controller.change(.destinationReporting(.identifyThenReached))
        await store.release()
        await controller.waitForPendingChanges()
        #expect(controller.preferences.destinationReporting == .identifyThenReached)
        #expect(controller.failedAttempt == nil)
    }

    @Test("Presentation-only warning does not claim track loss")
    func accurateWarning() {
        let warning = RecordingStatusPresentation(status: .checklistPersistenceFailed)
        #expect(String(localized: warning.detail).contains("Checklist changes could not be saved"))
        #expect(!String(localized: warning.detail).contains("track data"))
        #expect(warning.tone == .caution)
    }

    @Test("A presentation write failure retains durable state and leaves navigation available")
    func presentationFailureDoesNotBlockNavigation() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskFlightRecordingStore(rootDirectory: directory, beforeAppend: { event in
            if event.payload == .cockpitPresentationChanged { throw CocoaError(.fileWriteNoPermission) }
        })
        let legs = [UUID(), UUID()]
        let flight = Flight(flightPlanID: UUID(), legIDs: legs, activeLegIndex: 0, executionMode: .noWind)
        let coordinator = FlightRecordingCoordinator(store: store)
        let time = Date(timeIntervalSince1970: 1_000)
        let started = try await coordinator.startLeg(flight: flight,
            flightPlanSnapshot: .init(id: flight.flightPlanID, title: "Test", legIDs: legs),
            at: time, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        var memory = try #require(started.cockpitContext)
        memory.checklists[legs[0]]?.reviewState = .noted
        await coordinator.recordPresentation(memory, at: time.addingTimeInterval(1))
        #expect(coordinator.presentationWriteFailed)
        #expect(coordinator.effectiveStatus == .checklistPersistenceFailed)
        let durable = try await store.readSnapshot(id: started.recording.id)
        #expect(durable.events.last?.cockpitContext?.checklists[legs[0]]?.reviewState == .pending)
        let arrival = try await coordinator.commitNavigation(.reachCurrentWaypoint(orderedActiveLegPointKeys: [],
            at: time.addingTimeInterval(2), elapsed: .seconds(2), eventIDs: [UUID(), UUID()]),
            context: memory, checklistSelection: .none)
        #expect(arrival.flight.activeLegIndex == 1)
        #expect(arrival.cockpitContext?.checklists[legs[1]]?.selection == StartChecklistSelection.none)
        #expect(!coordinator.presentationWriteFailed)
        let savedAfterArrival = try await store.readSnapshot(id: started.recording.id)
        #expect(savedAfterArrival.events.last?.cockpitContext?.checklists[legs[0]]?.reviewState == .noted)
        await coordinator.recordPresentation(memory, at: time.addingTimeInterval(2.5))
        #expect(!coordinator.presentationWriteFailed)
        var current = try #require(arrival.cockpitContext)
        current.areDriftLinesVisible.toggle()
        await coordinator.recordPresentation(current, at: time.addingTimeInterval(2.6))
        #expect(coordinator.presentationWriteFailed)
        await coordinator.recordPresentation(memory, at: time.addingTimeInterval(2.7))
        #expect(coordinator.presentationWriteFailed)
        try await coordinator.recordStorageDegradation(.trackWriteFailed, at: time.addingTimeInterval(3), elapsed: .seconds(3), eventID: UUID())
        #expect(coordinator.effectiveStatus == .recordingDegraded)
    }

    @Test("A suspended older save cannot publish an optimistic value or override a newer attempt")
    func suspendedSaveOrdering() async {
        let store = SuspendedSettingsStore()
        let controller = SettingsController(store: store)
        await controller.bootstrap()
        controller.change(.startChecklist(.none))
        await store.waitUntilSuspended()
        let newestID = controller.change(.startChecklist(.establishHeading))
        #expect(controller.preferences.startChecklist == .tzeKivun)
        await store.release()
        await controller.waitForPendingChanges()
        #expect(controller.preferences.startChecklist == .establishHeading)
        #expect(controller.failedAttempt == nil)
        #expect(controller.completedRequestID == newestID)
    }
}

private actor SuspendedSettingsStore: SettingsStore {
    private var first = true
    private var suspended = false
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var continuation: CheckedContinuation<Void, Never>?

    func load() -> SettingsLoadResult { .init(preferences: AppPreferences()) }

    func save(_ change: PreferenceChange) async throws {
        guard first else { return }
        first = false
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            suspended = true
            waiters.forEach { $0.resume() }
            waiters = []
        }
        throw CocoaError(.fileWriteNoPermission)
    }

    func waitUntilSuspended() async {
        guard !suspended else { return }
        await withCheckedContinuation { waiters.append($0) }
    }

    func release() {
        continuation?.resume()
        continuation = nil
    }
}
