import SwiftUI

struct UndoDurationSaveFailureView: View {
    let controller: SettingsController
    let attempted: UndoDuration

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Couldn’t save preference").font(.headline)
            Text("\(attempted.title) wasn’t saved. Undo duration is still \(controller.preferences.undoDuration.title).")
                .font(.subheadline).foregroundStyle(.secondary)
                .accessibilityIdentifier("settings-save-error")
            VStack(spacing: 8) {
                Button(action: controller.retry) {
                    HStack {
                        SettingsActionLabel(title: "Retry", subtitle: "Try saving \(attempted.title) again")
                        Spacer()
                        Image(systemName: "arrow.clockwise").foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
                    .contentShape(.rect)
                }
                .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                .accessibilityIdentifier("settings-retry")
                Button(action: controller.dismissFailure) {
                    SettingsActionLabel(title: "Dismiss", subtitle: "Keep the previous saved choice")
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
                        .contentShape(.rect)
                }
                .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                .accessibilityIdentifier("settings-dismiss-error")
            }
            .buttonStyle(.plain)

        }
    }
}
