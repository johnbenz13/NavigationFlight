import SwiftUI

struct DownloadsView: View {
    let updates: AIPChartUpdates
    let navigationMaps: NavigationMapLibrary
    let onBack: () -> Void
    let onOpenCharts: () -> Void
    @Environment(\.tabBarPlacement) private var tabBarPlacement

    private var hasFloatingTabs: Bool { tabBarPlacement == .topBar }

    var body: some View {
        ScrollView {
            if hasFloatingTabs {
                Text("Downloads")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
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
