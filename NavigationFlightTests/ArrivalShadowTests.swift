import FlightEvidenceCore
import Foundation
import Testing
@testable import NavigationFlight

@Suite("Bounded optional shadow capture")
@MainActor
struct ArrivalShadowTests {
    private final class Clock {
        var time = 100.0
        var date: Date { Date(timeIntervalSince1970: time) }
    }

    @Test("Shadow is opt-in, retains precise clocks, and continues only within post-closure bound")
    func boundedPostClosure() async throws {
        let clock = Clock()
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let controller = ArrivalShadowController(directory: directory, uptime: { clock.time }, now: { clock.date })
        let hub = AircraftLocationService(source: ShadowSource())
        let flightID = UUID()
        await controller.configure(flightID: flightID, hub: hub)
        #expect(!controller.isCapturing)
        await controller.start()
        #expect(controller.isCapturing)
        var sample = AircraftLocationSample(coordinate: .init(latitudeDegrees: 32, longitudeDegrees: 34.8), observedAt: Date(timeIntervalSince1970: 100.125), horizontalAccuracyMeters: 3,
            altitudeMeters: 50, verticalAccuracyMeters: 5, trueCourseDegrees: 0, courseAccuracyDegrees: 1, groundSpeedMetersPerSecond: 0, speedAccuracyMetersPerSecond: 0.2)
        sample.receiptUptimeSeconds = 100.25
        clock.time = 100.25
        await controller.consume(.sample(sample, receivedAt: clock.date))
        controller.productionClosed(nil, flightID: flightID)
        clock.time = 699
        await controller.tick()
        #expect(controller.isCapturing)
        clock.time = 701
        await controller.tick()
        #expect(!controller.isCapturing)
        let file = try #require(controller.files.first)
        let rawData = try Data(contentsOf: file)
        let replay = try ArrivalShadowReplay.replay(rawData)
        #expect(replay.counts.values.reduce(0, +) == 1)
        #expect(replay.retainedProductionPolicy != nil)
        #expect(!replay.discardedTornTail)
        var tornData = rawData
        tornData.append(contentsOf: "{torn".utf8)
        #expect(try ArrivalShadowReplay.replay(tornData).discardedTornTail)
        let rows = try rawData.split(separator: 0x0a).map { try ArrivalShadowCodec().decodeLine(Data($0)) }
        let observation = try #require(rows.first { $0.kind == .observation })
        #expect(observation.originalFixReferenceSeconds == sample.observedAt.timeIntervalSinceReferenceDate)
        #expect(observation.sourceReceiptMonotonicSeconds == 100.25)
        #expect(observation.wallClock == clockDate(100.25))
        #expect(rows.contains { $0.kind == .productionClosed })
        #expect(rows.last?.kind == .stopped)
        await controller.start()
        #expect(!controller.isCapturing) // closure cannot be renewed by restarting shadow
    }

    @Test("Observation cap, manual stop and replacement never rearm capture")
    func explicitLimits() async throws {
        let clock = Clock()
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        var bounds = ArrivalShadowController.Bounds()
        bounds.maximumObservations = 1
        let controller = ArrivalShadowController(directory: directory, bounds: bounds, uptime: { clock.time }, now: { clock.date })
        await controller.configure(flightID: UUID(), hub: AircraftLocationService(source: ShadowSource()))
        await controller.start()
        let sample = AircraftLocationSample(coordinate: .init(latitudeDegrees: 32, longitudeDegrees: 34), observedAt: clock.date, horizontalAccuracyMeters: 3, trueCourseDegrees: nil, courseAccuracyDegrees: nil, groundSpeedMetersPerSecond: 0, speedAccuracyMetersPerSecond: 1)
        await controller.consume(.sample(sample, receivedAt: clock.date))
        await controller.tick()
        #expect(!controller.isCapturing)
        await controller.configure(flightID: UUID(), hub: AircraftLocationService(source: ShadowSource()))
        await controller.start()
        await controller.stop()
        #expect(!controller.isCapturing)
        await controller.configure(flightID: nil, hub: nil)
        await controller.start()
        #expect(!controller.isCapturing)
    }

