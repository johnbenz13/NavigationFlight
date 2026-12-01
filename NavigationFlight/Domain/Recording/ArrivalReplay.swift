#if canImport(FlightEvidenceCore)
import FlightEvidenceCore
#endif
import Foundation

/// Read-only, source-order replay shared by app tests and the local command.
nonisolated enum ArrivalReplay {
    struct Run: Codable {
        let entryPolicy: PhysicalFlightDetectionPolicySnapshot
        let policy: ArrivalExperimentPolicy
        let mode: String
        let inputCount: Int
        let segmentCount: Int
        let counts: [String: Int]
        let transitions: [Transition]
        let explanations: [Explanation]
        let unknownSeconds: Double
        let terminalState: String
        let maximumStopSupportSeconds: Double
        let terminalStopSupportSeconds: Double
        let tailAssessment: String
    }

    struct Transition: Codable {
        let observedAt: Date
        let segment: UUID
        let sourceIndex: Int
        let event: String
    }

    struct Explanation: Codable {
        let observedAt: Date
        let segment: UUID
        let sourceIndex: Int
        let reason: String
        let phase: String
        let reset: String?
        let landingSupportSeconds: Double
        let stopSupportSeconds: Double
        let speedUpperMetersPerSecond: Double?
        let gpsSlopeMetersPerSecond: Double?
        let gpsResidualMeters: Double?
        let distanceFromStopAnchorMeters: Double
    }

    struct Comparison: Codable {
        var schemaVersion = 1
        let receiptClock: String
        let sensorAssociation: String
        let ordering: String
        let historicalPolicyStatus: String
        let retainedBaselinePolicy: PhysicalFlightDetectionPolicySnapshot?
        let currentDefaultsComparison: PhysicalFlightDetectionPolicySnapshot
        let historicalPhysicalEvents: [FlightEvidenceBundleV1.EventEvidence]
        let historicalClosure: FlightEvidenceBundleV1.ClosureEvidence?
        let baselineTransitions: [Transition]
        let runs: [Run]
    }

    static func compare(_ bundle: FlightEvidenceBundleV1) throws -> Comparison {
        try DiagnosticBundleCodec().validate(bundle)
        let segments = bundle.trackSegments.enumerated().sorted {
            let left = $0.element.samples.first?.observedAt ?? .distantFuture
            let right = $1.element.samples.first?.observedAt ?? .distantFuture
            return left == right ? $0.offset < $1.offset : left < right
        }.map(\.element)
        let retained = retainedPolicy(bundle.detectorPolicyContext)
        var baseline = PhysicalFlightDetector(policy: retained?.policy ?? .production)
        var baselineEvents: [Transition] = []
        let start = segments.first?.samples.first?.observedAt ?? bundle.recordingManifest.startedAt
        for (segmentIndex, segment) in segments.enumerated() {
            if segmentIndex > 0 { baseline.interruptEvidence() }
            for (index, sample) in segment.samples.enumerated() {
                let events = baseline.process(location(sample), monotonicTime: .seconds(max(0, sample.observedAt.timeIntervalSince(start))))
                baselineEvents += events.map { .init(observedAt: sample.observedAt, segment: segment.identifier, sourceIndex: index, event: $0.diagnosticDescription) }
            }
        }
        var runs: [Run] = []
        for policy in [ArrivalExperimentPolicy.original, .deceleration1, .sequence2, .sequence3] {
            for barometer in [false, true] {
                runs.append(run(segments, start: start, policy: policy, barometer: barometer, entryPolicy: retained?.policy ?? .production))
            }
        }
        return Comparison(
            receiptClock: "Legacy reconstruction: receipt wall = observation date; monotonic = observation date minus first chronological segment date. Real receipt/staleness unavailable. Equal timestamps are not repaired.",
            sensorAssociation: "Legacy barometer association date unavailable; paired mode assumes contemporaneity, a sensitivity analysis only. Relative trend uses retained GPS-anchored values, not independent ground altitude.",
            ordering: "Segments ordered by first observed date, stable original-array tie break; original sample order/index preserved within each segment. No distinct-time filter, no cross-gap durations, no tail padding. Historical airborne state retained at boundaries; old segment array is not capture order.",
            historicalPolicyStatus: retained == nil ? "Unavailable/unsupported retained policy; baseline is explicitly CURRENT DEFAULTS, not historical fact." : "Retained version 1 policy; clocks, initial detector context and pre-capture observations still reconstructed.",
            retainedBaselinePolicy: retained, currentDefaultsComparison: .production,
            historicalPhysicalEvents: bundle.orderedEvents.filter { ["physicalStateChanged", "physicalStateCorrected", "recordingStarted", "navigationCompleted", "recordingClosed"].contains($0.payload.kind) },
            historicalClosure: bundle.closure, baselineTransitions: baselineEvents, runs: runs
        )
    }

    private static func run(_ segments: [FlightEvidenceBundleV1.TrackSegmentEvidence], start: Date,
                            policy: ArrivalExperimentPolicy, barometer: Bool, entryPolicy: PhysicalFlightDetectionPolicy) -> Run {
        var detector = ArrivalDetectionExperiment(policy: policy, entryPolicy: entryPolicy)
        var counts: [String: Int] = [:]
        var transitions: [Transition] = []
        var explanations: [Explanation] = []
        var lastDate: Date?
        var previousReason: String?
        var unknownSeconds = 0.0
        var unavailable = true
        var count = 0
        var maximumStopSupportSeconds = 0.0
        for (segmentIndex, segment) in segments.enumerated() {
            if segmentIndex > 0 {
                let events = detector.interrupt()
                if let first = segment.samples.first {
                    transitions += events.map { .init(observedAt: first.observedAt, segment: segment.identifier, sourceIndex: 0, event: $0.diagnosticDescription) }
                }
                unavailable = true
            }
            for (index, sample) in segment.samples.enumerated() {
                let elapsed = max(0, sample.observedAt.timeIntervalSince(start))
                if let lastDate {
                    let delta = max(0, sample.observedAt.timeIntervalSince(lastDate))
                    if unavailable { unknownSeconds += delta }
                    else if delta > policy.maximumFixAge { unknownSeconds += delta - policy.maximumFixAge }
                    if delta > policy.maximumFixAge {
                        let expiry = lastDate.addingTimeInterval(policy.maximumFixAge + 0.001)
                        let expiryEvents = detector.advanceTime(.seconds(max(0, expiry.timeIntervalSince(start))))
                        transitions += expiryEvents.map {
                            .init(observedAt: expiry, segment: segment.identifier, sourceIndex: index, event: $0.diagnosticDescription)
                        }
                    }
                }
                var observation = ArrivalDetectionExperiment.Observation(sample: location(sample), receivedAt: sample.observedAt, monotonicTime: .seconds(elapsed))
                if barometer, let altitude = sample.barometricAltitudeMeters {
                    observation.barometer = .init(relativeAltitudeMeters: altitude, observedAt: sample.observedAt)
                }
                let events = detector.process(observation)
                transitions += events.map { .init(observedAt: sample.observedAt, segment: segment.identifier, sourceIndex: index, event: $0.diagnosticDescription) }
                maximumStopSupportSeconds = max(maximumStopSupportSeconds, detector.stopSupportSeconds)
                let reason = detector.reason.rawValue
                counts[reason, default: 0] += 1
                if reason != previousReason || detector.lastResetReason != nil || !events.isEmpty || index == 0 {
                    explanations.append(.init(observedAt: sample.observedAt, segment: segment.identifier, sourceIndex: index,
                        reason: reason, phase: detector.diagnosticPhase, reset: detector.lastResetReason?.rawValue,
                        landingSupportSeconds: detector.landingSupportSeconds, stopSupportSeconds: detector.stopSupportSeconds,
                        speedUpperMetersPerSecond: sample.groundSpeedMetersPerSecond.flatMap { speed in sample.speedAccuracyMetersPerSecond.map { speed + $0 } },
                        gpsSlopeMetersPerSecond: detector.gpsTrend?.slope, gpsResidualMeters: detector.gpsTrend?.medianAbsoluteResidual,
                        distanceFromStopAnchorMeters: detector.stationaryDistanceMeters))
                }
                previousReason = reason
                unavailable = detector.diagnosticPhase == "unknown"
                lastDate = max(lastDate ?? sample.observedAt, sample.observedAt)
                count += 1
            }
        }
        return Run(entryPolicy: .init(policy: entryPolicy), policy: policy, mode: barometer ? "raw-assumed-recorded-barometer" : "raw-gps", inputCount: count,
            segmentCount: segments.count, counts: counts, transitions: transitions, explanations: explanations,
            unknownSeconds: unknownSeconds, terminalState: detector.state.rawValue,
            maximumStopSupportSeconds: maximumStopSupportSeconds, terminalStopSupportSeconds: detector.stopSupportSeconds,
            tailAssessment: detector.state == .stopped ? "Qualified stop observed; no claim about independent touchdown truth." : "Capture ends without current qualified stop. No extension or padding; inspect resets and support. Not automatically a missed arrival.")
    }

    static func location(_ sample: FlightEvidenceBundleV1.TrackSampleEvidence) -> AircraftLocationSample {
        .init(coordinate: .init(latitudeDegrees: sample.latitudeDegrees, longitudeDegrees: sample.longitudeDegrees),
            observedAt: sample.observedAt, horizontalAccuracyMeters: sample.horizontalAccuracyMeters,
            altitudeMeters: sample.altitudeMeters, verticalAccuracyMeters: sample.verticalAccuracyMeters,
            trueCourseDegrees: sample.courseDegrees, courseAccuracyDegrees: sample.courseAccuracyDegrees,
            groundSpeedMetersPerSecond: sample.groundSpeedMetersPerSecond, speedAccuracyMetersPerSecond: sample.speedAccuracyMetersPerSecond)
    }

    static func retainedPolicy(_ context: FlightEvidenceBundleV1.DetectorPolicyContext?) -> PhysicalFlightDetectionPolicySnapshot? {
        guard let context, context.version == "1" else { return nil }
        func value(_ key: String) -> Double? {
            guard case .number(let value) = context.values[key], value.isFinite, value >= 0 else { return nil }
            return value
        }
        let keys = ["maximumHorizontalAccuracyMeters", "maximumSpeedAccuracyMetersPerSecond", "groundMovementSpeedMetersPerSecond", "groundMovementWindowSeconds", "candidateInterruptionToleranceSeconds", "takeoffSpeedMetersPerSecond", "takeoffAltitudeGainMeters", "takeoffWindowSeconds", "landingSpeedMetersPerSecond", "landingAltitudeToleranceMeters", "landingWindowSeconds", "stoppedSpeedMetersPerSecond", "stoppedWindowSeconds", "provisionalTimeoutSeconds", "airborneLaunchWindowSeconds"]
        let values = keys.compactMap(value)
        guard values.count == keys.count else { return nil }
        return .init(version: context.version, policy: .init(maximumHorizontalAccuracyMeters: values[0], maximumSpeedAccuracyMetersPerSecond: values[1], groundMovementSpeedMetersPerSecond: values[2], groundMovementWindow: .seconds(values[3]), candidateInterruptionTolerance: .seconds(values[4]), takeoffSpeedMetersPerSecond: values[5], takeoffAltitudeGainMeters: values[6], takeoffWindow: .seconds(values[7]), landingSpeedMetersPerSecond: values[8], landingAltitudeToleranceMeters: values[9], landingWindow: .seconds(values[10]), stoppedSpeedMetersPerSecond: values[11], stoppedWindow: .seconds(values[12]), provisionalTimeout: .seconds(values[13]), airborneLaunchWindow: .seconds(values[14])))
    }
}
