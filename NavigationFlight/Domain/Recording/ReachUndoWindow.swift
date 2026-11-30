import Foundation

/// The policy is captured for one action. Its clock starts when that action's
/// durable acknowledgement becomes available to the pilot, not at report time.
nonisolated struct ReachUndoWindow: Codable, Equatable, Sendable {
    let availableAt: Date
    let duration: UndoDuration

    var expiresAt: Date { availableAt.addingTimeInterval(TimeInterval(duration.rawValue)) }

    func contains(_ date: Date) -> Bool {
        duration != .none && date >= availableAt && date < expiresAt
    }

    func remainingSeconds(at date: Date) -> Int? {
        guard contains(date) else { return nil }
        return max(1, Int(ceil(expiresAt.timeIntervalSince(date))))
    }
}
