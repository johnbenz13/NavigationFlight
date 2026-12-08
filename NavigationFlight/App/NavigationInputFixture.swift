#if DEBUG
import Foundation

/// Opt-in, disposable UI evidence only. Normal launches use the real clock and
/// ordinary draft initialization. No production gallery or persistence format.
enum NavigationInputFixture {
    private static var environment: [String: String] { ProcessInfo.processInfo.environment }

    static func date(for flight: Flight?) -> Date? {
        guard environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] != nil,
              let raw = environment["NAVIGATION_FLIGHT_UI_TEST_EDITOR_ELAPSED"],
              let elapsed = Int(raw), (0..<86400).contains(elapsed),
              let start = flight?.legStartedAt else { return nil }
        return start.addingTimeInterval(TimeInterval(elapsed))
    }

    static var draftSeconds: Int? {
        guard environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] != nil,
              let raw = environment["NAVIGATION_FLIGHT_UI_TEST_EDITOR_DRAFT"],
              let seconds = Int(raw), (0..<86400).contains(seconds) else { return nil }
        return seconds
    }
}
#endif
