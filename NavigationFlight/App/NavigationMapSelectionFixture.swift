#if DEBUG && targetEnvironment(simulator)
import CryptoKit
import Foundation

/// Seeds the MAP-01 archives through the real install receipt and uses an offline transfer for redownload.
@MainActor
final class NavigationMapSelectionFixture: NavigationMapTransport {
    let events: AsyncStream<NavigationMapTransferEvent>
    private let continuation: AsyncStream<NavigationMapTransferEvent>.Continuation
    private let catalog: NavigationMapCatalog
    private let paths: NavigationMapPaths
    private let store: NavigationMapArchiveStore
    private let scenario: String
    private let inputs: URL
    private var prepared = false

    var library: NavigationMapLibrary {
        NavigationMapLibrary(catalog: catalog, store: store, transport: self)
    }

    init(catalog: NavigationMapCatalog, testID: String, scenario: String) throws {
        self.scenario = scenario
        let directory = URL.temporaryDirectory.appending(path: "\(testID)-map-selection")
        paths = NavigationMapPaths(root: directory)
        store = NavigationMapArchiveStore(paths: paths)
        inputs = directory.appending(path: "Fixtures")
        try MapRasterProofArchive.prepare(in: inputs)
        let compact = try Data(contentsOf: MapRasterProofArchive.url(for: .compact, in: inputs))
        let full = try Data(contentsOf: MapRasterProofArchive.url(for: .full, in: inputs))
        self.catalog = NavigationMapCatalog(offers: catalog.offers.map { offer in
            let bytes = offer.id.detail == .compact ? compact : full
            return NavigationMapOffer(
                id: offer.id, release: offer.release,
                byteCount: Int64(bytes.count), sha256: SHA256.hash(data: bytes).hexDigest,
                bounds: offer.bounds, minZoom: MapRasterProofArchive.minimumZoom, maxZoom: offer.maxZoom, url: offer.url
            )
        })
        let stream = AsyncStream.makeStream(of: NavigationMapTransferEvent.self)
        events = stream.stream
        continuation = stream.continuation
    }

    func tasks() async -> [NavigationMapTransferTask] {
        guard !prepared else { return [] }
        prepared = true
        do {
            try await store.prepare()
            switch scenario {
            case "seeded", "seeded-full", "reject-candidate":
                let selected = scenario == "seeded-full" ? NavigationMapID(area: .allIsrael, detail: .full)
                    : NavigationMapID(area: .north, detail: .compact)
                let marker = paths.root.appending(path: "seeded")
                guard !FileManager.default.fileExists(atPath: marker.path) else { break }
                for offer in catalog.offers {
                    let operation = NavigationMapOperation(offer: offer)
                    let map = try await install(operation, offer: offer)
                    if offer.id == selected {
                        let stamp = try await store.checkReadable(map)
                        try await store.setActive(map, replacing: .bundledNorth, matching: stamp)
                    }
                }
                try Data().write(to: marker)
            case "lost-active":
                if case let .installed(generation) = try await store.activeSelection() {
                    try FileManager.default.removeItem(at: paths.archive(generation))
                }
            default:
                break
            }
        } catch {
            preconditionFailure("Selection fixture failed: \(error)")
        }
        return []
    }

    private func install(_ operation: NavigationMapOperation, offer: NavigationMapOffer) async throws -> InstalledNavigationMap {
        guard try await store.reserve(operation) else { throw NavigationMapFailure.installation }
        let staged = try stage(operation, offer: offer)
        let verified = try await NavigationMapArchive.verify(staged, offer: offer)
        guard let map = try await store.commit(operation, offer: offer, verified: verified) else {
            throw NavigationMapFailure.installation
        }
        return map
    }

    private func stage(_ operation: NavigationMapOperation, offer: NavigationMapOffer) throws -> URL {
        let url = paths.staged(operation.id)
        let source = MapRasterProofArchive.url(for: offer.id.detail == .compact ? .compact : .full, in: inputs)
        try FileManager.default.copyItem(at: source, to: url)
        return url
    }

    func start(_ operation: NavigationMapOperation, offer: NavigationMapOffer) {
        do {
            _ = try stage(operation, offer: offer)
            continuation.yield(.staged(operation.id))
        } catch {
            continuation.yield(.failed(operation.id, .installation))
        }
    }

    static func invalidateCandidateIfRequested(in library: NavigationMapLibrary) {
        guard ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_MAP_SELECTION"] == "reject-candidate",
              let map = library.installed.first(where: { $0.offer.id == .init(area: .allIsrael, detail: .full) })
        else { return }
        try? FileManager.default.removeItem(at: map.archiveURL)
    }

    func cancel(taskID: Int) async {}
    func cancel(operationID: UUID) async {}
}
#endif
