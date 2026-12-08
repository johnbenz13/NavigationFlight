import Foundation

enum CockpitPlanError: Error, Equatable, Sendable, LocalizedError {
    case legacyPlan(version: Int)
    case emptyPlan
    case unsupportedVersion(Int)
    case malformedPlan(String)
    case fileAccess

    var errorDescription: String? {
        switch self {
        case .legacyPlan:
            "This plan has no saved execution data. Open and resave it in Navigation Editor, then try again."
        case .emptyPlan:
            "This plan has no route legs. Add a route in Navigation Editor and resave it."
        case .unsupportedVersion(let version):
            "Format version \(version) isn’t supported. Resave the plan with the current Navigation Editor."
        case .malformedPlan(let detail):
            "The plan is malformed or incomplete. \(detail)"
        case .fileAccess:
            "Navigation Flight couldn’t access the selected file. Check its location and permissions, then try again."
        }
    }
}

struct CockpitFeatureState: Equatable, Sendable {
    struct PendingReachUndo: Equatable, Sendable {
        enum Kind: Equatable, Sendable {
            case identificationPoint(String)
            case destination(legNumber: Int, isFinalLeg: Bool)
            case routeBoundary(isRejoin: Bool)

            var label: String {
                switch self {
                case .identificationPoint(let name): "\(name) reached"
                case .destination(let legNumber, let isFinalLeg):
                    isFinalLeg ? "Final arrival reached" : "Leg \(legNumber) arrival reached"
                case .routeBoundary(let isRejoin):
                    isRejoin ? "Rejoin point reached" : "Departure point reached"
                }
            }
        }

        let kind: Kind
        var window: ReachUndoWindow
        var expiresAt: Date { window.expiresAt }
        let flight: Flight
        let legStartChecklists: [UUID: LegStartChecklistState]
        let selectedLegIndex: Int
        let cockpitRestoration: CockpitRestoration
        var originalEventID: UUID? = nil
    }

    typealias LegStartChecklistState = LegStartChecklistCapture

    let progressionPolicy: Flight.ProgressionPolicy
    private(set) var flightPlan: FlightPlan?
    private(set) var selectedLegIndex = 0
    private(set) var mode = NavigationMode.noWind
    private(set) var flight: Flight? {
        didSet { refreshAmendmentDeparture() }
    }
    private(set) var flightPlanSourceData: Data?
    private(set) var legStartChecklists: [UUID: LegStartChecklistState] = [:]
    private(set) var areDriftLinesVisible = true
    private var navigationGeneration: UUID?
    private(set) var pendingReachUndo: PendingReachUndo?
    private(set) var routeAmendmentDraft: RouteAmendmentDraft?
    private(set) var isAmendmentWorkspaceVisible = false
    private(set) var isAmendmentPlotting = false
    var amendmentSave: RouteAmendmentSave?
    private(set) var replacingPendingAmendmentID: UUID?
    var pendingAmendmentManagementSave: PendingAmendmentManagementSave?

    struct PendingAmendmentManagementSave: Equatable {
        let change: PendingAmendmentChange
        let eventID: UUID
        let timestamp: Date
        let elapsed: Duration
        let restoration: CockpitRestoration
        let destinationName: String?
        var status: RouteAmendmentSave.Status
        var disarm: AmendmentDisarmRequest? = nil
        var undoDuration: UndoDuration = .fiveSeconds
    }

    struct RouteAmendmentSave: Equatable {
        let amendment: PendingRouteAmendment
        let replacingPendingID: UUID?
        let timestamp: Date
        let elapsed: Duration
        var status: Status
        var eventIDs: [UUID] = []
        var checklistSelection: StartChecklistSelection = .tzeKivun

        enum Status: Equatable {
            case saving
            case failed(canEdit: Bool)
        }
    }

    var routeForAmendment: RouteAmendmentRoute? {
        guard let flightPlan else { return nil }
        if routeAmendmentDraft?.isAcceptedInspection == true,
           let flight, let activation = flight.activatedRouteAmendment {
            return .init(legs: flightPlan.legs, firstAvailable: activation.amendment.departure,
                         navigationMode: flight.executionMode)
        }
        var route = flight?.routeForAmendment(in: flightPlan)
        route?.driftAngleDegrees = flightPlan.parameters.driftAngle.value
        return route
    }

