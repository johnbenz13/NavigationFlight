import SwiftUI

struct ToolbarVisibilitySelectionView: View {
    let controller: SettingsController
    @State private var requestID: UUID?

    private var isSaving: Bool {
        guard let requestID else { return false }
        return controller.completedRequestID != requestID && controller.failedAttempt?.id != requestID
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Map toolbar").font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("Controls cockpit map buttons. Changes apply immediately and are saved on this device.")
                    .font(.subheadline).foregroundStyle(.secondary)
                if let failure = controller.failedAttempt, case .toolbarVisibility = failure.change {
                    Text("Couldn’t save this preference. \(controller.preferences.toolbarVisibility.title) is still in use.")
                        .font(.subheadline.weight(.semibold))
                        .accessibilityIdentifier("settings-save-error")
                    Button { requestID = controller.change(failure.change) } label: {
                        Text("Retry").frame(minWidth: 44, minHeight: 44).contentShape(.rect)
                    }
                        .buttonStyle(.plain)
                        .foregroundStyle(.tint)
                        .disabled(isSaving)
                        .accessibilityIdentifier("settings-retry")
                }
                ForEach(CockpitToolbarVisibility.allCases, id: \.rawValue) { choice in
                    Button { requestID = controller.change(.toolbarVisibility(choice)) } label: {
                        HStack {
                            Text(choice.title).foregroundStyle(.primary)
                            Spacer()
                            if choice == controller.preferences.toolbarVisibility {
                                Image(systemName: "checkmark").foregroundStyle(.tint)
                            }
                        }
                        .frame(minHeight: 52)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .disabled(isSaving)
                    .accessibilityAddTraits(choice == controller.preferences.toolbarVisibility ? .isSelected : [])
                    .accessibilityIdentifier("toolbar-visibility-choice-\(choice.rawValue)")
                }
                Text("Tap empty map space to reveal the toolbar. It hides after four seconds without interaction and stays revealed while a toolbar panel is open. Waypoint taps keep their existing behavior.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding(20)
        }
        .background(Color(.systemBackground))
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("toolbar-visibility-selector")
    }
}
