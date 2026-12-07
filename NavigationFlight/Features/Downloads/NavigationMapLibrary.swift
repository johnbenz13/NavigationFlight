import Foundation
import Observation

@MainActor
protocol NavigationMapRasterConsumer: AnyObject {
    func detachArchive(generation: UUID) -> Bool
    func refreshRaster()
}

@MainActor @Observable
final class NavigationMapLibrary {
    enum Transfer: Equatable {
        case idle
        case preparing(NavigationMapOffer)
        case downloading(NavigationMapOffer, Int64)
        case verifying(NavigationMapOffer)
        case canceled(NavigationMapOffer)
        case failed(NavigationMapOffer, NavigationMapFailure)

        var offer: NavigationMapOffer? {
            switch self {
            case .idle: nil
            case let .preparing(offer), let .downloading(offer, _), let .verifying(offer),
                 let .canceled(offer), let .failed(offer, _): offer
            }
        }

        var isBusy: Bool {
            switch self {
            case .preparing, .downloading, .verifying: true
            case .idle, .canceled, .failed: false
            }
        }
    }

    nonisolated struct SelectionRequest: Equatable, Sendable {
        let id: UUID
        let map: InstalledNavigationMap?
        let fileStamp: NavigationMapArchive.FileStamp?

        var selection: NavigationMapSelection {
            map.map { .installed(generation: $0.generation) } ?? .bundledNorth
        }
    }

    enum SelectionNotice: Equatable {
        case unavailable(NavigationMapID)
        case rejected(attempted: String, retained: String)
    }

    struct RemovalRequest: Equatable {
        let map: InstalledNavigationMap
        let isActive: Bool
    }

    enum RemovalNotice: Equatable {
        case removed(switchedToBundledNorth: Bool)
        case failed
    }

    let catalog: NavigationMapCatalog
    private(set) var installed: [InstalledNavigationMap] = []
    private(set) var activeSelection = NavigationMapSelection.bundledNorth
    private(set) var selectionRequest: SelectionRequest?
    private(set) var selectionNotice: SelectionNotice?
    private(set) var redownloads: Set<NavigationMapID> = []

    var activeMap: InstalledNavigationMap? {
        installed.first { activeSelection == .installed(generation: $0.generation) }
    }

    var selectableMaps: [InstalledNavigationMap] {
        catalog.offers.compactMap { offer in
            installed.first { $0.offer.id == offer.id && $0.generation != retiringGeneration }
        }
    }

    var renderedMap: InstalledNavigationMap? {
        guard let activeMap, activeMap.generation != retiringGeneration else { return nil }
        return activeMap
    }

    private(set) var removalNotices: [NavigationMapID: RemovalNotice] = [:]
    private var removalInProgress = false
    private var retiringGeneration: UUID?
    @ObservationIgnored private let rasterConsumers = NSHashTable<AnyObject>.weakObjects()
    @ObservationIgnored private var removalTarget: UUID?
    @ObservationIgnored private var unreconciledRemoval: UUID?

    @ObservationIgnored private var selectionPreparationID: UUID?
    @ObservationIgnored private var isCommittingSelection = false
    private struct ActiveArchiveCheck: Hashable {
        let generation: UUID
        let verifiesDigest: Bool
    }

    @ObservationIgnored private var activeArchiveChecks: Set<ActiveArchiveCheck> = []
    @ObservationIgnored private var deferredActiveFault: InstalledNavigationMap?
    @ObservationIgnored private var pendingFallback: (selection: NavigationMapSelection, id: NavigationMapID?)?

    private(set) var transfer = Transfer.idle
    private(set) var isReady = false
    private(set) var storageUnavailable = false
    private(set) var isCanceling = false
    private(set) var isCheckingRelease = false
    var releaseUnavailable: Bool { unavailableReleaseOperationID != nil }

    private var unavailableReleaseOperationID: UUID?