    mutating func updateRouteAmendment(
        _ intent: RouteAmendmentDraft.Intent, mode: RouteAmendmentMode = .manual
    ) {
        if let flight, flight.pendingRouteAmendment != nil || flight.activatedRouteAmendment != nil {
            switch intent {
            case .toggleWorkspace:
                if isAmendmentWorkspaceVisible { updateRouteAmendment(.pause) }
                else { openAcceptedAmendment() }
            case .open, .resume: openAcceptedAmendment()
            case .pause:
                isAmendmentWorkspaceVisible = false
                isAmendmentPlotting = false
            default:
                guard isAmendmentWorkspaceVisible, routeAmendmentDraft?.isAcceptedInspection == true,
                      let route = routeForAmendment else { return }
                routeAmendmentDraft?.update(intent, route: route)
            }
            return
        }
        // Presentation commands never invoke a Flight transition or recording operation.
        if case .toggleWorkspace = intent {
            updateRouteAmendment(isAmendmentWorkspaceVisible ? .pause : .open, mode: mode)
            return
        }
        if case .togglePlotting = intent { return }
        if case .pause = intent {
            isAmendmentWorkspaceVisible = false
            isAmendmentPlotting = false
            if routeAmendmentDraft?.hasContent == false {
                clearAmendmentDraft()
            } else if let route = routeForAmendment {
                routeAmendmentDraft?.update(.pause, route: route)
            }
            return
        }
        if amendmentSave != nil {
            switch intent {
            case .open, .resume:
                if let route = routeForAmendment, routeAmendmentDraft != nil {
                    isAmendmentWorkspaceVisible = true
                    isAmendmentPlotting = false
                    routeAmendmentDraft?.update(.resume, route: route)
                }
            default: break
            }
            return
        }
        guard amendmentSave == nil, pendingAmendmentManagementSave == nil,
              flight?.pendingRouteAmendment?.id == replacingPendingAmendmentID else { return }
        if case .discard = intent {
            clearAmendmentDraft()
            return
        }
        guard let flight, let flightPlan, let route = routeForAmendment else { return }
        if case .open = intent, routeAmendmentDraft == nil {
            routeAmendmentDraft = RouteAmendmentDraft(flightID: flight.id, mode: mode)
        }
        guard routeAmendmentDraft?.flightID == flight.id else { return }
        switch intent {
        case .open, .resume:
            isAmendmentWorkspaceVisible = true
            isAmendmentPlotting = false
        case .plot:
            guard isAmendmentWorkspaceVisible else { return }
        case .editLeg, .checkLeg, .chooseLeg:
            guard isAmendmentWorkspaceVisible else { return }
        case .movePoint, .chooseDeparture, .chooseRejoin:
            guard isAmendmentWorkspaceVisible else { return }
            isAmendmentPlotting = true
        case .undo:
            if routeAmendmentDraft?.step == .review, routeAmendmentDraft?.legPanel == nil {
                routeAmendmentDraft?.update(.back, route: route)
            }
        default: break
        }
        routeAmendmentDraft?.update(
            intent, route: route,
            estimateInputs: .init(
                mode: flight.executionMode,
                magneticVariationEast: flightPlan.parameters.magneticVariationEast,
                planningAirspeed: flightPlan.parameters.planningAirspeed,
                defaultWind: flightPlan.operationalContext.defaultWind
            )
        )
        isAmendmentPlotting = isAmendmentWorkspaceVisible && amendmentSave == nil
            && routeAmendmentDraft?.rejoin == nil

    }

    init(progressionPolicy: Flight.ProgressionPolicy = .automaticNextLeg) {
        self.progressionPolicy = progressionPolicy
    }

    var canSelectPreviousLeg: Bool {
        flight?.legState == .ready && flight?.legTimings.isEmpty == true && selectedLegIndex > 0
    }
    var canSelectNextLeg: Bool {
        guard flight?.legState == .ready,
              flight?.legTimings.isEmpty == true,
              case .eligible(let plannedNavigation)? = flightPlan?.plannedNavigation else { return false }
        return selectedLegIndex + 1 < plannedNavigation.legs.count
    }

    var hasChecklistAcknowledgements: Bool {
        legStartChecklists.values.contains { $0.reviewState == .noted }
    }

    var hasProtectedPilotWork: Bool {
        flight?.hasProtectedPilotWork == true || hasChecklistAcknowledgements
    }

    var isAcceptedFlightInProgress: Bool {
        guard let flight else { return false }
        return flight.legState == .ready || flight.legState == .active
    }

    var activeLegStartChecklist: LegStartChecklistState? {
        guard let flight, flight.legState == .active else { return nil }
        let captured = legStartChecklists[flight.legIDs[flight.activeLegIndex]]
        return captured?.selection == StartChecklistSelection.none ? nil : captured
    }

    mutating func accept(
        _ flightPlan: FlightPlan,
        flightID: UUID = UUID(),
        sourceData: Data? = nil
    ) throws {
        switch flightPlan.plannedNavigation {
        case .unavailableLegacyFormat(let version):
            throw CockpitPlanError.legacyPlan(version: version)
        case .emptyPlan:
            throw CockpitPlanError.emptyPlan
        case .eligible(let plannedNavigation):
            guard !plannedNavigation.legs.isEmpty else { throw CockpitPlanError.emptyPlan }
            self.flightPlan = flightPlan
            flightPlanSourceData = sourceData
            selectedLegIndex = 0
            mode = .noWind
            flight = Flight(
                id: flightID,
                flightPlanID: flightPlan.id,
                legIDs: flightPlan.legs.map(\.id),
                activeLegIndex: selectedLegIndex,
                executionMode: mode,
                progressionPolicy: progressionPolicy
            )
            legStartChecklists = [:]
            navigationGeneration = nil
            areDriftLinesVisible = true
            pendingReachUndo = nil
            clearAmendmentDraft()
            pendingAmendmentManagementSave = nil
        }
    }

