#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Synthetic PNG raster PMTiles generated for downloads tests with no operational chart data.
nonisolated enum NavigationMapTestArchive {
    static func payload(detail: NavigationMapDetail) -> Data {
        Data(base64Encoded: detail == .compact ? compact : full, options: .ignoreUnknownCharacters)!
    }

    static func offer(_ source: NavigationMapOffer, padded: Bool = false) -> NavigationMapOffer {
        let detail = source.id.detail
        return NavigationMapOffer(
            id: source.id, release: source.release,
            byteCount: padded ? source.byteCount : Int64(payload(detail: detail).count),
            sha256: padded ? paddedFullDigest : detail == .compact ? compactDigest : fullDigest,
            bounds: source.bounds, minZoom: source.minZoom, maxZoom: source.maxZoom, url: source.url
        )
    }

    // The UI fixture keeps the approved displayed byte count. Its archive is sparse on disk.
    private static let paddedFullDigest = "0ed831e989e092713b3b7e710b1f86852b44922b6202a5ebce1324d142c03782"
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
    static func library(catalog: NavigationMapCatalog, testID: String) -> NavigationMapLibrary {
        let mode = ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_MAP_DOWNLOADS"]
        let paths = NavigationMapPaths(root: URL.temporaryDirectory.appending(path: "\(testID)-maps"))
        let target = NavigationMapID(area: .allIsrael, detail: .full)
        let fixtureCatalog = NavigationMapCatalog(offers: catalog.offers.map {
            $0.id == target ? NavigationMapTestArchive.offer($0, padded: true) : $0
        })
        return NavigationMapLibrary(
            catalog: fixtureCatalog, store: NavigationMapArchiveStore(paths: paths),
            transport: FixtureTransport(paths: paths, mode: mode)
        ) { url, offer in
            if mode == "held" {
                try await Task.sleep(for: .seconds(25))
            } else if mode == "complete" {
                try await Task.sleep(for: .seconds(7))
            }
            return try await NavigationMapArchive.verify(url, offer: offer)
        }
    }

    private final class FixtureTransport: NavigationMapTransport {
        let events: AsyncStream<NavigationMapTransferEvent>
        private let continuation: AsyncStream<NavigationMapTransferEvent>.Continuation
        private let paths: NavigationMapPaths
        private let mode: String?
        private var current: Task<Void, Never>?
        private var attempts = 0

        init(paths: NavigationMapPaths, mode: String?) {
            self.paths = paths
            self.mode = mode
            let stream = AsyncStream.makeStream(of: NavigationMapTransferEvent.self)
            events = stream.stream
            continuation = stream.continuation
        }

        func start(_ operation: NavigationMapOperation, offer: NavigationMapOffer) {
            guard offer.id == NavigationMapID(area: .allIsrael, detail: .full),
                  mode == "held" || mode == "complete" else {
                continuation.yield(.failed(operation.id, .connection))
                return
            }
            attempts += 1
            continuation.yield(.progress(operation.id, 248_000_000))
            if mode == "held", attempts == 1 { return }
            current = Task {
                do {
                    try await Task.sleep(for: .seconds(7))
                    let url = paths.staged(operation.id)
                    try NavigationMapTestArchive.payload(detail: .full).write(to: url, options: .atomic)
                    let file = try FileHandle(forWritingTo: url)
                    defer { try? file.close() }
                    try file.truncate(atOffset: UInt64(offer.byteCount))
                    try file.synchronize()
                    continuation.yield(.staged(operation.id))
                } catch is CancellationError {
                    return
                } catch {
                    continuation.yield(.failed(operation.id, .installation))
                }
            }
        }

        func tasks() async -> [NavigationMapTransferTask] { [] }
        func cancel(taskID: Int) async {}
        func cancel(operationID: UUID) async { current?.cancel() }
    }
}
#endif
