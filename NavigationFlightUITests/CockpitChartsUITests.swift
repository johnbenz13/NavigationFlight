import XCTest

@MainActor
final class CockpitChartsUITests: ScopedUITestCase {
    private let circuit = "cockpit-chart-aip-llhz-chart-11"

    override func setUp() {
        continueAfterFailure = false
    }

    func testChartsViewerReturnsToListAndMapDuringAnActiveLeg() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = try launch()
        app.buttons["start-leg"].tap()
        let checklist = app.buttons["leg-start-checklist-close"]
        XCTAssertTrue(checklist.waitForExistence(timeout: 5))
        checklist.tap()

        let timer = app.descendants(matching: .any)["cockpit-time"].firstMatch
        let recording = app.buttons["recording-status"]
        XCTAssertTrue(recording.waitForExistence(timeout: 5))
        let recordingBefore = recording.label
        XCTAssertTrue(recordingBefore.contains("Recording"))
        XCTAssertTrue(timer.label.contains("Elapsed from leg start"))
        let positionCheck = app.descendants(matching: .any)["position-check-control"].firstMatch
        XCTAssertTrue(positionCheck.exists)

        app.buttons["navigation-map-layers"].tap()
        let drift = app.switches["map-tools-toggle-drift-lines"]
        tapDriftSwitch(drift)
        XCTAssertEqual(drift.value as? String, "0")
        capture("map-display")
        app.buttons["close-navigation-map"].tap()
        showMapTools(app).tap()
        waitForCharts(app)
        if UIDevice.current.userInterfaceIdiom == .phone {
            let header = app.buttons["close-cockpit-charts"].frame
            XCTAssertGreaterThan(header.minY, app.frame.minY + 44)
            XCTAssertLessThan(header.minY, app.frame.minY + app.frame.height * 0.2)
        }
        capture("charts-panel")
        XCTAssertFalse(app.buttons["cockpit-chart-aip-llha-chart-01"].exists)
        let selected = app.buttons["cockpit-chart-aip-llib-chart-05"]
        reveal(selected, app: app)
        XCTAssertTrue(selected.label.contains("LLIB"))
        selected.tap()

        let fit = app.buttons["charts-fit-page"]
        XCTAssertTrue(fit.waitForExistence(timeout: 5))
        capture("chart-fit")
        app.buttons["Zoom in"].tap()
        capture("chart-zoom")

        app.buttons["charts-viewer-back"].tap()
        waitForCharts(app)
        reveal(selected, app: app)
        selected.tap()
        XCTAssertTrue(fit.waitForExistence(timeout: 5))
        app.buttons["charts-viewer-close"].tap()

