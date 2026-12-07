import CryptoKit
import Darwin
import Foundation
import Testing
@testable import NavigationFlight

struct NavigationMapCatalogTests {
    @Test func bundledReleaseListsSixExactOffersInDisplayOrder() throws {
        let catalog = try NavigationMapCatalog.bundled()

        #expect(catalog.offers.map(\.byteCount) == [
            125_999_398, 328_605_276, 107_589_934, 262_504_822, 214_844_609, 542_742_975
        ])
        #expect(catalog.offers.map(\.id.area) == [.north, .north, .south, .south, .allIsrael, .allIsrael])
        #expect(catalog.offers.map(\.id.detail) == [.compact, .full, .compact, .full, .compact, .full])
        #expect(catalog.offers.map(\.maxZoom) == [13, 14, 13, 14, 13, 14])
        let largest = try #require(catalog.offers.last)
        #expect(largest.url.absoluteString ==
            "https://github.com/johnbenz13/fplnav-downloads/releases/download/navigation-2026-qgis-1/navigation-2026-merged-z8-14.pmtiles")
        #expect(largest.sha256 == "120843e011a80e1aa69b86b078711909a7f86d1f7a75510276e124b12fcc311a")
    }

    @Test func rejectsTamperedOrOversizedManifest() throws {
        let data = try NavigationMapCatalog.bundledManifest()
        #expect(throws: NavigationMapCatalog.InvalidManifest.self) {
            try NavigationMapCatalog.parse(data + Data([0x20]))
        }
        #expect(throws: NavigationMapCatalog.InvalidManifest.self) {
            try NavigationMapCatalog.parse(Data(repeating: 0, count: NavigationMapCatalog.manifestLimit + 1))
        }
    }

    @Test(arguments: [
        ("flight-north-z8-13", "flight-south-z8-13"),
        ("north-navigation\",", "south-navigation\","),
        ("navigation-2026-north-z8-13.pmtiles", "../another.pmtiles"),
        ("\"minZoom\": 8", "\"minZoom\": 7"),
        ("\"bytes\": 125999398", "\"bytes\": 542742976"),
    ])
    func rejectsInvalidIdentityFilenameZoomOrSizeEvenWithMatchingDigest(replacement: (String, String)) throws {
        let original = String(decoding: try NavigationMapCatalog.bundledManifest(), as: UTF8.self)
        let invalid = Data(original.replacingOccurrences(of: replacement.0, with: replacement.1).utf8)
        #expect(throws: NavigationMapCatalog.InvalidManifest.self) {
            try NavigationMapCatalog.parse(invalid, expectedSHA256: SHA256.hash(data: invalid).hexDigest)
        }
    }
    @Test func releaseCheckRequiresPinnedBytesAndAFullyAllowedResponse() async throws {
        let bytes = try NavigationMapCatalog.bundledManifest()
        let url = NavigationMapRelease.manifestURL
        let hosts = "https://release-assets.githubusercontent.com/"
        let allowed = try #require(URL(string: hosts + "synthetic-manifest"))
        let length = ["Content-Length": String(bytes.count)]
        let good = try #require(HTTPURLResponse(url: allowed, statusCode: 200, httpVersion: nil, headerFields: length))
        let catalog = try await NavigationMapRelease.readPinnedManifest(byteStream(bytes), response: good)
        #expect(catalog.offers == (try NavigationMapCatalog.bundled()).offers)

        let disallowed = try #require(URL(string: "https://release-assets.githubusercontent.com.example.com/manifest.json"))
        let foreign = try #require(HTTPURLResponse(url: disallowed, statusCode: 200, httpVersion: nil, headerFields: length))
        await #expect(throws: NavigationMapFailure.response) {
            try await NavigationMapRelease.readPinnedManifest(byteStream(bytes), response: foreign)
        }

        let badStatus = try #require(HTTPURLResponse(url: url, statusCode: 503, httpVersion: nil, headerFields: length))
        await #expect(throws: NavigationMapFailure.releaseUnavailable) {
            try await NavigationMapRelease.readPinnedManifest(byteStream(bytes), response: badStatus)
        }
        var changed = bytes
        changed[0] ^= 1
        let tampered = changed
        await #expect(throws: NavigationMapCatalog.InvalidManifest.self) {
            try await NavigationMapRelease.readPinnedManifest(byteStream(tampered), response: good)
        }
        let oversized = Data(repeating: 0, count: NavigationMapCatalog.manifestLimit + 1)
        let chunked = try #require(HTTPURLResponse(url: allowed, statusCode: 200, httpVersion: nil, headerFields: nil))
        await #expect(throws: NavigationMapCatalog.InvalidManifest.self) {
            try await NavigationMapRelease.readPinnedManifest(byteStream(oversized), response: chunked)
        }
    }

    @Test func transportKeepsConnectionHostAndSystemWriteFailuresDistinct() {
        let underlying = NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))
        let writeError = URLError(.cannotWriteToFile, userInfo: [NSUnderlyingErrorKey: underlying])
        #expect(NavigationMapRelease.transferFailure(writeError) == .storage)
        #expect(NavigationMapRelease.transferFailure(URLError(.networkConnectionLost)) == .connection)
        #expect(NavigationMapRelease.transferFailure(URLError(.cannotFindHost)) == .releaseUnavailable)
        #expect(NavigationMapRelease.transferFailure(URLError(.cannotMoveFile)) == .installation)
        #expect(NavigationMapRelease.transferFailure(URLError(.cancelled)) == .interrupted)
    }

    private func byteStream(_ data: Data) -> AsyncStream<UInt8> {
        AsyncStream { continuation in
            for byte in data { continuation.yield(byte) }
            continuation.finish()
        }
    }

}
