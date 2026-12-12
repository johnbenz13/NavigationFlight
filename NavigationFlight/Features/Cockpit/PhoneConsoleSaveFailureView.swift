import SwiftUI

/// A nonmodal preference failure leaves operational alerts and confirmations in control.
struct PhoneConsoleSaveFailureView: View {
    let controller: SettingsController

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Couldn’t save preference").font(.subheadline.weight(.semibold))
            Text("The previous console choice is still in use.")
                .font(.caption).foregroundStyle(.secondary)
                .accessibilityIdentifier("console-save-error")
            HStack {
                Button("Retry", action: controller.retry)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
                    .accessibilityIdentifier("console-save-retry")
                Button("Dismiss", action: controller.dismissFailure)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
                    .accessibilityIdentifier("console-save-dismiss")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
            .frame(minHeight: 44)
            .disabled(controller.hasPendingChanges)
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
    }
}
