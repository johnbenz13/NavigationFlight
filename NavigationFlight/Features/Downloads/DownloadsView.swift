import SwiftUI

struct DownloadsView: View {
    static let tabChromeCoordinateSpace = "downloads-tab-chrome"

    let updates: AIPChartUpdates
    let navigationMaps: NavigationMapLibrary
    let onBack: () -> Void
    let onOpenCharts: () -> Void
    @Environment(\.tabBarPlacement) private var tabBarPlacement
    @Environment(\.downloadsToolbarBottom) private var toolbarBottom
    @State private var scrollTop: CGFloat = 0

    private var hasFloatingTabs: Bool { tabBarPlacement == .topBar }

    var body: some View {
        ScrollView {
            if hasFloatingTabs {
                Text("Downloads")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("downloads-large-title")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
            }
            VStack(alignment: .leading, spacing: 16) {
                AIPChartDownloadsCard(updates: updates, onOpenCharts: onOpenCharts)
                NavigationMapDownloadsCard(library: navigationMaps)
            }
            .frame(maxWidth: 690)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
        }
        .contentMargins(
            .top, hasFloatingTabs ? max(0, toolbarBottom + 12 - scrollTop) : 0,
            for: .scrollContent
        )
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.frame(in: .named(Self.tabChromeCoordinateSpace)).minY
        } action: { top in
            scrollTop = top
        }
        .navigationTitle(hasFloatingTabs ? "" : "Downloads")
        .navigationBarTitleDisplayMode(hasFloatingTabs ? .inline : .large)
        .navigationBarBackButtonHidden()
        .toolbarVisibility(hasFloatingTabs ? .hidden : .automatic, for: .navigationBar)
        .toolbar {
            if !hasFloatingTabs {
                ToolbarItem(placement: .topBarLeading) {
                    DownloadsBackButton(action: onBack)
                }
            }
        }
    }
}

struct DownloadsBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "chevron.backward").accessibilityHidden(true)
                Text("More")
            }
        }
        .accessibilityIdentifier("downloads-back")
    }
}

extension EnvironmentValues {
    @Entry var downloadsToolbarBottom: CGFloat = 0
}
