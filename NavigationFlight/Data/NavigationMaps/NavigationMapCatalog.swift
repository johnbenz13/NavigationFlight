import CryptoKit
import Foundation

nonisolated enum NavigationMapArea: String, CaseIterable, Codable, Sendable {
    case north, south
    case allIsrael = "merged"

    var title: String {
        switch self {
        case .north: "North"
        case .south: "South"
        case .allIsrael: "All Israel"
        }
    }
}

nonisolated enum NavigationMapDetail: String, CaseIterable, Codable, Sendable {
    case compact, full

    var title: String { self == .compact ? "Compact" : "Full detail" }
    var maxZoom: Int { self == .compact ? 13 : 14 }
}

nonisolated struct NavigationMapID: Hashable, Codable, Sendable {
    let area: NavigationMapArea
    let detail: NavigationMapDetail

    var title: String { "\(area.title) · \(detail.title)" }
    var artifactID: String { "flight-\(area.rawValue)-z8-\(detail.maxZoom)" }
    var filename: String { "navigation-2026-\(area.rawValue)-z8-\(detail.maxZoom).pmtiles" }
}

nonisolated struct NavigationMapOffer: Identifiable, Equatable, Sendable {
    let id: NavigationMapID
    let release: String
    let byteCount: Int64
    let sha256: String
    let bounds: [Double]
    let minZoom: Int
    let maxZoom: Int
    let url: URL
}

nonisolated struct NavigationMapCatalog: Sendable {
    struct InvalidManifest: Error {}

    static let release = "navigation-2026-qgis-1"
    static let manifestSHA256 = "fc7b970988883aaf24d5ea43ebb94a1ac4b89dccfdac256d158c552d8fc01c7b"
    static let releaseURL = URL(string: "https://github.com/johnbenz13/fplnav-downloads/releases/download/\(release)/")!
    static let manifestLimit = 64 * 1024
    static let largestArchive: Int64 = 542_742_975

    let offers: [NavigationMapOffer]

    subscript(id: NavigationMapID) -> NavigationMapOffer? {
        offers.first { $0.id == id }
    }

    static func bundled() throws -> Self {
        try parse(bundledManifest())
    }

    static func bundledManifest() throws -> Data {
        guard let url = Bundle.main.url(forResource: "navigation-map-manifest", withExtension: "json") else {
            throw InvalidManifest()
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        guard let data = try file.read(upToCount: manifestLimit + 1), data.count <= manifestLimit else {
            throw InvalidManifest()
        }
        return data
    }

    static func parse(_ data: Data, expectedSHA256: String = manifestSHA256) throws -> Self {
        guard data.count <= manifestLimit, SHA256.hash(data: data).hexDigest == expectedSHA256,
              let manifest = try? JSONDecoder().decode(Manifest.self, from: data),
              manifest.schemaVersion == 1, manifest.releaseId == release else {
            throw InvalidManifest()
        }
        let artifacts = manifest.artifacts.filter { $0.consumer == "flight" }
        let expected = NavigationMapArea.allCases.flatMap { area in
            NavigationMapDetail.allCases.map { NavigationMapID(area: area, detail: $0) }
        }
        guard artifacts.count == expected.count,
              Set(artifacts.map(\.id)) == Set(expected.map(\.artifactID)),
              Set(artifacts.map(\.filename)).count == expected.count else {
            throw InvalidManifest()
        }
        return try Self(offers: expected.map { id in
            guard let artifact = artifacts.first(where: { $0.id == id.artifactID }),
                  artifact.filename == id.filename, artifact.mapId == "\(id.area.rawValue)-navigation",
                  artifact.chartId == "\(artifact.mapId)-2026", artifact.representation == "pmtiles",
                  artifact.bytes > 0, artifact.bytes <= largestArchive,
                  artifact.sha256.utf8.count == 64,
                  artifact.sha256.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }),
                  artifact.minZoom == 8, artifact.maxZoom == id.detail.maxZoom,
                  artifact.spatial.projection == "EPSG:3857",
                  validBounds(artifact.spatial.boundsWgs84) else { throw InvalidManifest() }

            return NavigationMapOffer(
                id: id, release: release, byteCount: artifact.bytes, sha256: artifact.sha256,
                bounds: artifact.spatial.boundsWgs84, minZoom: 8, maxZoom: id.detail.maxZoom,
                url: releaseURL.appending(path: artifact.filename)
            )
        })
    }

    private static func validBounds(_ bounds: [Double]) -> Bool {
        bounds.count == 4 && bounds.allSatisfy(\.isFinite)
            && (-180...180).contains(bounds[0]) && (-180...180).contains(bounds[2])
            && (-90...90).contains(bounds[1]) && (-90...90).contains(bounds[3])
            && bounds[0] < bounds[2] && bounds[1] < bounds[3]
    }

    private struct Manifest: Decodable {
        let schemaVersion: Int
        let releaseId: String
        let artifacts: [Artifact]

        struct Artifact: Decodable {
            let id, chartId, representation, consumer, mapId, sha256, filename: String
            let bytes: Int64
            let minZoom, maxZoom: Int?
            let spatial: Spatial

            struct Spatial: Decodable {
                let projection: String
                let boundsWgs84: [Double]
            }
        }
    }
}

