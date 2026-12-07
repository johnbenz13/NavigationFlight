import Foundation
import Testing
@testable import NavigationFlight

private final class V10FixtureLocator {}

struct FPLNavV10DecoderTests {
    @Test func sharedExamplePreservesOperationalPlan() throws {
        let plan = try FPLNavDecoder().decode(fixtureData("representative-v10"))
        let navigation = try #require(plan.plannedNavigation.plannedNavigation)

        #expect(plan.id.uuidString == "00000000-0000-4000-8000-000000000001")
        #expect(plan.createdAt == ISO8601DateFormatter().date(from: "2026-08-27T08:00:00Z"))
        #expect(plan.modifiedAt == ISO8601DateFormatter().date(from: "2026-08-27T09:00:00Z"))
        #expect(plan.waypoints.map(\.generatedNumber) == [1, 3, 4])
        #expect(plan.waypoints.map(\.position.latitudeDegrees) == [0, 0.016655413136178444, 0.03331082627235689])
        #expect(plan.waypoints.map(\.position.longitudeDegrees) == [0, 0, 0])
        #expect(navigation.legs.map(\.legID) == plan.legs.map(\.id))
        #expect(navigation.legs.map(\.magneticCourse.value) == [355, 355])
        #expect(navigation.legs.map { $0.withWind?.magneticHeading.value } == [355, 355])
        #expect(navigation.legs.map(\.noWind.groundSpeed.value) == [90, 60])
        #expect(navigation.legs.map(\.noWind.durationSeconds) == [40, 60])
        #expect(navigation.legs.map { $0.withWind?.timing.durationSeconds } == [40, 60])
        #expect(navigation.annotations.map(\.noWindTimeFromLegStartSeconds) == [16, 10, 40, 16, 28])
        #expect(navigation.frequenciesByPhase[.enRoute]?.map(\.frequency.value) == [120.5])
    }

    @Test(arguments: [false, true], [false, true])
    func appearanceVariantsAndUnknownMapMatchEquivalentV9(minuteMarks: Bool, driftLines: Bool) throws {
        let decoder = FPLNavDecoder()
        let expected = try decoder.decode(fixtureData("representative-v9", version: 9))

        var version10 = try fixtureObject("representative-v10")
        try changeMapID(in: &version10, to: "not-in-flight-catalog")
        for status in [nil, "applied", "customized"] {
            try changePresentation(in: &version10) {
                $0["showMinuteMarks"] = minuteMarks
                $0["showDriftLines"] = driftLines
                $0["appliedAppearanceSet"] = status.map {
                    ["name": "\u{FEFF} " + String(repeating: "😀", count: 80) + " \u{00A0}", "status": $0]
                }
            }
            #expect(try decoder.decode(JSONSerialization.data(withJSONObject: version10)) == expected)
        }
    }

