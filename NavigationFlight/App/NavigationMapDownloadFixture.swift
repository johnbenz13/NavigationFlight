#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Synthetic PNG raster PMTiles generated for downloads tests with no operational chart data.
nonisolated enum NavigationMapTestArchive {
    static func payload(detail: NavigationMapDetail) -> Data {
        Data(base64Encoded: detail == .compact ? compact : full, options: .ignoreUnknownCharacters)!
    }

    static func offer(_ source: NavigationMapOffer, padded: Bool = false) -> NavigationMapOffer {
        let detail = source.id.detail
        let digest: String
        if !padded {
            digest = detail == .compact ? compactDigest : fullDigest
        } else if source.id == .init(area: .south, detail: .full) {
            digest = paddedSouthFullDigest
        } else {
            digest = detail == .compact ? paddedCompactDigest : paddedFullDigest
        }
        return NavigationMapOffer(
            id: source.id, release: source.release,
            byteCount: padded ? source.byteCount : Int64(payload(detail: detail).count),
            sha256: digest,
            bounds: source.bounds, minZoom: source.minZoom, maxZoom: source.maxZoom, url: source.url
        )
    }

    static func write(_ offer: NavigationMapOffer, to url: URL, corrupt: Bool = false) throws {
        var bytes = payload(detail: offer.id.detail)
        if corrupt { bytes[0] = 0 }
        try bytes.write(to: url, options: .atomic)
        let file = try FileHandle(forWritingTo: url)
        defer { try? file.close() }
        try file.truncate(atOffset: UInt64(offer.byteCount))
        try file.synchronize()
    }

    // The UI fixture keeps the approved displayed byte count. Its archive is sparse on disk.
    private static let paddedCompactDigest = "40de39c92d3df588b266a64f6767a5b2110001eac44e45f489ceeb0d904d2e1c"
    private static let paddedFullDigest = "0ed831e989e092713b3b7e710b1f86852b44922b6202a5ebce1324d142c03782"
    private static let paddedSouthFullDigest = "bdb7dd6aa0160786291f3f75ae076cc42ad550a05730dfdc6151dbe61df5c195"
    private static let compactDigest = "d139cce52b026884627be6ef7e5faf47f53fc6650c155d5202c9c8757b91505c"
    private static let fullDigest = "0e2223f893c732c09585ee489097b6fb9705e0f34fd8b8cbc7500739888b6f8e"

    private static let compact = """
        UE1UaWxlcwN/AAAAAAAAADMAAAAAAAAAsgAAAAAAAAAxAAAAAAAAAOMAAAAAAAAAAAAAAAAAAADjAAAAAAAAAPkCAAAAAAAABgAA
        AAAAAAAGAAAAAAAAAAEAAAAAAAAAAAIBAggNgIFiFACj4REAKnUVANASEwiAk9wUgDl6Eh+LCAAAAAAAAv9ju3qTpamXr2OLxfwL
        Dxl/H2hjf9s8S4YRDH6yIiBEBAABRv08LgAAAB+LCAAAAAAAAv+rVspLzE1VslIKrswryUgtyUxWKEktLlHITSxQqgUAFc7O+h0A
        AACJUE5HDQoaCgAAAA1JSERSAAABAAAAAQAIAgAAANMQPzEAAALASURBVHic7dMxDQAwDMCwchjWwRjnwegRSwaQJ3PehaxZL4BF
        BiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA
        0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDN
        AKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxA
        mgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZ
        gDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFI
        MwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQD
        kGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBp
        BiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA
        0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxA2gcGrRA8WgP1
        bAAAAABJRU5ErkJggg==
        """
    private static let full = """
        UE1UaWxlcwN/AAAAAAAAADcAAAAAAAAAtgAAAAAAAAAxAAAAAAAAAOcAAAAAAAAAAAAAAAAAAADnAAAAAAAAAPkCAAAAAAAABwAA
        AAAAAAAHAAAAAAAAAAEAAAAAAAAAAAIBAggOgIFiFACj4REAKnUVANASEwiAk9wUgDl6Eh+LCAAAAAAAAv9jv3qTpamXr2OLxfwL
        Dxl/H2hjf9s8S2Zz/4sCRgj4yYoMoYIAseeeijYAAAAfiwgAAAAAAAL/q1bKS8xNVbJSCq7MK8lILclMVihJLS5RyE0sUKoFABXO
        zvodAAAAiVBORw0KGgoAAAANSUhEUgAAAQAAAAEACAIAAADTED8xAAACwElEQVR4nO3TMQ0AMAzAsHIbmZ3jfw1Gj1gygDyZdy5k
        zXoBLDIAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCk
        GYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoB
        SDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0
        A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMA
        aQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5Bm
        ANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYg
        zQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIM
        QJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCk
        GYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANIMQJoBSDMAaQYgzQCkGYA0A5BmANI+QcwQ
        lnmjT5kAAAAASUVORK5CYII=
        """
}

