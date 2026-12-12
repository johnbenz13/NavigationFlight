import SwiftUI

struct MapQuickFocusControls: View {
    let compact: Bool
    let onShowWholeActiveLeg: () -> Void
    let onShowDestinationWaypoint: () -> Void
    let isMapChooserPresented: Bool
    let onShowMapChooser: () -> Void
    let onShowCharts: () -> Void

    var body: some View {
        VStack(spacing: compact ? 7 : 8) {
            toolbarButton("Show Whole Active Leg", symbol: "point.topleft.down.to.point.bottomright.curvepath",
                          identifier: "show-whole-active-leg", action: onShowWholeActiveLeg)
            toolbarButton("Show Destination Waypoint", symbol: "scope",
                          identifier: "show-destination-waypoint", action: onShowDestinationWaypoint)
            toolbarButton("Map display", symbol: "square.3.layers.3d",
                          identifier: "navigation-map-layers", highlighted: isMapChooserPresented, action: onShowMapChooser)
            toolbarButton("Flight charts", symbol: "richtext.page",
                          identifier: "map-tools-charts", action: onShowCharts)
        }
    }

    private func toolbarButton(_ title: LocalizedStringKey, symbol: String, identifier: String, highlighted: Bool = false,
                               action: @escaping () -> Void) -> some View {
        let button = Button(action: action) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: compact ? 30 : 20, height: compact ? 30 : 20)
        }
        return Group {
            if highlighted { button.buttonStyle(.glassProminent) }
            else { button.buttonStyle(.glass) }
        }
        .buttonBorderShape(.circle)
        .controlSize(compact ? .regular : .large)
        .frame(minWidth: 44, minHeight: 44)
        .tint(highlighted ? Color.accentColor : Color.primary)
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
    }
}
