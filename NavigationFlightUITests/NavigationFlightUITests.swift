//
//  NavigationFlightUITests.swift
//  NavigationFlightUITests
//
//  Created by Jonathan Bensaid on 10/10/2026.
//

import XCTest

final class NavigationFlightUITests: ScopedUITestCase {
    @MainActor
    func testIPadMapUnderlapRetainsCameraAcrossNativeNavigation() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try realFlightPlanData(named: "llhz-llmz"), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1"
        ])
        dismissCockpitSidebar(in: app)
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        XCTAssertEqual(map.frame.minY, 0, accuracy: 1)
        let portraitBottom = map.frame.maxY
        XCTAssertGreaterThan(app.buttons["amend-route"].frame.minY, tab(named: "Cockpit", in: app).frame.maxY)
        captureEvidence("322 Ready portrait")
        startAmendmentFixture(in: app)
        _ = try settledCameraValues(of: map)
        let renderer = try XCTUnwrap(rendererObservation(of: map)["renderer"] as? String)
        // A real pan establishes manual ownership; native layout must not refit it.
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.5)).press(forDuration: 0.1,
            thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.55)))
        let camera = try settledCameraValues(of: map)
        XCTAssertEqual(camera.last, 1)
        let heading = try XCTUnwrap(app.descendants(matching: .any)["cockpit-heading"].label
            .split(separator: ",").first { $0.contains("°") }).trimmingCharacters(in: .whitespaces)
        let timer = app.descendants(matching: .any)["cockpit-time"]
        XCTAssertTrue(timer.label.contains("Elapsed from leg start"))
        captureEvidence("322 Active portrait")
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 4))
            XCTAssertEqual(map.frame.minY, 0, accuracy: 1)
            assertCamera(camera, remainsOn: map)
            XCTAssertEqual(try rendererObservation(of: map)["renderer"] as? String, renderer)
            XCTAssertTrue(app.descendants(matching: .any)["cockpit-heading"].label.contains(heading))
            XCTAssertTrue(timer.label.contains("Elapsed from leg start"))
            let sidebar = app.buttons["ToggleSideBar"]
            XCTAssertTrue(sidebar.waitForExistence(timeout: 3))
            sidebar.tap()
            XCTAssertTrue(app.buttons["ToggleSidebar"].waitForExistence(timeout: 3))
            assertCamera(camera, remainsOn: map)
            XCTAssertEqual(try rendererObservation(of: map)["renderer"] as? String, renderer)
            captureEvidence("322 \(orientation.isLandscape ? "landscape" : "portrait") sidebar open")
            app.buttons["ToggleSidebar"].tap()
            XCTAssertTrue(sidebar.waitForExistence(timeout: 3))
            assertCamera(camera, remainsOn: map)
            XCTAssertEqual(try rendererObservation(of: map)["renderer"] as? String, renderer)
            captureEvidence("322 \(orientation.isLandscape ? "landscape" : "portrait") sidebar closed")
        }
        XCTAssertEqual(map.frame.maxY, portraitBottom, accuracy: 1, "No console overlap or bottom gap")
        tab(named: "Flight Plans", in: app).tap()
        XCTAssertTrue(app.staticTexts["No flight plans yet"].waitForExistence(timeout: 3))
        captureEvidence("322 Flight Plans unchanged")
        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 3))
        assertCamera(camera, remainsOn: map)
        XCTAssertEqual(try rendererObservation(of: map)["renderer"] as? String, renderer)
        XCTAssertTrue(timer.label.contains("Elapsed from leg start"))
        XCTAssertFalse(app.buttons["start-leg"].exists)
        // Explicit focus is still allowed after the layout-only transitions.
        app.buttons["show-whole-active-leg"].tap()
        _ = try settledCameraValues(of: map)
        XCTAssertEqual(try cameraValues(of: map).last, 0)
        let observation = try rendererObservation(of: map)
        let top = try XCTUnwrap(observation["topUnderlap"] as? Double)
        XCTAssertGreaterThan(top, 0)
        let exclusions = try XCTUnwrap(observation["viewportExclusions"] as? [[Double]])
        XCTAssertTrue(exclusions.contains { $0 == [0, 0, Double(map.frame.width), top] })
        let attachment = XCTAttachment(data: try JSONSerialization.data(withJSONObject: observation,
            options: [.prettyPrinted, .sortedKeys]), uniformTypeIdentifier: "public.json")
        attachment.name = "322 measured viewport and exclusions"
        attachment.lifetime = .keepAlways
        add(attachment)
        captureEvidence("322 explicit focus after roundtrip")
    }

    @MainActor
    func testPositionCheckApprovedMarkersPortrait() throws {
        XCUIDevice.shared.orientation = .portrait
        try verifyPositionCheckApprovedMarkers()
    }

    @MainActor
    func testPositionCheckApprovedMarkersLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyPositionCheckApprovedMarkers()
    }

    @MainActor
    private func verifyPositionCheckApprovedMarkers() throws {
        let plan = try fixtureData(named: "llhz-llib-via-jerusalem-v7", directory: "V7/Official")
        let orientation = XCUIDevice.shared.orientation.isLandscape ? "landscape" : "portrait"
        let cases = [
            ("recovery", "off-track-visible", "", "Rejoin active leg"),
            ("on-track", "on-track", "", "ON TRACK"),
            ("neutral", "off-track-visible", "unknown-course", "POSITION ONLY"),
            ("no-intercept", "off-track-visible", "no-intercept", "NO SENSIBLE INTERCEPT"),
            ("extreme", "offscreen", "", "OUTSIDE RECOVERY RANGE")
        ]
        for (name, scenario, sample, expected) in cases {
            let app = XCUIApplication()
            app.launchEnvironment = [
                "NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE": scenario,
                "NAVIGATION_FLIGHT_UI_TEST_PLAN": plan.base64EncodedString(),
                "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1",
                "NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_SAMPLE": sample
            ]
            app.launchForTesting()
            let control = app.descendants(matching: .any)["position-check-control"]
            let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS 'Ready'"), object: control)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 15), .completed)
            let map = app.descendants(matching: .any)["aviation-map"].firstMatch
            _ = try settledCameraValues(of: map)
            control.press(forDuration: 0.65)
            let recovery = app.descendants(matching: .any)["position-check-recovery"]
            XCTAssertTrue(recovery.waitForExistence(timeout: 3))
            XCTAssertTrue(recovery.label.contains(expected), recovery.label)
            _ = try settledCameraValues(of: map)
            let active = try rendererObservation(of: map)
            let marker = try XCTUnwrap(active["gpsMarker"] as? [String: Any])
            XCTAssertEqual(marker["kind"] as? String, name == "neutral" ? "neutral" : "directional")
            if name != "neutral" {
                XCTAssertEqual(marker["size"] as? [Double], [40, 40])
                XCTAssertEqual(marker["alignment"] as? String, "map")
            } else {
                XCTAssertNil(marker["trueCourse"])
            }
            XCTAssertEqual(recovery.frame.width, 285.5, accuracy: 2)
            if name == "recovery" { XCTAssertEqual(recovery.frame.height, 123.5, accuracy: 2) }
            captureEvidence("313 \(name) \(orientation) active")
            let attachment = XCTAttachment(data: try JSONSerialization.data(withJSONObject: active,
                options: [.prettyPrinted, .sortedKeys]), uniformTypeIdentifier: "public.json")
            attachment.name = "313 \(name) \(orientation) SDK"
            attachment.lifetime = .keepAlways
            add(attachment)
            control.tap()
            XCTAssertFalse(control.label.contains("Active"))
            _ = try settledCameraValues(of: map)
            let ended = try rendererObservation(of: map)
            XCTAssertEqual(ended["gpsSources"] as? [String], [])
            XCTAssertTrue((ended["gpsMarker"] as? [String: Any] ?? [:]).isEmpty)
            XCTAssertFalse(recovery.exists)
            captureEvidence("313 \(name) \(orientation) ended")
            app.buttons["waypoint-identified"].tap()
            XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 3))
            app.terminate()
        }
    }


    @MainActor
    func testPositionCheckViewportPortrait() throws {
        XCUIDevice.shared.orientation = .portrait
        try verifyPositionCheckViewport()
    }

    @MainActor
    func testPositionCheckViewportLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyPositionCheckViewport()
    }

    @MainActor
    private func verifyPositionCheckViewport() throws {
        let plan = try fixtureData(named: "llhz-llib-via-jerusalem-v7", directory: "V7/Official")
        let orientation = XCUIDevice.shared.orientation.isLandscape ? "landscape" : "portrait"
        for scenario in ["on-track", "off-track-visible", "offscreen"] {
            let app = XCUIApplication()
            app.launchEnvironment = [
                "NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE": scenario,
                "NAVIGATION_FLIGHT_UI_TEST_PLAN": plan.base64EncodedString(),
                "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1"
            ]
            app.launchForTesting()
            let control = app.descendants(matching: .any)["position-check-control"]
            let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS 'Ready'"), object: control)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 15), .completed)
            let map = app.descendants(matching: .any)["aviation-map"].firstMatch
            _ = try settledCameraValues(of: map)
            // Retain the authored phone fixture camera here; selecting ETA
            // refocuses it. The dedicated cancellation test covers that camera.
            if scenario == "off-track-visible", UIDevice.current.userInterfaceIdiom == .pad {
                app.buttons["cockpit-eta"].tap()
                XCTAssertTrue(app.buttons["commit-eta"].waitForExistence(timeout: 3))
                app.buttons["commit-eta"].tap()
            }
            _ = try settledCameraValues(of: map)
            let original = try rendererObservation(of: map)
            let before = try XCTUnwrap(original["camera"] as? [Double])
            let expectedAnnotations = (original["annotations"] as? [String])?.filter {
                !$0.contains("DestinationCallout")
            }
            let label = "311 \(scenario) \(orientation)"
            captureEvidence(label + " before")
            control.press(forDuration: 1.1)
            XCTAssertTrue(control.label.contains("Active"))
            _ = try settledCameraValues(of: map)
            let active = try rendererObservation(of: map)
            let during = try XCTUnwrap(active["camera"] as? [Double])
            captureEvidence(label + " active")
            let activeData = try JSONSerialization.data(withJSONObject: ["original": original, "active": active], options: [.sortedKeys, .prettyPrinted])
            let activeAttachment = XCTAttachment(data: activeData, uniformTypeIdentifier: "public.json")
            activeAttachment.name = label + " initial SDK observations"
            activeAttachment.lifetime = .keepAlways
            add(activeAttachment)
            for index in [0, 1, 3, 4] { XCTAssertEqual(before[index], during[index], accuracy: 0.000001) }
            XCTAssertEqual(original["cameraEdgeInsets"] as? [Double], active["cameraEdgeInsets"] as? [Double])
            XCTAssertEqual(original["userControlled"] as? Bool, active["userControlled"] as? Bool)
            if scenario == "offscreen" {
                XCTAssertLessThan(during[2], before[2])
                XCTAssertGreaterThan(active["viewportSetters"] as? Int ?? 0, 0)
            } else {
                XCTAssertEqual(before, during, "Visible marker must preserve every camera value")
                XCTAssertEqual(active["viewportSetters"] as? Int, 0)
                XCTAssertEqual(expectedAnnotations, active["annotations"] as? [String])
            }
            XCTAssertEqual(active["viewportResult"] as? String, "unchanged", "Stationary fresh fixes must settle without churn")
            XCTAssertEqual(active["calloutFrames"] as? [[Double]], [])
            if scenario == "off-track-visible", UIDevice.current.userInterfaceIdiom == .pad {
                XCTAssertTrue((original["annotations"] as? [String] ?? []).contains { $0.contains("DestinationCallout") })
            }
            if scenario == "on-track" {
                let next = app.buttons["next-leg-preview"]
                XCTAssertTrue(next.waitForExistence(timeout: 2))
                next.tap()
                let show = app.buttons["show-next-leg-on-map"]
                XCTAssertTrue(show.waitForExistence(timeout: 2))
                show.tap()
                app.buttons["Close next leg"].tap()
            } else {
                let from = map.coordinate(withNormalizedOffset: .init(dx: 0.45, dy: 0.6))
                from.press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: .init(dx: 0.55, dy: 0.65)))
            }
            _ = try settledCameraValues(of: map)
            let manual = try rendererObservation(of: map)
            XCTAssertEqual(manual["manualOverride"] as? Bool, true)
            control.press(forDuration: 1.1)
            XCTAssertTrue(control.label.contains("Active"))
            _ = try settledCameraValues(of: map)
            let restarted = try rendererObservation(of: map)
            XCTAssertEqual(manual["camera"] as? [Double], restarted["camera"] as? [Double])
            XCTAssertEqual(manual["viewportSetters"] as? Int, restarted["viewportSetters"] as? Int)
            XCTAssertEqual(restarted["manualOverride"] as? Bool, true)
            captureEvidence(label + " manual restarted")
            control.tap()
            XCTAssertFalse(control.label.contains("Active"))
            _ = try settledCameraValues(of: map)
            let restored = try rendererObservation(of: map)
            let after = try XCTUnwrap(restored["camera"] as? [Double])
            for (a, b) in zip(before, after) { XCTAssertEqual(a, b, accuracy: 0.000001) }
            XCTAssertEqual(expectedAnnotations, restored["annotations"] as? [String])
            XCTAssertEqual(restored["gpsSources"] as? [String], [])
            captureEvidence(label + " restored")
            let observations = try JSONSerialization.data(withJSONObject: ["original": original, "active": active,
                "manual": manual, "restarted": restarted, "restored": restored], options: [.sortedKeys, .prettyPrinted])
            let attachment = XCTAttachment(data: observations, uniformTypeIdentifier: "public.json")
            attachment.name = label + " actual SDK observations"
            attachment.lifetime = .keepAlways
            add(attachment)
            app.terminate()
        }
    }

    @MainActor
    func testPositionCheckRestoresRealChartPortrait() throws {
        XCUIDevice.shared.orientation = .portrait
        try verifyPositionCheckRestoration()
    }

    @MainActor
    func testPositionCheckRestoresRealChartLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyPositionCheckRestoration()
    }

    @MainActor
    func testPositionCheckCancelsSelectedCallout() throws {
        XCUIDevice.shared.orientation = .portrait
        try verifyPositionCheckRestoration(selectedCallout: true)
    }

    @MainActor
    private func rendererObservation(of map: XCUIElement) throws -> [String: Any] {
        let value = try XCTUnwrap(map.value as? String)
        let start = try XCTUnwrap(value.firstIndex(of: "{"))
        let data = try XCTUnwrap(String(value[start...]).data(using: .utf8))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @MainActor
    private func verifyPositionCheckRestoration(selectedCallout: Bool = false) throws {
        let plan = try fixtureData(named: "llhz-llib-via-jerusalem-v7", directory: "V7/Official")
        let orientation = XCUIDevice.shared.orientation.isLandscape ? "landscape" : "portrait"
        for manual in selectedCallout ? [false] : [false, true] {
            for exit in ["tap", "expiry", "signal-loss", "permission-loss"] {
                let app = XCUIApplication()
                app.launchEnvironment = [
                    "NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE": "offscreen",
                    "NAVIGATION_FLIGHT_UI_TEST_PLAN": plan.base64EncodedString(),
                    "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1",
                    "NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_CAMERA": manual ? "1" : "0",
                    "NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_EXIT": exit
                ]
                app.launchForTesting()
                let control = app.descendants(matching: .any)["position-check-control"]
                let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS 'Ready'"), object: control)
                XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 15), .completed)
                let map = app.descendants(matching: .any)["aviation-map"].firstMatch
                _ = try settledCameraValues(of: map)
                if manual {
                    let start = map.coordinate(withNormalizedOffset: .init(dx: 0.4, dy: 0.55))
                    let end = map.coordinate(withNormalizedOffset: .init(dx: 0.44, dy: 0.57))
                    start.press(forDuration: 0.1, thenDragTo: end)
                }
                if selectedCallout {
                    app.buttons["cockpit-eta"].tap()
                    let commit = app.buttons["commit-eta"]
                    XCTAssertTrue(commit.waitForExistence(timeout: 3))
                    // Cover both an uncommitted editor and a committed callout.
                    // Position Check must cancel either without changing committed ETA.
                    if exit == "expiry" || exit == "permission-loss" { commit.tap() }
                }
                let originalCamera = try settledCameraValues(of: map)
                let original = try rendererObservation(of: map)
                let heading = app.buttons["cockpit-heading"].label
                let eta = app.buttons["cockpit-eta"].label
                if selectedCallout {
                    XCTAssertTrue((original["annotations"] as? [String] ?? []).contains { $0.contains("DestinationCallout") })
                }
                let context = selectedCallout ? "canceled-callout" : manual ? "manual" : "automatic"
                let label = "148 \(orientation) \(context) \(exit)"
                captureEvidence(label + " before")
                control.press(forDuration: 1.1)
                XCTAssertTrue(control.label.contains("Active"))
                if exit == "tap" {
                    // Restart must retain A, including after a check-time gesture.
                    let from = map.coordinate(withNormalizedOffset: .init(dx: 0.4, dy: 0.55))
                    from.press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: .init(dx: 0.48, dy: 0.6)))
                    control.press(forDuration: 1.1)
                    XCTAssertTrue(control.label.contains("Active"))
                }
                if selectedCallout {
                    let active = try rendererObservation(of: map)
                    XCTAssertFalse((active["annotations"] as? [String] ?? []).contains { $0.contains("DestinationCallout") })
                    XCTAssertEqual(active["calloutFrames"] as? [[Double]], [])
                    XCTAssertNotEqual(active["viewportResult"] as? String, "cannotFit")
                }
                captureEvidence(label + " active")
                if exit == "tap" { control.tap() }
                let ended = XCTNSPredicateExpectation(predicate: NSPredicate(format: "NOT (label CONTAINS 'Active')"), object: control)
                XCTAssertEqual(XCTWaiter.wait(for: [ended], timeout: 12), .completed)
                _ = try settledCameraValues(of: map)
                assertCamera(originalCamera, remainsOn: map)
                let restored = try rendererObservation(of: map)
                XCTAssertEqual(original["renderer"] as? String, restored["renderer"] as? String, "Restore in the same map")
                for key in ["camera", "contentInset", "cameraEdgeInsets"] {
                    let before = try XCTUnwrap(original[key] as? [Double])
                    let after = try XCTUnwrap(restored[key] as? [Double])
                    XCTAssertEqual(before.count, after.count)
                    for (a, b) in zip(before, after) { XCTAssertEqual(a, b, accuracy: 0.000001, key) }
                }
                let originalAnnotations = original["annotations"] as? [String]
                let expectedAnnotations = selectedCallout
                    ? originalAnnotations?.filter { !$0.contains("DestinationCallout") } : originalAnnotations
                XCTAssertEqual(expectedAnnotations, restored["annotations"] as? [String])
                let beforeFrames = try XCTUnwrap(original["calloutFrames"] as? [[Double]])
                let afterFrames = try XCTUnwrap(restored["calloutFrames"] as? [[Double]])
                if selectedCallout {
                    XCTAssertFalse(beforeFrames.isEmpty)
                    XCTAssertTrue(afterFrames.isEmpty, "Canceled callouts must not reopen on any exit")
                } else {
                    XCTAssertEqual(beforeFrames.count, afterFrames.count)
                    for (before, after) in zip(beforeFrames, afterFrames) {
                        for (a, b) in zip(before, after) { XCTAssertEqual(a, b, accuracy: 1, "Callout geometry within one point") }
                    }
                }
                XCTAssertEqual(app.buttons["cockpit-heading"].label, heading)
                XCTAssertEqual(app.buttons["cockpit-eta"].label, eta)
                XCTAssertEqual(restored["gpsSources"] as? [String], [])
                XCTAssertFalse(app.descendants(matching: .any)["position-check-recovery"].exists)
                XCTAssertTrue(app.buttons["waypoint-identified"].exists)
                XCTAssertEqual(original["userControlled"] as? Bool, restored["userControlled"] as? Bool)
                let attachment = XCTAttachment(string: "Before: \(original)\nRestored: \(restored)")
                attachment.name = label + " actual renderer"
                attachment.lifetime = .keepAlways
                add(attachment)
                captureEvidence(label + " restored")
                app.terminate()
            }
        }
    }

    @MainActor
    func testPositionCheckNavigationSchemesPortrait() throws {
        XCUIDevice.shared.orientation = .portrait
        try verifyPositionCheckNavigationSchemes()
    }

    @MainActor
    func testPositionCheckNavigationSchemesLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyPositionCheckNavigationSchemes()
    }

    @MainActor
    private func verifyPositionCheckNavigationSchemes() throws {
        let plan = try fixtureData(named: "llhz-llib-via-jerusalem-v7", directory: "V7/Official")
        var commonCamera: [Double]?
        for scenario in ["on-track", "off-track-visible", "offscreen"] {
            let app = XCUIApplication()
            app.launchEnvironment = [
                "NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE": scenario,
                "NAVIGATION_FLIGHT_UI_TEST_PLAN": plan.base64EncodedString(),
                "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1"
            ]
            app.launchForTesting()
            let control = app.descendants(matching: .any)["position-check-control"]
            let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS 'Ready'"), object: control)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 15), .completed)
            XCTAssertFalse(app.buttons["start-leg"].exists)
            XCTAssertFalse(control.label.contains("Active"))
            XCTAssertTrue(app.buttons["waypoint-identified"].exists)
            let map = app.descendants(matching: .any)["aviation-map"]
            let camera = try settledCameraValues(of: map)
            XCTAssertEqual(camera[2], 10.5, accuracy: 0.001)
            XCTAssertEqual(camera[5], 0, "Fixture camera remains automatically owned")
            if let commonCamera {
                for index in 0..<5 { XCTAssertEqual(camera[index], commonCamera[index], accuracy: 0.00001) }
            } else { commonCamera = camera }
            let orientation = UIDevice.current.userInterfaceIdiom == .pad && XCUIDevice.shared.orientation.isLandscape ? "landscape" : "portrait"
            captureEvidence("310 \(scenario) before \(orientation)")
            control.press(forDuration: 1.1) // Existing threshold; shorter hold belongs to a later ticket.
            XCTAssertTrue(control.label.contains("Active"))
            if scenario == "on-track" {
                XCTAssertTrue(app.staticTexts["ON TRACK"].waitForExistence(timeout: 3))
            }
            captureEvidence("310 \(scenario) active \(orientation)")
            control.tap()
            XCTAssertFalse(control.label.contains("Active"))
            captureEvidence("310 \(scenario) ended \(orientation)")
            if scenario == "on-track" {
                app.buttons["waypoint-identified"].tap()
                XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 3))
                app.terminate()
                app.launchForTesting()
                let resetControl = app.descendants(matching: .any)["position-check-control"]
                let resetReady = XCTNSPredicateExpectation(
                    predicate: NSPredicate(format: "label CONTAINS 'Ready'"), object: resetControl
                )
                XCTAssertEqual(XCTWaiter.wait(for: [resetReady], timeout: 15), .completed)
                XCTAssertTrue(app.buttons["waypoint-identified"].exists, "Relaunch discards the previous flight's identified state")
                XCTAssertFalse(app.buttons["start-leg"].exists)
                XCTAssertFalse(resetControl.label.contains("Active"))
            }
            app.terminate()
        }
    }

    @MainActor
    func testContinuationReviewSummaryReturnAndRetry() throws {
        try verifyContinuationReviewRetry(fromSummary: true)
    }

    @MainActor
    func testContinuationReviewCockpitFailureAndSaving() throws {
        try verifyContinuationReviewRetry(fromSummary: false)
    }

    @MainActor
    func testContinuationReviewLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        try verifyContinuationReviewRetry(fromSummary: true, landscape: true)
    }

    @MainActor
    private func verifyContinuationReviewRetry(fromSummary: Bool, landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try completedSummaryPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped",
                "NAVIGATION_FLIGHT_UI_TEST_COMPLETED_SUMMARY": "normal",
                "NAVIGATION_FLIGHT_UI_TEST_CONTINUATION": "failure",
                "NAVIGATION_FLIGHT_UI_TEST_CONTINUATION_FAILURES": fromSummary ? "2" : "1",
                "NAVIGATION_FLIGHT_UI_TEST_CONTINUATION_SAVE_DELAY": fromSummary ? "0" : "1"])
        startAmendmentFixture(in: app)
        let back = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let entry = fromSummary ? "summary-return" : "cockpit"
        let suffix = landscape ? "landscape" : "portrait"
        if !fromSummary {
            back.tap()
            XCTAssertTrue(app.otherElements["flight-completion-summary"].waitForNonExistence(timeout: 5))
        }
        let resume = fromSummary
            ? app.otherElements["flight-completion-summary"].buttons["continue-this-flight"]
            : app.buttons["continue-this-flight"]
        let ready = expectation(for: NSPredicate(format: "isHittable == true"), evaluatedWith: resume)
        wait(for: [ready], timeout: 5)
        resume.tap()
        if fromSummary {
            let alert = app.alerts["Flight wasn’t continued"]
            XCTAssertTrue(alert.waitForExistence(timeout: 5))
            alert.buttons["Return to Cockpit"].tap()
        } else {
            XCTAssertTrue(app.staticTexts["Continuing Flight…"].waitForExistence(timeout: 3))
            XCTAssertTrue(app.staticTexts["Saving your correction. Recording remains stopped until this is confirmed."].exists)
            XCTAssertFalse(app.staticTexts["Ending Flight…"].exists)
            captureEvidence("279 continuation saving \(suffix)")
        }
        let title = app.staticTexts["Flight wasn’t continued"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label == %@",
            "Recording remains stopped until this correction is saved. Retry to reconcile the operation. Your original ending and history are preserved.")).firstMatch.exists)
        XCTAssertFalse(app.staticTexts["Flight completion wasn’t saved"].exists)
        XCTAssertTrue(app.buttons["recording-status"].label.contains("ended"))
        for action in [app.buttons["completion-return"], app.buttons["completion-retry"]] {
            XCTAssertTrue(action.isHittable)
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
        }
        captureEvidence("279 \(entry) continuation failure \(suffix)")
        if fromSummary {
            app.buttons["completion-return"].tap()
            XCTAssertFalse(title.exists)
            app.buttons["continue-this-flight"].tap()
            XCTAssertTrue(title.waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["recording-status"].label.contains("ended"))
            captureEvidence("279 repeated continuation failure \(suffix)")
        }
        app.buttons["completion-retry"].tap()
        let status = app.buttons["recording-status"]
        expectation(for: NSPredicate(format: "exists == true AND NOT label CONTAINS %@", "ended"), evaluatedWith: status)
        waitForExpectations(timeout: 10)
        XCTAssertFalse(title.exists)
        XCTAssertFalse(app.buttons["continue-this-flight"].exists)
        XCTAssertFalse(app.buttons["waypoint-reached"].exists)
        XCTAssertFalse(app.buttons["amend-route"].exists)
        captureEvidence("279 \(entry) reconciled \(suffix)")
    }

    @MainActor
    func testMistakenEndingPrimaryAndReturnedCockpit() throws {
        try verifyMistakenEnding(mode: "eligible", fromCockpit: true)
    }

    @MainActor
    func testMistakenEndingSummaryEntryAndFailureRetry() throws {
        try verifyMistakenEnding(mode: "eligible", fromCockpit: false)
        try verifyMistakenEnding(mode: "failure", fromCockpit: false)
    }

    @MainActor
    func testMistakenEndingExpired() throws {
        try verifyMistakenEnding(mode: "expired", fromCockpit: true)
    }

    @MainActor
    func testMistakenEndingLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        try verifyMistakenEnding(mode: "eligible", fromCockpit: true, landscape: true)
    }

    @MainActor
    func testMistakenEndingWithoutTrack() throws {
        try verifyMistakenEnding(mode: "no-track", fromCockpit: false)
    }

    @MainActor
    func testMistakenEndingUnavailableGeography() throws {
        try verifyMistakenEnding(mode: "unavailable", fromCockpit: false)
    }

    @MainActor
    private func verifyMistakenEnding(mode: String, fromCockpit: Bool, landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try completedSummaryPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped",
                "NAVIGATION_FLIGHT_UI_TEST_COMPLETED_SUMMARY": ["no-track", "unavailable"].contains(mode) ? "manual" : "normal",
                "NAVIGATION_FLIGHT_UI_TEST_SUMMARY_GEOGRAPHY": mode == "unavailable" ? "unavailable" : "available",
                "NAVIGATION_FLIGHT_UI_TEST_CONTINUATION": mode])
        startAmendmentFixture(in: app)
        let back = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let overview = app.otherElements["completion-overview"]
        expectation(for: NSPredicate(format: "value == %@", "Historical map loaded"), evaluatedWith: overview)
        waitForExpectations(timeout: 10)
        if mode == "unavailable" {
            XCTAssertTrue(app.staticTexts["Planned route · Unavailable → Unavailable"].exists)
            XCTAssertTrue(app.staticTexts["GPS unavailable"].exists)
        } else {
            assertCompletionChartRendered(overview)
        }
        let suffix = landscape ? "landscape" : "portrait"
        XCTAssertEqual(back.label, "Return to Cockpit")
        for action in [back, app.buttons["completion-open-debrief"]] {
            XCTAssertTrue(action.isHittable)
            XCTAssertTrue(app.frame.contains(action.frame))
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
        }
        var resume = app.otherElements["flight-completion-summary"].buttons["continue-this-flight"]
        if mode == "expired" {
            XCTAssertFalse(resume.exists)
            captureEvidence("272 expired summary \(suffix)")
            back.tap()
            XCTAssertTrue(app.buttons["view-flight-summary"].waitForExistence(timeout: 5))
            XCTAssertFalse(resume.exists)
            XCTAssertTrue(app.buttons["recording-status"].label.contains("ended"))
            captureEvidence("272 expired cockpit \(suffix)")
            app.buttons["view-flight-summary"].tap()
            XCTAssertTrue(back.waitForExistence(timeout: 5))
            return
        }
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "272 summary hierarchy"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        captureEvidence("272 inspected primary before continuation")
        XCTAssertTrue(resume.isHittable)
        XCTAssertGreaterThanOrEqual(resume.frame.height, 44)
        XCTAssertTrue(app.frame.contains(resume.frame))
        captureEvidence("272 \(mode) summary \(suffix)")
        if fromCockpit {
            back.tap()
            XCTAssertTrue(app.buttons["view-flight-summary"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["recording-status"].label.contains("ended"))
            resume = app.buttons["continue-this-flight"]
            XCTAssertTrue(resume.isHittable)
            XCTAssertGreaterThanOrEqual(resume.frame.height, 44)
            let review = app.buttons["view-flight-summary"]
            XCTAssertTrue(review.isHittable)
            XCTAssertGreaterThanOrEqual(review.frame.height, 44)
            XCTAssertTrue(app.frame.contains(review.frame))
            XCTAssertFalse(app.buttons["waypoint-reached"].exists)
            captureEvidence("272 eligible cockpit \(suffix)")
        }
        resume.tap()
        if mode == "failure" {
            let alert = app.alerts["Flight wasn’t continued"]
            XCTAssertTrue(alert.waitForExistence(timeout: 5))
            captureEvidence("272 continuation save failure \(suffix)")
            alert.buttons["Retry"].tap()
        }
        let status = app.buttons["recording-status"]
        expectation(for: NSPredicate(format: "exists == true AND NOT label CONTAINS %@", "ended"), evaluatedWith: status)
        waitForExpectations(timeout: 10)
        XCTAssertFalse(app.buttons["view-flight-summary"].exists)
        XCTAssertFalse(resume.exists)
        XCTAssertFalse(app.buttons["waypoint-reached"].exists)
        XCTAssertFalse(app.buttons["amend-route"].exists)
        captureEvidence("272 \(mode) same Flight resumed \(suffix)")
        status.tap()
        XCTAssertTrue(app.buttons["end-recording"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func assertCompletionChartRendered(_ overview: XCUIElement,
                                               file: StaticString = #filePath, line: UInt = #line) {
        // A fresh simulator can acknowledge the map before bundled raster tiles
        // reach the screenshot. Check rendered pixels instead of adding a sleep.
        let rendered = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            guard let image = overview.screenshot().image.cgImage else { return false }
            let row = image.width * 4
            var bytes = [UInt8](repeating: 0, count: row * image.height)
            let drawn = bytes.withUnsafeMutableBytes { storage in
                guard let context = CGContext(data: storage.baseAddress, width: image.width, height: image.height,
                    bitsPerComponent: 8, bytesPerRow: row, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue) else { return false }
                context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
                return true
            }
            guard drawn else { return false }
            var colored = 0, count = 0
            for y in stride(from: 0, to: image.height, by: 4) {
                for x in stride(from: 0, to: image.width, by: 4) {
                    let offset = y * row + x * 4
                    let r = Int(bytes[offset]), g = Int(bytes[offset + 1]), b = Int(bytes[offset + 2])
                    count += 1
                    if max(r, g, b) - min(r, g, b) > 15 { colored += 1 }
                }
            }
            return Double(colored) / Double(max(1, count)) > 0.15
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [rendered], timeout: 10), .completed,
                       "Bundled chart must be rendered before acceptance capture", file: file, line: line)
    }

    @MainActor
    func testCompletedSummaryEvidenceStates() throws {
        for mode in ["normal", "late", "manual", "partial", "missing", "delayed"] {
            try verifyCompletedSummary(mode: mode)
        }
    }

    @MainActor
    func testCompletedSummaryExplicitEntryWithMapTools() throws {
        let app = launchCockpit(planData: try completedSummaryPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped",
                "NAVIGATION_FLIGHT_UI_TEST_COMPLETED_SUMMARY": "partial"])
        startAmendmentFixture(in: app)
        let back = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        back.tap()
        XCTAssertTrue(app.buttons["navigation-map-layers"].exists)
        let review = app.buttons["view-flight-summary"]
        XCTAssertTrue(review.isHittable)
        XCTAssertGreaterThanOrEqual(review.frame.height, 44)
        review.tap()
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        captureEvidence("271 explicit summary with map tools portrait")
        back.tap()
        XCTAssertTrue(app.buttons["Charts"].exists)
        XCTAssertTrue(app.buttons["recording-status"].label.contains("ended"))
    }

    @MainActor
    func testCompletedSummaryReadRetryWithMapTools() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Nonmodal Map tools entry is an iPad interaction")
        for read in ["fail-once", "pending-once"] {
            let app = launchCockpit(planData: try completedSummaryPlanData(), positionCheckState: "ready",
                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped",
                    "NAVIGATION_FLIGHT_UI_TEST_COMPLETED_SUMMARY": "manual",
                    "NAVIGATION_FLIGHT_UI_TEST_SUMMARY_READ": read])
            startAmendmentFixture(in: app, dismissChecklist: false)
            if read == "fail-once" {
                let alert = app.alerts["Couldn’t Open Flight Summary"]
                XCTAssertTrue(alert.waitForExistence(timeout: 5))
                captureEvidence("278 R2 summary read failure portrait")
                alert.buttons["OK"].tap()
            }
            let close = app.buttons["leg-start-checklist-close"]
            if close.exists { close.tap() }
            let review = app.buttons["view-flight-summary"]
            XCTAssertTrue(review.waitForExistence(timeout: 5))
            XCTAssertFalse(app.buttons["completion-return-to-flight"].exists)
            app.buttons["navigation-map-layers"].tap()
            XCTAssertTrue(app.buttons["map-tools-charts"].exists)
            review.tap()
            let back = app.buttons["completion-return-to-flight"]
            XCTAssertTrue(back.waitForExistence(timeout: 5))
            let overview = app.otherElements["completion-overview"]
            expectation(for: NSPredicate(format: "value == %@", "Historical map loaded"), evaluatedWith: overview)
            waitForExpectations(timeout: 10)
            captureEvidence("278 R2 \(read) explicit summary portrait")
            back.tap()
            XCTAssertTrue(app.buttons["map-tools-charts"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["recording-status"].label.contains("ended"))
            captureEvidence("278 R2 \(read) preserved panel portrait")
            // The restored panel remains usable, not merely present.
            app.buttons["map-tools-charts"].tap()
            XCTAssertTrue(app.staticTexts["cockpit-charts-title"].waitForExistence(timeout: 5))
            XCTAssertFalse(back.exists)
        }
    }

    @MainActor
    func testCompletedSummaryDirectionalEndpointLabels() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        for direction in ["northeast", "east", "west"] {
            XCUIDevice.shared.orientation = .portrait
            let app = launchCockpit(planData: try completedSummaryPlanData(direction: direction), positionCheckState: "ready",
                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped",
                    "NAVIGATION_FLIGHT_UI_TEST_COMPLETED_SUMMARY": "manual"])
            startAmendmentFixture(in: app)
            let overview = app.otherElements["completion-overview"]
            expectation(for: NSPredicate(format: "value == %@", "Historical map loaded"), evaluatedWith: overview)
            waitForExpectations(timeout: 10)
            XCTAssertTrue(app.buttons["completion-open-debrief"].isHittable)
            captureEvidence("278 R1 \(direction) initial portrait")
            if UIDevice.current.userInterfaceIdiom == .pad {
                XCUIDevice.shared.orientation = .landscapeLeft
                captureEvidence("278 R1 \(direction) resized landscape")
            }
        }
    }

    @MainActor
    func testCompletedSummaryCompactWidths() throws {
        try verifyCompletedSummary(mode: "manual")
        try verifyCompletedSummary(mode: "partial")
    }

    @MainActor
    func testCompletedSummaryLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        try verifyCompletedSummary(mode: "partial", landscape: true)
    }

    @MainActor
    func testCompletedSummaryDebriefFailureAndCancel() throws {
        for outcome in ["failure", "loading"] {
            let app = launchCockpit(planData: try completedSummaryPlanData(), positionCheckState: "ready",
                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped",
                    "NAVIGATION_FLIGHT_UI_TEST_COMPLETED_SUMMARY": "manual",
                    "NAVIGATION_FLIGHT_UI_TEST_SUMMARY_DEBRIEF": outcome])
            startAmendmentFixture(in: app)
            let back = app.buttons["completion-return-to-flight"]
            XCTAssertTrue(back.waitForExistence(timeout: 5))
            app.buttons["completion-open-debrief"].tap()
            if outcome == "failure" {
                let retry = app.buttons["completion-debrief-retry"]
                XCTAssertTrue(retry.waitForExistence(timeout: 5))
                XCTAssertTrue(retry.isHittable)
                XCTAssertGreaterThanOrEqual(retry.frame.height, 44)
                captureEvidence("271 debrief failure portrait")
                retry.tap()
                XCTAssertTrue(app.staticTexts["Debrief couldn’t be opened"].waitForExistence(timeout: 5))
                XCTAssertGreaterThanOrEqual(app.buttons["completion-debrief-return"].frame.height, 44)
                app.buttons["completion-debrief-return"].tap()
            } else {
                let cancel = app.buttons["completion-debrief-cancel"]
                XCTAssertTrue(cancel.waitForExistence(timeout: 5))
                XCTAssertTrue(cancel.isHittable)
                XCTAssertGreaterThanOrEqual(cancel.frame.height, 44)
                captureEvidence("271 debrief loading portrait")
                cancel.tap()
            }
            XCTAssertTrue(back.waitForExistence(timeout: 5))
            back.tap()
            XCTAssertTrue(app.buttons["view-flight-summary"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["recording-status"].label.contains("ended"))
            app.buttons["view-flight-summary"].tap()
            XCTAssertTrue(back.waitForExistence(timeout: 5))
        }
    }

    @MainActor
    private func verifyCompletedSummary(mode: String, landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try completedSummaryPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped",
                "NAVIGATION_FLIGHT_UI_TEST_COMPLETED_SUMMARY": mode])
        startAmendmentFixture(in: app)
        let back = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let overview = app.otherElements["completion-overview"]
        expectation(for: NSPredicate(format: "value == %@", "Historical map loaded"), evaluatedWith: overview)
        waitForExpectations(timeout: 10)
        let open = app.buttons["completion-open-debrief"]
        for action in [back, open] {
            XCTAssertTrue(action.isHittable)
            XCTAssertTrue(app.frame.contains(action.frame))
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
        }
        if mode == "manual" {
            XCTAssertTrue(app.staticTexts["Recorded track unavailable"].exists)
            XCTAssertTrue(app.staticTexts["Landing and stop confirmed by pilot"].exists)
        }
        if mode == "partial" { XCTAssertTrue(app.staticTexts["Distance · partial"].exists) }
        captureEvidence("271 \(mode) summary \(landscape ? "landscape" : "portrait")")
        back.tap()
        XCTAssertTrue(app.buttons["view-flight-summary"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["recording-status"].label.contains("ended"))
        XCTAssertFalse(app.buttons["waypoint-reached"].exists)
        app.buttons["view-flight-summary"].tap()
        XCTAssertTrue(back.waitForExistence(timeout: 5))
    }

    @MainActor
    func testCompletedFlightSummaryPrimary() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try completedSummaryPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped"])
        startAmendmentFixture(in: app)
        let confirm = app.buttons["completion-confirm-navigation"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        let back = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        XCTAssertTrue(back.isHittable)
        XCTAssertGreaterThanOrEqual(back.frame.height, 44)
        captureEvidence("271 summary portrait")
        back.tap()
        let reopen = app.buttons["view-flight-summary"]
        XCTAssertTrue(reopen.waitForExistence(timeout: 5))
        XCTAssertTrue(reopen.isHittable)
        XCTAssertFalse(app.buttons["waypoint-reached"].exists)
        XCTAssertFalse(app.buttons["amend-route"].exists)
        captureEvidence("271 returned cockpit portrait")
        reopen.tap()
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        app.buttons["completion-open-debrief"].tap()
        XCTAssertTrue(app.buttons["completion-debrief-return"].waitForExistence(timeout: 10))
        captureEvidence("271 debrief portrait")
        app.buttons["completion-debrief-return"].tap()
        XCTAssertTrue(back.waitForExistence(timeout: 5))
    }


    @MainActor
    func testCompletionReminderRecovery() throws {
        try verifyCompletionRecovery()
    }

    @MainActor
    func testSuppressedCompletionReminderRecovery() throws {
        try verifyCompletionRecovery(suppressed: true)
    }

    @MainActor
    func testCompletionReminderRecoveryLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape coverage")
        try verifyCompletionRecovery(landscape: true)
    }

    @MainActor
    func testCompletionRecoveryExpiredWindow() throws {
        XCUIDevice.shared.orientation = .portrait
        let date = Date().timeIntervalSince1970
        let app = recoveryApp(state: nil, planData: try oneLegPlanData(), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_COMPLETION_RECOVERY": "pending",
            "NAVIGATION_FLIGHT_UI_TEST_RECOVERY_SEED_DATE": String(date),
            "NAVIGATION_FLIGHT_UI_TEST_RECOVERY_NOW": String(date + 300)
        ])
        XCTAssertTrue(app.staticTexts["Old Flights were saved"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Continue Flight"].exists)
        captureEvidence("FC recovery expired")
        app.terminate()
        app.launchForTesting()
        XCTAssertTrue(tab(named: "Flights", in: app).waitForExistence(timeout: 8))
        tab(named: "Flights", in: app).tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Incomplete")).firstMatch.waitForExistence(timeout: 5))
        captureEvidence("FC expired durable library")
    }

    @MainActor
    private func verifyCompletionRecovery(suppressed: Bool = false, landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let date = Date().timeIntervalSince1970
        let app = recoveryApp(state: nil, planData: try oneLegPlanData(), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_COMPLETION_RECOVERY": suppressed ? "suppressed" : "pending",
            "NAVIGATION_FLIGHT_UI_TEST_RECOVERY_SEED_DATE": String(date),
            "NAVIGATION_FLIGHT_UI_TEST_RECOVERY_NOW": String(date)
        ])
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let label = suppressed ? "suppressed" : "pending"
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 8))
        XCTAssertFalse(tab(named: "Cockpit", in: app).exists)
        captureEvidence("FC recovery gate \(label)")
        app.buttons["End as Incomplete"].tap()
        XCTAssertTrue(app.staticTexts["End this Flight as incomplete?"].waitForExistence(timeout: 3))
        captureEvidence("FC recovery incomplete confirmation")
        if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() }
        else { app.coordinate(withNormalizedOffset: .init(dx: 0.05, dy: 0.4)).tap() }
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 3))
        // Cold relaunch must preserve the same unresolved reminder and suppression.
        app.terminate()
        app.launchForTesting()
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 8))
        app.buttons["Continue Flight"].tap()
        XCTAssertTrue(app.buttons["recording-status"].waitForExistence(timeout: 8))
        dismissCockpitSidebar(in: app)
        let close = app.buttons["leg-start-checklist-close"]
        if close.exists { close.tap() }
        let confirm = app.buttons["completion-confirm-navigation"]
        if suppressed { XCTAssertFalse(confirm.exists) }
        else {
            XCTAssertTrue(confirm.waitForExistence(timeout: 4))
            XCTAssertTrue(confirm.isHittable)
            XCTAssertGreaterThanOrEqual(confirm.frame.height, 44)
            XCTAssertTrue(app.frame.contains(confirm.frame))
        }
        let status = app.buttons["recording-status"]
        XCTAssertFalse(status.label.contains("Prepared"))
        XCTAssertFalse(status.label.contains("ended"))
        captureEvidence("FC recovered \(label)")
        if suppressed {
            status.tap()
            let disclosure = app.buttons["disclosure-complete-navigation"]
            XCTAssertTrue(disclosure.waitForExistence(timeout: 3))
            XCTAssertTrue(app.staticTexts["recording-phase"].label.contains("Unknown"))
            captureEvidence("FC recovered disclosure")
            disclosure.tap()
        } else { confirm.tap() }
        let alert = app.alerts["End this Flight?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 4))
        XCTAssertTrue(alert.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "I have landed and stopped, and navigation is finished.")).firstMatch.exists)
        captureEvidence("FC recovered manual confirmation")
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 3))
        XCTAssertFalse(status.label.contains("ended"))
        if suppressed {
            status.tap()
            app.buttons["disclosure-complete-navigation"].tap()
        } else { confirm.tap() }
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        alert.buttons["Confirm & End Flight"].tap()
        let returnToFlight = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(returnToFlight.waitForExistence(timeout: 5))
        returnToFlight.tap()
        expectation(for: NSPredicate(format: "label == %@", "Recording ended · Complete"), evaluatedWith: status)
        waitForExpectations(timeout: 5)
        captureEvidence("FC recovery pilot confirmed")
    }

    @MainActor
    func testCompletionReminderActions() throws {
        try verifyCompletionReminder()
    }

    @MainActor
    func testCompletionReminderActionsLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape coverage")
        try verifyCompletionReminder(landscape: true)
    }

    @MainActor
    func testCompletionReminderPreservesExpandedLandscapeControls() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape coverage")
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped"])
        XCUIDevice.shared.orientation = .landscapeLeft
        startAmendmentFixture(in: app, dismissChecklist: false)
        let keep = app.buttons["completion-keep-recording"]
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        let close = app.buttons["leg-start-checklist-close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        captureEvidence("FC review expanded landscape")
        XCTAssertGreaterThanOrEqual(close.frame.minY, keep.frame.maxY)
        XCTAssertTrue(app.frame.contains(close.frame))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 3))
        app.buttons["leg-start-checklist-chip"].tap()
        XCTAssertTrue(close.waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(close.frame.minY, keep.frame.maxY)
        captureEvidence("FC review reopened landscape")
        app.buttons["leg-start-checklist-noted"].tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 3))
        let identify = app.buttons["waypoint-identified"]
        XCTAssertTrue(identify.waitForExistence(timeout: 3))
        XCTAssertTrue(identify.isHittable)
        XCTAssertTrue(app.frame.contains(identify.frame))
        XCTAssertGreaterThanOrEqual(identify.frame.height, 44)
        captureEvidence("FC review destination landscape")
        let instruments = app.scrollViews["landscape-console-instruments"]
        let frequencies = app.buttons["open-frequency-plan"]
        for _ in 0..<3 where !frequencies.isHittable { instruments.swipeUp() }
        XCTAssertTrue(frequencies.isHittable)
        XCTAssertTrue(app.frame.contains(frequencies.frame))
        XCTAssertTrue(app.frame.contains(identify.frame))
        captureEvidence("FC review frequencies landscape")
        instruments.swipeDown()
        identify.tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 3))
        XCTAssertTrue(keep.exists)
        captureEvidence("FC review identified landscape")
    }

    @MainActor
    private func verifyCompletionReminder(landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped"])
        startAmendmentFixture(in: app)
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        dismissCockpitSidebar(in: app)
        let orientation = landscape ? "landscape" : "portrait"
        let confirm = app.buttons["completion-confirm-navigation"]
        let keep = app.buttons["completion-keep-recording"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        for button in [confirm, keep] {
            XCTAssertTrue(button.isHittable)
            XCTAssertGreaterThanOrEqual(button.frame.height, 44)
            XCTAssertTrue(app.frame.contains(button.frame))
        }
        XCTAssertFalse(app.alerts.firstMatch.exists)
        captureEvidence("FC reminder \(orientation)")
        keep.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5))
        let status = app.buttons["recording-status"]
        XCTAssertTrue(status.label.contains("Recording"))
        captureEvidence("FC suppressed \(orientation)")
        status.tap()
        let disclosure = app.buttons["disclosure-complete-navigation"]
        XCTAssertTrue(disclosure.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(disclosure.frame.height, 44)
        XCTAssertTrue(app.frame.contains(disclosure.frame))
        captureEvidence("FC stopped disclosure \(orientation)")
        app.coordinate(withNormalizedOffset: .init(dx: 0.05, dy: 0.4)).tap()
        XCTAssertTrue(disclosure.waitForNonExistence(timeout: 3))
        status.tap()
        XCTAssertTrue(disclosure.waitForExistence(timeout: 3))
        disclosure.tap()
        let returnToFlight = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(returnToFlight.waitForExistence(timeout: 5))
        returnToFlight.tap()
        expectation(for: NSPredicate(format: "label == %@", "Recording ended · Complete"), evaluatedWith: status)
        waitForExpectations(timeout: 5)
        XCTAssertFalse(app.buttons["start-leg"].exists)
        XCTAssertFalse(app.buttons["waypoint-reached"].exists)
        XCTAssertFalse(app.buttons["amend-route"].exists)
        captureEvidence("FC ended \(orientation)")
        status.tap()
        XCTAssertTrue(app.staticTexts["Navigation and physical flight recording completed."].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["end-recording"].exists)
        captureEvidence("FC ended disclosure \(orientation)")
    }

    @MainActor
    func testManualCompletionCancellationAndRetry() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "failure"])
        startAmendmentFixture(in: app)
        let status = app.buttons["recording-status"]
        func openConfirmation() {
            status.tap()
            let end = app.buttons["end-recording"]
            XCTAssertTrue(end.waitForExistence(timeout: 3))
            end.tap()
            XCTAssertTrue(app.alerts["End this Flight?"].waitForExistence(timeout: 3))
            XCTAssertTrue(app.alerts.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "I have landed and stopped, and navigation is finished.")).firstMatch.exists)
        }
        openConfirmation()
        captureEvidence("FC manual both confirmation portrait")
        app.alerts.buttons["Cancel"].tap()
        XCTAssertFalse(app.alerts.firstMatch.exists)
        XCTAssertFalse(status.label.contains("ended"))
        openConfirmation()
        app.alerts.buttons["Confirm & End Flight"].tap()
        XCTAssertTrue(app.staticTexts["Saving your confirmation…"].waitForExistence(timeout: 2))
        captureEvidence("FC saving portrait")
        XCTAssertTrue(app.staticTexts["Saving your confirmation…"].exists)
        let retry = app.buttons["completion-retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["Flight completion wasn’t saved"].exists)
        XCTAssertFalse(app.staticTexts["Flight wasn’t continued"].exists)
        XCTAssertFalse(status.label.contains("ended"))
        captureEvidence("FC failure portrait")
        app.buttons["completion-return"].tap()
        XCTAssertTrue(retry.waitForNonExistence(timeout: 3))
        status.tap()
        XCTAssertTrue(app.buttons["completion-retry-disclosure"].waitForExistence(timeout: 3))
        app.buttons["completion-retry-disclosure"].tap()
        let returnToFlight = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(returnToFlight.waitForExistence(timeout: 5))
        returnToFlight.tap()
        expectation(for: NSPredicate(format: "label == %@", "Recording ended · Complete"), evaluatedWith: status)
        waitForExpectations(timeout: 7)
        XCTAssertFalse(app.buttons["waypoint-reached"].exists)
        captureEvidence("FC manual ended portrait")
        tab(named: "Flights", in: app).tap()
        XCTAssertTrue(app.staticTexts["Complete"].firstMatch.waitForExistence(timeout: 5))
        captureEvidence("FC library complete portrait")
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "flights.row.")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.tap()
        XCTAssertTrue(app.staticTexts["Pilot-confirmed"].waitForExistence(timeout: 3))
        captureEvidence("FC detail complete portrait")
    }

    @MainActor
    func testNavigationFirstManualCompletion() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "navigation-first"])
        startAmendmentFixture(in: app)
        let status = app.buttons["recording-status"]
        XCTAssertTrue(status.waitForExistence(timeout: 3))
        expectation(for: NSPredicate(format: "label CONTAINS %@", "Recording Continues"), evaluatedWith: status)
        waitForExpectations(timeout: 5)
        captureEvidence("FC navigation complete awaiting physical ending")
        status.tap()
        app.buttons["end-recording"].tap()
        XCTAssertTrue(app.alerts["End this Flight?"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.alerts.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Navigation is already complete.")).firstMatch.exists)
        captureEvidence("FC physical only confirmation")
        app.alerts.buttons["Cancel"].tap()
        status.tap()
        XCTAssertTrue(app.buttons["end-recording"].waitForExistence(timeout: 3))
        app.buttons["end-recording"].tap()
        XCTAssertTrue(app.alerts["End this Flight?"].waitForExistence(timeout: 3))
        app.alerts.buttons["Confirm & End Flight"].tap()
        XCTAssertTrue(app.alerts["End this Flight?"].waitForNonExistence(timeout: 3))
        let returnToFlight = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(returnToFlight.waitForExistence(timeout: 5))
        returnToFlight.tap()
        expectation(for: NSPredicate(format: "label == %@", "Recording ended · Complete"), evaluatedWith: status)
        waitForExpectations(timeout: 5)
    }

    @MainActor
    func testStaleCompletionRetainsManualFallback() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stale"])
        startAmendmentFixture(in: app)
        let status = app.buttons["recording-status"]
        status.tap()
        let phase = app.staticTexts["recording-phase"]
        expectation(for: NSPredicate(format: "label CONTAINS %@", "Unknown"), evaluatedWith: phase)
        waitForExpectations(timeout: 8)
        let complete = app.buttons["disclosure-complete-navigation"]
        XCTAssertTrue(complete.exists)
        XCTAssertFalse(status.label.contains("ended"))
        captureEvidence("FC stale candidate manual fallback")
        complete.tap()
        XCTAssertTrue(app.alerts["End this Flight?"].waitForExistence(timeout: 3))
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.alerts["End this Flight?"].waitForNonExistence(timeout: 3))
        XCTAssertFalse(status.label.contains("ended"))
        XCTAssertTrue(app.buttons["completion-confirm-navigation"].exists)
    }

    @MainActor
    func testPreparedPhaseDisclosureBeforeStartLeg() throws {
        try verifyPreparedPhaseDisclosure()
    }

    @MainActor
    func testPreparedPhaseDisclosureBeforeStartLegLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape coverage")
        try verifyPreparedPhaseDisclosure(landscape: true)
    }

    @MainActor
    private func verifyPreparedPhaseDisclosure(landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try oneLegPlanData(),
                               fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_PHASE_DISCLOSURE": "prepared"])
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        dismissCockpitSidebar(in: app)
        let status = app.buttons["recording-status"]
        let phase = app.staticTexts["recording-phase"]
        let availability = app.staticTexts["recording-availability"]
        let orientation = landscape ? "landscape" : "portrait"
        func assertPrepared() {
            XCTAssertEqual(status.label, "Prepared · Sensing")
            XCTAssertTrue(app.buttons["start-leg"].exists)
            XCTAssertFalse(app.buttons["end-recording"].exists)
            XCTAssertTrue(app.staticTexts["Recording has not started. Location is monitored and recent samples are held for up to two minutes. Position remains hidden."].exists)
        }
        func dismissDisclosure() {
            app.coordinate(withNormalizedOffset: .init(dx: 0.05, dy: 0.4)).tap()
            XCTAssertTrue(phase.waitForNonExistence(timeout: 3))
        }
        status.tap()
        XCTAssertTrue(phase.waitForExistence(timeout: 3))
        let preparing = NSPredicate(format: "label == %@", "Detected phase · Preparing")
        expectation(for: preparing, evaluatedWith: phase)
        waitForExpectations(timeout: 5)
        XCTAssertEqual(availability.label, "GPS receiving · Sensing")
        assertPrepared()
        captureEvidence("R1 prepared Preparing \(orientation)")
        dismissDisclosure()
        status.tap()
        expectation(for: NSPredicate(format: "label == %@", "Detected phase · Taxiing"), evaluatedWith: phase)
        waitForExpectations(timeout: 28)
        XCTAssertEqual(availability.label, "GPS receiving · Sensing")
        assertPrepared()
        captureEvidence("R1 prepared Taxiing \(orientation)")
        expectation(for: NSPredicate(format: "label == %@", "Detected phase · Unknown"), evaluatedWith: phase)
        waitForExpectations(timeout: 10)
        XCTAssertEqual(availability.label, "GPS stale · Sensing")
        assertPrepared()
        captureEvidence("R1 prepared expired \(orientation)")
        dismissDisclosure()
        status.tap()
        XCTAssertTrue(phase.waitForExistence(timeout: 3))
        XCTAssertEqual(phase.label, "Detected phase · Unknown")
        assertPrepared()
        captureEvidence("R1 prepared reopened \(orientation)")
        dismissDisclosure()
        XCTAssertTrue(app.buttons["start-leg"].isHittable)
    }

    @MainActor
    func testPhaseDisclosureMatrix() throws {
        try verifyPhaseDisclosureMatrix()
    }

    @MainActor
    func testPhaseDisclosureMatrixLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape coverage")
        try verifyPhaseDisclosureMatrix(landscape: true)
    }

    @MainActor
    func testPhaseDisclosureCompactAdaptation() throws {
        try verifyPhaseDisclosureMatrix(compact: true)
    }

    @MainActor
    private func verifyPhaseDisclosureMatrix(landscape: Bool = false, compact: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready",
                                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_PHASE_DISCLOSURE": compact ? "compact" : "matrix"])
        startAmendmentFixture(in: app)
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let names = ["Preparing", "Taxiing", "Takeoff", "Climbing", "Cruising", "Descending", "Landing", "Stopped", "Unknown",
                     "Climbing", "Unknown", "Unknown", "Unknown", "Unknown"]
        for index in compact ? [5, 9, 13] : Array(names.indices) {
            let name = names[index]
            let status = app.buttons["recording-status"]
            XCTAssertTrue(status.waitForExistence(timeout: 5))
            status.tap()
            let phase = app.staticTexts["recording-phase"]
            XCTAssertTrue(phase.waitForExistence(timeout: 3))
            XCTAssertTrue(NSPredicate(format: "label == %@", "Detected phase · \(name)")
                .evaluate(with: phase))
            let availability = app.staticTexts["recording-availability"]
            XCTAssertTrue(availability.exists)
            let expected = index == 9 ? "GPS receiving · Optional sensors unavailable"
                : index == 11 ? "GPS unavailable · Recording continues"
                : index == 12 ? "GPS stale · Recording continues"
                : index == 13 ? "Recording interrupted" : "GPS receiving · Recording active"
            XCTAssertEqual(availability.label, expected)
            let advisory = app.staticTexts["recording-advisory"]
            XCTAssertTrue(advisory.exists)
            if [6, 7, 8, 9, 10, 11, 13].contains(index) || (index == 5 && app.frame.width < 600) {
                XCTAssertGreaterThan(advisory.frame.height, 25, "Long advisory must wrap instead of truncating")
            }
            captureEvidence("Issue 268 state \(index) \(name) \(landscape ? "landscape" : "portrait")")
            let end = app.buttons["end-recording"]
            XCTAssertTrue(end.isHittable)
            XCTAssertGreaterThanOrEqual(end.frame.height, 44)
            XCTAssertGreaterThanOrEqual(end.frame.minX, 0)
            XCTAssertLessThanOrEqual(end.frame.maxX, app.frame.maxX)
            XCTAssertGreaterThanOrEqual(end.frame.minY, app.frame.minY)
            XCTAssertLessThanOrEqual(end.frame.maxY, app.frame.maxY)
            // A real native cancellation returns to the cockpit; the next loop
            // must reopen Recording successfully after that transition.
            end.tap()
            let confirmation = app.alerts["End Recording?"]
            XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
            confirmation.buttons["Keep Recording"].tap()
            XCTAssertFalse(app.alerts.firstMatch.exists)
        }
        XCTAssertTrue(app.buttons["position-check"].exists || app.buttons.matching(NSPredicate(format: "label CONTAINS 'Position Check'")).firstMatch.exists)
        let mapTools = app.buttons["navigation-map-layers"].firstMatch
        if !mapTools.exists {
            // Active compact chrome intentionally auto-hides. A real map tap
            // reveals it again; this is the behavior being preserved.
            let map = app.descendants(matching: .any)["aviation-map"].firstMatch
            XCTAssertTrue(map.exists)
            map.coordinate(withNormalizedOffset: .init(dx: 0.05, dy: 0.15)).tap()
        }
        XCTAssertTrue(mapTools.waitForExistence(timeout: 3))
        mapTools.tap()
        XCTAssertTrue(app.switches["map-tools-toggle-drift-lines"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["map-tools-inspect-flight-plan"].exists)
    }

    @MainActor
    func testPhaseExpiresWithoutGPSCallbackAndReopens() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready",
                                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_PHASE_DISCLOSURE": "expiry"])
        startAmendmentFixture(in: app)
        app.buttons["recording-status"].tap()
        let phase = app.staticTexts["recording-phase"]
        XCTAssertTrue(phase.waitForExistence(timeout: 3))
        XCTAssertEqual(phase.label, "Detected phase · Preparing")
        expectation(for: NSPredicate(format: "label == %@", "Detected phase · Unknown"), evaluatedWith: phase)
        waitForExpectations(timeout: 10)
        XCTAssertEqual(app.staticTexts["recording-availability"].label, "GPS stale · Recording continues")
        captureEvidence("Issue 268 expired phase")
        app.buttons["end-recording"].tap()
        let confirmation = app.alerts["End Recording?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Keep Recording"].tap()
        app.buttons["recording-status"].tap()
        XCTAssertTrue(phase.waitForExistence(timeout: 3))
        XCTAssertEqual(phase.label, "Detected phase · Unknown")
    }

    @MainActor
    func testArrivalShadowDiagnosticsStartStopAndExport() throws {
        try verifyArrivalShadowDiagnostics()
    }

    @MainActor
    func testArrivalShadowDiagnosticsLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape coverage")
        try verifyArrivalShadowDiagnostics(landscape: true)
    }

    @MainActor
    private func verifyArrivalShadowDiagnostics(landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try crossingAmendmentPlanData(), positionCheckState: "ready")
        startAmendmentFixture(in: app)
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        tab(named: "More", in: app).tap()
        let settings = app.buttons["more-settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        let diagnostics = app.buttons["settings-arrival-diagnostics"]
        XCTAssertTrue(diagnostics.waitForExistence(timeout: 5))
        if !diagnostics.isHittable { app.swipeUp() }
        diagnostics.tap()
        let start = app.buttons["arrival-shadow-start"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertTrue(start.isEnabled)
        start.tap()
        let stop = app.buttons["arrival-shadow-stop"]
        XCTAssertTrue(stop.waitForExistence(timeout: 5))
        XCTAssertTrue(stop.isHittable)
        captureEvidence(landscape ? "Issue267 Shadow Active Landscape" : "Issue267 Shadow Active Portrait")
        stop.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        let export = app.buttons["arrival-shadow-export"].firstMatch
        for _ in 0..<3 where !export.isHittable { app.swipeUp() }
        XCTAssertTrue(export.exists)
        XCTAssertTrue(export.isHittable)
        captureEvidence(landscape ? "Issue267 Shadow Export Landscape" : "Issue267 Shadow Export Portrait")
        export.tap()
        XCTAssertTrue(app.buttons["Copy"].waitForExistence(timeout: 5) || app.otherElements["ActivityListView"].exists)
        captureEvidence(landscape ? "Issue267 Shadow Share Landscape" : "Issue267 Shadow Share Portrait")
    }

    @MainActor
    func testArmReadyAmendmentAndRetryPreserveTimer() throws {
        try verifyPreparationArm()
    }

    @MainActor
    func testArmReadyAmendmentInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape only")
        try verifyPreparationArm(landscape: true)
    }

    @MainActor
    func testArmReadyAmendmentWithLargerText() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Deferred Larger Text variant on iPad; requires explicit authorization")
        try verifyPreparationArm(largerText: true)
    }

    @MainActor
    func testArmReadyAmendmentVoiceOver() throws {
        try verifyPreparationArm(voiceOver: true)
    }

    @MainActor
    private func verifyPreparationArm(landscape: Bool = false, largerText: Bool = false, voiceOver: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        for manual in [true, false] {
            let prefix = "ap11-\(manual ? "manual" : "retry")"
            let app = launchCockpit(
                planData: try crossingAmendmentPlanData(),
                progressionPolicy: manual ? "manual" : "automatic",
                preferredContentSizeCategory: largerText ? "UICTContentSizeCategoryAccessibilityXXXL" : nil,
                fixtureEnvironment: [
                    "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": manual ? "A" : "C",
                    "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_CONFIRMATION": manual ? "0" : "1"
                ])
            if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
            startAmendmentFixture(in: app)
            let pencil = app.buttons["amend-route"]
            XCTAssertTrue(pencil.waitForExistence(timeout: 8))
            pencil.tap()
            let arm = app.buttons["arm-amendment"]
            if !manual {
                // C restores an unfinished editor. Completing only its missing
                // duration must preserve the other entries and optional note.
                XCTAssertFalse(arm.isEnabled)
                let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
                XCTAssertTrue(panel.waitForExistence(timeout: 5))
                selectAmendmentWheel("minutes", value: "02", in: app, panel: panel)
                selectAmendmentWheel("seconds", value: "15", in: app, panel: panel)
                tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
            }
            XCTAssertTrue(arm.isEnabled)
            XCTAssertFalse(app.buttons["start-amendment-now"].exists)
            XCTAssertFalse(app.buttons["validate-amendment"].exists)
            XCTAssertEqual(app.staticTexts["amendment-leg-elapsed"].label, "07:22")
            assertPendingTapTarget(arm)
            captureEvidence(prefix + "-ready")
            // Leaving Ready never arms; return still permits the explicit action.
            pencil.tap()
            XCTAssertFalse(app.buttons["pending-amendment-pencil"].exists)
            pencil.tap()
            XCTAssertTrue(arm.isEnabled)
            if voiceOver && manual {
                try captureArmSpeech(required: ["Ready to arm", "Arm amendment"], name: "Ready and Arm")
            }
            arm.tap()
            if !manual {
                XCTAssertTrue(app.staticTexts["amendment-saving"].waitForExistence(timeout: 3))
                XCTAssertFalse(app.buttons["pending-amendment-pencil"].exists)
                XCTAssertFalse(app.buttons["arm-amendment"].exists)
                captureEvidence(prefix + "-arming")
                let retry = app.buttons["retry-amendment-save"]
                XCTAssertTrue(retry.waitForExistence(timeout: 10))
                XCTAssertTrue(app.staticTexts["Couldn’t arm amendment"].exists)
                XCTAssertEqual(app.staticTexts["amendment-leg-elapsed"].label, "07:22")
                XCTAssertFalse(app.buttons["pending-amendment-pencil"].exists)
                assertPendingTapTarget(retry)
                captureEvidence(prefix + "-failure")
                if voiceOver {
                    try captureArmSpeech(required: ["arm amendment", "Retry arming"], name: "Failure and Retry")
                }
                retry.tap()
            }
            let pending = app.buttons["pending-amendment-pencil"]
            XCTAssertTrue(pending.waitForExistence(timeout: 10))
            XCTAssertEqual(pending.label, "Amend route, armed, not flying")
            let timer = app.descendants(matching: .any)["cockpit-time"].firstMatch
            XCTAssertTrue(timer.label.contains("07:22") || (timer.value as? String ?? "").contains("07:22"))
            captureEvidence(prefix + "-armed")
            pending.tap()
            XCTAssertFalse(app.buttons["start-amendment-now"].exists)
            pending.tap()
            XCTAssertTrue(app.buttons["report-original-destination"].waitForNonExistence(timeout: 4))
            app.terminate()
            app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
            app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE")
            app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_CONFIRMATION")
            app.launchForTesting()
            let resume = app.buttons["Continue Flight"]
            XCTAssertTrue(resume.waitForExistence(timeout: 8))
            resume.tap()
            dismissCockpitSidebar(in: app)
            XCTAssertTrue(pending.waitForExistence(timeout: 8))
            XCTAssertFalse(app.buttons["amend-route"].exists)
            captureEvidence(prefix + "-recovered")
            app.terminate()
        }
    }

    @MainActor
    private func captureArmSpeech(required: [String], name: String, prefix: String = "AP11") throws {
        let service = XCUIDevice.shared.voiceOverService
        try UITestLaunchPolicy.requireDeferred()
        let wasEnabled = service.isEnabled
        try service.enable()
        defer { if !wasEnabled { try? service.disable() } }
        var speech: [String] = []
        for _ in 0..<65 {
            speech.append(try service.moveForward().utterance)
            if required.allSatisfy({ speech.joined(separator: " ").localizedCaseInsensitiveContains($0) }) { break }
        }
        let spoken = speech.joined(separator: " ")
        for phrase in required { XCTAssertTrue(spoken.localizedCaseInsensitiveContains(phrase), spoken) }
        let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
        attachment.name = prefix + " actual VoiceOver " + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testAssistedDepartureCancellationRetainsPilotOverrides() throws {
        try verifyAssistedDepartureCancellation()
    }

    @MainActor
    func testAssistedDepartureCancellationRetainsPilotOverridesInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyAssistedDepartureCancellation(landscape: true)
    }

    @MainActor
    private func verifyAssistedDepartureCancellation(landscape: Bool = false) throws {
        let app = try launchPartialAmendment(fixture: "A", assisted: true)
        openCorrectionWorkspace(in: app, landscape: landscape)
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 3)
        let last = rows.element(boundBy: 2)
        tapAmendmentControl(last, in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        selectAmendmentWheel("heading", value: "123", in: app, panel: panel)
        selectAmendmentWheel("seconds", value: "20", in: app, panel: panel)
        selectAmendmentWheel("minutes", value: "03", in: app, panel: panel)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        let original = last.value as? String
        XCTAssertTrue((original ?? "").contains("123°"))
        XCTAssertTrue((original ?? "").contains("03:20"))
        let pencil = app.buttons["amend-route"]
        pencil.images["pencil"].tap()
        app.buttons["waypoint-identified"].tap()
        app.buttons["waypoint-reached"].tap()
        closeStartChecklist(in: app)
        let alert = app.alerts["Amendment departure passed"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Later"].tap()
        pencil.images["pencil"].tap()
        for pause in [false, true] {
            tapAmendmentControl(app.buttons["replace-amendment-departure"], in: console)
            tapAmendmentControl(app.buttons["Choose a different rejoin too"], in: console)
            if pause {
                pencil.images["pencil"].tap()
                pencil.images["pencil"].tap()
            } else {
                tapAmendmentControl(app.buttons["Cancel update"], in: console)
            }
            XCTAssertEqual(last.value as? String, original)
            tapAmendmentControl(last, in: console, performTap: false)
            captureAmendmentState(pause ? "r1-assisted-pause-restored" : "r1-assisted-cancel-restored", in: app)
        }
        pencil.images["pencil"].tap()
        waitForDraftSaved(in: app)
        app.terminate()
        app.launchForTesting()
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 8))
        app.buttons["Continue Flight"].tap()
        dismissCockpitSidebar(in: app)
        if app.buttons["leg-start-checklist-close"].exists { closeStartChecklist(in: app) }
        XCTAssertTrue(pencil.waitForExistence(timeout: 8))
        pencil.images["pencil"].tap()
        XCTAssertTrue(console.waitForExistence(timeout: 5))
        XCTAssertEqual(last.value as? String, original)
        tapAmendmentControl(last, in: console, performTap: false)
        captureAmendmentState("r1-assisted-cold-restored", in: app)
    }

    @MainActor
    func testUnarmedDepartureWarningLaterColdRecoveryAndReplacement() throws {
        try verifyUnarmedDepartureWarning()
    }

    @MainActor
    func testUnarmedDepartureWarningInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyUnarmedDepartureWarning(landscape: true, coldRecovery: false)
    }

    @MainActor
    func testUnarmedDepartureWarningWithLargerText() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("Deferred Larger Text variant is restricted to iPad; requires explicit authorization.")
        }
        try verifyUnarmedDepartureWarning(largerText: true, coldRecovery: false)
    }

    @MainActor
    func testUnarmedDepartureAlertUpdateAndCancellation() throws {
        try verifyUnarmedDepartureWarning(coldRecovery: false, updateFromAlert: true)
    }

    @MainActor
    func testUnarmedDepartureWarningWithVoiceOver() throws {
        try verifyUnarmedDepartureWarning(coldRecovery: false, voiceOver: true)
    }

    @MainActor
    private func verifyUnarmedDepartureWarning(
        landscape: Bool = false, largerText: Bool = false, coldRecovery: Bool = true,
        updateFromAlert: Bool = false, voiceOver: Bool = false
    ) throws {
        let app = try launchPartialAmendment(largerText: largerText, fixture: "C", correctionCues: true)
        openCorrectionWorkspace(in: app, landscape: landscape)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 5))
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        let pencil = app.buttons["amend-route"]
        pencil.images["pencil"].tap()
        let identify = app.buttons["waypoint-identified"]
        XCTAssertTrue(identify.waitForExistence(timeout: 5))
        identify.tap()
        let reach = app.buttons["waypoint-reached"]
        XCTAssertTrue(reach.waitForExistence(timeout: 5))
        reach.tap()
        let alert = app.alerts["Amendment departure passed"]
        XCTAssertFalse(alert.exists, "The successor checklist retains presentation priority")
        closeStartChecklist(in: app)
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts["Choose a new departure before arming. Your draft is preserved."].exists)
        captureAmendmentState("ap10-departure-alert", in: app)
        if updateFromAlert {
            alert.buttons["Update departure"].tap()
            let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
            XCTAssertTrue(console.waitForExistence(timeout: 5))
            tapAmendmentControl(app.buttons["Cancel update"], in: console)
            pencil.images["pencil"].tap()
        } else {
            alert.buttons["Later"].tap()
        }
        XCTAssertTrue(alert.waitForNonExistence(timeout: 4))
        XCTAssertTrue((pencil.value as? String ?? "").contains("Departure unavailable"))
        waitForDraftSaved(in: app)
        captureAmendmentState("ap10-later-cockpit", in: app)
        if largerText {
            // The existing 20-second reach-Undo banner can cover the pencil at
            // maximum iPad text. Wait for normal expiry without altering it.
            XCTAssertTrue(app.buttons["undo-reach"].waitForNonExistence(timeout: 25))
        }
        if coldRecovery {
            app.terminate()
            app.launchForTesting()
            let resume = app.buttons["Continue Flight"]
            XCTAssertTrue(resume.waitForExistence(timeout: 8))
            resume.tap()
            dismissCockpitSidebar(in: app)
            if app.buttons["leg-start-checklist-close"].exists { closeStartChecklist(in: app) }
            XCTAssertTrue(pencil.waitForExistence(timeout: 8))
            XCTAssertFalse(alert.exists)
            XCTAssertTrue((pencil.value as? String ?? "").contains("Departure unavailable"))
            captureAmendmentState("ap10-cold-cockpit-no-repeat", in: app)
        }
        pencil.images["pencil"].tap()
        let warning = app.descendants(matching: .any)["amendment-departure-warning"].firstMatch
        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["arm-amendment"].isEnabled)
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let update = app.buttons["replace-amendment-departure"]
        tapAmendmentControl(warning, in: console, performTap: false, requireFullyVisible: true)
        captureAmendmentState("ap10-warning-top", in: app)
        tapAmendmentControl(update, in: console, performTap: false, requireFullyVisible: true)
        XCTAssertGreaterThanOrEqual(update.frame.height, 44)
        captureAmendmentState("ap10-persistent-warning", in: app)
        if voiceOver {
            let service = XCUIDevice.shared.voiceOverService
            try UITestLaunchPolicy.requireDeferred()
            let wasEnabled = service.isEnabled
            try service.enable()
            defer { if !wasEnabled { try? service.disable() } }
            var speech: [String] = []
            for _ in 0..<55 {
                speech.append(try service.moveForward().utterance)
                if speech.joined(separator: " ").contains("Update departure") { break }
            }
            let spoken = speech.joined(separator: " ")
            XCTAssertTrue(spoken.contains("Departure unavailable"), spoken)
            XCTAssertTrue(spoken.contains("Update departure"), spoken)
            let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
            attachment.name = "AP10 actual VoiceOver warning and Update speech"
            attachment.lifetime = .keepAlways
            add(attachment)
            try service.disable()
        }
        tapAmendmentControl(update, in: console)
        let cancel = app.buttons["Cancel update"]
        tapAmendmentControl(cancel, in: console)
        XCTAssertTrue(update.waitForExistence(timeout: 4))
        tapAmendmentControl(update, in: console)
        tapAmendmentControl(app.buttons["Cancel update"], in: console, performTap: false, requireFullyVisible: true)
        captureAmendmentState("ap10-select-departure", in: app)
        chooseAmendmentWaypoint("Ramat", in: app)
        XCTAssertTrue(warning.waitForNonExistence(timeout: 4))
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 3)
        XCTAssertTrue((rows.element(boundBy: 0).value as? String ?? "").contains("Not set"))
        XCTAssertTrue((rows.element(boundBy: 1).value as? String ?? "").contains("176"))
        XCTAssertTrue((rows.element(boundBy: 1).value as? String ?? "").contains("Not set"))
        XCTAssertFalse(app.buttons["pending-amendment-pencil"].exists)
        XCTAssertFalse(alert.exists)
        captureAmendmentState("ap10-departure-replaced", in: app)
        pencil.images["pencil"].tap()
        XCTAssertFalse(console.exists)
        XCTAssertTrue(pencil.exists)
    }

    @MainActor
    func testUnfinishedDraftColdReopenRestoresSelectedPartialEditorAndUndo() throws {
        let app = try launchPartialAmendment(fixture: "C", correctionCues: true)
        app.buttons["amend-route"].tap()
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["amendment-duration-readout"].label, "Leg time, minutes Not set, seconds Not set")
        captureAmendmentState("ap09-partial-editor-before", in: app)
        app.buttons["amend-route"].tap()
        waitForDraftSaved(in: app)
        app.terminate()
        app.launchForTesting()
        let resume = app.buttons["Continue Flight"]
        XCTAssertTrue(resume.waitForExistence(timeout: 8))
        resume.tap()
        dismissCockpitSidebar(in: app)
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 8))
        XCTAssertFalse(panel.exists)
        XCTAssertFalse(app.buttons["pending-amendment-pencil"].exists)
        captureAmendmentState("ap09-recovered-cockpit", in: app)
        pencil.tap()
        XCTAssertTrue(panel.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["amendment-duration-readout"].label, "Leg time, minutes Not set, seconds Not set")
        XCTAssertTrue(app.textFields["amendment-field-visualReference"].exists || app.textFields.containing(NSPredicate(format: "value == %@", "Fixture C · junction")).firstMatch.exists)
        captureAmendmentState("ap09-partial-editor-restored", in: app)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 3)
        XCTAssertTrue((rows.element(boundBy: 1).value as? String ?? "").contains("176"))
        XCTAssertTrue((rows.element(boundBy: 1).value as? String ?? "").contains("Not set"))
        undoPointCorrection(in: app)
        XCTAssertTrue(app.staticTexts["Drawing"].waitForExistence(timeout: 4))
        XCTAssertEqual(rows.count, 2)
        captureAmendmentState("ap09-recovered-undo", in: app)
    }

    @MainActor
    func testDraftSaveFailureRetryAndNondestructiveExit() throws {
        try verifyDraftSaveFailure()
    }

    @MainActor
    func testDraftSaveFailureRetryInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyDraftSaveFailure(landscape: true)
    }

    @MainActor
    func testDraftSaveFailureRetryWithLargerText() throws {
        try verifyDraftSaveFailure(largerText: true)
    }

    @MainActor
    private func verifyDraftSaveFailure(landscape: Bool = false, largerText: Bool = false) throws {
        let app = launchCockpit(planData: try crossingAmendmentPlanData(),
                                preferredContentSizeCategory: largerText ? "UICTContentSizeCategoryAccessibilityXXXL" : nil,
                                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": "A",
                                                     "NAVIGATION_FLIGHT_UI_TEST_DRAFT_FAILURE": "save"])
        startAmendmentFixture(in: app)
        openCorrectionWorkspace(in: app, landscape: landscape)
        let warning = app.descendants(matching: .any)["amendment-draft-failure"].firstMatch
        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let retry = app.buttons["retry-amendment-draft"]
        tapAmendmentControl(retry, in: console, performTap: false, requireFullyVisible: true)
        XCTAssertGreaterThanOrEqual(retry.frame.width, 44)
        XCTAssertGreaterThanOrEqual(retry.frame.height, 44)
        captureAmendmentState("ap09-save-failure", in: app)
        let pencil = app.buttons["amend-route"]
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let mapFrame = map.frame
        pencil.tap()
        XCTAssertFalse(warning.exists)
        XCTAssertEqual(map.frame, mapFrame)
        XCTAssertTrue((pencil.value as? String ?? "").contains("changes not saved"))
        captureAmendmentState("ap09-unsaved-cockpit", in: app)
        pencil.tap()
        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        tapAmendmentControl(retry, in: console, requireFullyVisible: true)
        waitForDraftSaved(in: app)
        XCTAssertTrue(warning.waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").count, 3)
        captureAmendmentState("ap09-save-retried", in: app)
    }

    @MainActor
    func testDraftDiscardCancellationFailureAndRetry() throws {
        try verifyDraftDiscard()
    }

    @MainActor
    func testDraftDiscardFailureInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyDraftDiscard(landscape: true)
    }

    @MainActor
    func testDraftDiscardWithLargerText() throws {
        try verifyDraftDiscard(largerText: true)
    }

    @MainActor
    private func verifyDraftDiscard(landscape: Bool = false, largerText: Bool = false) throws {
        let app = launchCockpit(planData: try crossingAmendmentPlanData(),
                                preferredContentSizeCategory: largerText ? "UICTContentSizeCategoryAccessibilityXXXL" : nil,
                                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": "A",
                                                     "NAVIGATION_FLIGHT_UI_TEST_DRAFT_FAILURE": "delete"])
        startAmendmentFixture(in: app)
        openCorrectionWorkspace(in: app, landscape: landscape)
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let discard = app.buttons["discard-amendment-draft"]
        if !discard.isHittable, app.buttons["Actions"].exists { app.buttons["Actions"].tap() }
        discard.tap()
        let alert = app.alerts["Discard amendment?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 4))
        captureAmendmentState("ap09-discard-confirmation", in: app)
        alert.buttons["Keep draft"].tap()
        XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").count, 3)
        if !discard.isHittable, app.buttons["Actions"].exists { app.buttons["Actions"].tap() }
        discard.tap()
        alert.buttons["Discard"].tap()
        let retry = app.buttons["retry-amendment-draft"]
        XCTAssertTrue(retry.waitForExistence(timeout: 4))
        tapAmendmentControl(retry, in: console, performTap: false, requireFullyVisible: true)
        XCTAssertGreaterThanOrEqual(retry.frame.width, 44)
        XCTAssertGreaterThanOrEqual(retry.frame.height, 44)
        captureAmendmentState("ap09-discard-failed", in: app)
        tapAmendmentControl(retry, in: console, requireFullyVisible: true)
        XCTAssertTrue(console.waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.buttons["amend-route"].value as? String, "")
        XCUIDevice.shared.orientation = .portrait
        app.terminate()
        app.launchForTesting()
        let resume = app.buttons["Continue Flight"]
        XCTAssertTrue(resume.waitForExistence(timeout: 8))
        resume.tap()
        dismissCockpitSidebar(in: app)
        XCTAssertTrue(app.buttons["amend-route"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.buttons["amend-route"].value as? String, "")
        app.buttons["amend-route"].tap()
        XCTAssertTrue(app.staticTexts["Choose departure"].waitForExistence(timeout: 4))
        XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").count, 0)
        captureAmendmentState("ap09-discard-restart-empty", in: app)
    }

    @MainActor
    func testArmedDraftLoadFailureRejectsPreparationAfterCancellation() throws {
        try verifyArmedDraftLoadFailure()
    }

    @MainActor
    func testArmedDraftLoadFailureAfterCancellationInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyArmedDraftLoadFailure(landscape: true)
    }

    @MainActor
    func testArmedDraftLoadFailureRejectsReplacementWithoutChangingPendingRoute() throws {
        try verifyArmedDraftLoadFailure(replace: true)
    }

    @MainActor
    func testArmedDraftLoadFailureRejectsReplacementInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyArmedDraftLoadFailure(landscape: true, replace: true)
    }

    @MainActor
    func testArmedDraftLoadFailureRejectsReplacementWithLargerText() throws {
        try verifyArmedDraftLoadFailure(replace: true, preferredContentSize: "UICTContentSizeCategoryAccessibilityXXXL")
    }

    @MainActor
    private func verifyArmedDraftLoadFailure(
        landscape: Bool = false, replace: Bool = false, preferredContentSize: String? = nil
    ) throws {
        let app = try launchPendingAmendmentForManagement(preferredContentSize: preferredContentSize)
        app.terminate()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_DRAFT_FAILURE"] = "recover"
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_MANAGEMENT_FAILURE")
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE")
        app.launchForTesting()
        let resume = app.buttons["Continue Flight"]
        XCTAssertTrue(resume.waitForExistence(timeout: 8))
        resume.tap()
        dismissCockpitSidebar(in: app)
        let pending = app.buttons["pending-amendment-pencil"]
        XCTAssertTrue(pending.waitForExistence(timeout: 8))
        XCTAssertEqual(app.buttons["waypoint-identified"].label, "Identify departure point")
        captureAmendmentState("ap09-r2-armed-recovery", in: app)
        if replace {
            if landscape {
                XCUIDevice.shared.orientation = .landscapeLeft
                let wide = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in app.frame.width > app.frame.height }, object: nil)
                XCTAssertEqual(XCTWaiter.wait(for: [wide], timeout: 5), .completed)
            }
            let savedLabel = pending.label
            pending.tap()
            let replacement = app.buttons["disarm-and-edit"]
            XCTAssertTrue(replacement.waitForExistence(timeout: 4))
            replacement.tap()
            let alert = app.alerts["Amendment draft unavailable"]
            XCTAssertTrue(alert.waitForExistence(timeout: 4))
            XCTAssertTrue(app.descendants(matching: .any)["route-amendment-console"].firstMatch.exists)
            XCTAssertFalse(app.buttons["confirm-amendment-replacement"].exists)
            captureAmendmentState("ap09-r3-replacement-entry-rejected", in: app)
            alert.buttons["OK"].tap()
            XCTAssertTrue(pending.waitForExistence(timeout: 4))
            XCTAssertEqual(pending.label, savedLabel)
            pending.tap()
            XCTAssertEqual(app.buttons["waypoint-identified"].label, "Identify departure point")
            app.buttons["waypoint-identified"].tap()
            XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 4))
            XCTAssertTrue(pending.exists)
            XCTAssertEqual(pending.label, savedLabel)
            captureAmendmentState("ap09-r3-pending-route-continues", in: app)
            return
        }
        pending.tap()
        let cancel = app.buttons["report-original-destination"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 4))
        cancel.tap()
        let commit = app.buttons["confirm-pending-amendment-management"]
        XCTAssertTrue(commit.waitForExistence(timeout: 4))
        commit.tap()
        XCTAssertTrue(pending.waitForNonExistence(timeout: 8))
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 5))
        XCTAssertTrue((pencil.value as? String ?? "").contains("Saved draft unavailable"))
        if landscape {
            XCUIDevice.shared.orientation = .landscapeLeft
            let wide = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in app.frame.width > app.frame.height }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [wide], timeout: 5), .completed)
        }
        // After pending cancellation, AX can temporarily report the entire
        // header as the button frame. Target the visible pencil within it.
        let icon = pencil.images["pencil"]
        XCTAssertTrue(icon.waitForExistence(timeout: 4))
        icon.tap()
        let alert = app.alerts["Amendment draft unavailable"]
        XCTAssertTrue(alert.waitForExistence(timeout: 4))
        XCTAssertFalse(app.descendants(matching: .any)["route-amendment-console"].firstMatch.exists)
        captureAmendmentState("ap09-r2-cancelled-preparation-rejected", in: app)
        alert.buttons["OK"].tap()
        app.buttons["waypoint-identified"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 4))
        captureAmendmentState("ap09-r2-operational-route-continues", in: app)
    }

    @MainActor
    func testDraftRecoveryFailureKeepsOperationalCockpitUsable() throws {
        try verifyDraftRecoveryFailure()
    }

    @MainActor
    func testDraftRecoveryFailureInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyDraftRecoveryFailure(landscape: true)
    }

    @MainActor
    private func verifyDraftRecoveryFailure(landscape: Bool = false) throws {
        let app = try launchPartialAmendment(fixture: "A")
        waitForDraftSaved(in: app)
        app.terminate()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_DRAFT_FAILURE"] = "recover"
        app.launchForTesting()
        let resume = app.buttons["Continue Flight"]
        XCTAssertTrue(resume.waitForExistence(timeout: 8))
        resume.tap()
        dismissCockpitSidebar(in: app)
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)
        if landscape {
            XCUIDevice.shared.orientation = .landscapeLeft
            let wide = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in app.frame.width > app.frame.height }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [wide], timeout: 5), .completed)
        }
        pencil.tap()
        let alert = app.alerts["Amendment draft unavailable"]
        XCTAssertTrue(alert.waitForExistence(timeout: 4))
        captureAmendmentState("ap09-recovery-unavailable", in: app)
        alert.buttons["OK"].tap()
        app.buttons["waypoint-identified"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.descendants(matching: .any)["route-amendment-console"].exists)
        captureAmendmentState("ap09-recovery-operational", in: app)
    }

    @MainActor
    func testDraftDoesNotCarryToAnotherFlight() throws {
        let original = try launchPartialAmendment(fixture: "A")
        waitForDraftSaved(in: original)
        original.terminate()
        // Keep the same disposable library/store while ending the old Flight.
        // A new Flight of the same plan must not inherit its retained draft file.
        original.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE"] = "A-empty"
        original.launchForTesting()
        let end = original.buttons["End as Incomplete"]
        XCTAssertTrue(end.waitForExistence(timeout: 8))
        end.tap()
        XCTAssertTrue(original.staticTexts["End this Flight as incomplete?"].waitForExistence(timeout: 4))
        original.buttons.matching(identifier: "End as Incomplete").element(boundBy: 1).tap()
        XCTAssertTrue(original.buttons["start-leg"].waitForExistence(timeout: 8))
        startAmendmentFixture(in: original)
        let other = original
        other.buttons["amend-route"].tap()
        XCTAssertTrue(other.staticTexts["Choose departure"].waitForExistence(timeout: 4))
        XCTAssertEqual(other.buttons.matching(identifier: "edit-amendment-leg").count, 0)
        captureAmendmentState("ap09-other-flight-empty", in: other)
    }

    @MainActor
    func testDraftFailureStatusAndRetryWithVoiceOver() throws {
        let service = XCUIDevice.shared.voiceOverService
        let wasEnabled = service.isEnabled
        if wasEnabled { try service.disable() }
        defer {
            if service.isEnabled { try? service.disable() }
            if wasEnabled { try? service.enable() }
        }
        let app = launchCockpit(planData: try crossingAmendmentPlanData(),
                                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": "A",
                                                     "NAVIGATION_FLIGHT_UI_TEST_DRAFT_FAILURE": "save"])
        startAmendmentFixture(in: app)
        openCorrectionWorkspace(in: app, landscape: false)
        XCTAssertTrue(app.staticTexts["amendment-draft-failure"].waitForExistence(timeout: 5))
        try UITestLaunchPolicy.requireDeferred()
        try service.enable()
        var speech: [String] = []
        for _ in 0..<55 {
            speech.append(try service.moveForward().utterance)
            if speech.joined(separator: " ").contains("Retry saving draft") { break }
        }
        let spoken = speech.joined(separator: " ")
        XCTAssertTrue(spoken.contains("Draft not saved"), spoken)
        XCTAssertTrue(spoken.contains("Retry saving draft"), spoken)
        let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
        attachment.name = "AP09 actual VoiceOver save failure speech"
        attachment.lifetime = .keepAlways
        add(attachment)
        captureAmendmentState("ap09-voiceover-warning", in: app)
    }

    @MainActor
    private func waitForDraftSaved(in app: XCUIApplication) {
        let saved = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            !(app.buttons["amend-route"].value as? String ?? "").contains("changes not saved")
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [saved], timeout: 5), .completed)
    }

    @MainActor
    func testAssistedPreparationOverridesGeometryAndUndo() throws {
        try verifyAssistedPreparation()
    }

    @MainActor
    func testAssistedPreparationInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyAssistedPreparation(landscape: true)
    }

    @MainActor
    func testAssistedPreparationWithLargerText() throws {
        try verifyAssistedPreparation(largerText: true)
    }

    @MainActor
    func testAssistedEstimateStatusIsSpokenByVoiceOver() throws {
        let service = XCUIDevice.shared.voiceOverService
        let wasEnabled = service.isEnabled
        if wasEnabled { try service.disable() }
        defer {
            if service.isEnabled { try? service.disable() }
            if wasEnabled { try? service.enable() }
        }
        let app = try launchPartialAmendment(fixture: "A", assisted: true)
        openCorrectionWorkspace(in: app, landscape: false)
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let point = try correctionPointCoordinate(in: app, map: map)
        point.press(forDuration: 0.65, thenDragTo: point.withOffset(CGVector(dx: 55, dy: -35)))
        let row = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        XCTAssertTrue((row.value as? String ?? "").contains("Estimates updated"))
        try UITestLaunchPolicy.requireDeferred()
        try service.enable()
        var speech: [String] = []
        for _ in 0..<45 {
            speech.append(try service.moveForward().utterance)
            if speech.joined(separator: " ").contains("Estimates updated") { break }
        }
        let spoken = speech.joined(separator: " ")
        XCTAssertTrue(spoken.contains("Estimates updated"), spoken)
        XCTAssertTrue(spoken.lowercased().contains("heading"), spoken)
        XCTAssertTrue(spoken.lowercased().contains("leg time"), spoken)
        let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
        attachment.name = "AP08 actual VoiceOver estimate speech"
        attachment.lifetime = .keepAlways
        add(attachment)
        captureAmendmentState("ap08-voiceover-updated", in: app)
    }

    @MainActor
    private func verifyAssistedPreparation(landscape: Bool = false, largerText: Bool = false) throws {
        let app = try launchPartialAmendment(largerText: largerText, fixture: "A", assisted: true)
        openCorrectionWorkspace(in: app, landscape: landscape)
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 3)
        XCTAssertFalse((rows.element(boundBy: 1).value as? String ?? "").contains("Not set"))
        captureAmendmentState("ap08-prefilled", in: app)
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        tapAmendmentControl(rows.element(boundBy: 1), in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        selectAmendmentWheel("seconds", value: "15", in: app, panel: panel)
        selectAmendmentWheel("minutes", value: "02", in: app, panel: panel)
        captureAmendmentState("ap08-time-0215", in: app)
        selectAmendmentWheel("seconds", value: "00", in: app, panel: panel)
        selectAmendmentWheel("minutes", value: "03", in: app, panel: panel)
        XCTAssertEqual(app.staticTexts["amendment-duration-readout"].label, "Leg time, 03 minutes, 00 seconds")
        captureAmendmentState("ap08-time-0300", in: app)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertTrue(rows.element(boundBy: 1).waitForExistence(timeout: 4))
        let before = rows.allElementsBoundByIndex.map { $0.value as? String }
        XCTAssertTrue((before[1] ?? "").contains("03:00"))
        app.buttons["navigation-map-layers"].firstMatch.tap()
        let drift = app.switches["map-tools-toggle-drift-lines"]
        XCTAssertTrue(drift.waitForExistence(timeout: 3))
        if (drift.value as? String) == "1" { tapDriftSwitch(drift) }
        XCTAssertTrue((drift.value as? String) == "0")
        captureAmendmentState("ap08-drift-off", in: app)
        app.buttons["Close"].firstMatch.tap()
        XCTAssertFalse(drift.exists)
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let point = try correctionPointCoordinate(in: app, map: map)
        point.press(forDuration: 0.65, thenDragTo: point.withOffset(CGVector(dx: 55, dy: -35)))
        let updated = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            (rows.firstMatch.value as? String ?? "").contains("Estimates updated")
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [updated], timeout: 4), .completed)
        XCTAssertTrue((rows.element(boundBy: 1).value as? String ?? "").contains("Estimates updated"))
        XCTAssertEqual(rows.element(boundBy: 2).value as? String, before[2])
        captureAmendmentState("ap08-estimates-updated", in: app)
        undoPointCorrection(in: app)
        XCTAssertEqual(rows.allElementsBoundByIndex.map { $0.value as? String }, before)
        captureAmendmentState("ap08-undo-restored", in: app)
        app.buttons["amend-route"].tap()
        app.buttons["amend-route"].tap()
        XCTAssertEqual(rows.allElementsBoundByIndex.map { $0.value as? String }, before)
    }

    @MainActor
    func testAssistedUnavailableEstimatesAcceptPilotValues() throws {
        let app = try launchPartialAmendment(fixture: "A", assisted: true, unavailableEstimate: true)
        openCorrectionWorkspace(in: app, landscape: false)
        let row = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        XCTAssertTrue((row.value as? String ?? "").contains("Not set"))
        captureAmendmentState("ap08-unavailable", in: app)
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        tapAmendmentControl(row, in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        selectAmendmentWheel("heading", value: "087", in: app, panel: panel)
        selectAmendmentWheel("minutes", value: "03", in: app, panel: panel)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertTrue((row.value as? String ?? "").contains("087°"))
        XCTAssertTrue((row.value as? String ?? "").contains("03:00"))
        captureAmendmentState("ap08-unavailable-pilot-entry", in: app)
    }

    @MainActor
    func testAnchorDragRejectsInvalidDropsAndUndoRestoresValues() throws {
        let app = try launchPartialAmendment(fixture: "A", correctionCues: true)
        app.buttons["amend-route"].tap()
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        let values = rows.allElementsBoundByIndex.map { $0.value as? String }
        for name in ["Departure", "Rejoin"] {
            let point = try correctionPointCoordinate(in: app, map: map, name: name)
            point.press(forDuration: 0.65, thenDragTo: point.withOffset(CGVector(dx: 55, dy: -35)))
            XCTAssertTrue(app.descendants(matching: .any)["amendment-feedback"].waitForExistence(timeout: 4))
            XCTAssertEqual(rows.allElementsBoundByIndex.map { $0.value as? String }, values)
            captureAmendmentState("ap07-invalid-\(name)", in: app)
            let valid = try correctionPointCoordinate(in: app, map: map, name: name == "Departure" ? "Kadima" : "Ramat")
            point.press(forDuration: 0.65, thenDragTo: valid)
            let changed = rows.matching(NSPredicate(format: "label BEGINSWITH %@", "Proposed leg \(name == "Departure" ? 1 : 3),")).firstMatch
            XCTAssertTrue((changed.value as? String ?? "").contains("Not set"))
            captureAmendmentState("ap07-moved-\(name)", in: app)
            undoPointCorrection(in: app)
            XCTAssertEqual(rows.allElementsBoundByIndex.map { $0.value as? String }, values)
        }
    }

    @MainActor
    func testPointCorrectionVoiceOverNamesAndActions() throws {
        let service = XCUIDevice.shared.voiceOverService
        let wasEnabled = service.isEnabled
        if wasEnabled { try service.disable() }
        defer {
            if !wasEnabled && service.isEnabled { try? service.disable() }
            if wasEnabled && !service.isEnabled { try? service.enable() }
        }
        let app = try launchPartialAmendment(fixture: "A")
        app.buttons["amend-route"].tap()
        openAmendmentMapInput(in: app)
        try UITestLaunchPolicy.requireDeferred()
        try service.enable()
        var speech: [String] = []
        for _ in 0..<35 {
            speech.append(try service.moveForward().utterance)
            if speech.joined(separator: " ").contains("Rejoin") { break }
        }
        let names = speech.joined(separator: " ")
        for name in ["Departure", "Point 1", "Point 2", "Rejoin"] { XCTAssertTrue(names.contains(name), names) }
        try service.disable()
        app.buttons["amendment-correct-Point 1"].tap()
        try UITestLaunchPolicy.requireDeferred()
        try service.enable()
        speech.append(try service.currentSpeech().utterance)
        for _ in 0..<12 {
            speech.append(try service.moveForward().utterance)
            if speech.joined(separator: " ").contains("Delete") { break }
        }
        let actions = speech.joined(separator: " ")
        XCTAssertTrue(actions.contains("Move"), actions)
        XCTAssertTrue(actions.contains("Delete"), actions)
        let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
        attachment.name = "AP07 VoiceOver point correction speech"
        attachment.lifetime = .keepAlways
        add(attachment)
        captureAmendmentState("ap07-voiceover-actions", in: app)
    }

    @MainActor
    private func undoPointCorrection(in app: XCUIApplication) {
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        func renderedRows() -> [String] {
            rows.allElementsBoundByIndex.map { $0.label + "|" + String(describing: $0.value) }
        }
        let before = renderedRows()
        let undo = app.buttons["undo-amendment-plot"]
        if !undo.isHittable, app.buttons["Actions"].exists { app.buttons["Actions"].tap() }
        XCTAssertTrue(undo.waitForExistence(timeout: 4))
        undo.tap()
        let restored = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            renderedRows() != before
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [restored], timeout: 5), .completed)
    }

    @MainActor
    func testMapToolsCorrectsAndRecoversBothAnchors() throws {
        try verifyMapToolsCorrection()
    }

    @MainActor
    func testMapToolsCorrectionWithLargerText() throws {
        try verifyMapToolsCorrection(largerText: true)
    }

    @MainActor
    func testMapToolsCorrectionInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyMapToolsCorrection(landscape: true)
    }

    @MainActor
    private func verifyMapToolsCorrection(largerText: Bool = false, landscape: Bool = false) throws {
        let app = try launchPartialAmendment(largerText: largerText, fixture: "A", correctionCues: true)
        openCorrectionWorkspace(in: app, landscape: landscape)
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        let values = rows.allElementsBoundByIndex.map { $0.value as? String }
        func act(_ name: String, _ action: String) {
            openAmendmentMapInput(in: app)
            let point = app.buttons["amendment-correct-\(name)"]
            revealAmendmentInput(point, in: app)
            point.tap()
            XCTAssertTrue(app.buttons[action].firstMatch.waitForExistence(timeout: 4))
            XCTAssertTrue(app.alerts.firstMatch.exists)
            XCTAssertGreaterThanOrEqual(app.buttons[action].firstMatch.frame.height + 0.000001, 44)
            captureAmendmentState("ap07-tools-\(name)-\(action)", in: app)
            app.buttons[action].firstMatch.tap()
            XCTAssertTrue(app.navigationBars["Route waypoints"].waitForNonExistence(timeout: 4))
        }
        act("Departure", "Delete")
        XCTAssertEqual(rows.count, 2)
        XCTAssertTrue(app.staticTexts["amendment-readiness"].label.localizedCaseInsensitiveContains("incomplete"))
        captureAmendmentState("ap07-missing-departure", in: app)
        chooseAmendmentWaypoint("Kadima", in: app)
        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(rows.element(boundBy: 1).value as? String, values[1])
        XCTAssertEqual(rows.element(boundBy: 2).value as? String, values[2])
        undoPointCorrection(in: app)
        XCTAssertEqual(rows.count, 2)
        undoPointCorrection(in: app)
        XCTAssertEqual(rows.allElementsBoundByIndex.map { $0.value as? String }, values)
        act("Rejoin", "Delete")
        XCTAssertEqual(rows.count, 2)
        XCTAssertNotEqual(app.staticTexts["amendment-drawing-status"].label, "Rejoined")
        captureAmendmentState("ap07-missing-rejoin", in: app)
        chooseAmendmentWaypoint("West", in: app)
        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, "Rejoined")
        undoPointCorrection(in: app)
        undoPointCorrection(in: app)
        XCTAssertEqual(rows.allElementsBoundByIndex.map { $0.value as? String }, values)
        act("Departure", "Move")
        chooseAmendmentWaypoint("Kadima", in: app)
        XCTAssertEqual(rows.count, 3)
        XCTAssertTrue((rows.firstMatch.value as? String ?? "").contains("Not set"))
        undoPointCorrection(in: app)
        XCTAssertEqual(rows.allElementsBoundByIndex.map { $0.value as? String }, values)
        captureAmendmentState("ap07-tools-restored", in: app)
    }

    @MainActor
    func testPointCorrectionDragDeleteAndUndo() throws {
        try verifyPointCorrection()
    }

    @MainActor
    func testPointCorrectionInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyPointCorrection(landscape: true)
    }

    @MainActor
    func testPointCorrectionWithLargerText() throws {
        try verifyPointCorrection(largerText: true)
    }

    @MainActor
    private func verifyPointCorrection(landscape: Bool = false, largerText: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        if largerText && UIDevice.current.userInterfaceIdiom == .phone {
            throw XCTSkip("Owner decision 2026-11-26: maximum accessibility text on small iPhone cockpit screens is unsupported; named Map tools remains covered separately.")
        }
        let app = try launchPartialAmendment(largerText: largerText, fixture: "A", correctionCues: true)
        openCorrectionWorkspace(in: app, landscape: landscape)
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 3)
        let values = rows.allElementsBoundByIndex.map { $0.value as? String }
        let frame = map.frame
        let point = try correctionPointCoordinate(in: app, map: map)
        let destination = point.withOffset(CGVector(dx: -35, dy: -20))
        point.press(forDuration: 0.65, thenDragTo: destination)
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            (rows.firstMatch.value as? String)?.contains("Not set") == true
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 5), .completed)
        XCTAssertTrue((rows.element(boundBy: 1).value as? String ?? "").contains("Not set"))
        XCTAssertEqual(rows.element(boundBy: 2).value as? String, values[2])
        XCTAssertEqual(map.frame, frame)
        captureAmendmentState("ap07-moved\(landscape ? "-landscape" : "-portrait")\(largerText ? "-larger" : "")", in: app)
        undoPointCorrection(in: app)
        XCTAssertEqual(rows.allElementsBoundByIndex.map { $0.value as? String }, values)
        if !landscape && !largerText {
            tapAmendmentControl(rows.firstMatch, in: console)
            let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
            tapChartPanelControl(app.buttons["toggle-amendment-cues"], in: panel)
            let note = app.textFields["amendment-field-visualReference"]
            XCTAssertTrue(note.exists)
            XCTAssertEqual(note.value as? String, "Correction cue 1")
            captureAmendmentState("ap07-undo-cues\(largerText ? "-larger" : "")", in: app)
            tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
            XCTAssertTrue(panel.waitForNonExistence(timeout: 4))
        }

        let restoredPoint = try correctionPointCoordinate(in: app, map: map)
        restoredPoint.press(forDuration: 0.65)
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 4))
        if largerText {
            XCTAssertTrue(app.alerts.firstMatch.exists)
            XCTAssertGreaterThanOrEqual(app.buttons["Delete"].frame.height, 44)
        }
        captureAmendmentState("ap07-delete-offer\(landscape ? "-landscape" : "-portrait")", in: app)
        if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() }
        else { map.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.35)).tap() }
        XCTAssertTrue(app.buttons["Delete"].waitForNonExistence(timeout: 4))
        XCTAssertEqual(rows.count, 3)
        restoredPoint.press(forDuration: 0.65)
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 4))
        captureAmendmentState("ap07-delete-confirm\(landscape ? "-landscape" : "-portrait")", in: app)
        app.buttons["Delete"].tap()
        let deleted = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in rows.count == 2 }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [deleted], timeout: 5), .completed)
        XCTAssertEqual(rows.count, 2)
        captureAmendmentState("ap07-deleted\(landscape ? "-landscape" : "-portrait")", in: app)
        let merged = rows.matching(NSPredicate(format: "label BEGINSWITH %@", "Proposed leg 1,")).firstMatch
        XCTAssertTrue((merged.value as? String ?? "").contains("Not set"), "Merged: \(merged.label), \(String(describing: merged.value)); all: \(rows.debugDescription)")
        undoPointCorrection(in: app)
        XCTAssertEqual(rows.allElementsBoundByIndex.map { $0.value as? String }, values)
        captureAmendmentState("ap07-restored\(landscape ? "-landscape" : "-portrait")", in: app)
    }

    @MainActor
    private func openCorrectionWorkspace(in app: XCUIApplication, landscape: Bool) {
        if landscape {
            XCUIDevice.shared.orientation = .landscapeLeft
            let rotated = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                app.frame.width > app.frame.height
            }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [rotated], timeout: 5), .completed)
        }
        app.buttons["amend-route"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["route-amendment-console"].firstMatch.waitForExistence(timeout: 5))
    }

    /// Projects the existing fixture through the observed, unpitched MapLibre camera.
    /// This chooses a real touch coordinate; it does not send a domain correction.
    @MainActor
    private func correctionPointCoordinate(in app: XCUIApplication, map: XCUIElement, name: String = "Point 1") throws -> XCUICoordinate {
        let document = try XCTUnwrap(JSONSerialization.jsonObject(with: crossingAmendmentPlanData()) as? [String: Any])
        let navigation = try XCTUnwrap(document["navigation"] as? [String: Any])
        let route = try XCTUnwrap(navigation["route"] as? [String: Any])
        let points = try XCTUnwrap(route["waypoints"] as? [[String: Any]])
        let from = try XCTUnwrap(points[0]["position"] as? [String: Double])
        let to = try XCTUnwrap(points[1]["position"] as? [String: Double])
        func mercator(_ latitude: Double) -> Double { asinh(tan(latitude * .pi / 180)) }
        let departureY = mercator(try XCTUnwrap(from["latitude"])) * 0.54 + mercator(try XCTUnwrap(to["latitude"])) * 0.46
        var latitude = atan(sinh(departureY)) * 180 / .pi
        var longitude = try XCTUnwrap(from["longitude"]) * 0.54 + XCTUnwrap(to["longitude"]) * 0.46
        switch name {
        case "Departure": break
        case "Rejoin":
            let position = try XCTUnwrap(points[2]["position"] as? [String: Double])
            latitude = try XCTUnwrap(position["latitude"])
            longitude = try XCTUnwrap(position["longitude"])
        case "Kadima":
            latitude = try XCTUnwrap(from["latitude"])
            longitude = try XCTUnwrap(from["longitude"])
        case "Ramat":
            latitude = try XCTUnwrap(to["latitude"])
            longitude = try XCTUnwrap(to["longitude"])
        default:
            latitude += 0.02
            longitude += 0.02
        }
        let camera = try settledCameraValues(of: map)
        XCTAssertEqual(camera[4], 0, accuracy: 0.001)
        let world = 512 * pow(2, camera[2])
        let dx = (longitude - camera[1]) / 360 * world
        let dy = (mercator(camera[0]) - mercator(latitude)) / (2 * .pi) * world
        let angle = camera[3] * .pi / 180
        return map.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(
            CGVector(dx: dx * cos(angle) + dy * sin(angle), dy: -dx * sin(angle) + dy * cos(angle))
        )
    }

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    private func reportDestinationReached(in app: XCUIApplication) {
        let identify = app.buttons["waypoint-identified"]
        if identify.exists { identify.tap() }
        let reached = app.buttons["waypoint-reached"]
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        reached.tap()
    }

    @MainActor
    private func selectDestinationReporting(_ mode: String, in app: XCUIApplication) {
        tab(named: "More", in: app).tap()
        let option = app.buttons["destination-reporting-\(mode)"]
        if !option.exists {
            let settings = app.buttons["more-settings"]
            if settings.exists { settings.tap() }
            let row = app.buttons["settings-destination-reporting"]
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            row.tap()
        }
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
        XCTAssertTrue(option.waitForExistence(timeout: 3))
        tab(named: "Cockpit", in: app).tap()
    }

    @MainActor
    func testSingleStartActionRetainsBusyCommitGuard() throws {
        let app = launchCockpit(planData: try realFlightPlanData(named: "llhz-llmz"), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_START_COMMIT_DELAY": "1"
        ])
        dismissCockpitSidebar(in: app)
        let start = app.buttons["start-leg"]
        start.tap()
        XCTAssertTrue(start.exists)
        XCTAssertFalse(start.isEnabled)
        XCTAssertFalse(app.buttons["choose-starting-leg"].exists)
        captureEvidence("262 start busy")
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 10))
        closeStartChecklist(in: app)
    }

    @MainActor
    func testReachedOnlyLandscapeKeepsSurroundingGeometry() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape contract")
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try realFlightPlanData(named: "llhz-llmz"))
        startAmendmentFixture(in: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        let identify = app.buttons["waypoint-identified"]
        XCTAssertTrue(identify.waitForExistence(timeout: 5))
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let position = app.descendants(matching: .any)["position-check-control"].firstMatch
        let mapFrame = map.frame
        let positionFrame = position.frame
        selectDestinationReporting("reachedOnly", in: app)
        let reached = app.buttons["waypoint-reached"]
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        XCTAssertFalse(identify.exists)
        XCTAssertEqual(map.frame, mapFrame)
        XCTAssertEqual(position.frame, positionFrame)
        assertPendingTapTarget(reached)
        captureEvidence("262 real reached only landscape")
        selectDestinationReporting("identifyThenReached", in: app)
        XCTAssertTrue(identify.waitForExistence(timeout: 5))
        identify.tap()
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        captureEvidence("262 real identified landscape")
    }

    // This capture path also runs against the pre-change Cockpit renderer for
    // same-fixture geometry comparison; behavioral assertions live in the mode tests.
    @MainActor
    func testDestinationReportingRealPlanLayoutEvidence() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try realFlightPlanData(named: "llhz-llmz"))
        dismissCockpitSidebar(in: app)
        assertPhoneActionAlignment(in: app, actionIdentifier: "start-leg")
        captureEvidence("262 real ready")
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let readyMapFrame = map.frame
        startAmendmentFixture(in: app)
        if UIDevice.current.userInterfaceIdiom == .phone {
            XCTAssertEqual(map.frame, readyMapFrame, "Starting a leg must not shrink the map for a removed action")
            let heading = app.descendants(matching: .any)["cockpit-heading"].firstMatch
            let activeHeadingFrame = heading.frame
            selectDestinationReporting("reachedOnly", in: app)
            let reached = app.buttons["waypoint-reached"]
            XCTAssertTrue(reached.waitForExistence(timeout: 5))
            XCTAssertTrue(reached.isHittable)
            XCTAssertGreaterThanOrEqual(reached.frame.height, 44)
            XCTAssertEqual(map.frame, readyMapFrame)
            XCTAssertEqual(heading.frame, activeHeadingFrame)
            assertPhoneActionAlignment(in: app, actionIdentifier: "waypoint-reached")
            captureEvidence("262 revision04 reached only")
            selectDestinationReporting("identifyThenReached", in: app)
            XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 5))
            XCTAssertEqual(map.frame, readyMapFrame)
            XCTAssertEqual(heading.frame, activeHeadingFrame)
        }
        let orientations: [UIDeviceOrientation] = UIDevice.current.userInterfaceIdiom == .pad
            ? [.portrait, .landscapeLeft] : [.portrait]
        for orientation in orientations {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 5))
            let name = "262 real sequential \(orientation == .portrait ? "portrait" : "landscape")"
            assertPhoneActionAlignment(in: app, actionIdentifier: "waypoint-identified")
            captureEvidence(name)
            let identifiers = ["aviation-map", "cockpit-heading", "cockpit-time", "cockpit-eta", "cockpit-altitude", "planned-frequencies", "position-check"]
            let frames = identifiers.map { identifier in
                let element = app.descendants(matching: .any)[identifier].firstMatch
                return "\(identifier): \(element.exists ? String(describing: element.frame) : "not exposed")"
            }.joined(separator: "\n")
            let attachment = XCTAttachment(string: frames)
            attachment.name = name + " geometry"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        XCUIDevice.shared.orientation = .portrait
        app.buttons["waypoint-identified"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 5))
        assertPhoneActionAlignment(in: app, actionIdentifier: "waypoint-reached")
        captureEvidence("262 real identified")
        if UIDevice.current.userInterfaceIdiom == .phone {
            XCTAssertEqual(map.frame, readyMapFrame, "Identification must keep the map/console boundary stable")
            XCTAssertTrue(app.buttons["waypoint-reached"].isHittable)
            XCTAssertTrue(app.descendants(matching: .any)["position-check-control"].firstMatch.isHittable)
        }
    }

    @MainActor
    private func assertPhoneActionAlignment(
        in app: XCUIApplication,
        actionIdentifier: String,
        hasDepartureNotice: Bool = false,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard UIDevice.current.userInterfaceIdiom == .phone else { return }
        let position = app.descendants(matching: .any)["position-check-control"].firstMatch
        let action = app.buttons[actionIdentifier]
        let now = app.buttons["planned-now"]
        let next = app.buttons["planned-next"]
        XCTAssertTrue(position.exists && action.exists && now.exists && next.exists, file: file, line: line)
        for (control, frequency) in [(position, now), (action, next)] {
            XCTAssertEqual(control.frame.minX, frequency.frame.minX, accuracy: 0.5, file: file, line: line)
            XCTAssertEqual(control.frame.maxX, frequency.frame.maxX, accuracy: 0.5, file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.height, 44, file: file, line: line)
            XCTAssertTrue(control.isHittable, file: file, line: line)
        }
        XCTAssertEqual(position.frame.maxY, action.frame.maxY, accuracy: 0.5, file: file, line: line)
        if hasDepartureNotice {
            let notice = app.staticTexts["departure-point-identified"]
            XCTAssertGreaterThanOrEqual(notice.frame.minX, next.frame.minX, file: file, line: line)
            XCTAssertLessThanOrEqual(notice.frame.maxX, next.frame.maxX, file: file, line: line)
            XCTAssertLessThanOrEqual(notice.frame.maxY, action.frame.minY, file: file, line: line)
        } else {
            XCTAssertEqual(position.frame.minY, action.frame.minY, accuracy: 0.5, file: file, line: line)
            XCTAssertGreaterThanOrEqual(position.frame.height, 52, file: file, line: line)
        }
        let attachment = XCTAttachment(string: "Position: \(position.frame); action: \(action.frame); frequencies: \(now.frame), \(next.frame)")
        attachment.name = "262 revision04 \(actionIdentifier) alignment"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testPendingAmendmentDepartureReachedOnlyRetainsOriginalDestination() throws {
        let app = try launchPendingAmendmentForManagement()
        let identify = app.buttons["waypoint-identified"]
        XCTAssertTrue(identify.waitForExistence(timeout: 5))
        XCTAssertEqual(identify.label, "Identify departure point")
        captureEvidence("262 departure sequential")
        selectDestinationReporting("reachedOnly", in: app)
        let reached = app.buttons["waypoint-reached"]
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        XCTAssertEqual(reached.label, "Report reached")
        XCTAssertFalse(identify.exists)
        XCTAssertFalse(app.staticTexts["departure-point-identified"].exists)
        assertPhoneActionAlignment(in: app, actionIdentifier: "waypoint-reached")
        captureEvidence("262 departure reached only")
        reached.tap()
        XCTAssertTrue(app.buttons["pending-amendment-pencil"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Report original destination reached?"].exists)
        closeStartChecklist(in: app)
        XCTAssertTrue(app.buttons["flying-amendment-pencil"].waitForExistence(timeout: 5))
        XCTAssertTrue(reached.exists)
        XCTAssertNotEqual(reached.label, "Report reached")
        captureEvidence("262 departure amendment active")
    }

    @MainActor
    func testSingleDestinationActionModesApplyLiveAndSurviveRecovery() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try oneLegPlanData())
        dismissCockpitSidebar(in: app)
        XCTAssertFalse(app.buttons["choose-starting-leg"].exists)
        captureEvidence("262 ready")
        startAmendmentFixture(in: app)
        let identify = app.buttons["waypoint-identified"]
        let reached = app.buttons["waypoint-reached"]
        let orientations: [UIDeviceOrientation] = UIDevice.current.userInterfaceIdiom == .pad
            ? [.portrait, .landscapeLeft] : [.portrait]
        for orientation in orientations {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(identify.waitForExistence(timeout: 5))
            XCTAssertFalse(reached.exists)
            XCTAssertFalse(app.buttons["reached-now"].exists)
            captureEvidence("262 sequential \(orientation == .portrait ? "portrait" : "landscape")")
        }
        XCUIDevice.shared.orientation = .portrait
        selectDestinationReporting("reachedOnly", in: app)
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        XCTAssertFalse(identify.exists)
        captureEvidence("262 reached only")
        selectDestinationReporting("identifyThenReached", in: app)
        XCTAssertTrue(identify.waitForExistence(timeout: 5))
        XCTAssertFalse(reached.exists)
        identify.tap()
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        XCTAssertFalse(identify.exists)
        XCTAssertFalse(app.buttons["navigation-complete"].exists)
        captureEvidence("262 sequential identified")
        selectDestinationReporting("reachedOnly", in: app)
        selectDestinationReporting("identifyThenReached", in: app)
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        XCTAssertFalse(identify.exists)
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
        app.launchForTesting()
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 8))
        app.buttons["Continue Flight"].tap()
        XCTAssertTrue(reached.waitForExistence(timeout: 8))
        reached.tap()
        XCTAssertTrue(app.buttons["undo-reach"].waitForExistence(timeout: 5))
        captureEvidence("262 completion undo")
        app.buttons["undo-reach"].tap()
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        XCTAssertFalse(identify.exists)
    }

    @MainActor
    func testDestinationReportingSaveFailureRetryAndPersistedChoice() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE": "1"
        ])
        startAmendmentFixture(in: app)
        openSettings(in: app)
        let row = app.buttons["settings-destination-reporting"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        captureEvidence("262 Settings")
        row.tap()
        captureEvidence("262 selector default")
        app.buttons["destination-reporting-reachedOnly"].tap()
        let error = app.staticTexts["settings-destination-reporting-save-error"]
        XCTAssertTrue(error.waitForExistence(timeout: 5))
        captureEvidence("262 save failure")
        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["waypoint-reached"].exists)
        tab(named: "More", in: app).tap()
        XCTAssertTrue(app.buttons["settings-destination-reporting-retry"].waitForExistence(timeout: 5))
        app.buttons["settings-destination-reporting-retry"].tap()
        XCTAssertTrue(error.waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.buttons["destination-reporting-reachedOnly"].value as? String, "Selected")
        captureEvidence("262 selector reached only")
        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["waypoint-identified"].exists)
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE")
        app.launchForTesting()
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 8))
        app.buttons["Continue Flight"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["waypoint-identified"].exists)
        app.buttons["waypoint-reached"].tap()
        XCTAssertTrue(app.buttons["undo-reach"].waitForExistence(timeout: 5))
        app.buttons["undo-reach"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 5))
        selectDestinationReporting("identifyThenReached", in: app)
        // Reach-only and its Undo must not fabricate an identification report.
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testDestinationReportingDismissPreservesChoiceAndLaterSelectionSupersedesFailure() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE": "1"
        ])
        startAmendmentFixture(in: app)
        selectDestinationReporting("reachedOnly", in: app)
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 5))
        tab(named: "More", in: app).tap()
        let error = app.staticTexts["settings-destination-reporting-save-error"]
        XCTAssertTrue(error.waitForExistence(timeout: 5))
        app.buttons["settings-destination-reporting-dismiss"].tap()
        XCTAssertTrue(error.waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.buttons["destination-reporting-identifyThenReached"].value as? String, "Selected")
        app.buttons["destination-reporting-reachedOnly"].tap()
        XCTAssertEqual(app.buttons["destination-reporting-reachedOnly"].value as? String, "Selected")
        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["waypoint-identified"].exists)
    }

    @MainActor
    func testCompletedDestinationDoesNotReopenWhenPreferenceChanges() throws {
        let app = launchCockpit(planData: try oneLegPlanData())
        startAmendmentFixture(in: app)
        reportDestinationReached(in: app)
        let completed = app.descendants(matching: .any)["navigation-complete"]
        XCTAssertTrue(completed.waitForExistence(timeout: 5))
        for mode in ["reachedOnly", "identifyThenReached"] {
            selectDestinationReporting(mode, in: app)
            XCTAssertTrue(completed.waitForExistence(timeout: 5))
            XCTAssertFalse(app.buttons["waypoint-identified"].exists)
            XCTAssertFalse(app.buttons["waypoint-reached"].exists)
            XCTAssertFalse(app.buttons["start-leg"].exists)
        }
        captureEvidence("262 completed preference change")
    }

    @MainActor
    private func openSettings(in app: XCUIApplication) {
        tab(named: "More", in: app).tap()
        let settings = app.buttons["more-settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
    }

    @MainActor
    func testChecklistSettingsSaveBackRelaunchAndFailureRetry() throws {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = "settings-161-\(UUID().uuidString)"
        app.launchForTesting()
        openSettings(in: app)
        let row = app.buttons["settings-start-checklist"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        app.buttons["checklist-choice-none"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        XCTAssertEqual(row.value as? String, "No checklist")
        row.tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(row.value as? String, "No checklist")
        app.terminate()
        app.launchForTesting()
        openSettings(in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(row.value as? String, "No checklist")
        app.terminate()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE"] = "1"
        app.launchForTesting()
        openSettings(in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        app.buttons["checklist-choice-establish-heading-cruise-check"].tap()
        XCTAssertTrue(app.staticTexts["settings-save-error"].waitForExistence(timeout: 3))
        XCTAssertEqual(row.value as? String, "No checklist")
        app.buttons["settings-retry"].tap()
        XCTAssertTrue(app.staticTexts["settings-save-error"].waitForNonExistence(timeout: 3))
        XCTAssertEqual(row.value as? String, "Establish Heading")
    }

    @MainActor
    func testNoChecklistStartAndRecoveryStayAbsent() throws {
        let app = launchCockpit(planData: try twoLegPlanData())
        openSettings(in: app)
        app.buttons["settings-start-checklist"].tap()
        app.buttons["checklist-choice-none"].tap()
        XCTAssertTrue(app.buttons["settings-start-checklist"].waitForExistence(timeout: 3))
        tab(named: "Cockpit", in: app).tap()
        app.buttons["start-leg"].tap()
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["leg-start-checklist-chip"].exists)
        XCTAssertFalse(app.buttons["leg-start-checklist-noted"].exists)
        app.terminate()
        app.launchForTesting()
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 5))
        app.buttons["Continue Flight"].tap()
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["leg-start-checklist-chip"].exists)
        XCTAssertFalse(app.buttons["leg-start-checklist-noted"].exists)
        reportDestinationReached(in: app)
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["leg-start-checklist-chip"].exists)
    }

    @MainActor
    func testSingleRecoveryRequiresChoiceAndContinueOpensRestoredCockpit() throws {
        let app = recoveryApp(state: "single", planData: try oneLegPlanData())

        XCTAssertTrue(app.staticTexts["Continue your flight?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Continue Flight"].exists)
        XCTAssertTrue(app.buttons["End as Incomplete"].exists)
        XCTAssertFalse(tab(named: "Cockpit", in: app).exists)

        app.buttons["Continue Flight"].tap()

        XCTAssertTrue(tab(named: "Cockpit", in: app).waitForExistence(timeout: 5))
        let status = app.buttons["recording-status"]
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        // Live location callbacks may report a gap immediately after restoration.
        XCTAssertTrue(["Recording · No GPS", "Recording · GPS Gap"].contains(status.label), status.label)
        XCTAssertFalse(app.staticTexts["Continue your flight?"].exists)
    }

    @MainActor
    func testSingleRecoveryEndAsIncompleteRequiresConfirmation() throws {
        let app = recoveryApp(state: "single", planData: try oneLegPlanData())
        let endButton = app.buttons["End as Incomplete"]
        XCTAssertTrue(endButton.waitForExistence(timeout: 5))

        endButton.tap()

        XCTAssertTrue(app.staticTexts["End this Flight as incomplete?"].waitForExistence(timeout: 2))
        app.buttons.matching(identifier: "End as Incomplete").element(boundBy: 1).tap()
        XCTAssertTrue(tab(named: "Flight Plans", in: app).waitForExistence(timeout: 5))
    }

    @MainActor
    func testMultipleRecoveriesAreListedWithoutAutomaticSelection() throws {
        let app = recoveryApp(state: "multiple", planData: try oneLegPlanData())

        XCTAssertTrue(app.staticTexts["Choose a flight to continue"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["2 recoverable flights were found."].exists)
        XCTAssertTrue(app.buttons["Paphos local"].exists)
        XCTAssertFalse(tab(named: "Cockpit", in: app).exists)
    }

    @MainActor
    func testUnsupportedAndCorruptRecoveriesRemainExplicitLaunchStates() throws {
        let unsupported = recoveryApp(state: "unsupported", planData: nil)
        XCTAssertTrue(unsupported.staticTexts["Unsupported recording"].waitForExistence(timeout: 5))
        XCTAssertTrue(unsupported.buttons["Keep in Flights"].exists)
        unsupported.terminate()

        let corrupt = recoveryApp(state: "corrupt", planData: nil)
        XCTAssertTrue(corrupt.staticTexts["Recovery unavailable"].waitForExistence(timeout: 5))
        XCTAssertTrue(corrupt.buttons["Continue to App"].exists)
    }

    @MainActor
    func testFreshLaunchShellRoutesBetweenFixedAppSections() throws {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchForTesting()

        let cockpitTab = tab(named: "Cockpit", in: app)
        let flightPlansTab = tab(named: "Flight Plans", in: app)
        let flightsTab = tab(named: "Flights", in: app)
        let moreTab = tab(named: "More", in: app)
        XCTAssertTrue(cockpitTab.waitForExistence(timeout: 5))
        XCTAssertTrue(flightPlansTab.exists)
        XCTAssertTrue(flightsTab.exists)
        XCTAssertTrue(moreTab.exists)
        XCTAssertLessThan(cockpitTab.frame.minX, flightPlansTab.frame.minX)
        XCTAssertLessThan(flightPlansTab.frame.minX, flightsTab.frame.minX)
        XCTAssertLessThan(flightsTab.frame.minX, moreTab.frame.minX)
        XCTAssertTrue(flightPlansTab.isSelected)
        XCTAssertTrue(app.staticTexts["No flight plans yet"].exists)
        XCTAssertTrue(app.buttons["add-flight-plan"].exists)

        cockpitTab.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(cockpitTab.isSelected)
        let chooseFlightPlan = app.buttons["Choose a Flight Plan"]
        XCTAssertTrue(chooseFlightPlan.waitForExistence(timeout: 2))
        chooseFlightPlan.tap()
        XCTAssertTrue(flightPlansTab.isSelected)

        openSettings(in: app)
        XCTAssertTrue(app.buttons["settings-start-checklist"].waitForExistence(timeout: 2))
    }

    @MainActor
    func testFlightsEmptyStateExplainsAutomaticPopulationWithoutImport() throws {
        let app = launchFlights(state: "empty")

        XCTAssertTrue(app.staticTexts["No recorded flights yet"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[
            "Load a Flight Plan in Cockpit. Recording starts automatically when movement and takeoff are detected."
        ].exists)
        XCTAssertFalse(app.buttons["add-flight-plan"].exists)
    }

    @MainActor
    func testFlightsPopulatedFixtureExposesAllRowStatesAndContinueActions() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())
        let rows = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH 'flights.row.'")
        )

        XCTAssertTrue(app.descendants(matching: .any)["flights.list"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'flights.continue.'")).count, 2)
        var labels = rows.allElementsBoundByIndex.map(\.label)
        app.descendants(matching: .any)["flights.list"].swipeUp()
        labels.append(contentsOf: rows.allElementsBoundByIndex.map(\.label))
        app.descendants(matching: .any)["flights.list"].swipeUp()
        labels.append(contentsOf: rows.allElementsBoundByIndex.map(\.label))
        XCTAssertTrue(labels.contains { $0.contains("In Progress") && $0.contains("GPS available") })
        XCTAssertTrue(labels.contains { $0.contains("Recovery Required") && $0.contains("Partial GPS") })
        XCTAssertTrue(labels.contains { $0.contains("Complete") })
        XCTAssertTrue(labels.contains { $0.contains("Incomplete") && $0.contains("Partial GPS") })
        XCTAssertTrue(labels.contains { $0.contains("Manually Ended") && $0.contains("GPS unavailable") })
        XCTAssertTrue(labels.contains { $0.contains("Unavailable recording") && $0.contains("Unavailable") })
    }

    @MainActor
    func testFlightsRowsPreserveStatusMeaningAtAccessibilityTextSize() throws {
        let app = launchFlights(
            state: "populated",
            planData: try oneLegPlanData(),
            preferredContentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL"
        )
        let rows = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH 'flights.row.'")
        )

        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(rows.allElementsBoundByIndex.allSatisfy { $0.label.isEmpty == false })
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'flights.continue.'")).firstMatch.isHittable)
    }

    @MainActor
    func testFlightsUsesTwoRecentColumnsInIPadLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())
        defer {
            app.terminate()
            XCUIDevice.shared.orientation = .portrait
        }
        let complete = app.descendants(matching: .any)["flights.row.03000000-0000-0000-0000-000000000003"]
        let incomplete = app.descendants(matching: .any)["flights.row.04000000-0000-0000-0000-000000000004"]

        XCTAssertTrue(complete.waitForExistence(timeout: 5))
        XCTAssertTrue(incomplete.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(incomplete.frame.minX, complete.frame.maxX)
        XCTAssertEqual(incomplete.frame.midY, complete.frame.midY, accuracy: 2)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Issue 93 Flights iPad Landscape"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    func testActiveFlightContinueRoutesToCockpit() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())
        let continueButton = app.buttons[
            "flights.continue.01000000-0000-0000-0000-000000000001"
        ]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5))

        continueButton.tap()

        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
        XCTAssertTrue(tab(named: "Cockpit", in: app).exists)
    }

    @MainActor
    func testCompleteFlightDetailShowsEvidenceAndClosedActions() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())

        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: app)

        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.status"].label.contains("Complete"))
        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.summary"].exists)
        XCTAssertTrue(app.buttons["flight-detail.export"].exists)
        XCTAssertTrue(app.buttons["flight-detail.delete"].exists)
        let detail = app.descendants(matching: .any)["flight-detail.03000000-0000-0000-0000-000000000003"]
        for _ in 0..<3 where !app.descendants(matching: .any)["flight-detail.supplemental-evidence"].exists {
            detail.swipeUp()
        }
        let barometricAltitude = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH 'Anchored barometric maximum'")
        ).firstMatch
        let deviceHeading = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH 'Latest device compass heading'")
        ).firstMatch
        XCTAssertTrue(barometricAltitude.label.contains("Anchored barometric maximum"))
        XCTAssertTrue(deviceHeading.label.contains("Latest device compass heading"))
        XCTAssertTrue(deviceHeading.label.contains("92° device-relative"))
        XCTAssertFalse(app.staticTexts["Aircraft heading"].exists)
        let availableScreenshot = XCTAttachment(screenshot: app.screenshot())
        availableScreenshot.name = "Issue 92 Supplemental Evidence Available"
        availableScreenshot.lifetime = .keepAlways
        add(availableScreenshot)
    }

    /// A blank canvas or tiny route fragment can still have a valid map frame.
    /// Inspect rendered pixels, excluding the legend and camera controls.
    @MainActor
    private func assertDebriefRouteRendered(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let map = app.descendants(matching: .any)["flight-debrief.map-section"].firstMatch
        XCTAssertTrue(map.waitForExistence(timeout: 5), file: file, line: line)
        var lastDescription = "No map pixels"
        let rendered = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let raw = map.screenshot().image
            let format = UIGraphicsImageRendererFormat()
            format.scale = raw.scale
            let normalized = UIGraphicsImageRenderer(size: raw.size, format: format).image { _ in raw.draw(at: .zero) }
            guard let image = normalized.cgImage else { return false }
            let row = image.width * 4
            var bytes = [UInt8](repeating: 0, count: row * image.height)
            let drawn = bytes.withUnsafeMutableBytes { storage in
                guard let context = CGContext(data: storage.baseAddress, width: image.width, height: image.height,
                    bitsPerComponent: 8, bytesPerRow: row, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue) else { return false }
                context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
                return true
            }
            guard drawn else { return false }
            let scale = normalized.scale
            var blueCount = 0
            var minX = image.width, maxX = 0, minY = image.height, maxY = 0
            var chartCount = 0, sampleCount = 0
            for y in stride(from: Int(75 * scale), to: image.height - Int(12 * scale), by: 3) {
                for x in stride(from: Int(16 * scale), to: image.width - Int(90 * scale), by: 3) {
                    let offset = y * row + x * 4
                    let r = Int(bytes[offset]), g = Int(bytes[offset + 1]), b = Int(bytes[offset + 2])
                    sampleCount += 1
                    if max(r, g, b) - min(r, g, b) > 15 { chartCount += 1 }
                    // Ordinary-route blue is RGB 8/99/235; tolerate raster antialiasing.
                    if abs(r - 8) < 18 && abs(g - 99) < 18 && abs(b - 235) < 18 {
                        blueCount += 1
                        minX = min(minX, x); maxX = max(maxX, x)
                        minY = min(minY, y); maxY = max(maxY, y)
                    }
                }
            }
            let span = CGFloat(max(maxX - minX, maxY - minY)) / scale
            let chartFraction = Double(chartCount) / Double(max(1, sampleCount))
            lastDescription = "blue samples=\(blueCount), route span=\(span)pt, chart fraction=\(chartFraction)"
            return blueCount > 40 && span > 80 && chartFraction > 0.15
        }, object: nil)
        let result = XCTWaiter.wait(for: [rendered], timeout: 8)
        if result != .completed { captureEvidence("issue261-route-render-failure") }
        XCTAssertEqual(result, .completed, "Known route/chart must render before Fit or pan: \(lastDescription)", file: file, line: line)
    }

    @MainActor
    func testAmendmentDebriefFullTrack() throws { try verifyAmendmentDebrief(track: "full") }

    @MainActor
    func testAmendmentDebriefNoTrack() throws { try verifyAmendmentDebrief(track: "zero") }

    @MainActor
    func testAmendmentDebriefGappedTrack() throws { try verifyAmendmentDebrief(track: "gapped") }

    @MainActor
    func testAmendmentDebriefPoorTrack() throws { try verifyAmendmentDebrief(track: "poor") }

    @MainActor
    func testAmendmentDebriefFreshNoTrackEntry() throws {
        try verifyAmendmentDebrief(track: "zero", verifiesEntryOnly: true)
    }

    @MainActor
    func testAmendmentDebriefFreshPoorTrackEntry() throws {
        try verifyAmendmentDebrief(track: "poor", verifiesEntryOnly: true)
    }

    @MainActor
    func testAmendmentDebriefLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyAmendmentDebrief(track: "full")
        try verifyAmendmentDebrief(track: "zero")
    }

    @MainActor
    func testAmendmentDebriefSupportedText() throws {
        try verifyAmendmentDebrief(track: "zero", textSize: "UICTContentSizeCategoryAccessibilityM")
    }

    @MainActor
    func testAmendmentDebriefMaximumSupportedText() throws {
        try verifyAmendmentDebrief(track: "zero", textSize: "UICTContentSizeCategoryAccessibilityXXXL")
    }

    @MainActor
    func testAmendmentDebriefReducedMotion() throws {
        XCTAssertTrue(UIAccessibility.isReduceMotionEnabled, "Run on the exact simulator with system Reduce Motion enabled")
        try verifyAmendmentDebrief(track: "full")
    }

    @MainActor
    func testAmendmentDebriefLiveResize() throws {
        try verifyAmendmentDebrief(track: "zero", liveResize: true)
    }

    @MainActor
    private func verifyAmendmentDebrief(track: String, textSize: String? = nil, liveResize: Bool = false, verifiesEntryOnly: Bool = false) throws {
        let app = launchFlights(state: "populated", planData: try fixtureData(named: "representative-v7", directory: "V7/Official"),
                                preferredContentSizeCategory: textSize, amendmentTrack: track, debriefLongContent: textSize != nil)
        defer {
            // Native window size survives app termination. Leave this disposable
            // test device full-width so the next text-size test has its agreed inputs.
            if liveResize, app.windows.firstMatch.frame.width < 600 {
                let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
                let grabber = springboard.descendants(matching: .any).matching(identifier: "resize-grabber").firstMatch
                let size = XCUIScreen.main.screenshot().image.size
                let target = springboard.coordinate(withNormalizedOffset: .zero)
                    .withOffset(CGVector(dx: size.width - 10, dy: size.height - 10))
                grabber.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                    .press(forDuration: 0.5, thenDragTo: target)
                let restored = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                    app.windows.firstMatch.frame.width > 600
                }, object: nil)
                XCTAssertEqual(XCTWaiter.wait(for: [restored], timeout: 5), .completed)
            }
            app.terminate()
        }
        openFlightDetail(id: "25600000-0000-0000-0000-000000000064", in: app)
        app.buttons["flight-detail.debrief"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-debrief"].waitForExistence(timeout: 5))
        let page = app.scrollViews["flight-debrief"].firstMatch
        let events = app.scrollViews["flight-debrief.events"].firstMatch
        if (track == "zero" || track == "poor") && textSize == nil {
            assertDebriefRouteRendered(in: app)
            captureEvidence("issue261-\(track)-fresh-before-fit")
        }
        if liveResize {
            let before = page.frame
            let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            let grabber = springboard.descendants(matching: .any).matching(identifier: "resize-grabber").firstMatch
            XCTAssertTrue(grabber.waitForExistence(timeout: 3))
            captureEvidence("issue256-resize-before")
            // Query the system-owned handle without activating Home. The
            // device-interaction wrapper activates SpringBoard and loses it.
            let screen = CGRect(origin: .zero, size: XCUIScreen.main.screenshot().image.size)
            let grows = before.width < 600
            let targetX = grows ? min(screen.maxX - 10, before.maxX + 220) : before.maxX - 220
            let targetY = grows ? min(screen.maxY - 10, before.maxY + 150) : before.maxY - 150
            let destination = page.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: targetX - before.minX, dy: targetY - before.minY))
            grabber.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.5, thenDragTo: destination)
            let resized = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                abs(page.frame.width - before.width) > 100
            }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [resized], timeout: 5), .completed)
            let geometry = XCTAttachment(string: "Before: \(before)\nAfter: \(page.frame)")
            geometry.name = "issue256-window-bounds"
            geometry.lifetime = .keepAlways
            add(geometry)
            captureEvidence("issue256-resize-after")
        }
        func scrollPage(up: Bool) {
            if !up {
                // Prefer an observed console title in a moved/narrow window.
                // A map-edge estimate can still land inside MapLibre.
                for title in ["Replay console", "Flight parameters", "Actions & phases"] {
                    let label = app.staticTexts[title].firstMatch
                    if label.isHittable {
                        let distance = min(350, page.frame.maxY - 90 - label.frame.midY)
                        if distance > 40 {
                            let start = label.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)),
                                        withVelocity: .slow, thenHoldForDuration: 0.1)
                            return
                        }
                    }
                }
            }
            // Start outside MapLibre. On phone the header pushes the console
            // below the viewport; first scroll from the visible header instead.
            let bounds = page.frame
            let mapElement = app.descendants(matching: .any)["flight-debrief.map-section"]
            guard mapElement.exists else {
                // SwiftUI omits far-offscreen AX elements at maximum text size.
                page.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.8 : 0.3))
                    .press(forDuration: 0.05, thenDragTo: page.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.2 : 0.8)))
                return
            }
            let map = mapElement.frame
            let bottom = bounds.maxY - 110
            let y = map.maxY + 30 < bottom ? max(bounds.minY + 150, map.maxY + 30)
                : max(bounds.minY + 150, min(map.minY - 30, bottom))
            let start = page.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: bounds.width - 35, dy: y - bounds.minY))
            let end = page.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: bounds.width - 35, dy: up ? 130 : min(bounds.height - 110, y - bounds.minY + 350)))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        func reveal(_ control: XCUIElement) {
            for _ in 0..<24 where !control.isHittable { scrollPage(up: true) }
            if !control.isHittable {
                let hierarchy = XCTAttachment(string: app.debugDescription)
                hierarchy.name = "issue256-reveal-failure"
                hierarchy.lifetime = .keepAlways
                add(hierarchy)
                captureEvidence("issue256-reveal-failure")
            }
            XCTAssertTrue(control.isHittable)
        }
        if verifiesEntryOnly {
            func inspectMap(_ state: String) {
                for _ in 0..<24 where !app.buttons["flight-debrief.orientation"].isHittable { scrollPage(up: false) }
                XCTAssertTrue(app.buttons["flight-debrief.orientation"].isHittable)
                assertDebriefRouteRendered(in: app)
                XCTAssertFalse(app.buttons["flight-debrief.recenter"].isEnabled)
                XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Historical aircraft'")).firstMatch.exists)
                captureEvidence("issue261-\(track)-\(state)-before-fit")
            }
            let analysis = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Show analysis'")).firstMatch
            reveal(analysis)
            analysis.tap()
            reveal(events)
            let rejoin = app.buttons["flight-debrief.event.25600000-0000-0000-0000-000000000087"]
            for _ in 0..<20 where !rejoin.isHittable { events.swipeLeft() }
            XCTAssertTrue(rejoin.isHittable)
            rejoin.tap()
            XCTAssertEqual(rejoin.value as? String, "Selected")
            inspectMap("rejoin-analysis")
            let hide = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Hide analysis'")).firstMatch
            reveal(hide)
            hide.tap()
            inspectMap("rejoin-compact")
            if UIDevice.current.userInterfaceIdiom == .pad {
                XCUIDevice.shared.orientation = .landscapeLeft
                defer { XCUIDevice.shared.orientation = .portrait }
                inspectMap("landscape-compact")
                reveal(analysis)
                analysis.tap()
                inspectMap("landscape-analysis")
            }
            return // This entire regression deliberately never uses Fit or map pan.
        }
        let replay = app.buttons["flight-debrief.play-pause"]
        reveal(replay)
        replay.tap()
        XCTAssertTrue(replay.label.contains("Pause"))
        replay.tap()
        app.buttons["flight-debrief.rate"].tap()
        app.buttons["×5"].tap()
        XCTAssertTrue(app.buttons["flight-debrief.rate"].label.contains("×5"))
        for suffix in ["7D", "87", "8C", "91"] {
            let action = app.buttons["flight-debrief.event.25600000-0000-0000-0000-0000000000" + suffix]
            reveal(events)
            for _ in 0..<20 where !action.isHittable { events.swipeLeft() }
            XCTAssertTrue(action.isHittable)
            action.tap()
            XCTAssertEqual(action.value as? String, "Selected")
        }
        if textSize != nil { captureEvidence("issue256-text-actions") }
        let fit = app.buttons["flight-debrief.fit-full-flight"]
        reveal(fit)
        fit.tap()
        for _ in 0..<24 where !app.buttons["flight-debrief.orientation"].isHittable { scrollPage(up: false) }
        if !app.buttons["flight-debrief.orientation"].isHittable {
            let hierarchy = XCTAttachment(string: app.debugDescription)
            hierarchy.name = "issue256-return-to-map-failure"
            hierarchy.lifetime = .keepAlways
            add(hierarchy)
            captureEvidence("issue256-return-to-map-failure")
        }
        XCTAssertTrue(app.buttons["flight-debrief.orientation"].isHittable)
        XCTAssertTrue(app.buttons["flight-debrief.free-look"].isHittable)
        let legend = app.descendants(matching: .any)["flight-debrief.route-legend"]
        XCTAssertTrue(legend.exists)
        XCTAssertTrue(app.staticTexts["Bypassed"].exists)
        XCTAssertTrue(app.staticTexts["Amended"].exists)
        if track == "zero" || track == "poor" {
            XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'No usable GPS track'")).firstMatch.exists)
            XCTAssertFalse(app.buttons["flight-debrief.recenter"].isEnabled)
        } else {
            app.buttons["flight-debrief.orientation"].tap()
            app.buttons["flight-debrief.orientation"].tap()
            app.buttons["flight-debrief.free-look"].tap()
            reveal(fit)
            fit.tap()
            for _ in 0..<24 where !app.buttons["flight-debrief.orientation"].isHittable { scrollPage(up: false) }
        }
        captureEvidence("issue256-" + track + "-selected-rejoin")
        if textSize != nil {
            // Long planned labels can be inspected by panning clear of the
            // retained selection card; route labels never become aircraft data.
            let map = app.descendants(matching: .any)["flight-debrief.map-section"]
            map.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.45)),
                       withVelocity: .slow, thenHoldForDuration: 0.5)
            captureEvidence("issue256-long-boundaries-panned")
        }
        let analysis = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Show analysis'")).firstMatch
        reveal(analysis)
        analysis.tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-debrief.analysis"].exists
            || app.staticTexts["Flight parameters"].exists)
        captureEvidence("issue256-" + track + "-analysis")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.status"].waitForExistence(timeout: 3))
        app.buttons["flight-detail.export"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.choice"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testCompletedFlightDebriefSynchronizesHistoricalControlsAndExits() throws {
        let app = launchFlights(state: "populated", planData: try debriefPlanData())
        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: app)

        let debriefButton = app.buttons["flight-detail.debrief"]
        XCTAssertTrue(debriefButton.waitForExistence(timeout: 3))
        debriefButton.tap()

        XCTAssertTrue(app.descendants(matching: .any)["flight-debrief"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["flight-debrief.play-pause"].exists)
        XCTAssertTrue(app.sliders["flight-debrief.timeline"].exists)
        XCTAssertTrue(app.buttons["flight-debrief.rate"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["flight-debrief.compact-console"].exists)
        var analysisMode = app.buttons["Show analysis"]
        XCTAssertTrue(analysisMode.exists)
        analysisMode.tap()
        analysisMode = app.buttons["Hide analysis"]
        XCTAssertEqual(analysisMode.value as? String, "Full analysis")
        XCTAssertTrue(app.staticTexts["Flight parameters"].exists)
        analysisMode.tap()
        analysisMode = app.buttons["Show analysis"]
        XCTAssertEqual(analysisMode.value as? String, "Compact replay console")
        XCTAssertFalse(app.buttons["Start Leg"].exists)

        let timeline = app.sliders["flight-debrief.timeline"]
        if timeline.isHittable {
            timeline.adjust(toNormalizedSliderPosition: 0.5)
            XCTAssertGreaterThan(timeline.normalizedSliderPosition, 0.4)
        }

        app.buttons["flight-debrief.rate"].tap()
        app.buttons["×5"].tap()
        XCTAssertTrue(app.buttons["flight-debrief.rate"].label.contains("×5"))

        let event = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-debrief.event.'")
        ).firstMatch
        XCTAssertTrue(event.exists)
        event.tap()
        XCTAssertEqual(event.value as? String, "Selected")

        app.buttons["flight-debrief.fit-full-flight"].tap()
        let mapEvent = app.descendants(matching: .any)[
            "flight-debrief.map-event.07000000-0000-0000-0000-000000000007"
        ]
        XCTAssertTrue(mapEvent.waitForExistence(timeout: 5))
        let map = app.descendants(matching: .any)["flight-debrief.map-section"].firstMatch
        let targetEvent = app.buttons["flight-debrief.event.07000000-0000-0000-0000-000000000007"]
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: 0.5)).tap()
        XCTAssertEqual(targetEvent.value as? String, "Selected")
        XCTAssertTrue(app.staticTexts["Position check ended"].exists)

        let orientation = app.buttons["flight-debrief.orientation"]
        orientation.tap()
        XCTAssertEqual(orientation.value as? String, "Track-up")
        map.swipeLeft()
        XCTAssertEqual(app.buttons["flight-debrief.free-look"].value as? String, "On")
        app.buttons["flight-debrief.recenter"].tap()
        XCTAssertEqual(app.buttons["flight-debrief.recenter"].value as? String, "Following aircraft")
        let driftLines = app.buttons["flight-debrief.drift-lines"]
        driftLines.tap()
        XCTAssertEqual(driftLines.value as? String, "Off")
        app.buttons["flight-debrief.fit-full-flight"].tap()
        XCTAssertEqual(app.buttons["flight-debrief.free-look"].value as? String, "On")

        app.buttons["flight-debrief.play-pause"].tap()
        XCTAssertTrue(app.buttons["flight-debrief.play-pause"].label.contains("Pause"))
        app.buttons["flight-debrief.play-pause"].tap()
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.status"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testCompletedFlightDebriefHandlesPlaybackEndAndMissingPosition() throws {
        let playbackApp = launchFlights(
            state: "populated",
            planData: try debriefPlanData(),
            debriefHasShortDuration: true
        )
        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: playbackApp)
        playbackApp.buttons["flight-detail.debrief"].tap()
        XCTAssertTrue(playbackApp.descendants(matching: .any)["flight-debrief"].waitForExistence(timeout: 5))
        playbackApp.buttons["flight-debrief.rate"].tap()
        playbackApp.buttons["×5"].tap()
        playbackApp.buttons["flight-debrief.play-pause"].tap()
        let stoppedAtEnd = expectation(
            for: NSPredicate(format: "label == 'Play'"),
            evaluatedWith: playbackApp.buttons["flight-debrief.play-pause"]
        )
        wait(for: [stoppedAtEnd], timeout: 5)
        playbackApp.terminate()

        let noPositionApp = launchFlights(
            state: "populated",
            planData: try debriefPlanData(),
            debriefHasNoPosition: true
        )
        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: noPositionApp)
        noPositionApp.buttons["flight-detail.debrief"].tap()
        let noPositionMessage = noPositionApp.staticTexts.matching(
            NSPredicate(format: "label CONTAINS 'No usable GPS track'")
        ).firstMatch
        XCTAssertTrue(noPositionMessage.waitForExistence(timeout: 5))
        XCTAssertTrue(noPositionApp.staticTexts["Actions & phases"].exists)
        XCTAssertTrue(noPositionApp.buttons["flight-debrief.orientation"].exists)
        XCTAssertTrue(noPositionApp.buttons["flight-debrief.recenter"].exists)
        XCTAssertTrue(noPositionApp.buttons["flight-debrief.free-look"].exists)
        XCTAssertTrue(noPositionApp.buttons["flight-debrief.fit-full-flight"].exists)
        XCTAssertFalse(
            noPositionApp.buttons.matching(
                NSPredicate(format: "identifier BEGINSWITH 'flight-debrief.map-event.'")
            ).firstMatch.exists
        )
        XCTAssertFalse(noPositionApp.buttons["flight-debrief.recenter"].isEnabled)
        noPositionApp.terminate()

        let unreliableCourseApp = launchFlights(
            state: "populated",
            planData: try debriefPlanData(),
            debriefHasUnreliableCourse: true
        )
        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: unreliableCourseApp)
        unreliableCourseApp.buttons["flight-detail.debrief"].tap()
        XCTAssertTrue(unreliableCourseApp.descendants(matching: .any)["flight-debrief"].waitForExistence(timeout: 5))
        unreliableCourseApp.sliders["flight-debrief.timeline"].adjust(toNormalizedSliderPosition: 0.9)
        XCTAssertTrue(unreliableCourseApp.staticTexts["87"].exists)
    }

    @MainActor
    func testRetainedDebriefStatesPreserveAvailableEvidence() throws {
        try verifyDebriefState(
            id: "01000000-0000-0000-0000-000000000001",
            expectedText: "Flight recording is still active"
        )
        try verifyDebriefState(
            id: "02000000-0000-0000-0000-000000000002",
            expectedText: "This Flight is recoverable from a retained snapshot"
        )
        try verifyDebriefState(
            id: "04000000-0000-0000-0000-000000000004",
            expectedText: "GPS coverage is incomplete"
        )
        try verifyDebriefState(
            id: "05000000-0000-0000-0000-000000000005",
            expectedText: "No usable GPS track"
        )
        try verifyDebriefState(
            id: "07000000-0000-0000-0000-000000000007",
            expectedText: "This recording can’t be fully interpreted"
        )
        try verifyDebriefState(
            id: "06000000-0000-0000-0000-000000000006",
            expectedText: "This recording can’t be read"
        )
    }

    @MainActor
    private func verifyDebriefState(id: String, expectedText: String) throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())
        openFlightDetail(id: id, in: app)
        let debriefButton = app.buttons["flight-detail.debrief"]
        XCTAssertTrue(debriefButton.waitForExistence(timeout: 3))
        let isUnavailable = id == "07000000-0000-0000-0000-000000000007"
            || id == "06000000-0000-0000-0000-000000000006"
        let unavailableExportCopy = "Diagnostic and GPX export are unavailable for this recording."
        if isUnavailable {
            XCTAssertTrue(app.staticTexts[unavailableExportCopy].exists)
            XCTAssertFalse(app.buttons["flight-detail.export"].exists)
            XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'can be exported separately'")).firstMatch.exists)
        }
        debriefButton.tap()
        let disclosure = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", expectedText)
        ).firstMatch
        XCTAssertTrue(
            disclosure.waitForExistence(timeout: 5),
            "Expected retained-state disclosure \(expectedText). UI: \(app.debugDescription)"
        )
        if id == "04000000-0000-0000-0000-000000000004" {
            XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'GPS coverage Partial'")).firstMatch.exists)
            XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'GPS coverage 100' ")).firstMatch.exists)
        }
        if isUnavailable {
            XCTAssertTrue(app.staticTexts[unavailableExportCopy].exists)
            XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'may still be exported'")).firstMatch.exists)
        }
        app.terminate()
    }

    @MainActor
    func testLLMZCompletedFlightUsesMatchingRecordedTrack() throws {
        let app = launchFlights(
            state: "populated",
            planData: try realFlightPlanData(named: "llhz-llmz")
        )
        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: app)
        app.buttons["flight-detail.debrief"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["flight-debrief"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["שפיים → עין גדי"].exists)
        XCTAssertTrue(app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS '1:26:26'")
        ).firstMatch.exists)
    }

    @MainActor
    func testIncompleteFlightDetailOffersPartialExport() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())

        openFlightDetail(id: "04000000-0000-0000-0000-000000000004", in: app)

        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.status"].label.contains("Incomplete"))
        XCTAssertEqual(app.buttons["flight-detail.export"].label, "Export Flight")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'can be exported separately'")).firstMatch.exists)
        XCTAssertFalse(app.staticTexts["Diagnostic and GPX export are unavailable for this recording."].exists)
    }

    @MainActor
    func testClosedFlightExportsAndShareCancellationReturnsToRetryableResult() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())
        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: app)

        app.buttons["flight-detail.export"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.choice"].waitForExistence(timeout: 3))
        app.buttons["flight-export.diagnostic"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["flight-export.result"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.filename"].label.hasSuffix(".nflightbundle"))
        let share = app.buttons["flight-export.share"]
        XCTAssertTrue(share.isHittable)
        share.tap()
        let dismissRegion = app.otherElements["PopoverDismissRegion"]
        XCTAssertTrue(dismissRegion.waitForExistence(timeout: 5))
        dismissRegion.tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.result"].waitForExistence(timeout: 3))
        let dismissed = expectation(
            for: NSPredicate(format: "isHittable == true"),
            evaluatedWith: share
        )
        wait(for: [dismissed], timeout: 5)
    }

    @MainActor
    func testExportFailureExplainsNoFileWasSharedAndOffersRetry() throws {
        let app = launchFlights(
            state: "populated",
            planData: try oneLegPlanData(),
            exportFailure: true
        )
        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: app)

        app.buttons["flight-detail.export"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.choice"].waitForExistence(timeout: 3))
        app.buttons["flight-export.diagnostic"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["flight-export.failure"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Export Couldn’t Be Completed"].exists)
        XCTAssertTrue(app.staticTexts["Storage became unavailable while assembling the bundle."].exists)
        XCTAssertTrue(app.buttons["Try Again"].exists)
    }

    @MainActor
    func testActivePreparationFailureRetryReturnsThroughSnapshotDisclosure() throws {
        let app = launchFlights(
            state: "populated",
            planData: try oneLegPlanData(),
            exportPreparationFailure: true
        )
        openFlightDetail(id: "01000000-0000-0000-0000-000000000001", in: app)

        app.buttons["flight-detail.export"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.choice"].waitForExistence(timeout: 3))
        app.buttons["flight-export.diagnostic"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.failure"].waitForExistence(timeout: 5))

        app.buttons["Try Again"].tap()

        XCTAssertTrue(app.staticTexts["Export Active Recording?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH 'Snapshot ·'")
        ).firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.provisional-disclosure"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["flight-export.result"].exists)
    }

    @MainActor
    func testDiagnosticExportCancellationReturnsToRetryableFlightDetail() throws {
        let app = launchFlights(
            state: "populated",
            planData: try oneLegPlanData(),
            exportDelay: true
        )
        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: app)

        app.buttons["flight-detail.export"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.choice"].waitForExistence(timeout: 3))
        app.buttons["flight-export.diagnostic"].tap()

        let progress = app.staticTexts["Preparing Diagnostic Bundle"]
        XCTAssertTrue(progress.waitForExistence(timeout: 3))
        app.buttons["flight-export.cancel-progress"].tap()
        XCTAssertTrue(progress.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["flight-detail.export"].isHittable)

        app.buttons["flight-detail.export"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.choice"].waitForExistence(timeout: 3))
        app.buttons["flight-export.diagnostic"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-export.result"].waitForExistence(timeout: 8))
    }

    @MainActor
    func testGPXExportUsesTrackSpecificProgressCopy() throws {
        let app = launchFlights(
            state: "populated",
            planData: try oneLegPlanData(),
            exportDelay: true
        )
        openFlightDetail(id: "03000000-0000-0000-0000-000000000003", in: app)

        app.buttons["flight-detail.export"].tap()
        XCTAssertTrue(app.buttons["flight-export.gpx"].waitForExistence(timeout: 3))
        app.buttons["flight-export.gpx"].tap()

        XCTAssertTrue(app.staticTexts["Preparing GPX Track"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Preparing Diagnostic Bundle"].exists)
        app.buttons["flight-export.cancel-progress"].tap()
    }

    @MainActor
    func testActiveFlightDetailIsReadOnlyAndContinuable() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())

        openFlightDetail(id: "01000000-0000-0000-0000-000000000001", in: app)

        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.status"].label.contains("In Progress"))
        XCTAssertTrue(app.buttons["flight-detail.continue"].exists)
        XCTAssertTrue(app.buttons["flight-detail.export"].exists)
        XCTAssertFalse(app.buttons["flight-detail.delete"].exists)
    }

    @MainActor
    func testActiveSnapshotDisclosurePreservesActiveFlightStatus() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())
        openFlightDetail(id: "01000000-0000-0000-0000-000000000001", in: app)

        app.buttons["flight-detail.export"].tap()
        XCTAssertTrue(app.buttons["flight-export.diagnostic"].waitForExistence(timeout: 3))
        app.buttons["flight-export.diagnostic"].tap()

        XCTAssertTrue(app.staticTexts["Export Active Recording?"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Snapshot ·")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["This snapshot is provisional: duration, track, events, and outcome may change."].exists)
        app.buttons["flight-export.cancel-snapshot"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.status"].label.contains("In Progress"))
        XCTAssertTrue(app.buttons["flight-detail.continue"].isHittable)
        XCTAssertFalse(app.buttons["flight-detail.delete"].exists)
    }

    @MainActor
    func testActionOnlyFlightOffersDiagnosticExportWithoutGPX() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())

        openFlightDetail(id: "05000000-0000-0000-0000-000000000005", in: app)

        XCTAssertTrue(app.staticTexts["Unavailable"].firstMatch.exists)
        XCTAssertFalse(app.staticTexts["0 km"].exists)
        XCTAssertTrue(app.buttons["flight-detail.export"].exists)
        app.buttons["flight-detail.export"].tap()
        XCTAssertTrue(app.buttons["flight-export.diagnostic"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["flight-export.gpx"].exists)
        app.buttons["flight-export.cancel"].tap()
        XCTAssertTrue(app.buttons["flight-detail.delete"].exists)
        let detail = app.descendants(matching: .any)["flight-detail.05000000-0000-0000-0000-000000000005"]
        for _ in 0..<3 where !app.descendants(matching: .any)["flight-detail.supplemental-evidence"].exists {
            detail.swipeUp()
        }
        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.supplemental-evidence"].exists)
        XCTAssertTrue(app.staticTexts["Best-effort device evidence; not authoritative aircraft altitude or heading."].exists)
        let unavailableScreenshot = XCTAttachment(screenshot: app.screenshot())
        unavailableScreenshot.name = "Issue 92 Supplemental Evidence Unavailable"
        unavailableScreenshot.lifetime = .keepAlways
        add(unavailableScreenshot)
    }

    @MainActor
    func testClosedFlightDeletionCancellationPreservesTheNamedFlight() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())
        let id = "03000000-0000-0000-0000-000000000003"
        openFlightDetail(id: id, in: app)

        app.buttons["flight-detail.delete"].tap()

        XCTAssertTrue(app.staticTexts["Delete Jerusalem Corridor Practice?"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts[
            "This permanently removes the GPS track and navigation event history from this device."
        ].exists)
        let confirmationScreenshot = XCTAttachment(screenshot: app.screenshot())
        confirmationScreenshot.name = "Issue 91 Delete Confirmation"
        confirmationScreenshot.lifetime = .keepAlways
        add(confirmationScreenshot)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.\(id)"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testConfirmedClosedFlightDeletionReturnsToListAfterRemoval() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())
        let id = "03000000-0000-0000-0000-000000000003"
        openFlightDetail(id: id, in: app)
        app.buttons["flight-detail.delete"].tap()

        app.buttons["Delete"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["flights.list"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["flights.row.\(id)"].exists)
    }

    @MainActor
    func testFailedDeletionPreservesDetailAndOffersRetry() throws {
        let app = launchFlights(
            state: "populated",
            planData: try oneLegPlanData(),
            deletionFailure: true
        )
        let id = "03000000-0000-0000-0000-000000000003"
        openFlightDetail(id: id, in: app)
        app.buttons["flight-detail.delete"].tap()

        app.buttons["Delete"].tap()

        XCTAssertTrue(app.alerts["Couldn’t delete Jerusalem Corridor Practice"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[
            "The recording and all of its files remain on this device. Try deleting it again."
        ].exists)
        XCTAssertTrue(app.alerts.firstMatch.buttons["Retry"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["flight-detail.\(id)"].exists)
    }

    @MainActor
    func testCorruptRecordingRemainsDeletable() throws {
        let app = launchFlights(state: "populated", planData: try oneLegPlanData())
        let id = "06000000-0000-0000-0000-000000000006"
        openFlightDetail(id: id, in: app)

        XCTAssertTrue(app.staticTexts["Track unavailable"].exists)
        XCTAssertTrue(app.staticTexts["Deletion remains available."].exists)
        XCTAssertTrue(app.buttons["flight-detail.delete"].isHittable)
        let unavailableScreenshot = XCTAttachment(screenshot: app.screenshot())
        unavailableScreenshot.name = "Issue 91 Unavailable Recording"
        unavailableScreenshot.lifetime = .keepAlways
        add(unavailableScreenshot)
    }

    @MainActor
    func testFreshLaunchShowsEmptyFlightPlans() throws {
        let app = launchFlightPlans()
        defer { XCUIDevice.shared.orientation = .portrait }
        let orientations: [UIDeviceOrientation] = UIDevice.current.userInterfaceIdiom == .pad
            ? [.portrait, .landscapeLeft] : [.portrait]
        for orientation in orientations {
            XCUIDevice.shared.orientation = orientation
            let name = orientation == .portrait ? "portrait" : "landscape"
            let centerAdd = app.buttons["empty-add-flight-plan"]
            let toolbarAdd = app.buttons["add-flight-plan"]
            XCTAssertTrue(app.staticTexts["No flight plans yet"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.staticTexts["Add a prepared .fplnav plan from Navigation Editor. Saved Flight Plans remain available offline."].exists)
            XCTAssertTrue(centerAdd.isHittable)
            XCTAssertTrue(toolbarAdd.isHittable)
            XCTAssertTrue(centerAdd.label.contains("Add"))
            XCTAssertGreaterThanOrEqual(centerAdd.frame.width, 44)
            XCTAssertGreaterThanOrEqual(centerAdd.frame.height, 44)
            XCTAssertLessThan(centerAdd.frame.width, app.frame.width / 2)
            XCTAssertTrue(app.frame.contains(centerAdd.frame))
            captureEvidence("288 empty Add \(name)")
            let geometry = XCTAttachment(string: "Center Add: \(centerAdd.frame); toolbar: \(toolbarAdd.frame); app: \(app.frame)\n\(app.debugDescription)")
            geometry.name = "288 geometry \(name)"
            geometry.lifetime = .keepAlways
            add(geometry)

            // Each real entry point must open the importer after the preceding cancel.
            for entry in [centerAdd, toolbarAdd] {
                entry.tap()
                let cancel = app.buttons["Cancel"]
                // Files runs in a native view service; cold startup can outlast app idling.
                XCTAssertTrue(cancel.waitForExistence(timeout: 60))
                captureEvidence("288 importer \(entry.identifier) \(name)")
                cancel.tap()
                XCTAssertTrue(centerAdd.waitForExistence(timeout: 5))
                XCTAssertTrue(centerAdd.isHittable)
                XCTAssertTrue(toolbarAdd.isHittable)
                XCTAssertTrue(app.staticTexts["No flight plans yet"].exists)
                XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")).count, 0)
                XCTAssertFalse(app.alerts["Couldn’t add this plan"].exists)
            }
            captureEvidence("288 after cancel \(name)")
        }
    }

    @MainActor
    func testEmptyFlightPlansLoadingPreservesActionsAfterRefresh() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = launchFlightPlans(holdReviewRequest: true)
        XCTAssertTrue(app.activityIndicators.firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["empty-add-flight-plan"].exists)
        XCTAssertFalse(app.buttons["add-flight-plan"].isEnabled)
        XCTAssertTrue(app.staticTexts["No flight plans yet"].exists)
        captureEvidence("288 loading portrait")
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_REVIEW_REQUEST_HELD")
        app.launchForTesting()
        XCTAssertTrue(app.buttons["empty-add-flight-plan"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["empty-add-flight-plan"].isHittable)
        XCTAssertTrue(app.buttons["add-flight-plan"].isEnabled)
        XCTAssertFalse(app.activityIndicators.firstMatch.exists)
    }

    @MainActor
    func testPopulatedFlightPlansShowsRowHierarchyAndLoadedRevisionBadge() throws {
        let data = try oneLegPlanData()
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let project = try XCTUnwrap(object["project"] as? [String: Any])
        let title = try XCTUnwrap(project["title"] as? String)
        let id = try XCTUnwrap(project["id"] as? String)
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS"] = data.base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LOADED_PLAN"] = data.base64EncodedString()
        app.launchForTesting()

        let row = app.buttons["flight-plan-row-\(id.uppercased())"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.label.contains(title))
        XCTAssertTrue(row.label.contains("Loaded in Cockpit"))
        XCTAssertTrue(app.staticTexts["Most recently imported"].exists)
        XCTAssertTrue(app.buttons["add-flight-plan"].exists)
    }

    @MainActor
    func testAccessibilityTextKeepsPopulatedFlightPlanMeaningAndActionsReachable() throws {
        let data = try oneLegPlanData()
        let title = try projectTitle(in: data)
        let app = launchFlightPlans(
            seedData: [data],
            loadedPlanData: data,
            preferredContentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL"
        )

        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.label.contains(title))
        XCTAssertTrue(row.label.contains("Loaded in Cockpit"))
        XCTAssertTrue(app.buttons["add-flight-plan"].isHittable)
    }

    @MainActor
    func testCanonicalReviewPresentsFrequencyAndRouteDetailsAsSheets() throws {
        let data = try oneLegPlanData()
        let app = launchFlightPlans(seedData: [data], loadedPlanData: data)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()

        let frequency = app.buttons["flight-plan-frequency-disclosure"]
        XCTAssertTrue(frequency.waitForExistence(timeout: 5))
        frequency.tap()
        XCTAssertTrue(app.staticTexts["frequency-plan-title"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["close-frequency-plan"].isHittable)
        app.buttons["close-frequency-plan"].tap()

        let route = app.buttons["flight-plan-route-disclosure"]
        XCTAssertTrue(route.waitForExistence(timeout: 3))
        route.tap()
        XCTAssertTrue(app.staticTexts["Route details"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["close-route-details"].isHittable)
        app.buttons["close-route-details"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["flight-plan-inspection"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testSharedReviewActionsPortraitStatesAndTouchAreas() throws {
        XCUIDevice.shared.orientation = .portrait
        try verifySharedReviewActions(orientation: "portrait")
    }

    @MainActor
    func testSharedReviewActionsInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifySharedReviewActions(orientation: "landscape")
    }

    @MainActor
    private func verifySharedReviewActions(orientation: String) throws {
        let loaded = try realFlightPlanData(named: "llhz-llmz")
        let update = try changingRevision(in: loaded, by: 60)
        for state in ["saved", "loaded", "update", "disabled"] {
            let app = launchFlightPlans(
                seedData: [state == "update" ? update : loaded],
                loadedPlanData: state == "saved" ? nil : loaded,
                holdReviewRequest: state == "disabled"
            )
            let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            row.tap()
            let primary = app.buttons[state == "saved" ? "load-in-cockpit" : "return-to-cockpit"]
            XCTAssertTrue(primary.waitForExistence(timeout: 3))
            assertReviewNavigationAlignment(in: app)
            let fit = app.buttons.matching(NSPredicate(format: "label == 'Fit route'")).firstMatch
            XCTAssertGreaterThanOrEqual(fit.frame.width, 44)
            XCTAssertGreaterThanOrEqual(fit.frame.height, 44)
            captureEvidence("286 \(state) initial \(orientation)")
            if state == "loaded" {
                app.buttons["BackButton"].tap()
                XCTAssertTrue(row.waitForExistence(timeout: 3))
                row.tap()
                XCTAssertTrue(primary.waitForExistence(timeout: 3))
                assertReviewNavigationAlignment(in: app)
                captureEvidence("286 Back reopen \(orientation)")
                selectReviewSection("Charts", in: app)
                selectReviewSection("Flight Plans", in: app)
                XCTAssertTrue(primary.waitForExistence(timeout: 3))
                assertReviewNavigationAlignment(in: app)
                captureEvidence("286 tab return \(orientation)")
                if UIDevice.current.userInterfaceIdiom == .pad, orientation == "portrait" {
                    XCUIDevice.shared.orientation = .landscapeLeft
                    assertReviewNavigationAlignment(in: app)
                    captureEvidence("286 rotated landscape")
                    XCUIDevice.shared.orientation = .portrait
                    assertReviewNavigationAlignment(in: app)
                    captureEvidence("286 rotated portrait")
                }
            }
            let route = app.buttons["flight-plan-route-disclosure"]
            revealReviewAction(route, in: app)
            XCTAssertGreaterThanOrEqual(route.frame.width, 44)
            XCTAssertGreaterThanOrEqual(route.frame.height, 44)
            let frequency = app.buttons["flight-plan-frequency-disclosure"]
            revealReviewAction(frequency, in: app)
            XCTAssertGreaterThanOrEqual(frequency.frame.width, 44)
            XCTAssertGreaterThanOrEqual(frequency.frame.height, 44)
            revealReviewAction(primary, in: app)
            XCTAssertGreaterThanOrEqual(primary.frame.height, 44)
            XCTAssertGreaterThanOrEqual(primary.frame.width, 44)
            XCTAssertEqual(primary.isEnabled, state != "disabled")
            if state == "disabled" {
                primary.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                XCTAssertTrue(primary.exists, "Disabled Continue must retain review")
                XCTAssertFalse(app.buttons["start-leg"].exists)
            }
            if state == "update" {
                let secondary = app.buttons["load-updated-plan"]
                revealReviewAction(secondary, in: app)
                XCTAssertGreaterThanOrEqual(secondary.frame.height, 44)
                XCTAssertEqual(secondary.frame.width, primary.frame.width, accuracy: 1)
            }
            if state != "saved" {
                let restart = app.buttons["restart-flight"]
                revealReviewAction(restart, in: app)
                XCTAssertGreaterThanOrEqual(restart.frame.height, 44)
                XCTAssertGreaterThanOrEqual(restart.frame.width, 44)
                XCTAssertEqual(restart.isEnabled, state != "disabled")
                if state == "disabled" {
                    restart.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                    XCTAssertFalse(app.alerts["Restart this Flight?"].exists)
                    XCTAssertTrue(primary.exists)
                }
                XCTAssertTrue(app.staticTexts["Flight Actions"].exists)
                XCTAssertTrue(app.staticTexts["Creates a new ready Flight from this Flight Plan. Existing progress or edits require confirmation."].exists)
            }
            let remove = app.buttons["remove-flight-plan"]
            revealReviewAction(remove, in: app)
            XCTAssertEqual(remove.isEnabled, state != "disabled")
            XCTAssertGreaterThanOrEqual(remove.frame.width, 44)
            XCTAssertGreaterThanOrEqual(remove.frame.height, 44)
            let finalHelper = app.staticTexts["Removes only the saved library copy."]
            revealReviewAction(finalHelper, in: app)
            XCTAssertTrue(finalHelper.isHittable)
            assertReviewNavigationAlignment(in: app)
            let geometry = ["state": state, "viewport": scrollFrame(in: app).debugDescription,
                            "primary": primary.frame.debugDescription, "removal": remove.frame.debugDescription]
            let attachment = XCTAttachment(string: geometry.description + "\n" + app.debugDescription)
            attachment.name = "286 \(state) geometry \(orientation)"
            attachment.lifetime = .keepAlways
            add(attachment)
            captureEvidence("286 \(state) scrolled \(orientation)")
            if state == "saved" {
                remove.tap()
                let alert = app.alerts["Remove saved plan?"]
                XCTAssertTrue(alert.waitForExistence(timeout: 3))
                alert.buttons["Cancel"].tap()
                revealReviewAction(primary, in: app)
                primary.tap()
                XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
            }
            app.terminate()
        }
    }

    @MainActor
    private func revealReviewAction(_ action: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews.containing(.button, identifier: "remove-flight-plan").firstMatch
        for _ in 0..<8 {
            if action.exists, action.isHittable,
               scroll.frame.intersection(scrollFrame(in: app)).insetBy(dx: 0, dy: 4).contains(action.frame) { return }
            let above = action.exists && action.frame.midY < scroll.frame.midY
            let start = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: above ? 0.25 : 0.8))
            let end = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: above ? 0.8 : 0.25))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTFail("Review action not fully reachable: \(action.identifier)")
    }

    @MainActor
    private func scrollFrame(in app: XCUIApplication) -> CGRect {
        var viewport = app.windows.firstMatch.frame
        if UIDevice.current.userInterfaceIdiom == .phone {
            let bar = app.tabBars.firstMatch
            XCTAssertTrue(bar.exists, "Native floating tab bar is required for occlusion checks")
            if bar.exists {
                viewport.size.height = min(viewport.maxY, bar.frame.minY) - viewport.minY
            }
        }
        return viewport
    }

    @MainActor
    private func assertReviewNavigationAlignment(in app: XCUIApplication) {
        let back = app.buttons["BackButton"]
        XCTAssertTrue(back.waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(back.frame.width, 44)
        XCTAssertGreaterThanOrEqual(back.frame.height, 44)
        if UIDevice.current.userInterfaceIdiom == .pad {
            let tabs = app.buttons.matching(identifier: "folder").firstMatch
            if tabs.exists {
                XCTAssertEqual(back.frame.midY, tabs.frame.midY, accuracy: 2,
                               "Back must share the native top-tab band")
            } else {
                // Expanded sidebars use cells, not tab buttons. Their native
                // navigation placement is governed by the navigation bar.
                XCTAssertTrue(app.cells["folder"].exists)
                let contentBar = app.navigationBars.containing(.button, identifier: "BackButton").firstMatch
                XCTAssertTrue(contentBar.exists)
                XCTAssertTrue(contentBar.frame.contains(back.frame))
            }
        } else {
            let title = app.navigationBars.firstMatch.staticTexts.firstMatch
            XCTAssertTrue(title.exists)
            XCTAssertEqual(back.frame.midY, title.frame.midY, accuracy: 2,
                           "Back must share the phone inline-title row")
        }
    }

    @MainActor
    private func selectReviewSection(_ title: String, in app: XCUIApplication) {
        let sidebarIdentifier = title == "Flight Plans" ? "folder" : "document"
        let cell = app.cells[sidebarIdentifier]
        if cell.exists {
            cell.tap()
        } else {
            tab(named: title, in: app).tap()
        }
    }

    @MainActor
    func testListInspectionLoadCreatesReadyFlightInCockpit() throws {
        let data = try oneLegPlanData()
        let title = try projectTitle(in: data)
        let app = launchFlightPlans(seedData: [data])
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))

        row.tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 2))
        let load = app.buttons["load-in-cockpit"]
        XCTAssertTrue(load.exists)

        load.tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["cockpit-time"].label.contains("Running"))
    }

    @MainActor
    func testReturnToCockpitAndBackRetainsInspection() throws {
        let data = try oneLegPlanData()
        let title = try projectTitle(in: data)
        let app = launchFlightPlans(seedData: [data], loadedPlanData: data)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()

        let returnButton = app.buttons["return-to-cockpit"]
        XCTAssertTrue(returnButton.waitForExistence(timeout: 2))
        XCTAssertEqual(returnButton.label, "Continue to Cockpit")
        XCTAssertTrue(app.staticTexts["Keeps the current Flight and returns to the cockpit without changing timing or progress."].exists)
        XCTAssertTrue(app.staticTexts["Flight Actions"].exists)
        XCTAssertEqual(app.buttons["restart-flight"].label, "Restart Flight…")
        XCTAssertTrue(app.staticTexts["Creates a new ready Flight from this Flight Plan. Existing progress or edits require confirmation."].exists)
        returnButton.tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))

        tab(named: "Flight Plans", in: app).tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["return-to-cockpit"].exists)
    }

    @MainActor
    func testRestartKeepsLoadedSnapshotAndLoadUpdatedPlanAdoptsSavedRevision() throws {
        let loaded = try oneLegPlanData()
        let savedUpdate = try changingRevision(in: loaded, by: 60)
        let app = launchFlightPlans(seedData: [savedUpdate], loadedPlanData: loaded)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()

        XCTAssertTrue(app.buttons["load-updated-plan"].waitForExistence(timeout: 2))
        XCTAssertEqual(app.buttons["return-to-cockpit"].label, "Continue to Cockpit")
        XCTAssertTrue(app.staticTexts["Flight Actions"].exists)
        XCTAssertEqual(app.buttons["restart-flight"].label, "Restart Flight…")
        app.buttons["restart-flight"].tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))

        tab(named: "Flight Plans", in: app).tap()
        XCTAssertTrue(app.buttons["load-updated-plan"].waitForExistence(timeout: 2))
        app.buttons["load-updated-plan"].tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))

        tab(named: "Flight Plans", in: app).tap()
        XCTAssertTrue(app.buttons["restart-flight"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["load-updated-plan"].exists)
    }

    @MainActor
    func testProtectedLoadCancellationAndConfirmationPreserveThenReplaceFlight() throws {
        let loaded = try oneLegPlanData()
        let anotherPlan = try changingIdentity(in: loaded)
        let app = launchFlightPlans(
            seedData: [anotherPlan],
            loadedPlanData: loaded,
            protectLoadedFlight: true
        )
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        app.buttons["load-in-cockpit"].tap()

        let confirmation = app.alerts["End current Flight?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["load-in-cockpit"].waitForExistence(timeout: 2))

        app.buttons["load-in-cockpit"].tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["End & Load"].tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["cockpit-time"].label.contains("Running"))
    }

    @MainActor
    func testProtectedRestartRequiresConfirmationAndCancellationPreservesInspection() throws {
        let data = try oneLegPlanData()
        let app = launchFlightPlans(
            seedData: [data],
            loadedPlanData: data,
            protectLoadedFlight: true
        )
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        app.buttons["restart-flight"].tap()

        let confirmation = app.alerts["Restart this Flight?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["restart-flight"].waitForExistence(timeout: 2))

        app.buttons["restart-flight"].tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Restart"].tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["cockpit-time"].label.contains("Running"))
    }

    @MainActor
    func testProtectedUpdatedPlanRequiresConfirmation() throws {
        let loaded = try oneLegPlanData()
        let savedUpdate = try changingRevision(in: loaded, by: 60)
        let app = launchFlightPlans(
            seedData: [savedUpdate],
            loadedPlanData: loaded,
            protectLoadedFlight: true
        )
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        app.buttons["load-updated-plan"].tap()

        let confirmation = app.alerts["End current Flight?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["load-updated-plan"].waitForExistence(timeout: 2))

        app.buttons["load-updated-plan"].tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["End & Load"].tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testFailedLoadPreservesOriginalFlightAndInspection() throws {
        let loaded = try oneLegPlanData()
        let anotherPlan = try changingIdentity(in: loaded)
        let app = launchFlightPlans(
            seedData: [anotherPlan],
            loadedPlanData: loaded,
            failFlightChange: true
        )
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        app.buttons["load-in-cockpit"].tap()

        let error = app.alerts["Couldn’t load this Flight Plan"]
        XCTAssertTrue(error.waitForExistence(timeout: 3))
        error.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["load-in-cockpit"].waitForExistence(timeout: 2))

        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testRemovalCancellationAndSuccess() throws {
        let data = try oneLegPlanData()
        let app = launchFlightPlans(seedData: [data])
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()

        let remove = app.buttons["remove-flight-plan"]
        XCTAssertTrue(remove.waitForExistence(timeout: 2))
        remove.tap()
        let confirmation = app.alerts["Remove saved plan?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 2))
        confirmation.buttons["Cancel"].tap()
        let removeAfterCancellation = app.buttons["remove-flight-plan"]
        XCTAssertTrue(removeAfterCancellation.waitForExistence(timeout: 5))

        removeAfterCancellation.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 2))
        confirmation.buttons["Remove"].tap()
        XCTAssertTrue(app.staticTexts["No flight plans yet"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch.exists)
    }

    @MainActor
    func testLoadedPlanRemovalPreservesCockpitInspectionAndRestart() throws {
        let data = try oneLegPlanData()
        let app = launchFlightPlans(seedData: [data], loadedPlanData: data)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        app.buttons["remove-flight-plan"].tap()

        let confirmation = app.alerts["Remove from Flight Plans?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 2))
        XCTAssertTrue(confirmation.staticTexts[
            "Only the library copy will be removed. The current Flight remains usable until replacement or app closure."
        ].exists)
        confirmation.buttons["Remove"].tap()
        XCTAssertTrue(app.staticTexts["No flight plans yet"].waitForExistence(timeout: 5))

        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
        tab(named: "Flight Plans", in: app).tap()
        XCTAssertTrue(app.staticTexts["No flight plans yet"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testRemovalFailurePreservesRecordAndInspection() throws {
        let data = try oneLegPlanData()
        let app = launchFlightPlans(seedData: [data], removalFailure: true)
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        app.buttons["remove-flight-plan"].tap()
        let confirmation = app.alerts["Remove saved plan?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Remove"].tap()

        let failure = app.alerts["Couldn’t remove plan"]
        XCTAssertTrue(failure.waitForExistence(timeout: 3))
        XCTAssertTrue(failure.staticTexts[
            "The Flight Plan remains saved. This inspection and the current Flight are unchanged."
        ].exists)
        failure.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["remove-flight-plan"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testAddPickerCancellationPreservesEmptyLibrary() throws {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchForTesting()
        let add = app.buttons["add-flight-plan"]
        XCTAssertTrue(add.waitForExistence(timeout: 3))
        add.tap()

        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(app.staticTexts["No flight plans yet"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Couldn’t add this plan"].exists)
    }

    @MainActor
    func testNewAndSameRevisionImportOutcomes() throws {
        let data = try oneLegPlanData()
        let title = try projectTitle(in: data)
        var app = launchFlightPlans(importData: data)
        XCTAssertTrue(app.alerts["Flight Plan added"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.alerts["Flight Plan added"].staticTexts[title].exists || app.alerts["Flight Plan added"].exists)
        app.alerts["Flight Plan added"].buttons["Done"].tap()
        XCTAssertEqual(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'" )).count,
            1
        )

        app.terminate()
        app = launchFlightPlans(seedData: [data], importData: data)
        XCTAssertTrue(app.alerts["Already imported"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'" )).count, 1)
    }

    @MainActor
    func testNewerReplacementConfirmsAndDoesNotDuplicate() throws {
        let original = try oneLegPlanData()
        let newer = try changingRevision(in: original, by: 60)
        let app = launchFlightPlans(seedData: [original], importData: newer)
        let confirmation = app.alerts["Replace saved plan?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 10))
        confirmation.buttons["Replace"].tap()
        XCTAssertTrue(app.alerts["Flight Plan added"].waitForExistence(timeout: 5))
        app.alerts["Flight Plan added"].buttons["Done"].tap()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'" )).count, 1)
    }

    @MainActor
    func testOlderReplacementWarnsAndCancellationPreservesSavedCopy() throws {
        let original = try oneLegPlanData()
        let older = try changingRevision(in: original, by: -60)
        let app = launchFlightPlans(seedData: [original], importData: older)
        let confirmation = app.alerts["Replace with older revision?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Cancel"].tap()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-'" )).count, 1)
        XCTAssertFalse(app.alerts["Flight Plan added"].exists)
    }

    @MainActor
    func testInvalidInputAndPersistenceFailureShowNoFalseSuccess() throws {
        var app = launchFlightPlans(importData: Data("invalid".utf8))
        XCTAssertTrue(app.alerts["Couldn’t add this plan"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["No flight plans yet"].exists)

        app.terminate()
        app = launchFlightPlans(importData: try oneLegPlanData(), storageFailure: true)
        XCTAssertTrue(app.alerts["Plan wasn’t saved"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["No flight plans yet"].exists)
    }

    @MainActor
    func testEditorV10ImportReopensForSeparateInspectionAndLoad() throws {
        XCUIDevice.shared.orientation = .portrait
        try verifyEditorV10ImportReopens(screenshotOrientation: "portrait")
    }

    @MainActor
    func testEditorV10ImportReopensInIPadLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Requires iPad landscape")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyEditorV10ImportReopens(screenshotOrientation: "landscape")
    }

    @MainActor
    private func verifyEditorV10ImportReopens(screenshotOrientation: String) throws {
        let fixture = try fixtureData(named: "editor-v10", directory: "V10")
        var projectFile = try XCTUnwrap(JSONSerialization.jsonObject(with: fixture) as? [String: Any])
        var workspace = try XCTUnwrap(projectFile["workspace"] as? [String: Any])
        workspace["selectedMapId"] = "issue-295-unknown-map"
        projectFile["workspace"] = workspace
        let data = try JSONSerialization.data(withJSONObject: projectFile)
        let title = try projectTitle(in: data)
        let previous = try changingIdentity(in: oneLegPlanData())
        let app = launchFlightPlans(
            seedData: [previous], importData: data, loadedPlanData: previous,
            offline: true, positionCheckFixture: "unavailable"
        )

        let added = app.alerts["Flight Plan added"]
        XCTAssertTrue(added.waitForExistence(timeout: 5))
        captureEvidence("295 saved \(screenshotOrientation)")
        added.buttons["Done"].tap()

        let previousRow = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Alternate Flight Plan")).firstMatch
        let importedRow = app.buttons["flight-plan-row-00000000-0000-4000-8000-000000000295"]
        XCTAssertTrue(importedRow.waitForExistence(timeout: 5))
        XCTAssertTrue(importedRow.label.contains(title))
        XCTAssertFalse(importedRow.label.contains("Loaded in Cockpit"))
        XCTAssertTrue(previousRow.label.contains("Loaded in Cockpit"))

        app.terminate()
        // Reuse the on-disk library without supplying the original source or any seeds.
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS")
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_IMPORT_PLAN")
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_LOADED_PLAN")
        app.launchForTesting()

        XCTAssertTrue(importedRow.waitForExistence(timeout: 5))
        captureEvidence("295 reopened library \(screenshotOrientation)")
        importedRow.tap()
        let load = app.buttons["load-in-cockpit"]
        XCTAssertTrue(load.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["start-leg"].exists)
        captureEvidence("295 inspection \(screenshotOrientation)")
        load.tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["cockpit-time"].label.contains("Running"))
        captureEvidence("295 explicit load \(screenshotOrientation)")
    }

    @MainActor
    func testEditorV10ImportOutcomesKeepExistingFlightAndLibrary() throws {
        XCUIDevice.shared.orientation = .portrait
        let source = try fixtureData(named: "editor-v10", directory: "V10")
        let title = try projectTitle(in: source)
        let app = launchFlightPlans(
            seedData: [source], importData: source, loadedPlanData: source,
            positionCheckFixture: "unavailable"
        )
        let alreadyImported = app.alerts["Already imported"]
        XCTAssertTrue(alreadyImported.waitForExistence(timeout: 5))
        captureEvidence("295 same revision portrait")
        alreadyImported.buttons["Done"].tap()

        let savedRow = app.buttons["flight-plan-row-00000000-0000-4000-8000-000000000295"]
        XCTAssertTrue(savedRow.label.contains("Loaded in Cockpit"))
        if UIDevice.current.userInterfaceIdiom == .pad {
            app.buttons["add-flight-plan"].tap()
            let pickerCancel = app.buttons["Cancel"]
            XCTAssertTrue(pickerCancel.waitForExistence(timeout: 5))
            captureEvidence("295 picker portrait")
            pickerCancel.tap()
            XCTAssertTrue(savedRow.label.contains("Loaded in Cockpit"))
            XCTAssertFalse(app.alerts.firstMatch.exists)
        }

        // All subsequent launches use the saved revision already in the library.
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS")
        let older = try changingRevision(in: source, by: -60)
        app.terminate()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_IMPORT_PLAN"] = older.base64EncodedString()
        app.launchForTesting()
        let olderConfirmation = app.alerts["Replace with older revision?"]
        XCTAssertTrue(olderConfirmation.waitForExistence(timeout: 5))
        captureEvidence("295 older revision portrait")
        olderConfirmation.buttons["Cancel"].tap()
        XCTAssertTrue(savedRow.label.contains("Loaded in Cockpit"))

        let newer = try changingRevision(in: source, by: 60)
        app.terminate()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_IMPORT_PLAN"] = newer.base64EncodedString()
        app.launchForTesting()
        let newerConfirmation = app.alerts["Replace saved plan?"]
        XCTAssertTrue(newerConfirmation.waitForExistence(timeout: 5))
        captureEvidence("295 newer revision portrait")
        newerConfirmation.buttons["Replace"].tap()
        let added = app.alerts["Flight Plan added"]
        XCTAssertTrue(added.waitForExistence(timeout: 5))
        added.buttons["Done"].tap()
        XCTAssertTrue(savedRow.label.contains(title))
        XCTAssertFalse(savedRow.label.contains("Loaded in Cockpit"))

        // The library now holds the newer revision, while the Flight retains its original revision.
        savedRow.tap()
        XCTAssertTrue(app.buttons["return-to-cockpit"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["load-updated-plan"].exists)

        var invalid = try XCTUnwrap(JSONSerialization.jsonObject(with: source) as? [String: Any])
        var workspace = try XCTUnwrap(invalid["workspace"] as? [String: Any])
        workspace["selectedMapId"] = ""
        invalid["workspace"] = workspace
        app.terminate()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_IMPORT_PLAN"] =
            try JSONSerialization.data(withJSONObject: invalid).base64EncodedString()
        app.launchForTesting()
        let rejected = app.alerts["Couldn’t add this plan"]
        XCTAssertTrue(rejected.waitForExistence(timeout: 5))
        captureEvidence("295 invalid file portrait")
        rejected.buttons["Done"].tap()
        XCTAssertTrue(savedRow.exists)

        app.terminate()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_IMPORT_PLAN"] = older.base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_STORAGE_FAILURE"] = "1"
        app.launchForTesting()
        XCTAssertTrue(olderConfirmation.waitForExistence(timeout: 5))
        olderConfirmation.buttons["Replace"].tap()
        let saveFailed = app.alerts["Plan wasn’t saved"]
        XCTAssertTrue(saveFailed.waitForExistence(timeout: 5))
        captureEvidence("295 save failed portrait")
        saveFailed.buttons["Done"].tap()
        savedRow.tap()
        XCTAssertTrue(app.buttons["return-to-cockpit"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["load-updated-plan"].exists)
    }

    @MainActor
    func testActionOnlyRecordingStatusAndEndConfirmation() throws {
        let plan = try oneLegPlanData()
        let app = launchCockpit(planData: plan, fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS": plan.base64EncodedString()])

        app.buttons["start-leg"].tap()
        let closeChecklist = app.buttons["leg-start-checklist-close"]
        XCTAssertTrue(closeChecklist.waitForExistence(timeout: 3))
        closeChecklist.tap()
        XCTAssertTrue(app.buttons["leg-start-checklist-chip"].waitForExistence(timeout: 3))

        let recordingStatus = app.buttons["recording-status"]
        XCTAssertTrue(recordingStatus.waitForExistence(timeout: 5))
        XCTAssertEqual(recordingStatus.label, "Recording · No GPS")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'latitude' OR label CONTAINS[c] 'longitude'")).firstMatch.exists)
        XCTAssertFalse(app.staticTexts["Navigation actions are recorded without coordinates or a GPS track."].exists)
        XCTAssertFalse(app.buttons["end-recording"].exists)

        recordingStatus.tap()
        XCTAssertTrue(app.staticTexts["Navigation actions are recorded without coordinates or a GPS track."].waitForExistence(timeout: 3))
        let endRecording = app.buttons["end-recording"]
        XCTAssertTrue(endRecording.waitForExistence(timeout: 3))
        endRecording.tap()
        let confirmation = app.alerts["End Recording?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Keep Recording"].tap()
        XCTAssertTrue(recordingStatus.exists)
        XCTAssertEqual(recordingStatus.label, "Recording · No GPS")

        app.buttons["waypoint-identified"].tap()
        app.buttons["waypoint-reached"].tap()
        let navigationComplete = app.buttons["navigation-complete"]
        XCTAssertTrue(navigationComplete.waitForExistence(timeout: 3))
        navigationComplete.tap()
        XCTAssertEqual(recordingStatus.label, "Navigation Complete · Recording Continues")
        captureEvidence("Issue 268 navigation complete recording continues")

        recordingStatus.tap()
        captureEvidence("Issue 268 navigation complete disclosure")
        XCTAssertTrue(endRecording.waitForExistence(timeout: 3))
        endRecording.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["End Recording"].tap()
        let closedStatus = app.buttons["recording-status"]
        XCTAssertTrue(closedStatus.waitForExistence(timeout: 5))
        XCTAssertEqual(closedStatus.label, "Recording ended · Complete")
        XCTAssertFalse(endRecording.exists)

        app.buttons["navigation-map-layers"].firstMatch.tap()
        app.buttons["close-navigation-map"].tap()
        openLoadedFlightPlan(in: app)
        XCTAssertTrue(app.descendants(matching: .any)["flight-plan-inspection"].waitForExistence(timeout: 3))
        app.buttons["restart-flight"].tap()
        let restartConfirmation = app.alerts["Restart this Flight?"]
        XCTAssertTrue(restartConfirmation.waitForExistence(timeout: 3))
        restartConfirmation.buttons["Restart"].tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["recording-status"].label, "Prepared · Sensing")
        app.buttons["start-leg"].tap()
        XCTAssertEqual(app.buttons["recording-status"].label, "Recording · No GPS")
    }

    @MainActor
    func testPreparedGapAndResumedRecordingStatesHidePosition() throws {
        let plan = try oneLegPlanData()
        var app = launchCockpit(planData: plan)
        XCTAssertEqual(app.buttons["recording-status"].label, "Prepared · Sensing")

        for expected in [(fixture: "recording", label: "Recording"),
                         (fixture: "partial", label: "Partial Recording"),
                         (fixture: "gps-gap", label: "Recording · GPS Gap"),
                         (fixture: "gps-resumed", label: "Recording · GPS Resumed")] {
            app.terminate()
            app = launchCockpit(planData: plan, recordingStatus: expected.fixture)
            let status = app.buttons["recording-status"]
            XCTAssertTrue(status.waitForExistence(timeout: 3))
            XCTAssertEqual(status.label, expected.label)
            XCTAssertFalse(app.staticTexts.matching(NSPredicate(
                format: "label CONTAINS[c] 'latitude' OR label CONTAINS[c] 'longitude'"
            )).firstMatch.exists)
            if expected.fixture == "partial" {
                status.tap()
                XCTAssertTrue(app.staticTexts[
                    "Recording began after airborne movement was detected. Earlier track history is unavailable."
                ].waitForExistence(timeout: 2))
            }
        }
    }

    @MainActor
    func testRecordingPersistenceFailureLeavesLegReady() throws {
        let app = launchCockpit(
            planData: try oneLegPlanData(),
            recordingFailure: true
        )

        app.buttons["start-leg"].tap()
        let alert = app.alerts["Couldn’t Start Leg"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts["The recording couldn’t be saved. The leg remains ready."].exists)
        alert.buttons["OK"].tap()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
        let readyStatus = app.buttons["recording-status"]
        XCTAssertTrue(readyStatus.exists)
        XCTAssertEqual(readyStatus.label, "Prepared · Sensing")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label == 'Recording · No GPS'")).firstMatch.exists)
    }

    @MainActor
    func testRecordingDegradationWarnsWithoutBlockingOperationalActions() throws {
        let app = launchCockpit(
            planData: try oneLegPlanData(),
            recordingDegradation: true
        )

        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let status = app.buttons["recording-status"]
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        XCTAssertEqual(status.label, "Recording May Be Incomplete")
        XCTAssertTrue(app.buttons["waypoint-identified"].isEnabled)
        XCTAssertFalse(app.buttons["reached-now"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["position-check-control"].isEnabled)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(
            format: "label CONTAINS[c] 'latitude' OR label CONTAINS[c] 'longitude'"
        )).firstMatch.exists)

        status.tap()
        XCTAssertTrue(app.staticTexts[
            "Some track data could not be saved. Navigation actions remain available."
        ].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["end-recording"].exists)
    }

    @MainActor
    func testLowStorageStatusRemainsVisibleAndOpensAccessibleDetails() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), recordingStatus: "low-storage")
        let status = app.buttons["recording-status"]

        XCTAssertTrue(status.waitForExistence(timeout: 5))
        XCTAssertEqual(status.label, "Recording · Low Storage")
        status.tap()
        XCTAssertTrue(app.staticTexts[
            "New GPS track samples are paused. Saved evidence is preserved and navigation actions continue to be recorded when possible."
        ].waitForExistence(timeout: 3))
    }

    @MainActor
    func testTabRoundTripAndRotationPreserveActiveFlight() throws {
        let app = launchCockpit(planData: try oneLegPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let timer = app.descendants(matching: .any)["cockpit-time"]
        XCTAssertTrue(timer.waitForExistence(timeout: 2))
        XCTAssertTrue(timer.label.contains("Elapsed from leg start"))

        let flightPlansTab = tab(named: "Flight Plans", in: app)
        flightPlansTab.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["No flight plans yet"].waitForExistence(timeout: 2))
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(app.staticTexts["No flight plans yet"].waitForExistence(timeout: 2))
            XCUIDevice.shared.orientation = .portrait
        }

        let cockpitTab = tab(named: "Cockpit", in: app)
        XCTAssertTrue(cockpitTab.waitForExistence(timeout: 2))
        cockpitTab.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(timer.waitForExistence(timeout: 2))
        XCTAssertTrue(timer.label.contains("Elapsed from leg start"))
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)
        XCTAssertFalse(app.buttons["reached-now"].exists)

    }

    @MainActor
    func testImportedWindPlanLaunchesCockpitWithNoWindValuesAndNoModeSelector() throws {
        let sourceFile = URL(fileURLWithPath: #filePath)
        let repository = sourceFile.deletingLastPathComponent().deletingLastPathComponent()
        let fixture = repository.appending(path: "NavigationFlightTests/Fixtures/FPLNav/V7/Editor/editor-wind.fplnav")
        let data = try Data(contentsOf: fixture)
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] = data.base64EncodedString()
        app.launchForTesting()

        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["calculation-mode"].exists)
        XCTAssertFalse(app.buttons["Wind"].exists)
        let cockpitHeading = app.descendants(matching: .any)["cockpit-heading"]
        XCTAssertTrue(cockpitHeading.waitForExistence(timeout: 2))
        XCTAssertTrue(cockpitHeading.label.contains("035°"))
        XCTAssertFalse(cockpitHeading.label.contains("° M"))
        let readyTimer = app.descendants(matching: .any)["cockpit-time"]
        XCTAssertTrue(readyTimer.exists)
        XCTAssertTrue(readyTimer.label.contains("00:00"))
        XCTAssertFalse(app.buttons["choose-starting-leg"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["cockpit-eta"].label.contains("09:56"))
        let compactFrequencies = app.buttons["compact-frequencies"]
        if compactFrequencies.exists {
            compactFrequencies.tap()
            let groupedVOR = app.descendants(matching: .any).matching(
                NSPredicate(format: "label CONTAINS 'BGN' AND label CONTAINS 'VOR/DME' AND label CONTAINS 'megahertz'")
            )
            XCTAssertGreaterThanOrEqual(groupedVOR.count, 1)
        } else {
            XCTAssertTrue(app.descendants(matching: .any)["planned-frequencies"].exists)
        }
        XCTAssertTrue(app.descendants(matching: .any)["cockpit-altitude"].label.contains("3,000"))
        let map = app.descendants(matching: .any)["aviation-map"]
        XCTAssertTrue(map.exists)
        map.swipeLeft()
        let startLeg = app.buttons["start-leg"]
        XCTAssertTrue(startLeg.isEnabled)
        XCTAssertFalse(app.buttons["waypoint-identified"].exists)
        XCTAssertFalse(app.buttons["reached-now"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["leg-start-checklist"].exists)
        startLeg.tap()

        let waypointIdentified = app.buttons["waypoint-identified"]
        XCTAssertTrue(waypointIdentified.waitForExistence(timeout: 2))
        XCTAssertTrue(waypointIdentified.isEnabled)
        XCTAssertFalse(app.buttons["reached-now"].exists)
        let activeTimer = app.descendants(matching: .any)["cockpit-time"]
        XCTAssertTrue(activeTimer.exists)
        XCTAssertTrue(app.descendants(matching: .any)["cockpit-eta"].label.contains("09:56"))
        XCTAssertTrue(app.descendants(matching: .any)["planned-frequencies"].exists)
        XCTAssertTrue(cockpitHeading.label.contains("035°"))
        map.swipeRight()

        let checklist = app.descendants(matching: .any)["leg-start-checklist"]
        XCTAssertTrue(checklist.waitForExistence(timeout: 2))
        app.buttons["leg-start-checklist-noted"].tap()
        XCTAssertTrue(app.buttons["leg-start-checklist-chip"].waitForExistence(timeout: 2))
        XCTAssertFalse(checklist.exists)

        waypointIdentified.tap()
        let waypointReached = app.buttons["waypoint-reached"]
        XCTAssertTrue(waypointReached.waitForExistence(timeout: 2))
        waypointReached.tap()
        XCTAssertTrue(app.descendants(matching: .any)["navigation-complete"].waitForExistence(timeout: 2))

        if UIDevice.current.userInterfaceIdiom == .pad {
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(cockpitHeading.waitForExistence(timeout: 2))
            XCTAssertTrue(app.descendants(matching: .any)["navigation-complete"].exists)
            XCUIDevice.shared.orientation = .portrait
        }
        XCTAssertTrue(app.descendants(matching: .any)["navigation-complete"].waitForExistence(timeout: 2))
    }

    @MainActor
    func testCockpitOperationalCuesExposeSemanticFrequencyAndAltitudeValues() throws {
        let app = launchCockpit(planData: try oneLegPlanData())

        let currentFrequency = app.descendants(matching: .any)["planned-now"]
        let nextFrequency = app.descendants(matching: .any)["planned-next"]
        XCTAssertTrue(currentFrequency.waitForExistence(timeout: 3))
        XCTAssertTrue(nextFrequency.waitForExistence(timeout: 3))
        XCTAssertEqual(currentFrequency.label, "Planned now, SYN, 113.50 megahertz")
        XCTAssertEqual(nextFrequency.label, "Planned next, Synthetic service, 120.50 megahertz")

        let altitude = app.descendants(matching: .any)["cockpit-altitude"]
        XCTAssertTrue(altitude.waitForExistence(timeout: 3))
        XCTAssertTrue((altitude.value as? String)?.contains("Target altitude") == true)
        XCTAssertTrue((altitude.value as? String)?.contains("next target") == true)
    }

    @MainActor
    func testCockpitOperationalCuesRemainAvailableWithLargerText() throws {
        let app = launchCockpit(
            planData: try oneLegPlanData(),
            preferredContentSizeCategory: "UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge"
        )

        let altitude = app.descendants(matching: .any)["cockpit-altitude"]
        XCTAssertTrue(altitude.waitForExistence(timeout: 3))
        XCTAssertTrue((altitude.value as? String)?.contains("Target altitude") == true)
        XCTAssertTrue(app.descendants(matching: .any)["planned-frequencies"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testDriftLineVisibilityPersistsAcrossPlanInspection() throws {
        let plan = try oneLegPlanData()
        let app = launchCockpit(planData: plan, fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS": plan.base64EncodedString()])
        app.buttons["navigation-map-layers"].firstMatch.tap()
        let toggle = app.switches["map-tools-toggle-drift-lines"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        XCTAssertEqual(toggle.value as? String, "1")

        tapDriftSwitch(toggle)
        XCTAssertEqual(toggle.value as? String, "0")
        app.buttons["close-navigation-map"].tap()
        openLoadedFlightPlan(in: app)
        XCTAssertTrue(app.buttons["return-to-cockpit"].waitForExistence(timeout: 5))
        app.buttons["return-to-cockpit"].tap()

        app.buttons["navigation-map-layers"].firstMatch.tap()
        XCTAssertTrue(toggle.waitForExistence(timeout: 2))
        XCTAssertEqual(toggle.value as? String, "0")
    }

    @MainActor
    func testPilotCanCommitAndReopenMagneticHeading() throws {
        let sourceFile = URL(fileURLWithPath: #filePath)
        let repository = sourceFile.deletingLastPathComponent().deletingLastPathComponent()
        let fixture = repository.appending(path: "NavigationFlightTests/Fixtures/FPLNav/V7/Editor/editor-wind.fplnav")
        let app = launchCockpit(planData: try Data(contentsOf: fixture))

        app.buttons["start-leg"].tap()
        let checklistNoted = app.buttons["leg-start-checklist-noted"]
        XCTAssertTrue(checklistNoted.waitForExistence(timeout: 2))
        checklistNoted.tap()
        let heading = app.buttons["cockpit-heading"]
        XCTAssertTrue(heading.waitForExistence(timeout: 2))
        XCTAssertTrue(heading.label.contains("Operational heading"))
        XCTAssertTrue(heading.label.contains("035°"))
        heading.tap()

        let headingEditor = app.descendants(matching: .any)
        XCTAssertTrue(headingEditor.matching(NSPredicate(format: "label == 'Revise heading'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(headingEditor.matching(NSPredicate(format: "label == 'Pilot-authored · magnetic'")).firstMatch.exists)
        XCTAssertTrue(headingEditor.matching(NSPredicate(format: "label == 'Imported baseline'")).firstMatch.exists)
        let headingDraft = app.descendants(matching: .any)["heading-draft"].firstMatch
        XCTAssertEqual(headingDraft.value as? String, "035 degrees")
        selectMagneticHeading(55, control: headingDraft)
        captureEvidence("imp04-heading-draft")
        app.buttons["cancel-heading"].tap()
        XCTAssertTrue(heading.label.contains("035°"))
        heading.tap()
        XCTAssertEqual(headingDraft.value as? String, "035 degrees")
        selectMagneticHeading(55, control: headingDraft)
        let repeatedHeading = "055°"
        app.buttons["commit-heading"].tap()

        XCTAssertFalse(headingEditor.matching(NSPredicate(format: "label == 'Revise heading'")).firstMatch.exists)
        XCTAssertTrue(heading.label.contains(repeatedHeading))
        let confirmation = app.descendants(matching: .any)["heading-commit-confirmation"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 2))
        expectation(
            for: NSPredicate(format: "exists == false"),
            evaluatedWith: confirmation
        )
        waitForExpectations(timeout: 5)
        heading.tap()
        XCTAssertEqual(headingDraft.value as? String, "055 degrees")
        captureEvidence("imp04-heading-reopened")
        XCTAssertEqual(app.buttons["commit-heading"].label, "Commit revised heading")
    }

    @MainActor
    func testSharedETAEditorAcrossEntries() throws {
        try verifySharedETAEditor()
    }

    @MainActor
    func testSharedETAEditorInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        try verifySharedETAEditor(landscape: true)
    }

    @MainActor
    private func verifySharedETAEditor(landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try fixtureData(named: "representative-v7", directory: "V7/Official"))
        startAmendmentFixture(in: app)
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let suffix = landscape ? "landscape" : "portrait"
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let destination = app.buttons["destination-eta-target"].firstMatch
        XCTAssertTrue(destination.waitForExistence(timeout: 5))
        captureEvidence("imp04-before-direct-eta-" + suffix)
        map.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: destination.frame.minX + destination.frame.height / 2, dy: destination.frame.midY)).tap()
        let minutes = app.pickers["eta-field-minutes"].pickerWheels.firstMatch
        let seconds = app.pickers["eta-field-seconds"].pickerWheels.firstMatch
        let draft = app.staticTexts["eta-draft"]
        XCTAssertTrue(minutes.waitForExistence(timeout: 5), app.debugDescription)
        captureEvidence("imp04-direct-eta-" + suffix)
        minutes.adjust(toPickerWheelValue: "ETA minutes, 4 minutes")
        seconds.adjust(toPickerWheelValue: "ETA seconds, 17 seconds")
        app.buttons["cancel-eta"].tap()
        XCTAssertTrue(minutes.waitForNonExistence(timeout: 5))
        // Reopening the same direct target discards the uncommitted draft.
        let target = app.buttons["destination-eta-target"].firstMatch
        map.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: target.frame.minX + target.frame.height / 2, dy: target.frame.midY)).tap()
        XCTAssertTrue(minutes.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertNotEqual(draft.label, "04:17", "Cancel removes the uncommitted draft")
        app.buttons["cancel-eta"].tap()
        // Console Next ETA preserves its existing destination-target routing.
        app.buttons["cockpit-eta"].tap()
        XCTAssertTrue(minutes.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(app.staticTexts["Revise ETA · SYNTHETIC WAYPOINT 2"].exists)
        captureEvidence("imp04-console-eta-" + suffix)
        minutes.adjust(toPickerWheelValue: "ETA minutes, 4 minutes")
        seconds.adjust(toPickerWheelValue: "ETA seconds, 17 seconds")
        XCTAssertEqual(draft.label, "04:17")
        let committed = draft.label
        app.buttons["commit-eta"].tap()
        XCTAssertTrue(minutes.waitForNonExistence(timeout: 5))
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.9)).tap()
        let future = app.buttons.matching(NSPredicate(format: "label CONTAINS ', future target, planned ETA'")).firstMatch
        XCTAssertTrue(future.waitForExistence(timeout: 5))
        map.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: future.frame.minX + 22, dy: future.frame.midY)).tap()
        let revise = app.buttons["edit-identification-point-eta"]
        XCTAssertTrue(revise.waitForExistence(timeout: 5))
        revise.tap()
        XCTAssertTrue(minutes.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(app.staticTexts["Revise ETA · IP 1"].exists)
        XCTAssertNotEqual(draft.label, committed, "IP draft must not inherit the destination revision")
        captureEvidence("imp04-callout-eta-" + suffix)
        app.buttons["cancel-eta"].tap()
        XCTAssertTrue(minutes.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testSharedETAValidationStates() throws {
        for (elapsed, value, expected, canCommit) in [(30, 30, "00:30", true), (30, 25, "00:25", false), (3630, 3675, "61:15", true)] {
            let app = launchCockpit(
                planData: try realFlightPlanData(named: "llhz-llib-via-jerusalem"),
                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_EDITOR_ELAPSED": String(elapsed),
                                     "NAVIGATION_FLIGHT_UI_TEST_EDITOR_DRAFT": String(value)])
            startAmendmentFixture(in: app)
            app.buttons["cockpit-eta"].tap()
            let draft = app.staticTexts["eta-draft"]
            XCTAssertTrue(draft.waitForExistence(timeout: 5))
            XCTAssertEqual(draft.label, expected)
            XCTAssertEqual(app.buttons["commit-eta"].isEnabled, canCommit)
            let minimum = elapsed == 3630 ? "60:30" : "00:30"
            XCTAssertTrue(app.staticTexts["Minimum now · " + minimum].exists)
            XCTAssertEqual(app.staticTexts["eta-stale-draft"].exists, !canCommit)
            captureEvidence("imp04-eta-state-" + String(value))
            app.buttons["cancel-eta"].tap()
            XCTAssertTrue(draft.waitForNonExistence(timeout: 5))
        }
    }

    @MainActor
    func testSharedETAWheelsReconcileClampedInput() throws {
        try verifyETAWheelsReconcileClampedInput()
    }

    @MainActor
    func testSharedETAWheelsReconcileClampedInputInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        try verifyETAWheelsReconcileClampedInput(landscape: true)
    }

    @MainActor
    private func verifyETAWheelsReconcileClampedInput(landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        for floor in [30, 90] {
            let app = launchCockpit(
                planData: try realFlightPlanData(named: "llhz-llib-via-jerusalem"),
                fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_EDITOR_ELAPSED": String(floor),
                                     "NAVIGATION_FLIGHT_UI_TEST_EDITOR_DRAFT": String(floor)])
            startAmendmentFixture(in: app)
            if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
            app.buttons["cockpit-eta"].tap()
            let minutes = app.pickers["eta-field-minutes"].pickerWheels.firstMatch
            let seconds = app.pickers["eta-field-seconds"].pickerWheels.firstMatch
            let draft = app.staticTexts["eta-draft"]
            XCTAssertTrue(seconds.waitForExistence(timeout: 5))
            let expected = String(format: "%02d:30", floor / 60)
            XCTAssertEqual(draft.label, expected)
            stepTimeWheel(seconds, forward: false)
            let suffix = "\(floor)-\(landscape ? "landscape" : "portrait")"
            captureEvidence("r1-clamped-" + suffix)
            XCTAssertEqual(seconds.value as? String, "ETA seconds, 30 seconds")
            XCTAssertEqual(minutes.value as? String, "ETA minutes, \(floor / 60) minutes")
            XCTAssertEqual(draft.label, expected)
            XCTAssertTrue(app.staticTexts["Minimum now · " + expected].exists)
            XCTAssertTrue(app.buttons["commit-eta"].isEnabled)
            // A second rejected gesture must also remain synchronized, without
            // relying on an unrelated timing-context refresh.
            stepTimeWheel(seconds, forward: false)
            XCTAssertEqual(seconds.value as? String, "ETA seconds, 30 seconds")
            XCTAssertEqual(draft.label, expected)
            stepTimeWheel(seconds, forward: true)
            let revised = String(format: "%02d:31", floor / 60)
            XCTAssertEqual(seconds.value as? String, "ETA seconds, 31 seconds")
            XCTAssertEqual(draft.label, revised)
            app.buttons["commit-eta"].tap()
            XCTAssertTrue(draft.waitForNonExistence(timeout: 5))
            XCTAssertTrue(app.buttons["cockpit-eta"].label.contains(revised))
            // Commit leaves the selected target's saved summary open. Tapping
            // the console again would toggle it closed rather than edit it.
            let editRevision = app.buttons["Edit Revision"].firstMatch
            XCTAssertTrue(editRevision.waitForExistence(timeout: 5))
            editRevision.tap()
            XCTAssertTrue(seconds.waitForExistence(timeout: 5))
            XCTAssertEqual(seconds.value as? String, "ETA seconds, 31 seconds")
            XCTAssertEqual(minutes.value as? String, "ETA minutes, \(floor / 60) minutes")
            XCTAssertEqual(draft.label, revised)
            captureEvidence("r1-committed-reopened-" + suffix)
            app.buttons["cancel-eta"].tap()
            XCTAssertTrue(draft.waitForNonExistence(timeout: 5))
        }
    }

    @MainActor
    func testSharedETAMinimumAdvancesWithoutEditingDraft() throws {
        let app = launchCockpit(planData: try realFlightPlanData(named: "llhz-llib-via-jerusalem"))
        startAmendmentFixture(in: app)
        app.buttons["cockpit-eta"].tap()
        let draft = app.staticTexts["eta-draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        let initial = draft.label
        let minimum = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Minimum now · '")).firstMatch
        let previousMinimum = minimum.label
        let advanced = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            minimum.exists && minimum.label != previousMinimum
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [advanced], timeout: 8), .completed)
        XCTAssertEqual(draft.label, initial, "Clock advance must not rewrite an untouched draft")
        captureEvidence("imp04-eta-clock-advanced")
        app.buttons["cancel-eta"].tap()
        XCTAssertTrue(draft.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testSharedETASaveFailureRetainsDraftAndRetries() throws {
        let app = launchCockpit(
            planData: try realFlightPlanData(named: "llhz-llib-via-jerusalem"),
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_EDITOR_ELAPSED": "30",
                                 "NAVIGATION_FLIGHT_UI_TEST_EDITOR_DRAFT": "255",
                                 "NAVIGATION_FLIGHT_UI_TEST_ETA_SAVE_FAILURE_ONCE": "1"])
        startAmendmentFixture(in: app)
        let eta = app.buttons["cockpit-eta"]
        let original = eta.label
        eta.tap()
        let draft = app.staticTexts["eta-draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 5))
        XCTAssertEqual(draft.label, "04:15")
        app.buttons["commit-eta"].tap()
        let alert = app.alerts["Couldn’t Revise ETA"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts["The recording couldn’t be saved. Navigation remains unchanged."].exists)
        XCTAssertEqual(eta.label, original)
        captureEvidence("imp04-eta-save-failure")
        alert.buttons["OK"].tap()
        XCTAssertEqual(draft.label, "04:15")
        app.buttons["commit-eta"].tap()
        XCTAssertTrue(draft.waitForNonExistence(timeout: 5))
        XCTAssertTrue(eta.label.contains("04:15"))
        captureEvidence("imp04-eta-save-retried")
    }

    @MainActor
    private func selectUndoDuration(_ seconds: Int, in app: XCUIApplication) {
        tab(named: "More", in: app).tap()
        if app.buttons["more-settings"].exists { app.buttons["more-settings"].tap() }
        let row = app.buttons["settings-undo-duration"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        if !row.isHittable { app.scrollViews.firstMatch.swipeUp() }
        row.tap()
        let choice = app.buttons["undo-duration-choice-\(seconds)"]
        XCTAssertTrue(choice.waitForExistence(timeout: 5))
        choice.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(row.value as? String, seconds == 0 ? "None" : "\(seconds) seconds")
        tab(named: "Cockpit", in: app).tap()
    }

    @MainActor
    func testCompactUndoPortrait() throws { try verifyCompactUndo(landscape: false) }

    @MainActor
    func testCompactUndoLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        try verifyCompactUndo(landscape: true)
    }

    @MainActor
    private func verifyCompactUndo(landscape: Bool) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try fixtureData(named: "representative-v7", directory: "V7/Official"))
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        selectUndoDuration(20, in: app)
        startAmendmentFixture(in: app)
        let heading = app.descendants(matching: .any)["cockpit-heading"].firstMatch
        let originalHeadingFrame = heading.frame
        let future = app.buttons.matching(NSPredicate(format: "label CONTAINS ', future target, planned ETA'")).firstMatch
        XCTAssertTrue(future.waitForExistence(timeout: 5), "Fixture must expose a real map IP marker")
        // MapLibre reports annotation bounds in map-local coordinates, omitting
        // the map's screen origin. Use the visible 44pt ellipse inside its 100pt
        // symbol/label annotation and convert through the actual map element.
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let symbol = CGVector(dx: future.frame.minX + 22, dy: future.frame.midY)
        XCTAssertTrue(CGRect(origin: .zero, size: map.frame.size).contains(CGPoint(x: symbol.dx, y: symbol.dy)))
        map.coordinate(withNormalizedOffset: .zero).withOffset(symbol).tap()
        let reach = app.buttons["identification-point-reached"]
        XCTAssertTrue(reach.waitForExistence(timeout: 5))
        reach.tap()
        let undo = app.buttons["undo-reach"]
        XCTAssertTrue(undo.waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(undo.frame.height, 44)
        XCTAssertEqual(undo.frame.width, 140, accuracy: 1)
        XCTAssertFalse(app.staticTexts["progression-notice-title"].exists)
        captureEvidence("160 IP Undo available")
        map.swipeLeft(velocity: .slow)
        XCTAssertTrue(undo.exists, "Dismissing the IP callout and panning must preserve Undo")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Actual ETA '")).firstMatch.exists)
        captureEvidence("160 IP callout dismissed")
        undo.tap()
        XCTAssertTrue(reach.waitForExistence(timeout: 4), "Undo restores the future IP and its selected callout")
        XCTAssertEqual(heading.frame.minY, originalHeadingFrame.minY, accuracy: 1)
        captureEvidence("160 IP restored")
        reach.tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 3))
        selectUndoDuration(5, in: app)
        XCTAssertTrue(undo.exists, "A changed setting must retain the existing twenty-second offer")
        undo.tap()
        XCTAssertTrue(reach.waitForExistence(timeout: 4))
        reach.tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 3))
        XCTAssertTrue(["5 seconds remaining", "4 seconds remaining"].contains(undo.value as? String ?? ""))
        captureEvidence("160 five second offer")
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(undo.waitForNonExistence(timeout: 7))
        XCTAssertEqual(heading.frame.minY, originalHeadingFrame.minY, accuracy: 1)
        XCTAssertFalse(app.staticTexts["progression-notice-title"].exists)
        captureEvidence("160 expired stable instruments")
        selectUndoDuration(0, in: app)
        reportDestinationReached(in: app)
        XCTAssertTrue(app.descendants(matching: .any)["navigation-complete"].waitForExistence(timeout: 5))
        XCTAssertFalse(undo.exists)
        captureEvidence("160 None final immediate")
    }

    @MainActor
    func testUndoDurationSettingsPersistenceAndFailure() throws {
        let app = launchCockpit(planData: try oneLegPlanData())
        dismissCockpitSidebar(in: app)
        openSettings(in: app)
        let row = app.buttons["settings-undo-duration"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(row.value as? String, "5 seconds")
        captureEvidence("160 Settings default")
        for seconds in [5, 0, 10, 20] {
            if !row.isHittable { app.scrollViews.firstMatch.swipeUp() }
            row.tap()
            let choice = app.buttons["undo-duration-choice-\(seconds)"]
            XCTAssertTrue(choice.waitForExistence(timeout: 5))
            if seconds == 5 { captureEvidence("160 selector default") }
            choice.tap()
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            row.tap()
            XCTAssertTrue(choice.waitForExistence(timeout: 5))
            XCTAssertTrue(choice.isSelected)
            captureEvidence("160 selector selected \(seconds)")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE"] = "1"
        app.launchForTesting()
        openSettings(in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(row.value as? String, "20 seconds")
        row.tap()
        app.buttons["undo-duration-choice-10"].tap()
        let failure = app.staticTexts["settings-save-error"]
        XCTAssertTrue(failure.waitForExistence(timeout: 5))
        XCTAssertEqual(row.value as? String, "20 seconds")
        captureEvidence("160 Settings save failure")
        app.buttons["settings-dismiss-error"].tap()
        XCTAssertFalse(failure.exists)
        XCTAssertEqual(row.value as? String, "20 seconds")
        app.terminate()
        app.launchForTesting()
        openSettings(in: app)
        row.tap()
        app.buttons["undo-duration-choice-5"].tap()
        XCTAssertTrue(failure.waitForExistence(timeout: 5))
        app.buttons["settings-retry"].tap()
        XCTAssertTrue(failure.waitForNonExistence(timeout: 5))
        XCTAssertEqual(row.value as? String, "5 seconds")
        captureEvidence("160 Settings retry saved")
    }

    @MainActor
    func testCompactUndoManualAndFinalStates() throws {
        let app = launchCockpit(planData: try twoLegPlanData(), progressionPolicy: "manual")
        startAmendmentFixture(in: app)
        reportDestinationReached(in: app)
        let undo = app.buttons["undo-reach"]
        XCTAssertTrue(undo.waitForExistence(timeout: 3))
        captureEvidence("160 manual Ready Undo")
        undo.tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 4))
        captureEvidence("160 manual restored")
        reportDestinationReached(in: app)
        XCTAssertTrue(undo.waitForExistence(timeout: 3))
        XCTAssertTrue(undo.waitForNonExistence(timeout: 7))
        XCTAssertTrue(app.buttons["start-leg"].exists)
        captureEvidence("160 manual Ready expired")
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        reportDestinationReached(in: app)
        XCTAssertTrue(undo.waitForExistence(timeout: 3))
        captureEvidence("160 final Complete Undo")
        XCTAssertTrue(undo.waitForNonExistence(timeout: 7))
        XCTAssertTrue(app.descendants(matching: .any)["navigation-complete"].exists)
        captureEvidence("160 final Complete expired")
    }

    @MainActor
    func testCompactUndoReportSaveFailureAndDelayedAcknowledgement() throws {
        let app = launchCockpit(planData: try twoLegPlanData(), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_REACH_SAVE_FAILURE_ONCE": "1"
        ])
        openSettings(in: app)
        let checklistRow = app.buttons["settings-start-checklist"]
        checklistRow.tap()
        app.buttons["checklist-choice-none"].tap()
        XCTAssertTrue(checklistRow.waitForExistence(timeout: 3))
        tab(named: "Cockpit", in: app).tap()
        startAmendmentFixture(in: app)
        reportDestinationReached(in: app)
        let undo = app.buttons["undo-reach"]
        XCTAssertFalse(undo.exists)
        captureEvidence("160 report saving no offer")
        let alert = app.alerts["Couldn’t Reach Waypoint"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts["The recording couldn’t be saved. Navigation remains unchanged."].exists)
        XCTAssertFalse(undo.exists)
        captureEvidence("160 report save failure no offer")
        alert.buttons["OK"].tap()
        let reached = app.buttons["waypoint-reached"]
        XCTAssertTrue(reached.waitForExistence(timeout: 3))
        reached.tap()
        XCTAssertFalse(undo.exists)
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertTrue(["5 seconds remaining", "4 seconds remaining"].contains(undo.value as? String ?? ""))
        captureEvidence("160 delayed acknowledgement full offer")
        undo.tap()
        XCTAssertTrue(reached.waitForExistence(timeout: 4))
        captureEvidence("160 delayed report restored")
    }

    @MainActor
    func testCompactUndoRealChart() throws {
        let app = launchCockpit(planData: try realFlightPlanData(named: "llhz-llmz"))
        selectUndoDuration(20, in: app)
        startAmendmentFixture(in: app)
        reportDestinationReached(in: app)
        closeStartChecklist(in: app)
        XCTAssertTrue(app.buttons["undo-reach"].exists)
        XCTAssertFalse(app.staticTexts["progression-notice-title"].exists)
        captureEvidence("160 real chart successor Undo")
        app.buttons["undo-reach"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 5))
        captureEvidence("160 real chart restored")
    }

    @MainActor
    func testDirectReachAutomaticallyStartsSuccessor() throws {
        let app = launchCockpit(planData: try twoLegPlanData())
        selectDestinationReporting("reachedOnly", in: app)

        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["waypoint-identified"].exists)
        reportDestinationReached(in: app)

        XCTAssertTrue(app.buttons["undo-reach"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.staticTexts["progression-notice-title"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["cockpit-time"].label.contains("Started at"))
        XCTAssertFalse(app.descendants(matching: .any)["navigation-complete"].exists)
    }

    @MainActor
    func testWaypointReachUndoRestoresActiveLeg() throws {
        let app = launchCockpit(planData: try oneLegPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        reportDestinationReached(in: app)

        let banner = app.staticTexts["progression-notice-title"]
        XCTAssertFalse(banner.exists)
        let undo = app.buttons["undo-reach"]
        XCTAssertTrue(undo.waitForExistence(timeout: 2))
        XCTAssertEqual(undo.label, "Undo reach report")
        let undoValue = undo.value as? String
        XCTAssertTrue(undoValue == "5 seconds remaining" || undoValue == "4 seconds remaining")
        captureEvidence("160 final arrival Undo")
        undo.tap()

        XCTAssertTrue(app.descendants(matching: .any)["cockpit-time"].label.contains("Elapsed from leg start"))
        XCTAssertFalse(app.descendants(matching: .any)["navigation-complete"].exists)
        XCTAssertFalse(banner.exists)
        captureEvidence("160 final arrival restored")
    }

    @MainActor
    func testPreviousLegHistoryExpandsWithoutChangingSuccessorOrTimer() throws {
        let app = launchCockpit(planData: try twoLegPlanData())
        selectUndoDuration(20, in: app)
        XCTAssertFalse(app.buttons["previous-leg-tab"].exists)

        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        reportDestinationReached(in: app)

        let collapseChecklist = app.buttons["leg-start-checklist-close"]
        if collapseChecklist.waitForExistence(timeout: 2) {
            collapseChecklist.tap()
        }

        let timer = app.descendants(matching: .any)["cockpit-time"]
        XCTAssertTrue(timer.waitForExistence(timeout: 2))
        XCTAssertTrue(timer.label.contains("Leg timer"))
        XCTAssertTrue(timer.label.contains("Started at"))
        let previousLeg = app.buttons["previous-leg-tab"]
        XCTAssertTrue(previousLeg.waitForExistence(timeout: 2))
        previousLeg.tap()

        XCTAssertTrue(app.descendants(matching: .any)["previous-leg-drawer"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["Previous leg"].exists)
        XCTAssertTrue(app.staticTexts["TARGET OUTCOMES"].exists)
        XCTAssertTrue(app.staticTexts["HEADING HISTORY"].exists)
        XCTAssertTrue(app.staticTexts["Reviewing history does not change the current leg, map, or timer."].exists)
        XCTAssertTrue(app.buttons["leg-start-checklist-chip"].exists)
        XCTAssertTrue(timer.label.contains("Started at"))

        let drawer = app.descendants(matching: .any)["previous-leg-drawer"]
        XCTAssertTrue(app.buttons["undo-reach"].exists)
        app.buttons["Close previous leg"].tap()
        XCTAssertFalse(drawer.exists)
        XCTAssertTrue(timer.label.contains("Started at"))
        XCTAssertTrue(app.buttons["previous-leg-tab"].label.contains("Previous"))
    }

    @MainActor
    func testClosedChecklistPreviousAndNextLegDisclosuresCoexist() throws {
        let app = launchCockpit(planData: try threeLegPlanData())

        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        reportDestinationReached(in: app)
        let collapseChecklist = app.buttons["leg-start-checklist-close"]
        if collapseChecklist.waitForExistence(timeout: 2) {
            collapseChecklist.tap()
        }

        XCTAssertTrue(app.buttons["leg-start-checklist-chip"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["previous-leg-tab"].exists)
        XCTAssertTrue(app.buttons["next-leg-preview"].exists)
    }

    @MainActor
    func testNextLegPreviewShowsPlannedInformationWithoutProgression() throws {
        let app = launchCockpit(planData: try threeLegPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        reportDestinationReached(in: app)
        let collapseChecklist = app.buttons["leg-start-checklist-close"]
        if collapseChecklist.waitForExistence(timeout: 2) {
            collapseChecklist.tap()
        }
        let timer = app.descendants(matching: .any)["cockpit-time"]

        let next = app.buttons["next-leg-preview"]
        if !app.windows.firstMatch.frame.contains(next.frame) {
            app.scrollViews["cockpit-disclosure-strip"].swipeLeft()
        }
        next.tap()

        XCTAssertTrue(app.descendants(matching: .any)["next-leg-card"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["Next leg"].exists)
        XCTAssertTrue(app.staticTexts["Course"].exists)
        XCTAssertTrue(app.staticTexts["Altitude"].exists)
        XCTAssertTrue(app.staticTexts["Leg time"].exists)
        XCTAssertTrue(app.staticTexts["PLANNED COMMUNICATION"].exists)
        app.buttons["show-next-leg-on-map"].tap()
        XCTAssertTrue(timer.label.contains("Started at"))
        XCTAssertFalse(app.descendants(matching: .any)["navigation-complete"].exists)

        app.buttons["Close next leg"].tap()
        XCTAssertFalse(app.descendants(matching: .any)["next-leg-card"].exists)
        XCTAssertTrue(timer.label.contains("Started at"))
        XCTAssertTrue(app.buttons["next-leg-preview"].exists)
    }

    @MainActor
    func testIdentifyThenReachPreservesActiveTimingAndCompletesFinalLeg() throws {
        let app = launchCockpit(planData: try oneLegPlanData())

        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        app.buttons["waypoint-identified"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["cockpit-time"].label.contains("Elapsed from leg start"))
        XCTAssertTrue(app.buttons["waypoint-reached"].isEnabled)
        app.buttons["waypoint-reached"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["navigation-complete"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["undo-reach"].exists)
        XCTAssertFalse(app.staticTexts["progression-notice-detail"].exists)
    }

    @MainActor
    func testFinalReachPassesEveryUnreportedIdentificationPoint() throws {
        let plan = try fixtureData(named: "representative-v7", directory: "V7/Official")
        let app = launchCockpit(planData: plan)

        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 2))
        reportDestinationReached(in: app)

        XCTAssertTrue(app.descendants(matching: .any)["navigation-complete"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["identification-point-reached"].exists)
        XCTAssertFalse(app.buttons["edit-identification-point-eta"].exists)
    }

    @MainActor
    func testManualProgressionLeavesSuccessorReadyUntilStart() throws {
        let app = launchCockpit(planData: try twoLegPlanData(), progressionPolicy: "manual")
        selectDestinationReporting("reachedOnly", in: app)

        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        reportDestinationReached(in: app)

        XCTAssertTrue(app.buttons["undo-reach"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.staticTexts["progression-notice-title"].exists)
        XCTAssertFalse(app.buttons["choose-starting-leg"].exists)
        captureEvidence("262 manual successor ready")
        XCTAssertFalse(app.staticTexts["progression-notice-detail"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["leg-status"].label.contains("READY · SUCCESSOR TRACK-UP"))
        XCTAssertTrue(app.buttons["start-leg"].isEnabled)
        XCTAssertTrue(app.descendants(matching: .any)["cockpit-time"].label.contains("Not started"))
        app.buttons["start-leg"].tap()
        let timer = app.descendants(matching: .any)["cockpit-time"]
        expectation(
            for: NSPredicate(format: "label CONTAINS 'Elapsed from leg start'"),
            evaluatedWith: timer
        )
        waitForExpectations(timeout: 3)
    }

    @MainActor
    func testStartNowAmendmentFliesReplacementLeg() throws {
        try verifyAmendmentDeparture(startNow: true, landscape: false)
    }

    @MainActor
    func testScheduledAmendmentWaitsForManualStart() throws {
        try verifyAmendmentDeparture(startNow: false, landscape: false)
    }

    @MainActor
    func testScheduledAmendmentInIPadLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape only")
        try verifyAmendmentDeparture(startNow: false, landscape: true)
    }

    @MainActor
    func testAutomaticRejoinContinuesOnTheOriginalRoute() throws {
        try verifyRejoin(manual: false, landscape: false)
    }

    @MainActor
    func testManualRejoinUsesTheRegularStartChecklist() throws {
        try verifyRejoin(manual: true, landscape: false)
    }

    @MainActor
    func testManualRejoinInIPadLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape evidence")
        try verifyRejoin(manual: true, landscape: true)
    }

    @MainActor
    func testRejoinAtFinalWaypointUsesNavigationComplete() throws {
        let app = try launchRejoinCockpit(fixture: "final", manual: true, landscape: false)
        let reach = app.buttons["waypoint-reached"]
        captureAmendmentState("208-final-rejoin-approach", in: app)
        reach.tap()
        let complete = app.buttons["navigation-complete"]
        XCTAssertTrue(complete.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["start-leg"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["cockpit-time"].firstMatch.label.contains("Stopped at final arrival"))
        captureAmendmentState("208-final-arrival", in: app)
        complete.tap()
        XCTAssertTrue(app.buttons["recording-status"].label.contains("Navigation Complete"))
        captureAmendmentState("208-navigation-complete", in: app)
    }

    @MainActor
    private func verifyRejoin(manual: Bool, landscape: Bool) throws {
        let app = try launchRejoinCockpit(fixture: "partway", manual: manual, landscape: landscape)
        defer {
            if landscape {
                app.terminate()
                XCUIDevice.shared.orientation = .portrait
            }
        }
        let scenario = "208-" + (landscape ? "landscape-" : "") + (manual ? "manual" : "automatic")
        let reach = app.buttons["waypoint-reached"]
        XCTAssertTrue(reach.isHittable)
        assertPendingTapTarget(reach)
        captureAmendmentState(scenario + "-approach", in: app)
        reach.tap()

        let eta = app.descendants(matching: .any)["cockpit-eta"].firstMatch
        let timer = app.descendants(matching: .any)["cockpit-time"].firstMatch
        let retainedETA = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            eta.exists && eta.label.contains("06:00")
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [retainedETA], timeout: 8), .completed, eta.label)
        if manual {
            let start = app.buttons["start-leg"]
            XCTAssertTrue(start.waitForExistence(timeout: 5))
            XCTAssertTrue(timer.label.contains("Not started"), timer.label)
            let destination = app.buttons["destination-eta-target"]
            let map = app.descendants(matching: .any)["aviation-map"]
            let fitting = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                guard destination.exists else { return false }
                let frame = destination.frame
                return !frame.isEmpty && map.frame.contains(CGPoint(x: frame.midX, y: frame.midY))
            }, object: nil)
            let fitted = XCTWaiter.wait(for: [fitting], timeout: 8)
            captureAmendmentState(scenario + "-ready", in: app)
            XCTAssertEqual(fitted, .completed, "The retained destination should be inside the Ready map.")
            start.tap()
        }

        let checklist = app.buttons["leg-start-checklist-close"]
        XCTAssertTrue(checklist.waitForExistence(timeout: 5))
        captureAmendmentState(scenario + "-checklist", in: app)
        closeStartChecklist(in: app)
        XCTAssertFalse(timer.label.contains("Not started"), timer.label)
        XCTAssertTrue(app.descendants(matching: .any)["cockpit-altitude"].label.contains("800"))
        let currentFrequency = app.descendants(matching: .any).matching(
            NSPredicate(format: "(identifier == %@ OR identifier == %@) AND label CONTAINS %@",
                        "planned-now", "planned-frequencies", "Planned now")
        ).firstMatch
        XCTAssertTrue(currentFrequency.exists)
        XCTAssertTrue(currentFrequency.label.contains("118.40"))
        if UIDevice.current.userInterfaceIdiom == .phone {
            let route = app.descendants(matching: .any)["cockpit-leg-route"].firstMatch
            XCTAssertTrue(route.isHittable)
            XCTAssertTrue(route.label.contains("50%"))
        }
        captureAmendmentState(scenario + "-active", in: app)
        if UIDevice.current.userInterfaceIdiom == .pad && !landscape {
            eta.tap()
            let increase = app.pickers["eta-field-seconds"].pickerWheels.firstMatch
            XCTAssertTrue(increase.waitForExistence(timeout: 5))
            captureAmendmentState(scenario + "-eta", in: app)
            increase.adjust(toPickerWheelValue: "ETA seconds, 5 seconds")
            app.buttons["commit-eta"].tap()
            XCTAssertTrue(eta.label.contains("06:05"), eta.label)

            app.terminate()
            app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
            app.launchForTesting()
            let resume = app.buttons["Continue Flight"]
            XCTAssertTrue(resume.waitForExistence(timeout: 8))
            resume.tap()
            XCTAssertTrue(eta.waitForExistence(timeout: 8))
            XCTAssertTrue(eta.label.contains("06:05"), eta.label)
            let destination = app.buttons["destination-eta-target"]
            let didRestoreMap = destination.waitForExistence(timeout: 20)
            captureAmendmentState(scenario + "-recovered", in: app)
            XCTAssertTrue(didRestoreMap, "The recovered map should show the retained destination.")
        }
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 5))
        pencil.tap()
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        XCTAssertTrue(console.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["amend-route"].exists)
        captureAmendmentState(scenario + "-retained-draft", in: app)
    }

    @MainActor
    private func launchRejoinCockpit(fixture: String, manual: Bool, landscape: Bool) throws -> XCUIApplication {
        try XCTSkipIf(true, "Owner deferred preparation arming to AP-11 (#235); disabled Arm is covered by the AP-01 workspace tests. Domain and recording amendment tests remain active.")
        var document = try XCTUnwrap(
            JSONSerialization.jsonObject(with: realFlightPlanData(named: "llhz-llib-via-jerusalem")) as? [String: Any]
        )
        var execution = try XCTUnwrap(document["execution"] as? [String: Any])
        var legs = try XCTUnwrap(execution["legs"] as? [[String: Any]])
        var timing = try XCTUnwrap(legs[0]["noWind"] as? [String: Any])
        timing["plannedDurationSeconds"] = 720
        legs[0]["noWind"] = timing
        execution["legs"] = legs
        document["execution"] = execution

        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] =
            try JSONSerialization.data(withJSONObject: document).base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_REJOIN"] = fixture
        app.launchEnvironment["NAVIGATION_FLIGHT_PROGRESSION_POLICY"] = manual ? "manual" : "automatic"
        app.launchForTesting()
        let start = app.buttons["start-leg"]
        XCTAssertTrue(start.waitForExistence(timeout: 8))
        if landscape {
            XCUIDevice.shared.orientation = .landscapeLeft
            let rotated = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                app.frame.width > app.frame.height
            }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [rotated], timeout: 5), .completed)
            let sidebar = app.buttons["ToggleSidebar"].firstMatch
            if sidebar.exists, sidebar.label == "Hide Sidebar" { sidebar.tap() }
        }
        start.tap()
        closeStartChecklist(in: app)
        app.buttons["amend-route"].tap()
        let immediate = app.buttons["start-amendment-now"]
        XCTAssertTrue(immediate.waitForExistence(timeout: 8))
        immediate.tap()
        closeStartChecklist(in: app)
        let identify = app.buttons["waypoint-identified"]
        XCTAssertTrue(identify.waitForExistence(timeout: 8))
        identify.tap()
        let reach = app.buttons["waypoint-reached"]
        XCTAssertTrue(reach.waitForExistence(timeout: 5))
        reach.tap()
        if manual {
            XCTAssertTrue(start.waitForExistence(timeout: 5))
            start.tap()
        }
        closeStartChecklist(in: app)
        XCTAssertTrue(identify.waitForExistence(timeout: 5))
        assertSequentialDestinationAction(in: app)
        identify.tap()
        XCTAssertTrue(reach.waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func testFutureAmendmentReviewHidesStartNow() throws {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] =
            try realFlightPlanData(named: "llhz-llib-via-jerusalem").base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_CONFIRMATION"] = "3"
        app.launchForTesting()

        let start = app.buttons["start-leg"]
        XCTAssertTrue(start.waitForExistence(timeout: 8))
        start.tap()
        closeStartChecklist(in: app)
        assertSequentialDestinationAction(in: app)

        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 8))
        pencil.tap()
        let confirm = app.buttons["arm-amendment"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 8))
        XCTAssertTrue(confirm.isEnabled)
        XCTAssertFalse(app.buttons["start-amendment-now"].exists)
        captureAmendmentState("207-future-departure-review", in: app)

    }

    @MainActor
    private func verifyAmendmentDeparture(startNow: Bool, landscape: Bool) throws {
        try XCTSkipIf(true, "Owner deferred preparation arming to AP-11 (#235); disabled Arm is covered by the AP-01 workspace tests. Domain and recording amendment tests remain active.")
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] =
            try realFlightPlanData(named: "llhz-llib-via-jerusalem").base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_CONFIRMATION"] = "2"
        app.launchEnvironment["NAVIGATION_FLIGHT_PROGRESSION_POLICY"] = startNow ? "automatic" : "manual"
        app.launchForTesting()
        let initialStart = app.buttons["start-leg"]
        XCTAssertTrue(initialStart.waitForExistence(timeout: 8))
        if landscape {
            XCUIDevice.shared.orientation = .landscapeLeft
            let rotated = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                app.frame.width > app.frame.height
            }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [rotated], timeout: 5), .completed)
            let sidebar = app.buttons["ToggleSidebar"].firstMatch
            if sidebar.exists, sidebar.label == "Hide Sidebar" { sidebar.tap() }
        }
        defer { if landscape { XCUIDevice.shared.orientation = .portrait } }
        initialStart.tap()
        closeStartChecklist(in: app)
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 8))
        pencil.tap()
        let immediate = app.buttons["start-amendment-now"]
        XCTAssertTrue(immediate.waitForExistence(timeout: 8))
        XCTAssertTrue(immediate.isHittable)
        assertPendingTapTarget(immediate)
        let capture = landscape ? "207-landscape-" : "207-"
        captureAmendmentState(capture + "review", in: app)
        let timer = app.descendants(matching: .any)["cockpit-time"].firstMatch
        let identifyReplacement = app.buttons["waypoint-identified"]
        let nextLeg = app.buttons["next-leg-preview"]
        let positionCheck = app.descendants(matching: .any)["position-check-control"].firstMatch
        let startReplacement = app.buttons["start-leg"]
        if startNow {
            immediate.tap()
        } else {
            app.buttons["confirm-amendment-for-later"].tap()
            let identify = app.buttons["waypoint-identified"]
            XCTAssertTrue(identify.waitForExistence(timeout: 8))
            XCTAssertEqual(identify.label, "Identify departure point")
            captureAmendmentState(capture + "shortened", in: app)
            identify.tap()
            let reached = app.buttons["waypoint-reached"]
            XCTAssertTrue(reached.waitForExistence(timeout: 8))
            captureAmendmentState(capture + "departure-identified", in: app)
            reached.tap()
            XCTAssertTrue(startReplacement.waitForExistence(timeout: 8))
            XCTAssertTrue(timer.label.contains("Not started"), timer.label)
            XCTAssertFalse(identifyReplacement.exists)
            XCTAssertTrue(nextLeg.exists)
            XCTAssertFalse(app.buttons["choose-starting-leg"].exists)
            captureAmendmentState(capture + "ready", in: app)
            XCTAssertTrue(startReplacement.isHittable)
            startReplacement.tap()
        }
        XCTAssertTrue(identifyReplacement.waitForExistence(timeout: 8))
        closeStartChecklist(in: app)
        XCTAssertTrue(timer.frame.intersects(app.frame))
        XCTAssertTrue(positionCheck.exists)
        XCTAssertTrue(nextLeg.exists)
        if UIDevice.current.userInterfaceIdiom == .phone {
            let position = app.descendants(matching: .any)["leg-status"].firstMatch
            XCTAssertTrue(position.isHittable)
            XCTAssertTrue(position.label.contains("Leg 2 of 26"))
        }
        let heading = app.buttons["cockpit-heading"]
        let eta = app.descendants(matching: .any)["cockpit-eta"].firstMatch
        XCTAssertTrue(heading.label.contains("087°"), heading.label)
        XCTAssertTrue(eta.label.contains("03:20"), eta.label)
        assertSequentialDestinationAction(in: app)
        captureAmendmentState(capture + (startNow ? "immediate-active" : "scheduled-active"), in: app)

        if startNow, UIDevice.current.userInterfaceIdiom == .pad {
            nextLeg.tap()
            XCTAssertTrue(app.descendants(matching: .any)["next-leg-card"].waitForExistence(timeout: 4))
            app.buttons["Close next leg"].tap()
            app.buttons["open-frequency-plan"].tap()
            XCTAssertTrue(app.staticTexts["frequency-plan-title"].waitForExistence(timeout: 4))
            XCTAssertTrue(app.staticTexts["Amendment advisories and planned references"].exists)
            XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "123.50")).firstMatch.exists)
            captureAmendmentState(capture + "frequency-plan", in: app)
            app.buttons["close-frequency-plan"].tap()

            heading.tap()
            let headingDraft = app.descendants(matching: .any)["heading-draft"]
            XCTAssertTrue(headingDraft.waitForExistence(timeout: 4))
            XCTAssertEqual(headingDraft.value as? String, "087 degrees")
            selectMagneticHeading(88, control: headingDraft)
            app.buttons["commit-heading"].tap()
            XCTAssertTrue(heading.label.contains("088°"), heading.label)
            eta.tap()
            let increaseETA = app.pickers["eta-field-seconds"].pickerWheels.firstMatch
            XCTAssertTrue(increaseETA.waitForExistence(timeout: 4))
            captureAmendmentState(capture + "eta-editor", in: app)
            increaseETA.adjust(toPickerWheelValue: "ETA seconds, 25 seconds")
            app.buttons["commit-eta"].tap()
            XCTAssertTrue(eta.label.contains("03:25"), eta.label)
        }

        identifyReplacement.tap()
        let reachReplacement = app.buttons["waypoint-reached"]
        XCTAssertTrue(reachReplacement.waitForExistence(timeout: 8))
        XCTAssertFalse(identifyReplacement.exists)
        XCTAssertTrue(reachReplacement.isHittable)
        assertPendingTapTarget(reachReplacement)
        captureAmendmentState(capture + "replacement-identified", in: app)
        if startNow {
            reachReplacement.tap()
            let newHeading = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                heading.exists && heading.label.contains("024°")
            }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [newHeading], timeout: 8), .completed)
            closeStartChecklist(in: app)
            XCTAssertTrue(eta.label.contains("05:40"), eta.label)
            assertSequentialDestinationAction(in: app)
            XCTAssertFalse(reachReplacement.exists)
            captureAmendmentState(capture + "second-active", in: app)
            app.terminate()
            app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
            app.launchForTesting()
            let resume = app.buttons["Continue Flight"]
            XCTAssertTrue(resume.waitForExistence(timeout: 8))
            captureAmendmentState(capture + "recovery", in: app)
            resume.tap()
            XCTAssertTrue(heading.waitForExistence(timeout: 8))
            XCTAssertTrue(heading.label.contains("024°"), heading.label)
            XCTAssertTrue(eta.label.contains("05:40"), eta.label)
            captureAmendmentState(capture + "recovered-second-leg", in: app)
        }

    }

    @MainActor
    private func assertSequentialDestinationAction(in app: XCUIApplication) {
        let identify = app.buttons["waypoint-identified"]
        XCTAssertTrue(identify.waitForExistence(timeout: 5))
        XCTAssertTrue(identify.isHittable)
        assertPendingTapTarget(identify)
        XCTAssertFalse(app.buttons["reached-now"].exists)
        XCTAssertFalse(app.buttons["waypoint-reached"].exists)
    }

    @MainActor
    func testFutureAmendmentRetriesAndRecoversItsShortenedLeg() throws {
        try verifyFutureAmendment(landscape: false)
    }

    @MainActor
    func testCompactPendingAmendmentKeepsLegIdentityAtLargerText() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "iPhone only")
        try verifyFutureAmendment(landscape: false, preferredContentSize: "UICTContentSizeCategoryAccessibilityM")
    }

    @MainActor
    func testFutureAmendmentInIPadLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape only")
        try verifyFutureAmendment(landscape: true)
    }

    @MainActor
    func testUnreplayableAmendmentUsesTheIncompleteRecoveryGate() throws {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] =
            try realFlightPlanData(named: "llhz-llib-via-jerusalem").base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_RECOVERY_STATE"] = "invalid-amendment"
        app.launchForTesting()
        let end = app.buttons["end-unavailable-amendment"]
        XCTAssertTrue(end.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Continue Flight"].exists)
        captureAmendmentState("206-amendment-unavailable", in: app)
        end.tap()
        let confirmation = app.buttons["End as Incomplete"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 4))
        confirmation.tap()
        XCTAssertTrue(end.waitForNonExistence(timeout: 6))
    }

    @MainActor
    private func verifyFutureAmendment(landscape: Bool, preferredContentSize: String? = nil) throws {
        let app = XCUIApplication()
        let capturePrefix: String
        if let preferredContentSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", preferredContentSize]
            capturePrefix = "206-larger-text-"
        } else {
            capturePrefix = landscape ? "206-landscape-" : "206-"
        }
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] =
            try realFlightPlanData(named: "llhz-llib-via-jerusalem").base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_CONFIRMATION"] = "1"
        app.launchForTesting()
        let start = app.buttons["start-leg"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        if landscape {
            XCUIDevice.shared.orientation = .landscapeLeft
            let rotated = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                app.frame.width > app.frame.height
            }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [rotated], timeout: 5), .completed)
        }
        start.tap()
        closeStartChecklist(in: app)
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 5))
        pencil.tap()
        let confirm = app.buttons["arm-amendment"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        XCTAssertTrue(confirm.isEnabled)
        captureAmendmentState(capturePrefix + "review", in: app)
        confirm.tap()
        XCTAssertTrue(app.staticTexts["amendment-saving"].waitForExistence(timeout: 2))
        captureAmendmentState(capturePrefix + "saving", in: app)
        let retry = app.buttons["retry-amendment-save"]
        XCTAssertTrue(retry.waitForExistence(timeout: 10))
        XCTAssertFalse(app.descendants(matching: .any)["pending-amendment-pencil"].firstMatch.exists)
        captureAmendmentState(capturePrefix + "retry", in: app)
        retry.tap()
        let pending = app.descendants(matching: .any)["pending-amendment-pencil"].firstMatch
        XCTAssertTrue(pending.waitForExistence(timeout: 10))
        assertPendingTapTarget(pending)
        assertCompactPendingDepartureHeader(in: app)
        let identify = app.buttons["waypoint-identified"]
        XCTAssertTrue(identify.exists)
        XCTAssertEqual(identify.label, "Identify departure point")
        captureAmendmentState(capturePrefix + "pending", in: app)

        let frequencyPlan = app.buttons["open-frequency-plan"]
        if frequencyPlan.exists { frequencyPlan.tap() }
        else { app.buttons["planned-now"].tap() }
        XCTAssertTrue(app.staticTexts["frequency-plan-title"].waitForExistence(timeout: 4))
        app.buttons["close-frequency-plan"].tap()
        identify.tap()
        let reached = app.buttons["waypoint-reached"]
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        XCTAssertEqual(reached.label, "Report reached")
        captureAmendmentState(capturePrefix + "identified", in: app)

        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_CONFIRMATION")
        app.launchForTesting()
        let resume = app.buttons["Continue Flight"]
        XCTAssertTrue(resume.waitForExistence(timeout: 6))
        captureAmendmentState(capturePrefix + "recovery-gate", in: app)
        resume.tap()
        XCTAssertTrue(pending.waitForExistence(timeout: 8))
        XCTAssertTrue(reached.exists)
        assertCompactPendingDepartureHeader(in: app)
        XCTAssertFalse(app.staticTexts["Review legs"].exists)
        captureAmendmentState(capturePrefix + "recovered", in: app)
    }

    @MainActor
    private func assertCompactPendingDepartureHeader(in app: XCUIApplication) {
        guard UIDevice.current.userInterfaceIdiom == .phone else { return }
        let position = app.descendants(matching: .any)["leg-status"].firstMatch
        let route = app.descendants(matching: .any)["cockpit-leg-route"].firstMatch
        XCTAssertTrue(position.label.contains("Leg 1 of 25"))
        let routeLabel = route.label.replacingOccurrences(of: "\u{2068}", with: "")
            .replacingOccurrences(of: "\u{2069}", with: "")
        XCTAssertEqual(routeLabel, "From שפיים to Departure point")
        XCTAssertTrue(position.isHittable)
        XCTAssertTrue(route.isHittable)
        let mapTools = app.buttons["navigation-map-layers"].firstMatch
        assertPendingTapTarget(mapTools)
    }

    @MainActor
    private func assertPendingTapTarget(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let frame = element.frame
        // XCUI frame conversion can represent an exact 44-point extent just below 44.
        XCTAssertGreaterThanOrEqual(frame.width, 43.99, file: file, line: line)
        XCTAssertGreaterThanOrEqual(frame.height, 43.99, file: file, line: line)
    }

    @MainActor
    func testPendingAmendmentManagementAndOriginalDestinationReport() throws {
        try verifyPendingAmendmentManagement(landscape: false)
    }

    @MainActor
    func testPendingAmendmentManagementInIPadLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape only")
        try verifyPendingAmendmentManagement(landscape: true)
    }

    @MainActor
    func testDisarmDraftSaveFailureRetriesBeforeExposingEditing() throws {
        try verifyDisarmDraftFailure(discard: false)
    }

    @MainActor
    func testDisarmDeletionFailureColdRecoveryRetainsDiscardIntent() throws {
        try verifyDisarmDraftFailure(discard: true)
    }

    @MainActor
    private func verifyDisarmDraftFailure(discard: Bool) throws {
        let app = try launchPendingAmendmentForManagement()
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE")
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_MANAGEMENT_FAILURE")
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_DRAFT_FAILURE"] = discard ? "delete" : "save"
        func resume() {
            app.launchForTesting()
            XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 8))
            app.buttons["Continue Flight"].tap()
            dismissCockpitSidebar(in: app)
        }
        resume()
        let pending = app.buttons["pending-amendment-pencil"]
        XCTAssertTrue(pending.waitForExistence(timeout: 8))
        pending.tap()
        let action = app.buttons[discard ? "disarm-and-discard" : "disarm-and-edit"]
        XCTAssertTrue(action.waitForExistence(timeout: 4))
        action.tap()
        if discard {
            let alert = app.alerts["Disarm and discard?"]
            XCTAssertTrue(alert.waitForExistence(timeout: 4))
            alert.buttons["Discard"].tap()
        }
        let retry = app.buttons["retry-pending-amendment-management"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["arm-amendment"].exists)
        XCTAssertEqual(pending.exists, !discard)
        captureEvidence(discard ? "ap12-delete-failure" : "ap12-stage-failure")
        if discard {
            app.terminate()
            app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_DRAFT_FAILURE")
            resume()
            XCTAssertTrue(retry.waitForExistence(timeout: 8))
            XCTAssertFalse(pending.exists)
            XCTAssertFalse(app.buttons["arm-amendment"].exists)
            captureEvidence("ap12-discard-recovery-retry")
        }
        retry.tap()
        XCTAssertTrue(retry.waitForNonExistence(timeout: 8))
        if discard {
            let pencil = app.buttons["amend-route"]
            XCTAssertTrue(pencil.waitForExistence(timeout: 5))
            pencil.tap()
            XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").count, 0)
        } else {
            XCTAssertTrue(app.buttons["arm-amendment"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["arm-amendment"].isEnabled)
        }
        captureEvidence(discard ? "ap12-discard-reconciled" : "ap12-stage-retried")
    }

    @MainActor
    func testAcceptedInspectionPreservesOriginalDestinationReportAndUndo() throws {
        let app = try launchPendingAmendmentForManagement()
        let pending = app.buttons["pending-amendment-pencil"]
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        pending.tap()
        let report = app.buttons["report-original-destination"]
        tapAmendmentControl(report, in: console)
        let keep = app.buttons["keep-pending-amendment"]
        XCTAssertTrue(keep.waitForExistence(timeout: 4))
        keep.tap()
        tapAmendmentControl(report, in: console)
        let confirm = app.buttons["confirm-pending-amendment-management"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 4))
        confirm.tap()
        let retry = app.buttons["retry-pending-amendment-management"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8))
        XCTAssertTrue(pending.exists)
        captureEvidence("ap12-original-report-failure")
        retry.tap()
        XCTAssertTrue(pending.waitForNonExistence(timeout: 8))
        closeStartChecklist(in: app)
        let undo = app.buttons["undo-reach"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        undo.tap()
        XCTAssertTrue(pending.waitForExistence(timeout: 8))
        captureEvidence("ap12-original-report-undone")
    }

    @MainActor
    func testAcceptedAmendmentWithLargerText() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Deferred Larger Text variant on iPad; requires explicit authorization")
        try verifyPendingAmendmentManagement(landscape: false, largerText: true)
    }

    @MainActor
    func testAcceptedAmendmentVoiceOver() throws {
        try verifyPendingAmendmentManagement(landscape: false, voiceOver: true)
    }

    @MainActor
    private func verifyPendingAmendmentManagement(
        landscape: Bool, largerText: Bool = false, voiceOver: Bool = false
    ) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPendingAmendmentForManagement(landscape: landscape,
            preferredContentSize: largerText ? "UICTContentSizeCategoryAccessibilityXXXL" : nil)
        let prefix = "ap12"
        let pencil = app.buttons["pending-amendment-pencil"]
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let originalFrame = map.frame
        let identify = app.buttons["waypoint-identified"]
        XCTAssertEqual(identify.label, "Identify departure point")
        captureEvidence(prefix + "-protected-cockpit")
        pencil.tap()
        XCTAssertTrue(console.waitForExistence(timeout: 5))
        XCTAssertEqual(map.frame, originalFrame)
        XCTAssertFalse(app.buttons["arm-amendment"].exists)
        XCTAssertFalse(app.buttons["toggle-amendment-plotting"].exists)
        captureEvidence(prefix + "-armed-inspection")
        let first = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        let acceptedValue = first.value as? String
        tapAmendmentControl(first, in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(app.descendants(matching: .any)["accepted-amendment-values"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(app.pickerWheels.count, 0)
        XCTAssertFalse(app.buttons["save-amendment-leg-values"].exists)
        XCTAssertTrue(app.staticTexts["087°"].exists)
        captureEvidence(prefix + "-accepted-values")
        if voiceOver {
            try captureArmSpeech(required: ["Read-only", "Magnetic heading", "Leg time"],
                                 name: "Accepted values", prefix: "AP12")
        }
        tapChartPanelControl(app.buttons["close-accepted-amendment-leg"], in: panel)
        let edit = app.buttons["disarm-and-edit"]
        assertPendingTapTarget(edit)
        if voiceOver {
            try captureArmSpeech(required: ["Disarm and edit", "Disarm and discard"], name: "Armed inspection", prefix: "AP12")
        }
        edit.tap()
        let retry = app.buttons["retry-pending-amendment-management"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8))
        XCTAssertTrue(pencil.exists, "Failed cancellation must keep Armed")
        XCTAssertFalse(app.buttons["arm-amendment"].exists)
        captureEvidence(prefix + "-disarm-failure")
        retry.tap()
        let arm = app.buttons["arm-amendment"]
        XCTAssertTrue(arm.waitForExistence(timeout: 8))
        XCTAssertTrue(arm.isEnabled)
        XCTAssertFalse(pencil.exists)
        XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch.value as? String, acceptedValue)
        captureEvidence(prefix + "-preserved-preparation")
        arm.tap()
        XCTAssertTrue(pencil.waitForExistence(timeout: 8))
        pencil.tap()
        let discard = app.buttons["disarm-and-discard"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        let alert = app.alerts["Disarm and discard?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 4))
        captureEvidence(prefix + "-discard-confirmation")
        alert.buttons["Keep armed"].tap()
        tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch, in: console)
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        tapChartPanelControl(app.buttons["close-accepted-amendment-leg"], in: panel)
        captureEvidence(prefix + "-kept-armed")
        discard.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 4))
        alert.buttons["Discard"].tap()
        XCTAssertTrue(pencil.waitForNonExistence(timeout: 8))
        XCTAssertTrue(console.waitForNonExistence(timeout: 5))
        XCTAssertEqual(identify.label.lowercased(), "report destination identified")
        captureEvidence(prefix + "-discarded-cockpit")
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE")
        app.launchForTesting()
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 8))
        app.buttons["Continue Flight"].tap()
        dismissCockpitSidebar(in: app)
        XCTAssertFalse(pencil.exists)
        app.buttons["amend-route"].tap()
        XCTAssertTrue(console.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").count, 0)
        captureEvidence(prefix + "-discard-recovered")
    }

    @MainActor
    func testPendingAmendmentDepartureUsesNormalReportControls() throws {
        let app = try launchPendingAmendmentForManagement()
        let pendingPencil = app.buttons["pending-amendment-pencil"]
        pendingPencil.tap()
        XCTAssertTrue(app.descendants(matching: .any)["route-amendment-console"].firstMatch.waitForExistence(timeout: 4))
        pendingPencil.tap()
        let identify = app.buttons["waypoint-identified"]
        XCTAssertEqual(identify.label, "Identify departure point")
        captureEvidence("262 departure before identification")
        identify.tap()
        let reached = app.buttons["waypoint-reached"]
        XCTAssertTrue(reached.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["departure-point-identified"].exists)
        assertPhoneActionAlignment(in: app, actionIdentifier: "waypoint-reached", hasDepartureNotice: true)
        captureEvidence("262 departure identified")
        reached.tap()
        XCTAssertTrue(pendingPencil.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Report original destination reached?"].exists)
        let amendedIdentify = app.buttons["waypoint-identified"]
        XCTAssertTrue(amendedIdentify.waitForExistence(timeout: 5))
        XCTAssertNotEqual(amendedIdentify.label, "Identify departure point")
        captureAmendmentState("209-actual-departure-active", in: app)
        closeStartChecklist(in: app)
        let amend = app.buttons["flying-amendment-pencil"]
        XCTAssertTrue(amend.waitForExistence(timeout: 5))
        amend.tap()
        XCTAssertTrue(app.descendants(matching: .any)["route-amendment-console"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testCompactPendingAmendmentConfirmationAtLargerText() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "iPhone only")
        let app = try launchPendingAmendmentForManagement(
            preferredContentSize: "UICTContentSizeCategoryAccessibilityM"
        )
        app.buttons["pending-amendment-pencil"].tap()
        let report = app.buttons["report-original-destination"]
        XCTAssertTrue(report.waitForExistence(timeout: 5))
        report.tap()
        let keep = app.buttons["keep-pending-amendment"]
        let commit = app.buttons["confirm-pending-amendment-management"]
        XCTAssertTrue(keep.waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Report original destination reached?"].exists)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Ramat")).firstMatch.exists)
        XCTAssertTrue(keep.isHittable)
        XCTAssertTrue(commit.isHittable)
        captureAmendmentState("209-larger-text-original-destination", in: app)
        keep.tap()
        XCTAssertTrue(app.buttons["pending-amendment-pencil"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testReplacementReviewPreservesManualCameraAcrossPresentationChanges() throws {
        try verifyReplacementReviewCamera(landscape: false)
    }

    @MainActor
    func testReplacementReviewPreservesManualCameraInIPadLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape only")
        try verifyReplacementReviewCamera(landscape: true)
    }

    @MainActor
    private func verifyReplacementReviewCamera(landscape: Bool) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPendingAmendmentForManagement(landscape: landscape, captureCamera: true)
        let pendingPencil = app.buttons["pending-amendment-pencil"]
        func openReplacement() {
            pendingPencil.tap()
            XCTAssertTrue(app.descendants(matching: .any)["route-amendment-console"].firstMatch.waitForExistence(timeout: 4))
        }
        func captureCameraState(_ name: String, in app: XCUIApplication) {
            captureEvidence(name)
        }
        openReplacement()
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let initial = try settledCameraValues(of: map)
        // Reference iPad can start at the map's maximum zoom; zoom out in that case.
        map.pinch(withScale: initial[2] >= 12 ? 0.7 : 1.4, velocity: initial[2] >= 12 ? -1 : 1)
        map.rotate(.pi / 10, withVelocity: 1)
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.7))
            .press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)))
        let manual = try settledCameraValues(of: map)
        XCTAssertEqual(manual[5], 1, "Gestures must claim camera ownership")
        XCTAssertNotEqual(initial[0], manual[0], "Pan must change the observed center")
        XCTAssertNotEqual(initial[2], manual[2], "Pinch must change the observed zoom")
        XCTAssertNotEqual(initial[3], manual[3], "Rotation must change the observed bearing")
        captureCameraState("r2-manual-camera", in: app)

        pendingPencil.tap()
        XCTAssertTrue(pendingPencil.waitForExistence(timeout: 4))
        assertCamera(manual, remainsOn: map)
        captureCameraState("r2-hidden-camera", in: app)
        openReplacement()
        assertCamera(manual, remainsOn: map)
        captureCameraState("r2-reopened-camera", in: app)

        app.buttons.matching(identifier: "edit-amendment-leg").firstMatch.tap()
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        assertCamera(manual, remainsOn: map)
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.7)))
        let editorCamera = try settledCameraValues(of: map)
        XCTAssertNotEqual(manual[0], editorCamera[0], "Map remains pannable beside the editor")
        captureCameraState("r2-editor-camera", in: app)
        tapChartPanelControl(app.buttons["close-accepted-amendment-leg"], in: panel)
        XCTAssertTrue(panel.waitForNonExistence(timeout: 4))
        assertCamera(editorCamera, remainsOn: map)
        captureCameraState("r2-editor-closed-camera", in: app)
    }

    @MainActor
    private func cameraValues(of map: XCUIElement) throws -> [Double] {
        let value = try XCTUnwrap(map.value as? String)
        let components = value.split(separator: "|").compactMap { Double($0) }
        XCTAssertEqual(components.count, 6, "Expected center latitude/longitude, zoom, bearing, pitch and ownership: \(value)")
        guard components.count == 6 else { throw NSError(domain: "CameraFixture", code: 1) }
        return components
    }

    @MainActor
    private func settledCameraValues(of map: XCUIElement) throws -> [Double] {
        var last = try cameraValues(of: map)
        var stableSince = Date()
        let settled = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            guard let current = try? self.cameraValues(of: map) else { return false }
            if zip(current, last).contains(where: { abs($0 - $1) > 0.000001 }) {
                last = current
                stableSince = Date()
            }
            return Date().timeIntervalSince(stableSince) >= 0.6
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 6), .completed, "Wait for actual gesture deceleration to finish")
        return try cameraValues(of: map)
    }

    @MainActor
    private func assertCamera(_ expected: [Double], remainsOn map: XCUIElement) {
        // Observe beyond the next run-loop/layout pass so an asynchronously scheduled fit fails.
        let deadline = Date().addingTimeInterval(1)
        let stable = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            guard let actual = try? self.cameraValues(of: map) else { return false }
            for (a, b) in zip(actual, expected) { XCTAssertEqual(a, b, accuracy: 0.000001) }
            return Date() >= deadline
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [stable], timeout: 4), .completed)
        let attachment = XCTAttachment(string: "Expected camera: \(expected)\nObserved: \(map.value ?? "missing")")
        attachment.name = "R2 retained MapLibre camera"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func launchPendingAmendmentForManagement(
        landscape: Bool = false, preferredContentSize: String? = nil, captureCamera: Bool = false
    ) throws -> XCUIApplication {
        var environment = [
            "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": "armed",
            "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_MANAGEMENT_FAILURE": "1"
        ]
        if captureCamera { environment["NAVIGATION_FLIGHT_UI_TEST_CAMERA"] = "1" }
        let app = launchCockpit(
            planData: try crossingAmendmentPlanData(),
            preferredContentSizeCategory: preferredContentSize,
            fixtureEnvironment: environment
        )
        if landscape {
            XCUIDevice.shared.orientation = .landscapeLeft
            let rotated = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                app.frame.width > app.frame.height
            }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [rotated], timeout: 5), .completed)
        }
        startAmendmentFixture(in: app)
        XCTAssertTrue(app.buttons["pending-amendment-pencil"].waitForExistence(timeout: 8))
        return app
    }

    @MainActor
    func testD052VoiceOverAdjustsHeadingAndTime() throws {
        continueAfterFailure = true
        let voiceOver = XCUIDevice.shared.voiceOverService
        let wasEnabled = voiceOver.isEnabled
        if wasEnabled { try voiceOver.disable() }
        defer {
            if wasEnabled && !voiceOver.isEnabled { try? voiceOver.enable() }
            if !wasEnabled && voiceOver.isEnabled { try? voiceOver.disable() }
        }
        let app = try launchPartialAmendment(fixture: "A-progress")
        app.buttons["amend-route"].tap()
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").element(boundBy: 1), in: console)
        try UITestLaunchPolicy.requireDeferred()
        try voiceOver.enable()
        var speech: [String] = []
        var adjustedHeading = false
        var adjustedMinutes = false
        var adjustedSeconds = false
        for _ in 0..<70 {
            let utterance = try voiceOver.moveForward().utterance
            speech.append(utterance)
            if utterance.localizedCaseInsensitiveContains("Magnetic heading"),
               utterance.localizedCaseInsensitiveContains("adjustable"), !adjustedHeading {
                app.swipeUp()
                let changed = try voiceOver.currentSpeech().utterance
                speech.append(changed)
                XCTAssertTrue(changed.contains("177"), changed)
                adjustedHeading = true
            } else if utterance.localizedCaseInsensitiveContains("Leg time minutes"),
                      utterance.localizedCaseInsensitiveContains("adjustable"), !adjustedMinutes {
                app.swipeUp()
                speech.append(try voiceOver.currentSpeech().utterance)
                adjustedMinutes = true
            } else if utterance.localizedCaseInsensitiveContains("Leg time seconds"),
                      utterance.localizedCaseInsensitiveContains("adjustable"), !adjustedSeconds {
                app.swipeUp()
                speech.append(try voiceOver.currentSpeech().utterance)
                adjustedSeconds = true
            }
            if adjustedHeading && adjustedMinutes && adjustedSeconds { break }
        }
        let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
        attachment.name = "D05.2 actual VoiceOver adjustments"
        attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertTrue(adjustedHeading && adjustedMinutes && adjustedSeconds)
        captureAmendmentState("d052-voiceover-adjusted", in: app)
        try voiceOver.disable()
        let heading = app.descendants(matching: .any)["amendment-field-heading"].firstMatch
        XCTAssertEqual(heading.value as? String, "177 degrees")
        XCTAssertEqual(app.staticTexts["amendment-duration-readout"].label, "Leg time, 03 minutes, 16 seconds")
    }

    @MainActor
    func testManualAmendmentVoiceOverNamesFlightTimeFieldsInOrder() throws {
        let voiceOver = XCUIDevice.shared.voiceOverService
        let wasEnabled = voiceOver.isEnabled
        if wasEnabled { try voiceOver.disable() }
        defer {
            if wasEnabled && !voiceOver.isEnabled { try? voiceOver.enable() }
            if !wasEnabled && voiceOver.isEnabled { try? voiceOver.disable() }
        }

        let app = try launchManualAmendmentReview()
        let console = app.descendants(matching: .any)["route-amendment-console"]
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch, in: console)
        XCTAssertTrue(panel.waitForExistence(timeout: 4))

        selectAmendmentWheel("heading", value: "001°", in: app, panel: panel)
        try UITestLaunchPolicy.requireDeferred()
        try voiceOver.enable()
        var speech: [String] = []
        if let current = try? voiceOver.currentSpeech().utterance { speech.append(current) }
        for _ in 0..<38 {
            let utterance = try voiceOver.moveForward().utterance
            speech.append(utterance)
            if utterance.localizedCaseInsensitiveContains("Leg time seconds"),
               utterance.localizedCaseInsensitiveContains("adjustable") { break }
        }

        let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
        attachment.name = "Manual amendment VoiceOver speech"
        attachment.lifetime = .keepAlways
        add(attachment)

        let minutes = try XCTUnwrap(speech.firstIndex {
            $0.localizedCaseInsensitiveContains("Leg time minutes") && $0.localizedCaseInsensitiveContains("adjustable")
        })
        let seconds = try XCTUnwrap(speech.firstIndex {
            $0.localizedCaseInsensitiveContains("Leg time seconds") && $0.localizedCaseInsensitiveContains("adjustable")
        })
        XCTAssertLessThan(minutes, seconds)
        let spoken = speech.joined(separator: " ")
        XCTAssertTrue(spoken.localizedCaseInsensitiveContains("Magnetic heading"))
        XCTAssertTrue(spoken.localizedCaseInsensitiveContains("degree") || spoken.contains("°"))
        XCTAssertTrue(spoken.localizedCaseInsensitiveContains("Not set"))
        XCTAssertTrue(spoken.localizedCaseInsensitiveContains("Adjustable"))
        XCTAssertTrue(spoken.localizedCaseInsensitiveContains("Clear magnetic heading"))
        captureAmendmentState("ap04-voiceover-heading", in: app)
    }

    @MainActor
    func testD052PrimaryControlsAndNorthCrossing() throws {
        let app = try launchPartialAmendment(fixture: "A-progress-heading")
        app.buttons["amend-route"].tap()
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").element(boundBy: 1), in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        let heading = app.descendants(matching: .any)["amendment-field-heading"].firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 4))
        XCTAssertEqual(heading.value as? String, "Not set")
        heading.tap()
        XCTAssertEqual(heading.value as? String, "Not set", "Touching the dial cannot enter north")
        XCTAssertTrue(app.pickers["amendment-field-minutes"].exists)
        XCTAssertTrue(app.pickers["amendment-field-seconds"].exists)
        captureAmendmentState("d052-unset-primary", in: app)
        selectAmendmentHeading(359, in: app, panel: panel)
        selectAmendmentHeading(360, in: app, panel: panel)
        selectAmendmentHeading(1, in: app, panel: panel)
        selectAmendmentHeading(360, in: app, panel: panel)
        selectAmendmentHeading(176, in: app, panel: panel)
        captureAmendmentState("d052-selected-primary", in: app)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        let row = app.buttons.matching(identifier: "edit-amendment-leg").element(boundBy: 1)
        XCTAssertTrue((row.value as? String ?? "").contains("176°, leg time 02:15"))
    }

    @MainActor
    func testD052AdaptiveLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyD052Adaptive(landscape: true)
    }

    @MainActor
    func testD052AdaptiveLargerText() throws {
        try verifyD052Adaptive(largerText: true)
    }

    @MainActor
    private func verifyD052Adaptive(landscape: Bool = false, largerText: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPartialAmendment(largerText: largerText, fixture: "A-progress")
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let camera = try settledCameraValues(of: map)
        let originalMapFrame = map.frame
        app.buttons["amend-route"].tap()
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        let row = rows.element(boundBy: 1)
        tapAmendmentControl(row, in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        let heading = app.descendants(matching: .any)["amendment-field-heading"].firstMatch
        let suffix = "\(largerText ? "larger-" : "")\(landscape ? "landscape" : "portrait")"
        captureAmendmentState("d052-adaptive-initial-" + suffix, in: app)
        selectAmendmentHeading(177, in: app, panel: panel)
        captureAmendmentState("d052-adaptive-heading-" + suffix, in: app)
        selectAmendmentWheel("seconds", value: "59", in: app, panel: panel)
        selectAmendmentWheel("minutes", value: "03", in: app, panel: panel)
        stepAmendmentTimeWheel("seconds", forward: true, in: app, panel: panel)
        XCTAssertEqual(app.staticTexts["amendment-duration-readout"].label, "Leg time, 04 minutes, 00 seconds")
        captureAmendmentState("d052-adaptive-time-" + suffix, in: app)
        tapChartPanelControl(app.buttons["check-working-amendment-leg"], in: panel)
        XCTAssertTrue(app.descendants(matching: .any)["amendment-reference-estimate"].waitForExistence(timeout: 4))
        captureAmendmentState("d052-adaptive-check-" + suffix, in: app)
        tapChartPanelControl(app.buttons["check-working-amendment-leg"], in: panel)
        tapChartPanelControl(heading, in: panel, performTap: false)
        XCTAssertEqual(heading.value as? String, "177 degrees")
        tapChartPanelControl(app.buttons["toggle-amendment-cues"], in: panel)
        let note = app.textFields["amendment-field-visualReference"]
        tapChartPanelControl(note, in: panel)
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 4))
        note.typeText("Road junction")
        let keyboardDone = app.buttons["amendment-keyboard-done"]
        tapChartPanelControl(keyboardDone, in: panel, performTap: false)
        captureAmendmentState("d052-adaptive-note-keyboard-" + suffix, in: app)
        tapChartPanelControl(keyboardDone, in: panel)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 4))
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertTrue((row.value as? String ?? "").contains("177°, leg time 04:00"))
        tapAmendmentControl(row, in: console)
        tapChartPanelControl(app.buttons["clear-amendment-minutes"], in: panel)
        XCTAssertEqual(app.staticTexts["amendment-duration-readout"].label, "Leg time, minutes Not set, 00 seconds")
        tapChartPanelControl(app.buttons["clear-amendment-heading"], in: panel)
        app.buttons["amend-route"].tap()
        app.buttons["amend-route"].tap()
        tapChartPanelControl(heading, in: panel, performTap: false)
        XCTAssertEqual(heading.value as? String, "Not set")
        XCTAssertEqual(app.staticTexts["amendment-duration-readout"].label, "Leg time, minutes Not set, 00 seconds")
        tapChartPanelControl(app.buttons["clear-amendment-seconds"], in: panel)
        captureAmendmentState("d052-adaptive-cleared-" + suffix, in: app)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        tapAmendmentControl(rows.firstMatch, in: console)
        tapChartPanelControl(heading, in: panel, performTap: false)
        XCTAssertEqual(heading.value as? String, "087 degrees", "Switching legs must not leak gesture state")
        XCTAssertEqual(map.frame, originalMapFrame)
        assertCamera(camera, remainsOn: map)
    }

    @MainActor
    func testD052SecondsCarryBorrowAndFullBoundary() throws {
        let app = try launchPartialAmendment(fixture: "A-progress")
        app.buttons["amend-route"].tap()
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").element(boundBy: 1), in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        let readout = app.staticTexts["amendment-duration-readout"]
        selectAmendmentWheel("seconds", value: "59", in: app, panel: panel)
        selectAmendmentWheel("minutes", value: "03", in: app, panel: panel)
        XCTAssertEqual(readout.label, "Leg time, 03 minutes, 59 seconds")
        stepAmendmentTimeWheel("seconds", forward: true, in: app, panel: panel)
        XCTAssertEqual(readout.label, "Leg time, 04 minutes, 00 seconds")
        captureAmendmentState("d052-seconds-carry", in: app)
        stepAmendmentTimeWheel("seconds", forward: false, in: app, panel: panel)
        XCTAssertEqual(readout.label, "Leg time, 03 minutes, 59 seconds")
        selectAmendmentWheel("minutes", value: "59", in: app, panel: panel)
        stepAmendmentTimeWheel("seconds", forward: true, in: app, panel: panel)
        XCTAssertEqual(readout.label, "Leg time, 00 minutes, 00 seconds")
        XCTAssertTrue(app.staticTexts["amendment-error-duration"].exists)
        captureAmendmentState("d052-duration-zero-boundary", in: app)
        stepAmendmentTimeWheel("seconds", forward: false, in: app, panel: panel)
        XCTAssertEqual(readout.label, "Leg time, 59 minutes, 59 seconds")
        XCTAssertFalse(app.staticTexts["amendment-error-duration"].exists)
        captureAmendmentState("d052-reverse-boundary", in: app)
    }

    @MainActor
    func testManualAmendmentTimeWheelsEnforceRange() throws {
        try verifyTimeWheels()
    }

    @MainActor
    func testLegTimeWheelsInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyTimeWheels(landscape: true)
    }

    @MainActor
    func testLegTimeWheelsWithLargerText() throws {
        try verifyTimeWheels(largerText: true)
    }

    @MainActor
    func testLegacyAcceptedLegTimeRemainsUntilWheelEdit() throws {
        let app = try launchPartialAmendment(fixture: "A-progress", legacyDuration: true)
        app.buttons["amend-route"].tap()
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let row = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        XCTAssertTrue((row.value as? String ?? "").contains("087°, leg time 90:00"))
        tapAmendmentControl(row, in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        let minutes = app.pickers["amendment-field-minutes"].pickerWheels.firstMatch
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "90"))
        captureAmendmentState("ap05-legacy-accepted", in: app)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertTrue((row.value as? String ?? "").contains("087°, leg time 90:00"))
        tapAmendmentControl(row, in: console)
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "90"))
        selectAmendmentWheel("minutes", value: "59", in: app, panel: panel)
        XCTAssertEqual(app.pickers["amendment-field-seconds"].pickerWheels.firstMatch.value as? String, timeWheelValue("seconds", "00"))
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertTrue((row.value as? String ?? "").contains("087°, leg time 59:00"))
    }

    private func timeWheelValue(_ component: String, _ raw: String) -> String {
        if raw == "Not set" { return "Leg time \(component), Not set" }
        guard let value = Int(raw) else { return raw }
        return "Leg time \(component), \(value) \(component)"
    }

    @MainActor
    private func selectAmendmentWheel(_ field: String, value: String, in app: XCUIApplication,
                                      panel: XCUIElement) {
        if field == "heading" {
            selectAmendmentHeading(Int(value.replacingOccurrences(of: "°", with: "")) ?? 360, in: app, panel: panel)
            return
        }
        let wheel = app.pickers["amendment-field-\(field)"].pickerWheels.firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 4))
        tapChartPanelControl(wheel, in: panel, performTap: false)
        // XCTest's value search traverses repeated rows. Enter the numeric cycle
        // with a real one-row gesture so fixture setup cannot introduce carries.
        if wheel.value as? String == timeWheelValue(field, "Not set") {
            stepAmendmentTimeWheel(field, forward: true, in: app, panel: panel)
        }
        if wheel.value as? String != timeWheelValue(field, value) {
            wheel.adjust(toPickerWheelValue: timeWheelValue(field, value))
        }
        let settled = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            (wheel.value as? String) == self.timeWheelValue(field, value)
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 4), .completed)
    }

    @MainActor
    private func stepAmendmentTimeWheel(_ field: String, forward: Bool, in app: XCUIApplication,
                                        panel: XCUIElement) {
        let wheel = app.pickers["amendment-field-\(field)"].pickerWheels.firstMatch
        tapChartPanelControl(wheel, in: panel, performTap: false)
        stepTimeWheel(wheel, forward: forward)
    }

    @MainActor
    private func stepTimeWheel(_ wheel: XCUIElement, forward: Bool) {
        // UIKit exposes the full picker height beyond the clipped viewport.
        // Width follows the shared scaled metric without including those rows.
        let rowHeight = max(44, wheel.frame.width / 110 * 44)
        let start = wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: forward ? -rowHeight : rowHeight)),
                    withVelocity: XCUIGestureVelocity(rawValue: rowHeight), thenHoldForDuration: 0.5)
    }

    @MainActor
    private func selectAmendmentHeading(_ value: Int, in app: XCUIApplication, panel: XCUIElement) {
        let heading = app.descendants(matching: .any)["amendment-field-heading"].firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 4))
        tapChartPanelControl(heading, in: panel, performTap: false)
        selectMagneticHeading(value, control: heading)
    }

    @MainActor
    private func selectMagneticHeading(_ value: Int, control heading: XCUIElement) {
        let current = Int((heading.value as? String ?? "").prefix(3)) ?? 360
        var delta = ((value - current + 540) % 360) - 180
        while delta != 0 {
            let step = min(60, max(-60, delta))
            let frame = heading.frame
            // AX bounds follow the upper arc's hit shape, not its enclosing view.
            let radius = frame.width / 2 - 10
            let centerY = frame.height
            let radians = Double(-step) * .pi / 180
            let start = heading.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.width / 2, dy: centerY - radius))
            let end = heading.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.width / 2 + sin(radians) * radius,
                                     dy: centerY - cos(radians) * radius))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.5)
            delta -= step
        }
        XCTAssertEqual(heading.value as? String, String(format: "%03d degrees", value))
    }

    @MainActor
    private func verifyTimeWheels(landscape: Bool = false, largerText: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPartialAmendment(largerText: largerText, fixture: "A-progress-heading")
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let before = map.frame
        let camera = try settledCameraValues(of: map)
        let pencil = app.buttons["amend-route"]
        pencil.tap()
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let row = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        tapAmendmentControl(row, in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        let minutes = app.pickers["amendment-field-minutes"].pickerWheels.firstMatch
        let seconds = app.pickers["amendment-field-seconds"].pickerWheels.firstMatch
        let heading = app.descendants(matching: .any)["amendment-field-heading"].firstMatch
        let done = app.buttons["save-amendment-leg-values"]
        let suffix = "\(largerText ? "larger-" : "")\(landscape ? "landscape" : "portrait")"
        XCTAssertTrue(minutes.waitForExistence(timeout: 4))
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "Not set"))
        XCTAssertEqual(seconds.value as? String, timeWheelValue("seconds", "Not set"))
        XCTAssertEqual(heading.value as? String, "087 degrees")
        captureAmendmentState("ap05-untouched-" + suffix, in: app)
        tapChartPanelControl(done, in: panel)
        XCTAssertTrue((row.value as? String ?? "").contains("087°, leg time Not set"))
        tapAmendmentControl(row, in: console)
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "Not set"))
        selectAmendmentWheel("seconds", value: "00", in: app, panel: panel)
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "00"))
        XCTAssertTrue(app.staticTexts["amendment-error-duration"].exists)
        captureAmendmentState("ap05-zero-" + suffix, in: app)
        selectAmendmentWheel("seconds", value: "01", in: app, panel: panel)
        XCTAssertFalse(app.staticTexts["amendment-error-duration"].exists)
        captureAmendmentState("ap05-one-second-" + suffix, in: app)
        selectAmendmentWheel("seconds", value: "59", in: app, panel: panel)
        selectAmendmentWheel("minutes", value: "59", in: app, panel: panel)
        captureAmendmentState("d052-ceiling-" + suffix, in: app)
        tapChartPanelControl(done, in: panel)
        XCTAssertTrue((row.value as? String ?? "").contains("087°, leg time 59:59"))
        tapAmendmentControl(row, in: console)
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "59"))
        XCTAssertEqual(seconds.value as? String, timeWheelValue("seconds", "59"))
        XCTAssertEqual(heading.value as? String, "087 degrees")
        tapChartPanelControl(app.buttons["clear-amendment-minutes"], in: panel)
        tapChartPanelControl(done, in: panel)
        tapAmendmentControl(row, in: console)
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "Not set"))
        XCTAssertEqual(seconds.value as? String, timeWheelValue("seconds", "59"))
        captureAmendmentState("ap05-partial-" + suffix, in: app)
        selectAmendmentWheel("seconds", value: "01", in: app, panel: panel)
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "Not set"))
        pencil.tap()
        pencil.tap()
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "Not set"))
        XCTAssertEqual(seconds.value as? String, timeWheelValue("seconds", "01"))
        tapChartPanelControl(app.buttons["clear-amendment-seconds"], in: panel)
        XCTAssertEqual(minutes.value as? String, timeWheelValue("minutes", "Not set"))
        XCTAssertEqual(seconds.value as? String, timeWheelValue("seconds", "Not set"))
        captureAmendmentState("ap05-cleared-" + suffix, in: app)
        tapChartPanelControl(done, in: panel)
        XCTAssertTrue((row.value as? String ?? "").contains("087°, leg time Not set"))
        XCTAssertFalse(app.buttons["arm-amendment"].isEnabled)
        XCTAssertEqual(map.frame, before)
        assertCamera(camera, remainsOn: map)
        // The next allowed edit works after both nondestructive exits.
        tapAmendmentControl(row, in: console)
        selectAmendmentWheel("seconds", value: "01", in: app, panel: panel)
        tapChartPanelControl(done, in: panel)
        XCTAssertTrue((row.value as? String ?? "").contains("087°, leg time 00:01"))
    }

    @MainActor
    func testManualAmendmentEntersCuesAndChecksWithoutChangingPilotValues() throws {
        let app = try launchManualAmendmentReview()
        let iPad = app.frame.width > 700
        let console = app.descendants(matching: .any)["route-amendment-console"]
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        let edit = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        let save = app.buttons["save-amendment-leg-values"]
        let cancel = app.buttons["save-amendment-leg-values"]
        let eta = app.staticTexts["amendment-leg-planned"].label
        captureAmendmentState("manual-review-portrait", in: app)

        openAmendmentCheck(in: app, console: console)
        let estimate = app.descendants(matching: .any)["amendment-reference-estimate"]
        XCTAssertTrue(estimate.waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["amendment-estimate-course-guidance"].exists)
        XCTAssertTrue(app.staticTexts["Not set"].firstMatch.exists)
        captureAmendmentState("manual-blank-check", in: app)
        tapChartPanelControl(cancel, in: panel)

        tapAmendmentControl(edit, in: console)
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        captureAmendmentState("manual-cue-editor-top", in: app)
        tapChartPanelControl(save, in: panel)
        XCTAssertTrue(panel.waitForNonExistence(timeout: 4))
        XCTAssertTrue((edit.value as? String ?? "").contains("Not set"))
        tapAmendmentControl(edit, in: console)
        captureAmendmentState("manual-required-values", in: app)

        let done = app.buttons["amendment-keyboard-done"]
        func type(_ text: String, in fieldName: String) {
            if fieldName == "heading" {
                selectAmendmentHeading(Int(text) ?? 360, in: app, panel: panel)
                return
            }
            if fieldName == "minutes" || fieldName == "seconds" {
                selectAmendmentWheel(fieldName, value: text, in: app, panel: panel)
                return
            }
            let field = app.textFields["amendment-field-\(fieldName)"]
            tapChartPanelControl(field, in: panel)
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 4))
            field.typeText(text)
            XCTAssertEqual(field.value as? String, text)
            XCTAssertTrue(done.isHittable)
            if fieldName == "seconds" { captureAmendmentState("manual-keyboard", in: app) }
            done.tap()
            XCTAssertTrue(done.waitForNonExistence(timeout: 4))
        }
        type("150", in: "heading")
        type("05", in: "minutes")
        type("13", in: "seconds")

        if iPad {
            tapChartPanelControl(app.buttons["toggle-amendment-cues"], in: panel)
            selectCueWheel("altitude", value: "2,500", in: app, panel: panel)
            selectCueWheel("frequencyMHz", value: "123", in: app, panel: panel)
            selectCueWheel("frequencyFraction", value: ".500", in: app, panel: panel)
            type("Road junction", in: "visualReference")

            tapChartPanelControl(app.buttons["inspect-amendment-original"], in: panel)
            XCTAssertTrue(app.staticTexts["Inspect original leg is active"].waitForExistence(timeout: 4))
            captureAmendmentState("manual-inspection", in: app)
            tapChartPanelControl(app.buttons["choose-original-amendment-leg"], in: panel)
            let original = app.buttons.matching(identifier: "choose-amendment-original-row").firstMatch
            XCTAssertFalse(app.buttons.matching(identifier: "choose-amendment-proposed-row").firstMatch.exists)
            tapChartPanelControl(original, in: panel)
            XCTAssertTrue(app.staticTexts["Full planned flight time"].exists)
            captureAmendmentState("manual-original-reference", in: app)
            tapChartPanelControl(app.buttons["close-amendment-original"], in: panel)
            XCTAssertTrue(app.descendants(matching: .any)["amendment-original-summary"].exists)
            XCTAssertEqual(app.textFields["amendment-field-visualReference"].value as? String, "Road junction")
            captureAmendmentState("manual-restored-editor", in: app)
            tapChartPanelControl(app.buttons["toggle-amendment-cues"], in: panel)
        }

        tapChartPanelControl(app.buttons["check-working-amendment-leg"], in: panel)
        XCTAssertTrue(estimate.waitForExistence(timeout: 4))
        XCTAssertTrue(estimate.label.contains("Magnetic course"))
        XCTAssertTrue(estimate.label.contains("No wind"))
        XCTAssertTrue(app.staticTexts["05:13"].firstMatch.exists)
        XCTAssertEqual(app.staticTexts["amendment-leg-planned"].label, eta)
        captureAmendmentState("manual-check-portrait", in: app)

        app.buttons["amend-route"].tap()
        XCTAssertFalse(estimate.exists)
        app.buttons["amend-route"].tap()
        XCTAssertTrue(estimate.waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["150°"].firstMatch.exists)
        if iPad {
            XCTAssertTrue(app.descendants(matching: .any)["amendment-original-summary"].exists)
        }

        tapChartPanelControl(save, in: panel)
        XCTAssertTrue(panel.waitForNonExistence(timeout: 4))
        XCTAssertTrue(edit.value.debugDescription.contains("05:13"))
        captureAmendmentState("manual-saved-review", in: app)
        openAmendmentCheck(in: app, console: console)
        XCTAssertTrue(estimate.waitForExistence(timeout: 4))
        captureAmendmentState("manual-saved-check", in: app)
        tapChartPanelControl(cancel, in: panel)
        if UIDevice.current.userInterfaceIdiom == .pad {
            defer {
                app.terminate()
                XCUIDevice.shared.orientation = .portrait
            }
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch.waitForExistence(timeout: 4))
            captureAmendmentState("manual-review-landscape", in: app)
            tapAmendmentControl(edit, in: console)
            XCTAssertTrue(panel.waitForExistence(timeout: 4))
            captureAmendmentState("manual-editor-landscape", in: app)
        }
    }

    @MainActor
    private func tapChartPanelControl(
        _ element: XCUIElement, in panel: XCUIElement, performTap: Bool = true, beforeTap: () -> Void = {}
    ) {
        let nestedViewport = panel.scrollViews.firstMatch
        let viewport = nestedViewport.exists ? nestedViewport : panel
        let app = XCUIApplication()
        let keyboard = app.keyboards.firstMatch
        var visibleFrame = viewport.frame
        if keyboard.exists {
            // Native AX can include clipped scroll bounds behind the keyboard.
            // Use the measured keyboard/accessory boundary for real touch input.
            let accessory = app.otherElements["CenterPageView"].firstMatch
            let keyboardTop = min(keyboard.frame.minY, accessory.exists ? accessory.frame.minY : keyboard.frame.minY)
            visibleFrame.size.height = max(1, min(visibleFrame.maxY, keyboardTop) - visibleFrame.minY)
        }
        func scroll(down: Bool, distance: CGFloat? = nil) {
            // Large flicks overshoot controls in the compact accessibility viewport.
            // Move toward the measured target and hold briefly to avoid deceleration.
            let points = min(130, visibleFrame.height * 0.4, max(32, distance ?? 130))
            let fraction = points / max(1, viewport.frame.height)
            let visibleStartY = visibleFrame.minY + visibleFrame.height * (down ? 0.2 : 0.8)
            let startY = (visibleStartY - viewport.frame.minY) / max(1, viewport.frame.height)
            // Stay in the panel's 16pt content inset, outside the full-width dial.
            let start = viewport.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: startY))
            let end = viewport.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: startY + (down ? fraction : -fraction)))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        for _ in 0..<40 {
            if !element.exists {
                // Native wheel children may be materialized only after scrolling into view.
                scroll(down: false)
                continue
            }
            let frame = element.frame
            let isCompass = element.identifier == "amendment-field-heading"
            let target = CGPoint(x: frame.midX, y: isCompass ? frame.minY + 10 : frame.midY)
            let visibleBounds = visibleFrame.insetBy(dx: 0, dy: 3)
            let visible = element.identifier == "amendment-keyboard-done"
                ? visibleBounds.contains(frame)
                : visibleBounds.contains(target)
            let isPinnedAction = ["save-amendment-leg-values", "check-working-amendment-leg", "close-accepted-amendment-leg"].contains(element.identifier)
            let inFooter = isPinnedAction && frame.minY >= viewport.frame.maxY && frame.maxY <= panel.frame.maxY
            if inFooter, !frame.isEmpty {
                // Native AX may report a pinned sibling as outside the scroll view.
                // Its measured center remains a visible hit target; assert the resulting action.
                beforeTap()
                if performTap { element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
                return
            }
            if element.isHittable, visible {
                beforeTap()
                if performTap { element.tap() }
                return
            }
            if isCompass, visible, !frame.isEmpty {
                // Its adjustable AX element covers the whole dial, while touch
                // intentionally belongs only to the visible upper arc.
                beforeTap()
                if performTap {
                    element.coordinate(withNormalizedOffset: .zero)
                        .withOffset(CGVector(dx: target.x - frame.minX, dy: target.y - frame.minY)).tap()
                }
                return
            }
            if element.elementType == .button, element.isEnabled, !frame.isEmpty,
               visibleFrame.insetBy(dx: 0, dy: 3).contains(frame) {
                // Native AX can report visible scroll-content buttons unhittable.
                // Direct device checks verified this measured-center path; callers
                // still assert the action's resulting state.
                beforeTap()
                if performTap { element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
                return
            }
            let down = element.exists && target.y < visibleFrame.midY
            // Scroll beside the wheel, so revealing it never selects a heading.
            scroll(down: down, distance: abs(target.y - visibleFrame.midY))
        }
        let hierarchy = XCTAttachment(string: panel.debugDescription)
        hierarchy.name = "Chart panel reveal failure hierarchy"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        captureEvidence("Chart panel reveal failure")
        XCTFail("Could not reveal chart panel control: \(element), panel: \(viewport.frame)")
    }

    @MainActor
    func testManualAmendmentChartSelectsLegsAndDisambiguatesTheirRoles() throws {
        let app = try launchManualAmendmentReview()
        guard app.frame.width > 700 else { throw XCTSkip("These chart coordinates use the canonical iPad fixture.") }
        let map = app.descendants(matching: .any)["aviation-map"]
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        func tapMap(x: CGFloat, y: CGFloat) {
            map.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
        }

        tapMap(x: 0.51, y: 0.815)
        let heading = app.descendants(matching: .any)["amendment-field-heading"].firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 4))
        XCTAssertEqual(panel.scrollViews.firstMatch.frame.width, 390, accuracy: 1)
        XCTAssertEqual(panel.scrollViews.firstMatch.frame.minX, 20, accuracy: 1)
        captureAmendmentState("manual-editor-chart", in: app)
        selectAmendmentHeading(87, in: app, panel: panel)
        XCTAssertEqual(heading.value as? String, "087 degrees")
        tapMap(x: 0.18, y: 0.75)
        XCTAssertTrue(heading.exists)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)

        let rowsBefore = app.buttons.matching(identifier: "edit-amendment-leg").allElementsBoundByIndex.map(\.label)
        tapMap(x: 0.426, y: 0.78)
        XCTAssertFalse(panel.exists)
        XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").allElementsBoundByIndex.map(\.label), rowsBefore)
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch, in: console)
        tapChartPanelControl(app.buttons["inspect-amendment-original"], in: panel)
        XCTAssertTrue(app.staticTexts["Inspect original leg is active"].waitForExistence(timeout: 4))
        tapChartPanelControl(app.buttons["choose-original-amendment-leg"], in: panel)
        let originals = app.buttons.matching(identifier: "choose-amendment-original-row")
        XCTAssertTrue(originals.firstMatch.waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons.matching(identifier: "choose-amendment-proposed-row").firstMatch.exists)
        captureAmendmentState("d04-explicit-original-chooser", in: app)
        originals.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Full planned flight time"].waitForExistence(timeout: 4))
        captureAmendmentState("d04-explicit-original-reference", in: app)
        tapChartPanelControl(app.buttons["close-amendment-original"], in: panel)
        XCTAssertTrue(heading.exists)

    }

    @MainActor
    func testManualAmendmentChooserIdentifiesRepeatedOriginalOccurrences() throws {
        let fixture = try realFlightPlanData(named: "llhz-llib-via-jerusalem")
        var document = try XCTUnwrap(JSONSerialization.jsonObject(with: fixture) as? [String: Any])
        var navigation = try XCTUnwrap(document["navigation"] as? [String: Any])
        var route = try XCTUnwrap(navigation["route"] as? [String: Any])
        var waypoints = try XCTUnwrap(route["waypoints"] as? [[String: Any]])
        waypoints[2]["name"] = waypoints[0]["name"]
        waypoints[3]["name"] = waypoints[1]["name"]
        waypoints[2].removeValue(forKey: "reportingPointReference")
        waypoints[3].removeValue(forKey: "reportingPointReference")
        route["waypoints"] = waypoints
        navigation["route"] = route
        document["navigation"] = navigation
        let execution = try XCTUnwrap(document["execution"] as? [String: Any])
        let legs = try XCTUnwrap(execution["legs"] as? [[String: Any]])
        let firstTiming = try XCTUnwrap(legs[0]["noWind"] as? [String: Any])
        let thirdTiming = try XCTUnwrap(legs[2]["noWind"] as? [String: Any])
        let firstSeconds = try XCTUnwrap(firstTiming["plannedDurationSeconds"] as? Int)
        let thirdSeconds = try XCTUnwrap(thirdTiming["plannedDurationSeconds"] as? Int)
        XCTAssertNotEqual(firstSeconds, thirdSeconds)

        let app = launchCockpit(planData: try JSONSerialization.data(withJSONObject: document))
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        app.buttons["amend-route"].tap()
        chooseAmendmentWaypoint("שפיים", in: app)
        openAmendmentMapInput(in: app)
        app.buttons["Use map center"].tap()
        let console = app.descendants(matching: .any)["route-amendment-console"]
        tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch, in: console)
        tapChartPanelControl(app.buttons["inspect-amendment-original"],
                             in: app.descendants(matching: .any)["amendment-chart-panel"].firstMatch)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        tapChartPanelControl(app.buttons["choose-original-amendment-leg"], in: panel)
        let originals = app.buttons.matching(identifier: "choose-amendment-original-row")
        let first = originals.containing(NSPredicate(format: "label BEGINSWITH %@", "Leg 1 ·")).firstMatch
        let third = originals.containing(NSPredicate(format: "label BEGINSWITH %@", "Leg 3 ·")).firstMatch
        XCTAssertTrue(first.exists)
        XCTAssertTrue(third.exists)
        captureAmendmentState("manual-repeated-original-chooser", in: app)
        tapChartPanelControl(third, in: panel)
        let duration = String(format: "%02d:%02d", thirdSeconds / 60, thirdSeconds % 60)
        XCTAssertTrue(panel.staticTexts[duration].waitForExistence(timeout: 4))
        captureAmendmentState("manual-repeated-original-reference", in: app)
    }

    @MainActor
    func testInheritedAmendmentCuesRemainVisibleAfterDone() throws {
        // Native wheels replace malformed text entry. Inherited custom values remain
        // visible and lossless until a deliberate replacement, covered below.
        try verifyOptionalCues(custom: true)
    }

    @MainActor
    func testOptionalCueWheelsRetainAndClearIndependently() throws {
        try verifyOptionalCues()
    }

    @MainActor
    func testOptionalCueWheelsInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyOptionalCues(landscape: true)
    }

    @MainActor
    func testOptionalCueWheelsWithLargerText() throws {
        try verifyOptionalCues(largerText: true)
    }

    @MainActor
    func testOptionalNoteKeyboardWithLargerText() throws {
        try verifyOptionalCues(largerText: true, noteOnly: true)
    }

    @MainActor
    func testOptionalCueVoiceOverExposesAdjustableUnitsAndClearActions() throws {
        let voiceOver = XCUIDevice.shared.voiceOverService
        let wasEnabled = voiceOver.isEnabled
        let originalContinueAfterFailure = continueAfterFailure
        if wasEnabled { try voiceOver.disable() }
        defer {
            continueAfterFailure = originalContinueAfterFailure
            if !wasEnabled && voiceOver.isEnabled { try? voiceOver.disable() }
            if wasEnabled && !voiceOver.isEnabled { try? voiceOver.enable() }
        }
        let app = try launchPartialAmendment(fixture: "A-progress")
        app.buttons["amend-route"].tap()
        let console = app.descendants(matching: .any)["route-amendment-console"]
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch, in: console)
        tapChartPanelControl(app.buttons["toggle-amendment-cues"], in: panel)
        let altitude = app.pickers["amendment-field-altitude"].pickerWheels.firstMatch
        tapChartPanelControl(altitude, in: panel, performTap: false)
        // Keep assertion failures in Swift control flow so the defer restores
        // the device setting before the next test's ordinary taps.
        continueAfterFailure = true
        try UITestLaunchPolicy.requireDeferred()
        try voiceOver.enable()
        var speech: [String] = []
        if let current = try? voiceOver.currentSpeech().utterance { speech.append(current) }
        for _ in 0..<90 {
            speech.append(try voiceOver.moveForward().utterance)
            let spoken = speech.joined(separator: " ")
            if spoken.contains("Clear frequency") && spoken.contains("Clear altitude") && spoken.contains("Visual-reference note") { break }
        }
        let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
        attachment.name = "AP06 actual VoiceOver cue speech"
        attachment.lifetime = .keepAlways
        add(attachment)
        let spoken = speech.joined(separator: " ").lowercased()
        XCTAssertTrue(spoken.contains("feet msl"))
        XCTAssertTrue(spoken.contains("megahertz"))
        XCTAssertTrue(spoken.contains("adjustable"))
        XCTAssertTrue(spoken.contains("clear altitude"))
        XCTAssertTrue(spoken.contains("clear frequency"))
        XCTAssertTrue(spoken.contains("visual-reference note"))
        captureAmendmentState("ap06-voiceover-cues", in: app)
    }

    @MainActor
    private func selectCueWheel(_ name: String, value: String, in app: XCUIApplication, panel: XCUIElement) {
        let wheel = app.pickers["amendment-field-\(name)"].pickerWheels.firstMatch
        tapChartPanelControl(wheel, in: panel, performTap: false)
        XCTAssertTrue(wheel.exists)
        let spoken = cueWheelValue(name, value)
        wheel.adjust(toPickerWheelValue: spoken)
        let settled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", spoken), object: wheel)
        XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 4), .completed)
        XCTAssertEqual(wheel.value as? String, spoken)
    }

    private func cueWheelValue(_ name: String, _ value: String) -> String {
        if value == "Not set" {
            switch name {
            case "altitude": return "Altitude, feet MSL, Not set"
            case "frequencyMHz": return "Frequency, whole megahertz, Not set"
            default: return "Frequency, fractional megahertz, Not set"
            }
        }
        switch name {
        case "altitude": return value + " feet MSL"
        case "frequencyMHz": return value + " megahertz"
        default: return value + " megahertz fractional channel"
        }
    }

    @MainActor
    private func verifyOptionalCues(
        landscape: Bool = false, largerText: Bool = false, custom: Bool = false, noteOnly: Bool = false
    ) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPartialAmendment(largerText: largerText, fixture: custom ? "A-progress-cues" : "A-progress")
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        app.buttons["amend-route"].tap()
        let console = app.descendants(matching: .any)["route-amendment-console"]
        let row = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        let requiredValues = row.value as? String
        let elapsed = app.staticTexts["amendment-leg-elapsed"].label
        tapAmendmentControl(row, in: console)
        tapChartPanelControl(app.buttons["toggle-amendment-cues"], in: panel)
        if custom {
            let inherited = app.descendants(matching: .any)["amendment-custom-altitude"]
            tapChartPanelControl(inherited, in: panel, performTap: false)
            XCTAssertTrue(inherited.label.contains("2550"))
            let radio = app.descendants(matching: .any)["amendment-custom-frequency"]
            tapChartPanelControl(radio, in: panel, performTap: false)
            XCTAssertTrue(radio.label.contains("122.123456789"))
            captureAmendmentState("ap06-custom-values", in: app)
            tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
            tapAmendmentControl(row, in: console)
            tapChartPanelControl(app.buttons["toggle-amendment-cues"], in: panel)
            tapChartPanelControl(radio, in: panel, performTap: false)
            XCTAssertTrue(radio.exists)
            XCTAssertTrue(radio.label.contains("122.123456789"))
        }
        if !noteOnly {
            selectCueWheel("altitude", value: "2,500", in: app, panel: panel)
            selectCueWheel("frequencyMHz", value: "122", in: app, panel: panel)
            selectCueWheel("frequencyFraction", value: ".525", in: app, panel: panel)
        }
        let suffix = "\(largerText ? "larger-" : "")\(landscape ? "landscape" : "portrait")"
        if !noteOnly { captureAmendmentState("ap06-cue-wheels-" + suffix, in: app) }
        let note = app.textFields["amendment-field-visualReference"]
        tapChartPanelControl(note, in: panel)
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 4))
        note.typeText("Road junction")
        XCTAssertEqual(note.value as? String, "Road junction")
        let keyboardDone = app.buttons["amendment-keyboard-done"]
        tapChartPanelControl(keyboardDone, in: panel, performTap: false)
        XCTAssertGreaterThanOrEqual(keyboardDone.frame.height, 44)
        captureAmendmentState("ap06-note-keyboard-" + suffix, in: app)
        tapChartPanelControl(keyboardDone, in: panel)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 4))
        if noteOnly {
            tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
            XCTAssertTrue(panel.waitForNonExistence(timeout: 4))
            XCTAssertEqual(row.value as? String, requiredValues)
            return
        }
        if !largerText {
            // At maximum text this section cannot fit in one capture. Its
            // controls and keyboard already have their own retained evidence.
            tapChartPanelControl(app.buttons["clear-amendment-note"], in: panel, performTap: false)
            captureAmendmentState("ap06-complete-cues-" + suffix, in: app)
        }
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertTrue(panel.waitForNonExistence(timeout: 4))
        XCTAssertEqual(row.value as? String, requiredValues)
        tapAmendmentControl(row, in: console)
        tapChartPanelControl(app.buttons["toggle-amendment-cues"], in: panel)
        let altitude = app.pickers["amendment-field-altitude"].pickerWheels.firstMatch
        tapChartPanelControl(altitude, in: panel, performTap: false)
        XCTAssertEqual(altitude.value as? String, "2,500 feet MSL")
        let fraction = app.pickers["amendment-field-frequencyFraction"].pickerWheels.firstMatch
        tapChartPanelControl(fraction, in: panel, performTap: false)
        XCTAssertEqual(fraction.value as? String, ".525 megahertz fractional channel")
        tapChartPanelControl(app.buttons["clear-amendment-altitude"], in: panel)
        XCTAssertEqual(altitude.value as? String, cueWheelValue("altitude", "Not set"))
        XCTAssertEqual(fraction.value as? String, ".525 megahertz fractional channel")
        tapChartPanelControl(app.buttons["clear-amendment-frequency"], in: panel)
        XCTAssertEqual(fraction.value as? String, cueWheelValue("frequencyFraction", "Not set"))
        XCTAssertEqual(note.value as? String, "Road junction")
        tapChartPanelControl(app.buttons["clear-amendment-note"], in: panel)
        XCTAssertEqual(note.value as? String, "Landmark note")
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        tapAmendmentControl(row, in: console)
        tapChartPanelControl(app.buttons["toggle-amendment-cues"], in: panel)
        tapChartPanelControl(altitude, in: panel, performTap: false)
        XCTAssertEqual(altitude.value as? String, cueWheelValue("altitude", "Not set"))
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertEqual(row.value as? String, requiredValues)
        XCTAssertEqual(app.staticTexts["amendment-leg-elapsed"].label, elapsed)
        captureAmendmentState("ap06-cleared-" + suffix, in: app)
    }

    @MainActor
    func testManualAmendmentShowsUnavailableEstimate() throws {
        let app = try launchManualAmendmentReview(unavailable: true)
        let console = app.descendants(matching: .any)["route-amendment-console"]
        openAmendmentCheck(in: app, console: console)
        XCTAssertTrue(app.staticTexts["amendment-estimate-unavailable"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.descendants(matching: .any)["amendment-reference-estimate"].exists)
        XCTAssertTrue(app.staticTexts["amendment-estimate-unavailable-guidance"].exists)
        captureAmendmentState("manual-check-unavailable", in: app)
    }

    @MainActor
    func testManualAmendmentReviewSupportsLargerText() throws {
        let app = try launchManualAmendmentReview(contentSize: "UICTContentSizeCategoryAccessibilityM")
        let console = app.descendants(matching: .any)["route-amendment-console"]
        let check = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        XCTAssertGreaterThanOrEqual(check.frame.height, 44)
        tapAmendmentControl(check, in: console) {
            captureAmendmentState("manual-review-larger-text", in: app)
        }
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel) {
            captureAmendmentState("manual-editor-larger-text", in: app)
        }
    }

    @MainActor
    func testAmendmentModeSettingsShowsSelectedPreference() {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = "settings-205-\(UUID().uuidString)"
        app.launchForTesting()
        openSettings(in: app)
        app.buttons["settings-amend-route"].tap()
        let manual = app.buttons["amendment-mode-manual"]
        let assisted = app.buttons["amendment-mode-assisted"]
        XCTAssertTrue(manual.isSelected)
        captureAmendmentState("manual-mode-settings", in: app)
        assisted.tap()
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "selected == true"), object: assisted)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 5), .completed)
    }

    /// Keep the imported execution speed consistent with its planning input so
    /// decoding succeeds while the amendment estimator rounds new durations to zero.
    private func planWithUnavailableAmendmentEstimates(_ data: Data) throws -> Data {
        var document = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var navigation = try XCTUnwrap(document["navigation"] as? [String: Any])
        var parameters = try XCTUnwrap(navigation["parameters"] as? [String: Any])
        let speed = 1_000_000.0
        parameters["planningAirspeedKnots"] = speed
        navigation["parameters"] = parameters
        document["navigation"] = navigation
        var execution = try XCTUnwrap(document["execution"] as? [String: Any])
        var legs = try XCTUnwrap(execution["legs"] as? [[String: Any]])
        for index in legs.indices {
            var timing = try XCTUnwrap(legs[index]["noWind"] as? [String: Any])
            timing["plannedGroundSpeedKnots"] = speed
            legs[index]["noWind"] = timing
        }
        execution["legs"] = legs
        document["execution"] = execution
        return try JSONSerialization.data(withJSONObject: document)
    }

    @MainActor
    private func launchManualAmendmentReview(unavailable: Bool = false, contentSize: String? = nil) throws -> XCUIApplication {
        var plan = try realFlightPlanData(named: "llhz-llib-via-jerusalem")
        if unavailable { plan = try planWithUnavailableAmendmentEstimates(plan) }
        let app = launchCockpit(planData: plan, preferredContentSizeCategory: contentSize)
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        app.buttons["amend-route"].tap()
        chooseAmendmentWaypoint("שפיים", in: app)
        let console = app.descendants(matching: .any)["route-amendment-console"]
        if contentSize == nil {
            app.descendants(matching: .any)["aviation-map"]
                .coordinate(withNormalizedOffset: CGVector(dx: 0.74, dy: 0.43)).tap()
        } else {
            openAmendmentMapInput(in: app)
            app.buttons["Use map center"].tap()
        }
        XCTAssertTrue(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch.waitForExistence(timeout: 4))
        beginAmendmentReturnChoice(in: app)
        chooseAmendmentWaypoint("תל יונה", in: app)
        XCTAssertTrue(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch.waitForExistence(timeout: 4))
        return app
    }

    @MainActor
    private func tapAmendmentControl(
        _ element: XCUIElement, in console: XCUIElement, scrollDown: Bool = true, performTap: Bool = true, requireFullyVisible: Bool = false, beforeTap: () -> Void = {}
    ) {
        let compact = console.frame.width < 430
        for attempt in 0..<14 {
            if element.exists {
                let frame = element.frame
                let viewport = console.frame
                let isReviewRow = element.identifier == "edit-amendment-leg"
                let bottomClearance = compact && !isReviewRow && viewport.height > 150 ? 65.0 : 0.0
                let bottom = viewport.maxY - bottomClearance
                let visible = requireFullyVisible
                    ? frame.minY >= viewport.minY && frame.maxY <= bottom
                    : frame.midY >= viewport.minY && frame.midY < bottom
                if element.isHittable, visible {
                    beforeTap()
                    if performTap { element.tap() }
                    return
                }
                scrollAmendmentConsole(console, down: requireFullyVisible ? frame.maxY > bottom : frame.midY >= bottom)
            } else {
                scrollAmendmentConsole(console, down: attempt < 7 ? scrollDown : !scrollDown)
            }
        }
        XCTFail("Could not reveal amendment control: \(element), console: \(console.frame)")
    }

    @MainActor
    private func scrollAmendmentConsole(_ console: XCUIElement, down: Bool) {
        let upperY = 0.10
        let lowerY = console.frame.height < 150 ? 0.85 : min(0.65, 1 - 55 / console.frame.height)
        let upper = console.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: upperY))
        let lower = console.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: lowerY))
        let start = down ? lower : upper
        let end = down ? upper : lower
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.15)
    }

    @MainActor
    func testRouteAmendmentDraftCanPlotPauseResumeAndRecoverDeparture() throws {
        let app = launchCockpit(
            planData: try realFlightPlanData(named: "llhz-llib-via-jerusalem"),
            progressionPolicy: "manual"
        )
        XCTAssertTrue(app.buttons["amend-route"].exists)
        XCTAssertFalse(app.buttons["amend-route"].isEnabled)
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)

        let pencil = app.buttons["amend-route"]
        let pause = app.buttons["amend-route"]
        let play = app.buttons["amend-route"]
        let map = app.descendants(matching: .any)["aviation-map"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(pencil.frame.width, 44)
        XCTAssertGreaterThanOrEqual(pencil.frame.height, 44)
        let restingMapHeight = map.frame.height
        captureAmendmentState("entry", in: app)
        pencil.tap()
        XCTAssertTrue(app.staticTexts["Choose departure"].waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(pause.frame.width, 44)
        XCTAssertGreaterThanOrEqual(pause.frame.height, 44)
        XCTAssertEqual(map.frame.height, restingMapHeight, accuracy: 1)
        let timer = app.staticTexts["amendment-leg-elapsed"]
        let eta = app.staticTexts["amendment-leg-planned"]
        XCTAssertTrue(timer.isHittable)
        XCTAssertTrue(eta.isHittable)
        let initialTimer = timer.label
        let currentETA = eta.label
        captureAmendmentState("empty", in: app)

        chooseAmendmentWaypoint("שפיים", in: app)
        XCTAssertFalse(app.buttons["toggle-amendment-plotting"].exists)
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.73, dy: 0.43)).tap()
        let selected = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        XCTAssertTrue(selected.waitForExistence(timeout: 3))
        XCTAssertTrue(selected.label.contains("Point 1"))
        XCTAssertTrue(timer.isHittable)
        XCTAssertNotEqual(timer.label, initialTimer)
        XCTAssertEqual(eta.label, currentETA)
        captureAmendmentState("selected", in: app)

        pause.tap()
        XCTAssertTrue(play.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["reached-now"].exists)
        XCTAssertFalse(selected.exists)
        captureAmendmentState("paused", in: app)
        let frequencyPlan = app.buttons["open-frequency-plan"]
        if frequencyPlan.exists {
            frequencyPlan.tap()
        } else {
            app.buttons["planned-now"].tap()
        }
        XCTAssertTrue(app.staticTexts["frequency-plan-title"].waitForExistence(timeout: 3))
        app.buttons["close-frequency-plan"].tap()
        play.tap()
        XCTAssertTrue(selected.waitForExistence(timeout: 3))
        XCTAssertTrue(selected.label.contains("Point 1"))

        openAmendmentMapInput(in: app)
        app.buttons["Move point"].tap()
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.70, dy: 0.55)).tap()
        XCTAssertTrue(selected.waitForExistence(timeout: 3))
        openAmendmentMapInput(in: app)
        app.buttons["Remove point"].tap()
        XCTAssertFalse(selected.exists)
        app.buttons["undo-amendment-plot"].tap()
        XCTAssertTrue(selected.waitForExistence(timeout: 3))

        beginAmendmentReturnChoice(in: app)
        chooseAmendmentWaypoint("תל יונה", in: app)
        XCTAssertFalse(app.buttons["confirm-amendment-rejoin"].exists)
        captureAmendmentState("rejoin", in: app)
        XCTAssertTrue(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch.waitForExistence(timeout: 3))
        XCTAssertTrue(timer.isHittable)
        XCTAssertEqual(eta.label, currentETA)
        captureAmendmentState("review-timing", in: app)
        pause.tap()
        XCTAssertTrue(play.waitForExistence(timeout: 3))
        play.tap()
        XCTAssertTrue(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch.waitForExistence(timeout: 3))
        pause.tap()
        reportDestinationReached(in: app)
        XCTAssertTrue(play.waitForExistence(timeout: 3))
        play.tap()
        XCTAssertTrue(app.staticTexts["Update departure"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Current leg · not started"].isHittable)
        XCTAssertFalse(timer.exists)
        XCTAssertFalse(eta.exists)
        captureAmendmentState("stale", in: app)
        tapAmendmentControl(app.buttons["replace-amendment-departure"],
                            in: app.descendants(matching: .any)["route-amendment-console"].firstMatch)
        chooseAmendmentWaypoint("רידינג", in: app)
        XCTAssertTrue(selected.waitForExistence(timeout: 3))

        app.buttons["discard-amendment-draft"].tap()
        let dialog = app.alerts.buttons["Keep draft"]
        XCTAssertTrue(dialog.waitForExistence(timeout: 3))
        captureAmendmentState("discard", in: app)
        dialog.tap()
        XCTAssertTrue(selected.waitForExistence(timeout: 3))
        app.buttons["discard-amendment-draft"].tap()
        app.alerts.buttons["Discard"].tap()
        XCTAssertTrue(pencil.waitForExistence(timeout: 3))
        XCTAssertTrue(pencil.isEnabled)
        XCTAssertFalse(selected.exists)
    }

    @MainActor
    func testContinuousLegListKeepsEveryFormedLegWithoutFinishHere() throws {
        let app = try launchPartialAmendment()
        app.buttons["amend-route"].tap()
        let plot = app.buttons["toggle-amendment-plotting"]
        chooseAmendmentWaypoint("Ramat", in: app)
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 2)
        XCTAssertTrue(rows.element(boundBy: 1).label.contains("Ramat"))
        XCTAssertFalse(app.buttons["finish-amendment-here"].exists)
        XCTAssertFalse(app.buttons["review-amendment-legs"].exists)
        captureAmendmentState("ap02-continuous-three-legs", in: app)
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        tapAmendmentControl(rows.element(boundBy: 1), in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        app.buttons["undo-amendment-plot"].tap()
        XCTAssertEqual(rows.count, 1)
    }

    @MainActor
    func testUseMapCenterPlotsBesideAnExistingAmendmentPoint() throws {
        let app = try launchPartialAmendment()
        app.buttons["amend-route"].tap()
        let map = app.descendants(matching: .any)["aviation-map"]
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .withOffset(CGVector(dx: 12, dy: 0)).tap()
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 2)
        openAmendmentMapInput(in: app)
        app.buttons["Use map center"].tap()
        XCTAssertEqual(rows.count, 3)
    }

    @MainActor
    func testMapCenterAtFocusedWaypointRetainsPartialRouteUntilExplicitRejoin() throws {
        let app = launchCockpit(planData: try realFlightPlanData(named: "llhz-llib-via-jerusalem"))
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let map = app.descendants(matching: .any)["aviation-map"]
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.60, dy: 0.7))
            .press(forDuration: 0.05, thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.7)))
        app.buttons["show-destination-waypoint"].tap()
        app.buttons["amend-route"].tap()
        chooseAmendmentWaypoint("שפיים", in: app)
        openAmendmentMapInput(in: app)
        app.buttons["Use map center"].tap()
        XCTAssertFalse(app.buttons["finish-amendment-here"].exists)
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 1)
        // Map-center input is an unnamed free point until an explicit return is
        // chosen; the removed Finish here command used to supply that route name.
        XCTAssertTrue(rows.firstMatch.label.contains("Point 1"))
        XCTAssertTrue(app.staticTexts["amendment-readiness"].label.contains("incomplete"))
    }

    @MainActor
    func testAmendmentShowsPastETAWhileKeepingDrawingAvailable() throws {
        let plan = try realFlightPlanData(named: "llhz-llib-via-jerusalem")
        var document = try XCTUnwrap(JSONSerialization.jsonObject(with: plan) as? [String: Any])
        var execution = try XCTUnwrap(document["execution"] as? [String: Any])
        var legs = try XCTUnwrap(execution["legs"] as? [[String: Any]])
        var timing = try XCTUnwrap(legs.first?["noWind"] as? [String: Any])
        // The first leg's sole annotation is the frequency at its start.
        timing["plannedDurationSeconds"] = 12
        legs[0]["noWind"] = timing
        execution["legs"] = legs
        document["execution"] = execution

        let app = launchCockpit(planData: try JSONSerialization.data(withJSONObject: document))
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        app.buttons["amend-route"].tap()

        let eta = app.staticTexts["amendment-leg-planned"]
        XCTAssertTrue(eta.label.contains("00:12"))
        XCTAssertTrue(app.staticTexts["Over planned"].waitForExistence(timeout: 18))
        XCTAssertTrue(app.staticTexts["amendment-leg-elapsed"].isHittable)
        openAmendmentMapInput(in: app)
        XCTAssertTrue(app.buttons["Use map center"].isHittable)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["amend-route"].isHittable)
        captureAmendmentState("eta-passed", in: app)
    }

    @MainActor
    func testDraftCanSelectAnInteriorDepartureAndKeepItWhenRotated() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad portrait and landscape evidence") }
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPartialAmendment()
        app.buttons["amend-route"].tap()
        let row = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        XCTAssertTrue(row.label.contains("46%"))
        let identity = row.label
        captureAmendmentState("ap02-interior-departure-portrait", in: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertEqual(row.label, identity)
        let map = app.descendants(matching: .any)["aviation-map"]
        XCTAssertGreaterThan(row.frame.minX, map.frame.maxX)
        captureAmendmentState("ap02-interior-departure-landscape", in: app)
    }

    @MainActor
    func testRouteAmendmentDisambiguatesCrossingLegsOnMap() throws {
        let app = launchCockpit(planData: try crossingAmendmentPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        app.buttons["amend-route"].tap()
        let map = app.descendants(matching: .any)["aviation-map"]
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: 0.50)).tap()
        captureAmendmentState("crossing", in: app)
        let heading = app.staticTexts["Choose departure leg"]
        XCTAssertTrue(heading.waitForExistence(timeout: 3))
        let firstLeg = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Leg 1 · Kadima")).firstMatch
        let laterLeg = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Leg 3 · West")).firstMatch
        XCTAssertTrue(firstLeg.isHittable)
        XCTAssertTrue(laterLeg.isHittable)
        let console = app.descendants(matching: .any)["route-amendment-console"]
        XCTAssertTrue(console.frame.insetBy(dx: -1, dy: -1).contains(laterLeg.frame))
        laterLeg.tap()
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.7)).tap()
        let first = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 3))
        XCTAssertTrue(first.label.contains("Leg 3"))
    }

    @MainActor
    func testFinishingNearACrossingRequiresChoosingTheReturnLeg() throws {
        let app = launchCockpit(planData: try crossingAmendmentPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        app.buttons["amend-route"].tap()
        chooseAmendmentWaypoint("Kadima", in: app)

        let map = app.descendants(matching: .any)["aviation-map"]
        let nearCrossing = map.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: 0.50))
            .withOffset(CGVector(dx: 1, dy: 0))
        nearCrossing.tap()
        XCTAssertTrue(app.staticTexts["Return to which leg?"].waitForExistence(timeout: 3))
        let options = app.buttons.matching(identifier: "amendment-leg-occurrence")
        XCTAssertEqual(options.count, 2)
        captureAmendmentState("crossing-return", in: app)
        options.element(boundBy: 1).tap()
        XCTAssertFalse(app.buttons["confirm-amendment-rejoin"].exists)
    }

    private func operationalAmendmentPlanData() throws -> Data {
        var document = try XCTUnwrap(JSONSerialization.jsonObject(with: crossingAmendmentPlanData()) as? [String: Any])
        var navigation = try XCTUnwrap(document["navigation"] as? [String: Any])
        var route = try XCTUnwrap(navigation["route"] as? [String: Any])
        var waypoints = Array(try XCTUnwrap(route["waypoints"] as? [[String: Any]]).prefix(5))
        let names = ["A", "B", "C", "D", "E"]
        for index in waypoints.indices {
            waypoints[index]["name"] = names[index]
            waypoints[index]["position"] = ["latitude": 32.11 + Double(index) * 0.02,
                                           "longitude": 34.81 + Double(index) * 0.01]
        }
        route["waypoints"] = waypoints
        route["waypointOrder"] = waypoints.compactMap { $0["id"] as? String }
        route["legs"] = Array(try XCTUnwrap(route["legs"] as? [[String: Any]]).prefix(4))
        navigation["route"] = route
        for key in ["identificationPoints", "altitudeChanges", "radioFrequencyChanges", "vorDmeReferences"] {
            navigation[key] = [] as [[String: Any]]
        }
        var execution = try XCTUnwrap(document["execution"] as? [String: Any])
        execution["legs"] = Array(try XCTUnwrap(execution["legs"] as? [[String: Any]]).prefix(4))
        execution["annotations"] = [] as [[String: Any]]
        execution["vorDmeReferences"] = [] as [[String: Any]]
        execution["frequenciesByPhase"] = ["departure": [], "en-route": [], "arrival": []] as [String: [[String: Any]]]
        document["navigation"] = navigation; document["execution"] = execution
        return try JSONSerialization.data(withJSONObject: document)
    }

    @MainActor
    func testPartwayDepartureRejoinUndoRestoresLegFocus() throws {
        try verifyPartwayRejoinUndoCamera()
    }

    @MainActor
    func testPartwayRejoinUndoPreservesManualCamera() throws {
        try verifyPartwayRejoinUndoCamera(panCamera: true)
    }

    @MainActor
    func testAutomaticPartwayRejoinUndoRestoresLegFocus() throws {
        try verifyPartwayRejoinUndoCamera(manual: false)
    }

    @MainActor
    func testPartwayRejoinUndoRestoresLegFocusInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape only")
        try verifyPartwayRejoinUndoCamera(landscape: true)
    }

    @MainActor
    private func verifyPartwayRejoinUndoCamera(manual: Bool = true, panCamera: Bool = false,
                                              landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try operationalAmendmentPlanData(), progressionPolicy: manual ? "manual" : "automatic",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": "armed",
                                 "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1"])
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        startAmendmentFixture(in: app)
        app.buttons["waypoint-identified"].tap()
        app.buttons["waypoint-reached"].tap()
        if manual { app.buttons["start-leg"].tap() }
        closeStartChecklist(in: app)
        // The shared Armed fixture has three replacement legs after a partway departure.
        for _ in 0..<2 {
            app.buttons["waypoint-identified"].tap()
            app.buttons["waypoint-reached"].tap()
            if manual { app.buttons["start-leg"].tap() }
            closeStartChecklist(in: app)
        }
        app.buttons["waypoint-identified"].tap()
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        if panCamera {
            map.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.7))
                .press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)))
        }
        let before = try settledCameraValues(of: map)
        XCTAssertEqual(before[5], panCamera ? 1 : 0)
        captureEvidence("210-partway-rejoin-before")
        app.buttons["waypoint-reached"].tap()
        if !manual { closeStartChecklist(in: app) }
        let undo = app.buttons["undo-reach"]
        XCTAssertTrue(undo.waitForExistence(timeout: 4))
        undo.tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 5))
        assertCamera(before, remainsOn: map)
        captureEvidence("210-partway-rejoin-restored")
    }

    @MainActor
    func testBoundaryUndoRestoresDriftPresentation() throws {
        try verifyBoundaryUndo(manual: false, toggleDrift: true)
    }

    @MainActor
    func testBoundaryUndoManual() throws { try verifyBoundaryUndo(manual: true) }

    @MainActor
    func testBoundaryUndoAutomatic() throws { try verifyBoundaryUndo(manual: false) }

    @MainActor
    func testBoundaryUndoLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        try verifyBoundaryUndo(manual: true, landscape: true)
    }

    @MainActor
    func testBoundaryUndoSaveRetry() throws { try verifyBoundaryUndo(manual: true, failUndo: true) }

    @MainActor
    func testBoundaryUndoSupportedText() throws { try verifyBoundaryUndo(manual: false, largerText: true) }

    @MainActor
    private func verifyBoundaryUndo(manual: Bool, landscape: Bool = false, largerText: Bool = false, failUndo: Bool = false, toggleDrift: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try operationalAmendmentPlanData(),
            progressionPolicy: manual ? "manual" : "automatic",
            preferredContentSizeCategory: largerText ? "UICTContentSizeCategoryAccessibilityMedium" : nil,
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": "armed",
                                 "NAVIGATION_FLIGHT_UI_TEST_OPERATIONAL_AMENDMENT": "1",
                                 "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1",
                                 "NAVIGATION_FLIGHT_UI_TEST_BOUNDARY_UNDO_FAILURE": failUndo ? "1" : "0"])
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        selectUndoDuration(20, in: app)
        startAmendmentFixture(in: app)
        reportDestinationReached(in: app)
        if manual { app.buttons["start-leg"].tap() }
        closeStartChecklist(in: app)
        let prefix = "210-" + (manual ? "manual" : "automatic") + (landscape ? "-landscape" : largerText ? "-text" : "-portrait")
        func verifyDrift(_ isOn: Bool, changeToOff: Bool = false, evidence: String) {
            app.buttons["navigation-map-layers"].firstMatch.tap()
            let drift = app.switches["map-tools-toggle-drift-lines"]
            XCTAssertTrue(drift.waitForExistence(timeout: 3))
            XCTAssertEqual(drift.value as? String, isOn ? "1" : "0")
            if changeToOff {
                tapDriftSwitch(drift)
                XCTAssertEqual(drift.value as? String, "0")
            }
            captureEvidence(evidence)
            app.buttons["close-navigation-map"].tap()
            XCTAssertTrue(drift.waitForNonExistence(timeout: 3))
        }
        app.buttons["waypoint-identified"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 4))
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let priorCamera = try settledCameraValues(of: map)
        captureEvidence(prefix + "-departure-before")
        app.buttons["waypoint-reached"].tap()
        let undo = app.buttons["undo-reach"]
        if !manual { closeStartChecklist(in: app) }
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(undo.frame.height, 44)
        captureEvidence(prefix + "-departure-notice")
        if toggleDrift {
            verifyDrift(true, changeToOff: true, evidence: "210-R1-departure-passive-drift-off")
            XCTAssertTrue(undo.exists)
        }
        undo.tap()
        if failUndo {
            let alert = app.alerts["Undo could not be saved"]
            XCTAssertTrue(alert.waitForExistence(timeout: 5))
            captureEvidence(prefix + "-undo-save-failure")
            alert.buttons["Retry save"].tap()
            XCTAssertTrue(alert.waitForNonExistence(timeout: 5))
        }
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["start-leg"].exists)
        assertCamera(priorCamera, remainsOn: map)
        XCTAssertTrue(app.buttons["amend-route"].exists || app.buttons["pending-amendment-pencil"].exists)
        captureEvidence(prefix + "-departure-restored")
        if toggleDrift { verifyDrift(true, evidence: "210-R1-departure-restored-drift-on") }
        app.buttons["waypoint-reached"].tap()
        if manual {
            XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 5))
            XCTAssertTrue(undo.exists)
            app.buttons["start-leg"].tap()
            XCTAssertTrue(undo.waitForNonExistence(timeout: 4))
        }
        closeStartChecklist(in: app)
        app.buttons["waypoint-identified"].tap()
        app.buttons["waypoint-reached"].tap()
        if manual { app.buttons["start-leg"].tap() }
        closeStartChecklist(in: app)
        app.buttons["waypoint-identified"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 4))
        let replacementCamera = try settledCameraValues(of: map)
        captureEvidence(prefix + "-rejoin-before")
        app.buttons["waypoint-reached"].tap()
        if !manual { closeStartChecklist(in: app) }
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        captureEvidence(prefix + "-rejoin-notice")
        if toggleDrift {
            verifyDrift(true, changeToOff: true, evidence: "210-R1-rejoin-passive-drift-off")
            XCTAssertTrue(undo.exists)
        }
        undo.tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 5))
        assertCamera(replacementCamera, remainsOn: map)
        XCTAssertEqual(try settledCameraValues(of: map)[3], 300.57571, accuracy: 0.01,
                       "Rejoin Undo must restore active replacement leg track-up focus")
        captureEvidence(prefix + "-rejoin-restored")
        if toggleDrift { verifyDrift(true, evidence: "210-R1-rejoin-restored-drift-on") }
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
        app.launchForTesting()
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 8))
        dismissCockpitSidebar(in: app)
        app.buttons["Continue Flight"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 8))
        XCTAssertFalse(undo.exists)
        captureEvidence(prefix + "-recovered")
        if toggleDrift { verifyDrift(true, evidence: "210-R1-recovered-drift-on") }
        // The next allowed interaction is another ordinary rejoin report.
        app.buttons["waypoint-reached"].tap()
        if manual { XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 5)) }
        else { XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 5)) }
    }

    @MainActor
    func testFirstReplacementUsesTrackUp() throws {
        try verifyArmedOperationalRoute(manual: true, stopAtFirstReplacement: true)
    }

    @MainActor
    func testArmedOperationalRouteManual() throws {
        try verifyArmedOperationalRoute(manual: true)
    }

    @MainActor
    func testArmedOperationalRouteAssisted() throws {
        try verifyArmedOperationalRoute(manual: false, assisted: true)
    }

    @MainActor
    func testArmedOperationalRouteLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")
        try verifyArmedOperationalRoute(manual: true, landscape: true)
    }

    @MainActor
    func testArmedOperationalRouteSupportedText() throws {
        try verifyArmedOperationalRoute(manual: false, largerText: true)
    }

    @MainActor
    func testOfflineMapChooserInPortrait() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try rasterProofPlanData(),
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION": "seeded"])
        startAmendmentFixture(in: app)
        let layer = app.buttons["navigation-map-layers"]
        XCTAssertTrue(layer.exists, "Always visible is the default")
        captureEvidence("320-layers-default-visible")
        revealNavigationMapLayers(in: app)
        XCTAssertGreaterThanOrEqual(layer.frame.width, 44)
        XCTAssertGreaterThanOrEqual(layer.frame.height, 44)
        captureEvidence("297-layers-revealed")
        revealNavigationMapLayers(in: app)
        layer.tap()
        let close = app.buttons["close-navigation-map"]
        XCTAssertTrue(close.waitForExistence(timeout: 6))
        XCTAssertGreaterThanOrEqual(close.frame.width, 44)
        XCTAssertGreaterThanOrEqual(close.frame.height, 44)
        captureEvidence("297-full-list-portrait")
        if UIDevice.current.userInterfaceIdiom == .pad {
            let content = app.descendants(matching: .any)["navigation-map-chooser"].firstMatch
            XCTAssertEqual(content.frame.width, 356, accuracy: 1, "The 400-pt panel includes two 22-pt insets")
        }

        let names = ["bundled-north", "flight-north-z8-13", "flight-north-z8-14", "flight-south-z8-13",
                     "flight-south-z8-14", "flight-merged-z8-13", "flight-merged-z8-14"]
        for name in names {
            let row = app.buttons["select-navigation-map-\(name)"]
            XCTAssertTrue(row.isHittable, name)
            XCTAssertGreaterThanOrEqual(row.frame.height, 44, name)
            XCTAssertEqual(row.isSelected, name == "flight-north-z8-13", name)
        }
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 4))
        XCTAssertTrue(layer.exists, "Default toolbar stays visible after dismissal")
        revealNavigationMapLayers(in: app)
        layer.tap()
        XCTAssertTrue(app.buttons["select-navigation-map-flight-north-z8-13"].isSelected)
    }

    @MainActor
    func testOfflineMapChooserRotatesOnIPad() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad chooser geometry and rotation")
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try rasterProofPlanData(),
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION": "seeded"])
        startAmendmentFixture(in: app)
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        let close = app.buttons["close-navigation-map"]
        XCTAssertTrue(close.waitForExistence(timeout: 4))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(close.waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["select-navigation-map-flight-merged-z8-14"].isHittable)
        XCTAssertGreaterThan(try rasterPixels(fullDetail: false, matching: { $0 > 0.02 }), 0.02)
        captureEvidence("297-full-list-landscape")
        app.descendants(matching: .any)["aviation-map"].firstMatch
            .coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.42)).tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 4))
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        XCTAssertTrue(app.buttons["select-navigation-map-flight-north-z8-13"].isSelected)
    }

    @MainActor
    func testBundledMapChooserOpensDownloads() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try rasterProofPlanData(),
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION": "empty"])
        startAmendmentFixture(in: app)
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        let bundled = app.buttons["select-navigation-map-bundled-north"]
        XCTAssertTrue(bundled.waitForExistence(timeout: 4))
        XCTAssertTrue(bundled.isSelected)
        XCTAssertFalse(app.buttons["select-navigation-map-flight-north-z8-13"].exists)
        captureEvidence("297-bundled-only")
        app.buttons["navigation-map-open-downloads"].tap()
        XCTAssertTrue(app.buttons["downloads-back"].waitForExistence(timeout: 8))
        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["start-leg"].exists)
    }

    @MainActor
    func testSelectedOfflineRasterPreservesCamera() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad renderer and recovery evidence")
        XCUIDevice.shared.orientation = .portrait
        let plan = try rasterProofPlanData()
        let app = launchCockpit(planData: plan, fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION": "seeded",
            "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1",
            "NAVIGATION_FLIGHT_UI_TEST_STYLE_RELOAD": "1",
        ])
        startAmendmentFixture(in: app)
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let from = map.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.43))
        from.press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.45)))
        revealNavigationMapLayers(in: app)
        let before = try settledCameraValues(of: map)
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        app.buttons["select-navigation-map-flight-merged-z8-14"].tap()
        XCTAssertTrue(app.buttons["close-navigation-map"].waitForNonExistence(timeout: 4))
        XCTAssertGreaterThan(try rasterPixels(fullDetail: true, matching: { $0 > 0.05 }), 0.05)
        let after = try settledCameraValues(of: map)
        for (value, expected) in zip(after, before) { XCTAssertEqual(value, expected, accuracy: 0.00001) }
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)
        captureEvidence("297-selected-full")

        map.pinch(withScale: 5, velocity: 2)
        map.rotate(.pi / 9, withVelocity: 1)
        let zoomed = try settledCameraValues(of: map)
        XCTAssertEqual(zoomed[2], 14, accuracy: 0.001)
        XCTAssertNotEqual(zoomed[3], before[3], accuracy: 1)
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        app.buttons["select-navigation-map-flight-north-z8-13"].tap()
        XCTAssertGreaterThan(try rasterPixels(fullDetail: false, matching: { $0 > 0.05 }), 0.05)
        let clamped = try settledCameraValues(of: map)
        XCTAssertEqual(clamped[2], 13, accuracy: 0.001)
        for index in [0, 1, 3, 4, 5] { XCTAssertEqual(clamped[index], zoomed[index], accuracy: 0.000_01) }
        captureEvidence("297-compact-clamp")
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        app.buttons["select-navigation-map-flight-merged-z8-14"].tap()
        XCTAssertGreaterThan(try rasterPixels(fullDetail: true, matching: { $0 > 0.05 }), 0.05)
        let selectedCamera = try settledCameraValues(of: map)
        let reload = app.buttons["ui-test-reload-map-style"]
        reload.tap()
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            (reload.value as? String) == "Ready 2"
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)
        let covered = try rasterPixels(fullDetail: true, matching: { $0 > 0.05 })
        assertCamera(selectedCamera, remainsOn: map)
        captureEvidence("297-selected-style-reload")

        let towardEast = cos(selectedCamera[3] * .pi / 180) > 0
        let edgeStart = map.coordinate(withNormalizedOffset: CGVector(dx: towardEast ? 0.64 : 0.32, dy: 0.48))
        let edgeEnd = map.coordinate(withNormalizedOffset: CGVector(dx: towardEast ? 0.26 : 0.70, dy: 0.48))
        edgeStart.press(forDuration: 0.1, thenDragTo: edgeEnd)
        _ = try settledCameraValues(of: map)
        XCTAssertLessThan(try rasterPixels(fullDetail: true, matching: { $0 < covered - 0.02 }), covered - 0.02)
        XCTAssertFalse(app.staticTexts["navigation-map-notice-message"].exists)
        captureEvidence("297-production-coverage-edge")
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        XCTAssertTrue(app.buttons["select-navigation-map-flight-merged-z8-14"].isSelected)
    }

    @MainActor
    func testOfflineRasterInFlightPlanReview() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad shared raster and floating tabs")
        XCUIDevice.shared.orientation = .portrait
        let plan = try rasterProofPlanData()
        let app = launchCockpit(planData: plan, fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION": "seeded-full",
            "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1",
            "NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS": plan.base64EncodedString(),
        ])
        startAmendmentFixture(in: app)
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let cockpitCamera = try settledCameraValues(of: map)
        tab(named: "Flight Plans", in: app).tap()
        let planRow = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "flight-plan-row-")).firstMatch
        XCTAssertTrue(planRow.waitForExistence(timeout: 8))
        planRow.tap()
        let fit = app.buttons["fit-flight-plan-route"]
        XCTAssertTrue(fit.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertGreaterThan(try rasterPixels(fullDetail: true, matching: { $0 > 0.05 }), 0.05)
        let review = app.descendants(matching: .any)["flight-plan-review-map"].firstMatch
        let cameraReady = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            guard let value = review.value as? String else { return false }
            return value.split(separator: "|").compactMap { Double($0) }.count == 6
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [cameraReady], timeout: 8), .completed)
        fit.tap()
        let fitted = try settledCameraValues(of: review)
        let panStart = review.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.30))
        panStart.press(forDuration: 0.1,
            thenDragTo: review.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: 0.36)))
        let panned = try settledCameraValues(of: review)
        XCTAssertNotEqual(panned[1], fitted[1], accuracy: 0.0001)
        fit.tap()
        _ = try settledCameraValues(of: review)
        assertCamera(fitted, remainsOn: review)
        XCTAssertGreaterThan(try rasterPixels(fullDetail: true, matching: { $0 > 0.05 }), 0.05)
        captureEvidence("297-review-selected-raster")
        XCTAssertTrue(app.buttons["BackButton"].isHittable)
        app.buttons["BackButton"].tap()
        XCTAssertTrue(planRow.waitForExistence(timeout: 4))
        tab(named: "Cockpit", in: app).tap()
        assertCamera(cockpitCamera, remainsOn: map)
    }

    @MainActor
    func testActiveMapRemovalAcrossCockpitAndFlightPlanReview() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Retained iPad map surfaces")
        XCUIDevice.shared.orientation = .portrait
        let plan = try rasterProofPlanData()
        let app = launchCockpit(planData: plan, fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION": "seeded",
            "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1",
            "NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS": plan.base64EncodedString(),
            "NAVIGATION_FLIGHT_UI_TEST_DOWNLOADS": "current",
        ])
        startAmendmentFixture(in: app)
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        app.buttons["select-navigation-map-flight-merged-z8-14"].tap()
        XCTAssertTrue(app.buttons["close-navigation-map"].waitForNonExistence(timeout: 5))
        XCTAssertGreaterThan(try rasterPixels(fullDetail: true, matching: { $0 > 0.05 }), 0.05)

        let cockpit = app.descendants(matching: .any)["aviation-map"].firstMatch
        let camera = try settledCameraValues(of: cockpit)
        let routeAction = app.buttons["waypoint-identified"]
        XCTAssertTrue(routeAction.exists)
        let routeActionLabel = routeAction.label
        captureEvidence("298-cockpit-before-fallback")

        let reviewMap = app.descendants(matching: .any)["flight-plan-review-map"].firstMatch
        let fit = app.buttons["fit-flight-plan-route"]
        tab(named: "Flight Plans", in: app).tap()
        let planRow = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "flight-plan-row-")).firstMatch
        XCTAssertTrue(planRow.waitForExistence(timeout: 8))
        planRow.tap()
        XCTAssertTrue(fit.waitForExistence(timeout: 8))
        let reviewLabel = reviewMap.label
        XCTAssertGreaterThan(try rasterPixels(fullDetail: true, matching: { $0 > 0.05 }), 0.05)
        captureEvidence("298-review-before-fallback")

        tab(named: "More", in: app).tap()
        app.buttons["more-downloads"].tap()
        let remove = app.buttons["map-remove-flight-merged-z8-14"]
        for _ in 0..<4 where !remove.isHittable { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(remove.isHittable)
        remove.tap()
        let alert = app.alerts["Remove All Israel Full detail?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Remove"].tap()
        XCTAssertTrue(app.staticTexts["map-removal-status-flight-merged-z8-14"].waitForExistence(timeout: 8))

        tab(named: "Flight Plans", in: app).tap()
        XCTAssertTrue(fit.waitForExistence(timeout: 8))
        XCTAssertEqual(reviewMap.label, reviewLabel)
        XCTAssertLessThan(try rasterPixels(fullDetail: true, matching: { $0 < 0.015 }), 0.015)
        captureEvidence("298-review-bundled-fallback")

        tab(named: "Cockpit", in: app).tap()
        XCTAssertEqual(routeAction.label, routeActionLabel)
        assertCamera(camera, remainsOn: cockpit)
        XCTAssertLessThan(try rasterPixels(fullDetail: true, matching: { $0 < 0.015 }), 0.015)
        captureEvidence("298-cockpit-bundled-fallback")
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        XCTAssertTrue(app.buttons["select-navigation-map-bundled-north"].isSelected)
        XCTAssertFalse(app.buttons["select-navigation-map-flight-merged-z8-14"].exists)
        captureEvidence("298-retired-map-absent-from-chooser")

        app.terminate()
        app.launchForTesting()
        let resume = app.buttons["Continue Flight"]
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        resume.tap()
        dismissCockpitSidebar(in: app)
        XCTAssertTrue(routeAction.waitForExistence(timeout: 8))
        XCTAssertEqual(routeAction.label, routeActionLabel)
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        XCTAssertTrue(app.buttons["select-navigation-map-bundled-north"].isSelected)
        XCTAssertFalse(app.buttons["select-navigation-map-flight-merged-z8-14"].exists)
        app.buttons["close-navigation-map"].tap()
        XCTAssertLessThan(try rasterPixels(fullDetail: true, matching: { $0 < 0.015 }), 0.015)
        captureEvidence("298-cockpit-after-relaunch")

        tab(named: "Flight Plans", in: app).tap()
        if !fit.exists {
            XCTAssertTrue(planRow.waitForExistence(timeout: 8))
            planRow.tap()
        }
        XCTAssertTrue(fit.waitForExistence(timeout: 8))
        XCTAssertEqual(reviewMap.label, reviewLabel)
        XCTAssertLessThan(try rasterPixels(fullDetail: true, matching: { $0 < 0.015 }), 0.015)
        captureEvidence("298-review-after-relaunch")
    }

    @MainActor
    func testOfflineMapRecoveryRedownloadRequiresSeparateSelection() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try rasterProofPlanData(), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION": "seeded-full",
            "NAVIGATION_FLIGHT_UI_TEST_CHART_OFFLINE": "1",
        ])
        dismissCockpitSidebar(in: app)
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        XCTAssertTrue(app.buttons["select-navigation-map-flight-merged-z8-14"].isSelected)
        app.buttons["close-navigation-map"].tap()
        captureEvidence("297-restored-full")

        app.terminate()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION"] = "lost-active"
        app.launchForTesting()
        dismissCockpitSidebar(in: app)
        let notice = app.staticTexts["navigation-map-notice-message"]
        XCTAssertTrue(notice.waitForExistence(timeout: 8))
        XCTAssertTrue(notice.label.contains("All Israel · Full detail is unavailable"))
        captureEvidence("297-missing-active")
        app.buttons["navigation-map-recovery-downloads"].tap()
        let row = app.descendants(matching: .any)["map-redownload-flight-merged-z8-14"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        for _ in 0..<4 where !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.isHittable)
        captureEvidence("297-named-redownload")
        app.buttons["map-download-flight-merged-z8-14"].tap()
        app.alerts.buttons["Download"].tap()
        let installed = app.staticTexts["map-size-flight-merged-z8-14"]
        let install = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            installed.exists && installed.label.contains("Installed")
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [install], timeout: 12), .completed)
        tab(named: "Cockpit", in: app).tap()
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        XCTAssertTrue(app.buttons["select-navigation-map-bundled-north"].isSelected)
        XCTAssertTrue(app.buttons["select-navigation-map-flight-merged-z8-14"].exists)
    }

    @MainActor
    func testUnavailableCandidateKeepsTheActiveRaster() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try rasterProofPlanData(),
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION": "reject-candidate"])
        startAmendmentFixture(in: app)
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        app.buttons["select-navigation-map-flight-merged-z8-14"].tap()
        let notice = app.staticTexts["navigation-map-notice-message"]
        XCTAssertTrue(notice.waitForExistence(timeout: 8))
        XCTAssertTrue(notice.label.contains("North · Compact is still active"))
        XCTAssertGreaterThan(try rasterPixels(fullDetail: false, matching: { $0 > 0.05 }), 0.05)
        captureEvidence("297-candidate-rejected")
        app.buttons["dismiss-navigation-map-notice"].tap()
        XCTAssertTrue(notice.waitForNonExistence(timeout: 4))
        revealNavigationMapLayers(in: app)
        app.buttons["navigation-map-layers"].tap()
        XCTAssertTrue(app.buttons["select-navigation-map-flight-north-z8-13"].isSelected)
        XCTAssertFalse(app.buttons["select-navigation-map-flight-merged-z8-14"].exists)
    }

    @MainActor
    private func tapDriftSwitch(_ element: XCUIElement) {
        // SwiftUI exposes a labeled switch row containing the native switch.
        // The row's center is its label; activate the actual native control.
        let native = element.switches.firstMatch
        if native.exists { native.tap() } else { element.tap() }
    }

    @MainActor
    private func revealNavigationMapLayers(in app: XCUIApplication) {
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        XCTAssertTrue(map.waitForExistence(timeout: 8))
        let layers = app.buttons["navigation-map-layers"]
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.26, dy: 0.42)).tap()
        XCTAssertTrue(layers.waitForExistence(timeout: 3))
    }

    @MainActor
    func testLocalRasterSwitchingPreservesFlight() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad Pro portrait renderer proof")
        XCUIDevice.shared.orientation = .portrait
        let app = launchCockpit(planData: try rasterProofPlanData(),
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_RASTER_PROOF": "1"])
        startAmendmentFixture(in: app)
        let proof = app.buttons["raster-proof"]
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        XCTAssertTrue(proof.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)
        _ = try rasterState(of: proof, action: "start")

        let panStart = map.coordinate(withNormalizedOffset: CGVector(dx: 0.43, dy: 0.46))
        let panEnd = map.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: 0.48))
        panStart.press(forDuration: 0.1, thenDragTo: panEnd)
        let compactStart = try rasterCommand("snapshot", using: proof, in: app)
        XCTAssertTrue(compactStart.flight.userControlled)
        let fullAtSameZoom = try rasterCommand("full", using: proof, in: app)
        XCTAssertEqual(fullAtSameZoom.generation, compactStart.generation)
        XCTAssertNotEqual(fullAtSameZoom.source, compactStart.source)
        XCTAssertEqual(fullAtSameZoom.layers.filter { !$0.hasPrefix("proof-") },
                       compactStart.layers.filter { !$0.hasPrefix("proof-") })
        assertRasterContext(fullAtSameZoom, matches: compactStart, zoom: compactStart.camera[2])

        _ = try rasterCommand("frame", using: proof, in: app)
        let etaInstrument = app.buttons["cockpit-eta"]
        XCTAssertTrue(etaInstrument.waitForExistence(timeout: 6))
        etaInstrument.tap()
        let full = try rasterCommand("snapshot", using: proof, in: app)
        XCTAssertEqual(full.flight.state, "active")
        XCTAssertFalse(full.flight.userControlled, "Opening the callout hands camera ownership to Cockpit")
        XCTAssertTrue(full.flight.annotations.contains { $0.hasPrefix("eta-") })
        XCTAssertGreaterThan(full.camera[3], 20)
        XCTAssertGreaterThan(full.camera[4], 10)
        XCTAssertEqual(full.camera[2], 14, accuracy: 0.001)
        let fullCoverage = try rasterPixels(fullDetail: true, matching: { $0 > 0.12 })
        XCTAssertGreaterThan(fullCoverage, 0.12)
        _ = try rasterState(of: proof, action: "snapshot", parsedZoom: 14)
        let timer = app.staticTexts["cockpit-time"]
        let elapsed = try rasterTimerSeconds(timer)
        XCTAssertGreaterThan(elapsed, 0)
        let eta = etaInstrument.label
        let heading = app.buttons["cockpit-heading"].label
        captureEvidence("293-full-detail-z14")

        let compact = try rasterCommand("compact", using: proof, in: app)
        XCTAssertEqual(compact.outcome, "ready")
        XCTAssertEqual(compact.generation, full.generation)
        XCTAssertNotEqual(compact.source, full.source)
        assertRasterContext(compact, matches: full, zoom: 13)
        let compactLayer = try XCTUnwrap(compact.source) + "-raster"
        XCTAssertEqual(compact.layers.filter { $0.hasPrefix("proof-") }, [compactLayer])
        let rasterIndex = try XCTUnwrap(compact.layers.firstIndex(of: compactLayer))
        XCTAssertEqual(rasterIndex, 1, "The raster belongs immediately above the background")
        XCTAssertGreaterThanOrEqual(try rasterTimerSeconds(timer), elapsed)
        XCTAssertEqual(etaInstrument.label, eta)
        XCTAssertEqual(app.buttons["cockpit-heading"].label, heading)
        for layer in ["planned-route-layer", "active-leg-layer", "route-waypoint-layer",
                      "active-leg-minute-mark-layer", "drift-reference-layer"] {
            XCTAssertGreaterThan(try XCTUnwrap(compact.layers.firstIndex(of: layer)), rasterIndex)
        }
        let covered = try rasterPixels(fullDetail: false, matching: { $0 > 0.12 })
        XCTAssertGreaterThan(covered, 0.12)
        _ = try rasterState(of: proof, action: "compact", parsedZoom: 13)
        captureEvidence("293-compact-z13")

        let rejectedWhileCovered = try rasterCommand("unusable", using: proof, in: app)
        XCTAssertEqual(rejectedWhileCovered.outcome, "unusable")
        XCTAssertEqual(rejectedWhileCovered.source, compact.source)
        assertRasterContext(rejectedWhileCovered, matches: compact, zoom: 13)
        XCTAssertGreaterThan(try rasterPixels(fullDetail: false, matching: { $0 > 0.12 }), 0.12)
        captureEvidence("293-invalid-candidate-retained")

        let edge = try rasterCommand("edge", using: proof, in: app)
        XCTAssertEqual(edge.source, compact.source)
        XCTAssertEqual(edge.flight, compact.flight)
        let edgeCoverage = try rasterPixels(fullDetail: false, matching: { $0 > 0.03 && $0 < covered - 0.04 })
        XCTAssertGreaterThan(edgeCoverage, 0.03)
        XCTAssertLessThan(edgeCoverage, covered - 0.04)
        captureEvidence("293-coverage-edge")

        let uncovered = try rasterCommand("uncovered", using: proof, in: app)
        XCTAssertEqual(uncovered.source, compact.source)
        XCTAssertEqual(uncovered.flight, compact.flight)
        XCTAssertLessThan(try rasterPixels(fullDetail: false, matching: { $0 < 0.015 }), 0.015)
        let unmapped = try rasterCommand("compact", using: proof, in: app)
        XCTAssertEqual(unmapped.outcome, "ready")
        XCTAssertNotEqual(unmapped.source, uncovered.source)
        assertRasterContext(unmapped, matches: uncovered, zoom: 13)
        let uncoveredSource = try XCTUnwrap(unmapped.source)
        _ = try rasterState(of: proof, action: "compact", changedSource: uncoveredSource)
        XCTAssertLessThan(try rasterPixels(fullDetail: false, matching: { $0 < 0.015 }), 0.015)
        captureEvidence("293-valid-uncovered")

        let superseded = try rasterCommand("stale", using: proof, in: app)
        XCTAssertEqual(superseded.ignoredError, compact.source)
        XCTAssertEqual(superseded.source, uncoveredSource)
        XCTAssertEqual(superseded.generation, unmapped.generation)
        XCTAssertEqual(superseded.layers, unmapped.layers)
        assertRasterContext(superseded, matches: unmapped, zoom: 13)

        for failure in ["missing", "truncated", "unusable"] {
            let rejected = try rasterCommand(failure, using: proof, in: app)
            XCTAssertEqual(rejected.outcome, failure)
            XCTAssertEqual(rejected.source, unmapped.source)
            XCTAssertNotEqual(rejected.candidate, rejected.source)
            XCTAssertEqual(rejected.generation, compact.generation)
            XCTAssertEqual(rejected.layers, unmapped.layers)
            assertRasterContext(rejected, matches: unmapped, zoom: 13)
        }

        _ = try rasterCommand("full", using: proof, in: app)
        let fullBeforeReload = try rasterCommand("frame", using: proof, in: app)
        let fullSource = try XCTUnwrap(fullBeforeReload.source)
        XCTAssertTrue(fullSource.hasPrefix("proof-full-"))
        XCTAssertEqual(fullBeforeReload.camera[2], 14, accuracy: 0.001)
        XCTAssertEqual(fullBeforeReload.flight, unmapped.flight)
        XCTAssertGreaterThan(try rasterPixels(fullDetail: true, matching: { $0 > 0.12 }), 0.12)
        captureEvidence("293-full-before-reload")

        let reloaded = try rasterCommand("reload", using: proof, in: app)
        XCTAssertEqual(reloaded.generation, fullBeforeReload.generation + 1)
        let reloadedSource = fullSource.replacingOccurrences(of: "-s\(fullBeforeReload.generation)-",
                                                             with: "-s\(reloaded.generation)-")
        XCTAssertEqual(reloaded.source, reloadedSource, "Reload preserves the committed request and fixture")
        XCTAssertEqual(reloaded.layers.filter { !$0.hasPrefix("proof-") },
                       fullBeforeReload.layers.filter { !$0.hasPrefix("proof-") })
        assertRasterContext(reloaded, matches: fullBeforeReload, zoom: 14)
        _ = try rasterState(of: proof, action: "reload", parsedZoom: 14, changedSource: reloadedSource)

        let stale = try rasterCommand("stale", using: proof, in: app)
        XCTAssertEqual(stale.ignoredError, fullSource)
        XCTAssertEqual(stale.source, reloadedSource)
        XCTAssertEqual(stale.generation, reloaded.generation)
        XCTAssertEqual(stale.layers, reloaded.layers)
        assertRasterContext(stale, matches: reloaded, zoom: 14)
        XCTAssertGreaterThan(try rasterPixels(fullDetail: true, matching: { $0 > 0.12 }), 0.12)
        captureEvidence("293-style-reloaded")
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["cockpit-time"].firstMatch.label.contains("Not started"))
    }

    private struct RasterProofState: Decodable {
        struct FlightContext: Decodable, Equatable {
            let state: String
            let leg: String?
            let route: [String]
            let annotations: [String]
            let userControlled: Bool
        }

        let action: String
        let outcome: String
        let source: String?
        let maximumParsedZoom: Int?
        let sourceChanged: Bool
        let candidate: String?
        let generation: Int
        let map: String
        let camera: [Double]
        let layers: [String]
        let flight: FlightContext
        let ignoredError: String?
    }

    @MainActor
    private func rasterCommand(_ name: String, using proof: XCUIElement, in app: XCUIApplication) throws -> RasterProofState {
        proof.tap()
        let command = app.buttons["raster-proof-" + name]
        XCTAssertTrue(command.waitForExistence(timeout: 5))
        command.tap()
        return try rasterState(of: proof, action: name)
    }

    @MainActor
    private func rasterState(
        of proof: XCUIElement, action: String, parsedZoom: Int? = nil, changedSource: String? = nil
    ) throws -> RasterProofState {
        func decode() -> RasterProofState? {
            guard let value = proof.value as? String else { return nil }
            return try? JSONDecoder().decode(RasterProofState.self, from: Data(value.utf8))
        }
        let matches = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            MainActor.assumeIsolated {
                guard let state = decode(), state.action == action,
                      parsedZoom == nil || state.maximumParsedZoom == parsedZoom else { return false }
                guard let changedSource else { return true }
                return state.source == changedSource && state.sourceChanged
            }
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [matches], timeout: 10), .completed, String(describing: proof.value))
        let diagnostic = XCTAttachment(string: try XCTUnwrap(proof.value as? String))
        diagnostic.name = "293-state-\(action)"
        diagnostic.lifetime = .keepAlways
        add(diagnostic)
        return try XCTUnwrap(decode())
    }

    @MainActor
    private func rasterTimerSeconds(_ timer: XCUIElement) throws -> Int {
        let fields = timer.label.components(separatedBy: ", ").dropFirst().first?
            .split(separator: ":").compactMap { Int($0) } ?? []
        XCTAssertTrue((2...3).contains(fields.count), timer.label)
        return fields.reduce(0) { $0 * 60 + $1 }
    }

    private func assertRasterContext(_ actual: RasterProofState, matches original: RasterProofState, zoom: Double) {
        XCTAssertEqual(actual.map, original.map)
        XCTAssertEqual(actual.flight, original.flight)
        XCTAssertEqual(actual.camera[0], original.camera[0], accuracy: 0.000_001)
        XCTAssertEqual(actual.camera[1], original.camera[1], accuracy: 0.000_001)
        XCTAssertEqual(actual.camera[2], zoom, accuracy: 0.001)
        XCTAssertEqual(actual.camera[3], original.camera[3], accuracy: 0.01)
        XCTAssertEqual(actual.camera[4], original.camera[4], accuracy: 0.01)
    }

    @MainActor
    private func rasterPixels(fullDetail: Bool, matching predicate: @escaping (Double) -> Bool) throws -> Double {
        var fraction: Double?
        let matches = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            MainActor.assumeIsolated {
                fraction = self.rasterPixelFraction(fullDetail: fullDetail)
                return fraction.map(predicate) ?? false
            }
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [matches], timeout: 12), .completed, "Observed raster fraction: \(String(describing: fraction))")
        return try XCTUnwrap(fraction)
    }

    @MainActor
    private func rasterPixelFraction(fullDetail: Bool) -> Double? {
        let size = 96
        let screenshot = XCUIScreen.main.screenshot()
        guard let image = screenshot.image.cgImage,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let sample = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                                     bytesPerRow: size * 4, space: space,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let bytes = sample.data else { return nil }
        sample.interpolationQuality = .none
        sample.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
        let pixels = bytes.assumingMemoryBound(to: UInt8.self)
        var count = 0
        for offset in stride(from: 0, to: size * size * 4, by: 4) {
            let (r, g, b) = (Int(pixels[offset]), Int(pixels[offset + 1]), Int(pixels[offset + 2]))
            let teal = (84...168).contains(r) && (150...225).contains(g) && (133...219).contains(b)
                && g - r > 34 && b - r > 23 && g > b
            let gold = r > 200 && (135...220).contains(g) && b < 140 && r - g > 20
            if fullDetail ? teal : gold { count += 1 }
        }
        return Double(count) / Double(size * size)
    }

    private func rasterProofPlanData() throws -> Data {
        var document = try XCTUnwrap(JSONSerialization.jsonObject(with: operationalAmendmentPlanData()) as? [String: Any])
        var navigation = try XCTUnwrap(document["navigation"] as? [String: Any])
        var route = try XCTUnwrap(navigation["route"] as? [String: Any])
        var waypoints = try XCTUnwrap(route["waypoints"] as? [[String: Any]])
        let positions = [(32.137, 34.841), (32.146, 34.878), (32.155, 34.917),
                         (32.140, 34.974), (32.134, 35.012)]
        for (index, position) in positions.enumerated() {
            waypoints[index]["position"] = ["latitude": position.0, "longitude": position.1]
        }
        route["waypoints"] = waypoints
        navigation["route"] = route
        document["navigation"] = navigation
        return try JSONSerialization.data(withJSONObject: document)
    }

    @MainActor
    func testArmedOperationalRouteSurvivesStyleReload() throws {
        try verifyArmedOperationalRoute(manual: false, assisted: true, reloadStyle: true)
    }

    @MainActor
    private func verifyArmedOperationalRoute(manual: Bool, assisted: Bool = false, landscape: Bool = false,
                                             largerText: Bool = false, reloadStyle: Bool = false, stopAtFirstReplacement: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try operationalAmendmentPlanData(),
            progressionPolicy: manual ? "manual" : "automatic",
            preferredContentSizeCategory: largerText ? "UICTContentSizeCategoryAccessibilityMedium" : nil,
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": "armed",
                                 "NAVIGATION_FLIGHT_UI_TEST_OPERATIONAL_AMENDMENT": "1",
                                 "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1",
                                 "NAVIGATION_FLIGHT_UI_TEST_STYLE_RELOAD": reloadStyle ? "1" : "0",
                                 "NAVIGATION_FLIGHT_UI_TEST_ASSISTED": assisted ? "1" : "0"])
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        startAmendmentFixture(in: app)
        let prefix = "211-" + (assisted ? "assisted" : manual ? "manual" : "automatic")
        let next = app.buttons["next-leg-preview"]
        XCTAssertTrue(next.waitForExistence(timeout: 8))
        XCTAssertTrue(next.label.contains("B–C"), next.label)
        reportDestinationReached(in: app)
        if manual { app.buttons["start-leg"].tap() }
        closeStartChecklist(in: app)
        XCTAssertTrue(next.label.contains("Point 1"), next.label)
        captureEvidence(prefix + "-armed")
        next.tap()
        let card = app.descendants(matching: .any)["next-leg-card"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("087°") || app.staticTexts["087°"].exists)
        captureEvidence(prefix + "-next-open")
        app.buttons["show-next-leg-on-map"].tap()
        XCTAssertFalse(app.buttons["start-leg"].exists)
        app.buttons["Close next leg"].tap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 4))
        app.buttons["waypoint-identified"].tap()
        XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 4))
        app.buttons["waypoint-reached"].tap()
        if manual {
            XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 8))
            captureEvidence(prefix + "-ready")
            app.buttons["start-leg"].tap()
        }
        closeStartChecklist(in: app)
        let heading = app.buttons["cockpit-heading"]
        let eta = app.descendants(matching: .any)["cockpit-eta"].firstMatch
        XCTAssertTrue(heading.label.contains("087°"), heading.label)
        XCTAssertTrue(eta.label.contains("03:20"), eta.label)
        let activeMap = app.descendants(matching: .any)["aviation-map"].firstMatch
        // C (32.15, 34.83) to the accepted via point (32.155, 34.87).
        // Track-up follows geometric track, independently of the accepted magnetic heading.
        XCTAssertEqual(try settledCameraValues(of: activeMap)[3], 81.59069, accuracy: 0.01,
                       "First replacement must use the normal active-leg track-up transition")
        captureEvidence(prefix + "-active")
        if stopAtFirstReplacement { return }
        if manual && landscape {
            app.buttons["leg-start-checklist-chip"].tap()
            XCTAssertTrue(app.buttons["leg-start-checklist-noted"].waitForExistence(timeout: 4))
            captureEvidence(prefix + "-checklist")
            app.buttons["leg-start-checklist-noted"].tap()
            XCTAssertTrue(app.buttons["leg-start-checklist-chip"].label.contains("Noted"))
            app.buttons["open-frequency-plan"].tap()
            XCTAssertTrue(app.staticTexts["frequency-plan-title"].waitForExistence(timeout: 4))
            app.buttons["close-frequency-plan"].tap()
            heading.tap()
            XCTAssertTrue(app.descendants(matching: .any)["heading-draft"].waitForExistence(timeout: 4))
            selectMagneticHeading(88, control: app.descendants(matching: .any)["heading-draft"])
            app.buttons["cancel-heading"].tap()
            XCTAssertTrue(heading.label.contains("087°"))
            heading.tap()
            selectMagneticHeading(88, control: app.descendants(matching: .any)["heading-draft"])
            app.buttons["commit-heading"].tap()
            XCTAssertTrue(heading.label.contains("088°"))
            heading.tap()
            selectMagneticHeading(87, control: app.descendants(matching: .any)["heading-draft"])
            app.buttons["commit-heading"].tap()
            eta.tap()
            XCTAssertTrue(app.pickers["eta-field-seconds"].waitForExistence(timeout: 4))
            app.pickers["eta-field-seconds"].pickerWheels.firstMatch.adjust(toPickerWheelValue: "ETA seconds, 25 seconds")
            app.buttons["cancel-eta"].tap()
            XCTAssertTrue(eta.label.contains("03:20"))
            let pencil = app.buttons["flying-amendment-pencil"]
            pencil.tap()
            let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
            XCTAssertTrue(console.waitForExistence(timeout: 4))
            tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch, in: console)
            let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
            XCTAssertTrue(panel.waitForExistence(timeout: 4))
            captureEvidence(prefix + "-accepted-notes")
            tapChartPanelControl(app.buttons["close-accepted-amendment-leg"], in: panel)
            pencil.tap()
            XCTAssertTrue(console.waitForNonExistence(timeout: 4))
        }
        if assisted {
            app.buttons["navigation-map-layers"].firstMatch.tap()
            let drift = app.switches["map-tools-toggle-drift-lines"]
            XCTAssertTrue(drift.waitForExistence(timeout: 4))
            if (drift.value as? String) == "0" { tapDriftSwitch(drift) }
            app.buttons["close-navigation-map"].tap()
            XCTAssertTrue(drift.waitForNonExistence(timeout: 4))
            captureEvidence(prefix + "-drift-on")
            app.buttons["navigation-map-layers"].firstMatch.tap()
            tapDriftSwitch(drift)
            XCTAssertTrue((drift.value as? String) == "0")
            app.buttons["close-navigation-map"].tap()
            XCTAssertTrue(drift.waitForNonExistence(timeout: 4))
            captureEvidence(prefix + "-drift-off")
        }
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        if reloadStyle {
            map.coordinate(withNormalizedOffset: .init(dx: 0.25, dy: 0.5))
                .press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: .init(dx: 0.4, dy: 0.7)))
            let preservedCamera = try settledCameraValues(of: map)
            XCTAssertEqual(preservedCamera.last, 1)
            let reload = app.buttons["ui-test-reload-map-style"]
            XCTAssertTrue(reload.waitForExistence(timeout: 4))
            let previous = reload.value as? String
            reload.tap()
            let loaded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != %@ AND value != 'Loading'", previous ?? ""), object: reload)
            XCTAssertEqual(XCTWaiter.wait(for: [loaded], timeout: 10), .completed)
            captureEvidence("211-style-reloaded")
            XCTAssertTrue((reload.value as? String)?.hasPrefix("Ready") == true, String(describing: reload.value))
            assertCamera(preservedCamera, remainsOn: map)
            XCTAssertTrue(heading.label.contains("087°"))
            XCTAssertTrue(eta.label.contains("03:20"))
            return
        }
        if landscape {
            map.coordinate(withNormalizedOffset: .init(dx: 0.25, dy: 0.5))
                .press(forDuration: 0.1, thenDragTo: map.coordinate(withNormalizedOffset: .init(dx: 0.4, dy: 0.7)))
            let preservedCamera = try settledCameraValues(of: map)
            XCTAssertEqual(preservedCamera.last, 1)
            app.buttons["navigation-map-layers"].firstMatch.tap()
            app.buttons["close-navigation-map"].tap()
            assertCamera(preservedCamera, remainsOn: map)
        }
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_PLAN")
        app.launchForTesting()
        XCTAssertTrue(app.buttons["Continue Flight"].waitForExistence(timeout: 8))
        dismissCockpitSidebar(in: app)
        app.buttons["Continue Flight"].tap()
        XCTAssertTrue(heading.waitForExistence(timeout: 8))
        XCTAssertTrue(heading.label.contains("087°"), heading.label)
        XCTAssertTrue(eta.label.contains("03:20"), eta.label)
        XCTAssertTrue(app.buttons["leg-start-checklist-chip"].waitForExistence(timeout: 4))
        // Cold recovery retains the existing current-leg framing contract.
        if landscape { XCTAssertEqual(try settledCameraValues(of: map).last, 0) }
        captureEvidence(prefix + "-recovered")
        for index in 0..<2 {
            app.buttons["waypoint-identified"].tap()
            XCTAssertTrue(app.buttons["waypoint-reached"].waitForExistence(timeout: 4))
            captureEvidence(prefix + "-identified-\(index)")
            app.buttons["waypoint-reached"].tap()
            if manual {
                XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 8))
                app.buttons["start-leg"].tap()
            }
            closeStartChecklist(in: app)
            XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 5))
        }
        captureEvidence(prefix + "-retained")
        XCTAssertFalse(next.exists)
        app.buttons["waypoint-identified"].tap()
        app.buttons["waypoint-reached"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["navigation-complete"].waitForExistence(timeout: 5))
    }

    private func crossingAmendmentPlanData() throws -> Data {
        let data = try realFlightPlanData(named: "llhz-llib-via-jerusalem")
        var document = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var navigation = try XCTUnwrap(document["navigation"] as? [String: Any])
        var route = try XCTUnwrap(navigation["route"] as? [String: Any])
        var waypoints = try XCTUnwrap(route["waypoints"] as? [[String: Any]])
        let from = try XCTUnwrap(waypoints[0]["position"] as? [String: Double])
        let to = try XCTUnwrap(waypoints[1]["position"] as? [String: Double])
        let west = ["latitude": try XCTUnwrap(from["latitude"]), "longitude": try XCTUnwrap(to["longitude"])]
        let east = ["latitude": try XCTUnwrap(to["latitude"]), "longitude": try XCTUnwrap(from["longitude"])]
        for (index, name) in ["Kadima", "Ramat", "West", "Aviel"].enumerated() {
            waypoints[index]["name"] = name
            waypoints[index].removeValue(forKey: "reportingPointReference")
        }
        waypoints[2]["position"] = west
        waypoints[3]["position"] = east
        route["waypoints"] = waypoints
        navigation["route"] = route
        document["navigation"] = navigation
        return try JSONSerialization.data(withJSONObject: document)
    }

    @MainActor
    func testDirectDrawingNativeRejoinChoosesOccurrence() throws {
        try verifyNativeRejoinOccurrence(largerText: false)
    }

    @MainActor
    func testDirectDrawingNativeRejoinChoosesOccurrenceWithLargerText() throws {
        try verifyNativeRejoinOccurrence(largerText: true)
    }

    @MainActor
    private func verifyNativeRejoinOccurrence(largerText: Bool) throws {
        let app = try launchPartialAmendment(largerText: largerText, fixture: "B-overlap-occurrences")
        app.buttons["amend-route"].tap()
        let rejoin = app.buttons["amendment-overlap-rejoin"].firstMatch
        XCTAssertTrue(rejoin.waitForExistence(timeout: 4))
        rejoin.tap()
        let occurrences = app.buttons.matching(identifier: "amendment-leg-occurrence")
        XCTAssertTrue(occurrences.firstMatch.waitForExistence(timeout: 4))
        XCTAssertEqual(occurrences.count, 2)
        captureAmendmentState("d04-native-return-occurrences", in: app)
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        tapAmendmentControl(occurrences.element(boundBy: 1), in: console)
        XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, "Rejoined")
        captureAmendmentState("d04-native-return-chosen", in: app)
    }

    @MainActor
    func testDirectDrawingMultipleOverlapAtLargerText() throws {
        try verifyMultipleOverlap(largerText: true)
    }

    @MainActor
    func testDirectDrawingMultipleOverlapAtDefaultSize() throws {
        try verifyMultipleOverlap(largerText: false)
    }

    @MainActor
    private func verifyMultipleOverlap(largerText: Bool) throws {
        let app = try launchPartialAmendment(largerText: largerText, fixture: "B-multiple-choice")
        app.buttons["amend-route"].tap()
        let edit = app.buttons["amendment-overlap-edit"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 4))
        edit.tap()
        let choices = app.buttons.matching(identifier: "choose-amendment-proposed-row")
        XCTAssertTrue(choices.firstMatch.waitForExistence(timeout: 4))
        captureAmendmentState("d04-native-proposed-choice", in: app)
        choices.firstMatch.tap()
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(app.buttons["save-amendment-leg-values"].waitForExistence(timeout: 4))
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").count, 2)
        XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, "Drawing")
    }

    @MainActor
    func testDirectDrawingOverlapAtLargerText() throws {
        try verifyOverlapActions(largerText: true)
    }

    @MainActor
    func testDirectDrawingOverlapAtDefaultSize() throws {
        try verifyOverlapActions(largerText: false)
    }

    @MainActor
    private func verifyOverlapActions(largerText: Bool) throws {
        for action in ["Edit", "Rejoin", "Cancel", "Outside"] {
            let app = try launchPartialAmendment(largerText: largerText, fixture: "B-overlap-choice")
            app.buttons["amend-route"].tap()
            let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
            XCTAssertTrue(app.buttons["amendment-overlap-edit"].waitForExistence(timeout: 4))
            captureAmendmentState("d04-overlap-larger-\(action.lowercased())", in: app)
            let control = action == "Cancel" ? app.buttons["Cancel"].firstMatch
                : app.buttons["amendment-overlap-\(action.lowercased())"].firstMatch
            if action == "Outside" {
                if panel.exists {
                    tapChartPanelControl(app.buttons["Cancel"], in: panel)
                } else {
                    app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.15)).tap()
                }
            } else if panel.exists { tapChartPanelControl(control, in: panel) }
            else if action == "Cancel", !control.exists {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.15)).tap()
            } else { control.tap() }
            if action == "Edit" {
                XCTAssertTrue(app.buttons["save-amendment-leg-values"].waitForExistence(timeout: 4))
                tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
            }
            let expectedStatus = action == "Rejoin" ? "Rejoined" : "Drawing"
            XCTAssertTrue(app.staticTexts.matching(identifier: "amendment-drawing-status").matching(NSPredicate(format: "label == %@", expectedStatus)).firstMatch.waitForExistence(timeout: 4))
            XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").count, action == "Rejoin" ? 2 : 1)
            XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, action == "Rejoin" ? "Rejoined" : "Drawing")
            if action == "Outside" {
                let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
                tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch, in: console)
                XCTAssertTrue(app.buttons["save-amendment-leg-values"].waitForExistence(timeout: 4))
            }
        }

    }

    @MainActor
    func testDirectDrawingVoiceOverNamesOverlapActions() throws {
        let voiceOver = XCUIDevice.shared.voiceOverService
        let wasEnabled = voiceOver.isEnabled
        if wasEnabled { try voiceOver.disable() }
        defer {
            if wasEnabled && !voiceOver.isEnabled { try? voiceOver.enable() }
            if !wasEnabled && voiceOver.isEnabled { try? voiceOver.disable() }
        }
        let app = try launchPartialAmendment(fixture: "B-overlap-choice")
        app.buttons["amend-route"].tap()
        XCTAssertTrue(app.buttons["amendment-overlap-rejoin"].firstMatch.waitForExistence(timeout: 4))
        try UITestLaunchPolicy.requireDeferred()
        try voiceOver.enable()
        var speech: [String] = []
        defer {
            let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
            attachment.name = "D04 VoiceOver overlap actions"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        if let current = try? voiceOver.currentSpeech().utterance { speech.append(current) }
        for _ in 0..<45 {
            let utterance = try voiceOver.moveForward().utterance
            speech.append(utterance)
            if utterance.localizedCaseInsensitiveContains("Cancel") { break }
        }
        let spoken = speech.joined(separator: " ")
        XCTAssertTrue(spoken.contains("Edit Button"))
        XCTAssertTrue(spoken.contains("Rejoin Button"))
        XCTAssertTrue(spoken.contains("Cancel Button"))
        try voiceOver.disable()
        app.buttons["amendment-overlap-rejoin"].firstMatch.tap()
        try UITestLaunchPolicy.requireDeferred()
        try voiceOver.enable()
        for _ in 0..<45 {
            let utterance = try voiceOver.moveForward().utterance
            speech.append(utterance)
            if utterance.contains("Rejoined") { break }
        }
        XCTAssertTrue(speech.joined(separator: " ").contains("Rejoined"))
    }

    @MainActor
    func testDirectDrawingRejectsCompletedReturnWithoutChangingRows() throws {
        let app = try launchPartialAmendment(fixture: "A-progress-partial")
        app.buttons["amend-route"].tap()
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        let before = rows.allElementsBoundByIndex.map(\.label)
        chooseAmendmentWaypoint("Completed departure", in: app)
        XCTAssertEqual(rows.allElementsBoundByIndex.map(\.label), before)
        XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, "Drawing")
        XCTAssertTrue(app.staticTexts["amendment-feedback"].label.contains("ahead of departure"))
        captureAmendmentState("d04-invalid-completed-return", in: app)
    }

    @MainActor
    func testHeadingEditorPreservesPartialValuesAndCheck() throws {
        try verifyHeadingEditor()
    }

    @MainActor
    func testHeadingEditorInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyHeadingEditor(landscape: true)
    }

    @MainActor
    func testHeadingEditorWithLargerText() throws {
        try verifyHeadingEditor(largerText: true)
    }

    @MainActor
    private func verifyHeadingEditor(landscape: Bool = false, largerText: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPartialAmendment(largerText: largerText, fixture: "A-progress-heading")
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let before = map.frame
        let camera = try settledCameraValues(of: map)
        let pencil = app.buttons["amend-route"]
        pencil.tap()
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 3)
        XCTAssertTrue((rows.element(boundBy: 0).value as? String ?? "").contains("087°, leg time Not set"))
        XCTAssertTrue((rows.element(boundBy: 1).value as? String ?? "").contains("Not set, leg time 02:15"))
        XCTAssertFalse(app.buttons["check-amendment-leg"].exists)
        let elapsed = app.staticTexts["amendment-leg-elapsed"].label
        tapAmendmentControl(rows.element(boundBy: 1), in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        let heading = app.descendants(matching: .any)["amendment-field-heading"].firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 4))
        XCTAssertEqual(heading.value as? String, "Not set")
        let done = app.buttons["save-amendment-leg-values"]
        XCTAssertGreaterThanOrEqual(done.frame.height, 44)
        let suffix = "\(largerText ? "larger-" : "")\(landscape ? "landscape" : "portrait")"
        captureAmendmentState("ap04-duration-only-" + suffix, in: app)
        tapChartPanelControl(done, in: panel)
        tapAmendmentControl(rows.element(boundBy: 1), in: console)
        XCTAssertEqual(heading.value as? String, "Not set")
        tapChartPanelControl(heading, in: panel, performTap: false)
        selectAmendmentHeading(1, in: app, panel: panel)
        XCTAssertEqual(heading.value as? String, "001 degrees")
        captureAmendmentState("ap04-heading-selected-" + suffix, in: app)
        tapChartPanelControl(app.buttons["check-working-amendment-leg"], in: panel)
        let reference = app.descendants(matching: .any)["amendment-reference-estimate"]
        XCTAssertTrue(reference.waitForExistence(timeout: 4))
        XCTAssertTrue(reference.label.contains("Magnetic course"))
        captureAmendmentState("ap04-check-" + suffix, in: app)
        tapChartPanelControl(app.buttons["check-working-amendment-leg"], in: panel)
        tapChartPanelControl(heading, in: panel, performTap: false)
        XCTAssertEqual(heading.value as? String, "001 degrees")
        pencil.tap()
        pencil.tap()
        tapChartPanelControl(heading, in: panel, performTap: false)
        XCTAssertEqual(heading.value as? String, "001 degrees")
        tapChartPanelControl(app.buttons["clear-amendment-heading"], in: panel)
        tapChartPanelControl(heading, in: panel, performTap: false)
        XCTAssertEqual(heading.value as? String, "Not set")
        tapChartPanelControl(done, in: panel)
        XCTAssertTrue(panel.waitForNonExistence(timeout: 4))
        XCTAssertTrue((rows.element(boundBy: 1).value as? String ?? "").contains("Not set, leg time 02:15"))
        tapAmendmentControl(rows.firstMatch, in: console)
        tapChartPanelControl(heading, in: panel, performTap: false)
        XCTAssertTrue(heading.waitForExistence(timeout: 4))
        XCTAssertEqual(heading.value as? String, "087 degrees")
        tapChartPanelControl(done, in: panel)
        XCTAssertTrue((rows.firstMatch.value as? String ?? "").contains("087°, leg time Not set"))
        XCTAssertEqual(map.frame, before)
        assertCamera(camera, remainsOn: map)
        XCTAssertEqual(app.staticTexts["amendment-leg-elapsed"].label, elapsed)
        XCTAssertFalse(app.buttons["arm-amendment"].isEnabled)
        captureAmendmentState("ap04-partial-retained-" + suffix, in: app)
    }

    @MainActor
    func testD04ReferenceWithCompletedFirstLeg() throws {
        let app = try launchPartialAmendment(fixture: "A-progress")
        app.buttons["amend-route"].tap()
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 3)
        XCTAssertTrue(rows.firstMatch.label.contains("Leg 2 · 46%"))
        XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, "Rejoined")
        XCTAssertFalse(app.buttons["arm-amendment"].isEnabled)
        XCTAssertTrue(app.staticTexts["amendment-readiness"].label.contains("Ready to arm"))
        captureAmendmentState("d04-reference-leg2-portrait", in: app)
    }

    @MainActor
    func testCancellingRejoinOccurrencesResumesDirectMapInput() throws {
        try verifyCancelledRejoinOccurrences()
    }

    @MainActor
    func testCancellingRejoinOccurrencesInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyCancelledRejoinOccurrences(landscape: true)
    }

    @MainActor
    private func verifyCancelledRejoinOccurrences(landscape: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPartialAmendment(fixture: "B-overlap-occurrences")
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        app.buttons["amend-route"].tap()
        let suffix = landscape ? "-landscape" : "-portrait"
        app.buttons["amendment-overlap-rejoin"].firstMatch.tap()
        let occurrences = app.buttons.matching(identifier: "amendment-leg-occurrence")
        XCTAssertTrue(occurrences.firstMatch.waitForExistence(timeout: 4))
        XCTAssertEqual(occurrences.count, 2)
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        let before = rows.allElementsBoundByIndex.map(\.label)
        captureAmendmentState("r1-rejoin-occurrences" + suffix, in: app)
        let back = app.buttons["back-from-amendment-crossing"]
        tapAmendmentControl(back, in: app.descendants(matching: .any)["route-amendment-console"].firstMatch)
        XCTAssertTrue(back.waitForNonExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, "Drawing")
        XCTAssertFalse(app.buttons["back-from-amendment-rejoin"].exists)
        XCTAssertFalse(app.staticTexts["Choose a return point ahead of departure."].exists)
        XCTAssertEqual(rows.allElementsBoundByIndex.map(\.label), before)
        captureAmendmentState("r1-back-to-drawing" + suffix, in: app)

        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let edit = app.buttons["amendment-overlap-edit"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 4))
        edit.tap()
        let cancel = app.buttons["save-amendment-leg-values"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 4))
        captureAmendmentState("r1-map-values-after-back" + suffix, in: app)
        cancel.tap()
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.45)).tap()
        XCTAssertEqual(rows.count, before.count + 1)
        XCTAssertEqual(rows.firstMatch.label, before.first)
        XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, "Drawing")
        captureAmendmentState("r1-free-point-after-back" + suffix, in: app)
    }

    @MainActor
    func testDirectDrawingOverlapOffersEditThenRejoin() throws {
        let app = try launchPartialAmendment(fixture: "B-open-overlap")
        app.buttons["amend-route"].tap()
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let initialCamera = try settledCameraValues(of: map)
        let center = map.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        center.tap()
        let edit = app.buttons["amendment-overlap-edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["amendment-overlap-rejoin"].isHittable)
        // Screen-coordinate conversion can report 44 pt as 43.99999999999997.
        XCTAssertGreaterThanOrEqual(edit.frame.height + 0.000001, 44)
        XCTAssertGreaterThanOrEqual(app.buttons["amendment-overlap-rejoin"].frame.height + 0.000001, 44)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        // The overlap actions are exposed even when SwiftUI flattens the non-scrolling container.
        // Measure their shared content width (338pt card less 19pt inset on each side).
        XCTAssertEqual(edit.frame.width, 300, accuracy: 1)
        XCTAssertEqual(edit.frame.minX, app.buttons["amendment-overlap-rejoin"].frame.minX, accuracy: 1)
        let measurements = XCTAttachment(string: "D04 48:565; inherited D03 panel: \(panel.frame); Edit \(edit.frame); Rejoin \(app.buttons["amendment-overlap-rejoin"].frame)")
        measurements.name = "D04 overlap measured targets"
        measurements.lifetime = .keepAlways
        add(measurements)
        captureAmendmentState("d04-overlap-choice", in: app)
        edit.tap()
        XCTAssertTrue(app.buttons["save-amendment-leg-values"].waitForExistence(timeout: 4))
        app.buttons["save-amendment-leg-values"].tap()
        assertCamera(initialCamera, remainsOn: map)
        center.tap()
        XCTAssertTrue(app.buttons["amendment-overlap-rejoin"].waitForExistence(timeout: 4))
        app.buttons["amendment-overlap-rejoin"].tap()
        let occurrences = app.buttons.matching(identifier: "amendment-leg-occurrence")
        if occurrences.firstMatch.exists {
            captureAmendmentState("d04-overlap-occurrences", in: app)
            occurrences.firstMatch.tap()
        }
        captureAmendmentState("d04-overlap-after-choice", in: app)
        XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, "Rejoined", app.staticTexts["amendment-feedback"].label)
        captureAmendmentState("d04-overlap-rejoined", in: app)
        center.tap()
        XCTAssertFalse(edit.exists)
        let proposedChoices = app.buttons.matching(identifier: "choose-amendment-proposed-row")
        if proposedChoices.firstMatch.exists { proposedChoices.firstMatch.tap() }
        XCTAssertTrue(app.buttons["save-amendment-leg-values"].waitForExistence(timeout: 4))
        captureAmendmentState("d04-closed-map-editor", in: app)
    }

    @MainActor
    func testDeliberateRejoinCompletesDirectDrawing() throws {
        try verifyDeliberateRejoin()
    }

    @MainActor
    func testDeliberateRejoinInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyDeliberateRejoin(landscape: true)
    }

    @MainActor
    func testDeliberateRejoinWithLargerText() throws {
        try verifyDeliberateRejoin(largerText: true)
    }

    @MainActor
    private func verifyDeliberateRejoin(landscape: Bool = false, largerText: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPartialAmendment(largerText: largerText)
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        app.buttons["amend-route"].tap()
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let frame = map.frame
        let elapsed = app.staticTexts["amendment-leg-elapsed"].label
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        let plot = app.buttons["toggle-amendment-plotting"]
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        let firstLabel = rows.firstMatch.label
        let suffix = "\(largerText ? "larger-" : "")\(landscape ? "landscape" : "portrait")"
        XCTAssertFalse(plot.exists)
        tapAmendmentControl(rows.firstMatch, in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        captureAmendmentState("d04-open-values-\(suffix)", in: app)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        chooseAmendmentWaypoint("Ramat", in: app)
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(rows.firstMatch.label, firstLabel)
        for identifier in ["toggle-amendment-plotting", "continue-amendment-plotting", "change-amendment-return",
                           "confirm-amendment-rejoin", "finish-amendment-here", "review-amendment-legs", "pick-amendment-point"] {
            XCTAssertFalse(app.buttons[identifier].exists)
        }
        captureAmendmentState("d04-rejoined-\(suffix)", in: app)
        let labels = rows.allElementsBoundByIndex.map(\.label)
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.45)).tap()
        XCTAssertEqual(rows.allElementsBoundByIndex.map(\.label), labels)
        tapAmendmentControl(rows.firstMatch, in: console)
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        captureAmendmentState("d04-closed-values-\(suffix)", in: app)
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertEqual(map.frame, frame)
        XCTAssertEqual(app.staticTexts["amendment-leg-elapsed"].label, elapsed)
        app.buttons["amend-route"].tap()
        app.buttons["amend-route"].tap()
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(app.staticTexts["amendment-drawing-status"].label, "Rejoined")

    }

    @MainActor
    func testPartialAmendmentListPlotsStopsEditsAndResumes() throws {
        try verifyPartialAmendmentList(landscape: false)
    }

    @MainActor
    func testPartialAmendmentListInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyPartialAmendmentList(landscape: true)
    }

    @MainActor
    func testPartialAmendmentListWithLargerText() throws {
        try verifyPartialAmendmentList(landscape: false, largerText: true)
    }

    @MainActor
    private func launchPartialAmendment(
        largerText: Bool = false, fixture: String = "A-partial", legacyDuration: Bool = false,
        correctionCues: Bool = false, assisted: Bool = false, unavailableEstimate: Bool = false
    ) throws -> XCUIApplication {
        var planData = try crossingAmendmentPlanData()
        if unavailableEstimate { planData = try planWithUnavailableAmendmentEstimates(planData) }
        if fixture.hasPrefix("A-progress") {
            var document = try XCTUnwrap(JSONSerialization.jsonObject(with: planData) as? [String: Any])
            var navigation = try XCTUnwrap(document["navigation"] as? [String: Any])
            var route = try XCTUnwrap(navigation["route"] as? [String: Any])
            var waypoints = try XCTUnwrap(route["waypoints"] as? [[String: Any]])
            for (index, name) in ["Completed departure", "Kadima", "Ramat", "Aviel"].enumerated() {
                waypoints[index]["name"] = name
            }
            route["waypoints"] = waypoints
            navigation["route"] = route
            document["navigation"] = navigation
            planData = try JSONSerialization.data(withJSONObject: document)
        }
        let app = launchCockpit(
            planData: planData,
            preferredContentSizeCategory: largerText ? "UICTContentSizeCategoryAccessibilityXXXL" : nil,
            fixtureEnvironment: [
                "NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": fixture,
                "NAVIGATION_FLIGHT_UI_TEST_LEGACY_DURATION": legacyDuration ? "1" : "0",
                "NAVIGATION_FLIGHT_UI_TEST_CORRECTION_CUES": correctionCues ? "1" : "0",
                "NAVIGATION_FLIGHT_UI_TEST_ASSISTED": assisted ? "1" : "0",
                "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1"
            ]
        )
        startAmendmentFixture(in: app)
        return app
    }

    @MainActor
    func testAmendmentEmptyEntryRetainsAccessiblePointAndOccurrenceInputs() throws {
        let app = try launchPartialAmendment(fixture: "A-empty")
        app.buttons["amend-route"].tap()
        let plot = app.buttons["toggle-amendment-plotting"]
        XCTAssertFalse(plot.exists)
        XCTAssertEqual(app.buttons.matching(identifier: "edit-amendment-leg").count, 0)
        XCTAssertTrue(app.staticTexts["Choose departure"].exists)
        captureAmendmentState("ap02-empty-portrait", in: app)
        chooseAmendmentWaypoint("Kadima", in: app)
        openAmendmentMapInput(in: app)
        app.buttons["Use map center"].tap()
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 1)
        XCTAssertFalse(app.descendants(matching: .any)["amendment-chart-panel"].firstMatch.exists)
        captureAmendmentState("ap02-accessible-partial-portrait", in: app)
        chooseAmendmentWaypoint("Aviel", in: app)
        XCTAssertFalse(app.buttons["confirm-amendment-rejoin"].exists)
        captureAmendmentState("d04-accessible-return-portrait", in: app)
        XCTAssertEqual(rows.count, 2)
        XCTAssertFalse(plot.exists)
    }

    @MainActor
    func testPartialAmendmentVoiceOverDescribesBothMissingValues() throws {
        let voiceOver = XCUIDevice.shared.voiceOverService
        let wasEnabled = voiceOver.isEnabled
        if wasEnabled { try voiceOver.disable() }
        defer {
            if wasEnabled && !voiceOver.isEnabled { try? voiceOver.enable() }
            if !wasEnabled && voiceOver.isEnabled { try? voiceOver.disable() }
        }
        let app = try launchPartialAmendment()
        app.buttons["amend-route"].tap()
        XCTAssertTrue(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch.waitForExistence(timeout: 4))
        try UITestLaunchPolicy.requireDeferred()
        try voiceOver.enable()
        var speech: [String] = []
        defer {
            let attachment = XCTAttachment(string: speech.joined(separator: "\n"))
            attachment.name = "AP02 VoiceOver missing values"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        if let utterance = try? voiceOver.currentSpeech().utterance { speech.append(utterance) }
        for _ in 0..<50 {
            let utterance = try voiceOver.moveForward().utterance
            speech.append(utterance)
            if utterance.localizedCaseInsensitiveContains("Magnetic heading") { break }
        }
        let spoken = speech.joined(separator: " ")
        XCTAssertTrue(spoken.localizedCaseInsensitiveContains("Proposed leg 1"))
        XCTAssertTrue(spoken.localizedCaseInsensitiveContains("Magnetic heading Not set"))
        XCTAssertTrue(spoken.localizedCaseInsensitiveContains("leg time Not set"))
    }

    @MainActor
    private func verifyPartialAmendmentList(landscape: Bool, largerText: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchPartialAmendment(largerText: largerText)
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let before = map.frame
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 5))
        pencil.tap()
        let plot = app.buttons["toggle-amendment-plotting"]
        XCTAssertFalse(plot.exists)
        let rows = app.buttons.matching(identifier: "edit-amendment-leg")
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue((rows.firstMatch.value as? String ?? "").contains("Magnetic heading Not set, leg time Not set"))
        XCTAssertFalse(app.buttons["pick-amendment-point"].exists)
        XCTAssertFalse(app.buttons["review-amendment-legs"].exists)
        XCTAssertFalse(app.buttons["finish-amendment-here"].exists)
        let suffix = "\(largerText ? "larger-" : "")\(landscape ? "landscape" : "portrait")"
        captureAmendmentState("ap02-partial-off-\(suffix)", in: app)
        let elapsed = app.staticTexts["amendment-leg-elapsed"].label
        let camera = try settledCameraValues(of: map)
        XCTAssertFalse(plot.exists)
        XCTAssertTrue(rows.firstMatch.isEnabled)
        let point = map.coordinate(withNormalizedOffset: CGVector(dx: 0.78, dy: 0.65))
        if largerText {
            chooseAmendmentWaypoint("Ramat", in: app)
        } else {
            point.tap()
        }
        XCTAssertEqual(rows.count, 2)
        XCTAssertFalse(app.descendants(matching: .any)["amendment-chart-panel"].firstMatch.exists)
        XCTAssertEqual(map.frame, before)
        captureAmendmentState("ap02-partial-on-\(suffix)", in: app)
        XCTAssertFalse(plot.exists)
        XCTAssertEqual(rows.count, 2)
        assertCamera(camera, remainsOn: map)
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        tapAmendmentControl(rows.firstMatch, in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        XCTAssertEqual(map.frame, before)
        captureAmendmentState("ap02-editor-\(suffix)", in: app)
        if !largerText {
            for (fieldName, text) in [("heading", "087°"), ("minutes", "03"), ("seconds", "20")] {
                selectAmendmentWheel(fieldName, value: text, in: app, panel: panel)
            }
            tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
            XCTAssertTrue(panel.waitForNonExistence(timeout: 4))
            XCTAssertTrue((rows.firstMatch.value as? String ?? "").contains("087°"))
        } else {
            tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        }
        XCTAssertEqual(app.staticTexts["amendment-leg-elapsed"].label, elapsed)
        XCTAssertTrue(app.staticTexts["amendment-readiness"].label.localizedCaseInsensitiveContains("incomplete"))
        XCTAssertFalse(app.buttons["arm-amendment"].isEnabled)
        if !largerText { chooseAmendmentWaypoint("Ramat", in: app) }
        let finalCount = rows.count
        tapAmendmentControl(rows.element(boundBy: finalCount - 1), in: console)
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        tapChartPanelControl(app.buttons["save-amendment-leg-values"], in: panel)
        XCTAssertTrue(app.buttons["arm-amendment"].isHittable)
        XCTAssertEqual(map.frame, before)
        captureAmendmentState("ap02-growing-list-\(suffix)", in: app)
        pencil.tap()
        pencil.tap()
        XCTAssertFalse(plot.exists)
        XCTAssertEqual(rows.count, finalCount)
    }

    @MainActor
    func testAmendmentWorkspaceKeepsBoundaryAcrossUntouchedAndEditedToggles() throws {
        try verifyAmendmentWorkspaceToggle(landscape: false)
    }

    @MainActor
    func testAmendmentWorkspaceKeepsBoundaryInLandscape() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("iPad landscape only") }
        try verifyAmendmentWorkspaceToggle(landscape: true)
    }

    @MainActor
    func testAmendmentWorkspaceLargerTextKeepsActionsReachable() throws {
        try verifyAmendmentWorkspaceToggle(landscape: false, largerText: true)
    }

    @MainActor
    func testAmendmentWorkspaceReducedMotionKeepsBoundary() throws {
        try XCTSkipUnless(UIAccessibility.isReduceMotionEnabled, "The test runner must inherit the simulator Reduce Motion setting; device interaction verifies the app when it does not")
        try verifyAmendmentWorkspaceToggle(landscape: false)
    }

    @MainActor
    private func verifyAmendmentWorkspaceToggle(landscape: Bool, largerText: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] = try crossingAmendmentPlanData().base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE"] = "A"
        if largerText { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
        app.launchForTesting()
        let start = app.buttons["start-leg"]
        XCTAssertTrue(start.waitForExistence(timeout: 8))
        if largerText {
            start.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            if !start.waitForNonExistence(timeout: 3) {
                start.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).tap()
            }
        } else {
            start.tap()
        }
        if largerText {
            let close = app.buttons["leg-start-checklist-close"]
            if close.exists { close.tap() }
        } else {
            closeStartChecklist(in: app)
        }
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 8))
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let before = map.frame
        captureAmendmentState("ap01-before-\(landscape ? "landscape" : "portrait")", in: app)
        if UIDevice.current.userInterfaceIdiom == .pad && !landscape && !largerText {
            assertPortraitConsoleRenderedBoundary(mapFrame: before, in: app)
        }
        pencil.tap()
        let arm = app.buttons["arm-amendment"]
        XCTAssertTrue(arm.waitForExistence(timeout: 8))
        XCTAssertTrue(arm.isEnabled)
        XCTAssertFalse(app.buttons["start-amendment-now"].exists)
        XCTAssertFalse(app.buttons["pause-route-amendment"].exists)
        XCTAssertEqual(map.frame, before)
        let plot = app.buttons["toggle-amendment-plotting"]
        XCTAssertFalse(plot.exists)
        captureAmendmentState("ap01-open-\(landscape ? "landscape" : "portrait")", in: app)
        if UIDevice.current.userInterfaceIdiom == .pad && !landscape && !largerText {
            assertPortraitConsoleRenderedBoundary(mapFrame: before, in: app)
        }
        let leg = app.buttons.matching(identifier: "edit-amendment-leg").firstMatch
        XCTAssertTrue(leg.waitForExistence(timeout: 5))
        leg.tap()
        XCTAssertTrue(app.descendants(matching: .any)["amendment-chart-panel"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(map.frame, before)
        captureAmendmentState("ap01-editor-\(landscape ? "landscape" : "portrait")", in: app)
        pencil.tap()
        XCTAssertTrue(arm.waitForNonExistence(timeout: 5))
        XCTAssertEqual(map.frame, before)
        if largerText {
            let console = app.descendants(matching: .any)["compact-cockpit-console"].firstMatch
            for _ in 0..<4 where !app.buttons["waypoint-identified"].isHittable { console.swipeUp() }
        }
        XCTAssertTrue(app.buttons["waypoint-identified"].isHittable)
        XCTAssertFalse(app.buttons["reached-now"].exists)
        captureAmendmentState("ap01-closed-\(landscape ? "landscape" : "portrait")", in: app)
        pencil.tap()
        XCTAssertTrue(arm.waitForExistence(timeout: 5))
        XCTAssertFalse(plot.exists)
        XCTAssertEqual(map.frame, before)
        XCTAssertTrue(app.descendants(matching: .any)["amendment-chart-panel"].firstMatch.exists)
    }

    /// The map frame alone cannot detect a console background painting outside its frame.
    /// This disposable chart fixture has a distinct left edge above the console.
    @MainActor
    private func assertPortraitConsoleRenderedBoundary(mapFrame: CGRect, in app: XCUIApplication) {
        let screenshot = app.screenshot().image
        guard let image = screenshot.cgImage else {
            XCTFail("Missing screenshot pixels")
            return
        }
        let bytesPerRow = image.width * 4
        var pixels = [UInt8](repeating: 0, count: bytesPerRow * image.height)
        let rendered = pixels.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(
                data: bytes.baseAddress, width: image.width, height: image.height,
                bitsPerComponent: 8, bytesPerRow: bytesPerRow,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        XCTAssertTrue(rendered)
        guard rendered else { return }
        let scaleX = CGFloat(image.width) / app.frame.width
        let scaleY = CGFloat(image.height) / app.frame.height
        let x = Int(2 * scaleX)
        func rgb(at screenY: CGFloat) -> [Int]? {
            let y = Int((screenY - app.frame.minY) * scaleY)
            guard (0..<image.height).contains(y), (0..<image.width).contains(x) else { return nil }
            let offset = y * bytesPerRow + x * 4
            return pixels[offset..<(offset + 3)].map(Int.init)
        }
        guard let above = rgb(at: mapFrame.maxY - 2), let below = rgb(at: mapFrame.maxY + 2) else {
            XCTFail("Console boundary must be inside the screenshot")
            return
        }
        let difference = zip(above, below).map { abs($0 - $1) }.max() ?? 0
        XCTAssertGreaterThan(difference, 12, "The fixture chart must remain visible above the console background")
    }

    @MainActor
    func testAmendmentLifecycleBadgeStaysArmedUntilManualStart() throws {
        try verifyAcceptedAmendmentLifecycle()
    }

    @MainActor
    func testAcceptedLifecycleInspectionInLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape only")
        try verifyAcceptedAmendmentLifecycle(landscape: true)
    }

    @MainActor
    func testAcceptedLifecycleInspectionWithLargerText() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Deferred Larger Text variant on iPad; requires explicit authorization")
        try verifyAcceptedAmendmentLifecycle(largerText: true)
    }

    @MainActor
    private func verifyAcceptedAmendmentLifecycle(landscape: Bool = false, largerText: Bool = false) throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try crossingAmendmentPlanData(), progressionPolicy: "manual",
            preferredContentSizeCategory: largerText ? "UICTContentSizeCategoryAccessibilityXXXL" : nil,
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE": "armed"])
        if landscape { XCUIDevice.shared.orientation = .landscapeLeft }
        startAmendmentFixture(in: app)
        let start = app.buttons["start-leg"]
        let pending = app.buttons["pending-amendment-pencil"]
        XCTAssertTrue(pending.waitForExistence(timeout: 8))
        XCTAssertEqual(pending.value as? String, "Armed · awaiting departure")
        captureEvidence("ap12-armed")
        reportDestinationReached(in: app)
        XCTAssertTrue(start.waitForExistence(timeout: 8))
        let pencil = app.buttons["flying-amendment-pencil"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 5))
        XCTAssertEqual(pencil.value as? String, "Armed · awaiting Start leg")
        let console = app.descendants(matching: .any)["route-amendment-console"].firstMatch
        func inspect(_ state: String) {
            pencil.tap()
            XCTAssertTrue(console.waitForExistence(timeout: 5))
            XCTAssertFalse(app.buttons["disarm-and-edit"].exists)
            XCTAssertFalse(app.buttons["disarm-and-discard"].exists)
            XCTAssertFalse(app.buttons["arm-amendment"].exists)
            XCTAssertFalse(app.buttons["start-amendment-now"].exists)
            captureEvidence("ap12-" + state + "-inspection")
            tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch, in: console)
            let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
            XCTAssertTrue(panel.waitForExistence(timeout: 4))
            XCTAssertEqual(app.pickerWheels.count, 0)
            XCTAssertFalse(app.buttons["save-amendment-leg-values"].exists)
            captureEvidence("ap12-" + state + "-values")
            tapChartPanelControl(app.buttons["close-accepted-amendment-leg"], in: panel)
            pencil.tap()
            XCTAssertTrue(console.waitForNonExistence(timeout: 4))
        }
        captureEvidence("ap12-awaiting-cockpit")
        inspect("awaiting")
        XCTAssertTrue(start.isHittable)
        start.tap()
        closeStartChecklist(in: app)
        XCTAssertEqual(pencil.value as? String, "Flying · read-only")
        captureEvidence("ap12-flying-cockpit")
        inspect("flying")
        XCTAssertTrue(app.buttons["waypoint-identified"].isHittable)
    }

    @MainActor
    func testAmendmentUnsavedIndicatorIsIndependentFromReadyAndVisibility() throws {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] = try crossingAmendmentPlanData().base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE"] = "armed"
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_CONFIRMATION"] = "1"
        app.launchForTesting()
        let start = app.buttons["start-leg"]
        XCTAssertTrue(start.waitForExistence(timeout: 8))
        start.tap()
        closeStartChecklist(in: app)
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 8))
        pencil.tap()
        XCTAssertTrue(app.staticTexts["amendment-save-failed"].waitForExistence(timeout: 8))
        XCTAssertEqual(pencil.value as? String, "Ready · not armed, changes not saved")
        captureAmendmentState("ap01-ready-unsaved-open", in: app)
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let frame = map.frame
        pencil.tap()
        XCTAssertTrue(app.staticTexts["amendment-save-failed"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(pencil.value as? String, "Ready · not armed, changes not saved")
        XCTAssertEqual(map.frame, frame)
        XCTAssertTrue(app.buttons["waypoint-identified"].isHittable)
        captureAmendmentState("ap01-ready-unsaved-closed", in: app)
    }

    @MainActor
    func testAmendmentIncompletePencilRetainsDraftWithoutDiscardDialog() throws {
        let app = launchCockpit(planData: try crossingAmendmentPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 5))
        pencil.tap()
        chooseAmendmentWaypoint("Kadima", in: app)
        XCTAssertEqual(pencil.value as? String, "Incomplete draft")
        captureAmendmentState("ap01-incomplete-open", in: app)
        pencil.tap()
        XCTAssertEqual(app.alerts.count, 0)
        XCTAssertEqual(pencil.value as? String, "Incomplete draft")
        captureAmendmentState("ap01-incomplete-closed", in: app)
        pencil.tap()
        XCTAssertFalse(app.buttons["toggle-amendment-plotting"].exists)
        XCTAssertEqual(pencil.value as? String, "Incomplete draft")
        XCTAssertTrue(app.staticTexts["Add another point or rejoin the route."].exists)
    }

    @MainActor
    func testAmendmentWorkspaceUntouchedExitAndPlottingSwitch() throws {
        let app = launchCockpit(planData: try crossingAmendmentPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 5))
        pencil.tap()
        let plot = app.buttons["toggle-amendment-plotting"]
        XCTAssertFalse(plot.exists)
        captureAmendmentState("ap01-none-open", in: app)
        XCTAssertFalse(plot.exists)
        pencil.tap()
        XCTAssertEqual(pencil.value as? String, "")
        captureAmendmentState("ap01-none-closed", in: app)
        XCTAssertFalse(app.buttons["resume-route-amendment"].exists)
        pencil.tap()
        XCTAssertFalse(plot.exists)
        XCTAssertGreaterThanOrEqual(pencil.frame.width, 44)
        XCTAssertGreaterThanOrEqual(pencil.frame.height, 44)
    }

    @MainActor
    func testRouteAmendmentExposesWaypointAndResumeControlsWithAccessibilityText() throws {
        let app = launchCockpit(
            planData: try realFlightPlanData(named: "llhz-llib-via-jerusalem"),
            preferredContentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL"
        )
        let startLeg = app.buttons["start-leg"]
        startLeg.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        if startLeg.exists { startLeg.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).tap() }
        let close = app.buttons["leg-start-checklist-close"]
        if close.exists { close.tap() }
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(pencil.frame.width, 44)
        XCTAssertGreaterThanOrEqual(pencil.frame.height, 44)
        pencil.tap()
        chooseAmendmentWaypoint("שפיים", in: app)
        captureAmendmentState("accessibility-text", in: app)
        app.buttons["amend-route"].tap()
        let play = app.buttons["amend-route"]
        XCTAssertEqual(play.label, "Amend route")
        XCTAssertGreaterThanOrEqual(play.frame.width, 44)
        XCTAssertGreaterThanOrEqual(play.frame.height, 44)
        play.tap()
        XCTAssertEqual(play.value as? String, "Incomplete draft")
        XCTAssertFalse(app.buttons["toggle-amendment-plotting"].exists)
    }

    @MainActor
    private func openAmendmentCheck(in app: XCUIApplication, console: XCUIElement) {
        tapAmendmentControl(app.buttons.matching(identifier: "edit-amendment-leg").firstMatch, in: console)
        let panel = app.descendants(matching: .any)["amendment-chart-panel"].firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 4))
        tapChartPanelControl(app.buttons["check-working-amendment-leg"], in: panel)
    }

    @MainActor
    private func chooseAmendmentWaypoint(_ name: String, in app: XCUIApplication) {
        openAmendmentMapInput(in: app)
        let point = app.buttons.matching(
            NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "amendment-route-waypoint", name)
        ).firstMatch
        revealAmendmentInput(point, in: app)
        point.tap()
        XCTAssertTrue(point.waitForNonExistence(timeout: 4))
        XCTAssertTrue(app.navigationBars["Route waypoints"].waitForNonExistence(timeout: 4))
    }

    @MainActor
    private func revealAmendmentInput(_ point: XCUIElement, in app: XCUIApplication) {
        // The medium sheet lazily loads rows below the correction actions. Expand/scroll
        // before querying a waypoint, rather than treating virtualization as missing data.
        let inputLists = app.collectionViews.containing(.button, identifier: "Use map center")
        XCTAssertTrue(inputLists.firstMatch.waitForExistence(timeout: 4))
        // A regular-width cockpit also has a sidebar collection. Resolve the input
        // list by its action, then retain its index while lazy rows scroll that action away.
        guard let list = app.collectionViews.allElementsBoundByIndex.first(where: {
            $0.buttons["Use map center"].exists
        }) else {
            XCTFail("Could not locate the route waypoint sheet's collection")
            return
        }
        for _ in 0..<8 {
            if point.exists && point.isHittable && list.frame.contains(point.frame) { break }
            list.swipeUp()
        }
        XCTAssertTrue(point.waitForExistence(timeout: 3))
        XCTAssertTrue(point.isHittable)
        XCTAssertTrue(list.frame.contains(point.frame), "Waypoint must be inside the sheet viewport")
    }

    @MainActor
    private func beginAmendmentReturnChoice(in app: XCUIApplication) {
        XCTAssertFalse(app.buttons["change-amendment-return"].exists)
    }

    @MainActor
    private func openLoadedFlightPlan(in app: XCUIApplication) {
        tab(named: "Flight Plans", in: app).tap()
        let loaded = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'flight-plan-row-' AND label CONTAINS 'Loaded in Cockpit'")).firstMatch
        if loaded.waitForExistence(timeout: 5) { loaded.tap() }
        XCTAssertTrue(app.descendants(matching: .any)["flight-plan-inspection"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func openAmendmentMapInput(in app: XCUIApplication) {
        let input = app.buttons["amendment-map-input"]
        XCTAssertTrue(input.waitForExistence(timeout: 4))
        input.tap()
        XCTAssertTrue(app.buttons["Use map center"].waitForExistence(timeout: 4))
    }

    @MainActor
    private func captureAmendmentState(_ name: String, in app: XCUIApplication) {
        captureEvidence("Route amendment - \(name)")
    }


    @MainActor
    func testAdaptiveCockpitKeepsOperationalActionsAvailableAcrossOrientations() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchCockpit(planData: try oneLegPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)

        let orientations: [UIDeviceOrientation] = UIDevice.current.userInterfaceIdiom == .pad
            ? [.portrait, .landscapeLeft] : [.portrait]
        for orientation in orientations {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(app.buttons["waypoint-identified"].waitForExistence(timeout: 2))
            XCTAssertFalse(app.buttons["reached-now"].exists)
            XCTAssertTrue(app.descendants(matching: .any)["aviation-map"].exists)
            XCTAssertTrue(app.descendants(matching: .any)["cockpit-time"].exists)
            XCTAssertTrue(app.descendants(matching: .any)["cockpit-eta"].exists)
            captureEvidence(orientation == .portrait ? "Evidence portrait" : "Evidence landscape")
        }

        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    func testCompactChecklistPresentsAsDismissibleSheet() throws {
        let app = launchCockpit(planData: try oneLegPlanData())

        app.buttons["start-leg"].tap()

        let checklist = app.descendants(matching: .any)["leg-start-checklist"]
        XCTAssertTrue(checklist.waitForExistence(timeout: 2))
        let done = app.buttons["leg-start-checklist-close"]
        let noted = app.buttons["leg-start-checklist-noted"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertTrue(noted.exists)
        XCTAssertGreaterThanOrEqual(done.frame.width, 44)
        XCTAssertGreaterThanOrEqual(done.frame.height, 44)
        XCTAssertGreaterThanOrEqual(noted.frame.minX - checklist.frame.minX, 19.5)
        XCTAssertGreaterThanOrEqual(checklist.frame.maxX - noted.frame.maxX, 19.5)
        done.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()

        let chip = app.buttons["leg-start-checklist-chip"]
        XCTAssertTrue(chip.waitForExistence(timeout: 5))
        XCTAssertEqual(chip.label, "Checklist")
    }

    @MainActor
    func testChecklistActionsRemainReachableWithAccessibilityText() throws {
        let app = launchCockpit(
            planData: try oneLegPlanData(),
            preferredContentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL"
        )

        app.buttons["start-leg"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["leg-start-checklist"].waitForExistence(timeout: 2))
        let done = app.buttons["leg-start-checklist-close"]
        let noted = app.buttons["leg-start-checklist-noted"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(done.frame.width, 44)
        XCTAssertGreaterThanOrEqual(done.frame.height, 44)
        XCTAssertTrue(noted.exists)
        XCTAssertGreaterThanOrEqual(noted.frame.height, 44)
    }

    @MainActor
    func testCockpitToolbarPreferenceLifecycleAndRetry() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE": "1"
        ])
        let fit = app.buttons["show-whole-active-leg"]
        XCTAssertTrue(fit.exists)
        captureEvidence("320 toolbar Ready")
        openSettings(in: app)
        let row = app.buttons["settings-map-toolbar"]
        XCTAssertTrue(row.waitForExistence(timeout: 4))
        row.tap()
        captureEvidence("320 toolbar Settings default")
        app.buttons["toolbar-visibility-choice-onMapTap"].tap()
        XCTAssertTrue(app.staticTexts["settings-save-error"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["toolbar-visibility-choice-alwaysVisible"].isSelected)
        captureEvidence("320 toolbar Settings failed save")
        assertPendingTapTarget(app.buttons["settings-retry"])
        app.buttons["settings-retry"].tap()
        XCTAssertTrue(app.staticTexts["settings-save-error"].waitForNonExistence(timeout: 4))
        XCTAssertTrue(app.buttons["toolbar-visibility-choice-onMapTap"].isSelected)
        captureEvidence("320 toolbar Settings map tap")
        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(fit.waitForNonExistence(timeout: 4))
        captureEvidence("320 toolbar hidden")
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let panStart = map.coordinate(withNormalizedOffset: .init(dx: 0.3, dy: 0.4))
        panStart.press(forDuration: 0.1, thenDragTo: panStart.withOffset(.init(dx: 20, dy: 15)))
        XCTAssertFalse(fit.exists, "Panning must not reveal hidden toolbar")
        map.coordinate(withNormalizedOffset: .init(dx: 0.1, dy: 0.3)).tap()
        XCTAssertTrue(fit.waitForExistence(timeout: 3))
        fit.tap()
        app.buttons["navigation-map-layers"].tap()
        let close = app.buttons["close-navigation-map"]
        XCTAssertTrue(close.waitForExistence(timeout: 3))
        let drift = app.switches["map-tools-toggle-drift-lines"].firstMatch
        XCTAssertTrue(drift.exists)
        XCTAssertFalse(app.buttons["map-tools-inspect-flight-plan"].exists)
        captureEvidence("320 toolbar panel held")
        // Real inactivity while the panel is held must not expire the toolbar.
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertFalse(fit.waitForNonExistence(timeout: 4.2))
        } else {
            XCTAssertFalse(close.waitForNonExistence(timeout: 4.2))
        }
        close.tap()
        XCTAssertTrue(fit.exists)
        XCTAssertTrue(fit.waitForNonExistence(timeout: 6))
        XCTAssertTrue(app.buttons["start-leg"].exists, "Presentation must not start timing")
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE")
        app.launchForTesting()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 5))
        XCTAssertFalse(fit.exists, "Same disposable preferences survive relaunch")
        openSettings(in: app)
        app.buttons["settings-map-toolbar"].tap()
        XCTAssertTrue(app.buttons["toolbar-visibility-choice-onMapTap"].isSelected)
        app.buttons["toolbar-visibility-choice-alwaysVisible"].tap()
        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(fit.waitForExistence(timeout: 3))
        XCTAssertFalse(fit.waitForNonExistence(timeout: 4.2))
    }

    @MainActor
    func testCockpitToolbarControlsAndLaterReadyAmendment() throws {
        let app = launchCockpit(planData: try twoLegPlanData(), progressionPolicy: "manual")
        let identifiers = ["show-whole-active-leg", "show-destination-waypoint", "navigation-map-layers", "map-tools-charts"]
        for identifier in identifiers {
            let button = app.buttons[identifier]
            XCTAssertTrue(button.exists)
            assertPendingTapTarget(button)
        }
        let pencil = app.buttons["amend-route"]
        XCTAssertTrue(pencil.exists)
        XCTAssertFalse(pencil.isEnabled, "Initial Ready reserves a disabled pencil")
        assertPendingTapTarget(pencil)
        let readyFrames = identifiers.map { app.buttons[$0].frame }
        XCTAssertLessThan(pencil.frame.maxY, readyFrames[0].minY)
        captureEvidence("320 pencil first Ready")
        app.buttons["show-whole-active-leg"].tap()
        app.buttons["show-destination-waypoint"].tap()
        XCTAssertTrue(app.buttons["start-leg"].exists)
        startAmendmentFixture(in: app)
        XCTAssertTrue(pencil.isEnabled)
        for (index, identifier) in identifiers.enumerated() {
            XCTAssertEqual(app.buttons[identifier].frame.minY, readyFrames[index].minY, accuracy: 0.5)
            XCTAssertEqual(app.buttons[identifier].frame.minX, readyFrames[index].minX, accuracy: 0.5)
        }
        captureEvidence("320 toolbar Active")
        reportDestinationReached(in: app)
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["amend-route"].exists, "Later Ready retains amendment access")
        captureEvidence("320 toolbar later Ready")
        app.buttons["amend-route"].tap()
        let input = app.buttons["amendment-map-input"]
        XCTAssertTrue(input.waitForExistence(timeout: 4))
        XCTAssertLessThan(pencil.frame.maxY, app.buttons[identifiers[0]].frame.minY)
        for (index, identifier) in identifiers.enumerated() {
            XCTAssertEqual(app.buttons[identifier].frame.minY, readyFrames[index].minY, accuracy: 0.5)
        }
        let discard = app.buttons["discard-amendment-draft"]
        let arm = app.buttons["arm-amendment"]
        XCTAssertLessThan(discard.frame.midX, input.frame.midX)
        XCTAssertLessThan(input.frame.midX, arm.frame.midX)
        assertPendingTapTarget(input)
        captureEvidence("320 Route input order")
        input.tap()
        XCTAssertTrue(app.buttons["Use map center"].waitForExistence(timeout: 3))
        app.navigationBars["Route waypoints"].buttons["Done"].tap()
        XCTAssertTrue(input.waitForExistence(timeout: 3))
        input.tap()
        XCTAssertTrue(app.buttons["Use map center"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testCompactRestingCockpitKeepsMapAndOperationalScanVisibleWithoutScrolling() throws {
        let app = launchCockpit(planData: try oneLegPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)

        let requiredElements = [
            ("map", app.descendants(matching: .any)["aviation-map"]),
            ("heading", app.buttons["cockpit-heading"]),
            ("timer", app.descendants(matching: .any)["cockpit-time"]),
            ("ETA", app.descendants(matching: .any)["cockpit-eta"]),
            ("altitude", app.descendants(matching: .any)["cockpit-altitude"]),
            ("Planned now", app.descendants(matching: .any)["planned-now"]),
            ("Planned next", app.descendants(matching: .any)["planned-next"])
        ]

        for (name, element) in requiredElements {
            XCTAssertTrue(element.waitForExistence(timeout: 3), "Missing \(name)")
            XCTAssertTrue(element.frame.intersects(app.frame), "Off-screen \(name)")
        }

        let identified = app.buttons["waypoint-identified"]
        XCTAssertEqual(identified.label, "Report destination identified")
        XCTAssertFalse(app.buttons["reached-now"].exists)
        XCTAssertTrue(identified.isHittable)
        let mapFrame = app.descendants(matching: .any)["aviation-map"].frame
        XCTAssertGreaterThan(mapFrame.height, identified.frame.maxY - mapFrame.maxY)
        if UIDevice.current.userInterfaceIdiom == .phone {
            app.buttons["collapse-phone-console"].tap()
            XCTAssertTrue(app.buttons["expand-phone-console"].waitForExistence(timeout: 4))
            XCTAssertTrue(identified.isHittable)
            XCTAssertTrue(app.descendants(matching: .any)["cockpit-time"].exists)
            app.buttons["expand-phone-console"].tap()
            for (name, element) in requiredElements {
                XCTAssertTrue(element.exists, "Expansion restores \(name)")
            }
        }
    }

    @MainActor
    func testPhoneConsoleChoiceFailureRetryAndRelaunch() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone)
        let app = launchCockpit(planData: try oneLegPlanData(), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE": "1"
        ])
        let collapse = app.buttons["collapse-phone-console"]
        XCTAssertTrue(collapse.waitForExistence(timeout: 4))
        assertPendingTapTarget(collapse)
        captureEvidence("321 Ready expanded")
        collapse.tap()
        XCTAssertTrue(app.staticTexts["console-save-error"].waitForExistence(timeout: 4))
        XCTAssertTrue(collapse.exists, "A failed save keeps the effective expanded choice")
        XCTAssertTrue(app.buttons["start-leg"].isHittable)
        captureEvidence("321 preference failure")
        assertPendingTapTarget(app.buttons["console-save-retry"])
        app.buttons["console-save-retry"].tap()
        let expand = app.buttons["expand-phone-console"]
        XCTAssertTrue(expand.waitForExistence(timeout: 4))
        XCTAssertFalse(app.staticTexts["console-save-error"].exists)
        assertPendingTapTarget(expand)
        XCTAssertTrue(app.buttons["start-leg"].isHittable)
        captureEvidence("321 Ready collapsed")
        tab(named: "Flight Plans", in: app).tap()
        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(expand.waitForExistence(timeout: 4))
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "NAVIGATION_FLIGHT_UI_TEST_SETTINGS_FAILURE_ONCE")
        app.launchForTesting()
        XCTAssertTrue(expand.waitForExistence(timeout: 5), "Reuse the same disposable preferences identity")
        expand.tap()
        XCTAssertTrue(collapse.waitForExistence(timeout: 4))
        app.terminate()
        app.launchForTesting()
        XCTAssertTrue(collapse.waitForExistence(timeout: 5), "Expanded choice also survives relaunch")
    }

    @MainActor
    func testCollapsedPhoneConsolePreservesProgressionCameraAndAmendment() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone)
        let app = launchCockpit(planData: try oneLegPlanData(), fixtureEnvironment: [
            "NAVIGATION_FLIGHT_UI_TEST_CAMERA": "1"
        ])
        let map = app.descendants(matching: .any)["aviation-map"].firstMatch
        let collapse = app.buttons["collapse-phone-console"]
        let expand = app.buttons["expand-phone-console"]
        let expandedHeight = map.frame.height
        let readyCamera = try settledCameraValues(of: map)
        let renderer = try rendererObservation(of: map)["renderer"] as? String
        XCTAssertNotNil(renderer)
        collapse.tap()
        XCTAssertTrue(expand.waitForExistence(timeout: 4))
        XCTAssertEqual(map.frame.height - expandedHeight, 196, accuracy: 1)
        assertCamera(readyCamera, remainsOn: map)
        XCTAssertEqual(try rendererObservation(of: map)["renderer"] as? String, renderer)
        XCTAssertFalse(app.buttons["cockpit-heading"].exists)
        XCTAssertFalse(app.buttons["position-check-control"].exists)
        app.buttons["start-leg"].tap()
        XCTAssertTrue(app.buttons["leg-start-checklist-close"].waitForExistence(timeout: 4), "Collapse does not suppress the start checklist")
        captureEvidence("321 collapsed start checklist")
        closeStartChecklist(in: app)
        let identify = app.buttons["waypoint-identified"]
        XCTAssertTrue(identify.waitForExistence(timeout: 4))
        assertPendingTapTarget(identify)
        let activeCamera = try settledCameraValues(of: map)
        captureEvidence("321 Active collapsed identify")
        expand.tap()
        XCTAssertTrue(collapse.waitForExistence(timeout: 4))
        assertCamera(activeCamera, remainsOn: map)
        XCTAssertEqual(try rendererObservation(of: map)["renderer"] as? String, renderer)
        XCTAssertTrue(app.buttons["position-check-control"].isHittable)
        captureEvidence("321 Active expanded")
        collapse.tap()
        XCTAssertTrue(expand.waitForExistence(timeout: 4))
        identify.tap()
        let reached = app.buttons["waypoint-reached"]
        XCTAssertTrue(reached.waitForExistence(timeout: 4))
        captureEvidence("321 Active collapsed reached")
        app.buttons["amend-route"].tap()
        XCTAssertTrue(app.buttons["amendment-map-input"].waitForExistence(timeout: 4))
        XCTAssertFalse(expand.exists, "Amendment retains its established console")
        app.buttons["discard-amendment-draft"].tap()
        XCTAssertTrue(expand.waitForExistence(timeout: 4), "Amendment exit restores the saved collapsed choice")
        reached.tap()
        XCTAssertTrue(app.buttons["navigation-complete"].waitForExistence(timeout: 4))
        captureEvidence("321 completed collapsed")
        XCTAssertTrue(expand.exists)
        app.buttons["navigation-complete"].tap()
        XCTAssertTrue(app.staticTexts["navigation-complete-committed"].waitForExistence(timeout: 5))
        expand.tap()
        app.buttons["recording-status"].tap()
        app.buttons["end-recording"].tap()
        let confirmation = app.alerts["End this Flight?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 4))
        captureEvidence("321 recording confirmation retained")
        confirmation.buttons["Cancel"].tap()
        XCTAssertTrue(confirmation.waitForNonExistence(timeout: 4))
        collapse.tap()
        XCTAssertTrue(expand.waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["navigation-complete-committed"].exists)
    }

    @MainActor
    func testCollapsedPhoneConsoleRetainsCompletedSummaryAndContinuation() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone)
        let app = launchCockpit(planData: try completedSummaryPlanData(), positionCheckState: "ready",
            fixtureEnvironment: ["NAVIGATION_FLIGHT_UI_TEST_COMPLETION_ACTIONS": "stopped",
                "NAVIGATION_FLIGHT_UI_TEST_COMPLETED_SUMMARY": "normal",
                "NAVIGATION_FLIGHT_UI_TEST_CONTINUATION": "available"])
        app.buttons["collapse-phone-console"].tap()
        let expand = app.buttons["expand-phone-console"]
        XCTAssertTrue(expand.waitForExistence(timeout: 4))
        startAmendmentFixture(in: app)
        let back = app.buttons["completion-return-to-flight"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        back.tap()
        let summary = app.buttons["view-flight-summary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertTrue(expand.exists)
        assertPendingTapTarget(summary)
        XCTAssertTrue(summary.isHittable)
        XCTAssertFalse(app.buttons["continue-this-flight"].exists, "Secondary actions require expansion")
        captureEvidence("321 summary primary collapsed")
        expand.tap()
        XCTAssertTrue(app.buttons["continue-this-flight"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["continue-this-flight"].isHittable)
        captureEvidence("321 summary continuation expanded")
        app.buttons["collapse-phone-console"].tap()
        XCTAssertTrue(expand.waitForExistence(timeout: 4))
        summary.tap()
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        captureEvidence("321 summary opened from collapsed")
        back.tap()
        XCTAssertTrue(expand.waitForExistence(timeout: 5))
    }

    @MainActor
    func testFrequencyPlanDisclosureOpensAndClosesWithoutReplacingRestingReferences() throws {
        let app = launchCockpit(planData: try oneLegPlanData())
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)

        let plannedNow = app.descendants(matching: .any)["planned-now"]
        let plannedNext = app.descendants(matching: .any)["planned-next"]
        XCTAssertTrue(plannedNow.waitForExistence(timeout: 3))
        XCTAssertTrue(plannedNext.exists)

        if app.buttons["open-frequency-plan"].exists {
            app.buttons["open-frequency-plan"].tap()
        } else {
            app.buttons["planned-now"].tap()
        }

        let panel = app.staticTexts["frequency-plan-title"]
        XCTAssertTrue(panel.waitForExistence(timeout: 3))
        XCTAssertEqual(panel.label, "Frequency plan")
        XCTAssertTrue(app.staticTexts["Imported planning data—not live radio state"].exists)
        XCTAssertTrue(app.staticTexts["These values come from the imported plan. The app does not know what is tuned."].exists)
        XCTAssertFalse(app.staticTexts["Not tuned"].exists)

        app.buttons["close-frequency-plan"].tap()

        XCTAssertTrue(panel.waitForNonExistence(timeout: 3))
        XCTAssertTrue(plannedNow.exists)
        XCTAssertTrue(plannedNext.exists)
    }

    @MainActor
    func testAccessibilityTextUsesScrollableCompactConsoleWithoutTruncatingActions() throws {
        let app = launchCockpit(
            planData: try oneLegPlanData(),
            preferredContentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL"
        )
        app.buttons["start-leg"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["compact-cockpit-console"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)
        XCTAssertFalse(app.buttons["reached-now"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["planned-frequencies"].exists)
    }

    @MainActor
    func testPositionCheckAccessibilityTextStacksDistinctReachableActions() throws {
        let app = launchCockpit(
            planData: try oneLegPlanData(),
            preferredContentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL",
            positionCheckState: "ready"
        )
        app.buttons["start-leg"].tap()

        let positionCheck = app.buttons["position-check-control"]
        let waypointIdentified = app.buttons["waypoint-identified"]
        XCTAssertTrue(positionCheck.waitForExistence(timeout: 3))
        XCTAssertTrue(waypointIdentified.exists)
        XCTAssertTrue(positionCheck.label.contains("Position Check, Ready"))
        XCTAssertEqual(positionCheck.value as? String, "GPS Ready")
        XCTAssertLessThan(positionCheck.frame.maxY, waypointIdentified.frame.minY)

        XCTAssertTrue(positionCheck.isHittable)
        app.swipeUp()
        XCTAssertTrue(waypointIdentified.isHittable)
        XCTAssertFalse(app.buttons["reached-now"].exists)
    }

    @MainActor
    func testPositionCheckPermissionEducationCanContinueManually() throws {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] = try oneLegPlanData().base64EncodedString()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_EDUCATION"] = "1"
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_STATE"] = "permission-required"
        app.launchForTesting()

        XCTAssertTrue(app.descendants(matching: .any)["position-check-permission-education"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Allow Location for Position Check"].exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'ten seconds'")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'active Flight'")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'background'")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'on this device'")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'export'")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'force-quit'")).firstMatch.exists)
        app.buttons["position-check-not-now"].tap()

        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testPositionCheckReadinessFixturesPreserveManualNavigationAndHideGPSValues() throws {
        let fixtures = [
            ("ready", "Ready"),
            ("acquiring", "Acquiring"),
            ("unavailable", "Unavailable"),
            ("permission-required", "Permission Required")
        ]

        for (fixture, status) in fixtures {
            let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: fixture)
            startAmendmentFixture(in: app)

            let control = app.descendants(matching: .any)["position-check-control"]
            XCTAssertTrue(control.waitForExistence(timeout: 3), "Missing \(status) fixture")
            XCTAssertTrue(control.label.contains(status))
            assertPhoneActionAlignment(in: app, actionIdentifier: "waypoint-identified")
            captureEvidence("262 revision04 Position Check \(fixture)")
            XCTAssertTrue(control.label.contains("Position Check"))
            XCTAssertFalse(control.label.contains("32."))
            XCTAssertFalse(control.label.localizedCaseInsensitiveContains("metres"))
            XCTAssertFalse(control.label.localizedCaseInsensitiveContains("accuracy 50"))
            XCTAssertTrue(app.buttons["waypoint-identified"].exists)
            XCTAssertFalse(app.buttons["reached-now"].exists)
            app.terminate()
        }
    }

    @MainActor
    func testPositionCheckRequiresCompletedHoldAndCanEndEarly() throws {
        XCUIDevice.shared.orientation = .portrait
        try verifyPositionCheckHalfSecondHold()
    }

    @MainActor
    func testPositionCheckHalfSecondHoldLandscape() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        try verifyPositionCheckHalfSecondHold()
    }

    @MainActor
    private func verifyPositionCheckHalfSecondHold() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready")
        startAmendmentFixture(in: app)
        let control = app.descendants(matching: .any)["position-check-control"]
        XCTAssertTrue(control.waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(control.frame.height, 44)
        XCTAssertTrue(control.isHittable)
        captureEvidence("312 ready")

        control.tap()
        XCTAssertTrue(control.label.contains("Ready"))
        control.press(forDuration: 0.25)
        XCTAssertTrue(control.label.contains("Ready"), "An incomplete hold must not disclose position")
        XCTAssertFalse(app.descendants(matching: .any)["position-check-recovery"].exists)

        control.press(forDuration: 0.65)
        XCTAssertTrue(control.label.contains("Active"), "Half-second hold must accept without a one-second wait")
        XCTAssertEqual(control.value as? String, "Tap to end")
        assertPhoneActionAlignment(in: app, actionIdentifier: "waypoint-identified")
        captureEvidence("312 active")
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)

        control.press(forDuration: 0.65)
        XCTAssertTrue(control.label.contains("Active"), "Restart release must not also tap to end")
        captureEvidence("312 restarted")
        control.tap()
        let ended = XCTNSPredicateExpectation(predicate: NSPredicate(format: "NOT (label CONTAINS 'Active')"), object: control)
        XCTAssertEqual(XCTWaiter.wait(for: [ended], timeout: 2), .completed)

        control.press(forDuration: 2)
        XCTAssertTrue(control.label.contains("Active"), "A continuous hold must not end disclosure on release")
        control.press(forDuration: 2)
        XCTAssertTrue(control.label.contains("Active"), "A continuous restart must retain disclosure")
        control.tap()
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS 'Ready'"), object: control)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 2), .completed)
        captureEvidence("312 ended")
        control.press(forDuration: 0.25)
        XCTAssertTrue(control.label.contains("Ready"), "The next contact still requires a completed hold")
    }

    @MainActor
    func testPositionCheckRecoveryOutcomeFixtures() throws {
        let fixtures = [
            ("recovery-available", "Rejoin active leg"),
            ("on-track", "ON TRACK"),
            ("position-only", "POSITION ONLY"),
            ("no-sensible-intercept", "NO SENSIBLE INTERCEPT"),
            ("extreme-displacement", "OUTSIDE RECOVERY RANGE")
        ]

        for (fixture, expectedText) in fixtures {
            let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: fixture)
            app.buttons["start-leg"].tap()
            closeStartChecklist(in: app)
            let control = app.descendants(matching: .any)["position-check-control"]
            XCTAssertTrue(control.waitForExistence(timeout: 3))
            control.press(forDuration: 1.1)
            let recovery = app.descendants(matching: .any)["position-check-recovery"]
            XCTAssertTrue(recovery.waitForExistence(timeout: 3), "Missing recovery presentation for \(fixture)")
            XCTAssertTrue(recovery.label.contains(expectedText), "Unexpected recovery presentation for \(fixture): \(recovery.label)")
            XCTAssertTrue(app.buttons["waypoint-identified"].exists)
            app.terminate()
        }
    }

    @MainActor
    func testPositionCheckAcquisitionCanBeCancelled() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "acquiring")
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let control = app.descendants(matching: .any)["position-check-control"]
        XCTAssertTrue(control.waitForExistence(timeout: 3))

        control.press(forDuration: 1.1)
        XCTAssertTrue(control.label.contains("Acquiring"))
        XCTAssertEqual(control.value as? String, "Tap to cancel")
        assertPhoneActionAlignment(in: app, actionIdentifier: "waypoint-identified")
        captureEvidence("262 revision04 Position Check requesting")

        control.tap()
        let cancelled = NSPredicate(format: "NOT (value CONTAINS 'Tap to cancel')")
        expectation(for: cancelled, evaluatedWith: control)
        waitForExpectations(timeout: 2)
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)
    }

    @MainActor
    func testPositionCheckSignalLossClearsDisclosureAndPreservesManualControls() throws {
        let app = launchCockpit(
            planData: try oneLegPlanData(),
            positionCheckState: "signal-loss",
            fixtureDelay: 12
        )
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let control = app.descendants(matching: .any)["position-check-control"]
        XCTAssertTrue(control.waitForExistence(timeout: 3))
        control.press(forDuration: 1.1)

        let recovery = app.descendants(matching: .any)["position-check-recovery"]
        XCTAssertTrue(recovery.waitForExistence(timeout: 3))
        let gpsLost = NSPredicate(format: "label CONTAINS 'GPS Lost'")
        expectation(for: gpsLost, evaluatedWith: control)
        waitForExpectations(timeout: 12)

        XCTAssertFalse(recovery.exists)
        XCTAssertTrue(control.label.contains("GPS Lost"))
        XCTAssertFalse(control.label.contains("Active"))
        assertPhoneActionAlignment(in: app, actionIdentifier: "waypoint-identified")
        captureEvidence("262 revision04 Position Check lost")
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)
        XCTAssertFalse(app.buttons["reached-now"].exists)
    }

    @MainActor
    func testPositionCheckPermissionRevocationFailsClosed() throws {
        let app = launchCockpit(
            planData: try oneLegPlanData(),
            positionCheckState: "permission-revoked",
            fixtureDelay: 12
        )
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let control = app.descendants(matching: .any)["position-check-control"]
        XCTAssertTrue(control.waitForExistence(timeout: 3))
        control.press(forDuration: 1.1)
        XCTAssertTrue(app.descendants(matching: .any)["position-check-recovery"].waitForExistence(timeout: 3))

        expectation(for: NSPredicate(format: "label CONTAINS 'Permission Required'"), evaluatedWith: control)
        waitForExpectations(timeout: 12)
        XCTAssertFalse(app.descendants(matching: .any)["position-check-recovery"].exists)
        XCTAssertEqual(control.value as? String, "Permission required")
        XCTAssertTrue(app.buttons["waypoint-identified"].exists)
    }

    @MainActor
    func testPositionCheckBackgroundAndTabExitRequireANewHold() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready")
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let control = app.descendants(matching: .any)["position-check-control"]
        XCTAssertTrue(control.waitForExistence(timeout: 3))
        control.press(forDuration: 1.1)
        XCTAssertTrue(control.label.contains("Active"))

        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(control.waitForExistence(timeout: 3))
        XCTAssertFalse(control.label.contains("Active"))

        control.press(forDuration: 1.1)
        XCTAssertTrue(control.label.contains("Active"))
        tab(named: "Flight Plans", in: app).tap()
        tab(named: "Cockpit", in: app).tap()
        XCTAssertTrue(control.waitForExistence(timeout: 3))
        XCTAssertFalse(control.label.contains("Active"))
    }

    @MainActor
    func testPositionCheckEndsWhenActiveFlightCompletes() throws {
        let app = launchCockpit(planData: try oneLegPlanData(), positionCheckState: "ready")
        app.buttons["start-leg"].tap()
        closeStartChecklist(in: app)
        let control = app.descendants(matching: .any)["position-check-control"]
        XCTAssertTrue(control.waitForExistence(timeout: 3))
        control.press(forDuration: 1.1)
        XCTAssertTrue(control.label.contains("Active"))

        app.buttons["waypoint-identified"].tap()
        app.buttons["waypoint-reached"].tap()
        XCTAssertTrue(control.waitForNonExistence(timeout: 3) || !control.label.contains("Active"))
    }

    @MainActor
    func testPositionCheckDisclosureAndAcquisitionExpireWithoutRetainingGPS() throws {
        let activeApp = launchCockpit(
            planData: try oneLegPlanData(),
            positionCheckState: "ready",
            positionCheckDuration: 1
        )
        activeApp.buttons["start-leg"].tap()
        closeStartChecklist(in: activeApp)
        let activeControl = activeApp.descendants(matching: .any)["position-check-control"]
        XCTAssertTrue(activeControl.waitForExistence(timeout: 3))
        activeControl.press(forDuration: 0.65)
        XCTAssertTrue(activeControl.label.contains("Active"))
        XCTAssertTrue(
            activeControl.waitForNonExistence(timeout: 2)
                || NSPredicate(format: "NOT (label CONTAINS 'Active')").evaluate(with: activeControl)
        )
        XCTAssertFalse(activeControl.label.localizedCaseInsensitiveContains("accuracy"))
        activeApp.terminate()

        let acquiringApp = launchCockpit(
            planData: try oneLegPlanData(),
            positionCheckState: "acquiring",
            positionCheckDuration: 1
        )
        acquiringApp.buttons["start-leg"].tap()
        closeStartChecklist(in: acquiringApp)
        let acquiringControl = acquiringApp.descendants(matching: .any)["position-check-control"]
        XCTAssertTrue(acquiringControl.waitForExistence(timeout: 3))
        acquiringControl.press(forDuration: 0.65)
        XCTAssertEqual(acquiringControl.value as? String, "Tap to cancel")
        let timedOut = NSPredicate(format: "value CONTAINS 'timed out'")
        expectation(for: timedOut, evaluatedWith: acquiringControl)
        waitForExpectations(timeout: 2)
        XCTAssertFalse(acquiringControl.label.localizedCaseInsensitiveContains("latitude"))
        XCTAssertTrue(acquiringApp.buttons["waypoint-identified"].exists)
        captureEvidence("312 acquisition timed out")
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launchForTesting()
        }
    }

    @MainActor
    private func recoveryApp(state: String?, planData: Data?, fixtureEnvironment: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        if let state { app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_RECOVERY_STATE"] = state }
        for (key, value) in fixtureEnvironment { app.launchEnvironment[key] = value }
        if let planData {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] = planData.base64EncodedString()
        }
        app.launchForTesting()
        return app
    }

    private func launchFlights(
        state: String,
        planData: Data? = nil,
        preferredContentSizeCategory: String? = nil,
        exportFailure: Bool = false,
        exportPreparationFailure: Bool = false,
        exportDelay: Bool = false,
        deletionFailure: Bool = false,
        debriefHasNoPosition: Bool = false,
        debriefHasShortDuration: Bool = false,
        debriefHasUnreliableCourse: Bool = false,
        amendmentTrack: String? = nil,
        debriefLongContent: Bool = false
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_INITIAL_SECTION"] = "flights"
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_FLIGHTS_STATE"] = state
        if exportFailure {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_EXPORT_FAILURE"] = "1"
        }
        if exportPreparationFailure {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_EXPORT_PREPARATION_FAILURE"] = "1"
        }
        if exportDelay {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_EXPORT_DELAY"] = "1"
        }
        if deletionFailure {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_DELETE_FAILURE"] = "1"
        }
        if debriefLongContent {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_DEBRIEF_LONG_CONTENT"] = "1"
        }
        if let amendmentTrack {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_DEBRIEF"] = amendmentTrack
        }
        if debriefHasNoPosition {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_DEBRIEF_NO_POSITION"] = "1"
        }
        if debriefHasShortDuration {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_SHORT_DEBRIEF"] = "1"
        }
        if debriefHasUnreliableCourse {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_UNRELIABLE_COURSE"] = "1"
        }
        if let planData {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] = planData.base64EncodedString()
        }
        if let preferredContentSizeCategory {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", preferredContentSizeCategory]
        }
        app.launchForTesting()
        return app
    }

    @MainActor
    private func openFlightDetail(id: String, in app: XCUIApplication) {
        let list = app.descendants(matching: .any)["flights.list"]
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        dismissCockpitSidebar(in: app)
        let row = app.descendants(matching: .any)["flights.row.\(id)"]
        for _ in 0..<5 where !row.isHittable {
            list.swipeUp()
        }
        XCTAssertTrue(row.isHittable)
        row.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["flight-detail.status"].waitForExistence(timeout: 5)
        )
    }

    private func closeStartChecklist(in app: XCUIApplication) {
        let closeChecklist = app.buttons["leg-start-checklist-close"]
        XCTAssertTrue(closeChecklist.waitForExistence(timeout: 3))
        closeChecklist.tap()
        XCTAssertTrue(app.buttons["leg-start-checklist-chip"].waitForExistence(timeout: 3))
    }

    @MainActor
    private func dismissCockpitSidebar(in app: XCUIApplication) {
        // iPad's system sidebar can survive a prior landscape run as a modal
        // overlay. Its scrim intercepts cockpit controls even when AX reports them hittable.
        let hideSidebar = app.buttons["ToggleSidebar"]
        if hideSidebar.exists, hideSidebar.label == "Hide Sidebar", app.cells["cockpit-tab"].exists {
            hideSidebar.tap()
            XCTAssertTrue(hideSidebar.waitForNonExistence(timeout: 4))
        }
    }

    @MainActor
    private func startAmendmentFixture(in app: XCUIApplication, dismissChecklist: Bool = true) {
        // XCTest worker clones can retain VoiceOver independently of the visible
        // simulator. Ordinary bootstrap taps require it off; speech tests enable
        // it explicitly after setup. Do not change the owner's simulator defaults.
        let voiceOver = XCUIDevice.shared.voiceOverService
        if voiceOver.isEnabled {
            do { try voiceOver.disable() }
            catch {
                XCTFail("Could not disable inherited VoiceOver for fixture bootstrap: \(error)")
                return
            }
            XCTAssertFalse(voiceOver.isEnabled)
        }
        dismissCockpitSidebar(in: app)
        let start = app.buttons["start-leg"]
        XCTAssertTrue(start.waitForExistence(timeout: 8))
        XCTAssertTrue(start.isHittable)
        start.tap()
        XCTAssertTrue(start.waitForNonExistence(timeout: 8))
        // Progress fixtures can advance beyond the first checklist before rendering.
        // Wait for either the checklist or an operational amendment control, then
        // close the checklist if present instead of racing its asynchronous arrival.
        let close = app.buttons["leg-start-checklist-close"]
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            close.exists || app.buttons["amend-route"].isHittable
                || app.buttons["pending-amendment-pencil"].isHittable
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 8), .completed)
        if dismissChecklist && close.exists {
            close.tap()
            XCTAssertTrue(close.waitForNonExistence(timeout: 4))
        }
    }

    private func launchCockpit(
        planData: Data,
        progressionPolicy: String? = nil,
        preferredContentSizeCategory: String? = nil,
        positionCheckState: String? = nil,
        positionCheckDuration: Double? = nil,
        fixtureDelay: Double? = nil,
        recordingFailure: Bool = false,
        recordingDegradation: Bool = false,
        recordingStatus: String? = nil,
        fixtureEnvironment: [String: String] = [:]
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] = planData.base64EncodedString()
        if let progressionPolicy {
            app.launchEnvironment["NAVIGATION_FLIGHT_PROGRESSION_POLICY"] = progressionPolicy
        }
        if let preferredContentSizeCategory {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", preferredContentSizeCategory]
        }
        if let positionCheckState {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_STATE"] = positionCheckState
        }
        if let positionCheckDuration {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_DURATION"] = String(positionCheckDuration)
        }
        if let fixtureDelay {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_FIXTURE_DELAY"] = String(fixtureDelay)
        }
        if recordingFailure {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_RECORDING_FAILURE"] = "1"
        }
        if recordingDegradation {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_RECORDING_DEGRADATION"] = "1"
        }
        if let recordingStatus {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_RECORDING_STATUS"] = recordingStatus
        }
        // Additional fixture switches share the same disposable library and plan setup.
        for (key, value) in fixtureEnvironment { app.launchEnvironment[key] = value }
        app.launchForTesting()
        XCTAssertTrue(app.buttons["start-leg"].waitForExistence(timeout: 2))
        return app
    }

    private func completedSummaryPlanData(direction: String = "north") throws -> Data {
        func translate(_ value: Any) -> Any {
            if var object = value as? [String: Any] {
                if let latitude = object["latitude"] as? Double,
                   let longitude = object["longitude"] as? Double, abs(latitude) < 1 {
                    object["latitude"] = 32.18 + latitude * 16
                    object["longitude"] = 34.83 + longitude
                    if direction == "northeast" { object["longitude"] = 34.83 + latitude * 22 }
                    if direction == "east" || direction == "west" {
                        object["latitude"] = 32.18
                        object["longitude"] = direction == "east" ? 34.83 + latitude * 22 : 35.2 - latitude * 22
                    }
                }
                if object["name"] as? String == "Synthetic waypoint 1" { object["name"] = "Herzliya" }
                if object["name"] as? String == "Synthetic waypoint 2" { object["name"] = "Hadera CTR" }
                return object.mapValues(translate)
            }
            if let array = value as? [Any] { return array.map(translate) }
            return value
        }
        return try JSONSerialization.data(withJSONObject: translate(JSONSerialization.jsonObject(with: oneLegPlanData())))
    }

    private func oneLegPlanData() throws -> Data {
        let data = try fixtureData(named: "representative-v7", directory: "V7/Official")
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var navigation = try XCTUnwrap(object["navigation"] as? [String: Any])
        let identificationPoints = try XCTUnwrap(navigation["identificationPoints"] as? [[String: Any]])
        let identificationPointIDs = Set(identificationPoints.compactMap { $0["id"] as? String })
        navigation["identificationPoints"] = []
        let altitudeChanges = try XCTUnwrap(navigation["altitudeChanges"] as? [[String: Any]])
        let dependentAltitudeChangeIDs = Set(altitudeChanges.compactMap { change -> String? in
            guard let anchor = change["anchor"] as? [String: Any],
                  anchor["kind"] as? String == "identification-point",
                  let pointID = anchor["identificationPointId"] as? String,
                  identificationPointIDs.contains(pointID) else { return nil }
            return change["id"] as? String
        })
        navigation["altitudeChanges"] = altitudeChanges.filter { change in
            guard let id = change["id"] as? String else { return true }
            return !dependentAltitudeChangeIDs.contains(id)
        }
        object["navigation"] = navigation

        var execution = try XCTUnwrap(object["execution"] as? [String: Any])
        let annotations = try XCTUnwrap(execution["annotations"] as? [[String: Any]])
        let removedEntityIDs = identificationPointIDs.union(dependentAltitudeChangeIDs)
        execution["annotations"] = annotations.filter { annotation in
            guard let entityID = annotation["entityId"] as? String else { return true }
            return !removedEntityIDs.contains(entityID)
        }
        object["execution"] = execution
        return try JSONSerialization.data(withJSONObject: object)
    }

    private func debriefPlanData() throws -> Data {
        try realFlightPlanData(named: "llhz-llib-via-jerusalem")
    }

    private func realFlightPlanData(named name: String) throws -> Data {
        let sourceFile = URL(fileURLWithPath: #filePath)
        let repository = sourceFile.deletingLastPathComponent().deletingLastPathComponent()
        return try Data(contentsOf: repository.appending(
            path: "fixtures/FlightRecords/\(name)/flight-plan.fplnav"
        ))
    }

    private func launchFlightPlans(
        seedData: [Data] = [],
        importData: Data? = nil,
        storageFailure: Bool = false,
        loadedPlanData: Data? = nil,
        protectLoadedFlight: Bool = false,
        failFlightChange: Bool = false,
        removalFailure: Bool = false,
        holdReviewRequest: Bool = false,
        preferredContentSizeCategory: String? = nil,
        offline: Bool = false,
        positionCheckFixture: String? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = UUID().uuidString
        if seedData.isEmpty == false {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS"] = seedData
                .map { $0.base64EncodedString() }
                .joined(separator: ",")
        }
        if let importData {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_IMPORT_PLAN"] = importData.base64EncodedString()
        }
        if storageFailure {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_STORAGE_FAILURE"] = "1"
        }
        if let loadedPlanData {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_LOADED_PLAN"] = loadedPlanData.base64EncodedString()
        }
        if protectLoadedFlight {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_PROTECTED_FLIGHT"] = "1"
        }
        if failFlightChange {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_FLIGHT_CHANGE_FAILURE"] = "1"
        }
        if removalFailure {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_REMOVAL_FAILURE"] = "1"
        }
        if holdReviewRequest {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_REVIEW_REQUEST_HELD"] = "1"
        }
        if offline {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_CHART_OFFLINE"] = "1"
        }
        if let positionCheckFixture {
            app.launchEnvironment["NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_STATE"] = positionCheckFixture
        }
        if let preferredContentSizeCategory {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", preferredContentSizeCategory]
        }
        app.launchForTesting()
        return app
    }

    private func projectTitle(in data: Data) throws -> String {
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let project = try XCTUnwrap(object["project"] as? [String: Any])
        return try XCTUnwrap(project["title"] as? String)
    }

    private func changingRevision(in data: Data, by interval: TimeInterval) throws -> Data {
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var project = try XCTUnwrap(object["project"] as? [String: Any])
        let value = try XCTUnwrap(project["modifiedAt"] as? String)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let modifiedAt = try XCTUnwrap(formatter.date(from: value) ?? ISO8601DateFormatter().date(from: value))
        project["modifiedAt"] = formatter.string(from: modifiedAt.addingTimeInterval(interval))
        object["project"] = project
        return try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    private func changingIdentity(in data: Data) throws -> Data {
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var project = try XCTUnwrap(object["project"] as? [String: Any])
        project["id"] = UUID().uuidString
        project["title"] = "Alternate Flight Plan"
        object["project"] = project
        return try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    private func twoLegPlanData() throws -> Data {
        let data = try oneLegPlanData()
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var navigation = try XCTUnwrap(object["navigation"] as? [String: Any])
        var route = try XCTUnwrap(navigation["route"] as? [String: Any])
        var waypoints = try XCTUnwrap(route["waypoints"] as? [[String: Any]])
        var thirdWaypoint = waypoints[1]
        let thirdWaypointID = "00000000-0000-4000-8000-000000000020"
        thirdWaypoint["id"] = thirdWaypointID
        thirdWaypoint["name"] = "Third waypoint"
        thirdWaypoint["position"] = ["latitude": 0.03, "longitude": 0.01]
        waypoints.append(thirdWaypoint)
        route["waypoints"] = waypoints
        let firstWaypointID = try XCTUnwrap(waypoints[0]["id"] as? String)
        let secondWaypointID = try XCTUnwrap(waypoints[1]["id"] as? String)
        route["waypointOrder"] = [firstWaypointID, secondWaypointID, thirdWaypointID]

        var sourceLegs = try XCTUnwrap(route["legs"] as? [[String: Any]])
        var secondLeg = sourceLegs[0]
        let secondLegID = "00000000-0000-4000-8000-000000000021"
        secondLeg["id"] = secondLegID
        secondLeg["departureWaypointId"] = secondWaypointID
        secondLeg["arrivalWaypointId"] = thirdWaypointID
        sourceLegs.append(secondLeg)
        route["legs"] = sourceLegs
        navigation["route"] = route

        var execution = try XCTUnwrap(object["execution"] as? [String: Any])
        var resolvedLegs = try XCTUnwrap(execution["legs"] as? [[String: Any]])
        var resolvedSecondLeg = resolvedLegs[0]
        resolvedSecondLeg["legId"] = secondLegID
        resolvedLegs.append(resolvedSecondLeg)
        execution["legs"] = resolvedLegs

        object["navigation"] = navigation
        object["execution"] = execution
        return try JSONSerialization.data(withJSONObject: object)
    }

    private func threeLegPlanData() throws -> Data {
        let data = try twoLegPlanData()
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var navigation = try XCTUnwrap(object["navigation"] as? [String: Any])
        var route = try XCTUnwrap(navigation["route"] as? [String: Any])
        var waypoints = try XCTUnwrap(route["waypoints"] as? [[String: Any]])
        var fourthWaypoint = waypoints[2]
        let fourthWaypointID = "00000000-0000-4000-8000-000000000030"
        fourthWaypoint["id"] = fourthWaypointID
        fourthWaypoint["name"] = "Fourth waypoint"
        fourthWaypoint["position"] = ["latitude": 0.04, "longitude": 0.015]
        waypoints.append(fourthWaypoint)
        route["waypoints"] = waypoints
        route["waypointOrder"] = try waypoints.map { waypoint in
            try XCTUnwrap(waypoint["id"] as? String)
        }

        var sourceLegs = try XCTUnwrap(route["legs"] as? [[String: Any]])
        var thirdLeg = sourceLegs[1]
        let thirdLegID = "00000000-0000-4000-8000-000000000031"
        thirdLeg["id"] = thirdLegID
        thirdLeg["departureWaypointId"] = try XCTUnwrap(waypoints[2]["id"] as? String)
        thirdLeg["arrivalWaypointId"] = fourthWaypointID
        sourceLegs.append(thirdLeg)
        route["legs"] = sourceLegs
        navigation["route"] = route

        var execution = try XCTUnwrap(object["execution"] as? [String: Any])
        var resolvedLegs = try XCTUnwrap(execution["legs"] as? [[String: Any]])
        var resolvedThirdLeg = resolvedLegs[1]
        resolvedThirdLeg["legId"] = thirdLegID
        resolvedLegs.append(resolvedThirdLeg)
        execution["legs"] = resolvedLegs

        object["navigation"] = navigation
        object["execution"] = execution
        return try JSONSerialization.data(withJSONObject: object)
    }

    private func fixtureData(named name: String, directory: String) throws -> Data {
        let sourceFile = URL(fileURLWithPath: #filePath)
        let repository = sourceFile.deletingLastPathComponent().deletingLastPathComponent()
        let fixture = repository.appending(path: "NavigationFlightTests/Fixtures/FPLNav/\(directory)/\(name).fplnav")
        return try Data(contentsOf: fixture)
    }

    private func tab(named label: String, in app: XCUIApplication) -> XCUIElement {
        if label == "Cockpit" {
            let matches = app.buttons.matching(identifier: "cockpit-tab")
            if matches.count > 0 { return matches.element(boundBy: matches.count - 1) }
            // Compact system tab bars can omit the custom identifier and append
            // recording status to the label. Keep this shared bootstrap adaptive.
            let compact = app.buttons.matching(NSPredicate(format: "label == 'Cockpit' OR label BEGINSWITH 'Cockpit,'"))
            return compact.element(boundBy: max(compact.count - 1, 0))
        }
        let matches = app.buttons.matching(NSPredicate(format: "label == %@", label))
        return matches.element(boundBy: max(matches.count - 1, 0))
    }
}
