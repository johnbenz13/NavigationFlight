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

    @Test("Replay retains stop revocation at expiry and interruption, including reacquisition", arguments: ["expiry", "interruption"])
    func replayRevocation(boundary: String) throws {
        let codec = ArrivalShadowCodec()
        let flightID = UUID()
        var segment = UUID()
        var header = ArrivalShadowRecord(kind: .header, flightIdentifier: flightID, wallClock: clockDate(0))
        header.policyJSON = String(decoding: try JSONEncoder().encode(ArrivalExperimentPolicy.sequence3), as: UTF8.self)
        var data = try codec.encode(header)
        var live = ArrivalDetectionExperiment(policy: .sequence3)
        var expected: [String] = []
        var position = 0.0
        func observation(_ time: Int) -> ArrivalDetectionExperiment.Observation {
            let altitude: Double = time <= 60 ? 400 : time < 180 ? 100 + Double(180 - time) * 2.5 : 100
            let speed: Double = time <= 170 ? 35 : time <= 200 ? 35 - Double(time - 170) : time <= 245 ? 5 : max(0, 5 - Double(time - 245))
            position += speed
            let date = clockDate(Double(time))
            return .init(sample: .init(coordinate: .init(latitudeDegrees: 32 + position / 111_195, longitudeDegrees: 34.8),
                observedAt: date, horizontalAccuracyMeters: 3, altitudeMeters: altitude, verticalAccuracyMeters: 5,
                trueCourseDegrees: 0, courseAccuracyDegrees: 1, groundSpeedMetersPerSecond: speed, speedAccuracyMetersPerSecond: 0.2),
                receivedAt: date, monotonicTime: .seconds(time))
        }
        for time in Array(0...450) + Array(457...650) {
            if time == 457 {
                segment = UUID()
                let events = boundary == "expiry" ? live.advanceTime(.seconds(456)) : live.interrupt()
                #expect(events == [.correction(previous: .stopped, corrected: .landedAwaitingStop)])
                expected += events.map(\.diagnosticDescription)
                var row = ArrivalShadowRecord(kind: boundary == "expiry" ? .decision : .interruption,
                    flightIdentifier: flightID, wallClock: clockDate(456))
                row.monotonicSeconds = 456
                // Legacy expiry decisions need not repeat the preceding segment ID.
                row.segmentIdentifier = boundary == "expiry" ? nil : segment
                row.state = live.state.rawValue
                row.reason = live.reason.rawValue
                row.events = events.map(\.diagnosticDescription)
                data.append(try codec.encode(row))
            }
            let value = observation(time)
            expected += live.process(value).map(\.diagnosticDescription)
            var row = ArrivalShadowRecord(kind: .observation, flightIdentifier: flightID, wallClock: value.receivedAt)
            row.monotonicSeconds = Double(time)
            row.sourceReceiptMonotonicSeconds = Double(time)
            row.sequence = UInt64(time + 1)
            row.segmentIdentifier = segment
            row.sample = .init(latitudeDegrees: value.sample.coordinate.latitudeDegrees, longitudeDegrees: 34.8,
                observedAt: value.sample.observedAt, horizontalAccuracyMeters: 3, altitudeMeters: value.sample.altitudeMeters,
                verticalAccuracyMeters: 5, groundSpeedMetersPerSecond: value.sample.groundSpeedMetersPerSecond,
                speedAccuracyMetersPerSecond: 0.2, courseDegrees: 0, courseAccuracyDegrees: 1)
            data.append(try codec.encode(row))
        }
        let replay = try ArrivalShadowReplay.replay(data)
        #expect(replay.transitions.map(\.event) == expected)
        #expect(replay.terminalState == live.state.rawValue)
        #expect(replay.transitions.filter { $0.event == "sustainedStopDetected" }.count == 2)
    }

    @Test("Delayed barometer readings preserve measurement and receipt clocks and stay stale")
    func delayedBarometerTiming() async throws {
        let clock = Clock()
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let controller = ArrivalShadowController(directory: directory, uptime: { clock.time }, now: { clock.date })
        await controller.configure(flightID: UUID(), hub: AircraftLocationService(source: ShadowSource()))
        await controller.start()
        var position = 0.0
        for time in 0...450 {
            clock.time = 100 + Double(time)
            let sensor = try #require(SupplementalSensorEvent.measuredBarometricAltitude(
                meters: -Double(time), measurementUptimeSeconds: clock.time - 10,
                receivedAt: clock.date, receiptUptimeSeconds: clock.time))
            controller.ingestSupplemental(sensor)
            let altitude: Double = time <= 60 ? 400 : time < 180 ? 100 + Double(180 - time) * 2.5 : 100
            let speed: Double = time <= 170 ? 35 : time <= 200 ? 35 - Double(time - 170) : time <= 245 ? 5 : max(0, 5 - Double(time - 245))
            position += speed
            var sample = AircraftLocationSample(coordinate: .init(latitudeDegrees: 32 + position / 111_195, longitudeDegrees: 34.8),
                observedAt: clock.date, horizontalAccuracyMeters: 3, altitudeMeters: altitude, verticalAccuracyMeters: 5,
                trueCourseDegrees: 0, courseAccuracyDegrees: 1, groundSpeedMetersPerSecond: speed, speedAccuracyMetersPerSecond: 0.2)
            sample.receiptUptimeSeconds = clock.time
            await controller.consume(.sample(sample, receivedAt: clock.date))
        }
        await controller.stop()
        let data = try Data(contentsOf: #require(controller.files.first))
        let rows = try data.split(separator: 0x0a).map { try ArrivalShadowCodec().decodeLine(Data($0)) }
        let observation = try #require(rows.last { $0.kind == .observation })
        #expect(observation.schemaVersion == 2)
        #expect(observation.barometerMeasurementUptimeSeconds == 540)
        #expect(observation.barometerReceiptUptimeSeconds == 550)
        #expect(observation.barometerReceivedAt == clockDate(550))
        #expect(observation.barometerObservedAt == clockDate(540))
        let replay = try ArrivalShadowReplay.replay(data)
        #expect(replay.barometerTimingStatus.contains("Original barometer measurement uptime"))
        #expect(replay.counts["barometerDisagreement"] == nil)
        // The delayed descending sensor stream is unavailable, not fresh conflicting evidence.
        #expect(replay.transitions.contains { $0.event == "landingDetected" })
        #expect(replay.transitions.contains { $0.event == "sustainedStopDetected" })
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