    mutating func restore(
        flightPlan: FlightPlan,
        flight: Flight,
        sourceData: Data?,
        cockpitContext: RecordingCockpitContext? = nil
    ) {
        precondition(flight.flightPlanID == flightPlan.id)
        precondition(flight.sourceLegIDs == flightPlan.legs.map(\.id))
        self.flightPlan = flightPlan
        flightPlanSourceData = sourceData
        selectedLegIndex = flight.activeLegIndex
        mode = flight.executionMode
        self.flight = flight
        legStartChecklists = cockpitContext?.checklists ?? [:]
        navigationGeneration = cockpitContext?.navigationGeneration
        areDriftLinesVisible = cockpitContext?.areDriftLinesVisible ?? true
        createPendingLegStartChecklistForActiveLeg()
        pendingReachUndo = nil
        clearAmendmentDraft()
        pendingAmendmentManagementSave = nil
    }

    mutating func toggleDriftLines() {
        areDriftLinesVisible.toggle()
    }

    mutating func selectPreviousLeg() {
        guard canSelectPreviousLeg else { return }
        let candidate = selectedLegIndex - 1
        guard (try? flight?.selectReadyLeg(index: candidate, mode: .noWind)) != nil else { return }
        selectedLegIndex = candidate
    }

    mutating func selectNextLeg() {
        guard canSelectNextLeg else { return }
        let candidate = selectedLegIndex + 1
        guard (try? flight?.selectReadyLeg(index: candidate, mode: .noWind)) != nil else { return }
        selectedLegIndex = candidate
    }

    mutating func startLeg(at timestamp: Date = .now, checklistSelection: StartChecklistSelection = .tzeKivun) throws {
        guard var nextFlight = flight else {
            throw Flight.TransitionError.legNotReady
        }
        try nextFlight.startLeg(at: timestamp)
        flight = nextFlight
        createPendingLegStartChecklistForActiveLeg(selection: checklistSelection)
        pendingReachUndo = nil
    }

    mutating func installPendingAmendment(_ transition: CommittedNavigationTransition) {
        installCommittedFlight(transition.flight)
        installCockpitContext(transition.cockpitContext)
        clearAmendmentDraft()
    }

    mutating func restoreAmendmentDraft(_ draft: RouteAmendmentDraft) {
        guard draft.flightID == flight?.id, flight?.legState != .completed,
              flight?.pendingRouteAmendment == nil, flight?.activatedRouteAmendment == nil else { return }
        routeAmendmentDraft = draft
        refreshAmendmentDeparture()
        isAmendmentWorkspaceVisible = false
        isAmendmentPlotting = false
    }

    mutating func clearAmendmentDraft() {
        isAmendmentWorkspaceVisible = false
        isAmendmentPlotting = false
        replacingPendingAmendmentID = nil
        amendmentSave = nil
        routeAmendmentDraft = nil
    }

    mutating func openReplacementDraft(pendingID: UUID) {
        guard flight?.pendingRouteAmendment?.id == pendingID else { return }
        openAcceptedAmendment()
    }

    private mutating func openAcceptedAmendment() {
        guard pendingAmendmentManagementSave == nil, let flight,
              let amendment = flight.pendingRouteAmendment ?? flight.activatedRouteAmendment?.amendment,
              let plan = flightPlan else { return }
        let route = flight.activatedRouteAmendment == nil ? routeForAmendment
            : RouteAmendmentRoute(legs: plan.legs, firstAvailable: amendment.departure,
                                  navigationMode: flight.executionMode)
        guard let route else { return }
        if routeAmendmentDraft?.isAcceptedInspection != true {
            routeAmendmentDraft = .init(inspecting: amendment, on: route)
        }
        routeAmendmentDraft?.update(.open, route: route)
        isAmendmentWorkspaceVisible = true
        isAmendmentPlotting = false
    }

    mutating func installDisarmedPreparation(_ saved: RouteAmendmentDraft.Persistence?) throws {
        clearAmendmentDraft()
        guard let saved, let flight, flight.pendingRouteAmendment == nil,
              flight.activatedRouteAmendment == nil, let route = routeForAmendment else { return }
        let draft = try RouteAmendmentDraft(recovering: saved, flightID: flight.id, route: route)
        restoreAmendmentDraft(draft)
        updateRouteAmendment(.open)
    }

    var pendingAmendmentManagement: PendingAmendmentManagement? {
        guard let flight, let plan = flightPlan, let pending = flight.pendingRouteAmendment else { return nil }
        let original = flight.originalDestinationReport(in: plan).map { report in
            PendingAmendmentManagement.OriginalDestination(
                report: report, name: plan.legs[flight.activeLegIndex].arrival.name
            )
        }
        return .init(id: pending.id, departureName: pending.departureStop?.name ?? String(localized: "Departure point"),
                     legNumber: pending.departure.legIndex + 1, originalDestination: original)
    }

    mutating func invalidateAmendmentDeparture() {
        routeAmendmentDraft?.requireNewDeparture()
    }

    mutating func acknowledgeAmendmentDeparture(_ id: UUID) {
        routeAmendmentDraft?.acknowledgeDepartureInvalidation(id)
    }

    private mutating func refreshAmendmentDeparture() {
        guard flight?.pendingRouteAmendment == nil, flight?.activatedRouteAmendment == nil,
              routeAmendmentDraft?.flightID == flight?.id, let route = routeForAmendment else { return }
        // Route eligibility comes only from Flight's reported progress. Neither
        // a timeline tick nor map/GPS activity invokes an invalidation heuristic.
        routeAmendmentDraft?.validateDeparture(on: route)
        if routeAmendmentDraft?.departureInvalidation != nil { isAmendmentPlotting = false }
    }

