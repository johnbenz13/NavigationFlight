#if DEBUG
import Foundation

/// Synthetic disclosure states only. No private recordings or production controls.
nonisolated enum PhaseDisclosureFixture {
    static func state(index: Int, receivedAt: Duration) -> (FlightPhaseSnapshot, RecordingStatus) {
        let phases = DetectedFlightPhase.allCases
        var snapshot = FlightPhaseSnapshot(
            phase: phases[index % phases.count], gps: .receiving,
            observedAt: Date(timeIntervalSince1970: 1_800_000_000),
            receivedAt: receivedAt, barometerAvailable: true
        )
        var status = RecordingStatus.recording
        switch index {
        case 9: snapshot.phase = .climbing; snapshot.barometerAvailable = false
        case 10: snapshot.phase = .unknown // Conflicting supported sensor evidence.
        case 11: snapshot.phase = .unknown; snapshot.gps = .unavailable
        case 12: snapshot.phase = .unknown; snapshot.gps = .stale
        case 13: snapshot.phase = .unknown; status = .recordingDegraded
        default: break
        }
        return (snapshot, status)
    }
}
#endif
