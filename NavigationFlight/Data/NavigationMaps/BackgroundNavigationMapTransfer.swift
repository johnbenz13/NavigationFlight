import Foundation

nonisolated struct NavigationMapTransferTask: Sendable {
    let taskID: Int
    let operationID: UUID?
    let url: URL?
    let bytes: Int64
}

nonisolated enum NavigationMapTransferEvent: Sendable {
    case progress(UUID, Int64)
    case staged(UUID)
    case failed(UUID, NavigationMapFailure)
    case finishedEvents
}

@MainActor protocol NavigationMapTransport: AnyObject {
    var events: AsyncStream<NavigationMapTransferEvent> { get }
    func start(_ operation: NavigationMapOperation, offer: NavigationMapOffer)
    func tasks() async -> [NavigationMapTransferTask]
    func cancel(taskID: Int)
    func cancel(operationID: UUID)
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
        await session.allTasks.map { task in
            NavigationMapTransferTask(
                taskID: task.taskIdentifier, operationID: task.taskDescription.flatMap(UUID.init(uuidString:)),
                url: task.originalRequest?.url, bytes: task.countOfBytesReceived
            )
        }
    }

    func cancel(taskID: Int) {
        Task {
            await session.allTasks.first { $0.taskIdentifier == taskID }?.cancel()
        }
    }

    func cancel(operationID: UUID) {
        Task {
            await session.allTasks.first { $0.taskDescription == operationID.uuidString }?.cancel()
        }
    }

    private nonisolated final class Delegate: NSObject, URLSessionDownloadDelegate {
        private static let assetHosts: Set<String> = [
            "release-assets.githubusercontent.com", "objects.githubusercontent.com", "github-releases.githubusercontent.com"
        ]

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
            guard let (id, offer) = identity(downloadTask) else { downloadTask.cancel(); return }
            guard total <= offer.byteCount else {
                events.yield(.failed(id, .integrity))
                downloadTask.cancel()
                return
            }
            // Coalesce socket callbacks at the displayed MB resolution. Always publish the final count.
            let interval: Int64 = 1_000_000
            if total == offer.byteCount || total / interval != (total - bytesWritten) / interval {
                events.yield(.progress(id, total))
            }
        }

        func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
            guard let (id, offer) = identity(downloadTask) else { return }
            guard let response = downloadTask.response as? HTTPURLResponse,
                  response.statusCode == 200, response.value(forHTTPHeaderField: "Content-Range") == nil,
                  let url = response.url, url.scheme == "https", url.user == nil, url.password == nil,
                  url.port == nil || url.port == 443,
                  url == offer.url || url.host.map(Self.assetHosts.contains) == true else {
                events.yield(.failed(id, .response))
                return
            }
            do {
                let values = try location.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
                guard values.isRegularFile == true, values.fileSize.map(Int64.init) == offer.byteCount else {
                    events.yield(.failed(id, .integrity))
                    return
                }
                // URLSession deletes this file when the callback returns.
                let staged = paths.staged(id)
                try paths.takeCustody(of: location, at: staged)
                do {
                    try paths.protect(staged)
                } catch CocoaError.fileWriteNoPermission {
                    // The complete file can be reopened when protected data becomes available.
                }
                events.yield(.staged(id))
            } catch {
                events.yield(.failed(id, NavigationMapFailure.writing(error)))
            }
        }

        func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            guard let (id, _) = identity(task), let error else { return }
            switch (error as? URLError)?.code {
            case .cancelled:
                events.yield(.failed(id, .interrupted))
            case .cannotCreateFile, .cannotOpenFile, .cannotCloseFile, .cannotWriteToFile, .cannotMoveFile:
                events.yield(.failed(id, .installation))
            default:
                events.yield(.failed(id, .connection))
            }
        }

        func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
            events.yield(.finishedEvents)
        }

        private func identity(_ task: URLSessionTask) -> (UUID, NavigationMapOffer)? {
            guard let id = task.taskDescription.flatMap(UUID.init(uuidString:)),
                  let offer = catalog.offers.first(where: { $0.url == task.originalRequest?.url }) else { return nil }
            return (id, offer)
        }
    }
}
