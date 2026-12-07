import Darwin
import Foundation
import MapLibre
import Synchronization
import Testing
@testable import NavigationFlight

@MainActor
struct NavigationMapLibraryTests {
    @Test func onlyCurrentRendererAcknowledgementPersistsAndRestoresSelection() async throws {
        let harness = try Harness()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        let compact = try await install(harness.compact, in: library, using: harness)
        let full = try await install(harness.full, in: library, using: harness)

        await library.selectMap(.installed(generation: compact.generation))
        let retired = try #require(library.selectionRequest)
        await library.selectMap(.installed(generation: full.generation))
        let current = try #require(library.selectionRequest)
        await library.finishMapSelection(retired, attached: true)
        #expect(library.activeSelection == .bundledNorth)
        #expect(try await harness.store.activeSelection() == .bundledNorth)

        await library.finishMapSelection(current, attached: true)
        await library.finishMapSelection(retired, attached: false)
        #expect(library.activeMap == full)
        #expect(library.selectionNotice == nil)
        #expect(try await harness.store.activeSelection() == .installed(generation: full.generation))

        let reopened = harness.library()
        reopened.activate()
        try await eventually { reopened.isReady }
        #expect(reopened.activeMap == full)
        #expect(reopened.selectableMaps == [compact, full])
    }