    @ObservationIgnored private let store: NavigationMapArchiveStore
    @ObservationIgnored private let transport: any NavigationMapTransport
    @ObservationIgnored private let protectedDataAvailable: () -> Bool
    @ObservationIgnored private let backgroundHandoffGrace: Duration
    @ObservationIgnored private let foregroundRestoreGrace: Duration
    @ObservationIgnored private let checkRelease: @Sendable () async throws -> Void
    @ObservationIgnored private let verify: @Sendable (URL, NavigationMapOffer) async throws -> VerifiedNavigationMapArchive
    @ObservationIgnored private var operation: NavigationMapOperation?
    @ObservationIgnored private var startup: Task<Void, Never>?
    @ObservationIgnored private var events: Task<Void, Never>?
    @ObservationIgnored private var verification: Task<Void, Never>?
    @ObservationIgnored private var cancellation: Task<Void, Never>?
    @ObservationIgnored private var terminalFailure: NavigationMapFailure?
    @ObservationIgnored private var recordingTerminal = false
    @ObservationIgnored private var earlyProgress: [NavigationMapOperation: Int64] = [:]
    @ObservationIgnored private var earlyTerminals: [NavigationMapOperation: NavigationMapTransferEvent] = [:]
    @ObservationIgnored private var backgroundCompletions: [() -> Void] = []
    @ObservationIgnored private var backgroundEventsDrained = false
    @ObservationIgnored private var awaitingBackgroundDelivery: UUID?
    @ObservationIgnored private var waitingForForegroundEvents: Task<Void, Never>?
    @ObservationIgnored private var unreadableReceipt = false
    @ObservationIgnored private var handoffDeadline: Task<Void, Never>?

    init(
        catalog: NavigationMapCatalog, store: NavigationMapArchiveStore, transport: any NavigationMapTransport,
        protectedDataAvailable: @escaping () -> Bool = { true },
        backgroundHandoffGrace: Duration = .seconds(2),
        foregroundRestoreGrace: Duration = .seconds(1),
        checkRelease: @escaping @Sendable () async throws -> Void = NavigationMapRelease.checkAvailability,
        verify: @escaping @Sendable (URL, NavigationMapOffer) async throws -> VerifiedNavigationMapArchive = NavigationMapArchive.verify
    ) {
        self.catalog = catalog
        self.store = store
        self.transport = transport
        self.protectedDataAvailable = protectedDataAvailable
        self.backgroundHandoffGrace = backgroundHandoffGrace
        self.foregroundRestoreGrace = foregroundRestoreGrace
        self.checkRelease = checkRelease
        self.verify = verify
    }

    func activate() {
        if events == nil {
            let stream = transport.events
            events = Task { [weak self] in
                for await event in stream {
                    guard let self else { return }
                    if case .finishedEvents = event {
                        await self.startup?.value
                        await self.cancellation?.value
                        await self.finishBackgroundDelivery()
                    } else if self.isReady {
                        await self.cancellation?.value
                        await self.receive(event)
                    } else {
                        self.retainStartupEvent(event)
                    }
                }
            }
        }
        if isReady, unreconciledRemoval != nil, !removalInProgress {
            Task { await retryRemovalReconciliation() }
        }
        if !isReady, startup == nil {
            startup = Task { [weak self] in await self?.restore() }
        } else if case let .verifying(offer) = transfer, let operation {
            startVerification(operation, offer: offer)
        } else if let terminalFailure, let operation, let offer = transfer.offer {
            Task { await fail(terminalFailure, operation: operation, offer: offer) }
        } else if awaitingBackgroundDelivery != nil, backgroundEventsDrained {
            Task { await finishBackgroundDelivery() }
        } else if awaitingBackgroundDelivery != nil {
            waitForForegroundEventsIfNeeded()
        }
    }

    func selectMap(_ selection: NavigationMapSelection) async {
        guard isReady, removalTarget == nil, !isCommittingSelection else { return }
        let id = UUID()
        selectionPreparationID = id
        selectionRequest = nil
        guard selection != activeSelection else { return }
        let map = installed.first { selection == .installed(generation: $0.generation) }
        guard selection == .bundledNorth || map != nil else { return }
        do {
            let stamp: NavigationMapArchive.FileStamp?
            if let map {
                stamp = try await store.checkReadable(map)
            } else {
                stamp = nil
            }
            guard selectionPreparationID == id else { return }
            selectionRequest = SelectionRequest(id: id, map: map, fileStamp: stamp)
        } catch {
            guard selectionPreparationID == id else { return }
            if protectedDataAvailable(), let map {
                installed.removeAll { $0.generation == map.generation }
            }
            reject(map)
        }
    }

