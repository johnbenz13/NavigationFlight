import Darwin
import Foundation

nonisolated struct NavigationMapArtifactPin: Hashable, Codable, Sendable {
    let id: NavigationMapID
    let release: String
    let artifactID: String
    let bytes: Int64
    let sha256: String

    init(_ offer: NavigationMapOffer) {
        id = offer.id
        release = offer.release
        artifactID = offer.id.artifactID
        bytes = offer.byteCount
        sha256 = offer.sha256
    }
}

nonisolated struct NavigationMapOperation: Hashable, Codable, Sendable {
    let id: UUID
    let artifact: NavigationMapArtifactPin

    init(id: UUID = UUID(), offer: NavigationMapOffer) {
        self.id = id
        artifact = NavigationMapArtifactPin(offer)
    }
}

nonisolated struct NavigationMapRecordedFailure: Codable, Sendable {
    let operation: NavigationMapOperation
    let failure: NavigationMapFailure
}

nonisolated enum NavigationMapSelection: Codable, Equatable, Sendable {
    case bundledNorth
    case installed(generation: UUID)
}

nonisolated struct InstalledNavigationMap: Equatable, Sendable {
    let offer: NavigationMapOffer
    let generation: UUID
    let archiveURL: URL
}

nonisolated struct NavigationMapPaths: Sendable {
    let root: URL
    var stagedDirectory: URL { root.appending(path: "Staging", directoryHint: .isDirectory) }
    var archivesDirectory: URL { root.appending(path: "Archives", directoryHint: .isDirectory) }

    // Keep the original lookup for reservations staged by an earlier app version.
    func staged(_ id: UUID) -> URL { file(id, in: stagedDirectory) }

    func staged(_ operation: NavigationMapOperation) -> URL {
        // A decoded receipt can carry an invalid pin. The typed map ID supplies the filesystem name.
        let name = "\(operation.id.uuidString)-\(operation.artifact.id.artifactID).pmtiles"
        return stagedDirectory.appending(path: name, directoryHint: .notDirectory)
    }
    func archive(_ id: UUID) -> URL { file(id, in: archivesDirectory) }

    private func file(_ id: UUID, in directory: URL) -> URL {
        directory.appending(path: id.uuidString + ".pmtiles", directoryHint: .notDirectory)
    }

    func protect(_ url: URL) throws {
        try FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: url.path
        )
    }

    func takeCustody(of source: URL, at destination: URL) throws {
        try source.withUnsafeFileSystemRepresentation { from in
            try destination.withUnsafeFileSystemRepresentation { to in
                guard renamex_np(from, to, UInt32(RENAME_EXCL)) == 0 else {
                    throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
                }
            }
        }
    }
}

