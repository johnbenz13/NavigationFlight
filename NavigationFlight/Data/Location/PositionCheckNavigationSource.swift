import Foundation

#if DEBUG && targetEnvironment(simulator)
nonisolated enum PositionCheckNavigationScenario: String, CaseIterable, Sendable {
    case onTrack = "on-track"
    case offTrackVisible = "off-track-visible"
    case offscreen

    var lateralOffsetMeters: Double {
        switch self {
        case .onTrack: 0
        case .offTrackVisible: 1_500
        case .offscreen: 40_000
        }
    }
}

/// An endless synthetic midleg shuttle. Its lifetime belongs to the consuming stream.
nonisolated struct PositionCheckNavigationSource: AircraftLocationSource {
    let scenario: PositionCheckNavigationScenario
    let start: WGS84Coordinate
    let end: WGS84Coordinate
    /// Opt-in UI evidence samples; ordinary shared-scheme replay is unchanged.
    enum EvidenceSample: String, Sendable {
        case unknownCourse = "unknown-course"
        case noIntercept = "no-intercept"
        case turning
    }
    private let evidenceSample: EvidenceSample?
    private let wallOrigin: Date
    private let elapsed: @Sendable () -> Double
    private let sleep: @Sendable (Duration) async throws -> Void

    init(
        scenario: PositionCheckNavigationScenario,
        start: WGS84Coordinate,
        end: WGS84Coordinate,
        wallOrigin: Date = .now,
        evidenceSample: EvidenceSample? = nil,
        elapsed: (@Sendable () -> Double)? = nil,
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.scenario = scenario
        self.start = start
        self.end = end
        self.wallOrigin = wallOrigin
        self.evidenceSample = evidenceSample
        let clock = ContinuousClock()
        let origin = clock.now
        self.elapsed = elapsed ?? {
            let duration = origin.duration(to: clock.now).components
            return Double(duration.seconds) + Double(duration.attoseconds) / 1e18
        }
        self.sleep = sleep
    }

    func updates() -> AsyncThrowingStream<LocationSourceEvent, Error> {
        let (stream, continuation) = AsyncThrowingStream<LocationSourceEvent, Error>.makeStream(
            bufferingPolicy: .bufferingNewest(1)
        )
        let producer = Task {
            var failure: (any Error)?
            defer { continuation.finish(throwing: failure) }
            do {
                while !Task.isCancelled {
                    let seconds = elapsed()
                    let sample = sample(at: seconds)
                    if case .terminated = continuation.yield(.sample(sample, receivedAt: sample.observedAt)) { return }
                    try await sleep(.seconds(1))
                }
            } catch is CancellationError {
                return
            } catch {
                failure = error
            }
        }
        continuation.onTermination = { _ in producer.cancel() }
        return stream
    }

    func requestWhenInUseAuthorization() async {}

    func sample(at seconds: Double) -> AircraftLocationSample {
        // Travel 600 m in each direction around midleg, never near an endpoint.
        let bearing = Self.bearing(from: start, to: end)
        let midpoint = Self.destination(from: start, bearing: bearing, meters: Self.distance(start, end) / 2)
        let phase = max(0, seconds).truncatingRemainder(dividingBy: 60)
        let forward = phase < 30
        // The passed-leg evidence sample is stationary so its offscreen marker
        // can settle for a screenshot; normal fixtures retain the moving shuttle.
        let along = evidenceSample == .noIntercept ? 0 : (forward ? -300 + phase * 20 : 300 - (phase - 30) * 20)
        let pathOrigin = evidenceSample == .noIntercept
            ? Self.destination(from: end, bearing: bearing, meters: 1000) : midpoint
        let pathPoint = Self.destination(from: pathOrigin, bearing: bearing, meters: along)
        let position = Self.destination(from: pathPoint, bearing: bearing + 90, meters: scenario.lateralOffsetMeters)
        // Derive course/speed from the actual offset path, including at the reversal.
        let nextAlong = along + (forward ? 20 : -20)
        let nextPoint = Self.destination(
            from: Self.destination(from: pathOrigin, bearing: bearing, meters: nextAlong),
            bearing: bearing + 90, meters: scenario.lateralOffsetMeters
        )
        return AircraftLocationSample(
            coordinate: position, observedAt: wallOrigin.addingTimeInterval(seconds),
            horizontalAccuracyMeters: 15, altitudeMeters: 800, verticalAccuracyMeters: 10,
            trueCourseDegrees: evidenceSample == .unknownCourse ? nil
                : evidenceSample == .turning ? (floor(max(0, seconds) / 2).truncatingRemainder(dividingBy: 4) * 90)
                : Self.bearing(from: position, to: nextPoint), courseAccuracyDegrees: 3,
            groundSpeedMetersPerSecond: Self.distance(position, nextPoint), speedAccuracyMetersPerSecond: 1
        )
    }

    static func bearing(from: WGS84Coordinate, to: WGS84Coordinate) -> Double {
        let a = from.latitudeDegrees * .pi / 180
        let b = to.latitudeDegrees * .pi / 180
        let delta = (to.longitudeDegrees - from.longitudeDegrees) * .pi / 180
        return (atan2(sin(delta) * cos(b), cos(a) * sin(b) - sin(a) * cos(b) * cos(delta)) * 180 / .pi + 360)
            .truncatingRemainder(dividingBy: 360)
    }

    static func distance(_ from: WGS84Coordinate, _ to: WGS84Coordinate) -> Double {
        let a = from.latitudeDegrees * .pi / 180
        let b = to.latitudeDegrees * .pi / 180
        let delta = (to.longitudeDegrees - from.longitudeDegrees) * .pi / 180
        let h = pow(sin((b - a) / 2), 2) + cos(a) * cos(b) * pow(sin(delta / 2), 2)
        return 6_371_000 * 2 * asin(sqrt(min(1, max(0, h))))
    }

    static func destination(from: WGS84Coordinate, bearing: Double, meters: Double) -> WGS84Coordinate {
        let latitude = from.latitudeDegrees * .pi / 180
        let longitude = from.longitudeDegrees * .pi / 180
        let angle = bearing * .pi / 180
        let distance = meters / 6_371_000
        let resultLatitude = asin(sin(latitude) * cos(distance) + cos(latitude) * sin(distance) * cos(angle))
        let resultLongitude = longitude + atan2(sin(angle) * sin(distance) * cos(latitude),
                                                cos(distance) - sin(latitude) * sin(resultLatitude))
        return WGS84Coordinate(latitudeDegrees: resultLatitude * 180 / .pi, longitudeDegrees: resultLongitude * 180 / .pi)
    }
}
#endif
