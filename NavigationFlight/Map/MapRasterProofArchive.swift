#if DEBUG
import Darwin
import ImageIO
import UIKit
import UniformTypeIdentifiers

/// App-owned PMTiles v3 fixtures. Every addressed tile shares one 256×256 PNG.
enum MapRasterProofArchive {
    enum Fixture: String, Sendable {
        case compact, full, missing, truncated, unusable

        var maximumZoom: Int { self == .full ? 14 : 13 }
    }

    enum Failure: String, Error {
        case missing, unreadable, truncated, unsupported, tileMissing, unusable
    }

    static let minimumZoom = 12
    static let center = CLLocationCoordinate2D(latitude: 32.14, longitude: 34.861)
    private static let world = 1 << minimumZoom
    private static let anchorX = Int((center.longitude + 180) / 360 * Double(world))
    private static let anchorY = Int((1 - asinh(tan(center.latitude * .pi / 180)) / .pi) / 2 * Double(world))
    static let eastEdge = longitude(at: anchorX + 1)

    private static let headerSize = 127
    private static let rootLimit = 16_384
    private static let tileLimit = 256 * 1024
    private static let signature = Data([80, 77, 84, 105, 108, 101, 115, 3])

    static func prepare(in directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let compact = make(.compact)
        try compact.write(to: url(for: .compact, in: directory), options: .atomic)
        try make(.full).write(to: url(for: .full, in: directory), options: .atomic)
        // Keep the header, metadata and directory intact in both corruption cases.
        try compact.dropLast(20).write(to: url(for: .truncated, in: directory), options: .atomic)
        try make(.unusable).write(to: url(for: .unusable, in: directory), options: .atomic)
    }

    static func url(for fixture: Fixture, in directory: URL) -> URL {
        directory.appendingPathComponent(fixture.rawValue).appendingPathExtension("pmtiles")
    }

    /// A bounded, viewport-independent check for these single-root, uncompressed PNG fixtures.
    /// The install store will own integrity verification for released archives.
    static func probe(_ url: URL, maximumZoom: Int) throws {
        let descriptor = try url.withUnsafeFileSystemRepresentation { path in
            guard let path else { throw Failure.unreadable }
            let descriptor = Darwin.open(path, O_RDONLY | O_CLOEXEC)
            guard descriptor >= 0 else {
                throw errno == ENOENT ? Failure.missing : Failure.unreadable
            }
            return descriptor
        }
        let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? file.close() }

