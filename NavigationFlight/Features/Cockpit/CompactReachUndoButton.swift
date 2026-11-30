import SwiftUI

struct CompactReachUndoButton: View {
    let window: ReachUndoWindow
    let seconds: Int
    let onUndo: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPulsing = false

    var body: some View {
        Button(action: onUndo) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.uturn.backward")
                Text("Undo · \(seconds)s").monospacedDigit()
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.black)
            .frame(width: 140, height: 32)
            .background(Color.orange.opacity(reduceMotion ? 1 : (isPulsing ? 0.55 : 1)), in: .rect(cornerRadius: 10))
            .frame(width: 140, height: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Undo reach report")
        .accessibilityValue("\(seconds) seconds remaining")
        .accessibilityIdentifier("undo-reach")
        .task(id: window.availableAt) { pulseIfNew() }
        .onChange(of: reduceMotion) { _, reduced in
            if reduced { isPulsing = false }
        }
    }

    private func pulseIfNew() {
        // Countdown ticks and returning to Cockpit must not replay attention
        // feedback for an older offer. Only the background changes.
        guard !reduceMotion, Date.now.timeIntervalSince(window.availableAt) < 0.6 else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            isPulsing = true
        } completion: {
            withAnimation(.easeInOut(duration: 0.25)) { isPulsing = false }
        }
    }
}
