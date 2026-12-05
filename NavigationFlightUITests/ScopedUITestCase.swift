import XCTest

/// Plans select tests; setup also protects focused/direct invocations before any UI work.
class ScopedUITestCase: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        continueAfterFailure = false
        let methodRange = name.range(of: #"test\w+"#, options: .regularExpression)
        let method = methodRange.map { String(name[$0]) } ?? ""
        let identifier = String(describing: type(of: self)) + "/" + method + "()"
        guard UITestInventory.routine.contains(identifier) || UITestInventory.deferred.contains(identifier) else {
            throw ScopeError.unclassifiedTest(identifier)
        }
        UITestLaunchPolicy.isDeferredTest = UITestInventory.deferred.contains(identifier)
        if UITestLaunchPolicy.isDeferredTest {
            try UITestLaunchPolicy.requireDeferred()
        }
    }

    private enum ScopeError: Error {
        case unclassifiedTest(String)
    }
}

enum UITestLaunchPolicy {
    // XCTest runs methods serially within a worker. Each worker has its own process;
    // setup resets this before every method, including focused invocations.
    nonisolated(unsafe) static var isDeferredTest = false

    static var permitsDeferred: Bool {
        let environment = ProcessInfo.processInfo.environment
        return isDeferredTest && UITestScopePolicy.permitsDeferred(
            scope: environment["NAVIGATION_FLIGHT_TEST_SCOPE"],
            authorization: environment["NAVIGATION_FLIGHT_DEFERRED_AUTHORIZATION"]
        )
    }

    static func requireDeferred() throws {
        guard permitsDeferred else {
            throw XCTSkip("Deferred check requires the Deferred plan and explicit owner authorization; see scripts/UI-TEST-HELPERS.md.")
        }
    }
}

extension XCUIApplication {
    func launchForTesting(file: StaticString = #filePath, line: UInt = #line) {
        do {
            launchArguments = try UITestScopePolicy.launchArguments(
                launchArguments, permitsDeferred: UITestLaunchPolicy.permitsDeferred
            )
        } catch {
            XCTFail("UI-test launch rejected: \(error)", file: file, line: line)
            return
        }
        launch()
    }
}

// Shared full-screen evidence, including normalized landscape backing pixels.
extension ScopedUITestCase {
    /// Always capture the screen: app bounds can remain portrait immediately after rotation.
    @MainActor
    func captureEvidence(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let orientation = XCUIDevice.shared.orientation
        let landscape = orientation == .landscapeLeft || orientation == .landscapeRight
        let portrait = orientation == .portrait || orientation == .portraitUpsideDown
        guard landscape || portrait else {
            XCTFail("Evidence requires a portrait or landscape device orientation", file: file, line: line)
            return
        }
        var image = XCUIScreen.main.screenshot().image
        // Screen captures can store portrait backing pixels with rotation metadata.
        // Render the oriented image at its original scale so exported PNG pixels
        // themselves match the visible screen, independent of metadata readers.
        let dimensionsMatch = NSPredicate { _, _ in
            let captured = XCUIScreen.main.screenshot().image
            let format = UIGraphicsImageRendererFormat()
            format.scale = captured.scale
            image = UIGraphicsImageRenderer(size: captured.size, format: format).image { _ in
                captured.draw(in: CGRect(origin: .zero, size: captured.size))
            }
            guard let pixels = image.cgImage else { return false }
            return landscape ? pixels.width > pixels.height : pixels.height > pixels.width
        }
        let ready = XCTNSPredicateExpectation(predicate: dimensionsMatch, object: nil)
        guard XCTWaiter.wait(for: [ready], timeout: 5) == .completed else {
            XCTFail("Evidence \(name): screen \(image.size) does not match device orientation \(orientation.rawValue) after rotation", file: file, line: line)
            return
        }
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

}
