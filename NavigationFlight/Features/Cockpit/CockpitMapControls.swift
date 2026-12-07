import SwiftUI

struct MapQuickFocusControls: View {
    let onShowWholeActiveLeg: () -> Void
    let onShowDestinationWaypoint: () -> Void
    let isMapChooserPresented: Bool
    let showsNavigationMapLayers: Bool
    let onShowMapChooser: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            quickFocusButton(
                image: "MapQuickFocusActiveLeg",
                label: "Show Whole Active Leg",
                identifier: "show-whole-active-leg",
                action: onShowWholeActiveLeg
            )
            quickFocusButton(
                image: "MapQuickFocusDestination",
                label: "Show Destination Waypoint",
                identifier: "show-destination-waypoint",
                action: onShowDestinationWaypoint
            )
            if showsNavigationMapLayers {
                Button(action: onShowMapChooser) {
                    Image(systemName: "square.3.layers.3d")
                        .font(.system(size: 20))
                        .foregroundStyle(isMapChooserPresented ? Color.accentColor : Color.primary)
                        .frame(width: 44, height: 44)
                        .background(Color(.systemBackground).opacity(0.96), in: .rect(cornerRadius: 12))
                        .overlay {
                            if isMapChooserPresented {
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(Color.accentColor, lineWidth: 2)
                            }
                        }
                        .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Navigation map layers")
                .accessibilityIdentifier("navigation-map-layers")
            }
        }
    }

    private func quickFocusButton(
        image: String,
        label: LocalizedStringKey,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(image)
                .resizable()
                .frame(width: 60, height: 60)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }
}

struct CockpitMapToolsPanel: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let areDriftLinesVisible: Bool
    let onToggleDriftLines: () -> Void
    let onShowCharts: () -> Void
    let onInspectFlightPlan: () -> Void
    let onClose: () -> Void
    var onAmendmentPointInput: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CockpitMapToolsHeader(onClose: onClose)
            Divider()
                .padding(.top, 10)
            if dynamicTypeSize.isAccessibilitySize {
                ScrollView { options }
            } else {
                options
            }
            Spacer(minLength: 24)
        }
        .padding(22)
        .background(Color(.systemBackground))
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let onAmendmentPointInput {
                toolButton("Route waypoints and map center", identifier: "amendment-map-input", minimumHeight: 44, action: onAmendmentPointInput)
                    .frame(minHeight: 44)
                    .padding(.top, 16)
            }
            Text("FRAMING")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 16)
            toolButton(
                areDriftLinesVisible ? "Drift lines · On" : "Drift lines · Off",
                identifier: "map-tools-toggle-drift-lines",
                action: onToggleDriftLines
            )
            .padding(.top, 8)
            toolButton("Charts", identifier: "map-tools-charts", action: onShowCharts)
                .padding(.top, 8)
            toolButton("Inspect flight plan", identifier: "map-tools-inspect-flight-plan", action: onInspectFlightPlan)
                .padding(.top, 8)
            Divider()
                .padding(.top, dynamicTypeSize.isAccessibilitySize ? 20 : 108)
            Text("Framing and aids never report a target or change timing.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, dynamicTypeSize.isAccessibilitySize ? 12 : 72)
        }
    }

    private func toolButton(
        _ title: LocalizedStringKey,
        identifier: String,
        minimumHeight: CGFloat = 40,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, minHeight: minimumHeight, alignment: .leading)
                .padding(.horizontal, 14)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

private struct CockpitMapToolsHeader: View {
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Map tools")
                    .font(.title2.bold())
                Spacer()
                Button("Close", action: onClose)
                    .font(.subheadline.weight(.semibold))
                    .accessibilityIdentifier("close-map-tools")
            }
            Text("Map framing, chart aids, and inspection")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
