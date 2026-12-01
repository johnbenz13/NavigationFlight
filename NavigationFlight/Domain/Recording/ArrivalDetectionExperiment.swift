import Foundation

/// Experimental observer/replay policies; never selected for durable closure.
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
    var windowBoundaryAllowanceSeconds: Double? = nil
    var terrainHighClearanceVetoMeters: Double? = 150.0
    var requiresApproach = false
    var descentTrend = -0.75
    var descentDuration = 10.0
    var descentMinimumDrop = 20.0
    var descentMaximumAge = 180.0
    var decelerationEpisodeMaximumAge = 120.0

    static let original = Self(version: "arrival-v2-candidate-1", requiresDeceleration: false)
    static let deceleration1 = Self(
        version: "arrival-v2-candidate-1-deceleration-1", requiresDeceleration: true
    )
    static var sequence2: Self {
        var policy = Self(version: "arrival-v2-sequence-2", requiresDeceleration: true)
        policy.requiresApproach = true
        return policy
    }
    static var sequence3: Self {
        var policy = Self(version: "arrival-v2-sequence-3", requiresDeceleration: true)
        policy.requiresApproach = true
        policy.windowBoundaryAllowanceSeconds = 3
        return policy
    }

}

/// Experimental observation seam; it cannot close or modify a recording.
nonisolated struct ArrivalDetectionExperiment: Equatable, Sendable {
    struct Barometer: Equatable, Sendable {
        let relativeAltitudeMeters: Double
        let observedAt: Date
    }

    enum Terrain: Equatable, Sendable {
        case unavailable
        case incompatibleDatum
        case compatibleClearanceLowerBound(meters: Double, provenance: String)
    }

    struct Observation: Equatable, Sendable {
        let sample: AircraftLocationSample
        let receivedAt: Date
        let monotonicTime: Duration
        var barometer: Barometer? = nil
        var terrain: Terrain = .unavailable
    }

    enum Reason: String, Equatable, Sendable {
        case accepted, chronology, stale, quality, gap, expired, insufficientTrend
        case barometerDisagreement, verticalMotion, noArrivalSequence, arrival, stationary, stopped
        case conflictingTimestamp, retransmission, boundary, insufficientApproach, denseObservation, positionDwell, terrainClearance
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
    struct DecelerationSupport: Equatable, Sendable {
        let intervalSeconds: Double
        let reductionMetersPerSecond: Double
        let highSpanSeconds: Double
        let lowSpanSeconds: Double
    }
    private(set) var decelerationSupport: DecelerationSupport?
    private(set) var decelerationSupported = false
    private(set) var lastResetReason: Reason?
    private var boundaryCorrections: [PhysicalFlightDetector.Event] = []
    private(set) var landingSupportSeconds = 0.0
    private(set) var stopSupportSeconds = 0.0
    private(set) var stationaryDistanceMeters = 0.0
    private(set) var highSpeedSupportSeconds = 0.0
    /// Current diagnostic disclosure, kept separate from historical physical state.
    var diagnosticPhase: String {
        guard currentEvidenceAvailable else { return "unknown" }
        if state == .preparing || state == .groundMovement { return state.rawValue }
        guard gpsTrend != nil, ![Reason.insufficientTrend, .verticalMotion, .barometerDisagreement, .stationary, .positionDwell, .terrainClearance].contains(reason) else { return "unknown" }
        return state.rawValue
    }
    private var lastInputSample: AircraftLocationSample?
    private var lowMotionSeen = false
    private var descentStartedAt: Date?
    private var descentStartAltitude: Double?
    private var descentConfirmedAt: Date?
    private var decelerationConfirmedAt: Date?
    private struct HighEpisode: Equatable, Sendable {
        let start: Date
        let end: Date
        let lowerMedian: Double
    }
    private var highEpisode: HighEpisode?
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
        lastResetReason = nil
        boundaryCorrections = []
        let events = processObservation(observation)
        return boundaryCorrections + events
    }

    private mutating func processObservation(_ observation: Observation) -> [PhysicalFlightDetector.Event] {
        let sample = observation.sample
        if policy.requiresApproach, sample.observedAt == lastObservedAt {
            let duplicateReason: Reason = sample.measurementOnly == lastInputSample?.measurementOnly ? .retransmission : .conflictingTimestamp
            lastReceiptTime = max(lastReceiptTime ?? observation.monotonicTime, observation.monotonicTime)
            return reject(duplicateReason)
        }
        let previousReceipt = lastReceiptTime
        let previousObservation = lastObservedAt
        lastInputSample = sample
        // Keep high-water marks even for rejected data: a reordered batch cannot
        // turn its next duplicate into new support or rewind the runtime clock.
        lastReceiptTime = max(lastReceiptTime ?? observation.monotonicTime, observation.monotonicTime)
        if !policy.requiresApproach { lastObservedAt = max(lastObservedAt ?? sample.observedAt, sample.observedAt) }
        guard sample.observedAt.timeIntervalSinceReferenceDate.isFinite,
              observation.receivedAt.timeIntervalSinceReferenceDate.isFinite,
              previousReceipt.map({ observation.monotonicTime > $0 }) ?? true,
              previousObservation.map({ sample.observedAt > $0 }) ?? true else {
            return reject(.chronology)
        }
        let age = observation.receivedAt.timeIntervalSince(sample.observedAt)
        guard age >= -policy.futureTolerance, age <= policy.maximumFixAge else { return reject(.stale) }
        guard valid(sample) else { return reject(.quality) }
        if policy.requiresApproach { lastObservedAt = sample.observedAt }
        if let previousObservation, let previousReceipt,
           sample.observedAt.timeIntervalSince(previousObservation) > policy.maximumGap
            || seconds(observation.monotonicTime - previousReceipt) > policy.maximumGap {
            boundaryCorrections = reject(.gap)
        }
        // Dense batches cannot fill a vertical or speed support window.
        if let last = history.last,
           floor(sample.observedAt.timeIntervalSinceReferenceDate / policy.binSeconds)
            == floor(last.sample.observedAt.timeIntervalSinceReferenceDate / policy.binSeconds) {
            reason = .denseObservation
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

        if policy.requiresApproach {
            let speed = sample.groundSpeedMetersPerSecond ?? 0
            let accuracy = sample.speedAccuracyMetersPerSecond ?? 0
            if speed + accuracy <= policy.arrivalSpeed { lowMotionSeen = true }
            if speed - accuracy >= policy.flightSpeed {
                if lowMotionSeen {
                    descentConfirmedAt = nil
                    descentStartedAt = nil
                    descentStartAltitude = nil
                }
                lowMotionSeen = false
                decelerationConfirmedAt = nil
                let previous = state
                state = .airborne
                _ = resetDurations(.noArrivalSequence)
                if previous != .airborne { boundaryCorrections.append(.correction(previous: previous, corrected: .airborne)) }
            }
            let window = speedWindow(endingAt: sample.observedAt, duration: policy.flightDuration)
            if let first = window.first, let last = window.last,
               last.sample.observedAt.timeIntervalSince(first.sample.observedAt) >= policy.flightDuration,
               policy.windowBoundaryAllowanceSeconds == nil || window.count >= policy.decelerationMinimumCount,
               window.allSatisfy({ lowerSpeed($0) >= policy.flightSpeed }),
               let lowerMedian = median(window.map(lowerSpeed)) {
                highEpisode = .init(start: first.sample.observedAt, end: last.sample.observedAt, lowerMedian: lowerMedian)
                flightConfirmedAt = sample.observedAt
                highSpeedSupportSeconds = sample.observedAt.timeIntervalSince(first.sample.observedAt)
            }
        }
        gpsTrend = trend(at: sample.observedAt, barometer: false)
        barometerTrend = trend(at: sample.observedAt, barometer: true)
        if policy.requiresApproach,
           let terrainVeto = policy.terrainHighClearanceVetoMeters,
           case .compatibleClearanceLowerBound(let meters, _) = observation.terrain,
           meters.isFinite, meters >= terrainVeto {
            return resetDurations(.terrainClearance)
        }
        guard let gpsTrend else { return resetDurations(.insufficientTrend) }
        let credibleClimb = gpsTrend.slope >= policy.climbTrend
            || (barometerTrend.map { $0.slope >= policy.climbTrend } ?? false)
        if credibleClimb {
            if climbStartedAt == nil { climbStartedAt = sample.observedAt }
            if let climbStartedAt, sample.observedAt.timeIntervalSince(climbStartedAt) >= policy.climbDuration {
                flightConfirmedAt = nil
                highEpisode = nil
                descentConfirmedAt = nil
                lowMotionSeen = false
                decelerationConfirmedAt = nil
                descentStartedAt = nil
                descentStartAltitude = nil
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

        if policy.requiresApproach {
            if gpsTrend.slope <= policy.descentTrend {
                if descentStartedAt == nil {
                    descentStartedAt = sample.observedAt
                    descentStartAltitude = sample.altitudeMeters
                }
                if let descentStartedAt, let altitude = sample.altitudeMeters, let descentStartAltitude,
                   sample.observedAt.timeIntervalSince(descentStartedAt) >= policy.descentDuration,
                   descentStartAltitude - altitude >= policy.descentMinimumDrop {
                    descentConfirmedAt = sample.observedAt
                }
            } else {
                descentStartedAt = nil
                descentStartAltitude = nil
            }
        }
        let speed = sample.groundSpeedMetersPerSecond ?? 0
        let accuracy = sample.speedAccuracyMetersPerSecond ?? 0
        if speed - accuracy >= policy.flightSpeed {
            if flightStartedAt == nil { flightStartedAt = sample.observedAt }
            if let flightStartedAt, sample.observedAt.timeIntervalSince(flightStartedAt) >= policy.flightDuration {
                flightConfirmedAt = sample.observedAt
            }
            let previous = state
            if policy.requiresApproach { decelerationConfirmedAt = nil }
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
            if policy.requiresApproach {
                guard let descentConfirmedAt,
                      sample.observedAt.timeIntervalSince(descentConfirmedAt) <= policy.descentMaximumAge else {
                    return resetDurations(.insufficientApproach)
                }
                if deceleration(at: sample.observedAt), decelerationConfirmedAt == nil {
                    decelerationConfirmedAt = sample.observedAt
                }
                decelerationSupported = decelerationConfirmedAt.map {
                    sample.observedAt.timeIntervalSince($0) <= policy.decelerationEpisodeMaximumAge
                } ?? false
            } else {
                decelerationSupported = deceleration(at: sample.observedAt)
            }
            guard let flightConfirmedAt,
                  sample.observedAt.timeIntervalSince(flightConfirmedAt) <= policy.flightMaximumAge,
                  speed + accuracy <= policy.arrivalSpeed,
                  !policy.requiresDeceleration || decelerationSupported else {
                return resetDurations(.noArrivalSequence)
            }
            if landingStartedAt == nil { landingStartedAt = sample.observedAt }
            landingSupportSeconds = landingStartedAt.map { sample.observedAt.timeIntervalSince($0) } ?? 0
            guard let landingStartedAt,
                  sample.observedAt.timeIntervalSince(landingStartedAt) >= policy.arrivalDuration else { return [] }
            state = .landedAwaitingStop
            self.landingStartedAt = nil
            reason = .arrival
            // A confirmation time is observable; no touchdown estimator exists.
            return [.landingDetected]
        }
        guard speed + accuracy <= policy.stationarySpeed else { return resetDurations(.stationary) }
        stationaryDistanceMeters = stopAnchor.map { distance($0, sample.coordinate) } ?? 0
        if stationaryDistanceMeters > policy.stationaryRadius {
            if policy.requiresApproach { boundaryCorrections += resetDurations(.positionDwell) }
            else { _ = resetDurations(.stationary) }
        }
        if stopStartedAt == nil {
            stopStartedAt = sample.observedAt
            stopAnchor = sample.coordinate
        }
        stopSupportSeconds = stopStartedAt.map { sample.observedAt.timeIntervalSince($0) } ?? 0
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

    mutating func interrupt() -> [PhysicalFlightDetector.Event] {
        reject(.boundary)
    }

    private mutating func reject(_ reason: Reason) -> [PhysicalFlightDetector.Event] {
        lastResetReason = reason
        history.removeAll()
        flightStartedAt = nil
        if !policy.requiresApproach { flightConfirmedAt = nil }
        descentStartedAt = nil
        descentStartAltitude = nil
        decelerationConfirmedAt = nil
        highSpeedSupportSeconds = 0
        if state == .preparing || state == .groundMovement {
            entryDetector.interruptEvidence()
        }
        climbStartedAt = nil
        gpsTrend = nil
        barometerTrend = nil
        decelerationSupported = false
        decelerationSupport = nil
        currentEvidenceAvailable = false
        return resetDurations(reason)
    }

    private mutating func resetDurations(_ reason: Reason) -> [PhysicalFlightDetector.Event] {
        self.reason = reason
        landingSupportSeconds = 0
        stopSupportSeconds = 0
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
        var usedSensorBins = Set<Double>()
        let points: [(Double, Double)] = history.compactMap { observation -> (Double, Double)? in
            let time = observation.sample.observedAt.timeIntervalSince(date)
            guard time >= -policy.trendWindow else { return nil }
            if barometer {
                guard let value = observation.barometer, value.relativeAltitudeMeters.isFinite,
                      abs(value.observedAt.timeIntervalSince(observation.sample.observedAt)) <= policy.barometerAssociationAge else { return nil }
                if policy.windowBoundaryAllowanceSeconds != nil {
                    let sensorTime = value.observedAt.timeIntervalSince(date)
                    let bin = floor(value.observedAt.timeIntervalSinceReferenceDate / policy.binSeconds)
                    guard sensorTime >= -policy.trendWindow, usedSensorBins.insert(bin).inserted else { return nil }
                    return (sensorTime, value.relativeAltitudeMeters)
                }
                return (time, value.relativeAltitudeMeters)
            }
            return observation.sample.altitudeMeters.map { (time, $0) }
        }.sorted { $0.0 < $1.0 }
        return Self.robustTrend(points: points, policy: policy)
    }

    /// Shared bounded robust fit for arrival evidence and independent advisory phases.
    static func robustTrend(points: [(Double, Double)], policy: ArrivalExperimentPolicy) -> Trend? {
        guard points.count >= policy.trendMinimumCount,
              let first = points.first, let last = points.last,
              last.0 - first.0 >= policy.trendMinimumSpan else { return nil }
        var slopes: [Double] = []
        for (index, first) in points.enumerated() {
            for last in points.dropFirst(index + 1) where last.0 - first.0 >= policy.slopeMinimumSeparation {
                slopes.append((last.1 - first.1) / (last.0 - first.0))
            }
        }
        guard let slope = Self.median(slopes), let intercept = Self.median(points.map { $0.1 - slope * $0.0 }),
              let residual = Self.median(points.map { abs($0.1 - slope * $0.0 - intercept) }),
              slope.isFinite, intercept.isFinite, residual.isFinite else { return nil }
        return Trend(slope: slope, medianAbsoluteResidual: residual)
    }

    private mutating func deceleration(at date: Date) -> Bool {
        decelerationSupport = nil
        let low = speedWindow(endingAt: date, duration: policy.decelerationWindow)
        guard supported(low),
              low.allSatisfy({ upperSpeed($0) <= policy.arrivalSpeed }),
              let lowFirst = low.first, let lowLast = low.last,
              let lowMedian = median(low.map(upperSpeed)) else { return false }
        let lowMid = lowFirst.sample.observedAt.addingTimeInterval(
            lowLast.sample.observedAt.timeIntervalSince(lowFirst.sample.observedAt) / 2
        )
        if policy.requiresApproach {
            guard let highEpisode, highEpisode.end < lowFirst.sample.observedAt else { return false }
            let midpoint = highEpisode.start.addingTimeInterval(highEpisode.end.timeIntervalSince(highEpisode.start) / 2)
            let interval = lowMid.timeIntervalSince(midpoint)
            decelerationSupport = .init(intervalSeconds: interval, reductionMetersPerSecond: highEpisode.lowerMedian - lowMedian,
                highSpanSeconds: highEpisode.end.timeIntervalSince(highEpisode.start), lowSpanSeconds: lowLast.sample.observedAt.timeIntervalSince(lowFirst.sample.observedAt))
            return interval >= policy.decelerationMinimumInterval
                && interval <= policy.decelerationMaximumInterval
                && highEpisode.lowerMedian - lowMedian >= policy.decelerationMinimumReduction
        }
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

    private func speedWindow(endingAt date: Date, duration: Double) -> [Observation] {
        guard let allowance = policy.windowBoundaryAllowanceSeconds else {
            return history.filter { date.timeIntervalSince($0.sample.observedAt) <= duration }
        }
        let boundary = date.addingTimeInterval(-duration)
        guard let anchor = history.last(where: { $0.sample.observedAt <= boundary }),
              boundary.timeIntervalSince(anchor.sample.observedAt) <= allowance else { return [] }
        return [anchor] + history.filter { $0.sample.observedAt > boundary && $0.sample.observedAt <= date }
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

    private func median(_ values: [Double]) -> Double? { Self.median(values) }

    private static func median(_ values: [Double]) -> Double? {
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