    func finishMapSelection(_ request: SelectionRequest, attached: Bool) async {
        guard request == selectionRequest, removalTarget == nil, !isCommittingSelection else { return }
        guard attached else {
            selectionRequest = nil
            reject(request.map)
            return
        }
        isCommittingSelection = true
        defer {
            selectionRequest = nil
            isCommittingSelection = false
            if let deferredActiveFault {
                self.deferredActiveFault = nil
                Task { await checkActiveArchive(deferredActiveFault, rendererFault: true) }
            }
        }
        do {
            try await reconcileRemovalReceiptIfNeeded()
            try await persistFallbackIfNeeded()
            try await store.setActive(request.map, replacing: activeSelection, matching: request.fileStamp)
            activeSelection = request.selection
            selectionNotice = nil
        } catch NavigationMapArchiveStore.SelectionFailure.archiveUnavailable {
            if protectedDataAvailable(), let map = request.map {
                installed.removeAll { $0.generation == map.generation }
            }
            reject(request.map)
        } catch {
            reject(request.map)
        }
    }

    func dismissSelectionNotice() { selectionNotice = nil }

    func checkActiveArchive(_ map: InstalledNavigationMap, rendererFault: Bool = false) async {
        guard activeMap == map, map.generation != removalTarget,
              map.generation != unreconciledRemoval, protectedDataAvailable() else { return }
        let check = ActiveArchiveCheck(generation: map.generation, verifiesDigest: rendererFault)
        guard activeArchiveChecks.insert(check).inserted else { return }
        defer { activeArchiveChecks.remove(check) }
        do {
            try await store.checkReadable(map, verifyDigest: rendererFault)
        } catch {
            guard protectedDataAvailable(), activeMap == map, map.generation != removalTarget,
                  map.generation != unreconciledRemoval else { return }
            if isCommittingSelection {
                deferredActiveFault = map
                return
            }
            resolveUnavailableSelection(.installed(generation: map.generation), id: map.offer.id)
            try? await persistFallbackIfNeeded()
        }
    }

    private func reject(_ map: InstalledNavigationMap?) {
        selectionNotice = .rejected(
            attempted: map?.offer.id.title ?? "Bundled North",
            retained: activeMap?.offer.id.title ?? "Bundled North"
        )
    }

    private func resolveUnavailableSelection(_ selection: NavigationMapSelection, id: NavigationMapID?) {
        activeSelection = .bundledNorth
        installed.removeAll { selection == .installed(generation: $0.generation) }
        pendingFallback = (selection, id)
        if let id {
            redownloads.insert(id)
            selectionNotice = .unavailable(id)
        }
    }

    private func persistFallbackIfNeeded() async throws {
        if let fallback = pendingFallback {
            try await store.fallBack(from: fallback.selection, unavailable: fallback.id)
            if pendingFallback?.selection == fallback.selection { pendingFallback = nil }
        }
    }

    func registerRasterConsumer(_ consumer: any NavigationMapRasterConsumer) {
        rasterConsumers.add(consumer)
    }

    func unregisterRasterConsumer(_ consumer: any NavigationMapRasterConsumer) {
        rasterConsumers.remove(consumer)
    }

    private var liveRasterConsumers: [any NavigationMapRasterConsumer] {
        rasterConsumers.allObjects.compactMap { $0 as? any NavigationMapRasterConsumer }
    }

    func canRemove(_ map: InstalledNavigationMap) -> Bool {
        isReady && !removalInProgress && !isCommittingSelection && installed.contains(map)
            && !(transfer.isBusy && transfer.offer?.id == map.offer.id)
    }

    func removalRequest(for map: InstalledNavigationMap) -> RemovalRequest? {
        guard canRemove(map) else { return nil }
        return RemovalRequest(map: map, isActive: activeMap == map)
    }

