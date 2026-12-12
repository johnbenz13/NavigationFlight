import Foundation

enum CockpitProgressionNotice: Equatable, Sendable {
    enum Rejection: Equatable, Sendable {
        case alreadyReportedReached
        case undoExpired
        case actionUnavailable
        case invalidTimestamp
    }

    case automaticSuccessor(String)
    case manualSuccessor(String)
    case navigationComplete
    case rejected(Rejection)

    var title: String {
        switch self {
        case .automaticSuccessor(let waypoint):
            "\(waypoint) reached · successor started"
        case .manualSuccessor(let waypoint):
            "\(waypoint) reached · next leg ready"
        case .navigationComplete:
            "Navigation complete"
        case .rejected(.alreadyReportedReached):
            "Already reported reached"
        case .rejected(.undoExpired):
            "Undo expired"
        case .rejected(.actionUnavailable):
            "Action unavailable"
        case .rejected(.invalidTimestamp):
            "Invalid report time"
        }
    }

    var detail: String {
        switch self {
        case .automaticSuccessor:
            "Automatic progression · Undo restores the departing leg atomically."
        case .manualSuccessor:
            "Manual progression · no successor timing until Start next leg."
        case .navigationComplete:
            "Final leg recorded. No successor timer was started."
        case .rejected(.alreadyReportedReached):
            "No timing, target, focus, checklist, or history state changed."
        case .rejected(.undoExpired):
            "The 20-second undo window has ended. Navigation state was not changed."
        case .rejected(.actionUnavailable):
            "This action is not available in the current navigation state."
        case .rejected(.invalidTimestamp):
            "The report time precedes the active leg start. Navigation state was not changed."
        }
    }

    var supportsUndo: Bool {
        switch self {
        case .automaticSuccessor, .manualSuccessor, .navigationComplete:
            true
        case .rejected:
            false
        }
    }

    var isRejection: Bool {
        if case .rejected = self { return true }
        return false
    }

    static func arrivalReached(
        waypoint: String,
        progressionPolicy: Flight.ProgressionPolicy,
        hasSuccessor: Bool
    ) -> CockpitProgressionNotice {
        guard hasSuccessor else { return .navigationComplete }
        switch progressionPolicy {
        case .automaticNextLeg:
            return .automaticSuccessor(waypoint)
        case .manualNextLeg:
            return .manualSuccessor(waypoint)
        }
    }
}

enum CockpitDisclosure: Equatable, Sendable {
    case navigationMap
    case charts
    case frequencyPlan
    case checklist
    case previousLeg
    case nextLeg
}

struct CockpitPresentationState: Equatable, Sendable {
    static let quickFocusVisibilityDuration: TimeInterval = 4

    private(set) var toolbarVisibility: CockpitToolbarVisibility = .alwaysVisible
    private(set) var isToolbarLifecycleActive = true
    private(set) var toolbarGeneration = 0
    private(set) var areQuickFocusControlsVisible = true
    private(set) var quickFocusHideDeadline: Date?
    private(set) var activeDisclosure: CockpitDisclosure?
    enum ChartTransition: Equatable, Sendable {
        case dismissingMapSheet(String)
        case viewing(String)
        case dismissingViewer(returnFocus: String?)
    }

    private(set) var chartTransition: ChartTransition?
    private(set) var chartChooserID: UUID?
    private(set) var chartReturnFocus: String?
    private(set) var isNextLegMapPreviewPresented = false
    private(set) var mapFocusRequest: AviationMapFocusRequest?

    var isNavigationMapPresented: Bool { activeDisclosure == .navigationMap }

    var isChartsPresented: Bool { activeDisclosure == .charts }

    var viewerChartID: String? {
        guard case .viewing(let id) = chartTransition else { return nil }
        return id
    }

    var isFrequencyPlanPresented: Bool {
        activeDisclosure == .frequencyPlan
    }

    var isChecklistPresented: Bool { activeDisclosure == .checklist }
    var isPreviousLegPresented: Bool { activeDisclosure == .previousLeg }
    var isNextLegPresented: Bool { activeDisclosure == .nextLeg }

    var isToolbarPanelPresented: Bool {
        isNavigationMapPresented || isChartsPresented || chartTransition != nil
    }

    mutating func setToolbarVisibility(_ preference: CockpitToolbarVisibility, at date: Date) {
        guard toolbarVisibility != preference else { return }
        toolbarVisibility = preference
        areQuickFocusControlsVisible = preference == .alwaysVisible || isToolbarPanelPresented
        refreshToolbarDeadline(at: date)
    }

    mutating func emptyMapTapped(at date: Date) {
        guard isToolbarLifecycleActive else { return }
        areQuickFocusControlsVisible = true
        refreshToolbarDeadline(at: date)
    }

    mutating func mapInteractionOccurred(at date: Date) {
        // Pans, waypoint selection and plotting never reveal a hidden toolbar.
        guard areQuickFocusControlsVisible else { return }
        refreshToolbarDeadline(at: date)
    }

