#if DEBUG
import Foundation

/// Disposable, synthetic checkpoints. Explicit dates make expiry testable without sleeping.
enum CompletionRecoveryFixture {
    static func populateIfNeeded(store: any FlightRecordingStore, sourceData: Data,
                                 scenario: String, now: Date) async throws {
        guard await store.packages().isEmpty else { return }
        let plan = try FPLNavDecoder().decode(sourceData)
        let startedAt = now.addingTimeInterval(-120)
        let flight = Flight(flightPlanID: plan.id, legIDs: plan.legs.map(\.id),
                            activeLegIndex: 0, executionMode: .noWind)
        let engine = FlightRecordingEngine(store: store, flight: flight,
            flightPlanSnapshot: .init(id: plan.id, title: plan.title,
                                     legIDs: plan.legs.map(\.id), sourceData: sourceData))
        await engine.arm()
        let started = try await engine.promoteForStartLeg(at: startedAt, recordingID: UUID(),
                                                         eventIDs: [UUID(), UUID()])
        let candidate = FlightCompletionRecord.Candidate(id: UUID(),
            landingEstimate: startedAt.addingTimeInterval(10),
            landingConfirmedAt: startedAt.addingTimeInterval(20),
            stopEstimate: startedAt.addingTimeInterval(30),
            stopConfirmedAt: startedAt.addingTimeInterval(40),
            policyVersion: "synthetic-recovery")
        try await engine.installCompletionCandidateForTesting(candidate, receivedAt: .seconds(40))
        if scenario == "suppressed" {
            let snapshot = await engine.snapshot()
            _ = try await engine.commitCompletion(.init(operationID: UUID(), flightID: flight.id,
                recordingID: started.recording.id, generation: snapshot.completionGeneration,
                action: .keepRecording, candidateID: candidate.id,
                confirmedAt: startedAt.addingTimeInterval(41)), at: .seconds(41))
        }
        try await engine.checkpoint(recordingID: started.recording.id, at: now.addingTimeInterval(-30))
    }
}
#endif
