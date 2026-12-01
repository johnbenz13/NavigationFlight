import Foundation
import Testing
@testable import NavigationFlight

@Suite("Arrival sequence-3 — exposed development scenarios, not release calibration")
struct ArrivalSequenceTests {
    @Test("Descent, rollout, taxi and parking qualify independent of departure elevation", arguments: [30.0, 270.0, -350.0])
    func realisticArrivals(departure: Double) throws {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        // Ground departure followed by climb and en-route repositioning. The same
        // arrival sequence always ends at 100 m, above/below these departures.
        var prologPosition = 0.0
        for time in 0..<240 {
            let altitude: Double
            if time < 30 { altitude = departure }
            else if time < 50 { altitude = departure }
            else if time < 80 { altitude = departure + Double(time - 50) * 3 }
            else { altitude = departure + 90 + (400 - departure - 90) * Double(time - 80) / 160 }
            let speed = time < 30 ? 4.0 : time < 50 ? 4 + Double(time - 30) * 31 / 20 : 35
            prologPosition += speed
            _ = detector.process(fix(time, speed: speed, altitude: altitude, position: prologPosition))
        }
        var events: [(Int, PhysicalFlightDetector.Event)] = []
        for time in 240...660 {
            let local = time - 240
            events += detector.process(arrival(local, offset: 240, ground: 100, positionOffset: prologPosition + 35)).map { (time, $0) }
        }
        let landing = try #require(events.first { $0.1 == .landingDetected }?.0)
        let stop = try #require(events.first { $0.1 == .sustainedStopDetected }?.0)
        #expect(landing > 420) // descent itself must not be called Landing
        #expect(stop > landing + 120)
        #expect(detector.state == .stopped)
    }

    @Test("Airborne partial capture can arrive; capture after the approach cannot invent it")
    func partialAndLateStarts() {
        var partial = ArrivalDetectionExperiment(policy: .sequence3)
        var late = ArrivalDetectionExperiment(policy: .sequence3)
        var partialEvents: [PhysicalFlightDetector.Event] = []
        var lateEvents: [PhysicalFlightDetector.Event] = []
        for time in 0...420 {
            partialEvents += partial.process(arrival(time))
            if time >= 220 { lateEvents += late.process(arrival(time)) }
        }
        #expect(partialEvents.contains(.partialStartDetected))
        #expect(partialEvents.contains(.landingDetected))
        #expect(partialEvents.contains(.sustainedStopDetected))
        #expect(!lateEvents.contains(.landingDetected))
        #expect(!lateEvents.contains(.sustainedStopDetected))
    }

    @Test("Parameterized Cessna-like airborne negatives retain recording uncertainty", arguments: ["approach", "low-pass", "slow-headwind", "descending-headwind", "noisy-level"])
    func airborneNegatives(scenario: String) {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        var events: [PhysicalFlightDetector.Event] = []
        var position = 0.0
        for time in 0...450 {
            let speed: Double
            let altitude: Double
            if time < 80 {
                speed = 35
                altitude = scenario == "slow-headwind" ? 500 + 10 * sin(Double(time) * .pi / 15)
                    : scenario == "noisy-level" ? 500 + 12 * sin(Double(time) / 4) : 700
            }
            else {
                switch scenario {
                case "approach": // ~68 kt ground approach, ongoing 2 m/s descent.
                    speed = 35; altitude = 700 - Double(time - 80) * 2
                case "low-pass": // 29 kt ground / 50 kt air with ~21 kt headwind.
                    speed = max(15, 35 - Double(time - 80) / 3); altitude = time < 180 ? 700 - Double(time - 80) * 2 : 500
                case "slow-headwind": // 14 kt ground; 10 m short-period altitude variation.
                    speed = max(7, 35 - Double(time - 80) * 28 / 60); altitude = 500 + 10 * sin(Double(time) * .pi / 15)
                case "descending-headwind": // low groundspeed does not stop descent.
                    speed = max(7, 35 - Double(time - 80) * 28 / 60); altitude = 700 - Double(time - 80) * 1.2 + 2 * sin(Double(time))
                default:
                    speed = max(12, 35 - Double(time - 80) * 23 / 60); altitude = 500 + 12 * sin(Double(time) / 4)
                }
            }
            position += speed
            events += detector.process(fix(time, speed: speed, altitude: altitude, position: position))
        }
        #expect(!events.contains(.landingDetected), "Required negative: \(scenario)")
        #expect(!events.contains(.sustainedStopDetected), "Required negative: \(scenario)")
    }

