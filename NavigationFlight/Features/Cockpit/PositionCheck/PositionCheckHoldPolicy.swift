import Foundation

/// One policy for native recognition, visual progress and initial/restart copy.
nonisolated struct PositionCheckHoldPolicy {
    static let durationSeconds = 0.5
    static let durationLabel = "0.5s"
    static let accessibilityInstruction = "Hold for half a second"

    private(set) var hasAcceptedContact = false

    mutating func contactBegan() {
        hasAcceptedContact = false
    }

    /// Recognition belongs to SwiftUI; this guard only consumes a contact once.
    mutating func acceptContact() -> Bool {
        guard !hasAcceptedContact else { return false }
        hasAcceptedContact = true
        return true
    }
}
