import Foundation
import Testing
@testable import NavigationFlight

@Suite("Experimental arrival policy — not production release evidence")
struct ArrivalDetectionExperimentTests {
    @Test("Normal arrival separates landing confirmation and strictly greater than 120 second stop")
    func normalArrivalTiming() throws {
        var detector = ArrivalDetectionExperiment(policy: .deceleration1)
        let events = runArrival(&detector)
        let landing = try #require(events.first { $0.1 == .landingDetected }?.0)
        let stopped = try #require(events.first { $0.1 == .sustainedStopDetected }?.0)
        #expect(stopped == landing + 122)
        #expect(events.filter { $0.1 == .landingDetected }.count == 1)
        #expect(events.filter { $0.1 == .sustainedStopDetected }.count == 1)
        #expect(detector.state == .stopped)
    }

    @Test("Owner-excluded extreme headwind remains a documented failure diagnostic")
    func excludedExtremeHeadwindDiagnostic() {
        var detector = ArrivalDetectionExperiment(policy: .deceleration1)
        // Constant true airspeed 45 m/s; headwind increases from 10 to 45 m/s
        // during t=61...90. Altitude stays 500 m; positions integrate GPS speed.
        // The same device observations are compatible with an arrival rollout.
        let events = runArrival(&detector, altitude: 500)
        // Owner decision in ARRIVAL-REVIEW supersedes this case's blocking
        // status only. Original failed expectations are retained in the initial
        // evidence JSON; this explicitly characterizes the observed limitation.
        #expect(events.contains { $0.1 == .landingDetected })
        #expect(events.contains { $0.1 == .sustainedStopDetected })
    }

    @Test("Original and clarified experimental policies remain independently reproducible")
    func policyRoundTrip() throws {
        for policy in [ArrivalExperimentPolicy.original, .deceleration1] {
            let data = try JSONEncoder().encode(policy)
            #expect(try JSONDecoder().decode(ArrivalExperimentPolicy.self, from: data) == policy)
        }
        #expect(ArrivalExperimentPolicy.original.version != ArrivalExperimentPolicy.deceleration1.version)
        #expect(!ArrivalExperimentPolicy.original.requiresDeceleration)
        #expect(PhysicalFlightDetectionPolicy.production.stoppedWindow == .seconds(60))
    }

    @Test("Low speed without preceding flight-like evidence never lands")
    func slowLevelFlight() {
        var detector = ArrivalDetectionExperiment(policy: .deceleration1)
        var events: [PhysicalFlightDetector.Event] = []
        // Existing partial-start recognition followed by over five minutes of
        // slow flight: not an arrival sequence once the high-speed episode ages.
        for time in 0...500 {
            events += detector.process(observation(time, speed: time < 20 ? 35 : 7, position: Double(time) * 7))
        }
        #expect(!events.contains(.landingDetected))
        #expect(!events.contains(.sustainedStopDetected))
    }

    @Test("Pre-takeoff holding never creates landing or stop evidence")
    func holding() {
        var detector = ArrivalDetectionExperiment(policy: .deceleration1)
        var events: [PhysicalFlightDetector.Event] = []
        for time in 0...400 {
            events += detector.process(observation(time, speed: time < 30 ? 4 : 0))
        }
        #expect(!events.contains(.landingDetected))
        #expect(!events.contains(.sustainedStopDetected))
    }

    @Test("Expired evidence revokes stop authority without another location callback")
    func expiry() {
        var detector = ArrivalDetectionExperiment(policy: .deceleration1)
        _ = runArrival(&detector)
        #expect(detector.state == .stopped)
        _ = detector.advanceTime(.seconds(406))
        #expect(!detector.currentEvidenceAvailable)
        #expect(detector.state == .landedAwaitingStop)
        #expect(detector.reason == .expired)
    }

    @Test("Supported conflicting barometer prevents landing")
    func barometerDisagreement() {
        var detector = ArrivalDetectionExperiment(policy: .deceleration1)
        let events = runArrival(&detector, barometerSlope: -1)
        #expect(!events.contains { $0.1 == .landingDetected })
        #expect(!events.contains { $0.1 == .sustainedStopDetected })
        #expect(detector.reason == .barometerDisagreement)
    }

    private func runArrival(
        _ detector: inout ArrivalDetectionExperiment,
        altitude: Double = 270,
        barometerSlope: Double? = nil
    ) -> [(Int, PhysicalFlightDetector.Event)] {
        var position = 0.0
        var events: [(Int, PhysicalFlightDetector.Event)] = []
        for time in 0...400 {
            let speed = time <= 60 ? 35 : max(0, 35 * (90 - Double(time)) / 30)
            position += speed
            var value = observation(time, speed: speed, altitude: altitude, position: position)
            if let barometerSlope {
                value.barometer = .init(relativeAltitudeMeters: Double(time) * barometerSlope, observedAt: value.sample.observedAt)
            }
            events += detector.process(value).map { (time, $0) }
        }
        return events
    }

    private func observation(
        _ time: Int, speed: Double, altitude: Double = 500, position: Double = 0
    ) -> ArrivalDetectionExperiment.Observation {
        let date = Date(timeIntervalSince1970: Double(time))
        return .init(
            sample: AircraftLocationSample(
                coordinate: WGS84Coordinate(latitudeDegrees: 32 + position / 111_195, longitudeDegrees: 34.8),
                observedAt: date, horizontalAccuracyMeters: 3, altitudeMeters: altitude,
                verticalAccuracyMeters: 5, trueCourseDegrees: 0, courseAccuracyDegrees: 1,
                groundSpeedMetersPerSecond: speed, speedAccuracyMetersPerSecond: 0.2
            ),
            receivedAt: date, monotonicTime: .seconds(time)
        )
    }
}
