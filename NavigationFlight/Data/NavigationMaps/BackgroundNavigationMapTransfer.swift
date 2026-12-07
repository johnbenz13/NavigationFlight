import Darwin
import Foundation

nonisolated struct NavigationMapTransferTask: Sendable {
    let taskID: Int
    let operationID: UUID?
    let url: URL?
    let bytes: Int64
}

nonisolated enum NavigationMapTransferEvent: Sendable {
    case progress(NavigationMapOperation, Int64)
    case staged(NavigationMapOperation)
    case failed(NavigationMapOperation, NavigationMapFailure)
    case finishedEvents
}

@MainActor protocol NavigationMapTransport: AnyObject {
    var events: AsyncStream<NavigationMapTransferEvent> { get }
    func start(_ operation: NavigationMapOperation, offer: NavigationMapOffer)
    func tasks() async -> [NavigationMapTransferTask]
    func cancel(taskID: Int) async
    func cancel(operationID: UUID) async
}

@MainActor final class BackgroundNavigationMapTransfer: NavigationMapTransport {
    static let identifier = "com.bensaidj.NavigationFlight.navigation-maps.v1"

    let events: AsyncStream<NavigationMapTransferEvent>
    private let delegate: Delegate
    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.background(withIdentifier: Self.identifier)
        configuration.sessionSendsLaunchEvents = true
        configuration.isDiscretionary = false
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        return URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil)
    }()

    init(paths: NavigationMapPaths, catalog: NavigationMapCatalog) {
        let stream = AsyncStream.makeStream(of: NavigationMapTransferEvent.self)
        events = stream.stream
        delegate = Delegate(paths: paths, catalog: catalog, events: stream.continuation)
    }

    func start(_ operation: NavigationMapOperation, offer: NavigationMapOffer) {
        let task = session.downloadTask(with: offer.url)
        task.taskDescription = operation.id.uuidString
        task.resume()
    }

    func tasks() async -> [NavigationMapTransferTask] {
        await session.allTasks.compactMap { task in
            guard task.state == .running || task.state == .suspended else { return nil }
            return NavigationMapTransferTask(
                taskID: task.taskIdentifier, operationID: task.taskDescription.flatMap(UUID.init(uuidString:)),
                url: task.originalRequest?.url, bytes: task.countOfBytesReceived
            )
        }
    }

    func cancel(taskID: Int) async {
        await session.allTasks.first { $0.taskIdentifier == taskID }?.cancel()
    }

    func cancel(operationID: UUID) async {
        for task in await session.allTasks where task.taskDescription == operationID.uuidString {
            task.cancel()
        }
    }

    private nonisolated final class Delegate: NSObject, URLSessionDownloadDelegate {
        private let paths: NavigationMapPaths
        private let catalog: NavigationMapCatalog
        private let events: AsyncStream<NavigationMapTransferEvent>.Continuation

        init(paths: NavigationMapPaths, catalog: NavigationMapCatalog, events: AsyncStream<NavigationMapTransferEvent>.Continuation) {
            self.paths = paths
            self.catalog = catalog
            self.events = events
        }

        func urlSession(
            _ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
            totalBytesWritten total: Int64, totalBytesExpectedToWrite expected: Int64
        ) {
            guard let (operation, offer) = identity(downloadTask) else { downloadTask.cancel(); return }
            guard total <= offer.byteCount else {
                events.yield(.failed(operation, .integrity))
                downloadTask.cancel()
                return
            }
            // Coalesce socket callbacks at the displayed MB resolution. Always publish the final count.
            let interval: Int64 = 1_000_000
            if total == offer.byteCount || total / interval != (total - bytesWritten) / interval {
                events.yield(.progress(operation, total))
            }
        }

        func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
            guard let (operation, offer) = identity(downloadTask) else { return }
            if let failure = NavigationMapRelease.responseFailure(downloadTask.response, for: offer.url) {
                events.yield(.failed(operation, failure))
                return
            }
            let staged = paths.staged(operation)
            do {
                let values = try location.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
                guard values.isRegularFile == true, values.fileSize.map(Int64.init) == offer.byteCount else {
                    events.yield(.failed(operation, .integrity))
                    return
                }
                // URLSession deletes this file when the callback returns.
                try paths.takeCustody(of: location, at: staged)
            } catch let error as NSError where error.domain == NSPOSIXErrorDomain && error.code == Int(EEXIST) {
                // A duplicate delegate callback must leave the first complete staged file intact.
                return
            } catch {
                events.yield(.failed(operation, NavigationMapFailure.writing(error)))
                return
            }
            do {
                try paths.protect(staged)
            } catch CocoaError.fileWriteNoPermission {
                // The complete file can be reopened when protected data becomes available.
            } catch {
                try? FileManager.default.removeItem(at: staged)
                events.yield(.failed(operation, NavigationMapFailure.writing(error)))
                return
            }
            events.yield(.staged(operation))
        }

        func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            guard let (operation, _) = identity(task), let error else { return }
            events.yield(.failed(operation, NavigationMapRelease.transferFailure(error)))
        }

        func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
            events.yield(.finishedEvents)
        }

        private func identity(_ task: URLSessionTask) -> (NavigationMapOperation, NavigationMapOffer)? {
            guard let id = task.taskDescription.flatMap(UUID.init(uuidString:)),
                  let offer = catalog.offers.first(where: { $0.url == task.originalRequest?.url }) else { return nil }
            return (NavigationMapOperation(id: id, offer: offer), offer)
        }
    }
}