    @Test func rejectedCandidateAndReceiptFailureRetainPreviousMap() async throws {
        let rejectNextWrite = Mutex(false)
        let harness = try Harness { _ in
            if rejectNextWrite.withLock({ reject in defer { reject = false }; return reject }) {
                throw CocoaError(.fileWriteUnknown)
            }
        }
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        let compact = try await install(harness.compact, in: library, using: harness)
        let full = try await install(harness.full, in: library, using: harness)
        await library.selectMap(.installed(generation: compact.generation))
        await library.finishMapSelection(try #require(library.selectionRequest), attached: true)

        await library.selectMap(.installed(generation: full.generation))
        rejectNextWrite.withLock { $0 = true }
        await library.finishMapSelection(try #require(library.selectionRequest), attached: true)
        #expect(library.activeMap == compact)
        #expect(try await harness.store.activeSelection() == .installed(generation: compact.generation))

        var damaged = try Data(contentsOf: full.archiveURL)
        damaged[damaged.count - 1] ^= 1
        try damaged.write(to: full.archiveURL, options: .atomic)
        await library.selectMap(.installed(generation: full.generation))
        #expect(library.selectionRequest == nil)
        #expect(library.selectableMaps == [compact])
        #expect(library.activeMap == compact)
        #expect(library.selectionNotice == .rejected(attempted: full.offer.id.title, retained: compact.offer.id.title))
    }

    @Test(arguments: [true, false])
    func candidateChangedBeforeAcknowledgementDoesNotReplaceThePreviousMap(missing: Bool) async throws {
        let harness = try Harness()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        let compact = try await install(harness.compact, in: library, using: harness)
        let stamp = Date(timeIntervalSince1970: 1_000_000_000)
        let full = try await install(harness.full, in: library, using: harness, modified: stamp)
        await library.selectMap(.installed(generation: compact.generation))
        await library.finishMapSelection(try #require(library.selectionRequest), attached: true)

        await library.selectMap(.installed(generation: full.generation))
        let request = try #require(library.selectionRequest)
        if missing {
            try FileManager.default.removeItem(at: full.archiveURL)
        } else {
            try damageMetadata(of: full, retaining: stamp)
        }
        await library.finishMapSelection(request, attached: true)
        #expect(library.activeMap == compact)
        #expect(try await harness.store.activeSelection() == .installed(generation: compact.generation))
        #expect(library.selectableMaps == [compact])
        #expect(library.selectionNotice == .rejected(attempted: full.offer.id.title, retained: compact.offer.id.title))
    }

    @Test func rendererFaultDetectsDamageOutsideTheReadinessSampleEvenWithUnchangedModificationDate() async throws {
        let harness = try Harness()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        let stamp = Date(timeIntervalSince1970: 1_000_000_000)
        let map = try await install(harness.full, in: library, using: harness, modified: stamp)

        await library.selectMap(.installed(generation: map.generation))
        await library.finishMapSelection(try #require(library.selectionRequest), attached: true)
        await library.checkActiveArchive(map, rendererFault: true)
        #expect(library.activeMap == map)

        try damageMetadata(of: map, retaining: stamp)
        await library.checkActiveArchive(map, rendererFault: true)

        #expect(library.activeSelection == .bundledNorth)
        #expect(library.selectionNotice == .unavailable(map.offer.id))
        #expect(try await harness.store.activeSelection() == .bundledNorth)
    }

    @Test(arguments: [true, false])
    func unavailableActiveMapFallsBackAndRequiresSeparateSelectionAfterRedownload(cold: Bool) async throws {
        let harness = try Harness()
        let original = harness.library()
        original.activate()
        try await eventually { original.isReady }
        let full = try await install(harness.full, in: original, using: harness)
        await original.selectMap(.installed(generation: full.generation))
        await original.finishMapSelection(try #require(original.selectionRequest), attached: true)
        try FileManager.default.removeItem(at: full.archiveURL)

        let library: NavigationMapLibrary
        let transport = cold ? Transport() : harness.transport
        if cold {
            library = harness.library(transport: transport)
            library.activate()
            try await eventually { library.isReady }
        } else {
            library = original
            await library.checkActiveArchive(full)
        }
        #expect(library.activeSelection == .bundledNorth)
        #expect(try await harness.store.activeSelection() == .bundledNorth)
        #expect(library.selectableMaps.isEmpty)
        #expect(library.selectionNotice == .unavailable(full.offer.id))
        #expect(library.redownloads == [full.offer.id])

        let redownload = try await install(harness.full, in: library, using: harness, transport: transport)
        #expect(redownload.generation != full.generation)
        #expect(library.activeSelection == .bundledNorth)
        #expect(library.redownloads.isEmpty)

        await library.selectMap(.installed(generation: redownload.generation))
        await library.finishMapSelection(try #require(library.selectionRequest), attached: true)
        #expect(library.activeMap == redownload)
        #expect(try await harness.store.activeSelection() == .installed(generation: redownload.generation))
    }

    @Test func hostFailureDuringRedownloadRestoresBothRecoveryStatesAndKeepsTheChosenMap() async throws {
        let harness = try Harness()
        let original = harness.library()
        original.activate()
        try await eventually { original.isReady }
        let compact = try await install(harness.compact, in: original, using: harness)
        let full = try await install(harness.full, in: original, using: harness)

        await original.selectMap(.installed(generation: full.generation))
        await original.finishMapSelection(try #require(original.selectionRequest), attached: true)
        try FileManager.default.removeItem(at: full.archiveURL)
        await original.checkActiveArchive(full)
        await original.selectMap(.installed(generation: compact.generation))
        await original.finishMapSelection(try #require(original.selectionRequest), attached: true)

        await original.confirm(full.offer.id)
        let failed = try #require(harness.transport.starts.last)
        harness.transport.emit(.failed(failed, .releaseUnavailable))
        try await eventually { original.releaseUnavailable }

        let retryTransport = Transport()
        let reopened = harness.library(transport: retryTransport)
        reopened.activate()
        try await eventually { reopened.isReady }
        #expect(reopened.activeMap == compact)
        #expect(reopened.redownloads == [full.offer.id])
        #expect(reopened.releaseUnavailable)
        #expect(reopened.transfer == .failed(full.offer, .releaseUnavailable))

        let restored = try await install(full.offer, in: reopened, using: harness, transport: retryTransport)
        #expect(reopened.activeMap == compact)
        #expect(reopened.selectableMaps == [compact, restored])
        #expect(reopened.redownloads.isEmpty)
        #expect(!reopened.releaseUnavailable)
        #expect(try await harness.store.savedSelection().redownloads.isEmpty)
        #expect(try await harness.store.unavailableReleaseOperationID() == nil)
    }

    private func damageMetadata(of map: InstalledNavigationMap, retaining stamp: Date) throws {
        let previousFile = try NavigationMapArchive.fileStamp(map.archiveURL)
        let handle = try FileHandle(forUpdating: map.archiveURL)
        defer { try? handle.close() }
        try handle.seek(toOffset: 24)
        let directoryBytes = try handle.read(upToCount: 8)
        let location = try #require(directoryBytes)
        let offset = location.withUnsafeBytes {
            UInt64(littleEndian: $0.loadUnaligned(as: UInt64.self))
        }
        try handle.seek(toOffset: offset)
        let metadataBytes = try handle.read(upToCount: 1)
        let byte = try #require(metadataBytes?.first)
        try handle.seek(toOffset: offset)
        try handle.write(contentsOf: Data([byte ^ 1]))
        try FileManager.default.setAttributes([.modificationDate: stamp], ofItemAtPath: map.archiveURL.path)
        let writtenFile = try NavigationMapArchive.fileStamp(map.archiveURL)
        #expect(writtenFile.inode == previousFile.inode)
        #expect(writtenFile != previousFile)
        #expect(try NavigationMapArchive.inspect(map.archiveURL, offer: map.offer) == stamp)
        try NavigationMapRasterProbe.check(map.archiveURL)
    }

    private func install(
        _ offer: NavigationMapOffer, in library: NavigationMapLibrary, using harness: Harness,
        transport: Transport? = nil, modified: Date? = nil
    ) async throws -> InstalledNavigationMap {
        let transport = transport ?? harness.transport
        await library.confirm(offer.id)
        let operation = try #require(transport.starts.last)
        let data = NavigationMapTestArchive.payload(detail: offer.id.detail)
        let staged = harness.paths.staged(operation)
        try data.write(to: staged)
        if let modified {
            try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: staged.path)
        }
        transport.emit(.staged(operation))
        try await eventually { library.installed.contains { $0.generation == operation.id } }
        return try #require(library.installed.first { $0.generation == operation.id })
    }

    @Test func oneReservationCancelRejectsLateFileAndRetryInstallsOffline() async throws {
        let harness = try Harness()
        let offer = harness.compact
        let gate = TestGate()
        let library = harness.library { url, offer in
            await gate.wait()
            return try await NavigationMapArchive.verify(url, offer: offer)
        }
        library.activate()
        try await eventually { library.isReady }
        #expect(harness.transport.starts.isEmpty)

        async let first: Void = library.confirm(offer.id)
        async let second: Void = library.confirm(offer.id)
        _ = await (first, second)
        let canceled = try #require(harness.transport.starts.first)
        #expect(harness.transport.starts.count == 1)
        #expect(try await harness.store.pending() == canceled)
        harness.transport.emit(.progress(canceled, 250))
        try await eventually { library.transfer == .downloading(offer, 250) }
        #expect(!library.canDownload(harness.full.id))
        #expect(library.installed.isEmpty)

        library.cancel()
        try await eventually { library.transfer == .canceled(offer) }
        #expect(try await harness.store.pending() == nil)
        #expect(harness.transport.canceled == [canceled.id])
        try harness.stage(canceled, data: NavigationMapTestArchive.payload(detail: .compact))
        try await eventually { !FileManager.default.fileExists(atPath: harness.paths.staged(canceled).path) }
        #expect(library.installed.isEmpty)

        await library.confirm(offer.id)
        let retry = try #require(harness.transport.starts.last)
        #expect(retry.id != canceled.id)
        try harness.stage(retry, data: NavigationMapTestArchive.payload(detail: .compact))
        try await eventually { library.transfer == .verifying(offer) }
        #expect(try await harness.store.installed(catalog: harness.catalog).isEmpty)
        #expect(library.installed.isEmpty)
        await gate.open()
        try await eventually { library.installed.count == 1 }
        let installed = try #require(library.installed.first)
        #expect(installed.generation == retry.id)
        #expect(installed.offer.sha256 == "d139cce52b026884627be6ef7e5faf47f53fc6650c155d5202c9c8757b91505c")
        #expect(library.activeSelection == .bundledNorth)
        #expect(try Data(contentsOf: installed.archiveURL) == NavigationMapTestArchive.payload(detail: .compact))

        let reopened = NavigationMapArchiveStore(paths: harness.paths)
        #expect(try await reopened.installed(catalog: harness.catalog) == [installed])
        #expect(try await reopened.activeSelection() == .bundledNorth)
        #expect(try await reopened.pending() == nil)
    }

    @Test func retryWaitsUntilTheOriginalSystemTaskHasBeenCanceled() async throws {
        let harness = try Harness()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.compact.id)
        let original = try #require(harness.transport.starts.first)
        let gate = TestGate()
        var cancellationRequested = false
        harness.transport.beforeCancel = {
            cancellationRequested = true
            await gate.wait()
        }

        library.cancel()
        try await eventually { cancellationRequested }
        #expect(try await harness.store.pending() == nil)
        #expect(!library.canDownload(harness.compact.id))
        await library.confirm(harness.compact.id)
        #expect(harness.transport.starts == [original])

        await gate.open()
        try await eventually { library.transfer == .canceled(harness.compact) }
        #expect(harness.transport.canceled == [original.id])
        await library.confirm(harness.compact.id)
        #expect(harness.transport.starts.count == 2)
    }

    @Test func installsBothSouthVariantsWithoutChangingActiveSelection() async throws {
        let harness = try Harness()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        for offer in [harness.compact, harness.full] {
            await library.confirm(offer.id)
            let operation = try #require(harness.transport.starts.last)
            try harness.stage(operation, data: NavigationMapTestArchive.payload(detail: offer.id.detail))
            try await eventually { library.installed.contains { $0.offer.id == offer.id } }
        }

        let reopened = NavigationMapArchiveStore(paths: harness.paths)
        let records = try await reopened.installed(catalog: harness.catalog)
        #expect(records.map(\.offer.id) == [harness.compact.id, harness.full.id])
        #expect(Set(records.map(\.generation)).count == 2)
        #expect(try await reopened.activeSelection() == .bundledNorth)
    }

    @Test(arguments: [-1, 1, 0, 2])
    func failedVerificationKeepsPreviouslyInstalledMap(difference: Int) async throws {
        let harness = try Harness()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }

        await library.confirm(harness.compact.id)
        let compact = try #require(harness.transport.starts.last)
        try harness.stage(compact, data: NavigationMapTestArchive.payload(detail: .compact))
        try await eventually { library.installed.count == 1 }
        let installed = library.installed

        await library.confirm(harness.full.id)
        let full = try #require(harness.transport.starts.last)
        var damaged = NavigationMapTestArchive.payload(detail: .full)
        switch difference {
        case -1: damaged.removeLast()
        case 1: damaged.append(0)
        case 2: damaged[0] = 0
        default: damaged[damaged.count - 1] ^= 1
        }
        try harness.stage(full, data: damaged)
        try await eventually { library.canDownload(harness.full.id) && library.transfer == .failed(harness.full, .integrity) }
        #expect(library.installed == installed)
        #expect(try await harness.store.installed(catalog: harness.catalog) == installed)
        #expect(!FileManager.default.fileExists(atPath: harness.paths.staged(full).path))
    }

    @Test func receiptWriteFailureDiscardsTheUncommittedGeneration() async throws {
        let rejectNextWrite = Mutex(false)
        let harness = try Harness { _ in
            if rejectNextWrite.withLock({ reject in defer { reject = false }; return reject }) {
                throw CocoaError(.fileWriteUnknown)
            }
        }
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }

        await library.confirm(harness.full.id)
        let operation = try #require(harness.transport.starts.last)
        rejectNextWrite.withLock { $0 = true }
        try harness.stage(operation, data: NavigationMapTestArchive.payload(detail: .full))
        try await eventually { library.canDownload(harness.full.id) && library.transfer == .failed(harness.full, .installation) }

        #expect(try await harness.store.installed(catalog: harness.catalog).isEmpty)
        #expect(try await harness.store.pending() == nil)
        #expect(!FileManager.default.fileExists(atPath: harness.paths.archive(operation.id).path))
    }

    @Test func relaunchRestoresMatchingTransferAndDiscardsUnknownTasks() async throws {
        let harness = try Harness()
        let offer = harness.full
        try await harness.store.prepare()
        let operation = NavigationMapOperation(offer: offer)
        #expect(try await harness.store.reserve(operation))
        harness.transport.existing = [
            .init(taskID: 1, operationID: operation.id, url: offer.url, bytes: 500),
            .init(taskID: 2, operationID: UUID(), url: offer.url, bytes: 900),
        ]
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }

        #expect(library.transfer == .downloading(offer, 500))
        #expect(harness.transport.starts.isEmpty)
        #expect(harness.transport.canceledTasks == [2])
    }

    @Test(arguments: ["legacy-staging", "staging", "archive", "missing"])
    func relaunchCommitsOnlyCompletePendingFiles(location: String) async throws {
        let harness = try Harness()
        let offer = harness.full
        try await harness.store.prepare()
        let operation = NavigationMapOperation(offer: offer)
        #expect(try await harness.store.reserve(operation))
        let data = NavigationMapTestArchive.payload(detail: .full)
        switch location {
        case "legacy-staging": try data.write(to: harness.paths.staged(operation.id))
        case "staging": try data.write(to: harness.paths.staged(operation))
        case "archive": try data.write(to: harness.paths.archive(operation.id))
        default: break
        }
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }

        if location != "missing" {
            try await eventually { library.installed.count == 1 }
            #expect(library.installed.first?.generation == operation.id)
        } else {
            try await eventually { library.transfer == .failed(offer, .interrupted) }
            #expect(try await harness.store.pending() == nil)
        }
        #expect(harness.transport.starts.isEmpty)
    }

    @Test func backgroundCompletionFollowsDurableEventHandoff() async throws {
        let harness = try Harness()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.full.id)
        let operation = try #require(harness.transport.starts.last)
        var completions = 0
        library.onBackgroundEvents { completions += 1 }
        #expect(completions == 0)
        harness.transport.emit(.failed(operation, .connection))
        harness.transport.emit(.finishedEvents)
        try await eventually { completions == 1 }

        #expect(library.transfer == .failed(harness.full, .connection))
        #expect(try await harness.store.pending() == nil)
    }

    @Test func backgroundCompletionWaitsForTerminalReceiptWrite() async throws {
        let failReceiptWrite = Mutex(false)
        let harness = try Harness { _ in
            if failReceiptWrite.withLock({ $0 }) { throw CocoaError(.fileWriteNoPermission) }
        }
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.full.id)
        let operation = try #require(harness.transport.starts.last)
        var completions = 0
        library.onBackgroundEvents { completions += 1 }
        failReceiptWrite.withLock { $0 = true }
        harness.transport.emit(.failed(operation, .connection))
        harness.transport.emit(.finishedEvents)
        try await eventually { library.storageUnavailable && library.transfer == .failed(harness.full, .connection) }

        #expect(completions == 0)
        #expect(try await harness.store.pending() == operation)
        failReceiptWrite.withLock { $0 = false }
        library.onProtectedDataAvailable()
        try await eventually { completions == 1 }
        let reopened = NavigationMapArchiveStore(paths: harness.paths)
        #expect(try await reopened.pending() == nil)
        let recorded = try #require(try await reopened.lastFailure())
        #expect(recorded.operation == operation)
        #expect(recorded.failure == .connection)
        #expect(library.canDownload(harness.full.id))
    }