    @Test("Go-around/touch-and-go cancels first approach and allows the later arrival", arguments: [5, 25])
    func goAround(lowInterval: Int) throws {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        var events: [(Int, PhysicalFlightDetector.Event)] = []
        let renewAt = 180 + lowInterval
        let initialSpeed = arrival(renewAt).sample.groundSpeedMetersPerSecond ?? 5
        let climbDelay = Int(ceil(max(0, 25 - initialSpeed) / 2))
        let secondApproachAt = renewAt + climbDelay + 100
        var position = 0.0
        var secondPositionOffset = 0.0
        for time in 0...750 {
            let observation: ArrivalDetectionExperiment.Observation
            if time < renewAt {
                observation = arrival(time)
                position = (observation.sample.coordinate.latitudeDegrees - 32) * 111_195
            } else if time < secondApproachAt {
                let speed = min(35, initialSpeed + Double(time - renewAt) * 2)
                position += speed
                observation = fix(time, speed: speed, altitude: 100 + Double(max(0, time - renewAt - climbDelay)) * 3, position: position)
            } else {
                if time == secondApproachAt { secondPositionOffset = position + 35 }
                observation = arrival(time - secondApproachAt, offset: secondApproachAt, positionOffset: secondPositionOffset)
            }
            events += detector.process(observation).map { (time, $0) }
        }
        #expect(!events.contains { $0.0 < secondApproachAt && ($0.1 == .landingDetected || $0.1 == .sustainedStopDetected) })
        #expect(events.contains { $0.0 > secondApproachAt && $0.1 == .landingDetected })
        #expect(events.contains { $0.1 == .sustainedStopDetected })
    }

    @Test("Exact stop boundary and disjoint checklist stops never sum")
    func stopContinuity() throws {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        for time in 0...270 { _ = detector.process(arrival(time)) }
        #expect(detector.state == .landedAwaitingStop)
        for time in 271...330 { _ = detector.process(fix(time, speed: 0, altitude: 100)) }
        _ = detector.process(fix(331, speed: 2, altitude: 100, position: 6788.5))
        for time in 332...452 {
            #expect(!detector.process(fix(time, speed: 0, altitude: 100, position: 6789.5)).contains(.sustainedStopDetected))
        }
        #expect(detector.process(fix(453, speed: 0, altitude: 100, position: 6789.5)).contains(.sustainedStopDetected))
        #expect(detector.stopSupportSeconds == 121)
        _ = detector.process(fix(454, speed: 2, altitude: 100, position: 6790.5))
        #expect(detector.state == .landedAwaitingStop)
        #expect(detector.stopSupportSeconds == 0)
    }

    @Test("Position inconsistency revokes a prior stop and restarts at a fixed anchor")
    func positionDwellRevocation() {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        for time in 0...420 { _ = detector.process(arrival(time)) }
        #expect(detector.state == .stopped)
        let events = detector.process(fix(421, speed: 0, altitude: 100, position: 6803.5))
        #expect(events.contains(.correction(previous: .stopped, corrected: .landedAwaitingStop)))
        #expect(detector.reason == .positionDwell)
        #expect(detector.stopSupportSeconds == 0)
        for time in 422...541 {
            #expect(!detector.process(fix(time, speed: 0, altitude: 100, position: 6803.5)).contains(.sustainedStopDetected))
        }
        #expect(detector.process(fix(542, speed: 0, altitude: 100, position: 6803.5)).contains(.sustainedStopDetected))
    }

