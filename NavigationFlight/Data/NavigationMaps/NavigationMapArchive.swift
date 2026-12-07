import CryptoKit
import Darwin
import Foundation

nonisolated enum NavigationMapFailure: String, Error, Codable, Sendable {
    case canceled, interrupted, connection, response, releaseUnavailable, storage, integrity, installation

    static func writing(_ error: Error) -> Self {
        if let error = error as? Self { return error }
        return containsDiskExhaustion(error) ? .storage : .installation
    }

    static func containsDiskExhaustion(_ error: Error) -> Bool {
        var cause: NSError? = error as NSError
        while let current = cause {
            if current.domain == NSCocoaErrorDomain && current.code == CocoaError.fileWriteOutOfSpace.rawValue {
                return true
            }
            if current.domain == NSPOSIXErrorDomain && [Int(ENOSPC), Int(EDQUOT)].contains(current.code) {
                return true
            }
            cause = current.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        return false
    }
}

nonisolated struct VerifiedNavigationMapArchive: Sendable {
    let url: URL
    let artifact: NavigationMapArtifactPin
    let modified: Date

    fileprivate init(url: URL, artifact: NavigationMapArtifactPin, modified: Date) {
        self.url = url
        self.artifact = artifact
        self.modified = modified
    }
}

nonisolated enum NavigationMapArchive {
    static let chunkSize = 1024 * 1024
    private static let headerSize = 127

    @concurrent static func verify(_ url: URL, offer: NavigationMapOffer) async throws -> VerifiedNavigationMapArchive {
        let modified = try inspect(url, offer: offer)
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        var digest = SHA256()
        var bytes: Int64 = 0
        var readMore: Bool
        repeat {
            // FileHandle bridges its buffers through Foundation. Release each one before the next read.
            readMore = try autoreleasepool {
                try Task.checkCancellation()
                guard let chunk = try file.read(upToCount: chunkSize), !chunk.isEmpty else { return false }
                bytes += Int64(chunk.count)
                guard bytes <= offer.byteCount else { throw NavigationMapFailure.integrity }
                digest.update(data: chunk)
                return true
            }
        } while readMore
        guard bytes == offer.byteCount, digest.finalize().hexDigest == offer.sha256,
              try inspect(url, offer: offer) == modified else {
            throw NavigationMapFailure.integrity
        }
        return VerifiedNavigationMapArchive(url: url, artifact: NavigationMapArtifactPin(offer), modified: modified)
    }

    struct FileStamp: Equatable, Sendable {
        let device: dev_t
        let inode: ino_t
        let changeTime: time_t
        let changeNanoseconds: Int
    }

    static func fileStamp(_ url: URL) throws -> FileStamp {
        var info = stat()
        let result = url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return Int32(-1) }
            return lstat(path, &info)
        }
        guard result == 0 else { throw NavigationMapFailure.integrity }
        return FileStamp(device: info.st_dev, inode: info.st_ino,
                         changeTime: info.st_ctimespec.tv_sec, changeNanoseconds: info.st_ctimespec.tv_nsec)
    }

    static func inspect(_ url: URL, offer: NavigationMapOffer) throws -> Date {
        // URLs retained by the inventory can cache resource values across a file replacement.
        let freshURL = URL(fileURLWithPath: url.path)
        let values = try freshURL.resourceValues(forKeys: [
            .isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey, .contentModificationDateKey
        ])
        guard values.isRegularFile == true, values.isSymbolicLink != true,
              let size = values.fileSize, size >= headerSize, Int64(size) == offer.byteCount,
              let modified = values.contentModificationDate else {
            throw NavigationMapFailure.integrity
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        guard let header = try file.read(upToCount: headerSize), header.count == headerSize,
              header.prefix(8) == Data([0x50, 0x4d, 0x54, 0x69, 0x6c, 0x65, 0x73, 3]),
              [1, 2].contains(header[97]), header[98] == 1, header[99] == 2,
              header[100] == UInt8(offer.minZoom), header[101] == UInt8(offer.maxZoom) else {
            throw NavigationMapFailure.integrity
        }

        var sections: [Range<UInt64>] = []
        for field in [8, 24, 40, 56] {
            let offset = littleEndianUInt64(header, at: field)
            let length = littleEndianUInt64(header, at: field + 8)
            if field == 40 && length == 0 { continue } // Leaf directories are optional.
            let limit = field == 8 ? min(16_384, UInt64(size)) : UInt64(size)
            guard offset >= headerSize, offset <= limit, length > 0, length <= limit - offset else {
                throw NavigationMapFailure.integrity
            }
            let section = offset..<(offset + length)
            guard !sections.contains(where: { $0.overlaps(section) }) else {
                throw NavigationMapFailure.integrity
            }
            sections.append(section)
        }
        return modified
    }

    private static func littleEndianUInt64(_ bytes: Data, at offset: Int) -> UInt64 {
        bytes.withUnsafeBytes {
            UInt64(littleEndian: $0.loadUnaligned(fromByteOffset: offset, as: UInt64.self))
        }
    }
}