actor NavigationMapArchiveStore {
    nonisolated enum ReadError: Error { case unreadableReceipt }

    private struct Record: Codable, Sendable {
        let artifact: NavigationMapArtifactPin
        let generation: UUID
        let verifiedModificationDate: Date
    }

    private struct Receipt: Codable, Sendable {
        var schema = 1
        var active = NavigationMapSelection.bundledNorth
        var pending: NavigationMapOperation?
        var lastFailure: NavigationMapRecordedFailure?
        var unavailableReleaseOperationID: UUID?
        var installed: [Record] = []
        var redownloads: Set<NavigationMapID>?
    }

    private let paths: NavigationMapPaths
    private let availableCapacity: @Sendable (URL) -> Int64?
    private let beforeReceiptRead: @Sendable () throws -> Void
    private var lastDigestCheck: (generation: UUID, stamp: NavigationMapArchive.FileStamp)?
    private let beforeReceiptWrite: @Sendable (URL) throws -> Void
    private var receiptURL: URL { paths.root.appending(path: "receipt.json") }

    init(
        paths: NavigationMapPaths,
        availableCapacity: @escaping @Sendable (URL) -> Int64? = {
            (try? $0.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]))?.volumeAvailableCapacityForImportantUsage
        },
        beforeReceiptRead: @escaping @Sendable () throws -> Void = {},
        beforeReceiptWrite: @escaping @Sendable (URL) throws -> Void = { _ in }
    ) {
        self.paths = paths
        self.availableCapacity = availableCapacity
        self.beforeReceiptRead = beforeReceiptRead
        self.beforeReceiptWrite = beforeReceiptWrite
    }

    func prepare() throws {
        for directory in [paths.root, paths.stagedDirectory, paths.archivesDirectory] {
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
            )
        }
        try excludeFromBackup(paths.stagedDirectory)
        try excludeFromBackup(paths.archivesDirectory)
    }

    func pending() throws -> NavigationMapOperation? { try readReceipt().pending }
    func lastFailure() throws -> NavigationMapRecordedFailure? { try readReceipt().lastFailure }
    func unavailableReleaseOperationID() throws -> UUID? { try readReceipt().unavailableReleaseOperationID }

    func clearReleaseFailure(recordedBy id: UUID) throws {
        var receipt = try readReceipt()
        guard receipt.unavailableReleaseOperationID == id else { return }
        receipt.unavailableReleaseOperationID = nil
        try save(receipt)
    }

    func activeSelection() throws -> NavigationMapSelection { try readReceipt().active }

    struct SavedSelection: Sendable {
        let selection: NavigationMapSelection
        let savedMapID: NavigationMapID?
        let redownloads: Set<NavigationMapID>
    }

    func savedSelection() throws -> SavedSelection {
        let receipt = try readReceipt()
        let savedMapID = receipt.installed.first { receipt.active == .installed(generation: $0.generation) }?.artifact.id
        return SavedSelection(selection: receipt.active, savedMapID: savedMapID, redownloads: receipt.redownloads ?? [])
    }

    func installed(catalog: NavigationMapCatalog, defersProtectedDataErrors: Bool = true) async throws -> [InstalledNavigationMap] {
        let receipt = try readReceipt()
        var maps: [InstalledNavigationMap] = []
        for record in receipt.installed {
            guard receipt.redownloads?.contains(record.artifact.id) != true,
                  let offer = catalog[record.artifact.id], NavigationMapArtifactPin(offer) == record.artifact else {
                continue
            }
            let map = InstalledNavigationMap(offer: offer, generation: record.generation, archiveURL: paths.archive(record.generation))
            do {
                try await checkReadable(map, record: record)
                maps.append(map)
            } catch CocoaError.fileReadNoPermission where defersProtectedDataErrors {
                throw CocoaError(.fileReadNoPermission)
            } catch {
                // Keep the receipt and archive for recovery even when this generation is unreadable.
                continue
            }
        }
        return maps
    }

    @discardableResult
    func checkReadable(_ map: InstalledNavigationMap, verifyDigest: Bool = false) async throws -> NavigationMapArchive.FileStamp {
        let receipt = try readReceipt()
        guard receipt.redownloads?.contains(map.offer.id) != true,
              let record = receipt.installed.first(where: { $0.generation == map.generation }),
              record.artifact == NavigationMapArtifactPin(map.offer),
              paths.archive(map.generation) == map.archiveURL else {
            throw NavigationMapFailure.integrity
        }
        return try await checkReadable(map, record: record, verifyDigest: verifyDigest)
    }

    @discardableResult
    private func checkReadable(
        _ map: InstalledNavigationMap, record: Record, verifyDigest: Bool = false
    ) async throws -> NavigationMapArchive.FileStamp {
        let stamp = try NavigationMapArchive.fileStamp(map.archiveURL)
        let modified = try NavigationMapArchive.inspect(map.archiveURL, offer: map.offer)
        let alreadyChecked = lastDigestCheck?.generation == map.generation && lastDigestCheck?.stamp == stamp
        let needsDigest = !alreadyChecked && (verifyDigest || modified != record.verifiedModificationDate)
        if needsDigest {
            _ = try await NavigationMapArchive.verify(map.archiveURL, offer: map.offer)
        }
        try NavigationMapRasterProbe.check(map.archiveURL)
        guard try NavigationMapArchive.fileStamp(map.archiveURL) == stamp else {
            throw NavigationMapFailure.integrity
        }
        if needsDigest { lastDigestCheck = (map.generation, stamp) }
        return stamp
    }

    enum SelectionFailure: Error {
        case archiveUnavailable
    }

    func setActive(
        _ map: InstalledNavigationMap?, replacing previous: NavigationMapSelection,
        matching preparedStamp: NavigationMapArchive.FileStamp?
    ) async throws {
        do {
            if let map, try await checkReadable(map) != preparedStamp {
                throw SelectionFailure.archiveUnavailable
            }
        } catch {
            throw SelectionFailure.archiveUnavailable
        }

        // Reopen the receipt after validation can suspend so any transfer mutations survive.
        var receipt = try readReceipt()
        guard receipt.active == previous else { throw NavigationMapFailure.installation }
        if let map {
            guard receipt.installed.contains(where: { $0.generation == map.generation }),
                  receipt.redownloads?.contains(map.offer.id) != true,
                  (try? NavigationMapArchive.fileStamp(map.archiveURL)) == preparedStamp else {
                throw SelectionFailure.archiveUnavailable
            }
            receipt.active = .installed(generation: map.generation)
        } else {
            receipt.active = .bundledNorth
        }
        try save(receipt)
    }

    func fallBack(from selection: NavigationMapSelection, unavailable id: NavigationMapID?) throws {
        var receipt = try readReceipt()
        guard receipt.active == selection else { return }
        receipt.active = .bundledNorth
        if let id { receipt.redownloads = (receipt.redownloads ?? []).union([id]) }
        try save(receipt)
    }

    func reserve(_ operation: NavigationMapOperation) throws -> Bool {
        var receipt = try readReceipt()
        guard receipt.pending == nil, !receipt.installed.contains(where: { $0.generation == operation.id }) else {
            return false
        }
        let metadataReserve: Int64 = 2 * 1024 * 1024
        if let capacity = availableCapacity(paths.root), capacity < operation.artifact.bytes + metadataReserve {
            receipt.lastFailure = NavigationMapRecordedFailure(operation: operation, failure: .storage)
            // The existing receipt still protects inventory if the volume cannot record this attempt.
            try? save(receipt)
            throw NavigationMapFailure.storage
        }
        receipt.pending = operation
        receipt.lastFailure = nil
        try save(receipt)
        return true
    }

    func verificationInput(for operation: NavigationMapOperation) throws -> URL? {
        guard try pending() == operation else { return nil }
        for url in [paths.staged(operation), paths.staged(operation.id), paths.archive(operation.id)] {
            // Opening checks protected-data access as well as existence.
            do {
                let file = try FileHandle(forReadingFrom: url)
                try file.close()
                return url
            } catch let error as CocoaError where [.fileNoSuchFile, .fileReadNoSuchFile].contains(error.code) {
                continue
            }
        }
        return nil
    }

    func commit(
        _ operation: NavigationMapOperation, offer: NavigationMapOffer, verified: VerifiedNavigationMapArchive
    ) throws -> InstalledNavigationMap? {
        var receipt = try readReceipt()
        guard receipt.pending == operation, operation.artifact == NavigationMapArtifactPin(offer) else { return nil }
        let archive = paths.archive(operation.id)
        let source = verified.url
        // A relaunched operation may already have performed the rename before its receipt committed.
        guard verified.artifact == operation.artifact,
              [paths.staged(operation), paths.staged(operation.id), archive].contains(source),
              try NavigationMapArchive.inspect(source, offer: offer) == verified.modified else {
            throw NavigationMapFailure.integrity
        }
        try NavigationMapRasterProbe.check(source)
        let previous = receipt.installed.first { $0.artifact.id == offer.id }
        if source != archive { try paths.takeCustody(of: source, at: archive) }
        do {
            try paths.protect(archive)
            try excludeFromBackup(archive)
            receipt.installed.removeAll { $0.artifact.id == offer.id }
            receipt.installed.append(Record(
                artifact: operation.artifact, generation: operation.id, verifiedModificationDate: verified.modified
            ))
            receipt.pending = nil
            receipt.unavailableReleaseOperationID = nil
            receipt.redownloads?.remove(offer.id)
            try save(receipt)
        } catch {
            // Keep an interrupted operation recoverable while iOS is protecting its data.
            if (error as? CocoaError)?.code != .fileWriteNoPermission {
                try? FileManager.default.removeItem(at: archive)
            }
            throw error
        }
        if let previous, receipt.active != .installed(generation: previous.generation) {
            try? FileManager.default.removeItem(at: paths.archive(previous.generation))
        }
        return InstalledNavigationMap(offer: offer, generation: operation.id, archiveURL: archive)
    }

    func abandon(_ operation: NavigationMapOperation, failure: NavigationMapFailure? = nil) throws -> Bool {
        var receipt = try readReceipt()
        guard receipt.pending == operation else { return false }
        receipt.pending = nil
        receipt.lastFailure = failure.map { NavigationMapRecordedFailure(operation: operation, failure: $0) }
        if failure == .releaseUnavailable { receipt.unavailableReleaseOperationID = operation.id }
        try save(receipt)
        discardStaged(operation)
        try? FileManager.default.removeItem(at: paths.staged(operation.id))
        try? FileManager.default.removeItem(at: paths.archive(operation.id))
        return true
    }

    func discardStaged(_ operation: NavigationMapOperation) {
        try? FileManager.default.removeItem(at: paths.staged(operation))
    }

    func cleanOrphans() throws {
        let receipt = try readReceipt()
        let pending = receipt.pending
        let staged = pending.map { Set([paths.staged($0), paths.staged($0.id)]) } ?? []
        var archives = Set(receipt.installed.map { paths.archive($0.generation) })
        if let pending { archives.insert(paths.archive(pending.id)) }
        if case let .installed(generation) = receipt.active { archives.insert(paths.archive(generation)) }
        try clean(paths.stagedDirectory, retaining: staged)
        try clean(paths.archivesDirectory, retaining: archives)
    }

    private func clean(_ directory: URL, retaining urls: Set<URL>) throws {
        let contents = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        let retainedNames = Set(urls.map(\.lastPathComponent))
        for url in contents where url.pathExtension == "pmtiles" && !retainedNames.contains(url.lastPathComponent) {
            let name = url.deletingPathExtension().lastPathComponent
            if UUID(uuidString: String(name.prefix(36))) != nil {
                try? FileManager.default.removeItem(at: url)
            }
        }
    }

    private func readReceipt() throws -> Receipt {
        try beforeReceiptRead()
        do {
            let file = try FileHandle(forReadingFrom: receiptURL)
            defer { try? file.close() }
            let limit = 64 * 1024
            guard let data = try file.read(upToCount: limit + 1), data.count <= limit,
                  let receipt = try? JSONDecoder().decode(Receipt.self, from: data), receipt.schema == 1 else {
                throw ReadError.unreadableReceipt
            }
            return receipt
        } catch let error as CocoaError where [.fileNoSuchFile, .fileReadNoSuchFile].contains(error.code) {
            return Receipt()
        }
    }

    private func save(_ receipt: Receipt) throws {
        try beforeReceiptWrite(receiptURL)
        try JSONEncoder().encode(receipt).write(
            to: receiptURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        )
    }

    private func excludeFromBackup(_ url: URL) throws {
        var destination = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try destination.setResourceValues(values)
    }
}
