#if DEBUG
import Foundation

/// Deterministic synthetic presentation evidence, never a detector validation trace.
nonisolated enum CompletedFlightSummaryFixture {
    static func prepare(mode: String, engine: FlightRecordingEngine, store: any FlightRecordingStore,
                        recording: FlightRecording, receivedAt: Duration) async throws -> FlightRecordingEngineSnapshot {
        let start = recording.startedAt
        let end = start.addingTimeInterval(1800)
        if mode != "manual" {
            let points: [(Double, Double)] = [(32.18, 34.83), (32.25, 34.85), (32.32, 34.87), (32.45, 34.9)]
            let samples = points.enumerated().map { index, point in
                RecordedTrackSample(coordinate: .init(latitudeDegrees: point.0, longitudeDegrees: point.1),
                    observedAt: start.addingTimeInterval(Double(index) * 500),
                    horizontalAccuracyMeters: 5, altitudeMeters: 300, verticalAccuracyMeters: 5,
                    groundSpeedMetersPerSecond: 40, speedAccuracyMetersPerSecond: 1,
                    courseDegrees: 20, courseAccuracyDegrees: 3)
            }
            if mode == "partial" {
                for pair in [Array(samples.prefix(2)), Array(samples.suffix(2))] {
                    try await store.appendTrackBatch(.init(recordingID: recording.id, segmentID: UUID(), samples: pair))
                }
            } else {
                try await store.appendTrackBatch(.init(recordingID: recording.id, segmentID: UUID(), samples: samples))
            }
            try await store.synchronizeTrack(recordingID: recording.id)
        }
        if mode == "normal" {
            try await engine.completeNavigationForTesting(at: start.addingTimeInterval(1200))
        }
        if mode != "manual" {
            try await engine.installCompletionCandidateForTesting(.init(id: UUID(),
                landingEstimate: mode == "missing" ? nil : start.addingTimeInterval(1620),
                landingConfirmedAt: start.addingTimeInterval(1650), stopEstimate: nil,
                stopConfirmedAt: end, policyVersion: "synthetic-completed-summary"),
                receivedAt: receivedAt)
        }
        if mode != "normal" {
            let current = await engine.snapshot()
            let intent = FlightCompletionIntent(operationID: UUID(), flightID: recording.flightID,
                recordingID: recording.id, generation: current.completionGeneration,
                action: mode == "manual" ? .manualEnd : .detectedEnd,
                candidateID: current.completionCandidate?.id,
                confirmedAt: end.addingTimeInterval(mode == "delayed" ? 600 : 30))
            _ = try await engine.commitCompletion(intent, at: receivedAt)
        }
        return await engine.snapshot()
    }
}
#endif
