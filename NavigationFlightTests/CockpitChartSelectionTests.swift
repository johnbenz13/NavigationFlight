import Foundation
import Testing
@testable import NavigationFlight

@MainActor
@Suite("Phase charts and durable per-plan selection")
struct CockpitChartSelectionTests {
    private func fixture() throws -> (Data, FlightPlan, ChartCatalog) {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "Fixtures/FPLNav/V7/Official/llhz-llib-via-jerusalem-v7.fplnav")
        let bytes = try Data(contentsOf: url)
        return (bytes, try FPLNavDecoder().decode(bytes), try ChartResources.bundled.loadCatalog())
    }

    private func list(_ catalog: ChartCatalog, _ plan: FlightPlan, started: Bool = false, selected: [CockpitChartReference] = []) -> CockpitChartAccessList {
        CockpitChartAccessList(catalog: catalog, departure: plan.operationalContext.departureAerodrome,
                              arrival: plan.operationalContext.arrivalAerodrome,
                              hasRecordedLegTiming: started, selected: selected)
    }

    @Test func actualRolesRetainCatalogOrderInBothPhases() throws {
        let (_, plan, catalog) = try fixture()
        for started in [false, true] {
            let aerodrome = try #require(catalog.aerodromes.first { $0.id == (started ? "llib" : "llhz") })
            let expected = aerodrome.charts.filter { $0.roles.contains(started ? .arrival : .departure) || $0.roles.contains(.circuit) }
            let resolved = list(catalog, plan, started: started)
            #expect(resolved.rows.map(\.id) == expected.map(\.id))
            #expect(Set(resolved.rows.map(\.id)).count == resolved.rows.count)
            #expect(resolved.notice == nil)
        }
    }

    @Test func missingCircuitAndUnresolvedEndpointNeverSubstitute() throws {
        let (_, plan, catalog) = try fixture()
        let noCircuit = ChartCatalog(schemaVersion: catalog.schemaVersion, releaseId: catalog.releaseId,
            snapshot: catalog.snapshot,
            aerodromes: catalog.aerodromes.map { aerodrome in
                ChartCatalog.Aerodrome(id: aerodrome.id, name: aerodrome.name, group: aerodrome.group,
                    identifiers: aerodrome.identifiers, charts: aerodrome.charts.filter { !$0.roles.contains(.circuit) })
            }, artifacts: catalog.artifacts)
        let partial = list(noCircuit, plan)
        #expect(!partial.rows.isEmpty)
        #expect(partial.notice?.contains("Circuit chart unavailable") == true)
        let missing = CockpitChartAccessList(catalog: catalog, departure: nil, arrival: plan.operationalContext.arrivalAerodrome,
                                            hasRecordedLegTiming: false, selected: [])
        #expect(missing.rows.isEmpty)
        #expect(missing.notice?.contains("departure") == true)
        let reference = try #require(plan.operationalContext.departureAerodrome)
        let conflict = AerodromeReference(catalogID: reference.catalogID, name: reference.name, position: reference.position,
                                         icao: "LLIB", localCode: reference.localCode)
        let unresolved = CockpitChartAccessList(catalog: catalog, departure: conflict, arrival: nil,
                                               hasRecordedLegTiming: false, selected: [])
        #expect(unresolved.rows.isEmpty)
        #expect(unresolved.notice?.contains("could not identify") == true)
    }

    @Test func explicitChoicesOverrideBothPhasesAndRetainMissingMetadata() throws {
        let (_, plan, catalog) = try fixture()
        let reference = CockpitChartReference(try #require(catalog.selection(for: "aip-llhz-chart-11")))
        let absent = catalog.fixtureWithoutCharts(for: "llhz")
        for started in [false, true] {
            let resolved = list(catalog, plan, started: started, selected: [reference, reference])
            #expect(resolved.rows.map(\.id) == [reference.id])
            let unavailable = list(absent, plan, started: started, selected: [reference])
            #expect(unavailable.rows.count == 1)
            #expect(unavailable.rows[0].selection == nil)
            #expect(unavailable.rows[0].reference == reference)
            #expect(unavailable.viewerRow(for: reference.id) == nil)
        }
    }

    @Test func diskRoundTripIsolationEmptyAndStaleRevision() async throws {
        let (_, plan, catalog) = try fixture()
        let reference = CockpitChartReference(try #require(catalog.selection(for: "aip-llhz-chart-11")))
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskCockpitChartSelectionStore(directory: directory)
        #expect(try await store.load(planID: plan.id) == nil)
        let saved = try await store.save(planID: plan.id, charts: [reference, reference], expectedRevision: nil)
        #expect(saved.charts == [reference])
        #expect(try await DiskCockpitChartSelectionStore(directory: directory).load(planID: plan.id) == saved)
        #expect(try await store.load(planID: UUID()) == nil)
        await #expect(throws: CockpitChartSelectionError.staleRevision) {
            try await store.save(planID: plan.id, charts: [], expectedRevision: nil)
        }
        #expect(try await store.load(planID: plan.id) == saved)
        let cleared = try await store.save(planID: plan.id, charts: [], expectedRevision: saved.revision)
        #expect(cleared.charts.isEmpty)
        #expect(cleared.revision != saved.revision)
    }

    @Test func failedReplacementPreservesExactDurableRecord() async throws {
        let (_, plan, catalog) = try fixture()
        let reference = CockpitChartReference(try #require(catalog.selection(for: "aip-llhz-chart-11")))
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskCockpitChartSelectionStore(directory: directory)
        let saved = try await store.save(planID: plan.id, charts: [reference], expectedRevision: nil)
        let path = directory.appending(path: plan.id.uuidString + ".json")
        let original = try Data(contentsOf: path)
        let failing = DiskCockpitChartSelectionStore(directory: directory, beforeWrite: { throw CocoaError(.fileWriteNoPermission) })
        await #expect(throws: (any Error).self) {
            try await failing.save(planID: plan.id, charts: [], expectedRevision: saved.revision)
        }
        #expect(try Data(contentsOf: path) == original)
        #expect(try await store.load(planID: plan.id) == saved)
    }

    @Test(arguments: ["{broken", "{\"version\":99}"])
    func malformedAndFutureBytesArePreserved(_ text: String) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let id = UUID()
        let url = directory.appending(path: id.uuidString + ".json")
        let bytes: Data
        if text.contains("99") {
            var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(
                CockpitChartSelectionRecord(planID: id, charts: []))) as? [String: Any])
            object["version"] = 99
            bytes = try JSONSerialization.data(withJSONObject: object)
        } else { bytes = Data(text.utf8) }
        try bytes.write(to: url)
        let store = DiskCockpitChartSelectionStore(directory: directory)
        await #expect(throws: (any Error).self) { try await store.load(planID: id) }
        await #expect(throws: (any Error).self) { try await store.save(planID: id, charts: [], expectedRevision: nil) }
        let controller = CockpitChartSelectionController(store: store)
        controller.catalog = try fixture().2
        let draft = controller.begin(planID: id)
        await controller.prepareDraft(draft)
        #expect(controller.draft?.canSave == false)
        #expect(controller.draft?.error != nil)
        #expect(controller.plans[id]?.error != nil)
        controller.save(draft)
        await controller.waitForWrites()
        await controller.retry(draft)
        #expect(controller.draft?.canSave == false)
        #expect(try Data(contentsOf: url) == bytes)
    }

    @Test func failedSaveRetainsCommittedAndDraftThenRetryRequiresExplicitSave() async throws {
        let (_, plan, catalog) = try fixture()
        let reference = CockpitChartReference(try #require(catalog.selection(for: "aip-llhz-chart-11")))
        let controller = CockpitChartSelectionController(store: InMemoryCockpitChartSelectionStore(failNextSaves: 1))
        controller.catalog = catalog
        let id = controller.begin(planID: plan.id)
        await controller.prepareDraft(id)
        controller.toggle(reference, draftID: id)
        controller.save(id)
        controller.save(id)
        await controller.waitForWrites()
        #expect(controller.plans[plan.id]?.record == nil)
        #expect(controller.draft?.charts == [reference])
        #expect(controller.draft?.error != nil)
        await controller.retry(id)
        #expect(controller.plans[plan.id]?.record == nil)
        #expect(controller.draft?.charts == [reference])
        controller.save(id)
        await controller.waitForWrites()
        #expect(controller.plans[plan.id]?.record?.charts == [reference])
        #expect(controller.completedDraftID == id)
        let cancel = controller.begin(planID: plan.id)
        await controller.prepareDraft(cancel)
        controller.clear(draftID: cancel)
        controller.cancel(cancel)
        #expect(controller.plans[plan.id]?.record?.charts == [reference])
    }

    @Test func staleDraftReloadsRevisionWithoutLosingChoices() async throws {
        let (_, plan, catalog) = try fixture()
        let reference = CockpitChartReference(try #require(catalog.selection(for: "aip-llhz-chart-11")))
        let store = InMemoryCockpitChartSelectionStore()
        let controller = CockpitChartSelectionController(store: store)
        controller.catalog = catalog
        let id = controller.begin(planID: plan.id)
        await controller.prepareDraft(id)
        controller.toggle(reference, draftID: id)
        let external = try await store.save(planID: plan.id, charts: [], expectedRevision: nil)
        controller.save(id)
        await controller.waitForWrites()
        #expect(controller.draft?.charts == [reference])
        await controller.retry(id)
        #expect(controller.draft?.revision == external.revision)
        controller.save(id)
        await controller.waitForWrites()
        #expect(try await store.load(planID: plan.id)?.charts == [reference])
    }

    @Test func firstStartLaterReadyAndRecoveredJournalKeepArrivalPhase() async throws {
        let (source, plan, catalog) = try fixture()
        let time = Date(timeIntervalSince1970: 10_000)
        var flight = Flight(flightPlanID: plan.id, legIDs: plan.legs.map(\.id), activeLegIndex: 0,
                            executionMode: .noWind, progressionPolicy: .manualNextLeg)
        #expect(!flight.hasRecordedLegTiming)
        #expect(throws: (any Error).self) { try flight.reachCurrentWaypoint(at: time) }
        #expect(!flight.hasRecordedLegTiming)
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskFlightRecordingStore(rootDirectory: directory)
        let engine = FlightRecordingEngine(store: store, flight: flight,
            flightPlanSnapshot: .init(id: plan.id, title: plan.title, legIDs: flight.legIDs, sourceData: source))
        let started = try await engine.promoteForStartLeg(at: time, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        flight = started.flight
        #expect(flight.hasRecordedLegTiming)
        #expect(throws: (any Error).self) { try flight.startLeg(at: time) }
        try flight.identifyDestination(at: time.addingTimeInterval(10))
        try flight.reachCurrentWaypoint(at: time.addingTimeInterval(20))
        #expect(flight.legState == .ready)
        #expect(flight.hasRecordedLegTiming)
        #expect(list(catalog, plan, started: flight.hasRecordedLegTiming).heading == "ARRIVAL · LLIB")
        let journalBefore = try await store.readSnapshot(id: started.recording.id)
        let preferences = CockpitChartSelectionController(store: InMemoryCockpitChartSelectionStore())
        preferences.catalog = catalog
        let id = preferences.begin(planID: plan.id)
        await preferences.prepareDraft(id)
        preferences.save(id)
        await preferences.waitForWrites()
        let journalAfter = try await store.readSnapshot(id: started.recording.id)
        #expect(journalAfter.events == journalBefore.events)
        #expect(journalAfter.recording.flightPlanSnapshot.sourceData == source)
        let recovery = FlightRecoveryCoordinator(store: store, now: { time.addingTimeInterval(30) })
        let recovered = try await recovery.continueFlight(id: started.recording.id, at: time.addingTimeInterval(30),
                                                        elapsed: .seconds(30), eventID: UUID())
        #expect(recovered.flight.hasRecordedLegTiming)
        #expect(list(catalog, recovered.flightPlan, started: recovered.flight.hasRecordedLegTiming).heading == "ARRIVAL · LLIB")
    }

    @Test func pendingPresentationsAreInvalidatedWithoutReopeningChooser() {
        var state = CockpitPresentationState()
        state.showCharts()
        state.showChartChooser(UUID())
        state.dismissForPositionCheck()
        #expect(state.chartChooserID == nil)
        #expect(!state.isChartsPresented)
        state.mapSheetDidDismiss()
        #expect(state.viewerChartID == nil)
        state.showCharts()
        state.openChart("old", fromCompactSheet: true)
        state.dismissForPositionCheck()
        state.mapSheetDidDismiss()
        #expect(state.viewerChartID == nil)
    }

    @Test func acceptedWriteCannotDismissNewerChooserOrModifyAnotherPlan() async throws {
        let (_, plan, catalog) = try fixture()
        let reference = CockpitChartReference(try #require(catalog.selection(for: "aip-llhz-chart-11")))
        let store = SuspendedChartSelectionStore()
        let controller = CockpitChartSelectionController(store: store)
        controller.catalog = catalog
        let first = controller.begin(planID: plan.id)
        await controller.prepareDraft(first)
        controller.toggle(reference, draftID: first)
        controller.save(first)
        await store.waitUntilSaving()
        controller.cancel(first)
        let otherPlan = UUID()
        let second = controller.begin(planID: otherPlan)
        await controller.prepareDraft(second)
        await store.releaseSave()
        await controller.waitForWrites()
        #expect(controller.plans[plan.id]?.record?.charts == [reference])
        #expect(controller.plans[otherPlan]?.record == nil)
        #expect(controller.draft?.id == second)
        #expect(controller.draft?.charts.isEmpty == true)
        #expect(controller.completedDraftID != first)
    }

    @Test func pinnedViewerKeepsOldSelectionAndResourcesWhenListChanges() throws {
        let (_, plan, catalog) = try fixture()
        let departure = list(catalog, plan)
        let row = try #require(departure.viewerRow(for: "aip-llhz-chart-11"))
        let pinned = CockpitChartViewerInput(row: row, catalog: catalog, resources: .bundled)
        let arrival = list(catalog.fixtureWithoutCharts(for: "llhz"), plan, started: true)
        #expect(arrival.viewerRow(for: pinned.id) == nil)
        #expect(pinned.id == "aip-llhz-chart-11")
        #expect(pinned.catalog.selection(for: pinned.id) != nil)
        #expect(pinned.resources.bundleRoot == ChartResources.bundled.bundleRoot)
    }

    @Test func noCatalogDisablesCommitAndSourceBytesAreUnchanged() async throws {
        let (bytes, plan, _) = try fixture()
        let store = InMemoryCockpitChartSelectionStore()
        let controller = CockpitChartSelectionController(store: store)
        let id = controller.begin(planID: plan.id)
        await controller.prepareDraft(id)
        controller.save(id)
        await controller.waitForWrites()
        #expect(try await store.load(planID: plan.id) == nil)
        #expect(try FPLNavDecoder().decode(bytes) == plan)
        #expect(try fixture().0 == bytes)
    }
}


private actor SuspendedChartSelectionStore: CockpitChartSelectionStore {
    private let backing = InMemoryCockpitChartSelectionStore()
    private var started = false
    private var waiting: CheckedContinuation<Void, Never>?
    private var released = false
    private var gate: CheckedContinuation<Void, Never>?

    func load(planID: UUID) async -> CockpitChartSelectionRecord? { await backing.load(planID: planID) }

    func save(planID: UUID, charts: [CockpitChartReference], expectedRevision: UUID?) async throws -> CockpitChartSelectionRecord {
        started = true
        waiting?.resume()
        waiting = nil
        if !released { await withCheckedContinuation { gate = $0 } }
        return try await backing.save(planID: planID, charts: charts, expectedRevision: expectedRevision)
    }

    func waitUntilSaving() async {
        if !started { await withCheckedContinuation { waiting = $0 } }
    }

    func releaseSave() {
        released = true
        gate?.resume()
        gate = nil
    }
}