        let header = try read(file, offset: 0, count: headerSize)
        guard header.starts(with: signature), header[97] == 1, header[98] == 1, header[99] == 2,
              header[100] == minimumZoom, header[101] == maximumZoom, header.uint64(at: 48) == 0 else {
            throw Failure.unsupported
        }
        let rootOffset = header.uint64(at: 8)
        let rootLength = header.uint64(at: 16)
        let tileOffset = header.uint64(at: 56)
        let tileLength = header.uint64(at: 64)
        let fileLength = try file.seekToEnd()
        guard rootOffset >= headerSize, rootOffset <= rootLimit, rootLength <= UInt64(rootLimit) - rootOffset,
              tileOffset <= fileLength, tileLength <= fileLength - tileOffset else {
            throw Failure.truncated
        }
        let root = try read(file, offset: rootOffset, count: Int(rootLength))
        var cursor = 0
        let entries = try root.varint(at: &cursor)
        guard entries > 0, entries <= UInt64(root.count / 4) else { throw Failure.unsupported }
        let scale = 1 << (maximumZoom - minimumZoom)
        let knownTile = tileID(z: maximumZoom, x: anchorX * scale, y: anchorY * scale)
        var id: UInt64 = 0
        let starts = try (0..<Int(entries)).map { _ in
            let delta = try root.varint(at: &cursor)
            guard delta <= UInt64.max - id else { throw Failure.unsupported }
            id += delta
            return id
        }
        let runs = try starts.map { _ in try root.varint(at: &cursor) }
        let lengths = try starts.map { _ in try root.varint(at: &cursor) }
        var end: UInt64?
        for index in starts.indices {
            let encodedOffset = try root.varint(at: &cursor)
            guard let offset = encodedOffset == 0 ? end : encodedOffset - 1, offset <= tileLength,
                  lengths[index] <= tileLength - offset else { throw Failure.unsupported }
            end = offset + lengths[index]
            guard knownTile >= starts[index], knownTile - starts[index] < runs[index] else { continue }
            guard lengths[index] > 0, lengths[index] <= UInt64(tileLimit) else { throw Failure.unusable }
            let png = try read(file, offset: tileOffset + offset, count: Int(lengths[index]))
            let decode = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
            guard let source = CGImageSourceCreateWithData(png as CFData, nil),
                  CGImageSourceGetType(source) == UTType.png.identifier as CFString,
                  CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete,
                  let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  properties[kCGImagePropertyPixelWidth] as? Int == 256,
                  properties[kCGImagePropertyPixelHeight] as? Int == 256,
                  let image = CGImageSourceCreateImageAtIndex(source, 0, decode),
                  image.width == 256, image.height == 256 else { throw Failure.unusable }
            return
        }
        throw Failure.tileMissing
    }

    private static func read(_ file: FileHandle, offset: UInt64, count: Int) throws -> Data {
        try file.seek(toOffset: offset)
        guard let data = try file.read(upToCount: count), data.count == count else { throw Failure.truncated }
        return data
    }

    private static func make(_ fixture: Fixture) -> Data {
        var ids: [UInt64] = []
        for zoom in minimumZoom...fixture.maximumZoom {
            let bounds = tileBounds(at: zoom)
            for x in bounds.x {
                for y in bounds.y {
                    ids.append(tileID(z: zoom, x: x, y: y))
                }
            }
        }
        ids.sort()

        let png = picture(full: fixture == .full)
        let tile = fixture == .unusable ? Data(repeating: 0, count: png.count) : png
        var root = Data()
        root.appendVarint(UInt64(ids.count))
        var previousID: UInt64 = 0
        for id in ids {
            root.appendVarint(id - previousID)
            previousID = id
        }
        for _ in ids { root.appendVarint(1) } // One tile per entry.
        for _ in ids { root.appendVarint(UInt64(tile.count)) }
        for _ in ids { root.appendVarint(1) } // Offset 0, stored as 1.

        let metadata = Data(#"{"name":"Synthetic local raster","format":"png"}"#.utf8)
        let metadataOffset = headerSize + root.count
        let tileOffset = metadataOffset + metadata.count
        var archive = signature
        for value in [headerSize, root.count, metadataOffset, metadata.count,
                      tileOffset, 0, tileOffset, tile.count, ids.count, ids.count, 1] {
            archive.appendInteger(UInt64(value))
        }
        archive.append(contentsOf: [0, 1, 1, 2, UInt8(minimumZoom), UInt8(fixture.maximumZoom)])
        for value in [longitude(at: anchorX - 1), latitude(at: anchorY + 2), eastEdge, latitude(at: anchorY - 1)] {
            archive.appendInteger(Int32((value * 10_000_000).rounded()))
        }
        archive.append(UInt8(minimumZoom))
        archive.appendInteger(Int32((center.longitude * 10_000_000).rounded()))
        archive.appendInteger(Int32((center.latitude * 10_000_000).rounded()))
        archive.append(root)
        archive.append(metadata)
        archive.append(tile)
        return archive
    }

    private static func picture(full: Bool) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 256, height: 256), format: format)
        return renderer.pngData { context in
            let base = full ? UIColor(red: 0.56, green: 0.84, blue: 0.77, alpha: 1)
                           : UIColor(red: 0.97, green: 0.78, blue: 0.44, alpha: 1)
            let stripe = full ? UIColor(red: 0.36, green: 0.68, blue: 0.61, alpha: 1)
                             : UIColor(red: 0.84, green: 0.63, blue: 0.29, alpha: 1)
            base.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 256, height: 256))
            stripe.setFill()
            for line in stride(from: 0, to: 256, by: full ? 32 : 128) {
                context.fill(CGRect(x: line, y: 0, width: 3, height: 256))
                context.fill(CGRect(x: 0, y: line, width: 256, height: 3))
            }
        }
    }

    static func containsTile(z: Int, x: Int, y: Int, maximumZoom: Int) -> Bool {
        guard (minimumZoom...maximumZoom).contains(z) else { return false }
        let bounds = tileBounds(at: z)
        return bounds.x.contains(x) && bounds.y.contains(y)
    }

    private static func tileBounds(at zoom: Int) -> (x: Range<Int>, y: Range<Int>) {
        let scale = 1 << (zoom - minimumZoom)
        return (((anchorX - 1) * scale)..<((anchorX + 1) * scale),
                ((anchorY - 1) * scale)..<((anchorY + 2) * scale))
    }

    private static func longitude(at x: Int) -> Double {
        Double(x) / Double(world) * 360 - 180
    }

    private static func latitude(at y: Int) -> Double {
        atan(sinh(.pi * (1 - 2 * Double(y) / Double(world)))) * 180 / .pi
    }

    /// PMTiles tile IDs order each zoom's coordinates along a Hilbert curve.
    private static func tileID(z: Int, x: Int, y: Int) -> UInt64 {
        var (x, y) = (x, y)
        var id = ((1 << (2 * z)) - 1) / 3
        var size = (1 << z) / 2
        while size > 0 {
            let rx = x & size == 0 ? 0 : 1
            let ry = y & size == 0 ? 0 : 1
            id += size * size * ((3 * rx) ^ ry)
            if ry == 0 {
                if rx == 1 {
                    x = size - 1 - x
                    y = size - 1 - y
                }
                swap(&x, &y)
            }
            size /= 2
        }
        return UInt64(id)
    }
}

private extension Data {
    mutating func appendInteger<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { append(contentsOf: $0) }
    }

    func uint64(at offset: Int) -> UInt64 {
        withUnsafeBytes { UInt64(littleEndian: $0.loadUnaligned(fromByteOffset: offset, as: UInt64.self)) }
    }

    mutating func appendVarint(_ value: UInt64) {
        var value = value
        while value >= 128 {
            append(UInt8(value & 127) | 128)
            value >>= 7
        }
        append(UInt8(value))
    }

    func varint(at cursor: inout Int) throws -> UInt64 {
        var value: UInt64 = 0
        for shift in stride(from: 0, through: 63, by: 7) {
            guard cursor < endIndex else { throw MapRasterProofArchive.Failure.truncated }
            let byte = self[cursor]
            cursor += 1
            guard shift < 63 || byte <= 1 else { throw MapRasterProofArchive.Failure.unsupported }
            value |= UInt64(byte & 127) << shift
            if byte < 128 { return value }
        }
        throw MapRasterProofArchive.Failure.unsupported
    }
}
#endif
