#if canImport(FlightEvidenceCore)
import FlightEvidenceCore
#endif
import Foundation

nonisolated enum ArrivalShadowReplay {
    struct Result: Codable {
        let schemaVersion: Int
        let policy: ArrivalExperimentPolicy
        let clockStatus: String
        let barometerTimingStatus: String
        let completeRows: Int
        let discardedTornTail: Bool
        let baselineStatus: String
        let retainedProductionPolicy: PhysicalFlightDetectionPolicySnapshot?
        let baselineTransitions: [ArrivalReplay.Transition]
        let counts: [String: Int]
        let transitions: [ArrivalReplay.Transition]
        let sourceDecisions: [ArrivalShadowRecord]
        let productionClosureMarkers: [ArrivalShadowRecord]
        let terminalState: String
    }

    static func replay(_ data: Data) throws -> Result {
        let torn = !data.isEmpty && data.last != 0x0a
        var lines = data.split(separator: 0x0a, omittingEmptySubsequences: false)
        if torn { lines.removeLast() }
        let rows = try lines.filter { !$0.isEmpty }.map { try ArrivalShadowCodec().decodeLine(Data($0)) }
        guard let header = rows.first, header.kind == .header, let json = header.policyJSON,
              let policyData = json.data(using: .utf8) else { throw DiagnosticBundleCodecError.invalidEventOrder }
        let policy = try JSONDecoder().decode(ArrivalExperimentPolicy.self, from: policyData)
        guard [ArrivalExperimentPolicy.original.version, ArrivalExperimentPolicy.deceleration1.version, ArrivalExperimentPolicy.sequence2.version, ArrivalExperimentPolicy.sequence3.version].contains(policy.version) else {
            throw DiagnosticBundleCodecError.invalidEventPayload(kind: "Unsupported shadow policy \(policy.version)")
        }
        guard policy.binSeconds >= 1, policy.trendWindow > 0, policy.trendWindow <= 120,
              (2...121).contains(policy.trendMinimumCount), policy.decelerationWindow > 0,
              policy.decelerationWindow <= 60, policy.decelerationMaximumInterval <= 300 else {
            throw DiagnosticBundleCodecError.invalidEventPayload(kind: "Unbounded shadow policy")
        }
        let production = try header.productionPolicyJSON.map { try JSONDecoder().decode(PhysicalFlightDetectionPolicySnapshot.self, from: Data($0.utf8)) }
        var baseline = PhysicalFlightDetector(policy: production?.policy ?? .production)
        var baselineTransitions: [ArrivalReplay.Transition] = []
        var detector = ArrivalDetectionExperiment(policy: policy, entryPolicy: production?.policy ?? .production)
        var lastSequence: UInt64?
        var lastSegment: UUID?
        var counts: [String: Int] = [:]
        var transitions: [ArrivalReplay.Transition] = []
        var exactClocks = true
        var hasBarometer = false
        var hasUnknownBarometerTiming = false
        for (index, row) in rows.enumerated() {
            guard row.flightIdentifier == header.flightIdentifier else { throw DiagnosticBundleCodecError.invalidEventOrder }
            var boundaryEvents: [PhysicalFlightDetector.Event] = []
            if row.kind == .interruption {
                boundaryEvents = detector.interrupt()
                baseline.interruptEvidence()
            }
            if row.kind == .decision, row.reason == "expired", let time = row.monotonicSeconds {
                boundaryEvents = detector.advanceTime(.seconds(time))
            }
            if !boundaryEvents.isEmpty {
                // Schema-1 decision rows may omit segment metadata; retain the last
                // observed segment rather than inventing an identity or losing the event.
                guard let segment = row.segmentIdentifier ?? lastSegment else { throw DiagnosticBundleCodecError.invalidEventOrder }
                transitions += boundaryEvents.map {
                    .init(observedAt: row.wallClock, segment: segment, sourceIndex: index, event: $0.diagnosticDescription)
                }
            }
            guard row.kind == .observation, let sample = row.sample,
                  let sequence = row.sequence, let segment = row.segmentIdentifier,
                  let receipt = row.sourceReceiptMonotonicSeconds ?? row.monotonicSeconds else { continue }
            guard lastSequence.map({ sequence > $0 }) ?? true else { throw DiagnosticBundleCodecError.invalidEventOrder }
            lastSequence = sequence
            lastSegment = segment
            if row.sourceReceiptMonotonicSeconds == nil { exactClocks = false }
            var location = ArrivalReplay.location(sample)
            if let original = row.originalFixReferenceSeconds {
                location = AircraftLocationSample(coordinate: location.coordinate, observedAt: Date(timeIntervalSinceReferenceDate: original), horizontalAccuracyMeters: location.horizontalAccuracyMeters,
                    altitudeMeters: location.altitudeMeters, verticalAccuracyMeters: location.verticalAccuracyMeters,
                    trueCourseDegrees: location.trueCourseDegrees, courseAccuracyDegrees: location.courseAccuracyDegrees,
                    groundSpeedMetersPerSecond: location.groundSpeedMetersPerSecond, speedAccuracyMetersPerSecond: location.speedAccuracyMetersPerSecond)
            }
            var observation = ArrivalDetectionExperiment.Observation(sample: location, receivedAt: row.wallClock, monotonicTime: .seconds(receipt))
            if let value = sample.barometricAltitudeMeters, let date = row.barometerObservedAt {
                hasBarometer = true
                if row.barometerMeasurementUptimeSeconds == nil { hasUnknownBarometerTiming = true }
                observation.barometer = .init(relativeAltitudeMeters: value, observedAt: date)
            }
            baselineTransitions += baseline.process(location, monotonicTime: .seconds(receipt)).map {
                .init(observedAt: location.observedAt, segment: segment, sourceIndex: index, event: $0.diagnosticDescription)
            }
            transitions += detector.process(observation).map {
                .init(observedAt: location.observedAt, segment: segment, sourceIndex: index, event: $0.diagnosticDescription)
            }
            counts[detector.reason.rawValue, default: 0] += 1
        }
        return Result(schemaVersion: 1, policy: policy,
            clockStatus: exactClocks ? "Original observation, receipt wall and source monotonic clocks retained; no legacy clock reconstruction." : "Some source receipt uptimes missing; consumption uptime fallback is explicit, not source-clock proof.",
            barometerTimingStatus: !hasBarometer ? "No associated barometer readings." : hasUnknownBarometerTiming
                ? "Some barometer measurement clocks unavailable; stored association dates may be callback times (legacy schema 1)."
                : "Original barometer measurement uptime and callback receipt clocks retained; observation wall dates are estimates mapped from those anchors.",
            completeRows: rows.count, discardedTornTail: torn,
            baselineStatus: production == nil ? "Retained production policy unavailable; comparison uses current defaults." : "Captured production policy, read-only comparison; no retrospective closure changes.",
            retainedProductionPolicy: production, baselineTransitions: baselineTransitions, counts: counts, transitions: transitions,
            sourceDecisions: rows.filter { $0.kind == .decision }, productionClosureMarkers: rows.filter { $0.kind == .productionClosed }, terminalState: detector.state.rawValue)
    }
}