    @Test("Rejected evidence resets pending support, never history or stop authority silently", arguments: ["identical", "conflicting", "reordered", "stale", "invalid", "gap", "boundary"])
    func rejectedEvidence(kind: String) {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        for time in 0...300 { _ = detector.process(arrival(time)) }
        #expect(detector.state == .landedAwaitingStop)
        if kind == "boundary" { _ = detector.interrupt() }
        else {
            var value = arrival(kind == "reordered" ? 299 : kind == "gap" ? 305 : kind == "identical" || kind == "conflicting" ? 300 : 301)
            if kind == "conflicting" { value = fix(300, speed: 0.7, altitude: 101) }
            if kind == "stale" { value = .init(sample: value.sample, receivedAt: value.receivedAt.addingTimeInterval(10), monotonicTime: value.monotonicTime) }
            if kind == "invalid" { value = fix(301, speed: -.infinity, altitude: 100) }
            _ = detector.process(value)
        }
        #expect(detector.stopSupportSeconds == 0)
        #expect(detector.state == .landedAwaitingStop)
        if kind == "gap" {
            // The fresh post-gap fix is available, but earns no interval across
            // the gap and cannot supply a supported vertical window yet.
            #expect(detector.currentEvidenceAvailable)
            #expect(detector.lastResetReason == .gap)
            #expect(detector.gpsTrend == nil)
        } else {
            #expect(!detector.currentEvidenceAvailable)
        }
    }

    @Test("Optional barometer absence/staleness is not agreement; supported conflict vetoes")
    func barometerModes() {
        for mode in ["absent", "stale", "conflicting"] {
            var detector = ArrivalDetectionExperiment(policy: .sequence3)
            var events: [PhysicalFlightDetector.Event] = []
            for time in 0...420 {
                var value = arrival(time)
                if mode != "absent" {
                    value.barometer = .init(relativeAltitudeMeters: -Double(time), observedAt: value.sample.observedAt.addingTimeInterval(mode == "stale" ? -6 : 0))
                }
                events += detector.process(value)
            }
            #expect(events.contains(.landingDetected) == (mode != "conflicting"))
        }
    }

    @Test("Repeated associations cannot manufacture supported barometer observations")
    func sparseBarometerIsUnavailable() {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        var events: [PhysicalFlightDetector.Event] = []
        for time in 0...450 {
            var value = arrival(time)
            let sensorTime = Double(time / 10 * 10)
            value.barometer = .init(relativeAltitudeMeters: -sensorTime, observedAt: Date(timeIntervalSince1970: sensorTime))
            events += detector.process(value)
        }
        #expect(detector.barometerTrend == nil) // only 6–7 actual sensor readings per minute
        #expect(events.contains(.landingDetected))
        #expect(events.contains(.sustainedStopDetected))
    }

    @Test("Rejected pre-takeoff evidence clears timers without erasing established taxi context")
    func preparationContextSurvivesRejection() {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        for time in 0...25 { _ = detector.process(fix(time, speed: 4, altitude: 30, position: Double(time) * 4)) }
        #expect(detector.state == .groundMovement)
        _ = detector.process(fix(26, speed: .nan, altitude: 30))
        #expect(detector.state == .groundMovement)
        var events: [PhysicalFlightDetector.Event] = []
        for time in 27...60 { events += detector.process(fix(time, speed: 35, altitude: 30 + Double(time - 27) * 3)) }
        #expect(events.contains(.takeoffDetected))
        #expect(!events.contains(.partialStartDetected))
    }

