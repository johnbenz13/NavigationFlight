import Foundation

/// Replay-only policies. Neither policy is selected by the recording engine.
nonisolated struct ArrivalExperimentPolicy: Codable, Equatable, Sendable {
    let version: String
    let requiresDeceleration: Bool
    var maximumFixAge = 5.0
    var futureTolerance = 1.0
    var maximumHorizontalAccuracy = 25.0
    var maximumSpeedAccuracy = 3.0
    var maximumVerticalAccuracy = 15.0
    var maximumGap = 3.0
    var binSeconds = 1.0
    var trendWindow = 60.0
    var trendMinimumCount = 30
    var trendMinimumSpan = 45.0
    var slopeMinimumSeparation = 10.0
    var settledTrend = 0.5
    var settledResidual = 5.0
    var barometerAssociationAge = 5.0
    var maximumTrendDisagreement = 0.75
    var flightSpeed = 20.0
    var flightDuration = 10.0
    var flightMaximumAge = 300.0
    var arrivalSpeed = 8.0
    var arrivalDuration = 30.0
    var climbTrend = 0.75
    var climbDuration = 5.0
    var stationarySpeed = 1.5
    var stationaryRadius = 15.0
    var stopDuration = 120.0
    var decelerationWindow = 10.0
    var decelerationMinimumCount = 10
    var decelerationMinimumReduction = 12.0
    var decelerationMinimumInterval = 10.0
    var decelerationMaximumInterval = 120.0

    static let original = Self(version: "arrival-v2-candidate-1", requiresDeceleration: false)
    static let deceleration1 = Self(
        version: "arrival-v2-candidate-1-deceleration-1", requiresDeceleration: true
    )
}