@MainActor enum NavigationMapDownloadFixture {
    private static let target = NavigationMapID(area: .allIsrael, detail: .full)
    private static let previous = NavigationMapID(area: .south, detail: .compact)

    static func library(catalog: NavigationMapCatalog, testID: String) -> NavigationMapLibrary {
        let mode = ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_MAP_DOWNLOADS"] ?? ""
        let paths = NavigationMapPaths(root: URL.temporaryDirectory.appending(path: "\(testID)-maps"))
        let showsRecovery = mode.hasPrefix("recovery-")
        let fixtureCatalog = NavigationMapCatalog(offers: catalog.offers.map {
            $0.id == target || (showsRecovery && $0.id == previous) ? NavigationMapTestArchive.offer($0, padded: true) : $0
        })
        let store = NavigationMapArchiveStore(paths: paths)
        let transport = FixtureTransport(
            paths: paths, store: store, installedOffer: showsRecovery ? fixtureCatalog[previous] : nil, mode: mode
        )
        return NavigationMapLibrary(
            catalog: fixtureCatalog, store: store, transport: transport,
            checkRelease: { try await transport.checkRelease() }
        ) { url, offer in
            if mode == "held" {
                try await Task.sleep(for: .seconds(25))
            } else if mode == "complete" {
                try await Task.sleep(for: .seconds(7))
            }
            return try await NavigationMapArchive.verify(url, offer: offer)
        }
    }

    private final class FixtureTransport: NavigationMapTransport, Sendable {
        let events: AsyncStream<NavigationMapTransferEvent>
        private let continuation: AsyncStream<NavigationMapTransferEvent>.Continuation
        private let paths: NavigationMapPaths
        private let store: NavigationMapArchiveStore
        private let installedOffer: NavigationMapOffer?
        private let mode: String
        private var current: Task<Void, Never>?
        private var attempts = 0
        private var releaseChecks = 0

        init(paths: NavigationMapPaths, store: NavigationMapArchiveStore, installedOffer: NavigationMapOffer?, mode: String) {
            self.paths = paths
            self.store = store
            self.installedOffer = installedOffer
            self.mode = mode
            let stream = AsyncStream.makeStream(of: NavigationMapTransferEvent.self)
            events = stream.stream
            continuation = stream.continuation
        }

        func start(_ operation: NavigationMapOperation, offer: NavigationMapOffer) {
            guard offer.id == target,
                  ["held", "complete"].contains(mode) || mode.hasPrefix("recovery-") else {
                continuation.yield(.failed(operation, .connection))
                return
            }
            attempts += 1
            continuation.yield(.progress(operation, 248_000_000))
            if (mode == "held" || mode == "recovery-held") && attempts == 1 { return }
            if mode == "recovery-host", releaseChecks < 2 {
                continuation.yield(.failed(operation, .releaseUnavailable))
                return
            }
            let initialFailure: [String: NavigationMapFailure] = [
                "recovery-connection": .connection, "recovery-storage": .storage, "recovery-installation": .installation
            ]
            if attempts == 1, let failure = initialFailure[mode] {
                continuation.yield(.failed(operation, failure))
                return
            }
            let corrupt = attempts == 1 && mode == "recovery-verification"
            current = Task {
                do {
                    if !mode.hasPrefix("recovery-") { try await Task.sleep(for: .seconds(7)) }
                    try NavigationMapTestArchive.write(offer, to: paths.staged(operation), corrupt: corrupt)
                    continuation.yield(.staged(operation))
                } catch is CancellationError {
                    return
                } catch {
                    continuation.yield(.failed(operation, .installation))
                }
            }
        }

        func tasks() async -> [NavigationMapTransferTask] {
            if let installedOffer { await seedInstalled(installedOffer) }
            guard mode == "recovery-live", let pending = try? await store.pending(), pending.artifact.id == target else { return [] }
            let url = NavigationMapCatalog.releaseURL.appending(path: target.filename)
            return [.init(taskID: 1, operationID: pending.id, url: url, bytes: 248_000_000)]
        }

        func cancel(taskID: Int) async {}
        func cancel(operationID: UUID) async { current?.cancel() }

        func checkRelease() throws {
            releaseChecks += 1
            if mode == "recovery-host", releaseChecks == 1 { throw NavigationMapFailure.releaseUnavailable }
        }

        private func seedInstalled(_ offer: NavigationMapOffer) async {
            let operation = NavigationMapOperation(offer: offer)
            do {
                try await store.prepare()
                guard try await store.pending() == nil,
                      try await store.installed(catalog: NavigationMapCatalog(offers: [offer])).isEmpty,
                      try await store.reserve(operation) else { return }
                let url = paths.staged(operation)
                try NavigationMapTestArchive.write(offer, to: url)
                let verified = try await NavigationMapArchive.verify(url, offer: offer)
                _ = try await store.commit(operation, offer: offer, verified: verified)
            } catch {
                _ = try? await store.abandon(operation)
            }
        }
    }
}
#endif