    mutating func installCommittedFlight(_ committedFlight: Flight) {
        guard let flightPlan,
              committedFlight.id == flight?.id,
              committedFlight.flightPlanID == flightPlan.id else { return }
        flight = committedFlight
        selectedLegIndex = committedFlight.activeLegIndex
        createPendingLegStartChecklistForActiveLeg()
        pendingReachUndo = nil
    }

    mutating func installCommittedDestinationIdentification(_ committedFlight: Flight) {
        installCommittedFlight(committedFlight)
        hideActiveLegStartChecklistForPhase()
    }

    func routeBoundaryUndo(isRejoin: Bool, restoration: CockpitRestoration,
                           eventID: UUID, at timestamp: Date, duration: UndoDuration = .fiveSeconds) -> PendingReachUndo? {
        guard let flight else { return nil }
        return PendingReachUndo(kind: .routeBoundary(isRejoin: isRejoin),
                                window: ReachUndoWindow(availableAt: timestamp, duration: duration), flight: flight,
                                legStartChecklists: legStartChecklists, selectedLegIndex: selectedLegIndex,
                                cockpitRestoration: restoration, originalEventID: eventID)
    }

    mutating func installCommittedBoundary(_ transition: CommittedNavigationTransition,
                                           undo: PendingReachUndo, acknowledgedAt: Date) {
        guard flight?.id == undo.flight.id else { return }
        installPendingAmendment(transition)
        var offered = undo
        offered.window = ReachUndoWindow(availableAt: acknowledgedAt, duration: undo.window.duration)
        pendingReachUndo = offered.window.duration == .none ? nil : offered
    }

    mutating func installCommittedReachUndo(_ transition: CommittedNavigationTransition,
                                            undo: PendingReachUndo) -> CockpitRestoration? {
        guard flight?.id == undo.flight.id, transition.flight.id == undo.flight.id else { return nil }
        flight = transition.flight
        legStartChecklists = undo.legStartChecklists
        selectedLegIndex = undo.selectedLegIndex
        pendingReachUndo = nil
        clearAmendmentDraft()
        installCockpitContext(transition.cockpitContext)
        return undo.cockpitRestoration
    }

    mutating func installCommittedWaypointReach(
        _ committedFlight: Flight,
        originalEventID: UUID,
        cockpitRestoration: CockpitRestoration,
        at timestamp: Date,
        duration: UndoDuration = .fiveSeconds
    ) {
        guard let restorationFlight = flight else { return }
        let restorationChecklists = legStartChecklists
        let restorationLegIndex = selectedLegIndex
        let departingLegID = activeLegStartChecklist?.legID
        installCommittedFlight(committedFlight)
        if let departingLegID { hideLegStartChecklist(for: departingLegID) }
        selectedLegIndex = committedFlight.activeLegIndex
        if committedFlight.legState == .active { createPendingLegStartChecklistForActiveLeg() }
        pendingReachUndo = duration == .none ? nil : PendingReachUndo(
            kind: .destination(
                legNumber: restorationLegIndex + 1,
                isFinalLeg: restorationLegIndex == committedFlight.legIDs.count - 1
            ),
            window: ReachUndoWindow(availableAt: timestamp, duration: duration),
            flight: restorationFlight,
            legStartChecklists: restorationChecklists,
            selectedLegIndex: restorationLegIndex,
            cockpitRestoration: cockpitRestoration,
            originalEventID: originalEventID
        )
    }

    mutating func installCommittedIdentificationPointReach(
        _ committedFlight: Flight,
        originalEventID: UUID,
        key: IdentificationPointKey,
        mapPresentation: AviationMapPresentation,
        cockpitRestoration: CockpitRestoration,
        at timestamp: Date,
        duration: UndoDuration = .fiveSeconds
    ) throws {
        guard let restorationFlight = flight,
              let point = mapPresentation.identificationPoints.first(where: { $0.id == key }) else {
            throw Flight.TransitionError.invalidIdentificationPointOrder
        }
        let restorationChecklists = legStartChecklists
        let restorationLegIndex = selectedLegIndex
        installCommittedFlight(committedFlight)
        pendingReachUndo = duration == .none ? nil : PendingReachUndo(
            kind: .identificationPoint(point.name),
            window: ReachUndoWindow(availableAt: timestamp, duration: duration),
            flight: restorationFlight,
            legStartChecklists: restorationChecklists,
            selectedLegIndex: restorationLegIndex,
            cockpitRestoration: cockpitRestoration,
            originalEventID: originalEventID
        )
    }

