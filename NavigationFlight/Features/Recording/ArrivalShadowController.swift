import FlightEvidenceCore
import Foundation
import Observation

/// Local read-only diagnostics; intentionally has no recording engine/store reference.
@MainActor
@Observable
final class ArrivalShadowController {
    nonisolated struct Bounds: Codable, Equatable, Sendable {
        var maximumDuration = 4 * 60 * 60.0
        var afterProductionClosure = 10 * 60.0
        var maximumObservations = 30_000
        var maximumBytes = 32 * 1024 * 1024
        var retainedSessions = 3
    }

    private(set) var productionHasClosed = false
    private(set) var isCapturing = false
    private var transitionCount = 0
    var isTransitioning: Bool { transitionCount > 0 }
    private(set) var status = "Not capturing"
    private(set) var files: [URL] = []
    private(set) var observationCount = 0
    private(set) var failure: String?
    private(set) var flightID: UUID?
    private let directory: URL
    private let bounds: Bounds
    private let uptime: () -> Double
    private let now: () -> Date
    private let codec = ArrivalShadowCodec()
    private var hub: AircraftLocationService?
    private var activeHub: AircraftLocationService?
    private var task: Task<Void, Never>?
    private var timer: Task<Void, Never>?
    private var handle: FileHandle?
    private var bytes = 0
    private var sequence: UInt64 = 0
    private var segment = UUID()
    private var continuousStart: ContinuousClock.Instant?
    private var continuousClosure: ContinuousClock.Instant?
    private var startedAt = 0.0
    private var closedAt: Double?
    private var lastFlush = 0.0
    private var lastReceiptUptime: Double?
    private var lastSourceSequence: UInt64?
    private var sourceAcquisitionID: UUID?
    private var lastFixDate: Date?
    private var previousReset: ArrivalDetectionExperiment.Reason?
    private var previousReason: ArrivalDetectionExperiment.Reason?
    private var capturedProductionPolicy = PhysicalFlightDetectionPolicySnapshot.production
    private var detector = ArrivalDetectionExperiment(policy: .sequence3)
    private var latestHeading: (degrees: Double, accuracy: Double?, observedAt: Date)?
    private var latestBarometer: ArrivalDetectionExperiment.Barometer?
    private var latestBarometerTiming: SupplementalSensorEvent.BarometerTiming?
    private var generation = UUID()
    private var captureID = UUID()

    init(directory: URL? = nil, bounds: Bounds = .init(), uptime: @escaping () -> Double = { ProcessInfo.processInfo.systemUptime }, now: @escaping () -> Date = Date.init) {
        self.directory = directory ?? URL.documentsDirectory.appending(path: "ArrivalShadow", directoryHint: .isDirectory)
        self.bounds = bounds
        self.uptime = uptime
        self.now = now
        refreshFiles()
    }

    func configure(flightID: UUID?, hub: AircraftLocationService?, productionPolicy: PhysicalFlightDetectionPolicySnapshot = .production) async {
        guard self.flightID != flightID || self.hub == nil else { return }
        transitionCount += 1
        defer { transitionCount -= 1 }
        let token = UUID()
        generation = token
        await stop(reason: "Flight replaced/disarmed")
        guard generation == token else { return }
        self.flightID = flightID
        self.hub = hub
        capturedProductionPolicy = productionPolicy
        productionHasClosed = false
    }

