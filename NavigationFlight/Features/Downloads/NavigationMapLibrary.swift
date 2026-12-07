import Foundation
import Observation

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
        catalog.offers.compactMap { offer in installed.first { $0.offer.id == offer.id } }
    }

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

    @ObservationIgnored private let store: NavigationMapArchiveStore
    @ObservationIgnored private let transport: any NavigationMapTransport
    @ObservationIgnored private let protectedDataAvailable: () -> Bool
    @ObservationIgnored private let backgroundHandoffGrace: Duration
    @ObservationIgnored private let verify: @Sendable (URL, NavigationMapOffer) async throws -> VerifiedNavigationMapArchive
    @ObservationIgnored private var operation: NavigationMapOperation?
    @ObservationIgnored private var startup: Task<Void, Never>?
    @ObservationIgnored private var events: Task<Void, Never>?
    @ObservationIgnored private var verification: Task<Void, Never>?
    @ObservationIgnored private var cancellation: Task<Void, Never>?
    @ObservationIgnored private var terminalFailure: NavigationMapFailure?
    @ObservationIgnored private var backgroundCompletions: [() -> Void] = []
    @ObservationIgnored private var backgroundEventsDrained = false
    @ObservationIgnored private var awaitingBackgroundDelivery: UUID?
    @ObservationIgnored private var handoffDeadline: Task<Void, Never>?

    init(
        catalog: NavigationMapCatalog, store: NavigationMapArchiveStore, transport: any NavigationMapTransport,
        protectedDataAvailable: @escaping () -> Bool = { true },
        backgroundHandoffGrace: Duration = .seconds(2),
        verify: @escaping @Sendable (URL, NavigationMapOffer) async throws -> VerifiedNavigationMapArchive = NavigationMapArchive.verify
    ) {
        self.catalog = catalog
        self.store = store
        self.transport = transport
        self.protectedDataAvailable = protectedDataAvailable
        self.backgroundHandoffGrace = backgroundHandoffGrace
        self.verify = verify
    }

    func activate() {
        if events == nil {
            let stream = transport.events
            events = Task { [weak self] in
                for await event in stream {
                    guard let self else { return }
                    await self.startup?.value
                    await self.cancellation?.value
                    await self.receive(event)
                }
            }
        }
        if !isReady, startup == nil {
            startup = Task { [weak self] in await self?.restore() }
        } else if case let .verifying(offer) = transfer, let operation {
            startVerification(operation, offer: offer)
        } else if let terminalFailure, let operation, let offer = transfer.offer {
            Task { await fail(terminalFailure, operation: operation, offer: offer) }
        }
    }

    func selectMap(_ selection: NavigationMapSelection) async {
        guard isReady, !isCommittingSelection else { return }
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
        guard request == selectionRequest, !isCommittingSelection else { return }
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
        guard activeMap == map, protectedDataAvailable() else { return }
        let check = ActiveArchiveCheck(generation: map.generation, verifiesDigest: rendererFault)
        guard activeArchiveChecks.insert(check).inserted else { return }
        defer { activeArchiveChecks.remove(check) }
        do {
            try await store.checkReadable(map, verifyDigest: rendererFault)
        } catch {
            guard protectedDataAvailable(), activeMap == map else { return }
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

    func onBackgroundEvents(_ completion: @escaping () -> Void) {
        backgroundCompletions.append(completion)
        activate()
        completeBackgroundEventsIfReady()
    }

    func onProtectedDataAvailable() {
        if events != nil { activate() }
    }

    func canDownload(_ id: NavigationMapID) -> Bool {
        isReady && !storageUnavailable && !transfer.isBusy && !installed.contains { $0.offer.id == id }
    }

    func confirm(_ id: NavigationMapID) async {
        guard canDownload(id), operation == nil, let offer = catalog[id] else { return }
        let operation = NavigationMapOperation(offer: offer)
        transfer = .preparing(offer)
        do {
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
        guard case let .downloading(offer, _) = transfer, let operation, cancellation == nil else { return }
        isCanceling = true
        cancellation = Task {
            defer {
                isCanceling = false
                cancellation = nil
            }
            do {
                guard try await store.abandon(operation) else { return }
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
        let tasks = await transport.tasks()
        do {
            try await store.prepare()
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
            var matchingTask: NavigationMapTransferTask?
            if let pending, let offer = catalog[pending.artifact.id], pending.artifact == NavigationMapArtifactPin(offer) {
                matchingTask = tasks.first { $0.operationID == pending.id && $0.url == offer.url }
                operation = pending
                if try await store.verificationInput(for: pending) != nil {
                    startVerification(pending, offer: offer)
                } else if let matchingTask, matchingTask.bytes <= offer.byteCount {
                    transfer = .downloading(offer, max(0, matchingTask.bytes))
                } else if matchingTask == nil, !backgroundCompletions.isEmpty {
                    // A finished system task may already be absent from the snapshot while its callbacks are still queued.
                    awaitingBackgroundDelivery = pending.id
                    transfer = .downloading(offer, 0)
                } else {
                    let failure: NavigationMapFailure = matchingTask == nil ? .interrupted : .integrity
                    await fail(failure, operation: pending, offer: offer)
                }
            } else if let pending {
                _ = try await store.abandon(pending)
            } else if let recorded = try await store.lastFailure(),
                      let offer = catalog[recorded.operation.artifact.id],
                      recorded.operation.artifact == NavigationMapArtifactPin(offer),
                      !installed.contains(where: { $0.offer.id == offer.id }) {
                transfer = .failed(offer, recorded.failure)
            }
            for task in tasks where task.taskID != matchingTask?.taskID {
                await transport.cancel(taskID: task.taskID)
            }
            try await store.cleanOrphans()
            isReady = true
            storageUnavailable = terminalFailure != nil
            if backgroundEventsDrained { await finishBackgroundDelivery() }
        } catch {
            storageUnavailable = true
        }
    }

    private func receive(_ event: NavigationMapTransferEvent) async {
        if case .finishedEvents = event {
            await finishBackgroundDelivery()
            return
        }
        guard isReady else { return }
        switch event {
        case let .progress(id, bytes):
            guard let operation, operation.id == id,
                  case let .downloading(offer, previous) = transfer else { return }
            if bytes > offer.byteCount {
                await fail(.integrity, operation: operation, offer: offer)
            } else if bytes > previous {
                transfer = .downloading(offer, bytes)
            }
        case let .staged(id):
            guard let operation, operation.id == id else {
                await store.discardStaged(id)
                return
            }
            if case let .downloading(offer, _) = transfer { startVerification(operation, offer: offer) }
        case let .failed(id, failure):
            guard let operation, operation.id == id,
                  case let .downloading(offer, _) = transfer else { return }
            await fail(failure, operation: operation, offer: offer)
        case .finishedEvents:
            break
        }
    }

    private func startVerification(_ operation: NavigationMapOperation, offer: NavigationMapOffer) {
        guard verification == nil else { return }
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
                storageUnavailable = false
                transfer = .idle
            } catch let error as CocoaError
                where [.fileReadNoPermission, .fileWriteNoPermission].contains(error.code) && !protectedDataAvailable() {
                // The receipt and complete file are retried on protected-data availability.
            } catch {
                await fail(NavigationMapFailure.writing(error), operation: operation, offer: offer)
            }
        }
    }

    private func fail(_ failure: NavigationMapFailure, operation: NavigationMapOperation, offer: NavigationMapOffer) async {
        guard self.operation == operation else { return }
        do {
            _ = try await store.abandon(operation, failure: failure)
            await transport.cancel(operationID: operation.id)
            guard self.operation == operation else { return }
            self.operation = nil
            terminalFailure = nil
            storageUnavailable = false
        } catch {
            terminalFailure = failure
            storageUnavailable = true
        }
        transfer = .failed(offer, failure)
        completeBackgroundEventsIfReady()
    }

    private func finishBackgroundDelivery() async {
        if let operation, operation.id == awaitingBackgroundDelivery,
           case let .downloading(offer, _) = transfer {
            await fail(.interrupted, operation: operation, offer: offer)
        }
        awaitingBackgroundDelivery = nil
        backgroundEventsDrained = !backgroundCompletions.isEmpty
        completeBackgroundEventsIfReady()
        if backgroundEventsDrained, handoffDeadline == nil {
            // If the receipt stays inaccessible, return UIKit's drained handler and retry the durable operation later.
            handoffDeadline = Task { [weak self, backgroundHandoffGrace] in
                do { try await Task.sleep(for: backgroundHandoffGrace) }
                catch { return }
                self?.completeBackgroundEvents()
            }
        }
    }

    private func completeBackgroundEventsIfReady() {
        guard isReady, terminalFailure == nil else { return }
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