    func remove(_ request: RemovalRequest) async {
        let map = request.map
        let id = map.offer.id
        guard canRemove(map) else { return }
        guard request.isActive == (activeMap == map) else {
            removalNotices[id] = .failed
            return
        }
        removalInProgress = true
        removalTarget = map.generation
        selectionPreparationID = nil
        selectionRequest = nil
        defer {
            removalTarget = nil
            if retiringGeneration != nil {
                retiringGeneration = nil
                for consumer in liveRasterConsumers { consumer.refreshRaster() }
            }
            removalInProgress = false
        }
        do {
            try await reconcileRemovalReceiptIfNeeded()
            try await persistFallbackIfNeeded()
            guard let intent = try await store.beginRemoval(map) else {
                removalNotices[id] = .failed
                return
            }
            unreconciledRemoval = intent.generation

            // A retained or newly created view cannot attach the retiring generation.
            retiringGeneration = map.generation
            var allDetached = true
            for consumer in liveRasterConsumers {
                if !consumer.detachArchive(generation: map.generation) { allDetached = false }
            }
            guard allDetached else {
                try await reconcileRemovalReceiptIfNeeded()
                removalNotices[id] = .failed
                return
            }
            guard let result = try await store.finishRemoval(intent) else {
                removalNotices[id] = .failed
                return
            }
            applyRemoval(result, reportsRetained: true)
        } catch {
            removalNotices[id] = .failed
        }
    }

    private func applyRemoval(_ result: NavigationMapArchiveStore.RemovalResult, reportsRetained: Bool) {
        unreconciledRemoval = result.receiptFinalized ? nil : result.intent.generation
        let intent = result.intent
        let id = intent.artifact.id
        guard result.outcome != .retained else {
            if reportsRetained { removalNotices[id] = .failed }
            return
        }

        installed.removeAll { $0.generation == intent.generation }
        if activeSelection == .installed(generation: intent.generation) {
            activeSelection = .bundledNorth
            selectionNotice = nil
        }
        if result.outcome == .missing, intent.wasActive {
            redownloads.insert(id)
            selectionNotice = .unavailable(id)
        } else {
            removalNotices[id] = .removed(switchedToBundledNorth: intent.wasActive)
        }
    }

    private func reconcileRemovalReceiptIfNeeded() async throws {
        guard unreconciledRemoval != nil else { return }
        guard let result = try await store.reconcileRemoval() else {
            unreconciledRemoval = nil
            return
        }
        applyRemoval(result, reportsRetained: false)
    }

    private func retryRemovalReconciliation() async {
        guard unreconciledRemoval != nil, !removalInProgress else { return }
        removalInProgress = true
        defer { removalInProgress = false }
        try? await reconcileRemovalReceiptIfNeeded()
    }

    func onBackgroundEvents(_ completion: @escaping () -> Void) {
        backgroundCompletions.append(completion)
        activate()
        completeBackgroundEventsIfReady()
    }

    func onProtectedDataAvailable() {
        guard events != nil else { return }
        if let interrupted = startup ?? verification {
            Task { [weak self] in
                await interrupted.value
                self?.activate()
            }
        } else {
            activate()
        }
    }

    func retryReleaseCheck() async {
        guard let id = unavailableReleaseOperationID, !isCheckingRelease else { return }
        isCheckingRelease = true
        defer { isCheckingRelease = false }
        do {
            try await checkRelease()
            guard unavailableReleaseOperationID == id else { return }
            unavailableReleaseOperationID = nil
            try? await store.clearReleaseFailure(recordedBy: id)
        } catch {
            // Keep the notice and pinned catalog available for another explicit check.
        }
    }

    func canDownload(_ id: NavigationMapID) -> Bool {
        guard isReady, !transfer.isBusy, !installed.contains(where: { $0.offer.id == id }) else { return false }
        if operation != nil {
            return terminalFailure != nil && transfer.offer?.id == id && !recordingTerminal
        }
        return !storageUnavailable
    }