/// Opt-in experimental seam; it cannot close or modify a recording.
nonisolated struct ArrivalDetectionExperiment: Equatable, Sendable {
    struct Barometer: Equatable, Sendable {
        let relativeAltitudeMeters: Double
        let observedAt: Date
    }

    struct Observation: Equatable, Sendable {
        let sample: AircraftLocationSample
        let receivedAt: Date
        let monotonicTime: Duration
        var barometer: Barometer? = nil
    }

    enum Reason: String, Equatable, Sendable {
        case accepted, chronology, stale, quality, gap, expired, insufficientTrend
        case barometerDisagreement, verticalMotion, noArrivalSequence, arrival, stationary, stopped
    }

    struct Trend: Equatable, Sendable {
        let slope: Double
        let medianAbsoluteResidual: Double
    }

    let policy: ArrivalExperimentPolicy
    private(set) var state = PhysicalFlightState.preparing
    private(set) var reason = Reason.insufficientTrend
    private(set) var currentEvidenceAvailable = false
    private(set) var gpsTrend: Trend?
    private(set) var barometerTrend: Trend?
    private(set) var decelerationSupported = false
    private var entryDetector: PhysicalFlightDetector
    private var history: [Observation] = []
    private var lastObservedAt: Date?
    private var lastReceiptTime: Duration?
    private var lastAcceptedReceiptTime: Duration?
    private var flightStartedAt: Date?
    private var flightConfirmedAt: Date?
    private var landingStartedAt: Date?
    private var climbStartedAt: Date?
    private var stopStartedAt: Date?
    private var stopAnchor: WGS84Coordinate?

    init(policy: ArrivalExperimentPolicy, entryPolicy: PhysicalFlightDetectionPolicy = .production) {
        self.policy = policy
        entryDetector = PhysicalFlightDetector(policy: entryPolicy)
    }

    mutating func process(_ observation: Observation) -> [PhysicalFlightDetector.Event] {
        let sample = observation.sample
        let previousReceipt = lastReceiptTime
        let previousObservation = lastObservedAt
        // Keep high-water marks even for rejected data: a reordered batch cannot
        // turn its next duplicate into new support or rewind the runtime clock.
        lastReceiptTime = max(lastReceiptTime ?? observation.monotonicTime, observation.monotonicTime)
        lastObservedAt = max(lastObservedAt ?? sample.observedAt, sample.observedAt)
        guard sample.observedAt.timeIntervalSinceReferenceDate.isFinite,
              observation.receivedAt.timeIntervalSinceReferenceDate.isFinite,
              previousReceipt.map({ observation.monotonicTime > $0 }) ?? true,
              previousObservation.map({ sample.observedAt > $0 }) ?? true else {
            return reject(.chronology)
        }
        let age = observation.receivedAt.timeIntervalSince(sample.observedAt)
        guard age >= -policy.futureTolerance, age <= policy.maximumFixAge else { return reject(.stale) }
        guard valid(sample) else { return reject(.quality) }
        if let previousObservation, let previousReceipt,
           sample.observedAt.timeIntervalSince(previousObservation) > policy.maximumGap
            || seconds(observation.monotonicTime - previousReceipt) > policy.maximumGap {
            _ = reject(.gap)
        }
        // Dense batches cannot fill a vertical or speed support window.
        if let last = history.last,
           floor(sample.observedAt.timeIntervalSinceReferenceDate / policy.binSeconds)
            == floor(last.sample.observedAt.timeIntervalSinceReferenceDate / policy.binSeconds) {
            return []
        }
        history.append(observation)
        let maximumHistory = max(policy.trendWindow, policy.decelerationMaximumInterval + 2 * policy.decelerationWindow)
        history.removeAll { sample.observedAt.timeIntervalSince($0.sample.observedAt) > maximumHistory }
        lastAcceptedReceiptTime = observation.monotonicTime
        currentEvidenceAvailable = true
        reason = .accepted

        // Reuse the existing preparation, takeoff and airborne partial-start
        // contracts. Arrival evidence never consults its departure reference.
        if state == .preparing || state == .groundMovement {
            let events = entryDetector.process(sample, monotonicTime: observation.monotonicTime)
            state = entryDetector.state
            return events
        }

        gpsTrend = trend(at: sample.observedAt, barometer: false)
        barometerTrend = trend(at: sample.observedAt, barometer: true)
        guard let gpsTrend else { return resetDurations(.insufficientTrend) }
        let credibleClimb = gpsTrend.slope >= policy.climbTrend
            || (barometerTrend.map { $0.slope >= policy.climbTrend } ?? false)
        if credibleClimb {
            if climbStartedAt == nil { climbStartedAt = sample.observedAt }
            if let climbStartedAt, sample.observedAt.timeIntervalSince(climbStartedAt) >= policy.climbDuration {
                flightConfirmedAt = nil
                flightStartedAt = nil
                history.removeAll()
                let previous = state
                state = .airborne
                _ = resetDurations(.verticalMotion)
                return previous == .airborne ? [] : [.correction(previous: previous, corrected: .airborne)]
            }
        } else {
            climbStartedAt = nil
        }

        let speed = sample.groundSpeedMetersPerSecond ?? 0
        let accuracy = sample.speedAccuracyMetersPerSecond ?? 0
        if speed - accuracy >= policy.flightSpeed {
            if flightStartedAt == nil { flightStartedAt = sample.observedAt }
            if let flightStartedAt, sample.observedAt.timeIntervalSince(flightStartedAt) >= policy.flightDuration {
                flightConfirmedAt = sample.observedAt
            }
            let previous = state
            state = .airborne
            _ = resetDurations(.noArrivalSequence)
            return previous == .airborne ? [] : [.correction(previous: previous, corrected: .airborne)]
        } else {
            flightStartedAt = nil
        }

        guard abs(gpsTrend.slope) <= policy.settledTrend,
              gpsTrend.medianAbsoluteResidual <= policy.settledResidual else {
            return resetDurations(.verticalMotion)
        }
        if let barometerTrend,
           abs(barometerTrend.slope) > policy.settledTrend
            || abs(barometerTrend.slope - gpsTrend.slope) > policy.maximumTrendDisagreement {
            return resetDurations(.barometerDisagreement)
        }
        if state == .airborne {
            decelerationSupported = deceleration(at: sample.observedAt)
            guard let flightConfirmedAt,
                  sample.observedAt.timeIntervalSince(flightConfirmedAt) <= policy.flightMaximumAge,
                  speed + accuracy <= policy.arrivalSpeed,
                  !policy.requiresDeceleration || decelerationSupported else {
                return resetDurations(.noArrivalSequence)
            }
            if landingStartedAt == nil { landingStartedAt = sample.observedAt }
            guard let landingStartedAt,
                  sample.observedAt.timeIntervalSince(landingStartedAt) >= policy.arrivalDuration else { return [] }
            state = .landedAwaitingStop
            self.landingStartedAt = nil
            reason = .arrival
            // A confirmation time is observable; no touchdown estimator exists.
            return [.landingDetected]
        }
        guard speed + accuracy <= policy.stationarySpeed else { return resetDurations(.stationary) }
        if let anchor = stopAnchor, distance(anchor, sample.coordinate) > policy.stationaryRadius {
            _ = resetDurations(.stationary)
        }
        if stopStartedAt == nil {
            stopStartedAt = sample.observedAt
            stopAnchor = sample.coordinate
        }
        guard let stopStartedAt, sample.observedAt.timeIntervalSince(stopStartedAt) > policy.stopDuration else { return [] }
        guard state != .stopped else { return [] }
        state = .stopped
        reason = .stopped
        return [.sustainedStopDetected]
    }

    /// Expiry revokes current authority without manufacturing stop support.
    mutating func advanceTime(_ monotonicTime: Duration) -> [PhysicalFlightDetector.Event] {
        guard let lastAcceptedReceiptTime else { return [] }
        guard monotonicTime >= (lastReceiptTime ?? lastAcceptedReceiptTime) else { return reject(.chronology) }
        lastReceiptTime = monotonicTime
        guard seconds(monotonicTime - lastAcceptedReceiptTime) > policy.maximumFixAge else { return [] }
        return reject(.expired)
    }

    private mutating func reject(_ reason: Reason) -> [PhysicalFlightDetector.Event] {
        history.removeAll()
        flightStartedAt = nil
        flightConfirmedAt = nil
        climbStartedAt = nil
        gpsTrend = nil
        barometerTrend = nil
        decelerationSupported = false
        currentEvidenceAvailable = false
        return resetDurations(reason)
    }

    private mutating func resetDurations(_ reason: Reason) -> [PhysicalFlightDetector.Event] {
        self.reason = reason
        landingStartedAt = nil
        stopStartedAt = nil
        stopAnchor = nil
        if state == .stopped {
            state = .landedAwaitingStop
            return [.correction(previous: .stopped, corrected: .landedAwaitingStop)]
        }
        return []
    }

    private func valid(_ sample: AircraftLocationSample) -> Bool {
        guard sample.coordinate.latitudeDegrees.isFinite, (-90...90).contains(sample.coordinate.latitudeDegrees),
              sample.coordinate.longitudeDegrees.isFinite, (-180...180).contains(sample.coordinate.longitudeDegrees),
              sample.horizontalAccuracyMeters.isFinite, (0...policy.maximumHorizontalAccuracy).contains(sample.horizontalAccuracyMeters),
              let speed = sample.groundSpeedMetersPerSecond, speed.isFinite, speed >= 0,
              let accuracy = sample.speedAccuracyMetersPerSecond, accuracy.isFinite,
              (0...policy.maximumSpeedAccuracy).contains(accuracy),
              let altitude = sample.altitudeMeters, altitude.isFinite,
              let vertical = sample.verticalAccuracyMeters, vertical.isFinite,
              vertical > 0, vertical <= policy.maximumVerticalAccuracy else { return false }
        return true
    }

    private func trend(at date: Date, barometer: Bool) -> Trend? {
        let points: [(Double, Double)] = history.compactMap { observation in
            let time = observation.sample.observedAt.timeIntervalSince(date)
            guard time >= -policy.trendWindow else { return nil }
            if barometer {
                guard let value = observation.barometer, value.relativeAltitudeMeters.isFinite,
                      abs(value.observedAt.timeIntervalSince(observation.sample.observedAt)) <= policy.barometerAssociationAge else { return nil }
                return (time, value.relativeAltitudeMeters)
            }
            return observation.sample.altitudeMeters.map { (time, $0) }
        }
        guard points.count >= policy.trendMinimumCount,
              let first = points.first, let last = points.last,
              last.0 - first.0 >= policy.trendMinimumSpan else { return nil }
        var slopes: [Double] = []
        for (index, first) in points.enumerated() {
            for last in points.dropFirst(index + 1) where last.0 - first.0 >= policy.slopeMinimumSeparation {
                slopes.append((last.1 - first.1) / (last.0 - first.0))
            }
        }
        guard let slope = median(slopes), let intercept = median(points.map { $0.1 - slope * $0.0 }),
              let residual = median(points.map { abs($0.1 - slope * $0.0 - intercept) }) else { return nil }
        return Trend(slope: slope, medianAbsoluteResidual: residual)
    }

    private func deceleration(at date: Date) -> Bool {
        let low = history.filter { date.timeIntervalSince($0.sample.observedAt) <= policy.decelerationWindow }
        guard supported(low),
              low.allSatisfy({ upperSpeed($0) <= policy.arrivalSpeed }),
              let lowFirst = low.first, let lowLast = low.last,
              let lowMedian = median(low.map(upperSpeed)) else { return false }
        let lowMid = lowFirst.sample.observedAt.addingTimeInterval(
            lowLast.sample.observedAt.timeIntervalSince(lowFirst.sample.observedAt) / 2
        )
        for end in history where end.sample.observedAt < lowFirst.sample.observedAt {
            let high = history.filter {
                let age = end.sample.observedAt.timeIntervalSince($0.sample.observedAt)
                return age >= 0 && age <= policy.decelerationWindow
            }
            guard supported(high), high.allSatisfy({ lowerSpeed($0) >= policy.flightSpeed }),
                  let highFirst = high.first, let highLast = high.last,
                  let highMedian = median(high.map(lowerSpeed)) else { continue }
            let highMid = highFirst.sample.observedAt.addingTimeInterval(
                highLast.sample.observedAt.timeIntervalSince(highFirst.sample.observedAt) / 2
            )
            let interval = lowMid.timeIntervalSince(highMid)
            if interval >= policy.decelerationMinimumInterval,
               interval <= policy.decelerationMaximumInterval,
               highMedian - lowMedian >= policy.decelerationMinimumReduction { return true }
        }
        return false
    }

    private func supported(_ window: [Observation]) -> Bool {
        guard window.count >= policy.decelerationMinimumCount, let first = window.first, let last = window.last else { return false }
        return last.sample.observedAt.timeIntervalSince(first.sample.observedAt) >= policy.decelerationWindow
    }

    private func upperSpeed(_ value: Observation) -> Double {
        (value.sample.groundSpeedMetersPerSecond ?? 0) + (value.sample.speedAccuracyMetersPerSecond ?? 0)
    }

    private func lowerSpeed(_ value: Observation) -> Double {
        (value.sample.groundSpeedMetersPerSecond ?? 0) - (value.sample.speedAccuracyMetersPerSecond ?? 0)
    }

    private func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }

    private func seconds(_ duration: Duration) -> Double {
        Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }

    private func distance(_ first: WGS84Coordinate, _ second: WGS84Coordinate) -> Double {
        let radians = Double.pi / 180
        let latitude = (second.latitudeDegrees - first.latitudeDegrees) * radians
        let longitude = (second.longitudeDegrees - first.longitudeDegrees) * radians
        let a = pow(sin(latitude / 2), 2) + cos(first.latitudeDegrees * radians)
            * cos(second.latitudeDegrees * radians) * pow(sin(longitude / 2), 2)
        return 6_371_000 * 2 * asin(sqrt(min(1, max(0, a))))
    }
}
