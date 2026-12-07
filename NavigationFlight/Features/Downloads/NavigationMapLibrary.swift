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

    let catalog: NavigationMapCatalog
    private(set) var installed: [InstalledNavigationMap] = []
    private(set) var activeSelection = NavigationMapSelection.bundledNorth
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
        transfer = .preparing(offer)
        do {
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
            installed = try await store.installed(catalog: catalog)
            activeSelection = try await store.activeSelection()
            unavailableReleaseOperationID = try await store.unavailableReleaseOperationID()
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