    @Test func drainedBackgroundHandlerStillWaitsForKnownTerminalAfterGrace() async throws {
        let failReceiptWrite = Mutex(false)
        let harness = try Harness { _ in
            if failReceiptWrite.withLock({ $0 }) { throw CocoaError(.fileWriteOutOfSpace) }
        }
        let library = harness.library(backgroundHandoffGrace: .milliseconds(25))
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.full.id)
        let operation = try #require(harness.transport.starts.last)
        var completions = 0
        library.onBackgroundEvents { completions += 1 }
        failReceiptWrite.withLock { $0 = true }
        harness.transport.emit(.failed(operation, .connection))
        try await eventually { library.storageUnavailable }
        #expect(completions == 0)
        harness.transport.emit(.finishedEvents)
        try await Task.sleep(for: .milliseconds(75))
        #expect(completions == 0)
        #expect(try await harness.store.pending() == operation)

        failReceiptWrite.withLock { $0 = false }
        library.onProtectedDataAvailable()
        try await eventually { completions == 1 }
        #expect(try await harness.store.pending() == nil)
        #expect(library.canDownload(harness.full.id))
        let relaunched = harness.library(transport: Transport())
        relaunched.activate()
        try await eventually { relaunched.isReady }
        #expect(relaunched.transfer == .failed(harness.full, .connection))
        #expect(completions == 1)
    }

    @Test func unknownReceiptDoesNotStrandDrainedBackgroundHandler() async throws {
        let harness = try Harness()
        try await harness.store.prepare()
        let receipt = harness.paths.root.appending(path: "receipt.json")
        let futureReceipt = Data(#"{"schema":2}"#.utf8)
        try futureReceipt.write(to: receipt)
        let library = harness.library(backgroundHandoffGrace: .milliseconds(25))
        var completions = 0
        library.onBackgroundEvents { completions += 1 }
        try await eventually { library.storageUnavailable }
        #expect(completions == 0)
        harness.transport.emit(.finishedEvents)
        try await eventually { completions == 1 }
        #expect(try Data(contentsOf: receipt) == futureReceipt)
        #expect(harness.transport.starts.isEmpty)
    }

    @Test(arguments: [true, false])
    func backgroundRelaunchWaitsForCallbacksWithoutALiveTask(receivesFile: Bool) async throws {
        let harness = try Harness()
        let offer = harness.full
        try await harness.store.prepare()
        let operation = NavigationMapOperation(offer: offer)
        #expect(try await harness.store.reserve(operation))
        let library = harness.library()
        var completions = 0
        library.onBackgroundEvents { completions += 1 }
        try await eventually { library.isReady }

        #expect(try await harness.store.pending() == operation)
        #expect(completions == 0)
        if receivesFile {
            try harness.stage(operation, data: NavigationMapTestArchive.payload(detail: .full))
        }
        harness.transport.emit(.finishedEvents)
        try await eventually { completions == 1 }

        if receivesFile {
            try await eventually { library.installed.first?.generation == operation.id }
        } else {
            #expect(library.transfer == .failed(offer, .interrupted))
        }
        #expect(try await harness.store.pending() == nil)
        #expect(harness.transport.starts.isEmpty)
    }

    @Test(arguments: [true, false])
    func verificationPermissionFailureWaitsOnlyForProtectedData(initiallyLocked: Bool) async throws {
        let harness = try Harness()
        let offer = harness.full
        let attempts = Mutex(0)
        var protectedDataAvailable = !initiallyLocked
        let library = harness.library(protectedDataAvailable: { protectedDataAvailable }) { url, offer in
            let attempt = attempts.withLock { count in
                count += 1
                return count
            }
            if attempt == 1 { throw CocoaError(.fileReadNoPermission) }
            return try await NavigationMapArchive.verify(url, offer: offer)
        }
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(offer.id)
        let operation = try #require(harness.transport.starts.last)
        try harness.stage(operation, data: NavigationMapTestArchive.payload(detail: .full))
        if initiallyLocked {
            try await eventually { attempts.withLock { $0 } == 1 }
            #expect(library.transfer == .verifying(offer))
            #expect(try await harness.store.pending() == operation)
            protectedDataAvailable = true
            try await eventually {
                library.onProtectedDataAvailable()
                return library.installed.first?.generation == operation.id
            }
        } else {
            try await eventually { library.transfer == .failed(offer, .installation) }
            #expect(library.canDownload(offer.id))
            #expect(try await harness.store.pending() == nil)
        }
    }

    @Test func cancelsDurablyBeforeRejectingDuplicateAndLateCallbacksAfterRelaunch() async throws {
        let harness = try Harness()
        let offer = harness.full
        let previous = try await harness.installPreviousMap()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(offer.id)
        let canceled = try #require(harness.transport.starts.first)
        library.cancel()
        try await eventually { library.transfer == .canceled(offer) }
        let recorded = try #require(try await harness.store.lastFailure())
        #expect(recorded.operation == canceled)
        #expect(recorded.failure == .canceled)

        let resumedTransport = Transport()
        let resumed = harness.library(transport: resumedTransport)
        resumed.activate()
        try await eventually { resumed.isReady }
        #expect(resumed.transfer == .canceled(offer))
        #expect(resumed.installed == [previous])
        await resumed.confirm(offer.id)
        let retry = try #require(resumedTransport.starts.first)
        #expect(retry.artifact == canceled.artifact)
        #expect(retry.id != canceled.id)

        let wrongOffer = NavigationMapOperation(id: retry.id, offer: harness.compact)
        let bytes = NavigationMapTestArchive.payload(detail: .full)
        try bytes.write(to: harness.paths.staged(canceled))
        try bytes.write(to: harness.paths.staged(wrongOffer))
        resumedTransport.emit(.failed(canceled, .connection))
        resumedTransport.emit(.staged(canceled))
        resumedTransport.emit(.staged(wrongOffer))
        resumedTransport.emit(.failed(wrongOffer, .integrity))
        resumedTransport.emit(.progress(retry, 250))
        try await eventually { resumed.transfer == .downloading(offer, 250) }
        #expect(!FileManager.default.fileExists(atPath: harness.paths.staged(canceled).path))
        #expect(!FileManager.default.fileExists(atPath: harness.paths.staged(wrongOffer).path))

        try bytes.write(to: harness.paths.staged(retry))
        resumedTransport.emit(.staged(retry))
        resumedTransport.emit(.staged(retry))
        resumedTransport.emit(.failed(retry, .connection))
        try await eventually { resumed.installed.count == 2 }
        #expect(try await harness.store.installed(catalog: harness.catalog).map(\.generation) == [previous.generation, retry.id])
        #expect(try await harness.store.lastFailure() == nil)
    }

    @Test func storagePreflightRecordsTheOfferWithoutStartingATask() async throws {
        let capacity = Mutex<Int64>(Int64.max)
        let harness = try Harness(availableCapacity: { _ in capacity.withLock { $0 } })
        let previous = try await harness.installPreviousMap()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        capacity.withLock { $0 = 0 }
        await library.confirm(harness.full.id)
        let recorded = try #require(try await harness.store.lastFailure())
        #expect(recorded.operation.artifact == NavigationMapArtifactPin(harness.full))
        #expect(recorded.failure == .storage)
        #expect(library.transfer == .failed(harness.full, .storage))
        #expect(harness.transport.starts.isEmpty)
        #expect(try await harness.store.pending() == nil)

        capacity.withLock { $0 = Int64.max }
        await library.confirm(harness.full.id)
        let retry = try #require(harness.transport.starts.first)
        #expect(retry.id != recorded.operation.id)
        #expect(retry.artifact == recorded.operation.artifact)
        try harness.stage(retry, data: NavigationMapTestArchive.payload(detail: .full))
        try await eventually { library.installed.count == 2 }
        #expect(library.installed.contains(previous))
    }

    @Test(arguments: [NavigationMapFailure.connection, .response, .storage, .installation])
    func terminalFailureRetainsActiveMapAndKeepsFirstReasonOnRelaunch(failure: NavigationMapFailure) async throws {
        let harness = try Harness()
        let previous = try await harness.installPreviousMap(makeActive: true)
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.full.id)
        let operation = try #require(harness.transport.starts.first)
        var delivered = false
        library.onBackgroundEvents { delivered = true }
        harness.transport.emit(.failed(operation, failure))
        harness.transport.emit(.failed(operation, .interrupted))
        harness.transport.emit(.finishedEvents)
        try await eventually { delivered }
        #expect(library.transfer == .failed(harness.full, failure))
        let recorded = try #require(try await harness.store.lastFailure())
        #expect(recorded.operation == operation)
        #expect(recorded.failure == failure)
        let relaunched = harness.library(transport: Transport())
        relaunched.activate()
        try await eventually { relaunched.isReady }
        #expect(relaunched.transfer == .failed(harness.full, failure))
        #expect(relaunched.installed == [previous])
        #expect(relaunched.activeSelection == .installed(generation: previous.generation))
    }

    @Test func earlyTerminalIsKeptWhileProtectedReceiptIsUnavailable() async throws {
        let locked = Mutex(false)
        let harness = try Harness(beforeRead: {
            if locked.withLock({ $0 }) { throw CocoaError(.fileReadNoPermission) }
        })
        try await harness.store.prepare()
        let operation = NavigationMapOperation(offer: harness.full)
        #expect(try await harness.store.reserve(operation))
        locked.withLock { $0 = true }
        let library = harness.library(protectedDataAvailable: { !locked.withLock { $0 } })
        var completions = 0
        library.onBackgroundEvents { completions += 1 }
        try await eventually { library.storageUnavailable }
        harness.transport.emit(.failed(operation, .connection))
        harness.transport.emit(.finishedEvents)
        locked.withLock { $0 = false }
        library.onProtectedDataAvailable()
        try await eventually { completions == 1 }
        #expect(library.transfer == .failed(harness.full, .connection))
        let recorded = try #require(try await harness.store.lastFailure())
        #expect(recorded.operation == operation)
        #expect(recorded.failure == .connection)
        #expect(try await harness.store.pending() == nil)
    }

    @Test func hostProbeFailureAndSuccessKeepThePinnedOfferAndOfflineInventory() async throws {
        let harness = try Harness()
        let previous = try await harness.installPreviousMap()
        let failures = Mutex(1)
        let library = harness.library(checkRelease: {
            let shouldFail = failures.withLock { count in defer { count -= 1 }; return count > 0 }
            if shouldFail { throw NavigationMapFailure.releaseUnavailable }
        })
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.full.id)
        let failed = try #require(harness.transport.starts.first)
        harness.transport.emit(.failed(failed, .releaseUnavailable))
        try await eventually { library.releaseUnavailable }
        #expect(try await harness.store.unavailableReleaseOperationID() == failed.id)
        await library.retryReleaseCheck()
        #expect(library.releaseUnavailable)
        #expect(library.installed == [previous])
        await library.retryReleaseCheck()
        #expect(!library.releaseUnavailable)
        #expect(library.catalog[harness.full.id] == harness.full)

        let relaunched = harness.library(transport: Transport())
        relaunched.activate()
        try await eventually { relaunched.isReady }
        #expect(!relaunched.releaseUnavailable)
        #expect(relaunched.transfer == .failed(harness.full, .releaseUnavailable))
        #expect(relaunched.installed == [previous])
    }

    @Test func diskExhaustionDuringCommitDiscardsOnlyTheUncommittedArchive() async throws {
        let failCommit = Mutex(false)
        let harness = try Harness { _ in
            let fail = failCommit.withLock { value in defer { value = false }; return value }
            if fail { throw NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC)) }
        }
        let previous = try await harness.installPreviousMap(makeActive: true)
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }

        await library.confirm(harness.full.id)
        let operation = try #require(harness.transport.starts.first)
        failCommit.withLock { $0 = true }
        try harness.stage(operation, data: NavigationMapTestArchive.payload(detail: .full))
        try await eventually { library.transfer == .failed(harness.full, .storage) }
        #expect(library.installed == [previous])
        #expect(library.activeSelection == .installed(generation: previous.generation))
        #expect(!FileManager.default.fileExists(atPath: harness.paths.archive(operation.id).path))
        #expect(try await harness.store.installed(catalog: harness.catalog) == [previous])
    }

    @Test func confirmedRetryFinishesTheOldTerminalRecordBeforeStartingAFreshTask() async throws {
        let failWrite = Mutex(false)
        let harness = try Harness { _ in
            if failWrite.withLock({ $0 }) { throw CocoaError(.fileWriteOutOfSpace) }
        }
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.full.id)
        let first = try #require(harness.transport.starts.first)
        failWrite.withLock { $0 = true }
        harness.transport.emit(.failed(first, .connection))
        try await eventually { library.storageUnavailable && library.transfer == .failed(harness.full, .connection) }
        #expect(try await harness.store.pending() == first)
        #expect(library.canDownload(harness.full.id))
        #expect(!library.canDownload(harness.compact.id))
        await library.confirm(harness.full.id)
        #expect(harness.transport.starts == [first])

        failWrite.withLock { $0 = false }
        await library.confirm(harness.full.id)
        let retry = try #require(harness.transport.starts.last)
        #expect(retry.id != first.id)
        #expect(retry.artifact == first.artifact)
        #expect(try await harness.store.pending() == retry)
        #expect(harness.transport.canceled == [first.id])
    }

    @Test func failedArchiveMovePreservesInstalledGeneration() async throws {
        let harness = try Harness()
        let previous = try await harness.installPreviousMap(makeActive: true)
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.full.id)
        let operation = try #require(harness.transport.starts.first)
        try Data("conflicting uncommitted file".utf8).write(to: harness.paths.archive(operation.id))
        try harness.stage(operation, data: NavigationMapTestArchive.payload(detail: .full))
        try await eventually { library.transfer == .failed(harness.full, .installation) }
        #expect(library.installed == [previous])
        #expect(library.activeSelection == .installed(generation: previous.generation))
        #expect(try await harness.store.pending() == nil)
        #expect(!FileManager.default.fileExists(atPath: harness.paths.archive(operation.id).path))
    }

    @Test func foregroundRestoreAcceptsMatchingFileAfterTheTaskDisappears() async throws {
        let harness = try Harness()
        try await harness.store.prepare()
        let operation = NavigationMapOperation(offer: harness.full)
        #expect(try await harness.store.reserve(operation))

        // A foreground re-entry has no UIKit background completion registration.
        let library = harness.library(foregroundRestoreGrace: .seconds(1))
        library.activate()
        try await eventually { library.isReady && library.transfer == .preparing(harness.full) }
        try harness.stage(operation, data: NavigationMapTestArchive.payload(detail: .full))
        try await eventually { library.installed.first?.generation == operation.id }
        #expect(harness.transport.starts.isEmpty)
        #expect(try await harness.store.lastFailure() == nil)
    }

    @Test func lateUIKitRegistrationTakesOverTheForegroundAbsenceDecision() async throws {
        let checkingAfterRegistration = Mutex(false)
        let reopenedReceipt = Mutex(false)
        let harness = try Harness(beforeRead: {
            if checkingAfterRegistration.withLock({ $0 }) {
                reopenedReceipt.withLock { $0 = true }
            }
        })
        let operation = NavigationMapOperation(offer: harness.full)
        try await harness.store.prepare()
        #expect(try await harness.store.reserve(operation))

        let secondSnapshot = TestGate()
        var snapshots = 0
        harness.transport.afterTasksSnapshot = {
            snapshots += 1
            if snapshots == 2 {
                await secondSnapshot.wait()
                checkingAfterRegistration.withLock { $0 = true }
            }
        }
        let library = harness.library()
        library.activate()
        try await eventually { snapshots == 2 }

        var completions = 0
        library.onBackgroundEvents { completions += 1 }
        await secondSnapshot.open()
        try await eventually { reopenedReceipt.withLock { $0 } }
        // Leave the recheck empty before delivering UIKit’s staged-file event.
        try await Task.sleep(for: .milliseconds(75))
        #expect(try await harness.store.pending() == operation)
        #expect(completions == 0)

        try harness.stage(operation, data: NavigationMapTestArchive.payload(detail: .full))
        harness.transport.emit(.finishedEvents)
        try await eventually { completions == 1 && library.installed.first?.generation == operation.id }
        #expect(try await harness.store.lastFailure() == nil)
        #expect(harness.transport.starts.isEmpty)
    }

    @Test func restoresTheNewestMatchingProgressBeyondTheTaskSnapshot() async throws {
        let harness = try Harness()
        let offer = harness.full
        try await harness.store.prepare()
        let operation = NavigationMapOperation(offer: offer)
        #expect(try await harness.store.reserve(operation))
        harness.transport.existing = [.init(taskID: 1, operationID: operation.id, url: offer.url, bytes: 200)]

        let gate = TestGate()
        var snapshotTaken = false
        harness.transport.afterTasksSnapshot = {
            snapshotTaken = true
            await gate.wait()
        }
        let wrong = NavigationMapOperation(id: operation.id, offer: harness.compact)
        // Queue progress before restoration starts, then advance the transport while its snapshot is held.
        harness.transport.emit(.progress(operation, 350))
        harness.transport.emit(.progress(wrong, 600))
        let library = harness.library()
        library.activate()
        try await eventually { snapshotTaken }
        #expect(!library.isReady)
        harness.transport.emit(.progress(operation, 500))
        harness.transport.emit(.progress(operation, 300))
        await gate.open()

        try await eventually { library.isReady && library.transfer == .downloading(offer, 500) }
        #expect(harness.transport.starts.isEmpty)
        #expect(try await harness.store.pending() == operation)
    }

    @Test func backgroundCompletionCanFollowDurableStagingBeforeVerificationFinishes() async throws {
        let harness = try Harness()
        let gate = TestGate()
        let library = harness.library { url, offer in
            await gate.wait()
            return try await NavigationMapArchive.verify(url, offer: offer)
        }
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.full.id)
        let operation = try #require(harness.transport.starts.first)
        var completions = 0
        library.onBackgroundEvents { completions += 1 }
        try harness.stage(operation, data: NavigationMapTestArchive.payload(detail: .full))
        harness.transport.emit(.finishedEvents)
        try await eventually { completions == 1 }
        #expect(library.transfer == .verifying(harness.full))
        #expect(try await harness.store.verificationInput(for: operation) == harness.paths.staged(operation))
        #expect(library.installed.isEmpty)

        await gate.open()
        try await eventually { library.installed.first?.generation == operation.id }
        #expect(completions == 1)
    }

    @Test func successfulHostProbeUpdatesDownloadsEvenWhenTheReceiptCannotBeWritten() async throws {
        let failWrite = Mutex(false)
        let harness = try Harness { _ in
            if failWrite.withLock({ $0 }) { throw CocoaError(.fileWriteOutOfSpace) }
        }
        let previous = try await harness.installPreviousMap()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        await library.confirm(harness.full.id)
        let operation = try #require(harness.transport.starts.first)
        harness.transport.emit(.failed(operation, .releaseUnavailable))
        try await eventually { library.releaseUnavailable }
        failWrite.withLock { $0 = true }
        await library.retryReleaseCheck()
        #expect(!library.releaseUnavailable)
        #expect(library.installed == [previous])
        // The last durable host result is still available if the app exits before storage recovers.
        #expect(try await harness.store.unavailableReleaseOperationID() == operation.id)
    }

    @Test func malformedReceiptPinStillUsesOnlyTheTypedStagingName() async throws {
        let harness = try Harness()
        let previous = try await harness.installPreviousMap()
        let operation = NavigationMapOperation(offer: harness.full)
        #expect(try await harness.store.reserve(operation))
        let receipt = harness.paths.root.appending(path: "receipt.json")
        var fields = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: receipt)) as? [String: Any])
        var pending = try #require(fields["pending"] as? [String: Any])
        var pin = try #require(pending["artifact"] as? [String: Any])
        pin["artifactID"] = "invalid/receipt"
        pending["artifact"] = pin
        fields["pending"] = pending
        try JSONSerialization.data(withJSONObject: fields).write(to: receipt, options: .atomic)
        let malformed = try #require(try await harness.store.pending())
        #expect(malformed != operation)
        #expect(harness.paths.staged(malformed) == harness.paths.staged(operation))

        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        #expect(try await harness.store.pending() == nil)
        #expect(library.installed == [previous])
        #expect(harness.transport.starts.isEmpty)
    }

    @Test func inactiveRemovalKeepsSiblingAndAnUnrelatedTransferAndRejectsAnOldGeneration() async throws {
        let harness = try Harness()
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        let compact = try await install(harness.compact, in: library, using: harness)
        let full = try await install(harness.full, in: library, using: harness)
        await library.selectMap(.installed(generation: compact.generation))
        await library.finishMapSelection(try #require(library.selectionRequest), attached: true)

        await library.confirm(harness.unrelated.id)
        let pending = try #require(harness.transport.starts.last)
        let request = try #require(library.removalRequest(for: full))
        #expect(!request.isActive)
        // Presenting then dismissing a prompt never persists or unlinks anything.
        #expect(try await harness.store.installed(catalog: harness.catalog) == [compact, full])
        #expect(FileManager.default.fileExists(atPath: full.archiveURL.path))

        await library.remove(request)
        #expect(library.activeMap == compact)
        #expect(library.removalNotices[full.offer.id] == .removed(switchedToBundledNorth: false))
        #expect(!FileManager.default.fileExists(atPath: full.archiveURL.path))
        #expect(FileManager.default.fileExists(atPath: compact.archiveURL.path))
        #expect(try await harness.store.pending() == pending)
        #expect(try await harness.store.installed(catalog: harness.catalog) == [compact])

        let unrelatedData = NavigationMapTestArchive.payload(detail: .compact)
        try harness.stage(pending, data: unrelatedData)
        try await eventually { library.installed.contains { $0.generation == pending.id } }
        let replacement = try await install(harness.full, in: library, using: harness)
        await library.remove(request)
        harness.transport.emit(.staged(NavigationMapOperation(id: full.generation, offer: full.offer)))
        #expect(replacement.generation != full.generation)
        #expect(FileManager.default.fileExists(atPath: replacement.archiveURL.path))
        #expect(library.activeMap == compact)
        #expect(try await harness.store.installed(catalog: harness.catalog).contains(replacement))
    }

    @Test func anUnlinkFailureRestoresTheActiveArchiveAndCanBeRetried() async throws {
        let failOnce = Mutex(true)
        let harness = try Harness(beforeUnlink: { _ in
            if failOnce.withLock({ fail in defer { fail = false }; return fail }) {
                throw CocoaError(.fileWriteNoPermission)
            }
        })
        let map = try await harness.installPreviousMap(makeActive: true)
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }

        let request = try #require(library.removalRequest(for: map))
        #expect(request.isActive)
        await library.remove(request)
        #expect(library.activeMap == map)
        #expect(library.removalNotices[map.offer.id] == .failed)
        #expect(FileManager.default.fileExists(atPath: map.archiveURL.path))
        #expect(try await harness.store.activeSelection() == .installed(generation: map.generation))
        #expect(try await harness.store.installed(catalog: harness.catalog) == [map])
        #expect(try await harness.store.reconcileRemoval() == nil)

        await library.remove(try #require(library.removalRequest(for: map)))
        #expect(library.activeSelection == .bundledNorth)
        #expect(try await harness.store.activeSelection() == .bundledNorth)
        #expect(!FileManager.default.fileExists(atPath: map.archiveURL.path))
        #expect(library.selectableMaps.isEmpty)
    }

    @Test(arguments: [true, false])
    func relaunchUsesDiskToReconcileInterruptedRemoval(unlinked: Bool) async throws {
        let harness = try Harness()
        let map = try await harness.installPreviousMap(makeActive: true)
        let intent = try #require(try await harness.store.beginRemoval(map))
        #expect(intent.wasActive)
        #expect(try await harness.store.installed(catalog: harness.catalog).isEmpty)
        await #expect(throws: NavigationMapFailure.integrity) { try await harness.store.checkReadable(map) }
        if unlinked { try FileManager.default.removeItem(at: map.archiveURL) }

        let reopened = NavigationMapArchiveStore(paths: harness.paths)
        let result = try #require(try await reopened.reconcileRemoval())
        #expect(result.outcome == (unlinked ? .removed : .retained))
        #expect(result.receiptFinalized)
        #expect(try await reopened.activeSelection() == (unlinked ? .bundledNorth : .installed(generation: map.generation)))
        #expect(try await reopened.installed(catalog: harness.catalog) == (unlinked ? [] : [map]))
        #expect(FileManager.default.fileExists(atPath: map.archiveURL.path) != unlinked)
        #expect(try await reopened.reconcileRemoval() == nil)
        #expect(try await reopened.finishRemoval(intent) == nil)
    }

    @Test func failedFinalizationCannotResurrectADeletedArchive() async throws {
        let failWrite = Mutex(false)
        let harness = try Harness(beforeUnlink: { _ in failWrite.withLock { $0 = true } }) { _ in
            if failWrite.withLock({ $0 }) { throw CocoaError(.fileWriteUnknown) }
        }
        let map = try await harness.installPreviousMap(makeActive: true)
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        await library.remove(try #require(library.removalRequest(for: map)))
        #expect(!FileManager.default.fileExists(atPath: map.archiveURL.path))
        #expect(library.activeSelection == .bundledNorth)
        #expect(library.selectableMaps.isEmpty)
        #expect(try await harness.store.activeSelection() == .bundledNorth)
        #expect(try await harness.store.installed(catalog: harness.catalog).isEmpty)
        let receipt = harness.paths.root.appending(path: "receipt.json")
        let fields = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: receipt)) as? [String: Any])
        #expect(fields["removal"] != nil)

        failWrite.withLock { $0 = false }
        let relaunched = harness.library(transport: Transport())
        relaunched.activate()
        try await eventually { relaunched.isReady }
        #expect(relaunched.activeSelection == .bundledNorth)
        #expect(relaunched.installed.isEmpty)
        #expect(relaunched.removalNotices[map.offer.id] == .removed(switchedToBundledNorth: true))
        #expect(try await harness.store.reconcileRemoval() == nil)
    }

    @Test func removingAnAlreadyMissingActiveFileOffersRedownload() async throws {
        let harness = try Harness()
        let map = try await harness.installPreviousMap(makeActive: true)
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        try FileManager.default.removeItem(at: map.archiveURL)

        await library.remove(try #require(library.removalRequest(for: map)))
        #expect(library.selectionNotice == .unavailable(map.offer.id))
        #expect(library.redownloads == [map.offer.id])
        #expect(library.selectableMaps.isEmpty)
        #expect(try await harness.store.savedSelection().redownloads == [map.offer.id])
        #expect(try await harness.store.activeSelection() == .bundledNorth)
    }

    @Test func bothRetainedMapLibreStylesDetachBeforeUnlinkAndKeepTheirOverlays() async throws {
        let detachedCount = DetachmentCount()
        let harness = try Harness(beforeUnlink: { url in
            guard detachedCount.value.withLock({ $0 }) == 2, FileManager.default.fileExists(atPath: url.path) else {
                throw CocoaError(.fileWriteUnknown)
            }
        })
        let archive = try await harness.installPreviousMap(makeActive: true)
        let library = harness.library()
        library.activate()
        try await eventually { library.isReady }
        let resources = BundledAviationMapResourceProvider()
        let styleURL = try #require(resources.styleURL())
        let bundled = try #require(resources.chartURL())
        let maps = (0..<2).map { _ in
            MLNMapView(frame: CGRect(x: 0, y: 0, width: 320, height: 240), styleURL: styleURL)
        }
        try await eventually { maps.allSatisfy { $0.style != nil } }
        let readers = try maps.map { map in
            let style = try #require(map.style)
            let route = MLNShapeSource(identifier: "route", shape: nil, options: nil)
            let overlay = MLNLineStyleLayer(identifier: "overlay", source: route)
            style.addSource(route)
            style.addLayer(overlay)
            let renderer = NavigationMapRasterRenderer()
            renderer.input = NavigationMapRasterInput(library: library)
            renderer.update(on: map, style: style, below: overlay, bundledURL: bundled)
            let source = try #require(style.sources.first { $0.identifier.hasPrefix("navigation-raster-") })
            let proof = RasterDetachProof(renderer: renderer, style: style, sourceID: source.identifier, count: detachedCount)
            library.registerRasterConsumer(proof)
            return proof
        }

        await library.remove(try #require(library.removalRequest(for: archive)))
        #expect(detachedCount.value.withLock { $0 } == 2)
        #expect(!FileManager.default.fileExists(atPath: archive.archiveURL.path))
        #expect(library.activeSelection == .bundledNorth)
        for (map, reader) in zip(maps, readers) {
            let overlay = try #require(reader.style.layer(withIdentifier: "overlay"))
            // Even a callback with the old input must keep the bundled source.
            reader.renderer.update(on: map, style: reader.style, below: overlay, bundledURL: bundled)
            #expect(reader.style.source(withIdentifier: reader.sourceID) == nil)
            #expect(reader.style.source(withIdentifier: "route") != nil)
            #expect(reader.style.sources.filter { $0.identifier.hasPrefix("navigation-raster-") }.count == 1)
        }
    }

    private nonisolated final class DetachmentCount: Sendable {
        let value = Mutex(0)
    }

    private final class RasterDetachProof: NavigationMapRasterConsumer {
        let renderer: NavigationMapRasterRenderer
        let style: MLNStyle
        let sourceID: String
        let count: DetachmentCount

        init(renderer: NavigationMapRasterRenderer, style: MLNStyle, sourceID: String, count: DetachmentCount) {
            self.renderer = renderer
            self.style = style
            self.sourceID = sourceID
            self.count = count
        }

        func refreshRaster() { renderer.refreshRaster() }

        func detachArchive(generation: UUID) -> Bool {
            guard renderer.detachArchive(generation: generation),
                  style.source(withIdentifier: sourceID) == nil,
                  style.layer(withIdentifier: sourceID + "-layer") == nil,
                  style.layer(withIdentifier: "overlay") != nil else { return false }
            count.value.withLock { $0 += 1 }
            return true
        }
    }

    private func eventually(_ condition: @MainActor () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(5)
        while !condition(), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        try #require(condition())
    }

    @MainActor private struct Harness {
        let catalog: NavigationMapCatalog
        let compact: NavigationMapOffer
        let full: NavigationMapOffer
        let unrelated: NavigationMapOffer
        let paths: NavigationMapPaths
        let store: NavigationMapArchiveStore
        let transport = Transport()

        init(
            availableCapacity: @escaping @Sendable (URL) -> Int64? = { _ in nil },
            beforeRead: @escaping @Sendable () throws -> Void = {},
            beforeUnlink: @escaping @Sendable (URL) throws -> Void = { _ in },
            beforeWrite: @escaping @Sendable (URL) throws -> Void = { _ in }
        ) throws {
            let pinned = try NavigationMapCatalog.bundled()
            compact = NavigationMapTestArchive.offer(try #require(pinned[.init(area: .south, detail: .compact)]))
            full = NavigationMapTestArchive.offer(try #require(pinned[.init(area: .south, detail: .full)]))
            unrelated = NavigationMapTestArchive.offer(try #require(pinned[.init(area: .allIsrael, detail: .compact)]))
            catalog = NavigationMapCatalog(offers: [compact, full, unrelated])
            paths = NavigationMapPaths(root: URL.temporaryDirectory.appending(path: UUID().uuidString))
            store = NavigationMapArchiveStore(
                paths: paths, availableCapacity: availableCapacity, beforeReceiptRead: beforeRead,
                beforeArchiveUnlink: beforeUnlink, beforeReceiptWrite: beforeWrite
            )
        }

        func library(
            transport alternate: Transport? = nil,
            protectedDataAvailable: @escaping () -> Bool = { true },
            backgroundHandoffGrace: Duration = .seconds(2),
            foregroundRestoreGrace: Duration = .milliseconds(40),
            checkRelease: @escaping @Sendable () async throws -> Void = {},
            verify: @escaping @Sendable (URL, NavigationMapOffer) async throws -> VerifiedNavigationMapArchive = NavigationMapArchive.verify
        ) -> NavigationMapLibrary {
            NavigationMapLibrary(
                catalog: catalog, store: store, transport: alternate ?? transport,
                protectedDataAvailable: protectedDataAvailable, backgroundHandoffGrace: backgroundHandoffGrace,
                foregroundRestoreGrace: foregroundRestoreGrace, checkRelease: checkRelease, verify: verify
            )
        }

        func installPreviousMap(makeActive: Bool = false) async throws -> InstalledNavigationMap {
            try await store.prepare()
            let operation = NavigationMapOperation(offer: compact)
            try #require(try await store.reserve(operation))
            let url = paths.staged(operation)
            try NavigationMapTestArchive.write(compact, to: url)
            let verified = try await NavigationMapArchive.verify(url, offer: compact)
            let map = try #require(try await store.commit(operation, offer: compact, verified: verified))
            if makeActive {
                // Seed an already committed selection without adding a production selection command.
                let receipt = paths.root.appending(path: "receipt.json")
                var fields = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: receipt)) as? [String: Any])
                let selection = try JSONEncoder().encode(NavigationMapSelection.installed(generation: map.generation))
                fields["active"] = try JSONSerialization.jsonObject(with: selection)
                try JSONSerialization.data(withJSONObject: fields).write(to: receipt, options: .atomic)
            }
            return map
        }

        func stage(_ operation: NavigationMapOperation, data: Data) throws {
            try data.write(to: paths.staged(operation))
            transport.emit(.staged(operation))
        }
    }

    private final class Transport: NavigationMapTransport {
        let events: AsyncStream<NavigationMapTransferEvent>
        private let continuation: AsyncStream<NavigationMapTransferEvent>.Continuation
        var existing: [NavigationMapTransferTask] = []
        var starts: [NavigationMapOperation] = []
        var canceled: [UUID] = []
        var canceledTasks: [Int] = []
        var beforeCancel: (() async -> Void)?
        var afterTasksSnapshot: (() async -> Void)?

        init() {
            let stream = AsyncStream.makeStream(of: NavigationMapTransferEvent.self)
            events = stream.stream
            continuation = stream.continuation
        }

        func start(_ operation: NavigationMapOperation, offer: NavigationMapOffer) { starts.append(operation) }
        func tasks() async -> [NavigationMapTransferTask] {
            let snapshot = existing
            await afterTasksSnapshot?()
            return snapshot
        }
        func cancel(taskID: Int) async { canceledTasks.append(taskID) }
        func cancel(operationID: UUID) async {
            await beforeCancel?()
            canceled.append(operationID)
        }
        func emit(_ event: NavigationMapTransferEvent) { continuation.yield(event) }
    }

    private actor TestGate {
        private var waiter: CheckedContinuation<Void, Never>?
        private var isOpen = false

        func wait() async {
            if !isOpen { await withCheckedContinuation { waiter = $0 } }
        }

        func open() {
            isOpen = true
            waiter?.resume()
            waiter = nil
        }
    }
}