    mutating func reachCurrentWaypoint(
        cockpitRestoration: CockpitRestoration,
        at timestamp: Date = .now,
        duration: UndoDuration = .fiveSeconds
    ) throws {
        guard let flightPlan, var nextFlight = flight else {
            throw Flight.TransitionError.legNotActive
        }
        let mapPresentation = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: nextFlight
        )
        let departingLegID = activeLegStartChecklist?.legID
        let restorationFlight = nextFlight
        let restorationChecklists = legStartChecklists
        let restorationLegIndex = selectedLegIndex
        try nextFlight.reachCurrentWaypoint(
            orderedActiveLegPointKeys: mapPresentation.identificationPoints.map(\.id),
            at: timestamp
        )
        flight = nextFlight
        if let departingLegID {
            hideLegStartChecklist(for: departingLegID)
        }
        if let activeLegIndex = flight?.activeLegIndex {
            selectedLegIndex = activeLegIndex
        }
        if flight?.legState == .active {
            createPendingLegStartChecklistForActiveLeg()
        }
        pendingReachUndo = duration == .none ? nil : PendingReachUndo(
            kind: .destination(
                legNumber: restorationLegIndex + 1,
                isFinalLeg: restorationLegIndex == nextFlight.legIDs.count - 1
            ),
            window: ReachUndoWindow(availableAt: timestamp, duration: duration),
            flight: restorationFlight,
            legStartChecklists: restorationChecklists,
            selectedLegIndex: restorationLegIndex,
            cockpitRestoration: cockpitRestoration
        )
    }

    mutating func reachCurrentWaypoint(at timestamp: Date = .now, duration: UndoDuration = .fiveSeconds) throws {
        try reachCurrentWaypoint(cockpitRestoration: .empty, at: timestamp, duration: duration)
    }

    mutating func identifyDestination(at timestamp: Date = .now) throws {
        guard var nextFlight = flight else { throw Flight.TransitionError.legNotActive }
        try nextFlight.identifyDestination(at: timestamp)
        flight = nextFlight
        hideActiveLegStartChecklistForPhase()
        pendingReachUndo = nil
    }

    mutating func reachIdentificationPoint(
        key: IdentificationPointKey,
        mapPresentation: AviationMapPresentation,
        cockpitRestoration: CockpitRestoration = .empty,
        at timestamp: Date = .now,
        duration: UndoDuration = .fiveSeconds
    ) throws {
        guard var nextFlight = flight else {
            throw Flight.TransitionError.legNotActive
        }
        let orderedPoints = mapPresentation.identificationPoints
        let restorationFlight = nextFlight
        let restorationChecklists = legStartChecklists
        let restorationLegIndex = selectedLegIndex
        try nextFlight.reachIdentificationPoint(
            key: key,
            orderedActiveLegPointKeys: orderedPoints.map(\.id),
            at: timestamp
        )
        guard let selectedIndex = orderedPoints.firstIndex(where: { $0.id == key }) else {
            throw Flight.TransitionError.invalidIdentificationPointOrder
        }
        let nextTarget = orderedPoints[(selectedIndex + 1)...]
            .first(where: { nextFlight.identificationPointState(for: $0.id) == .future })
            .map { point in
                AviationMapETATarget(
                    id: NavigationTimingTargetKey(
                        legID: point.id.legID,
                        kind: .identificationPoint,
                        targetID: point.id.identificationPointID
                    ),
                    name: point.name,
                    plannedElapsedSeconds: point.plannedElapsedSeconds,
                    committedETASeconds: point.committedETASeconds
                )
            } ?? mapPresentation.destinationTarget
        nextFlight.initializePilotETA(
            targetKey: nextTarget.id,
            plannedElapsedSeconds: nextTarget.plannedElapsedSeconds
        )
        flight = nextFlight
        let name = orderedPoints[selectedIndex].name
        pendingReachUndo = duration == .none ? nil : PendingReachUndo(
            kind: .identificationPoint(name),
            window: ReachUndoWindow(availableAt: timestamp, duration: duration),
            flight: restorationFlight,
            legStartChecklists: restorationChecklists,
            selectedLegIndex: restorationLegIndex,
            cockpitRestoration: cockpitRestoration
        )
    }

    func availableReachUndo(at now: Date) -> PendingReachUndo? {
        guard let pendingReachUndo, pendingReachUndo.window.contains(now) else { return nil }
        return pendingReachUndo
    }

    mutating func undoMostRecentReach(at now: Date = .now) -> CockpitRestoration? {
        guard let undo = availableReachUndo(at: now) else { return nil }
        flight = undo.flight
        legStartChecklists = undo.legStartChecklists
        selectedLegIndex = undo.selectedLegIndex
        pendingReachUndo = nil
        return undo.cockpitRestoration
    }

    mutating func openPilotETAEditor(target: AviationMapETATarget) {
        let elapsedSeconds = currentLegElapsedSeconds()
        flight?.initializePilotETA(
            targetKey: target.id,
            plannedElapsedSeconds: target.plannedElapsedSeconds,
            currentElapsedSeconds: elapsedSeconds
        )
#if DEBUG
        if let seconds = NavigationInputFixture.draftSeconds,
           flight?.pilotETAState(targetKey: target.id)?.committedSeconds == nil {
            // Seed a draft authored before the fixture clock advanced. The same
            // Flight validators still govern deliberate input and commit.
            flight?.cancelPilotETAEditing(targetKey: target.id)
            flight?.initializePilotETA(targetKey: target.id, plannedElapsedSeconds: seconds)
            if let draft = flight?.pilotETAState(targetKey: target.id)?.draftSeconds {
                flight?.adjustPilotETA(targetKey: target.id, by: seconds - draft)
            }
        }
#endif
    }

    mutating func adjustPilotETA(targetKey: NavigationTimingTargetKey, by deltaSeconds: Int) {
        let elapsedSeconds = currentLegElapsedSeconds()
        flight?.adjustPilotETA(
            targetKey: targetKey,
            by: deltaSeconds,
            currentElapsedSeconds: elapsedSeconds
        )
    }

    mutating func commitPilotETA(targetKey: NavigationTimingTargetKey) {
        let elapsedSeconds = currentLegElapsedSeconds()
        let previousSession = flight
        flight?.commitPilotETA(
            targetKey: targetKey,
            currentElapsedSeconds: elapsedSeconds
        )
        if flight != previousSession { pendingReachUndo = nil }
    }

    mutating func beginEditingPilotETA(targetKey: NavigationTimingTargetKey) {
        let elapsedSeconds = currentLegElapsedSeconds()
        flight?.beginEditingPilotETA(
            targetKey: targetKey,
            currentElapsedSeconds: elapsedSeconds
        )
    }

    mutating func cancelPilotETAEditing(targetKey: NavigationTimingTargetKey) {
        flight?.cancelPilotETAEditing(targetKey: targetKey)
    }

    mutating func showPilotETACheck(
        targetKey: NavigationTimingTargetKey,
        mapPresentation: AviationMapPresentation
    ) {
        guard var nextFlight = flight,
              let target = mapPresentation.timingTarget(for: targetKey),
              let observationKey = nextFlight.latestEligibleTimingObservation(
                before: targetKey,
                orderedPointKeys: mapPresentation.identificationPoints.map(\.id)
              ),
              let observation = mapPresentation.identificationPoints.first(where: { $0.id == observationKey }),
              let actual = nextFlight.actualLegElapsedDuration(atIdentificationPoint: observation.id),
              nextFlight.showPilotETACheck(
                targetKey: targetKey,
                observationKey: observation.id,
                plannedObservationElapsed: TimeInterval(observation.plannedElapsedSeconds),
                actualObservationElapsed: actual,
                plannedTargetElapsed: TimeInterval(target.plannedElapsedSeconds)
              ) else { return }
        flight = nextFlight
    }

    mutating func hidePilotETACheck(targetKey: NavigationTimingTargetKey) {
        flight?.hidePilotETACheck(targetKey: targetKey)
    }

    mutating func openPilotHeadingEditor(baselineDegrees: Int) {
        flight?.openPilotHeadingEditor(baselineDegrees: baselineDegrees)
    }

    mutating func adjustPilotHeading(by deltaDegrees: Int) {
        flight?.adjustPilotHeading(by: deltaDegrees)
    }

    mutating func selectPilotHeading(flightID: UUID, legID: UUID, degrees: Int) {
        guard let flight, flight.id == flightID, flight.legIDs.indices.contains(flight.activeLegIndex),
              flight.legIDs[flight.activeLegIndex] == legID,
              let heading = flight.pilotHeadingState(for: legID), heading.isEditing else { return }
        adjustPilotHeading(by: Flight.normalizedHeading(degrees) - heading.draftDegrees)
    }

    mutating func commitPilotHeading() {
        let previousSession = flight
        flight?.commitPilotHeading()
        if flight != previousSession { pendingReachUndo = nil }
    }

    mutating func cancelPilotHeadingEditing() {
        flight?.cancelPilotHeadingEditing()
    }

    mutating func prepareForSectionDeparture() {
        let etaTargetKeys = flight.map { Array($0.pilotETAStatesByTargetKey.keys) } ?? []
        for targetKey in etaTargetKeys {
            flight?.cancelPilotETAEditing(targetKey: targetKey)
            flight?.hidePilotETACheck(targetKey: targetKey)
        }
        flight?.cancelPilotHeadingEditing()
        collapseLegStartChecklist()
    }

    private func currentLegElapsedSeconds(at timestamp: Date = .now) -> Int {
#if DEBUG
        let timestamp = NavigationInputFixture.date(for: flight) ?? timestamp
#endif
        return flight?.elapsedTime(at: timestamp).map(IdentificationPointTimingCalculator.displaySeconds) ?? 0
    }

    mutating func cancelImport() {
        // Intentionally preserve the loaded plan, selected leg, and calculation mode.
    }

    mutating func collapseLegStartChecklist() {
        updateActiveChecklist { $0.presentationState = .collapsed }
    }

    mutating func reopenLegStartChecklist() {
        updateActiveChecklist {
            guard $0.phaseState == .available else { return }
            $0.presentationState = .expanded
        }
    }

    mutating func noteLegStartChecklist() {
        updateActiveChecklist {
            $0.reviewState = .noted
            $0.presentationState = .collapsed
        }
    }

    private mutating func hideActiveLegStartChecklistForPhase() {
        updateActiveChecklist { $0.phaseState = .hiddenForPhase }
    }

    private mutating func hideLegStartChecklist(for legID: UUID) {
        guard var checklist = legStartChecklists[legID] else { return }
        checklist.phaseState = .hiddenForPhase
        legStartChecklists[legID] = checklist
    }

    private mutating func createPendingLegStartChecklistForActiveLeg(selection: StartChecklistSelection = .tzeKivun) {
        guard let flight, flight.legState == .active else { return }
        let legID = flight.legIDs[flight.activeLegIndex]
        guard legStartChecklists[legID] == nil else { return }
        legStartChecklists[legID] = LegStartChecklistState(
            legID: legID,
            selection: selection,
            reviewState: .pending,
            presentationState: .expanded,
            phaseState: .available
        )
    }

    var recordingCockpitContext: RecordingCockpitContext? {
        guard let flight else { return nil }
        return RecordingCockpitContext(flightID: flight.id, checklists: legStartChecklists,
                                       areDriftLinesVisible: areDriftLinesVisible,
                                       navigationGeneration: navigationGeneration)
    }

    mutating func installCockpitContext(_ context: RecordingCockpitContext?) {
        guard let context, context.flightID == flight?.id else { return }
        legStartChecklists = context.checklists
        navigationGeneration = context.navigationGeneration
        areDriftLinesVisible = context.areDriftLinesVisible
    }

    mutating func installNavigationGeneration(_ context: RecordingCockpitContext?) {
        guard let context, context.flightID == flight?.id else { return }
        navigationGeneration = context.navigationGeneration
    }

    private mutating func updateActiveChecklist(
        _ update: (inout LegStartChecklistState) -> Void
    ) {
        guard let flight, flight.legState == .active else { return }
        let legID = flight.legIDs[flight.activeLegIndex]
        guard var checklist = legStartChecklists[legID], checklist.selection != .none else { return }
        update(&checklist)
        legStartChecklists[legID] = checklist
    }
}