    @Test("Precise noninteger sampling cadence exposes sequence-2's exact-window miss")
    func preciseCadence() {
        for policy in [ArrivalExperimentPolicy.sequence2, .sequence3] {
            var detector = ArrivalDetectionExperiment(policy: policy)
            var events: [PhysicalFlightDetector.Event] = []
            for time in 0...450 {
                let value = arrival(time)
                let date = Date(timeIntervalSince1970: Double(time) * 1.001)
                let sample = AircraftLocationSample(coordinate: value.sample.coordinate, observedAt: date, horizontalAccuracyMeters: 3,
                    altitudeMeters: value.sample.altitudeMeters, verticalAccuracyMeters: 5, trueCourseDegrees: 0, courseAccuracyDegrees: 1,
                    groundSpeedMetersPerSecond: value.sample.groundSpeedMetersPerSecond, speedAccuracyMetersPerSecond: 0.2)
                events += detector.process(.init(sample: sample, receivedAt: date, monotonicTime: .seconds(Double(time) * 1.001)))
            }
            #expect(events.contains(.landingDetected) == (policy.version == ArrivalExperimentPolicy.sequence3.version))
            #expect(events.contains(.sustainedStopDetected) == (policy.version == ArrivalExperimentPolicy.sequence3.version))
        }
    }

    @Test("Exact deceleration reduction, interval, support and uncertainty boundaries")
    func exactDecelerationBoundaries() throws {
        var reference = ArrivalDetectionExperiment(policy: .sequence3)
        var firstTime: Int?
        for time in 0...250 {
            _ = reference.process(arrival(time))
            if reference.decelerationSupported { firstTime = time; break }
        }
        let endpoint = try #require(firstTime)
        let metrics = try #require(reference.decelerationSupport)
        #expect(abs(metrics.reductionMetersPerSecond - ((26 - 0.2) - (5 + 0.2))) < 1e-9)
        #expect(metrics.highSpanSeconds == 10)
        #expect(metrics.lowSpanSeconds == 10)
        #expect(metrics.intervalSeconds == Double(endpoint - 184))
        func supported(_ policy: ArrivalExperimentPolicy) -> Bool {
            var detector = ArrivalDetectionExperiment(policy: policy)
            for time in 0...endpoint { _ = detector.process(arrival(time)) }
            return detector.decelerationSupported
        }
        var policy = ArrivalExperimentPolicy.sequence3
        policy.decelerationMinimumReduction = metrics.reductionMetersPerSecond
        #expect(supported(policy))
        policy.decelerationMinimumReduction = metrics.reductionMetersPerSecond.nextUp
        #expect(!supported(policy))
        policy = .sequence3
        policy.decelerationMaximumInterval = metrics.intervalSeconds
        #expect(supported(policy))
        policy.decelerationMaximumInterval = metrics.intervalSeconds.nextDown
        #expect(!supported(policy))
        policy = .sequence3
        policy.decelerationMinimumInterval = metrics.intervalSeconds
        #expect(supported(policy))
        policy.decelerationMinimumInterval = metrics.intervalSeconds.nextUp
        #expect(!supported(policy))
        policy = .sequence3
        policy.maximumSpeedAccuracy = 0.2
        #expect(supported(policy))
        policy.maximumSpeedAccuracy = Double(0.2).nextDown
        #expect(!supported(policy))
    }

    @Test("Optional terrain can veto but cannot establish contact or become mandatory")
    func optionalTerrain() {
        let values: [ArrivalDetectionExperiment.Terrain] = [.unavailable, .incompatibleDatum,
            .compatibleClearanceLowerBound(meters: -20, provenance: "synthetic invalid"),
            .compatibleClearanceLowerBound(meters: 10, provenance: "synthetic compatible"),
            .compatibleClearanceLowerBound(meters: 300, provenance: "synthetic compatible")]
        for (index, terrain) in values.enumerated() {
            var detector = ArrivalDetectionExperiment(policy: .sequence3)
            var events: [PhysicalFlightDetector.Event] = []
            for time in 0...420 {
                var value = arrival(time)
                value.terrain = terrain
                events += detector.process(value)
            }
            #expect(events.contains(.landingDetected) == (index < 4))
            #expect(events.contains(.sustainedStopDetected) == (index < 4))
        }
    }