    mutating func toolbarInteractionOccurred(at date: Date) {
        guard isToolbarLifecycleActive else { return }
        areQuickFocusControlsVisible = true
        refreshToolbarDeadline(at: date)
    }

    mutating func toolbarPresentationChanged(at date: Date) {
        if isToolbarPanelPresented { areQuickFocusControlsVisible = true }
        refreshToolbarDeadline(at: date)
    }

    mutating func setToolbarLifecycleActive(_ active: Bool, at date: Date) {
        isToolbarLifecycleActive = active
        if !active {
            dismissForPositionCheck()
            areQuickFocusControlsVisible = toolbarVisibility == .alwaysVisible
        }
        refreshToolbarDeadline(at: date)
    }

    mutating func hideQuickFocusControlsIfExpired(at date: Date, generation: Int? = nil) {
        guard generation == nil || generation == toolbarGeneration,
              toolbarVisibility == .onMapTap, isToolbarLifecycleActive,
              !isToolbarPanelPresented,
              let quickFocusHideDeadline, date >= quickFocusHideDeadline else { return }
        areQuickFocusControlsVisible = false
        self.quickFocusHideDeadline = nil
    }

    private mutating func refreshToolbarDeadline(at date: Date) {
        toolbarGeneration += 1
        quickFocusHideDeadline = toolbarVisibility == .onMapTap && isToolbarLifecycleActive
            && areQuickFocusControlsVisible && !isToolbarPanelPresented
            ? date.addingTimeInterval(Self.quickFocusVisibilityDuration) : nil
    }

    mutating func setNavigationMapPresented(_ isPresented: Bool) {
        guard !isPresented || chartTransition == nil else { return }
        setDisclosure(.navigationMap, isPresented: isPresented)
    }

    mutating func showCharts() {
        guard chartTransition == nil else { return }
        chartReturnFocus = nil
        chartChooserID = nil
        activeDisclosure = .charts
    }

    mutating func showChartChooser(_ id: UUID) {
        guard isChartsPresented, chartTransition == nil else { return }
        chartChooserID = id
    }

    mutating func closeChartChooser() { chartChooserID = nil }

    mutating func openChart(_ id: String, fromCompactSheet: Bool) {
        guard isChartsPresented, chartTransition == nil else { return }
        chartReturnFocus = nil
        activeDisclosure = nil
        chartTransition = fromCompactSheet ? .dismissingMapSheet(id) : .viewing(id)
    }

    mutating func mapSheetDidDismiss() {
        guard case .dismissingMapSheet(let id) = chartTransition else { return }
        chartTransition = .viewing(id)
    }

    mutating func dismissChartViewer(returnToCharts: Bool) {
        guard let id = viewerChartID else { return }
        chartTransition = .dismissingViewer(returnFocus: returnToCharts ? id : nil)
    }

    mutating func chartViewerDidDismiss() {
        guard case .dismissingViewer(let focus) = chartTransition else { return }
        chartTransition = nil
        if let focus {
            chartReturnFocus = focus
            activeDisclosure = .charts
        }
    }

    mutating func closeCharts() {
        setDisclosure(.charts, isPresented: false)
        chartTransition = nil
        chartChooserID = nil
        chartReturnFocus = nil
    }

    mutating func setFrequencyPlanPresented(_ isPresented: Bool) {
        setDisclosure(.frequencyPlan, isPresented: isPresented)
    }

    mutating func setChecklistPresented(_ isPresented: Bool) {
        setDisclosure(.checklist, isPresented: isPresented)
    }

    mutating func setPreviousLegPresented(_ isPresented: Bool) {
        setDisclosure(.previousLeg, isPresented: isPresented)
    }

    mutating func setNextLegPresented(_ isPresented: Bool) {
        setDisclosure(.nextLeg, isPresented: isPresented)
        if !isPresented, isNextLegMapPreviewPresented {
            setNextLegMapPreviewPresented(false)
        }
    }

    /// Cancel presentations without refocusing the map: Position Check owns
    /// the current viewpoint and may need to restore it after disclosure.
    mutating func dismissForPositionCheck() {
        activeDisclosure = nil
        chartTransition = nil
        chartChooserID = nil
        chartReturnFocus = nil
        isNextLegMapPreviewPresented = false
    }

    mutating func activeLegDidChange() {
        setNextLegPresented(false)
        setPreviousLegPresented(false)
    }

    mutating func setNextLegMapPreviewPresented(_ isPresented: Bool) {
        isNextLegMapPreviewPresented = isPresented
        mapFocusRequest = AviationMapFocusRequest(mode: isPresented ? .nextLeg : .leg)
    }

    private mutating func setDisclosure(_ disclosure: CockpitDisclosure, isPresented: Bool) {
        if isPresented {
            activeDisclosure = disclosure
        } else if activeDisclosure == disclosure {
            activeDisclosure = nil
        }
    }
}