struct FPLNavFileLoader: Sendable {
    func load(_ url: URL) throws -> FlightPlan {
        guard url.pathExtension.lowercased() == "fplnav" else {
            throw CockpitPlanError.malformedPlan("Select a file with the .fplnav extension.")
        }
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            return try FPLNavDecoder().decode(Data(contentsOf: url, options: .mappedIfSafe))
        } catch let error as CockpitPlanError {
            throw error
        } catch let error as FPLNavDecoderError {
            throw map(error)
        } catch {
            throw CockpitPlanError.fileAccess
        }
    }

    private func map(_ error: FPLNavDecoderError) -> CockpitPlanError {
        switch error {
        case .unsupportedFormatVersion(let version):
            .unsupportedVersion(version)
        case .invalidMetadata:
            .malformedPlan("The file doesn’t contain valid format metadata.")
        case .invalidV7Execution(let issue):
            .malformedPlan("\(issue.path): \(issue.reason).")
        case .invalidV5Document(let detail), .invalidV7Document(let detail),
             .invalidV9Document(let detail), .invalidV10Document(let detail):
            .malformedPlan(detail)
        case .mapping(let issue):
            .malformedPlan(String(describing: issue))
        }
    }
}


#if DEBUG
extension CockpitFeatureState {
    mutating func prepareAmendmentConfirmationFixture(
        includesAdvisoryValues: Bool = false,
        isFutureDeparture: Bool = false,
        rejoinFixture: String? = nil,
        workspaceFixture: Bool = false,
        partialWorkspaceFixture: Bool = false,
        overlapWorkspaceFixture: Bool = false,
        completedFirstLegFixture: Bool = false,
        overlapChoiceFixture: Bool = false,
        multipleOverlapFixture: Bool = false,
        overlapOccurrencesFixture: Bool = false
    ) {
        if completedFirstLegFixture, var fixtureFlight = flight, fixtureFlight.activeLegIndex == 0 {
            // Disposable visual fixture: exercise the real progression rules before preparing leg 2.
            guard let timestamp = fixtureFlight.legStartedAt else { return }
            guard (try? fixtureFlight.reachCurrentWaypoint(at: timestamp)) != nil else { return }
            if fixtureFlight.legState == .ready {
                guard (try? fixtureFlight.startLeg(at: timestamp)) != nil else { return }
            }
            flight = fixtureFlight
            selectedLegIndex = fixtureFlight.activeLegIndex
        }
        guard let route = routeForAmendment else { return }
        let availableIndex = completedFirstLegFixture ? (flight?.activeLegIndex ?? route.firstAvailable.legIndex)
            : route.firstAvailable.legIndex
        let operationalFixture = ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_OPERATIONAL_AMENDMENT"] == "1"
        let departureIndex = availableIndex + (isFutureDeparture || operationalFixture ? 1 : 0)
        guard route.legs.indices.contains(departureIndex + 1) else { return }
        let assistedFixture = ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_ASSISTED"] == "1"
        updateRouteAmendment(.open, mode: assistedFixture ? .assisted : .manual)
        updateRouteAmendment(.togglePlotting)
        let departure = route.anchor(at: departureIndex, fraction: operationalFixture ? 1 : workspaceFixture ? 0.46 : rejoinFixture == "partway" ? 0.25 : 0.5)
        let rejoin: RouteAmendmentAnchor = switch rejoinFixture {
        case "partway": route.anchor(at: departureIndex, fraction: 0.5)
        case "final": route.anchor(at: route.legs.count - 1, fraction: 1)
        default: route.anchor(at: departure.legIndex + 1, fraction: 1)
        }
        let position = route.coordinate(at: departure)
        let via = operationalFixture ? WGS84Coordinate(latitudeDegrees: position.latitudeDegrees + 0.005,
                                                       longitudeDegrees: position.longitudeDegrees + 0.04)
            : overlapWorkspaceFixture ? route.coordinate(at: route.anchor(at: departureIndex, fraction: 0.8))
            : WGS84Coordinate(latitudeDegrees: position.latitudeDegrees + 0.02,
                              longitudeDegrees: position.longitudeDegrees + 0.02)
        updateRouteAmendment(.chooseAnchor(departure))
        updateRouteAmendment(.plot(.init(position: via)))
        if multipleOverlapFixture {
            updateRouteAmendment(.plot(.init(position: route.coordinate(at: route.anchor(at: departureIndex, fraction: 0.5)))))
        }
        if overlapChoiceFixture, let legs = routeAmendmentDraft?.reviewLegs(on: route), !legs.isEmpty {
            let anchor = route.anchor(at: departureIndex, fraction: overlapOccurrencesFixture ? 0.5 : 0.63)
            let anchors = overlapOccurrencesFixture ? [anchor, route.anchor(at: departureIndex + 2, fraction: 0.5)] : [anchor]
            updateRouteAmendment(.plot(.init(position: route.coordinate(at: anchor), anchors: anchors,
                                             legHits: legs.map { .proposed($0.id) }, isRouteTap: true)))
        }
        if partialWorkspaceFixture {
            updateRouteAmendment(.togglePlotting)
            updateRouteAmendment(.pause)
            return
        }
        if workspaceFixture && !operationalFixture {
            updateRouteAmendment(.plot(.init(position: .init(
                latitudeDegrees: via.latitudeDegrees + 0.02, longitudeDegrees: via.longitudeDegrees - 0.01))))
        }
        updateRouteAmendment(.chooseRejoin)
        updateRouteAmendment(.chooseAnchor(rejoin))
        updateRouteAmendment(.confirmRejoin)
        updateRouteAmendment(.review)
        for (index, leg) in (routeAmendmentDraft?.reviewLegs(on: route) ?? []).enumerated() {
            if assistedFixture && !operationalFixture { continue }
            updateRouteAmendment(.editLeg(leg.id))
            let distinctSuccessor = includesAdvisoryValues && index == 1
            updateRouteAmendment(.editLegField(.heading, distinctSuccessor ? "024" : "087"))
            updateRouteAmendment(.editLegField(.minutes, distinctSuccessor ? "05" : "03"))
            updateRouteAmendment(.editLegField(.seconds, distinctSuccessor ? "40" : "20"))
            if includesAdvisoryValues, index == 0 {
                updateRouteAmendment(.editLegField(.altitude, "2500"))
                updateRouteAmendment(.editLegField(.frequency, "123.50"))
            }
            if workspaceFixture {
                let headings = ["087", "176", "024"]
                let minutes = ["03", "02", "04"]
                let seconds = ["20", "15", "10"]
                updateRouteAmendment(.editLegField(.heading, headings[index]))
                updateRouteAmendment(.editLegField(.minutes, minutes[index]))
                updateRouteAmendment(.editLegField(.seconds, seconds[index]))
                if ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_CORRECTION_CUES"] == "1" {
                    updateRouteAmendment(.editLegField(.altitude, "\(2500 + index * 100)"))
                    updateRouteAmendment(.editLegField(.frequency, "123.50"))
                    updateRouteAmendment(.editLegField(.visualReference, "Correction cue \(index + 1)"))
                }
            }
            if operationalFixture {
                updateRouteAmendment(.editLegField(.heading, index == 0 ? "087" : "104"))
                updateRouteAmendment(.editLegField(.duration, index == 0 ? "03:20" : "04:10"))
                updateRouteAmendment(.editLegField(.altitude, "2500"))
                updateRouteAmendment(.editLegField(.frequency, "123.50"))
                updateRouteAmendment(.editLegField(.visualReference, "Bridge then junction · accepted reference"))
            }
            updateRouteAmendment(.saveLegValues)
        }
        let legacyDuration = ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_LEGACY_DURATION"] == "1"
        let legacyCues = ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_AMENDMENT_WORKSPACE"] == "A-progress-cues"
        if legacyDuration || legacyCues,
           let flight, let draft = routeAmendmentDraft,
           let pending = try? PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route),
           let data = try? JSONEncoder().encode(pending),
           var archived = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
           var legs = archived["replacementLegs"] as? [[String: Any]], !legs.isEmpty {
            // Model a previously accepted archive, rather than bypassing new-edit
            // validation. Restore it through the existing complete-value adapter.
            if legacyDuration { legs[0]["durationSeconds"] = 5400 }
            if legacyCues {
                legs[0]["altitudeFeet"] = 2550
                legs[0]["frequencyMHz"] = 122.123456789
            }
            archived["replacementLegs"] = legs
            if let archive = try? JSONSerialization.data(withJSONObject: archived),
               let legacy = try? JSONDecoder().decode(PendingRouteAmendment.self, from: archive) {
                routeAmendmentDraft = RouteAmendmentDraft(replacing: legacy, on: route)
            }
        }
        updateRouteAmendment(.pause)
        updateRouteAmendment(.resume)
    }
}
#endif
