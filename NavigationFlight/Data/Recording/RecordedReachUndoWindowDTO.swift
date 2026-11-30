import Foundation

/// Schema-6 compensation metadata preserves subsecond timing independently of
/// the journal's legacy whole-second ISO-8601 event dates.
nonisolated struct RecordedReachUndoWindowDTO: Codable {
    let availableAtSeconds: TimeInterval
    let duration: UndoDuration
    let admittedAtSeconds: TimeInterval

    init(window: ReachUndoWindow, admittedAt: Date) {
        availableAtSeconds = window.availableAt.timeIntervalSince1970
        duration = window.duration
        admittedAtSeconds = admittedAt.timeIntervalSince1970
    }

    func validated(roundedOccurrence: Date) throws -> (window: ReachUndoWindow, occurredAt: Date) {
        guard availableAtSeconds.isFinite, admittedAtSeconds.isFinite else {
            throw FlightRecordingStoreError.corruptPackage(id: nil)
        }
        let window = ReachUndoWindow(availableAt: Date(timeIntervalSince1970: availableAtSeconds), duration: duration)
        let occurredAt = Date(timeIntervalSince1970: admittedAtSeconds)
        guard window.contains(occurredAt), abs(occurredAt.timeIntervalSince(roundedOccurrence)) < 1 else {
            throw FlightRecordingStoreError.corruptPackage(id: nil)
        }
        return (window, occurredAt)
    }
}
