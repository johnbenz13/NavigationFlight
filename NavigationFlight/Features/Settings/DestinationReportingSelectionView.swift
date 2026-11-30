import SwiftUI

struct DestinationReportingSelectionView: View {
    let controller: SettingsController

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Choose how to report ordinary destinations and route-amendment departure points. Applies immediately.")
                    .foregroundStyle(.primary)
                if let failure = controller.failedAttempt, case .destinationReporting(let attempted) = failure.change {
                    failurePanel(attempted)
                }
                VStack(alignment: .leading, spacing: 16) {
                    option(.identifyThenReached, subtitle: "Identify first, then report reached.")
                    option(.reachedOnly, subtitle: "Report reached directly.")
                }
                .buttonStyle(.plain)
                Text("Saved on this device. Existing reports and leg timing are preserved.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 690, alignment: .leading)
            .padding(.vertical, 24)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Destination reporting")
        .navigationBarTitleDisplayMode(.large)
    }

    private func option(_ mode: DestinationReportingMode, subtitle: String) -> some View {
        let selected = controller.preferences.destinationReporting == mode
        return Button {
            controller.change(.destinationReporting(mode))
        } label: {
            HStack(spacing: 12) {
                SettingsActionLabel(title: mode.title, subtitle: subtitle)
                Spacer(minLength: 8)
                if selected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 82)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityValue(selected ? "Selected" : "")
        .accessibilityIdentifier("destination-reporting-\(mode.rawValue)")
    }

    private func failurePanel(_ attempted: DestinationReportingMode) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            SettingsSectionHeading(title: "Couldn’t save preference")
            Text("Destination reporting is still \(controller.preferences.destinationReporting.title). \(attempted.title) wasn’t saved.")
                .accessibilityIdentifier("settings-destination-reporting-save-error")
            failureAction("Retry", subtitle: "Try saving \(attempted.title) again.", action: controller.retry)
                .accessibilityIdentifier("settings-destination-reporting-retry")
            failureAction("Dismiss", subtitle: "Keep the previous saved choice.", action: controller.dismissFailure)
                .accessibilityIdentifier("settings-destination-reporting-dismiss")
        }
    }

    private func failureAction(_ title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SettingsActionLabel(title: title, subtitle: subtitle)
                .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
                .padding(.horizontal, 16)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
    }
}

extension DestinationReportingMode {
    var title: String {
        switch self {
        case .identifyThenReached: String(localized: "Identify, then reached")
        case .reachedOnly: String(localized: "Reached only")
        }
    }
}
