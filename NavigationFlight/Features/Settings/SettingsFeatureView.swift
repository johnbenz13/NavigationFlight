import SwiftUI

struct SettingsFeatureView: View {
    let controller: SettingsController
    var arrivalShadow: ArrivalShadowController? = nil
    var onBackToMore: (() -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var path: [String] = []
    @State private var requestID: UUID?
    @State private var availableSize: CGSize = .zero

    var body: some View {
        NavigationStack(path: $path) {
            let widePortrait = availableSize.width >= 700 && availableSize.height > availableSize.width
            let margin: CGFloat = availableSize.width >= 700 ? 72 : 20
            ScrollView {
                VStack(alignment: .leading, spacing: widePortrait ? 30 : 24) {
                    Text("Preferences saved on this device.")
                        .foregroundStyle(.secondary)
                    if let failure = controller.failedAttempt,
                       case .startChecklist(let attempted) = failure.change {
                        SettingsSaveFailureView(controller: controller, attempted: attempted)
                    }
                    if let failure = controller.failedAttempt, case .undoDuration(let attempted) = failure.change {
                        UndoDurationSaveFailureView(controller: controller, attempted: attempted)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        SettingsSectionHeading(title: "Cockpit")
                        NavigationLink(value: "startChecklist") {
                            HStack(spacing: 12) {
                                if widePortrait && !dynamicTypeSize.isAccessibilitySize {
                                    SettingsActionLabel(title: "Start checklist", subtitle: "Applies to the next leg start")
                                    Spacer(minLength: 12)
                                    Text(controller.preferences.startChecklist.title).foregroundStyle(.secondary)
                                } else if dynamicTypeSize.isAccessibilitySize {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("Start checklist").foregroundStyle(.primary)
                                        Text(controller.preferences.startChecklist.title).foregroundStyle(.primary)
                                        Text("Next leg start").foregroundStyle(.secondary)
                                    }
                                    .padding(.vertical, 16)
                                    Spacer(minLength: 0)
                                } else {
                                    SettingsActionLabel(title: "Start checklist", subtitle: "\(controller.preferences.startChecklist.title) · Next leg start")
                                    Spacer(minLength: 0)
                                }
                                Image(systemName: "chevron.right").accessibilityHidden(true)
                            }
                            .padding(.leading, 16)
                            .padding(.trailing, 20)
                            .frame(maxWidth: .infinity, minHeight: widePortrait ? 82 : 76, alignment: .leading)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                        .accessibilityLabel("Start checklist")
                        .accessibilityValue(controller.preferences.startChecklist.title)
                        .accessibilityHint("Applies to subsequent leg starts, including automatic starts")
                        .accessibilityIdentifier("settings-start-checklist")
                        NavigationLink(value: "toolbarVisibility") {
                            HStack(spacing: 12) {
                                SettingsActionLabel(title: "Map toolbar", subtitle: "\(controller.preferences.toolbarVisibility.title) · Applies immediately")
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").accessibilityHidden(true)
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: 76)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                        .accessibilityIdentifier("settings-map-toolbar")
                        NavigationLink(value: "amendRoute") {
                            HStack(spacing: 12) {
                                SettingsActionLabel(title: "Amend Route", subtitle: controller.preferences.routeAmendmentMode.title)
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").accessibilityHidden(true)
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: widePortrait ? 82 : 76)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                        .accessibilityIdentifier("settings-amend-route")
                        NavigationLink(value: "destinationReporting") {
                            HStack(spacing: 12) {
                                SettingsActionLabel(
                                    title: "Destination reporting",
                                    subtitle: "\(controller.preferences.destinationReporting.title) · Applies immediately"
                                )
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").accessibilityHidden(true)
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: widePortrait ? 82 : 76)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                        .accessibilityLabel("Destination reporting")
                        .accessibilityValue(controller.preferences.destinationReporting.title)
                        .accessibilityIdentifier("settings-destination-reporting")
                        NavigationLink(value: "undoDuration") {
                            HStack(spacing: 12) {
                                SettingsActionLabel(title: "Undo duration", subtitle: "\(controller.preferences.undoDuration.title) · Next eligible action")
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").accessibilityHidden(true)
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: widePortrait ? 82 : 76)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                        .accessibilityLabel("Undo duration")
                        .accessibilityValue(controller.preferences.undoDuration.title)
                        .accessibilityIdentifier("settings-undo-duration")
                    }
#if DEBUG
                    if let arrivalShadow {
                        NavigationLink("Arrival Diagnostics") {
                            ArrivalShadowView(controller: arrivalShadow)
                        }
                        .accessibilityIdentifier("settings-arrival-diagnostics")
                    }
#endif
                    Text("Changes save automatically. An available Undo keeps its original deadline.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 24)
                .padding(.horizontal, margin)
            }
            .background(Color(.systemGroupedBackground))
            .onGeometryChange(for: CGSize.self) { $0.size } action: { availableSize = $0 }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if let onBackToMore {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("More", systemImage: "chevron.backward", action: onBackToMore)
                    }
                }
            }
            .navigationDestination(for: String.self) { destination in
                if destination == "toolbarVisibility" {
                    ToolbarVisibilitySelectionView(controller: controller)
                } else if destination == "amendRoute" {
                    RouteAmendmentModeSelectionView(controller: controller)
                } else if destination == "destinationReporting" {
                    DestinationReportingSelectionView(controller: controller)
                } else if destination == "undoDuration" {
                    UndoDurationSelectionView(selection: controller.preferences.undoDuration) { choice in
                        requestID = controller.change(.undoDuration(choice))
                    }
                } else {
                    StartChecklistSelectionView(selection: controller.preferences.startChecklist) { selection in
                        requestID = controller.change(.startChecklist(selection))
                    }
                }
            }
            .onChange(of: path) { _, _ in requestID = nil }
            .onChange(of: controller.completedRequestID) { _, completed in
                if let requestID, completed == requestID { path = []; self.requestID = nil }
            }
            .onChange(of: controller.failedAttempt) { _, failure in
                if let requestID, failure?.id == requestID { path = []; self.requestID = nil }
            }
        }
    }
}