extension SHA256.Digest {
    nonisolated var hexDigest: String { map { String(format: "%02x", $0) }.joined() }
}

nonisolated enum NavigationMapRelease {
    static let manifestURL = NavigationMapCatalog.releaseURL.appending(path: "manifest.json")
    private static let assetHosts: Set<String> = [
        "release-assets.githubusercontent.com", "objects.githubusercontent.com", "github-releases.githubusercontent.com"
    ]

    @concurrent static func checkAvailability() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 30
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        let session = URLSession(configuration: configuration, delegate: ManifestRedirects(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let (body, response) = try await session.bytes(from: manifestURL)
        _ = try await readPinnedManifest(body, response: response)
    }

    static func readPinnedManifest<Body: AsyncSequence>(
        _ body: Body, response: URLResponse
    ) async throws -> NavigationMapCatalog where Body.Element == UInt8 {
        if let failure = responseFailure(response, for: manifestURL) { throw failure }
        let limit = NavigationMapCatalog.manifestLimit
        guard response.expectedContentLength <= Int64(limit) else { throw NavigationMapCatalog.InvalidManifest() }
        var data = Data()
        for try await byte in body {
            guard data.count < limit else { throw NavigationMapCatalog.InvalidManifest() }
            data.append(byte)
        }
        try Task.checkCancellation()
        if response.expectedContentLength >= 0, response.expectedContentLength != Int64(data.count) {
            throw NavigationMapCatalog.InvalidManifest()
        }
        return try NavigationMapCatalog.parse(data)
    }

    static func responseFailure(_ response: URLResponse?, for original: URL) -> NavigationMapFailure? {
        guard let http = response as? HTTPURLResponse, let url = http.url,
              url == original || permitsReleaseAsset(url) else { return .response }
        switch http.statusCode {
        case 200 where http.value(forHTTPHeaderField: "Content-Range") == nil: return nil
        case 403, 404, 410, 429, 500...599: return .releaseUnavailable
        default: return .response
        }
    }

    static func transferFailure(_ error: Error) -> NavigationMapFailure {
        if NavigationMapFailure.containsDiskExhaustion(error) { return .storage }
        switch (error as? URLError)?.code {
        case .dataLengthExceedsMaximum: return .integrity
        case .cancelled: return .interrupted
        case .dnsLookupFailed, .cannotFindHost, .cannotConnectToHost: return .releaseUnavailable
        case .cannotCreateFile, .cannotOpenFile, .cannotCloseFile, .cannotWriteToFile, .cannotMoveFile:
            return .installation
        default: return .connection
        }
    }

    private static func permitsReleaseAsset(_ url: URL) -> Bool {
        url.scheme == "https" && url.user == nil && url.password == nil && (url.port == nil || url.port == 443)
            && url.host.map(assetHosts.contains) == true
    }

    private final class ManifestRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(
            _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
            newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
        ) {
            guard let url = request.url, NavigationMapRelease.permitsReleaseAsset(url) else {
                completionHandler(nil)
                return
            }
            completionHandler(request)
        }
    }
}