    @Test("Renewed flight speed invalidates the old approach even before trend support returns")
    func renewedSpeedRequiresNewDescent() {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        var events: [PhysicalFlightDetector.Event] = []
        for time in 0...200 { events += detector.process(arrival(time)) }
        _ = detector.interrupt()
        for time in 201...500 {
            events += detector.process(fix(time, speed: time < 220 ? 35 : 0, altitude: 100))
        }
        #expect(!events.contains(.landingDetected))
        #expect(!events.contains(.sustainedStopDetected))
    }

    @Test("Future-dated invalid input cannot poison accepted-observation chronology")
    func futureInputRecovery() {
        var detector = ArrivalDetectionExperiment(policy: .sequence3)
        for time in 0...60 { _ = detector.process(arrival(time)) }
        let future = fix(6000, speed: 35, altitude: 400)
        _ = detector.process(.init(sample: future.sample, receivedAt: Date(timeIntervalSince1970: 61), monotonicTime: .seconds(61)))
        #expect(detector.reason == .stale)
        _ = detector.process(arrival(62))
        #expect(detector.reason != .chronology)
        #expect(detector.currentEvidenceAvailable)
    }

    @Test("Deceleration support and reduction parameters are independently enforced")
    func decelerationSupportBoundaries() {
        for mode in ["normal", "insufficient-support", "insufficient-reduction", "too-old-high"] {
            var policy = ArrivalExperimentPolicy.sequence3
            if mode == "insufficient-support" { policy.decelerationMinimumCount = 12 } // 10 s at 1 Hz gives only 11 bins
            if mode == "insufficient-reduction" { policy.decelerationMinimumReduction = 36 }
            if mode == "too-old-high" { policy.decelerationMaximumInterval = 10 }
            var detector = ArrivalDetectionExperiment(policy: policy)
            var events: [PhysicalFlightDetector.Event] = []
            for time in 0...420 { events += detector.process(arrival(time)) }
            #expect(events.contains(.landingDetected) == (mode == "normal"), "Deceleration rule: \(mode)")
        }
    }

    private func arrival(_ time: Int, offset: Int = 0, ground: Double = 100, positionOffset: Double = 0) -> ArrivalDetectionExperiment.Observation {
        let altitude = time <= 60 ? ground + 300 : time < 180 ? ground + Double(180 - time) * 2.5 : ground
        let speed: Double
        let position: Double
        if time <= 170 {
            speed = 35
            position = Double(time) * 35
        } else if time <= 180 {
            let t = Double(time - 170)
            speed = 35 - t
            position = 5950 + 35 * t - 0.5 * t * t
        } else if time <= 200 {
            let t = Double(time - 180)
            speed = 25 - t
            position = 6250 + 25 * t - 0.5 * t * t
        } else if time <= 245 {
            speed = 5
            position = 6550 + Double(time - 200) * 5
        } else if time <= 250 {
            let t = Double(time - 245)
            speed = 5 - t
            position = 6775 + 5 * t - 0.5 * t * t
        } else {
            speed = 0
            position = 6787.5
        }
        return fix(time + offset, speed: speed, altitude: altitude, position: positionOffset + position)
    }

    private func fix(_ time: Int, speed: Double, altitude: Double, position: Double = 6787.5) -> ArrivalDetectionExperiment.Observation {
        let date = Date(timeIntervalSince1970: Double(time))
        return .init(sample: .init(coordinate: .init(latitudeDegrees: 32 + position / 111_195, longitudeDegrees: 34.8), observedAt: date, horizontalAccuracyMeters: 3, altitudeMeters: altitude, verticalAccuracyMeters: 5, trueCourseDegrees: 0, courseAccuracyDegrees: 1, groundSpeedMetersPerSecond: speed, speedAccuracyMetersPerSecond: 0.2), receivedAt: date, monotonicTime: .seconds(time))
    }
}
