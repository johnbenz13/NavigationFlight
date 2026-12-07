import SwiftUI

struct NavigationMapDownloadsCard: View {
    let library: NavigationMapLibrary
    @State private var confirmation: NavigationMapOffer?
    @State private var removalConfirmation: NavigationMapLibrary.RemovalRequest?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if library.releaseUnavailable {
                releaseRecovery
            } else {
                title
            }

            HStack(spacing: 12) {
                Text("Bundled North").fontWeight(.semibold)
                Spacer(minLength: 0)
                Text("Available offline")
            }
            .font(.subheadline)
            .padding(.vertical, 8)

            if library.catalog.offers.isEmpty {
                Text("Downloads unavailable")
                    .font(.subheadline.weight(.semibold))
            } else if library.storageUnavailable, !library.isReady {
                recoveryPanel {
                    Text("Map storage unavailable").font(.subheadline.weight(.semibold))
                    Text("Downloads can’t access the map library. Try again in a moment.").font(.footnote)
                    secondaryAction("Try again") { library.activate() }
                }
            }

            ForEach(library.catalog.offers.filter { library.redownloads.contains($0.id) }) { offer in
                offerContent(offer, requiresRedownload: true)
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
                            offerContent(offer)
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
        .alert(removalTitle, isPresented: removalConfirmationShown, presenting: removalConfirmation) { request in
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) { Task { await library.remove(request) } }
        } message: { request in
            let bytes = size(request.map.offer.byteCount)
            if request.isActive {
                Text("Remove the \(bytes) download? Cockpit and Flight Plan review will use Bundled North.")
            } else {
                Text("Remove the \(bytes) download from this device?")
            }
        }
    }

    private var removalTitle: Text {
        guard let id = removalConfirmation?.map.offer.id else { return Text("Remove navigation map?") }
        return Text("Remove \(id.area.title) \(id.detail.title)?")
    }

    private var removalConfirmationShown: Binding<Bool> {
        Binding(get: { removalConfirmation != nil }, set: { if !$0 { removalConfirmation = nil } })
    }

    private var confirmationShown: Binding<Bool> {
        Binding(get: { confirmation != nil }, set: { if !$0 { confirmation = nil } })
    }

    private func redownloadRow(_ offer: NavigationMapOffer, action: LocalizedStringKey = "Download") -> some View {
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
            downloadButton(action, offer: offer)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.systemBackground), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("map-redownload-\(offer.id.artifactID)")
    }

    private var title: some View {
        Text("Navigation maps")
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    private var releaseRecovery: some View {
        recoveryPanel {
            title
            Text("Downloads unavailable").font(.subheadline.weight(.semibold))
            Text("The release host couldn’t be reached. Bundled North and downloaded maps are available offline.")
                .font(.footnote)
            HStack(spacing: 12) {
                secondaryAction("Try again") { Task { await library.retryReleaseCheck() } }
                    .disabled(library.isCheckingRelease)
                    .accessibilityIdentifier("map-release-retry")
                if library.isCheckingRelease {
                    ProgressView().accessibilityLabel("Checking map downloads")
                }
            }
        }
    }

    @ViewBuilder
    private func offerContent(_ offer: NavigationMapOffer, requiresRedownload: Bool = false) -> some View {
        if library.transfer.offer?.id == offer.id {
            if library.releaseUnavailable, case .failed(_, .releaseUnavailable) = library.transfer {
                if requiresRedownload {
                    redownloadRow(offer, action: "Retry download")
                } else {
                    offerRow(offer, action: "Retry download")
                }
            } else {
                transfer(offer)
            }
        } else if requiresRedownload {
            redownloadRow(offer)
        } else {
            offerRow(offer)
        }
    }

    private func offerRow(_ offer: NavigationMapOffer, action: LocalizedStringKey = "Download") -> some View {
        let installed = library.installed.first { $0.offer.id == offer.id }
        let notice = library.removalNotices[offer.id]
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(offer.id.detail.title)
                        .font(.body)
                    Text(installed == nil ? size(offer.byteCount) : "\(size(offer.byteCount)) · Installed")
                        .font(.footnote)
                        .accessibilityIdentifier("map-size-\(offer.id.artifactID)")
                }

                Spacer(minLength: 0)
                if let installed {
                    removeButton(installed, retry: notice == .failed)
                } else {
                    downloadButton(action, offer: offer)
                }
            }
            .frame(minHeight: 50)

            if let notice {
                removalStatus(notice, for: offer.id)
                    .font(.footnote)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 6)
                    .accessibilityIdentifier("map-removal-status-\(offer.id.artifactID)")
            }
        }
    }

    private func removeButton(_ map: InstalledNavigationMap, retry: Bool) -> some View {
        FlightActionButton(emphasis: .plain, width: .intrinsic, role: .destructive) {
            removalConfirmation = library.removalRequest(for: map)
        } label: {
            Text(retry ? "Retry removal" : "Remove")
                .padding(.horizontal, 16)
        }
        .disabled(!library.canRemove(map))
        .accessibilityIdentifier("map-remove-\(map.offer.id.artifactID)")
    }

    private func removalStatus(_ notice: NavigationMapLibrary.RemovalNotice, for id: NavigationMapID) -> Text {
        let area = id.area.title
        let detail = id.detail.title
        switch notice {
        case .removed(switchedToBundledNorth: true):
            return Text("\(area) \(detail) removed. Bundled North is now active.")
        case .removed(switchedToBundledNorth: false):
            return Text("\(area) \(detail) is no longer installed. The active map stays selected.")
        case .failed:
            return Text("Couldn’t remove \(area) \(detail). It is still installed. Retry removal.")
        }
    }

    private func transfer(_ offer: NavigationMapOffer) -> some View {
        recoveryPanel {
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
                if library.storageUnavailable {
                    Text("Couldn’t save the cancellation. Try canceling again.").font(.footnote)
                }
                Button {
                    library.cancel()
                } label: {
                    Text("Cancel download")
                        .frame(minHeight: 50)
                        .padding(.horizontal, 20)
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
                failureContent(.canceled, offer: offer)
            case let .failed(_, failure):
                failureContent(failure, offer: offer)
            case .idle:
                EmptyView()
            }
        }
    }

    private func recoveryPanel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func failureContent(_ failure: NavigationMapFailure, offer: NavigationMapOffer) -> some View {
        Group {
            Text(failure.title)
                .font(.subheadline.weight(.semibold))
            Text(failure.reason)
                .font(.footnote)
            downloadButton("Retry download", offer: offer)
        }
    }

    private func transferred(_ bytes: Int64, offer: NavigationMapOffer) -> some View {
        Text("\(size(bytes)) of \(size(offer.byteCount))")
            .font(.footnote)
            .monospacedDigit()
            .accessibilityIdentifier("map-bytes")
    }

    private func downloadButton(_ title: LocalizedStringKey, offer: NavigationMapOffer) -> some View {
        secondaryAction(title) { confirmation = offer }
            .disabled(!library.canDownload(offer.id))
            .accessibilityIdentifier("map-download-\(offer.id.artifactID)")
    }

    private func secondaryAction(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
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
        case .canceled: "Download canceled"
        case .interrupted: "Download interrupted"
        case .connection: "Connection lost"
        case .response, .releaseUnavailable: "Download unavailable"
        case .storage: "Not enough storage"
        case .integrity: "Map could not be verified"
        case .installation: "Map could not be installed"
        }
    }

    var reason: LocalizedStringKey {
        switch self {
        case .canceled: "This download was canceled. Your installed maps are still available."
        case .interrupted: "The transfer ended before verification. Retry when you’re ready."
        case .connection: "Reconnect to the internet and retry this download."
        case .response, .releaseUnavailable: "The release host couldn’t provide this file. Retry to get a fresh copy."
        case .storage: "Free up space on this device, then retry."
        case .integrity: "The downloaded file could not be verified. Retry to get a fresh copy."
        case .installation: "The download could not be saved for offline use. Check available storage and retry."
        }
    }
}
