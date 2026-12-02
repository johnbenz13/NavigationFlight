import Foundation

nonisolated enum RecordingStatus: Equatable, Sendable {
    case ready
    case prepared
    case recording
    case partialRecording
    case gpsGap
    case gpsResumed
    case recordingGPSUnavailable
    case checklistPersistenceFailed
    case recordingDegraded
    case recordingLowStorage
    case navigationCompleteRecordingContinues
    case landedAwaitingStop
    case physicalPhaseCorrected
    case closedComplete
    case closedIncomplete
}

nonisolated enum CockpitActivityIndicator: Equatable, Sendable {
    case none
    case active
    case warning

    init(isNavigationActive: Bool, recordingStatus: RecordingStatus) {
        switch recordingStatus {
        case .partialRecording, .gpsGap, .recordingGPSUnavailable,
             .checklistPersistenceFailed, .recordingDegraded, .recordingLowStorage, .physicalPhaseCorrected:
            self = .warning
        case .navigationCompleteRecordingContinues, .landedAwaitingStop:
            self = .active
        case .recording, .gpsResumed:
            self = isNavigationActive ? .active : .none
        case .ready, .prepared, .closedComplete, .closedIncomplete:
            self = .none
        }
    }

    var accessibilityLabel: LocalizedStringResource {
        switch self {
        case .none:
            "Cockpit"
        case .active:
            "Cockpit, active flight continues"
        case .warning:
            "Cockpit, recording warning"
        }
    }
}

nonisolated struct RecordingStatusPresentation: Equatable, Sendable {
    enum Tone: Equatable, Sendable {
        case neutral
        case caution
        case destructive
    }

    let title: LocalizedStringResource
    let compactTitle: LocalizedStringResource
    let detail: LocalizedStringResource
    let systemImage: String
    let tone: Tone
    let showsEndRecordingAction: Bool

    init(status: RecordingStatus) {
        switch status {
        case .ready:
            title = "Ready to record"
            compactTitle = "Ready"
            detail = "Recording begins when Start Leg is committed."
            systemImage = "record.circle"
            tone = .neutral
            showsEndRecordingAction = false
        case .prepared:
            title = "Prepared · Sensing"
            compactTitle = "PREPARED"
            detail = "Recording has not started. Location is monitored and recent samples are held for up to two minutes. Position remains hidden."
            systemImage = "location.circle"
            tone = .caution
            showsEndRecordingAction = false
        case .recording:
            title = "Recording"
            compactTitle = "RECORDING"
            detail = "GPS track samples are being saved without displaying the aircraft position."
            systemImage = "record.circle.fill"
            tone = .neutral
            showsEndRecordingAction = true
        case .partialRecording:
            title = "Partial Recording"
            compactTitle = "REC · PARTIAL"
            detail = "Recording began after airborne movement was detected. Earlier track history is unavailable."
            systemImage = "exclamationmark.circle.fill"
            tone = .caution
            showsEndRecordingAction = true
        case .gpsGap:
            title = "Recording · GPS Gap"
            compactTitle = "REC · GPS GAP"
            detail = "Recording continues, but GPS samples are temporarily unavailable. The gap is not interpolated."
            systemImage = "location.slash.fill"
            tone = .caution
            showsEndRecordingAction = true
        case .gpsResumed:
            title = "Recording · GPS Resumed"
            compactTitle = "REC · GPS RESUMED"
            detail = "Fresh GPS samples are being saved in a new track segment."
            systemImage = "location.fill"
            tone = .neutral
            showsEndRecordingAction = true
        case .recordingGPSUnavailable:
            title = "Recording · No GPS"
            compactTitle = "REC · NO GPS"
            detail = "Navigation actions are recorded without coordinates or a GPS track."
            systemImage = "location.slash.fill"
            tone = .caution
            showsEndRecordingAction = true
        case .checklistPersistenceFailed:
            title = "Checklist Changes Not Saved"
            compactTitle = "REC · WARNING"
            detail = "Checklist changes could not be saved. Navigation remains available. After restarting, the checklist may return to its last saved state."
            systemImage = "exclamationmark.triangle.fill"
            tone = .caution
            showsEndRecordingAction = true
        case .recordingDegraded:
            title = "Recording May Be Incomplete"
            compactTitle = "REC · WARNING"
            detail = "Some track data could not be saved. Navigation actions remain available."
            systemImage = "exclamationmark.triangle.fill"
            tone = .caution
            showsEndRecordingAction = true
        case .recordingLowStorage:
            title = "Recording · Low Storage"
            compactTitle = "REC · LOW STORAGE"
            detail = "New GPS track samples are paused. Saved evidence is preserved and navigation actions continue to be recorded when possible."
            systemImage = "externaldrive.badge.exclamationmark"
            tone = .caution
            showsEndRecordingAction = true
        case .navigationCompleteRecordingContinues:
            title = "Navigation Complete · Recording Continues"
            compactTitle = "NAV COMPLETE · REC"
            detail = "Navigation is complete. End the action-only recording when the Flight is over."
            systemImage = "checkmark.circle.fill"
            tone = .neutral
            showsEndRecordingAction = true
        case .landedAwaitingStop:
            title = "Landed · Awaiting Stop"
            compactTitle = "LANDED · REC"
            detail = "Landing was detected. Recording continues until a sustained stop is confirmed."
            systemImage = "airplane.arrival"
            tone = .neutral
            showsEndRecordingAction = true
        case .physicalPhaseCorrected:
            title = "Recording · Phase Corrected"
            compactTitle = "REC · CORRECTED"
            detail = "New sustained evidence corrected the detected flight phase without changing recorded history."
            systemImage = "arrow.trianglehead.2.clockwise.rotate.90"
            tone = .caution
            showsEndRecordingAction = true
        case .closedComplete:
            title = "Recording ended · Complete"
            compactTitle = "Ended · Complete"
            detail = "Navigation and physical flight recording completed."
            systemImage = "checkmark.circle.fill"
            tone = .neutral
            showsEndRecordingAction = false
        case .closedIncomplete:
            title = "Recording ended · Incomplete"
            compactTitle = "Ended · Incomplete"
            detail = "The recording ended before navigation was completed."
            systemImage = "exclamationmark.circle.fill"
            tone = .destructive
            showsEndRecordingAction = false
        }
    }
}
