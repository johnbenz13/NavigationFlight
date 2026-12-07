import Foundation
import ImageIO
import UniformTypeIdentifiers
import zlib

/// Reads one indexed tile independently of the camera, including for an uncovered viewport.
nonisolated enum NavigationMapRasterProbe {
    private static let maximumBlockSize = 1024 * 1024

    static func check(_ url: URL) throws {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let header = try read(file, offset: 0, length: 127)
        let compressed = header[97] == 2
        guard header[97] == 1 || compressed else { throw NavigationMapFailure.integrity }
        let rootOffset = number(header, 8)
        let rootLength = number(header, 16)
        let leafOffset = number(header, 40)
        let leafLength = number(header, 48)
        let tilesOffset = number(header, 56)
        let tilesLength = number(header, 64)

        var offset = rootOffset
        var length = rootLength
        for _ in 0..<4 {
            let block = try read(file, offset: offset, length: length)
            let directory = try compressed ? inflateDirectory(block) : block
            let entry = try firstEntry(in: directory)
            if entry.run > 0 {
                let tile = try read(file, offset: boundedOffset(entry, base: tilesOffset, length: tilesLength),
                                    length: entry.length)
                try decodePNG(tile)
                return
            }
            offset = try boundedOffset(entry, base: leafOffset, length: leafLength)
            length = entry.length
        }
        throw NavigationMapFailure.integrity
    }

    private struct Entry {
        let run: UInt64
        let length: UInt64
        let offset: UInt64
    }

    private static func firstEntry(in directory: Data) throws -> Entry {
        var cursor = 0
        let count = try varint(directory, cursor: &cursor)
        guard count > 0, count <= UInt64(directory.count / 4) else { throw NavigationMapFailure.integrity }
        // PMTiles encodes columns (tile ID deltas, run lengths, byte lengths and offsets).
        for _ in 0..<count { _ = try varint(directory, cursor: &cursor) }
        let run = try varint(directory, cursor: &cursor)
        for _ in 1..<count { _ = try varint(directory, cursor: &cursor) }
        let length = try varint(directory, cursor: &cursor)
        for _ in 1..<count { _ = try varint(directory, cursor: &cursor) }
        let encodedOffset = try varint(directory, cursor: &cursor)
        guard encodedOffset > 0 else { throw NavigationMapFailure.integrity }
        return Entry(run: run, length: length, offset: encodedOffset - 1)
    }

    private static func boundedOffset(_ entry: Entry, base: UInt64, length: UInt64) throws -> UInt64 {
        guard entry.offset <= length, entry.length <= length - entry.offset,
              entry.offset <= UInt64.max - base else { throw NavigationMapFailure.integrity }
        return base + entry.offset
    }

    private static func read(_ file: FileHandle, offset: UInt64, length: UInt64) throws -> Data {
        guard length > 0, length <= maximumBlockSize else { throw NavigationMapFailure.integrity }
        try file.seek(toOffset: offset)
        guard let data = try file.read(upToCount: Int(length)), data.count == length else {
            throw NavigationMapFailure.integrity
        }
        return data
    }

    private static func number(_ data: Data, _ offset: Int) -> UInt64 {
        data.withUnsafeBytes { UInt64(littleEndian: $0.loadUnaligned(fromByteOffset: offset, as: UInt64.self)) }
    }

    private static func varint(_ data: Data, cursor: inout Int) throws -> UInt64 {
        var result: UInt64 = 0
        for shift in stride(from: 0, through: 63, by: 7) {
            guard cursor < data.count else { throw NavigationMapFailure.integrity }
            let byte = data[cursor]
            cursor += 1
            guard shift < 63 || byte <= 1 else { throw NavigationMapFailure.integrity }
            result |= UInt64(byte & 0x7f) << shift
            if byte & 0x80 == 0 { return result }
        }
        throw NavigationMapFailure.integrity
    }

    private static func inflateDirectory(_ compressed: Data) throws -> Data {
        var stream = z_stream()
        let initialized = inflateInit2_(&stream, MAX_WBITS + 16, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size))
        guard initialized == Z_OK else { throw NavigationMapFailure.integrity }
        defer { inflateEnd(&stream) }
        var output = Data(count: maximumBlockSize)
        let status = compressed.withUnsafeBytes { input in
            output.withUnsafeMutableBytes { bytes in
                stream.next_in = UnsafeMutablePointer(mutating: input.bindMemory(to: UInt8.self).baseAddress)
                stream.avail_in = UInt32(input.count)
                stream.next_out = bytes.bindMemory(to: UInt8.self).baseAddress
                stream.avail_out = UInt32(bytes.count)
                return inflate(&stream, Z_FINISH)
            }
        }
        guard status == Z_STREAM_END else { throw NavigationMapFailure.integrity }
        return Data(output.prefix(Int(stream.total_out)))
    }

    private static func decodePNG(_ data: Data) throws {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) == UTType.png.identifier as CFString,
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              properties[kCGImagePropertyPixelWidth] as? Int == 256,
              properties[kCGImagePropertyPixelHeight] as? Int == 256,
              CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary) != nil
        else { throw NavigationMapFailure.integrity }
    }
}