    func confirm(_ id: NavigationMapID) async {
        guard canDownload(id), let offer = catalog[id] else { return }
        if let pending = operation, let terminalFailure {
            await fail(terminalFailure, operation: pending, offer: offer)
        }
        guard canDownload(id), operation == nil else { return }

        let operation = NavigationMapOperation(offer: offer)
        removalNotices[id] = nil
        transfer = .preparing(offer)
        do {
            await retryRemovalReconciliation()
            try await persistFallbackIfNeeded()
            guard try await store.reserve(operation) else {
                transfer = .failed(offer, .interrupted)
                return
            }
            self.operation = operation
            transfer = .downloading(offer, 0)
            transport.start(operation, offer: offer)
        } catch {
            transfer = .failed(offer, NavigationMapFailure.writing(error))
        }
    }

    func cancel() {
        guard case let .downloading(offer, _) = transfer, let operation,
              cancellation == nil, terminalFailure == nil else { return }
        isCanceling = true
        cancellation = Task {
            defer {
                isCanceling = false
                cancellation = nil
            }
            do {
                guard try await store.abandon(operation, failure: .canceled) else { return }
                stopWaitingForRestoredEvents()
                await transport.cancel(operationID: operation.id)
                self.operation = nil
                storageUnavailable = false
                transfer = .canceled(offer)
            } catch {
                // A cancellation must be durable before the task is stopped.
                storageUnavailable = true
            }
        }
    }

    private func restore() async {
        defer { startup = nil }
        unreadableReceipt = false
        let tasks = await transport.tasks()
        do {
            try await store.prepare()
            if let removal = try await store.reconcileRemoval() {
                if removal.outcome == .retained, !removal.receiptFinalized {
                    throw CocoaError(.fileWriteUnknown)
                }
                applyRemoval(removal, reportsRetained: false)
            }
            unavailableReleaseOperationID = try await store.unavailableReleaseOperationID()
            let saved = try await store.savedSelection()
            installed = try await store.installed(catalog: catalog, defersProtectedDataErrors: !protectedDataAvailable())
            redownloads = saved.redownloads
            switch saved.selection {
            case .bundledNorth:
                activeSelection = saved.selection
            case let .installed(generation):
                if installed.contains(where: { $0.generation == generation }) {
                    activeSelection = saved.selection
                } else if protectedDataAvailable() {
                    resolveUnavailableSelection(saved.selection, id: saved.savedMapID)
                    try? await persistFallbackIfNeeded()
                } else {
                    throw CocoaError(.fileReadNoPermission)
                }
            }
            let pending = try await store.pending()
            if let pending, let offer = catalog[pending.artifact.id], pending.artifact == NavigationMapArtifactPin(offer) {
                try await restore(pending, offer: offer, tasks: tasks)
            } else {
                if let pending {
                    _ = try await store.abandon(pending)
                } else if let recorded = try await store.lastFailure(),
                          let offer = catalog[recorded.operation.artifact.id],
                          recorded.operation.artifact == NavigationMapArtifactPin(offer),
                          !installed.contains(where: { $0.offer.id == offer.id }) {
                    transfer = terminalTransfer(offer, recorded.failure)
                }
                for task in tasks { await transport.cancel(taskID: task.taskID) }
                try await store.cleanOrphans()
            }
            isReady = true
            storageUnavailable = terminalFailure != nil
            let terminals = earlyTerminals.values
            earlyTerminals.removeAll()
            earlyProgress.removeAll()
            for terminal in terminals { await receive(terminal) }
            if backgroundEventsDrained { await finishBackgroundDelivery() }
        } catch {
            unreadableReceipt = error is NavigationMapArchiveStore.ReadError
            storageUnavailable = true
            scheduleUnreadableReceiptHandoff()
        }
    }

