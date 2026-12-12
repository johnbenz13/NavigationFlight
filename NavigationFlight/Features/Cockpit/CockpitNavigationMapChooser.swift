import SwiftUI

struct CockpitNavigationMapChooser: View {
    let library: NavigationMapLibrary
    let compact: Bool
    let onClose: () -> Void
    let canOpenDownloads: Bool
    let onOpenDownloads: () -> Void
    let areDriftLinesVisible: Bool
    let onToggleDriftLines: () -> Void

    private var maps: [InstalledNavigationMap] { library.selectableMaps }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Map display")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button(action: onClose) {
                    Text("Close")
                        .font(.subheadline.weight(.semibold))
                        .frame(minWidth: 60, minHeight: 48)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .accessibilityIdentifier("close-navigation-map")
            }
            Text("Choose a navigation map and control its overlays.")
                .font(.footnote).foregroundStyle(.secondary)
                .padding(.vertical, 8)
            ViewThatFits(in: .vertical) {
                choices
                    .fixedSize(horizontal: false, vertical: true)
                ScrollView { choices }
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, compact ? 24 : 16)
        .padding(.bottom, 12)
        .frame(maxHeight: compact ? .infinity : nil, alignment: .top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation-map-chooser")
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("MAP").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                .padding(.bottom, 8)
            row("Bundled North", subtitle: nil, selection: .bundledNorth, identifier: "bundled-north")
            ForEach(maps, id: \.generation) { map in
                row(map.offer.id.area.title, subtitle: map.offer.id.detail.title,
                    selection: .installed(generation: map.generation), identifier: map.offer.id.artifactID)
            }
            if maps.isEmpty, canOpenDownloads {
                Text("Download more navigation maps for offline use.")
                    .font(.subheadline)
                    .padding(.top, 6)
                Button(action: onOpenDownloads) {
                    Text("Open Downloads").frame(minHeight: 44).contentShape(.rect)
                }
                    .buttonStyle(.plain)
                    .foregroundStyle(.tint)
                    .padding(.top, 4)
                    .accessibilityIdentifier("navigation-map-open-downloads")
            }
            Text("OVERLAYS").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                .padding(.top, 20)
            Toggle("Drift lines", isOn: Binding(
                get: { areDriftLinesVisible },
                set: { if $0 != areDriftLinesVisible { onToggleDriftLines() } }
            ))
            .frame(minHeight: 52)
            .accessibilityIdentifier("map-tools-toggle-drift-lines")
        }
    }

    private func row(
        _ title: String, subtitle: String?, selection: NavigationMapSelection, identifier: String
    ) -> some View {
        let isActive = selection == library.activeSelection
        return Button {
            onClose()
            Task { await library.selectMap(selection) }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.body.weight(isActive ? .semibold : .regular))
                    if let subtitle { Text(subtitle).font(.footnote) }
                }
                Spacer()
                if isActive {
                    Label("Active", systemImage: "checkmark")
                        .font(.footnote.weight(.semibold))
                }
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .frame(minHeight: compact && !maps.isEmpty ? 46 : 52)
            .background(isActive ? Color(.secondarySystemBackground) : .clear, in: .rect(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? .isSelected : [])
        .accessibilityIdentifier("select-navigation-map-\(identifier)")
    }
}

struct CockpitNavigationMapNotice: View {
    let notice: NavigationMapLibrary.SelectionNotice
    let onDismiss: () -> Void
    let canOpenDownloads: Bool
    let onOpenDownloads: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            switch notice {
            case let .unavailable(id):
                title("Map unavailable")
                Text("\(id.title) is unavailable. Bundled North is now active.")
                    .accessibilityIdentifier("navigation-map-notice-message")
            case let .rejected(attempted, retained):
                title("Couldn’t open map")
                Text("\(attempted) couldn’t be opened. \(retained) is still active.")
                    .accessibilityIdentifier("navigation-map-notice-message")
            }
            HStack {
                Button(action: onDismiss) {
                    Text("Dismiss")
                        .padding(.horizontal, 20)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .accessibilityIdentifier("dismiss-navigation-map-notice")
                Spacer(minLength: 6)
                if canOpenDownloads {
                    Button("Open Downloads", action: onOpenDownloads)
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .controlSize(.large)
                        .accessibilityIdentifier("navigation-map-recovery-downloads")
                }
            }
        }
        .font(.subheadline)
        .padding(12)
        .frame(maxWidth: 420, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground).opacity(0.96))
                .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation-map-notice")
    }

    private func title(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }
}
