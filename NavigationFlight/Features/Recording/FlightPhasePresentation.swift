import Foundation

nonisolated struct FlightPhasePresentation: Equatable, Sendable {
    let phase: DetectedFlightPhase
    let disclosureTitle: LocalizedStringResource
    let availability: LocalizedStringResource
    let advisory: LocalizedStringResource
    let compactAdvisory: LocalizedStringResource

    init(snapshot: FlightPhaseSnapshot, status: RecordingStatus) {
        phase = snapshot.phase
        disclosureTitle = status == .prepared ? "Prepared · Sensing" : "Recording"
        switch status {
        case .prepared:
            switch snapshot.gps {
            case .receiving: availability = "GPS receiving · Sensing"
            case .unavailable: availability = "GPS unavailable · Sensing"
            case .stale: availability = "GPS stale · Sensing"
            }
            advisory = snapshot.gps == .stale
                ? "Last phase is not presented as current."
                : Self.advisory(for: snapshot.phase)
        case .recordingDegraded, .recordingLowStorage, .checklistPersistenceFailed:
            availability = "Recording interrupted"
            advisory = "Recording needs attention. No automatic completion is declared."
        default:
            switch snapshot.gps {
            case .unavailable:
                availability = "GPS unavailable · Recording continues"
                advisory = "Current phase cannot be established. Map and charts remain available."
            case .stale:
                availability = "GPS stale · Recording continues"
                advisory = "Last phase is not presented as current."
            case .receiving:
                availability = snapshot.barometerAvailable
                    ? "GPS receiving · Recording active"
                    : "GPS receiving · Optional sensors unavailable"
                advisory = snapshot.phase == .stopped && status == .navigationCompleteRecordingContinues
                    ? "Advisory detection. Navigation remains under your control."
                    : !snapshot.barometerAvailable && snapshot.phase != .unknown
                        ? "Other evidence supports this advisory phase. Terrain and barometer are optional."
                        : Self.advisory(for: snapshot.phase)
            }
        }
        compactAdvisory = advisory == Self.advisory(for: .descending)
            ? "Descent is not proof of landing. Map and charts remain available."
            : advisory
    }

    var title: LocalizedStringResource {
        switch phase {
        case .preparing: "Detected phase · Preparing"
        case .taxiing: "Detected phase · Taxiing"
        case .takeoff: "Detected phase · Takeoff"
        case .climbing: "Detected phase · Climbing"
        case .cruising: "Detected phase · Cruising"
        case .descending: "Detected phase · Descending"
        case .landing: "Detected phase · Landing"
        case .stopped: "Detected phase · Stopped"
        case .unknown: "Detected phase · Unknown"
        }
    }

    private static func advisory(for phase: DetectedFlightPhase) -> LocalizedStringResource {
        switch phase {
        case .preparing: "Waiting for credible flight movement."
        case .taxiing: "Ground movement detected."
        case .takeoff: "Takeoff detected from sustained evidence."
        case .climbing: "Sustained climb detected."
        case .cruising: "Sustained level airborne movement detected."
        case .descending: "Descent detected. Landing is not yet established."
        case .landing: "Touchdown / rollout detected. Recording continues until sustained stop."
        case .stopped: "Landing and stop detected. Navigation is awaiting confirmation."
        case .unknown: "Current phase cannot be established. Map and charts remain available."
        }
    }
}