    private func restore(
        _ pending: NavigationMapOperation, offer: NavigationMapOffer, tasks: [NavigationMapTransferTask]
    ) async throws {
        let matchingTask = tasks.first { $0.operationID == pending.id && $0.url == offer.url }
        for task in tasks where task.taskID != matchingTask?.taskID {
            await transport.cancel(taskID: task.taskID)
        }
        try await store.cleanOrphans()
        let staged = try await store.verificationInput(for: pending)
        operation = pending
        let earlyTerminal = earlyTerminals.removeValue(forKey: pending)
        let bytes = max(0, matchingTask?.bytes ?? 0, earlyProgress.removeValue(forKey: pending) ?? 0)
        if case let .failed(_, failure) = earlyTerminal {
            await fail(failure, operation: pending, offer: offer)
        } else if bytes > offer.byteCount {
            await fail(.integrity, operation: pending, offer: offer)
        } else if staged != nil {
            startVerification(pending, offer: offer)
        } else if case .staged = earlyTerminal {
            startVerification(pending, offer: offer)
        } else if matchingTask != nil {
            transfer = .downloading(offer, bytes)
        } else {
            // A finished task can disappear before the delegate delivers its file or error.
            awaitingBackgroundDelivery = pending.id
            transfer = bytes > 0 ? .downloading(offer, bytes) : .preparing(offer)
            waitForForegroundEventsIfNeeded()
        }
    }

    private func retainStartupEvent(_ event: NavigationMapTransferEvent) {
        switch event {
        case let .progress(operation, bytes):
            earlyProgress[operation] = max(earlyProgress[operation] ?? 0, bytes)
        case let .staged(operation), let .failed(operation, _):
            if earlyTerminals[operation] == nil { earlyTerminals[operation] = event }
        case .finishedEvents:
            break
        }
    }

    private func receive(_ event: NavigationMapTransferEvent) async {
        switch event {
        case let .progress(reported, bytes):
            guard operation == reported, let offer = receivingOffer else { return }
            if bytes > offer.byteCount {
                await fail(.integrity, operation: reported, offer: offer)
            } else if case let .downloading(_, previous) = transfer, bytes <= previous {
                return
            } else {
                transfer = .downloading(offer, max(0, bytes))
            }
        case let .staged(reported):
            guard operation == reported else {
                await store.discardStaged(reported)
                return
            }
            if let offer = receivingOffer { startVerification(reported, offer: offer) }
        case let .failed(reported, failure):
            guard operation == reported, let offer = receivingOffer else { return }
            await fail(failure, operation: reported, offer: offer)
        case .finishedEvents:
            break
        }
    }

    private var receivingOffer: NavigationMapOffer? {
        guard terminalFailure == nil else { return nil }
        switch transfer {
        case let .downloading(offer, _): return offer
        case let .preparing(offer) where awaitingBackgroundDelivery != nil: return offer
        default: return nil
        }
    }

    private func waitForForegroundEventsIfNeeded() {
        guard awaitingBackgroundDelivery != nil, backgroundCompletions.isEmpty,
              waitingForForegroundEvents == nil else { return }
        waitingForForegroundEvents = Task { [weak self, foregroundRestoreGrace] in
            do { try await Task.sleep(for: foregroundRestoreGrace) }
            catch { return }
            guard let self else { return }
            self.waitingForForegroundEvents = nil
            if self.backgroundCompletions.isEmpty { await self.resolveMissingTransfer() }
        }
    }

    private func resolveMissingTransfer() async {
        await cancellation?.value
        guard let operation, operation.id == awaitingBackgroundDelivery, let offer = receivingOffer else { return }
        let task = await transport.tasks().first { $0.operationID == operation.id && $0.url == offer.url }
        do {
            let staged = try await store.verificationInput(for: operation)
            await cancellation?.value
            guard operation.id == awaitingBackgroundDelivery else { return }
            if staged != nil {
                startVerification(operation, offer: offer)
            } else if let task {
                let bytes: Int64
                if case let .downloading(_, reported) = transfer {
                    bytes = max(reported, task.bytes)
                } else {
                    bytes = max(0, task.bytes)
                }
                if bytes > offer.byteCount {
                    await fail(.integrity, operation: operation, offer: offer)
                } else {
                    stopWaitingForRestoredEvents()
                    transfer = .downloading(offer, bytes)
                }
            } else {
                // UIKit may have registered while the foreground resolver awaited the task or store.
                guard backgroundCompletions.isEmpty || backgroundEventsDrained else { return }
                await fail(.interrupted, operation: operation, offer: offer)
            }
        } catch let error as CocoaError where [.fileReadNoPermission, .fileWriteNoPermission].contains(error.code)
             && !protectedDataAvailable() {
            // Keep the reservation until the device can reopen its archive.
        } catch {
            await cancellation?.value
            guard operation.id == awaitingBackgroundDelivery,
                  backgroundCompletions.isEmpty || backgroundEventsDrained else { return }
            await fail(NavigationMapFailure.writing(error), operation: operation, offer: offer)
        }
    }