    @Test("A stale closure/stop for another Flight cannot truncate this shadow session")
    func staleClosureIsIgnored() async {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let controller = ArrivalShadowController(directory: directory)
        await controller.configure(flightID: UUID(), hub: AircraftLocationService(source: ShadowSource()))
        await controller.start()
        let wrongFlight = UUID()
        controller.productionClosed(nil, flightID: wrongFlight)
        await controller.stop(expectedFlightID: wrongFlight)
        #expect(!controller.productionHasClosed)
        #expect(controller.isCapturing)
        await controller.stop()
    }

    @Test("Dropped source observations remain an explicit sidecar gap even within three seconds")
    func sourceSequenceGap() async throws {
        let clock = Clock()
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let controller = ArrivalShadowController(directory: directory, uptime: { clock.time }, now: { clock.date })
        await controller.configure(flightID: UUID(), hub: AircraftLocationService(source: ShadowSource()))
        await controller.start()
        let acquisition = UUID()
        for sequence in [UInt64(1), UInt64(3)] {
            var sample = AircraftLocationSample(coordinate: .init(latitudeDegrees: 32, longitudeDegrees: 34), observedAt: clock.date, horizontalAccuracyMeters: 3,
                altitudeMeters: 50, verticalAccuracyMeters: 5, trueCourseDegrees: nil, courseAccuracyDegrees: nil, groundSpeedMetersPerSecond: 0, speedAccuracyMetersPerSecond: 0.2)
            sample.sourceAcquisitionIdentifier = acquisition
            sample.sourceObservationSequence = sequence
            sample.receiptUptimeSeconds = clock.time
            await controller.consume(.sample(sample, receivedAt: clock.date))
            clock.time += 1
        }
        await controller.stop()
        let rows = try Data(contentsOf: #require(controller.files.first)).split(separator: 0x0a).map { try ArrivalShadowCodec().decodeLine(Data($0)) }
        #expect(rows.contains { $0.kind == .interruption && $0.reason?.contains("sequence gap") == true })
        let observations = rows.filter { $0.kind == .observation }
        #expect(observations.count == 2)
        #expect(observations[0].segmentIdentifier != observations[1].segmentIdentifier)
    }

    @Test("Replacement during an awaited location start cannot attach an old shadow to a new Flight")
    func replacementDuringStart() async {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = HeldShadowSource()
        let controller = ArrivalShadowController(directory: directory)
        await controller.configure(flightID: UUID(), hub: AircraftLocationService(source: source))
        let start = Task { await controller.start() }
        await source.waitUntilBeginning()
        let newFlight = UUID()
        await controller.configure(flightID: newFlight, hub: AircraftLocationService(source: ShadowSource()))
        #expect(controller.isTransitioning)
        await controller.start() // forbidden while the old acquisition is in flight
        #expect(!controller.isCapturing)
        await source.release()
        await start.value
        #expect(controller.flightID == newFlight)
        #expect(!controller.isCapturing)
        #expect(!controller.isTransitioning)
        #expect(await source.endCount == 1)
    }

    private func clockDate(_ value: Double) -> Date { Date(timeIntervalSince1970: value) }
}

private struct ShadowSource: AircraftLocationSource {
    func updates() -> AsyncThrowingStream<LocationSourceEvent, Error> { AsyncThrowingStream { _ in } }
    func requestWhenInUseAuthorization() async {}
}

private actor HeldShadowSource: AircraftLocationSource {
    private var beginning = false
    private var waiter: CheckedContinuation<Void, Never>?
    private var resumeStart: CheckedContinuation<Void, Never>?
    private(set) var endCount = 0
    nonisolated func updates() -> AsyncThrowingStream<LocationSourceEvent, Error> { AsyncThrowingStream { _ in } }
    func requestWhenInUseAuthorization() async {}
    func beginShadowActivity() async {
        beginning = true
        waiter?.resume()
        waiter = nil
        await withCheckedContinuation { resumeStart = $0 }
    }
    func endShadowActivity() { endCount += 1 }
    func waitUntilBeginning() async {
        if !beginning { await withCheckedContinuation { waiter = $0 } }
    }
    func release() { resumeStart?.resume(); resumeStart = nil }
}
