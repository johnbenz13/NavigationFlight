import Foundation

nonisolated enum PreferenceChange: Equatable, Sendable {
    case startChecklist(StartChecklistSelection)
    case showDriftLines(Bool)
    case progression(AppPreferences.Progression)
    case recoveryWindow(AppPreferences.RecoveryWindow)
    case routeAmendmentMode(RouteAmendmentMode)
    case destinationReporting(DestinationReportingMode)

    case phoneConsoleCollapsed(Bool)
    case toolbarVisibility(CockpitToolbarVisibility)
    case undoDuration(UndoDuration)

    var key: String {
        switch self {
        case .startChecklist: "cockpit.startChecklist"
        case .showDriftLines: "cockpit.showDriftLines"
        case .progression: "cockpit.progression"
        case .recoveryWindow: "recording.recoveryWindowSeconds"
        case .routeAmendmentMode: "cockpit.routeAmendmentMode"
        case .destinationReporting: "cockpit.destinationReporting"
        case .phoneConsoleCollapsed: "cockpit.phoneConsoleCollapsed"
        case .toolbarVisibility: "cockpit.toolbarVisibility"
        case .undoDuration: "cockpit.undoDurationSeconds"
        }
    }
}
