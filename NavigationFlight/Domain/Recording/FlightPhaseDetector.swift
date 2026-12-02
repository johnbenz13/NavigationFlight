import Foundation

/// Uses the delivered arrival candidate as an advisory observer, never as a recording owner.
nonisolated struct FlightPhaseDetector: Equatable, Sendable {
    private var arrival: ArrivalDetectionExperiment
    private var history: [ArrivalDetectionExperiment.Observation] = []
    private var candidate: DetectedFlightPhase?
    private var candidateSince: Date?
    private(set) var snapshot = FlightPhaseSnapshot.unknown
    private let policy = ArrivalExperimentPolicy.sequence3

    init(entryPolicy: PhysicalFlightDetectionPolicy = .production) {
        arrival = ArrivalDetectionExperiment(policy: .sequence3, entryPolicy: entryPolicy)
    }

    mutating func process(_ observation: ArrivalDetectionExperiment.Observation) {
        let events = arrival.process(observation)
        if arrival.lastResetReason != nil {
            resetTrend()
            snapshot.phase = .unknown
        }
        guard arrival.currentEvidenceAvailable else {
            snapshot.phase = .unknown
            snapshot.gps = arrival.reason == .stale ? .stale : .receiving
            snapshot.observedAt = observation.sample.observedAt
            if arrival.reason == .quality {
                // A fresh but inaccurate fix is not callback silence. Its phase
                // is Unknown while GPS availability still reports receiving.
                snapshot.receivedAt = observation.monotonicTime
                snapshot.barometerAvailable = false
            }
            return
        }
        guard arrival.reason != .denseObservation else { return }
        let date = observation.sample.observedAt
        history.append(observation)
        let cutoff = date.addingTimeInterval(-policy.trendWindow)
        history.removeAll { $0.sample.observedAt < cutoff }
        snapshot.observedAt = date
        snapshot.receivedAt = observation.monotonicTime
        snapshot.gps = .receiving
        snapshot.barometerAvailable = observation.barometer.map {
            $0.relativeAltitudeMeters.isFinite && abs($0.observedAt.timeIntervalSince(date)) <= policy.barometerAssociationAge
        } ?? false

        switch arrival.state {
        case .preparing: snapshot.phase = .preparing
        case .groundMovement: snapshot.phase = .taxiing
        case .landedAwaitingStop:
            // Failure to establish a stationary stop does not revoke qualified
            // rollout. Conflicting/unsupported vertical evidence still does.
            snapshot.phase = [.accepted, .arrival, .stationary, .stopped].contains(arrival.reason)
                && arrival.gpsTrend != nil ? .landing : .unknown
        case .stopped: snapshot.phase = .stopped
        case .unavailable: snapshot.phase = .unknown
        case .airborne:
            if events.contains(.takeoffDetected) { snapshot.phase = .takeoff }
            updateAirbornePhase(at: date)
        }
    }

    mutating func advanceTime(_ time: Duration) {
        _ = arrival.advanceTime(time)
        guard let received = snapshot.receivedAt else { return }
        if time < received || time - received > .seconds(policy.maximumFixAge) {
            snapshot.phase = .unknown
            snapshot.gps = .stale
            snapshot.barometerAvailable = false
            resetTrend()
        }
    }

    mutating func interrupt() {
        _ = arrival.interrupt()
        snapshot = .unknown
        resetTrend()
    }

#if DEBUG
    mutating func installSnapshotForTesting(_ snapshot: FlightPhaseSnapshot) {
        self.snapshot = snapshot
        resetTrend()
    }
#endif

    private mutating func resetTrend() {
        history.removeAll()
        candidate = nil
        candidateSince = nil
    }

    private mutating func updateAirbornePhase(at date: Date) {
        let points = history.compactMap { observation -> (Double, Double)? in
            observation.sample.altitudeMeters.map { (observation.sample.observedAt.timeIntervalSince(date), $0) }
        }
        guard let gps = ArrivalDetectionExperiment.robustTrend(points: points, policy: policy) else {
            if snapshot.phase != .takeoff { snapshot.phase = .unknown }
            candidate = nil
            candidateSince = nil
            return
        }
        var sensorBins = Set<Double>()
        let barometerPoints = history.compactMap { observation -> (Double, Double)? in
            guard let value = observation.barometer, value.relativeAltitudeMeters.isFinite,
                  abs(value.observedAt.timeIntervalSince(observation.sample.observedAt)) <= policy.barometerAssociationAge,
                  value.observedAt <= date,
                  date.timeIntervalSince(value.observedAt) <= policy.trendWindow,
                  sensorBins.insert(floor(value.observedAt.timeIntervalSinceReferenceDate)).inserted else { return nil }
            return (value.observedAt.timeIntervalSince(date), value.relativeAltitudeMeters)
        }.sorted { $0.0 < $1.0 }
        let barometer = ArrivalDetectionExperiment.robustTrend(points: barometerPoints, policy: policy)
        guard gps.medianAbsoluteResidual <= policy.settledResidual,
              barometer.map({ abs($0.slope - gps.slope) <= policy.maximumTrendDisagreement }) ?? true else {
            snapshot.phase = .unknown
            candidate = nil
            candidateSince = nil
            return
        }
        let next: DetectedFlightPhase?
        if gps.slope >= 0.75 { next = .climbing }
        else if gps.slope <= -0.75 { next = .descending }
        else if abs(gps.slope) <= 0.3 { next = .cruising }
        else { next = nil }
        guard let next else {
            candidate = nil
            candidateSince = nil
            return // Fresh supported deadband retains the last advisory phase.
        }
        if candidate != next {
            candidate = next
            candidateSince = date
        }
        let duration = next == .cruising ? 20.0 : 10.0
        if let candidateSince, date.timeIntervalSince(candidateSince) >= duration { snapshot.phase = next }
    }
}
