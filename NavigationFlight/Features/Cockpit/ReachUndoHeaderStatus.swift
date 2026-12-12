import SwiftUI

/// Refreshes presentation at each countdown boundary. Command eligibility stays
/// in ReachUndoWindow and is rechecked independently when the pilot taps Undo.
struct ReachUndoHeaderStatus: View {
    let window: ReachUndoWindow?
    let status: String
    var statusAccessibilityLabel: String? = nil
    let onUndo: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    @State private var now = Date.now

    var body: some View {
        Group {
            if let window, let seconds = window.remainingSeconds(at: now) {
                CompactReachUndoButton(window: window, seconds: seconds, onUndo: onUndo)
            } else {
                Text(status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityLabel(statusAccessibilityLabel ?? status)
            }
        }
        .task(id: window) { await refreshCountdown() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { now = .now }
        }
    }

    private func refreshCountdown() async {
        do {
            while !Task.isCancelled {
                now = .now
                guard let window, let seconds = window.remainingSeconds(at: now) else { return }
                let nextBoundary = window.expiresAt.addingTimeInterval(-Double(seconds - 1))
                // Read wall time after waking: a background interval or a delayed
                // wake must never extend the offer or leave a frozen 1s display.
                try await Task.sleep(for: .seconds(max(0.001, nextBoundary.timeIntervalSinceNow)))
            }
        } catch {
            // A new offer or leaving the screen cancels this presentation task.
        }
    }
}