    @Test(arguments: ["missing", "empty", "number", "boolean", "null"])
    func rejectsInvalidRequiredMapID(_ variant: String) async throws {
        var root = try fixtureObject("representative-v10")
        let invalidValues: [String: Any] = ["empty": "", "number": 42, "boolean": true, "null": NSNull()]
        try changeMapID(in: &root, to: invalidValues[variant])
        await #expect(throws: FlightPlanLibraryError.invalidFlightPlan) {
            let library = FlightPlanLibrary(store: DiskFlightPlanStore(rootDirectory: URL.temporaryDirectory.appending(path: UUID().uuidString)))
            _ = try await library.prepareImport(JSONSerialization.data(withJSONObject: root), importedAt: Date())
        }
    }

    @Test(arguments: ["showMinuteMarks", "showDriftLines"], ["missing", "number", "string", "null"])
    func rejectsInvalidRequiredAppearanceFlag(_ flag: String, _ variant: String) throws {
        var root = try fixtureObject("representative-v10")
        let invalidValues: [String: Any] = ["number": 1, "string": "false", "null": NSNull()]
        try changePresentation(in: &root) { $0[flag] = invalidValues[variant] }
        #expect(throws: (any Error).self) { try FPLNavDecoder().decode(JSONSerialization.data(withJSONObject: root)) }
    }

    @Test(arguments: ["null", "empty", "blank", "too-long", "unknown-status", "extra-key"])
    func rejectsInvalidAppearanceProvenance(_ variant: String) throws {
        var root = try fixtureObject("representative-v10")
        let invalidValues: [String: Any] = [
            "null": NSNull(),
            "empty": [String: String](),
            "blank": ["name": " \t", "status": "applied"],
            "too-long": ["name": String(repeating: "😀", count: 81), "status": "applied"],
            "unknown-status": ["name": "Training", "status": "unapplied"],
            "extra-key": ["name": "Training", "status": "applied", "localID": "device"],
        ]
        try changePresentation(in: &root) { $0["appliedAppearanceSet"] = invalidValues[variant] }
        #expect(throws: (any Error).self) { try FPLNavDecoder().decode(JSONSerialization.data(withJSONObject: root)) }
    }

    @Test func unknownMapDoesNotBypassChartTextOrExecutionValidation() throws {
        var original = try fixtureObject("representative-v10")
        try changeMapID(in: &original, to: "not-in-flight-catalog")

        var invalidText = original
        var navigation = try #require(invalidText["navigation"] as? [String: Any])
        var notes = try #require(navigation["chartTexts"] as? [[String: Any]])
        notes[0]["text"] = " \n "
        navigation["chartTexts"] = notes
        invalidText["navigation"] = navigation
        #expect(throws: FPLNavDecoderError.self) {
            try FPLNavDecoder().decode(JSONSerialization.data(withJSONObject: invalidText))
        }

        var invalidExecution = original
        var execution = try #require(invalidExecution["execution"] as? [String: Any])
        var legs = try #require(execution["legs"] as? [[String: Any]])
        legs[0]["magneticCourseDegrees"] = 720
        execution["legs"] = legs
        invalidExecution["execution"] = execution
        #expect(throws: FPLNavDecoderError.invalidV7Execution(
            .init(path: "execution.legs[0].magneticCourseDegrees", reason: "must be finite in [0, 360)")
        )) {
            try FPLNavDecoder().decode(JSONSerialization.data(withJSONObject: invalidExecution))
        }
    }

    @MainActor
    @Test func libraryReopensEditorExportWithOriginalBytes() async throws {
        let source = try await FlightPlanFileReader().data(from: fixtureURL("editor-v10"))
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let library = FlightPlanLibrary(store: DiskFlightPlanStore(rootDirectory: root))
        let proposal = try await library.prepareImport(source, importedAt: date)
        let imported = try await library.commit(proposal)
        let navigation = try #require(imported.flightPlan.plannedNavigation.plannedNavigation)

        #expect(imported.flightPlan.title == "Editor V10 Training Fixture")
        #expect(navigation.legs.map(\.noWind.groundSpeed.value) == [82])
        #expect(imported.sourceData == source)

        let reopened = FlightPlanLibrary(store: DiskFlightPlanStore(rootDirectory: root))
        #expect(try await reopened.plans() == [imported])
        #expect(try await reopened.prepareImport(source, importedAt: date.addingTimeInterval(10)) == .sameRevision(existing: imported))
    }

    private func fixtureData(_ name: String, version: Int = 10) throws -> Data {
        try Data(contentsOf: fixtureURL(name, version: version))
    }

    private func fixtureURL(_ name: String, version: Int = 10) throws -> URL {
        let bundle = Bundle(for: V10FixtureLocator.self)
        return try #require(bundle.url(forResource: name, withExtension: "fplnav",
                                          subdirectory: "Fixtures/FPLNav/V\(version)")
                            ?? bundle.url(forResource: name, withExtension: "fplnav"))
    }

    private func fixtureObject(_ name: String) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: fixtureData(name)) as? [String: Any])
    }

    private func changeMapID(in root: inout [String: Any], to value: Any?) throws {
        var workspace = try #require(root["workspace"] as? [String: Any])
        workspace["selectedMapId"] = value
        root["workspace"] = workspace
    }

    private func changePresentation(in root: inout [String: Any], _ change: (inout [String: Any]) -> Void) throws {
        var navigation = try #require(root["navigation"] as? [String: Any])
        var presentation = try #require(navigation["presentation"] as? [String: Any])
        change(&presentation)
        navigation["presentation"] = presentation
        root["navigation"] = navigation
    }
}
