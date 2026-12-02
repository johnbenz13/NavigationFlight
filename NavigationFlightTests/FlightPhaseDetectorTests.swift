import Foundation
import Testing
@testable import NavigationFlight

@Suite("Advisory phases — independent of closure")
struct FlightPhaseDetectorTests {
    @Test("GPS-only airborne trends require support and hysteresis", arguments: [1.0, 0.0, -1.0])
    func supportedTrends(slope: Double) {
        var detector = FlightPhaseDetector()
        for time in 0..<55 {
            detector.process(fix(time, slope: slope))
        }
        #expect(detector.snapshot.phase == .unknown)
        for time in 55...70 { detector.process(fix(time, slope: slope)) }
        #expect(detector.snapshot.phase == (slope > 0 ? .climbing : slope < 0 ? .descending : .cruising))
        #expect(!detector.snapshot.barometerAvailable)
        #expect(detector.snapshot.gps == .receiving)
    }

    @Test("Ground entry, qualified takeoff and landing vocabulary")
    func phases() {
        var detector = FlightPhaseDetector()
        detector.process(fix(0, speed: 0))
        #expect(detector.snapshot.phase == .preparing)
        for time in 1...22 { detector.process(fix(time, speed: 4)) }
        #expect(detector.snapshot.phase == .taxiing)
        for time in 23...34 { detector.process(fix(time, speed: 35, slope: 3)) }
        #expect(detector.snapshot.phase == .takeoff)

        var arrival = FlightPhaseDetector()
        var seen = Set<DetectedFlightPhase>()
        for time in 0...420 {
            arrival.process(ArrivalSequenceTests().arrival(time))
            seen.insert(arrival.snapshot.phase)
            if time < 180 { #expect(arrival.snapshot.phase != .landing) }
        }
        #expect(seen.contains(.descending))
        #expect(seen.contains(.landing))
        #expect(arrival.snapshot.phase == .stopped)
    }

    @Test("Qualified rollout stays Landing while moving; a gap revokes unsupported Takeoff")
    func rolloutAndTakeoffGap() {
        var detector = FlightPhaseDetector()
        var landed = false
        for time in 0...370 {
            detector.process(ArrivalSequenceTests().arrival(time))
            if detector.snapshot.phase == .landing { landed = true }
            if landed { #expect(detector.snapshot.phase == .landing || detector.snapshot.phase == .stopped) }
        }
        #expect(landed)
        var takeoff = FlightPhaseDetector()
        for time in 0...22 { takeoff.process(fix(time, speed: 4)) }
        for time in 23...34 { takeoff.process(fix(time, speed: 35, slope: 3)) }
        #expect(takeoff.snapshot.phase == .takeoff)
        takeoff.process(fix(40, speed: 35, slope: 3))
        #expect(takeoff.snapshot.phase == .unknown)
    }

    @Test("Callback silence expires independently at the freshness boundary")
    func expiry() {
        var detector = FlightPhaseDetector()
        for time in 0...70 { detector.process(fix(time, slope: 1)) }
        detector.advanceTime(.seconds(75))
        #expect(detector.snapshot.phase == .climbing)
        detector.advanceTime(.seconds(75.001))
        #expect(detector.snapshot.phase == .unknown)
        #expect(detector.snapshot.gps == .stale)
        detector.process(fix(76, slope: 1))
        #expect(detector.snapshot.phase == .unknown)
        #expect(detector.snapshot.gps == .receiving)
    }

    @Test("Fresh conflicting barometer blocks phase; stale/absent barometer does not", arguments: ["absent", "fresh", "stale", "conflicting"])
    func barometer(mode: String) {
        var detector = FlightPhaseDetector()
        for time in 0...75 {
            var value = fix(time, slope: 1)
            if mode != "absent" {
                value.barometer = .init(relativeAltitudeMeters: Double(time) * (mode == "conflicting" ? -1 : 1),
                                        observedAt: value.sample.observedAt.addingTimeInterval(mode == "stale" ? -10 : 0))
            }
            detector.process(value)
        }
        #expect(detector.snapshot.phase == (mode == "conflicting" ? .unknown : .climbing))
    }

    @Test("Invalid, reordered and interrupted evidence revokes phase", arguments: ["quality", "stale", "reordered", "interrupt"])
    func revoked(mode: String) {
        var detector = FlightPhaseDetector()
        for time in 0...70 { detector.process(fix(time, slope: -1)) }
        #expect(detector.snapshot.phase == .descending)
        switch mode {
        case "interrupt": detector.interrupt()
        case "stale":
            let value = fix(71)
            detector.process(.init(sample: value.sample, receivedAt: value.receivedAt.addingTimeInterval(6), monotonicTime: .seconds(71)))
        case "reordered": detector.process(fix(69))
        default: detector.process(fix(71, speed: -1))
        }
        #expect(detector.snapshot.phase == .unknown)
        if mode == "quality" {
            for time in 72...80 {
                detector.process(fix(time, speed: -1))
                detector.advanceTime(.seconds(time))
                #expect(detector.snapshot.gps == .receiving)
                #expect(detector.snapshot.phase == .unknown)
            }
            detector.advanceTime(.seconds(86))
            #expect(detector.snapshot.gps == .stale)
        }
    }

    @Test("Presentation keeps recording failure separate from fresh phase")
    func presentation() {
        let snapshot = FlightPhaseSnapshot(phase: .climbing, gps: .receiving)
        let projection = FlightPhasePresentation(snapshot: snapshot, status: .recordingDegraded)
        #expect(projection.phase == .climbing)
        #expect(projection.availability == "Recording interrupted")
        let stale = FlightPhasePresentation(snapshot: .init(gps: .stale), status: .navigationCompleteRecordingContinues)
        #expect(stale.title == "Detected phase · Unknown")
        #expect(stale.availability == "GPS stale · Recording continues")
        let stopped = FlightPhasePresentation(snapshot: .init(phase: .stopped, gps: .receiving),
                                               status: .navigationCompleteRecordingContinues)
        #expect(stopped.advisory == "Advisory detection. Navigation remains under your control.")
        let descending = FlightPhasePresentation(snapshot: .init(phase: .descending, gps: .receiving, barometerAvailable: true), status: .recording)
        #expect(descending.compactAdvisory == "Descent is not proof of landing. Map and charts remain available.")
        let optional = FlightPhasePresentation(snapshot: .init(phase: .climbing, gps: .receiving), status: .recording)
        #expect(optional.advisory == "Other evidence supports this advisory phase. Terrain and barometer are optional.")
    }

    @Test("Prepared presentation distinguishes sensing from durable recording", arguments: [FlightPhaseSnapshot.GPSAvailability.receiving, .unavailable, .stale])
    func preparedPresentation(gps: FlightPhaseSnapshot.GPSAvailability) {
        let projection = FlightPhasePresentation(snapshot: .init(phase: gps == .receiving ? .taxiing : .unknown, gps: gps), status: .prepared)
        #expect(projection.disclosureTitle == "Prepared · Sensing")
        #expect(projection.availability == (gps == .receiving ? "GPS receiving · Sensing" : gps == .stale ? "GPS stale · Sensing" : "GPS unavailable · Sensing"))
        let status = RecordingStatusPresentation(status: .prepared)
        #expect(!status.showsEndRecordingAction)
        #expect(status.detail == "Recording has not started. Location is monitored and recent samples are held for up to two minutes. Position remains hidden.")
    }

    private func fix(_ time: Int, speed: Double = 35, slope: Double = 0) -> ArrivalDetectionExperiment.Observation {
        let date = Date(timeIntervalSince1970: Double(time))
        return .init(sample: .init(coordinate: .init(latitudeDegrees: 32, longitudeDegrees: 34.8),
                                  observedAt: date, horizontalAccuracyMeters: 3,
                                  altitudeMeters: 500 + Double(time) * slope, verticalAccuracyMeters: 5,
                                  trueCourseDegrees: nil, courseAccuracyDegrees: nil,
                                  groundSpeedMetersPerSecond: speed, speedAccuracyMetersPerSecond: 0.2),
                     receivedAt: date, monotonicTime: .seconds(time))
    }
}