        XCTAssertTrue(recording.waitForExistence(timeout: 5))
        XCTAssertEqual(recording.label, recordingBefore)
        XCTAssertTrue(timer.label.contains("Elapsed from leg start"))
        XCTAssertTrue(positionCheck.exists)
        XCTAssertFalse(app.staticTexts["cockpit-charts-title"].exists)
        XCTAssertFalse(app.buttons["start-leg"].exists)
        capture("returned-map")
        app.buttons["navigation-map-layers"].tap()
        XCTAssertEqual(drift.value as? String, "0")
    }

    func testUnreadableChartCanReturnAndOpenArrivalCircuit() throws {
        let app = try launch(broken: true)
        openCharts(app)
        reveal(app.buttons[circuit], app: app)
        app.buttons[circuit].tap()
        XCTAssertTrue(app.staticTexts["Chart unavailable"].waitForExistence(timeout: 5))
        capture("chart-error")
        app.buttons["charts-error-back"].tap()
        waitForCharts(app)
        app.buttons["close-cockpit-charts"].tap()
        app.buttons["start-leg"].tap()
        let checklist = app.buttons["leg-start-checklist-close"]
        if checklist.waitForExistence(timeout: 5) { checklist.tap() }
        openCharts(app)
        let arrival = app.buttons["cockpit-chart-aip-llib-chart-05"]
        reveal(arrival, app: app, upwards: false)
        XCTAssertTrue(arrival.label.contains("LLIB"))
        arrival.tap()
        XCTAssertTrue(app.buttons["charts-fit-page"].waitForExistence(timeout: 5))
        app.buttons["charts-viewer-close"].tap()
        XCTAssertFalse(app.buttons["start-leg"].exists)
    }

    func testNoEndpointsAndSameEndpoint() throws {
        let app = try launch { $0.removeValue(forKey: "departureAerodromeReference"); $0.removeValue(forKey: "arrivalAerodromeReference") }
        openCharts(app)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "does not specify a departure")).firstMatch.exists)
        capture("no-endpoints")
        app.terminate()

        let shared = try launch { $0["arrivalAerodromeReference"] = $0["departureAerodromeReference"] }
        openCharts(shared)
        capture("shared-endpoint")
        reveal(shared.buttons[circuit], app: shared)
        XCTAssertEqual(shared.buttons.matching(identifier: circuit).count, 1)
        XCTAssertTrue(shared.buttons[circuit].label.contains("LLHZ"))
    }

    func testUnresolvedArrivalKeepsDepartureCharts() throws {
        let app = try launch { context in
            if var reference = context["arrivalAerodromeReference"] as? [String: Any],
               var snapshot = reference["snapshot"] as? [String: Any] {
                reference["catalogId"] = "unknown-field"
                snapshot["icao"] = "ZZZZ"
                reference["snapshot"] = snapshot
                context["arrivalAerodromeReference"] = reference
            }
        }
        openCharts(app)
        XCTAssertFalse(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "could not identify")).firstMatch.exists)
        capture("unresolved-arrival")
        reveal(app.buttons[circuit], app: app)
        XCTAssertFalse(app.buttons["cockpit-chart-aip-llib-chart-05"].exists)
    }

    func testKnownArrivalWithoutChartsLeavesDepartureUsable() throws {
        try verifyKnownArrivalWithoutCharts(largeText: false)
    }

    func testKnownArrivalWithoutChartsAndLargeTextLeaveDepartureUsable() throws {
        try verifyKnownArrivalWithoutCharts(largeText: true)
    }

    private func verifyKnownArrivalWithoutCharts(largeText: Bool) throws {
        let app = try launch(emptyAerodrome: "llib", largeText: largeText)
        openCharts(app)
        let notice = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "No matching charts")).firstMatch
        XCTAssertFalse(notice.exists)
        capture(largeText ? "known-empty-arrival-large-text" : "known-empty-arrival-default")
        let departure = app.buttons["cockpit-chart-aip-llhz-chart-02"]
        reveal(departure, app: app)
        XCTAssertTrue(departure.label.contains("LLHZ"))
        departure.tap()
        XCTAssertTrue(app.buttons["charts-fit-page"].waitForExistence(timeout: 5))
        app.buttons["charts-viewer-close"].tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 5))
    }

    func testIPadRotationAndTabRoundTripKeepTheMapUsable() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launch()
        openCharts(app)
        XCUIDevice.shared.orientation = .landscapeLeft
        let orientation = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            app.frame.width > app.frame.height
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [orientation], timeout: 8), .completed)
        waitForCharts(app)
        capture("landscape-charts")
        reveal(app.buttons[circuit], app: app)
        app.buttons[circuit].tap()
        XCTAssertTrue(app.buttons["charts-fit-page"].waitForExistence(timeout: 5))
        capture("landscape-viewer")
        app.buttons["charts-viewer-close"].tap()
        let plans = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Flight Plans"))
        plans.allElementsBoundByIndex.first { $0.isHittable }?.tap()
        XCTAssertTrue(app.navigationBars["Flight Plans"].waitForExistence(timeout: 5))
        let cockpit = app.descendants(matching: .any).matching(identifier: "cockpit-tab")
        cockpit.allElementsBoundByIndex.first { $0.isHittable }?.tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["cockpit-charts-title"].exists)
    }

    func testPhaseSelectionCancelClearReviewAndRelaunch() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = try launch(seedLibrary: true)
        openCharts(app)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Before the first Start leg")).firstMatch.exists)
        capture("departure-defaults")
        app.buttons["choose-cockpit-charts"].tap()
        let circuitChoice = app.buttons["choose-cockpit-chart-aip-llhz-chart-11"]
        revealChoice(circuitChoice, app: app)
        circuitChoice.tap()
        let browse = app.buttons["browse-cockpit-chart-catalog"]
        revealChoice(browse, app: app)
        browse.tap()
        let haifa = app.buttons["choose-chart-aerodrome-llha"]
        XCTAssertTrue(haifa.waitForExistence(timeout: 5))
        assertTarget(haifa)
        capture("catalog-root")
        haifa.tap()
        let other = app.buttons["choose-cockpit-chart-aip-llha-chart-01"]
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        other.tap()
        app.buttons["Back to aerodromes"].tap()
        XCTAssertTrue(haifa.waitForExistence(timeout: 5))
        haifa.tap()
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        XCTAssertEqual(other.value as? String, "Selected")
        capture("catalog-browse")
        assertTarget(app.buttons["save-cockpit-chart-selection"])
        app.buttons["save-cockpit-chart-selection"].tap()
        waitForCharts(app)
        XCTAssertTrue(app.buttons[circuit].exists)
        XCTAssertFalse(app.buttons["cockpit-chart-aip-llhz-chart-02"].exists)
        capture("selected-only")
        app.buttons["choose-cockpit-charts"].tap()
        app.buttons["use-cockpit-chart-defaults"].tap()
        browse.tap()
        XCTAssertTrue(haifa.waitForExistence(timeout: 5))
        app.buttons["cancel-cockpit-chart-selection"].tap()
        waitForCharts(app)
        XCTAssertTrue(app.buttons[circuit].exists)
        app.buttons["close-cockpit-charts"].tap()
        app.buttons["start-leg"].tap()
        let checklist = app.buttons["leg-start-checklist-close"]
        if checklist.waitForExistence(timeout: 5) { checklist.tap() }
        openCharts(app)
        XCTAssertTrue(app.buttons[circuit].exists)
        app.buttons["choose-cockpit-charts"].tap()
        app.buttons["use-cockpit-chart-defaults"].tap()
        app.buttons["save-cockpit-chart-selection"].tap()
        waitForCharts(app)
        XCTAssertFalse(app.buttons[circuit].exists)
        XCTAssertTrue(app.buttons["cockpit-chart-aip-llib-chart-05"].exists)
        capture("arrival-defaults")
        app.buttons["choose-cockpit-charts"].tap()
        let arrival = app.buttons["choose-cockpit-chart-aip-llib-chart-05"]
        revealChoice(arrival, app: app)
        arrival.tap()
        app.buttons["save-cockpit-chart-selection"].tap()
        waitForCharts(app)
        app.buttons["close-cockpit-charts"].tap()
        app.terminate()
        // Same disposable library identity recovers the already-started Flight.
        app.launchForTesting()
        let resume = app.buttons["Continue Flight"]
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        resume.tap()
        XCTAssertTrue(app.buttons["map-tools-charts"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["start-leg"].exists)
        openCharts(app)
        XCTAssertTrue(app.buttons["cockpit-chart-aip-llib-chart-05"].exists)
        XCTAssertFalse(app.buttons[circuit].exists)
        capture("relaunch-selected")
        app.buttons["close-cockpit-charts"].tap()
        let plans = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Flight Plans"))
        plans.allElementsBoundByIndex.first { $0.isHittable }?.tap()
        let planRow = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "flight-plan-row-")).firstMatch
        if planRow.waitForExistence(timeout: 3) { planRow.tap() }
        let choose = app.buttons["review-choose-cockpit-charts"]
        for _ in 0..<5 where !choose.isHittable { app.swipeUp() }
        XCTAssertTrue(choose.exists)
        capture("review-entry")
        choose.tap()
        XCTAssertTrue(app.buttons["cancel-cockpit-chart-selection"].waitForExistence(timeout: 5))
        capture("review-chooser")
        app.buttons["cancel-cockpit-chart-selection"].tap()
    }

    func testSelectionFailureRetryAndUnavailableRecovery() throws {
        let app = try launch(failingSelection: true)
        openCharts(app)
        app.buttons["choose-cockpit-charts"].tap()
        let choice = app.buttons["choose-cockpit-chart-aip-llhz-chart-11"]
        revealChoice(choice, app: app)
        choice.tap()
        app.buttons["save-cockpit-chart-selection"].tap()
        let retry = app.buttons["retry-cockpit-chart-selection"]
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        capture("selection-save-failure")
        retry.tap()
        app.buttons["save-cockpit-chart-selection"].tap()
        waitForCharts(app)
        XCTAssertTrue(app.buttons[circuit].exists)
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_CHART_SELECTION_FAILURE_ONCE")
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_EMPTY_CHART_AERODROME"] = "llhz"
        app.launchForTesting()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 10))
        openCharts(app)
        XCTAssertTrue(app.descendants(matching: .any)["cockpit-chart-unavailable-aip-llhz-chart-11"].firstMatch.exists)
        XCTAssertFalse(app.buttons["cockpit-chart-aip-llib-chart-05"].exists)
        capture("selected-unavailable")
        app.buttons["choose-cockpit-charts"].tap()
        let retained = app.buttons["choose-cockpit-chart-aip-llhz-chart-11"]
        XCTAssertTrue(retained.waitForExistence(timeout: 5))
        retained.tap()
        app.buttons["save-cockpit-chart-selection"].tap()
        waitForCharts(app)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "No matching charts")).firstMatch.exists)
        capture("no-default-charts")
    }

    func testPartialDefaultsAndCatalogFailureKeepChooserRecoveryAvailable() throws {
        let partial = try launch(withoutCircuits: true)
        openCharts(partial)
        XCTAssertFalse(partial.buttons[circuit].exists)
        XCTAssertTrue(partial.buttons["cockpit-chart-aip-llhz-chart-02"].exists)
        XCTAssertTrue(partial.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Circuit chart unavailable")).firstMatch.exists)
        capture("partial-defaults")
        partial.buttons["choose-cockpit-charts"].tap()
        XCTAssertTrue(partial.buttons["cancel-cockpit-chart-selection"].waitForExistence(timeout: 5))
        partial.buttons["cancel-cockpit-chart-selection"].tap()
        partial.terminate()
        let missing = try launch(missingCatalog: true)
        openCharts(missing)
        missing.buttons["choose-cockpit-charts"].tap()
        let save = missing.buttons["save-cockpit-chart-selection"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled)
        XCTAssertTrue(missing.buttons["Retry opening catalog"].exists)
        capture("catalog-unavailable")
        missing.buttons["Retry opening catalog"].tap()
        XCTAssertFalse(save.isEnabled)
        missing.buttons["cancel-cockpit-chart-selection"].tap()
        waitForCharts(missing)
    }

    private func assertTarget(_ element: XCUIElement) {
        XCTAssertGreaterThanOrEqual(element.frame.width, 43.99)
        XCTAssertGreaterThanOrEqual(element.frame.height, 43.99)
    }

    private func revealChoice(_ row: XCUIElement, app: XCUIApplication) {
        let scroll = app.scrollViews["cockpit-chart-selection-scroll"]
        for _ in 0..<24 {
            let viewport = scroll.frame
            let target = row.frame
            if row.isHittable, viewport.contains(CGPoint(x: target.midX, y: target.midY)) { return }
            let movesUp = target.isEmpty || target.midY > viewport.midY
            let origin = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
            let destination = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: movesUp ? 0.33 : 0.77))
            origin.press(forDuration: 0.05, thenDragTo: destination)
        }
        XCTFail("Chart selection row is unreachable")
    }

    private func launch(
        broken: Bool = false,
        emptyAerodrome: String? = nil,
        largeText: Bool = false,
        failingSelection: Bool = false,
        seedLibrary: Bool = false,
        withoutCircuits: Bool = false,
        missingCatalog: Bool = false,
        change: ((inout [String: Any]) -> Void)? = nil
    ) throws -> XCUIApplication {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        var bytes = try Data(contentsOf: file.appending(
            path: "NavigationFlightTests/Fixtures/FPLNav/V7/Official/llhz-llib-via-jerusalem-v7.fplnav"
        ))
        if let change {
            var root = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
            var navigation = try XCTUnwrap(root["navigation"] as? [String: Any])
            var context = try XCTUnwrap(navigation["operationalContext"] as? [String: Any])
            change(&context)
            navigation["operationalContext"] = context
            root["navigation"] = navigation
            bytes = try JSONSerialization.data(withJSONObject: root)
        }
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] = bytes.base64EncodedString()
        if withoutCircuits { app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_NO_CIRCUIT_CHARTS"] = "1" }
        if missingCatalog { app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_NO_BUNDLED_CHARTS"] = "1" }
        if seedLibrary { app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS"] = bytes.base64EncodedString() }
        if failingSelection { app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_CHART_SELECTION_FAILURE_ONCE"] = "1" }
        if broken {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_UNREADABLE_CHART"] = "aip-llhz-chart-11"
        }
        if let emptyAerodrome {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_EMPTY_CHART_AERODROME"] = emptyAerodrome
        }
        if largeText {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"]
        }
        app.launchForTesting()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 10))
        return app
    }

    private func tapDriftSwitch(_ element: XCUIElement) {
        // SwiftUI exposes a labeled switch row containing the native switch.
        // The row's center is its label; activate the actual native control.
        let native = element.switches.firstMatch
        if native.exists { native.tap() } else { element.tap() }
    }

    private func showMapTools(_ app: XCUIApplication) -> XCUIElement {
        let charts = app.buttons["map-tools-charts"]
        XCTAssertTrue(charts.waitForExistence(timeout: 5))
        return charts
    }

    private func openCharts(_ app: XCUIApplication) {
        showMapTools(app).tap()
        waitForCharts(app)
    }

    private func waitForCharts(_ app: XCUIApplication) {
        let close = app.buttons["close-cockpit-charts"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        let usableTarget = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let frame = close.frame
            return frame.width >= 43.99 && frame.height >= 43.99
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [usableTarget], timeout: 5), .completed)
    }

    private func reveal(_ row: XCUIElement, app: XCUIApplication, upwards: Bool = true) {
        let list = app.scrollViews["cockpit-charts-scroll"]
        for _ in 0..<12 {
            let viewport = list.frame
            let target = row.frame
            let center = CGPoint(x: target.midX, y: target.midY)
            if viewport.contains(center), row.isHittable { return }

            let movesUp = target.isEmpty ? upwards : target.midY > viewport.midY
            let origin = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
            let destination = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: movesUp ? 0.33 : 0.77))
            origin.press(forDuration: 0.05, thenDragTo: destination)
        }
        XCTFail("Chart row is outside the visible Charts list or cannot be tapped: \(row.identifier)")
    }

    private func capture(_ name: String) {
        captureEvidence(name)
    }
}
