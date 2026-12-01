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
