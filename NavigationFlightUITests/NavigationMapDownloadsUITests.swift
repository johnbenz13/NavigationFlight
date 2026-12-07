import XCTest

@MainActor
final class NavigationMapDownloadsUITests: ScopedUITestCase {
    private let largest = "flight-merged-z8-14"
    private let north = "flight-north-z8-13"

    func testCatalogAndTransferLifecycleInPortrait() {
        XCUIDevice.shared.orientation = .portrait
        let app = makeApp()
        app.launchForTesting()
        let sidebar = app.buttons["ToggleSidebar"]
        if sidebar.exists, sidebar.label == "Hide Sidebar" { sidebar.tap() }
        openDownloads(app)

        XCTAssertTrue(app.staticTexts["Bundled North"].isHittable)
        XCTAssertTrue(app.staticTexts["Available offline"].isHittable)
        captureEvidence("maps-first-offline-entry")

        let download = app.buttons["map-download-\(largest)"]
        reveal(download, in: app)
        let expectedSizes = [
            (north, "126 MB"), ("flight-north-z8-14", "329 MB"),
            ("flight-south-z8-13", "108 MB"), ("flight-south-z8-14", "263 MB"),
            ("flight-merged-z8-13", "215 MB"), (largest, "543 MB")
        ]
        for (id, size) in expectedSizes {
            XCTAssertEqual(app.staticTexts["map-size-\(id)"].label, size)
        }
        XCTAssertTrue(app.buttons["downloads-back"].isHittable)
        captureEvidence("maps-catalog-scrolled")

        download.tap()
        let alert = app.alerts["Download navigation map?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 4))
        XCTAssertTrue(alert.staticTexts["All Israel · Full detail (543 MB) will be downloaded for offline use."].exists)
        captureEvidence("maps-confirmation")
        alert.buttons["Cancel"].tap()
        XCTAssertFalse(app.buttons["map-cancel"].exists)
        XCTAssertEqual(app.staticTexts["map-size-\(largest)"].label, "543 MB")

        download.tap()
        alert.buttons["Download"].tap()
        let cancel = app.buttons["map-cancel"]
        reveal(cancel, in: app)
        XCTAssertEqual(app.staticTexts["map-bytes"].label, "248 MB of 543 MB")
        XCTAssertFalse(app.buttons["map-download-\(north)"].isEnabled)
        captureEvidence("maps-downloading")

        tab("Charts", in: app).tap()
        tab("More", in: app).tap()
        reveal(cancel, in: app)
        XCTAssertEqual(app.staticTexts["map-bytes"].label, "248 MB of 543 MB")
        captureEvidence("maps-reentry")
        cancel.tap()

        let canceled = app.staticTexts["Download canceled"]
        reveal(canceled, in: app)
        XCTAssertFalse(cancel.exists)
        captureEvidence("maps-canceled")
        reveal(download, in: app)
        XCTAssertEqual(download.label, "Retry download")
        download.tap()
        alert.buttons["Download"].tap()

        let verifying = app.staticTexts["map-verifying"]
        XCTAssertTrue(verifying.waitForExistence(timeout: 16))
        reveal(verifying, in: app)
        XCTAssertFalse(cancel.exists)
        XCTAssertEqual(app.staticTexts["map-bytes"].label, "543 MB of 543 MB")
        captureEvidence("maps-verifying")

        let installed = app.staticTexts["map-size-\(largest)"]
        XCTAssertTrue(installed.waitForExistence(timeout: 20))
        reveal(installed, in: app)
        XCTAssertEqual(installed.label, "543 MB · Installed")
        captureEvidence("maps-installed")

        app.terminate()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_MAP_DOWNLOADS"] = "offline"
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_DOWNLOADS"] = "offline"
        app.launchForTesting()
        openDownloads(app, expectedChartStatus: "Update status unavailable")
        reveal(installed, in: app)
        XCTAssertEqual(installed.label, "543 MB · Installed")
        captureEvidence("maps-installed-offline-relaunch")
        app.buttons["downloads-back"].tap()
        XCTAssertTrue(app.buttons["more-downloads"].waitForExistence(timeout: 5))
    }

    func testCatalogAndReturnOnIPadInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = makeApp()
        app.launchForTesting()
        openDownloads(app)
        let sidebar = app.buttons["ToggleSidebar"]
        if sidebar.exists, sidebar.label == "Show Sidebar" { sidebar.tap() }
        let lastOffer = app.staticTexts["map-size-\(largest)"]
        reveal(lastOffer, in: app)
        XCTAssertEqual(lastOffer.label, "543 MB")
        captureEvidence("maps-ipad-landscape-scrolled")
        app.buttons["downloads-back"].tap()
        XCTAssertTrue(app.buttons["more-downloads"].waitForExistence(timeout: 5))
    }

    func testSidebarOverlayOnIPadInPortrait() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .portrait
        let app = makeApp()
        app.launchForTesting()
        openDownloads(app)
        let sidebar = app.buttons["ToggleSidebar"]
        XCTAssertTrue(sidebar.waitForExistence(timeout: 5))
        if sidebar.label == "Hide Sidebar" { sidebar.tap() }
        captureEvidence("maps-ipad-portrait-tabs")
        app.buttons["ToggleSidebar"].firstMatch.tap()
        XCTAssertTrue(app.cells["More"].firstMatch.waitForExistence(timeout: 5))
        captureEvidence("maps-ipad-portrait-sidebar")
    }

    private func makeApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = "NavigationMaps-\(UUID())"
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_DOWNLOADS"] = "current"
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_MAP_DOWNLOADS"] = "held"
        return app
    }

    private func openDownloads(_ app: XCUIApplication, expectedChartStatus: String = "Up to date") {
        tab("More", in: app).tap()
        let downloads = app.buttons["more-downloads"]
        XCTAssertTrue(downloads.waitForExistence(timeout: 5))
        downloads.tap()
        let aipStatus = app.staticTexts["downloads-status"]
        let status = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", expectedChartStatus), object: aipStatus)
        XCTAssertEqual(XCTWaiter.wait(for: [status], timeout: 8), .completed)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !element.isHittable { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(element.isHittable)
    }

    private func tab(_ title: String, in app: XCUIApplication) -> XCUIElement {
        let cell = app.cells[title].firstMatch
        if cell.exists { return cell }
        return app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", title, "downloads-back")).firstMatch
    }
}
