import SwiftUI

struct RecordingDisclosureView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let phase: FlightPhasePresentation
    let status: RecordingStatusPresentation
    let onEndFlight: () -> Void
    var offersCompletion = false
    var onCompleteNavigation: () -> Void = {}
    var onRetryCompletion: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(phase.disclosureTitle)
                .font(.title2.bold())
            Text(phase.title)
                .font(.body)
                .foregroundStyle(phaseColor)
                .accessibilityIdentifier("recording-phase")
            Text(phase.availability)
                .font(.footnote)
                .accessibilityIdentifier("recording-availability")
            Text(offersCompletion ? "Landing and stop detected. Navigation is awaiting confirmation."
                 : (horizontalSizeClass == .compact ? phase.compactAdvisory : phase.advisory))
                .font(.footnote)
                .accessibilityIdentifier("recording-advisory")
            if status.tone != .neutral {
                Text(status.detail)
                    .font(.footnote)
            }
            if let onRetryCompletion {
                Button("Retry completion", action: onRetryCompletion)
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("completion-retry-disclosure")
            } else if status.showsEndRecordingAction {
                Button(action: offersCompletion ? onCompleteNavigation : onEndFlight) {
                    Text(offersCompletion ? "Complete Navigation" : "End Flight…")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(.primary)
                .accessibilityHint("Opens confirmation to end recording")
                .accessibilityIdentifier(offersCompletion ? "disclosure-complete-navigation" : "end-recording")
            }
        }
        .foregroundStyle(.primary)
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 22)
        .frame(idealWidth: 350, alignment: .leading)
    }

    /// Approved 15:315 phase palette; color is advisory, never GPS health/confidence.
    private var phaseColor: Color {
        switch phase.phase {
        case .preparing, .stopped: Color(red: 49 / 255, green: 90 / 255, blue: 131 / 255)
        case .taxiing: Color(red: 23 / 255, green: 107 / 255, blue: 160 / 255)
        case .takeoff: Color(red: 40 / 255, green: 84 / 255, blue: 170 / 255)
        case .climbing: Color(red: 46 / 255, green: 117 / 255, blue: 75 / 255)
        case .cruising: Color(red: 23 / 255, green: 107 / 255, blue: 58 / 255)
        case .descending: Color(red: 82 / 255, green: 112 / 255, blue: 43 / 255)
        case .landing: Color(red: 147 / 255, green: 96 / 255, blue: 0)
        case .unknown: Color(red: 98 / 255, green: 102 / 255, blue: 109 / 255)
        }
    }
}