    func start() async {
        guard !isCapturing, !isTransitioning, !productionHasClosed, let flightID, let hub else { return }
        transitionCount += 1
        defer { transitionCount -= 1 }
        let token = generation
        captureID = UUID()
        let expectedCapture = captureID
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var directoryURL = directory
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directoryURL.setResourceValues(values)
            refreshFiles()
            while files.count >= bounds.retainedSessions, let oldest = files.last {
                try FileManager.default.removeItem(at: oldest)
                files.removeLast()
            }
            let url = directory.appending(path: "\(UUID().uuidString).arrivalshadow")
            guard FileManager.default.createFile(atPath: url.path, contents: nil) else { throw CocoaError(.fileWriteUnknown) }
            handle = try FileHandle(forWritingTo: url)
            detector = ArrivalDetectionExperiment(policy: .sequence3, entryPolicy: capturedProductionPolicy.policy)
            latestBarometer = nil
            latestBarometerTiming = nil
            latestHeading = nil
            sequence = 0
            bytes = 0
            observationCount = 0
            closedAt = nil
            continuousClosure = nil
            continuousStart = .now
            startedAt = uptime()
            lastFlush = startedAt
            lastFixDate = nil
            lastReceiptUptime = nil
            sourceAcquisitionID = nil
            lastSourceSequence = nil
            previousReason = nil
            previousReset = nil
            segment = UUID()
            failure = nil
            var header = row(.header)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            header.policyJSON = String(decoding: try encoder.encode(detector.policy), as: UTF8.self)
            header.captureBoundsJSON = String(decoding: try encoder.encode(bounds), as: UTF8.self)
            header.productionPolicyJSON = String(decoding: try encoder.encode(capturedProductionPolicy), as: UTF8.self)
            header.reason = "ContinuousClock absolute limits include device sleep. Read-only opt-in; 4h/30000 observations/32MiB maximum; 10min after production closure. No closure authority."
            try append(header, synchronize: true)
            isCapturing = true
            status = "Capturing shadow evidence"
            let updates = await hub.recordingUpdates(bufferLimit: 256)
            await hub.startMonitoring(scope: .arrivalShadow)
            guard generation == token, isCapturing, self.flightID == flightID else {
                await hub.stopMonitoring(scope: .arrivalShadow)
                return
            }
            activeHub = hub
            refreshFiles()
            task = Task { [weak self] in
                for await event in updates {
                    guard !Task.isCancelled, let self, self.generation == token, self.isCapturing else { return }
                    await self.consume(event)
                }
            }
            timer = Task { [weak self] in
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(1)) } catch { return }
                    guard let self, self.generation == token, self.isCapturing else { return }
                    await self.tick()
                }
            }
        } catch {
            failure = "Shadow capture could not start: \(error.localizedDescription)"
            await stop(reason: "Storage failure", expectedCapture: expectedCapture)
        }
    }

    func ingestSupplemental(_ event: SupplementalSensorEvent) {
        guard isCapturing else { return }
        switch event {
        case .relativeBarometricAltitude(let meters, let observedAt, let timing):
            latestBarometer = .init(relativeAltitudeMeters: meters, observedAt: observedAt)
            latestBarometerTiming = timing
        case .deviceHeading(let degrees, let accuracy, let observedAt):
            latestHeading = (degrees, accuracy, observedAt)
        }
    }

    func productionClosed(_ closure: FlightRecordingClosure?, flightID: UUID) {
        guard self.flightID == flightID else { return }
        productionHasClosed = true
        guard isCapturing, closedAt == nil else { return }
        closedAt = uptime()
        continuousClosure = .now
        var marker = row(.productionClosed)
        marker.reason = closure.map { "Historical production closure: \($0.outcome), \($0.cause), at \($0.closedAt.timeIntervalSince1970). Sidecar only continues." }
        do { try append(marker, synchronize: true) }
        catch { failure = "Shadow marker write failed: \(error.localizedDescription)" }
    }

    func stop(reason: String = "Pilot stopped shadow capture", expectedFlightID: UUID? = nil, expectedCapture: UUID? = nil) async {
        guard expectedFlightID.map({ $0 == flightID }) ?? true,
              expectedCapture.map({ $0 == captureID }) ?? true else { return }
        transitionCount += 1
        defer { transitionCount -= 1 }
        task?.cancel()
        timer?.cancel()
        task = nil
        timer = nil
        if handle != nil {
            var footer = row(.stopped)
            footer.reason = reason
            do {
                try append(footer, synchronize: true)
            } catch { failure = "Shadow save failed: \(error.localizedDescription)" }
            try? handle?.close()
            handle = nil
        }
        isCapturing = false
        status = reason
        let oldHub = activeHub
        activeHub = nil
        refreshFiles()
        if let oldHub { await oldHub.stopMonitoring(scope: .arrivalShadow) }
    }

    func consume(_ event: LocationSourceEvent) async {
        guard isCapturing else { return }
        let expectedCapture = captureID
        if await enforceBounds(expectedCapture: expectedCapture) { return }
        guard captureID == expectedCapture, isCapturing else { return }
        do {
            switch event {
            case .sample(let sample, let receivedAt):
                if let lastFixDate, sample.observedAt.timeIntervalSince(lastFixDate) > detector.policy.maximumGap {
                    try interrupt("Observed capture gap")
                }
                let receipt = sample.receiptUptimeSeconds ?? uptime()
                if let lastReceiptUptime, receipt - lastReceiptUptime > detector.policy.maximumGap {
                    try interrupt("Receipt delivery gap")
                }
                if let prior = sourceAcquisitionID, let current = sample.sourceAcquisitionIdentifier, prior != current {
                    try interrupt("Location source acquisition restarted")
                }
                if sourceAcquisitionID == sample.sourceAcquisitionIdentifier,
                   let previous = lastSourceSequence, let current = sample.sourceObservationSequence,
                   current <= previous || current - previous != 1 {
                    try interrupt("Source observation sequence gap/regression: \(previous) -> \(current)")
                }
                sourceAcquisitionID = sample.sourceAcquisitionIdentifier
                lastSourceSequence = sample.sourceObservationSequence
                lastReceiptUptime = receipt
                sequence += 1
                observationCount += 1
                var observation = ArrivalDetectionExperiment.Observation(sample: sample, receivedAt: receivedAt, monotonicTime: .seconds(receipt))
                observation.barometer = latestBarometer
                let events = detector.process(observation)
                var raw = row(.observation)
                raw.wallClock = receivedAt
                raw.monotonicSeconds = receipt
                raw.sourceReceiptMonotonicSeconds = sample.receiptUptimeSeconds
                raw.sourceObservationSequence = sample.sourceObservationSequence
                raw.sourceAcquisitionIdentifier = sample.sourceAcquisitionIdentifier
                raw.originalFixReferenceSeconds = sample.observedAt.timeIntervalSinceReferenceDate
                raw.sample = .init(latitudeDegrees: sample.coordinate.latitudeDegrees, longitudeDegrees: sample.coordinate.longitudeDegrees,
                    observedAt: sample.observedAt, horizontalAccuracyMeters: sample.horizontalAccuracyMeters,
                    altitudeMeters: sample.altitudeMeters, verticalAccuracyMeters: sample.verticalAccuracyMeters,
                    groundSpeedMetersPerSecond: sample.groundSpeedMetersPerSecond, speedAccuracyMetersPerSecond: sample.speedAccuracyMetersPerSecond,
                    courseDegrees: sample.trueCourseDegrees, courseAccuracyDegrees: sample.courseAccuracyDegrees,
                    barometricAltitudeMeters: latestBarometer?.relativeAltitudeMeters,
                    deviceHeadingDegrees: latestHeading?.degrees, deviceHeadingAccuracyDegrees: latestHeading?.accuracy)
                raw.barometerObservedAt = latestBarometer?.observedAt
                raw.barometerMeasurementUptimeSeconds = latestBarometerTiming?.measurementUptimeSeconds
                raw.barometerReceivedAt = latestBarometerTiming?.receivedAt
                raw.barometerReceiptUptimeSeconds = latestBarometerTiming?.receiptUptimeSeconds
                raw.deviceHeadingObservedAt = latestHeading?.observedAt
                try append(raw)
                if detector.reason != previousReason || detector.lastResetReason != previousReset || !events.isEmpty {
                    try decision(events)
                }
                lastFixDate = sample.observedAt
                previousReason = detector.reason
                previousReset = detector.lastResetReason
            case .signalLost, .servicesDisabled, .authorization(.denied), .authorization(.restricted):
                try interrupt(String(describing: event))
            case .authorization: break
            }
        } catch {
            failure = "Shadow capture stopped: \(error.localizedDescription)"
            await stop(reason: "Storage failure", expectedCapture: expectedCapture)
        }
    }

    func tick() async {
        let expectedCapture = captureID
        guard isCapturing, !(await enforceBounds(expectedCapture: expectedCapture)), captureID == expectedCapture, isCapturing else { return }
        let oldReason = detector.reason
        let events = detector.advanceTime(.seconds(uptime()))
        do {
            if oldReason != detector.reason || !events.isEmpty { try decision(events) }
            if uptime() - lastFlush >= 5 { try handle?.synchronize(); lastFlush = uptime() }
        } catch {
            failure = "Shadow flush failed: \(error.localizedDescription)"
            await stop(reason: "Storage failure", expectedCapture: expectedCapture)
        }
    }

    private func enforceBounds(expectedCapture: UUID) async -> Bool {
        guard captureID == expectedCapture, isCapturing else { return true }
        let elapsed = uptime() - startedAt
        let continuousElapsed = continuousStart.map { $0.duration(to: .now) } ?? .zero
        let continuousAfterClosure = continuousClosure.map { $0.duration(to: .now) } ?? .zero
        if elapsed >= bounds.maximumDuration || continuousElapsed >= .seconds(bounds.maximumDuration)
            || (continuousClosure != nil && continuousAfterClosure >= .seconds(bounds.afterProductionClosure)) || observationCount >= bounds.maximumObservations || bytes >= bounds.maximumBytes - 4096
            || closedAt.map({ uptime() - $0 >= bounds.afterProductionClosure }) == true {
            await stop(reason: "Shadow capture reached its time/storage bound", expectedCapture: expectedCapture)
            return true
        }
        return false
    }

    private func interrupt(_ reason: String) throws {
        let events = detector.interrupt()
        segment = UUID()
        var marker = row(.interruption)
        marker.reason = reason
        marker.state = detector.state.rawValue
        marker.events = events.map(\.diagnosticDescription)
        try append(marker, synchronize: true)
    }

    private func decision(_ events: [PhysicalFlightDetector.Event]) throws {
        var value = row(.decision)
        value.state = detector.state.rawValue
        value.phase = detector.diagnosticPhase
        value.reason = detector.reason.rawValue
        value.resetReason = detector.lastResetReason?.rawValue
        value.landingSupportSeconds = detector.landingSupportSeconds
        value.stopSupportSeconds = detector.stopSupportSeconds
        value.gpsSlopeMetersPerSecond = detector.gpsTrend?.slope
        value.gpsResidualMeters = detector.gpsTrend?.medianAbsoluteResidual
        value.distanceFromStopAnchorMeters = detector.stationaryDistanceMeters
        value.lowSpeedSupportSeconds = detector.decelerationSupport?.lowSpanSeconds
        value.highSpeedSupportSeconds = detector.highSpeedSupportSeconds
        value.events = events.map { $0.diagnosticDescription }
        try append(value, synchronize: true)
    }

    private func row(_ kind: ArrivalShadowRecord.Kind) -> ArrivalShadowRecord {
        var row = ArrivalShadowRecord(kind: kind, flightIdentifier: flightID ?? UUID(), wallClock: now())
        row.monotonicSeconds = uptime()
        row.sequence = sequence
        row.segmentIdentifier = segment
        return row
    }

    private func append(_ row: ArrivalShadowRecord, synchronize: Bool = false) throws {
        let data = try codec.encode(row)
        guard bytes + data.count <= bounds.maximumBytes else { throw CocoaError(.fileWriteOutOfSpace) }
        try handle?.write(contentsOf: data)
        bytes += data.count
        if synchronize || uptime() - lastFlush >= 5 { try handle?.synchronize(); lastFlush = uptime() }
    }

    private func refreshFiles() {
        files = ((try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.creationDateKey])) ?? [])
            .filter { $0.pathExtension == "arrivalshadow" }
            .sorted { ((try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast) > ((try? $1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast) }
    }
}
