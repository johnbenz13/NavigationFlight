import SwiftUI

struct NavigationMapDownloadsCard: View {
    let library: NavigationMapLibrary
    @State private var confirmation: NavigationMapOffer?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Navigation maps")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 12) {
                Text("Bundled North").fontWeight(.semibold)
                Spacer(minLength: 0)
                Text("Available offline")
            }
            .font(.subheadline)
            .padding(.vertical, 8)

            if library.catalog.offers.isEmpty || library.storageUnavailable {
                Text("Downloads unavailable")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            ForEach(library.catalog.offers.filter { library.redownloads.contains($0.id) }) { offer in
                if library.transfer.offer?.id == offer.id {
                    transfer(offer)
                } else {
                    redownloadRow(offer)
                }
            }

            ForEach(NavigationMapArea.allCases, id: \.self) { area in
                let offers = library.catalog.offers.filter { $0.id.area == area && !library.redownloads.contains($0.id) }
                if !offers.isEmpty {
                    Divider()
                    VStack(alignment: .leading, spacing: 2) {
                        Text(area.title)
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.bottom, 2)
                        ForEach(offers) { offer in
                            if library.transfer.offer?.id == offer.id {
                                transfer(offer)
                            } else {
                                offerRow(offer)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        .alert("Download navigation map?", isPresented: confirmationShown, presenting: confirmation) { offer in
            Button("Cancel", role: .cancel) {}
            Button("Download", role: .confirm) { Task { await library.confirm(offer.id) } }
                .keyboardShortcut(.defaultAction)
        } message: { offer in
            Text("\(offer.id.title) (\(size(offer.byteCount))) will be downloaded for offline use.")
        }
    }

    private var confirmationShown: Binding<Bool> {
        Binding(get: { confirmation != nil }, set: { if !$0 { confirmation = nil } })
    }

    private func redownloadRow(_ offer: NavigationMapOffer) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(offer.id.title).font(.headline)
            Text("Download required · \(size(offer.byteCount))")
                .font(.subheadline.weight(.semibold))
            if library.activeSelection == .bundledNorth {
                Text("Bundled North is active. After downloading, choose \(offer.id.area.title) again from the Cockpit map chooser.")
                    .font(.subheadline)
            } else {
                Text("After downloading, choose \(offer.id.area.title) again from the Cockpit map chooser.")
                    .font(.subheadline)
            }
            downloadButton("Download", offer: offer)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.systemBackground), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("map-redownload-\(offer.id.artifactID)")
    }

    private func offerRow(_ offer: NavigationMapOffer) -> some View {
        let installed = library.installed.contains { $0.offer.id == offer.id }
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(offer.id.detail.title)
                    .font(.body)
                Text(installed ? "\(size(offer.byteCount)) · Installed" : size(offer.byteCount))
                    .font(.footnote)
                    .accessibilityIdentifier("map-size-\(offer.id.artifactID)")
            }

            Spacer(minLength: 0)
            if !installed {
                downloadButton("Download", offer: offer)
            }
        }
        .frame(minHeight: 50)
    }

    private func transfer(_ offer: NavigationMapOffer) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(offer.id.title)
                .font(.headline)

            switch library.transfer {
            case .preparing:
                Text("Preparing download").font(.subheadline.weight(.semibold))
                ProgressView()
            case let .downloading(_, received):
                Text("Downloading").font(.subheadline.weight(.semibold))
                transferred(received, offer: offer)
                ProgressView(value: Double(received), total: Double(offer.byteCount))
                    .accessibilityLabel("Navigation map download progress")
                Button {
                    library.cancel()
                } label: {
                    Text("Cancel download")
                        .frame(minHeight: 44)
                        .padding(.horizontal, 14)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .disabled(library.isCanceling)
                .accessibilityIdentifier("map-cancel")
            case .verifying:
                Text("Verifying map")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityIdentifier("map-verifying")
                transferred(offer.byteCount, offer: offer)
                ProgressView()
            case .canceled:
                Text("Download canceled")
                    .font(.subheadline.weight(.semibold))
                Text("This download was canceled. Your installed maps are still available.")
                    .font(.footnote)
                downloadButton("Retry download", offer: offer)
            case let .failed(_, failure):
                Text(failure.title)
                    .font(.subheadline.weight(.semibold))
                downloadButton("Retry download", offer: offer)
            case .idle:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func transferred(_ bytes: Int64, offer: NavigationMapOffer) -> some View {
        Text("\(size(bytes)) of \(size(offer.byteCount))")
            .font(.footnote)
            .monospacedDigit()
            .accessibilityIdentifier("map-bytes")
    }

    private func downloadButton(_ title: LocalizedStringKey, offer: NavigationMapOffer) -> some View {
        Button(title) { confirmation = offer }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .disabled(!library.canDownload(offer.id))
            .accessibilityIdentifier("map-download-\(offer.id.artifactID)")
    }

    private func size(_ bytes: Int64) -> String {
        guard bytes >= 1_000_000 else {
            return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .decimal)
        }
        let megabytes = (bytes + 500_000) / 1_000_000
        return String(localized: "\(megabytes.formatted()) MB")
    }
}

private extension NavigationMapFailure {
    var title: LocalizedStringKey {
        switch self {
        case .interrupted: "Download interrupted"
        case .connection: "Connection lost"
        case .response: "Download unavailable"
        case .storage: "Not enough storage"
        case .integrity: "Map could not be verified"
        case .installation: "Map could not be installed"
        }
    }
}
