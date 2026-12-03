import SwiftUI
import UIKit

struct FlightCompletionNotice: View {
    enum Kind { case reminder, awaitingPhysical, saving, failure }
    enum Operation { case ending, continuation }
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var windowControlTopInset: CGFloat = 0
    let kind: Kind
    var operation: Operation = .ending
    let onComplete: () -> Void
    let onKeepRecording: () -> Void
    let onRetry: () -> Void
    let onReturn: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch kind {
            case .reminder:
                Text("Flight appears finished").font(.body)
                Text(horizontalSizeClass == .compact
                     ? "Landing and stop detected. Complete navigation?"
                     : "Landing and sustained stop detected. Complete navigation? Unreported waypoints stay unreported.")
                    .font(.footnote)
                if horizontalSizeClass == .compact {
                    VStack(spacing: 8) { actions }
                } else {
                    HStack(spacing: 8) { actions }
                }
            case .awaitingPhysical:
                Text("Navigation complete · Recording continues").font(.body)
                Text("Landing and stop are not confirmed. Keep using the map and charts.").font(.footnote)
            case .saving:
                Text(operation == .continuation ? "Continuing Flight…" : "Ending Flight…").font(.title2.bold())
                Text(operation == .continuation
                     ? "Saving your correction. Recording remains stopped until this is confirmed."
                     : "Saving your confirmation…").font(.body)
                ProgressView("Saving…").frame(minHeight: 44)
            case .failure:
                Text(operation == .continuation ? "Flight wasn’t continued" : "Flight completion wasn’t saved").font(.title2.bold())
                Text(operation == .continuation
                     ? "Recording remains stopped until this correction is saved. Retry to reconcile the operation. Your original ending and history are preserved."
                     : "Your map and charts remain available. Retry to reconcile and save this completion.").font(.body)
                Button("Retry", action: onRetry).buttonStyle(.borderedProminent)
                    .controlSize(.large).accessibilityIdentifier("completion-retry")
                Button(action: onReturn) { Text("Return to Cockpit").frame(minHeight: 44) }
                    .accessibilityIdentifier("completion-return")
            }
        }
        .buttonBorderShape(.capsule)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .padding(.top, windowControlTopInset)
        .background {
            CompletionWindowInsets { inset in
                if windowControlTopInset != inset { windowControlTopInset = inset }
            }
            .allowsHitTesting(false)
        }
        .background(Color(.secondarySystemBackground))
    }

    @ViewBuilder
    private var actions: some View {
        Button(action: onComplete) {
            Text("Complete Navigation").frame(maxWidth: horizontalSizeClass == .compact ? .infinity : nil)
        }
        .buttonStyle(.borderedProminent).controlSize(.large)
        .accessibilityIdentifier("completion-confirm-navigation")
        Button(action: onKeepRecording) {
            Text("Keep Recording").frame(maxWidth: horizontalSizeClass == .compact ? .infinity : nil)
        }
        .buttonStyle(.bordered).controlSize(.large).tint(.primary)
        .accessibilityIdentifier("completion-keep-recording")
    }
}

/// SwiftUI's rectangular safe area does not include iPad window-control corners.
/// Read the local native region on every layout, including live window resizing.
private struct CompletionWindowInsets: UIViewRepresentable {
    let onChange: @MainActor (CGFloat) -> Void

    func makeUIView(context: Context) -> InsetView {
        let view = InsetView()
        view.onChange = onChange
        return view
    }

    func updateUIView(_ uiView: InsetView, context: Context) {
        uiView.onChange = onChange
        uiView.setNeedsLayout()
    }

    final class InsetView: UIView {
        var onChange: (@MainActor (CGFloat) -> Void)?

        override func layoutSubviews() {
            super.layoutSubviews()
            let adapted = directionalEdgeInsets(for: .safeArea(cornerAdaptation: .vertical))
            let extraTop = max(0, adapted.top - safeAreaInsets.top)
            Task { @MainActor [weak self] in self?.onChange?(extraTop) }
        }

        override func safeAreaInsetsDidChange() {
            super.safeAreaInsetsDidChange()
            setNeedsLayout()
        }
    }
}
