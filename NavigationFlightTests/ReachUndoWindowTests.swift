import Foundation
import Testing
@testable import NavigationFlight

struct ReachUndoWindowTests {
    @Test(arguments: UndoDuration.allCases)
    func strictDeadlineAndRoundedCountdown(duration: UndoDuration) throws {
        let start = Date(timeIntervalSince1970: 100)
        let window = ReachUndoWindow(availableAt: start, duration: duration)
        #expect(!window.contains(start.addingTimeInterval(-0.001)))
        #expect(window.remainingSeconds(at: start) == (duration == .none ? nil : duration.rawValue))
        if duration != .none {
            #expect(window.remainingSeconds(at: start.addingTimeInterval(0.01)) == duration.rawValue)
            #expect(window.remainingSeconds(at: window.expiresAt.addingTimeInterval(-0.001)) == 1)
        }
        #expect(window.remainingSeconds(at: window.expiresAt) == nil)
        #expect(!window.contains(start.addingTimeInterval(300)))
        #expect(try JSONDecoder().decode(ReachUndoWindow.self, from: JSONEncoder().encode(window)) == window)
    }
}
