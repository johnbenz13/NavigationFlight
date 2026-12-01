import FlightEvidenceCore
import Foundation
import Testing
@testable import NavigationFlight

@Suite("Read-only arrival replay")
struct ArrivalReplayTests {
    @Test("Raw replay keeps conflicting source rows and airborne context across segments")
    func chronologyAndBoundaries() throws {
        let first = UUID(), second = UUID()
        let rows = (0...60).map { sample($0, speed: 35) }
        let bundle = bundle(segments: [
            .init(identifier: second, samples: [sample(61, speed: 4), sample(61, speed: 5), sample(62, speed: 4)]),
            .init(identifier: first, samples: rows)
        ])
        let report = try ArrivalReplay.compare(bundle)
        #expect(report.retainedBaselinePolicy == nil)
        #expect(report.historicalPolicyStatus.contains("CURRENT DEFAULTS"))
        let run = try #require(report.runs.first { $0.policy.version == ArrivalExperimentPolicy.sequence3.version && $0.mode == "raw-gps" })
        #expect(run.inputCount == 64)
        #expect(run.counts.values.reduce(0, +) == 64)
        #expect(run.counts["conflictingTimestamp"] == 1)
        #expect(run.terminalState == "airborne")
        #expect(run.transitions.first?.segment == first)
        #expect(run.explanations.contains { $0.segment == second && $0.sourceIndex == 1 && $0.reason == "conflictingTimestamp" })
    }

    @Test("Replay is deterministic and leaves historical outcomes and input unchanged")
    func deterministicReadOnly() throws {
        let input = bundle(segments: [.init(identifier: UUID(), samples: (0...80).map { sample($0, speed: 35) })])
        let before = try DiagnosticBundleCodec().encode(input)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        #expect(try encoder.encode(ArrivalReplay.compare(input)) == encoder.encode(ArrivalReplay.compare(input)))
        #expect(try DiagnosticBundleCodec().encode(input) == before)
    }

    @Test("Legacy replay records callback-free expiry before reacquisition")
    func expiryTransition() throws {
        var position = 0.0
        let samples: [FlightEvidenceBundleV1.TrackSampleEvidence] = (Array(0...450) + Array(457...650)).map { time in
            let altitude: Double = time <= 60 ? 400 : time < 180 ? 100 + Double(180 - time) * 2.5 : 100
            let speed: Double = time <= 170 ? 35 : time <= 200 ? 35 - Double(time - 170) : time <= 245 ? 5 : max(0, 5 - Double(time - 245))
            position += speed
            return .init(latitudeDegrees: 32 + position / 111_195, longitudeDegrees: 34.8,
                observedAt: Date(timeIntervalSince1970: Double(time)), horizontalAccuracyMeters: 3,
                altitudeMeters: altitude, verticalAccuracyMeters: 5, groundSpeedMetersPerSecond: speed,
                speedAccuracyMetersPerSecond: 0.2, courseDegrees: 0, courseAccuracyDegrees: 1)
        }
        let report = try ArrivalReplay.compare(bundle(segments: [.init(identifier: UUID(), samples: samples)]))
        let run = try #require(report.runs.first { $0.policy.version == ArrivalExperimentPolicy.sequence3.version && $0.mode == "raw-gps" })
        let correction = try #require(run.transitions.first { $0.event == "correction: stopped -> landedAwaitingStop" })
        #expect(abs(correction.observedAt.timeIntervalSince1970 - 455.001) < 0.000001)
        #expect(run.transitions.filter { $0.event == "sustainedStopDetected" }.count == 2)
        #expect(run.terminalState == "stopped")
    }

    private func sample(_ time: Int, speed: Double) -> FlightEvidenceBundleV1.TrackSampleEvidence {
        .init(latitudeDegrees: 32, longitudeDegrees: 34.8, observedAt: Date(timeIntervalSince1970: Double(time)), horizontalAccuracyMeters: 5,
              altitudeMeters: 500, verticalAccuracyMeters: 5, groundSpeedMetersPerSecond: speed, speedAccuracyMetersPerSecond: 0.2)
    }

    private func bundle(segments: [FlightEvidenceBundleV1.TrackSegmentEvidence]) -> FlightEvidenceBundleV1 {
        .init(bundleIdentifier: UUID(), capturedAt: Date(timeIntervalSince1970: 100), sourceState: .active,
            applicationContext: .init(appVersion: "test", appBuild: "test", platform: "test", osVersion: "test"), detectorPolicyContext: nil,
            recordingManifest: .init(recordingIdentifier: UUID(), flightIdentifier: UUID(), startedAt: Date(timeIntervalSince1970: 0), physicalState: "airborne", navigationState: "active", gpsCoverage: "partial"),
            flightPlan: .init(identifier: UUID(), title: "Synthetic", legIdentifiers: [], sourceData: nil), closure: nil, orderedEvents: [], trackSegments: segments)
    }
}
