import CryptoKit
import Foundation

struct Manifest: Decodable {
    struct Entry: Decodable { let file: String; let sha256: String; let bytes: Int }
    let bundles: [Entry]
}
struct Output: Encodable {
    struct Result: Encodable { let file: String; let sha256: String; let comparison: ArrivalReplay.Comparison }
    let sourceFilesSHA256: [String: String]
    let results: [Result]
}
let arguments = CommandLine.arguments
func argument(_ name: String) -> String? {
    guard let index = arguments.firstIndex(of: name), arguments.indices.contains(index + 1) else { return nil }
    return arguments[index + 1]
}
func sourceDigests() throws -> [String: String] {
    guard let root = argument("--source-root") else { return [:] }
    let paths = ["NavigationFlight/Domain/Navigation/WGS84Coordinate.swift", "NavigationFlight/Domain/Location/AircraftLocationSample.swift", "NavigationFlight/Domain/Recording/PhysicalFlightState.swift", "FlightEvidenceCore/Sources/FlightEvidenceCore/FlightEvidenceBundle.swift", "Tools/ArrivalReplay/main.swift", "scripts/replay-arrival.sh", "NavigationFlight/Domain/Recording/ArrivalDetectionExperiment.swift", "NavigationFlight/Domain/Recording/PhysicalFlightDetector.swift", "NavigationFlight/Domain/Recording/ArrivalReplay.swift", "NavigationFlight/Domain/Recording/ArrivalShadowReplay.swift", "FlightEvidenceCore/Sources/FlightEvidenceCore/DiagnosticBundleCodec.swift", "FlightEvidenceCore/Sources/FlightEvidenceCore/ArrivalShadowEvidence.swift"]
    return try Dictionary(uniqueKeysWithValues: paths.map { path in
        let data = try Data(contentsOf: URL(fileURLWithPath: root).appendingPathComponent(path))
        return (path, SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined())
    })
}
do {
    if let shadowPath = argument("--shadow"), let outputPath = argument("--output") {
        let output = URL(fileURLWithPath: outputPath)
        guard !FileManager.default.fileExists(atPath: output.path) else { throw CocoaError(.fileWriteFileExists) }
        let result = try ArrivalShadowReplay.replay(Data(contentsOf: URL(fileURLWithPath: shadowPath)))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(result).write(to: output, options: [.atomic])
        print("Shadow report: \(output.path); complete rows \(result.completeRows), torn tail \(result.discardedTornTail)")
        exit(0)
    }
    guard let manifestPath = argument("--manifest"), let outputPath = argument("--output") else {
        throw NSError(domain: "ArrivalReplay", code: 1, userInfo: [NSLocalizedDescriptionKey: "Explicit opt-in required: --manifest /path/manifest.json --output /path/new-report.json"])
    }
    let manifestURL = URL(fileURLWithPath: manifestPath)
    let outputURL = URL(fileURLWithPath: outputPath)
    guard !FileManager.default.fileExists(atPath: outputURL.path) else {
        throw CocoaError(.fileWriteFileExists)
    }
    let manifest = try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: manifestURL))
    var results: [Output.Result] = []
    for entry in manifest.bundles {
        guard entry.file == URL(fileURLWithPath: entry.file).lastPathComponent else { throw CocoaError(.fileReadInvalidFileName) }
        let data = try Data(contentsOf: manifestURL.deletingLastPathComponent().appendingPathComponent(entry.file))
        let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard data.count == entry.bytes, hash == entry.sha256 else { throw CocoaError(.fileReadCorruptFile) }
        let comparison = try ArrivalReplay.compare(DiagnosticBundleCodec().decode(data))
        results.append(.init(file: entry.file, sha256: hash, comparison: comparison))
        print("Replayed \(entry.file): \(comparison.runs.count) candidate/mode combinations")
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    // Numeric dates retain Date precision; source hashes identify original evidence.
    try encoder.encode(Output(sourceFilesSHA256: try sourceDigests(), results: results)).write(to: outputURL, options: [.atomic])
    print("Report: \(outputURL.path)")

} catch {
    FileHandle.standardError.write(Data("Arrival replay failed: \(error.localizedDescription)\n".utf8))
    exit(1)
}