    private func stopWaitingForRestoredEvents() {
        awaitingBackgroundDelivery = nil
        waitingForForegroundEvents?.cancel()
        waitingForForegroundEvents = nil
    }

    private func startVerification(_ operation: NavigationMapOperation, offer: NavigationMapOffer) {
        guard verification == nil, terminalFailure == nil else { return }
        stopWaitingForRestoredEvents()
        transfer = .verifying(offer)
        verification = Task {
            defer { verification = nil }
            do {
                guard let source = try await store.verificationInput(for: operation) else {
                    await fail(.interrupted, operation: operation, offer: offer)
                    return
                }
                let verified = try await verify(source, offer)
                guard let map = try await store.commit(operation, offer: offer, verified: verified) else { return }
                installed.removeAll { $0.offer.id == offer.id }
                installed.append(map)
                redownloads.remove(offer.id)
                if selectionNotice == .unavailable(offer.id) { selectionNotice = nil }
                self.operation = nil
                unavailableReleaseOperationID = nil
                storageUnavailable = false
                transfer = .idle
            } catch let error as CocoaError
                where [.fileReadNoPermission, .fileWriteNoPermission].contains(error.code) && !protectedDataAvailable() {
                // The receipt and complete file are retried on protected-data availability.
            } catch {
                await fail(NavigationMapFailure.writing(error), operation: operation, offer: offer)
            }
        }
        completeBackgroundEventsIfReady()
    }

    private func fail(_ failure: NavigationMapFailure, operation: NavigationMapOperation, offer: NavigationMapOffer) async {
        guard self.operation == operation, !recordingTerminal else { return }
        stopWaitingForRestoredEvents()
        terminalFailure = failure
        recordingTerminal = true
        defer {
            recordingTerminal = false
            completeBackgroundEventsIfReady()
        }
        do {
            _ = try await store.abandon(operation, failure: failure)
            await transport.cancel(operationID: operation.id)
            self.operation = nil
            terminalFailure = nil
            storageUnavailable = false
        } catch {
            storageUnavailable = true
        }
        if failure == .releaseUnavailable { unavailableReleaseOperationID = operation.id }
        transfer = terminalTransfer(offer, failure)
    }

    private func terminalTransfer(_ offer: NavigationMapOffer, _ failure: NavigationMapFailure) -> Transfer {
        failure == .canceled ? .canceled(offer) : .failed(offer, failure)
    }

    private func finishBackgroundDelivery() async {
        backgroundEventsDrained = !backgroundCompletions.isEmpty
        await resolveMissingTransfer()
        completeBackgroundEventsIfReady()
        scheduleUnreadableReceiptHandoff()
    }

    private func scheduleUnreadableReceiptHandoff() {
        guard backgroundEventsDrained, unreadableReceipt, earlyTerminals.isEmpty, handoffDeadline == nil else { return }
        // With no identified transfer outcome, an unreadable receipt supplies nothing to hand over.
        handoffDeadline = Task { [weak self, backgroundHandoffGrace] in
            do { try await Task.sleep(for: backgroundHandoffGrace) }
            catch { return }
            guard let self else { return }
            self.handoffDeadline = nil
            if self.unreadableReceipt, self.earlyTerminals.isEmpty {
                self.completeBackgroundEvents()
            }
        }
    }

    private func completeBackgroundEventsIfReady() {
        guard isReady, awaitingBackgroundDelivery == nil, terminalFailure == nil, !recordingTerminal else { return }
        completeBackgroundEvents()
    }

    private func completeBackgroundEvents() {
        guard backgroundEventsDrained, !backgroundCompletions.isEmpty else { return }
        handoffDeadline?.cancel()
        handoffDeadline = nil
        backgroundEventsDrained = false
        let completions = backgroundCompletions
        backgroundCompletions.removeAll()
        completions.forEach { $0() }
    }
}
