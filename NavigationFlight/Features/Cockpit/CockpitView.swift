import SwiftUI

private struct ProgressionNoticeBanner: View {
    let notice: CockpitProgressionNotice
    let expiresAt: Date?
    let now: Date
    let onUndo: () -> Void

    private var remainingSeconds: Int {
        max(0, Int(ceil(expiresAt?.timeIntervalSince(now) ?? 0)))
    }

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color(notice.isRejection ? .systemRed : .systemGreen))
                .frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 3) {
                Text(notice.title)
                    .font(.headline)
                    .accessibilityIdentifier("progression-notice-title")
                Text(notice.detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("progression-notice-detail")
            }
            Spacer(minLength: 12)
            if notice.supportsUndo {
                Button("Undo · 00:\(remainingSeconds, format: .number.precision(.integerLength(2)))", action: onUndo)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                    .accessibilityLabel("Undo reach report")
                    .accessibilityValue("\(remainingSeconds) seconds remaining")
                    .accessibilityIdentifier("undo-reach")
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 76)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.16), radius: 8, y: 5)
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
private extension CockpitPresentationData {
    static func cockpitPreview(heading: Double?, populated: Bool, hebrew: Bool = false) -> CockpitPresentationData {
        CockpitPresentationData(
            planTitle: "Preview training plan",
            legPosition: "Leg 2 of 5",
            origin: hebrew ? "חדרה" : "Long Departure Reporting Point",
            destination: hebrew ? "עירון" : "Long Arrival Reporting Point",
            originNormalizedX: 0.18,
            originNormalizedY: 0.69,
            destinationNormalizedX: 0.79,
            destinationNormalizedY: 0.30,
            originCrossingAltitudeFeet: 1_500,
            destinationCrossingAltitudeFeet: 2_000,
            magneticCourseDegrees: 68,
            magneticHeadingDegrees: heading,
            distanceNauticalMiles: 7.2,
            groundSpeedKnots: 98,
            legDurationSeconds: 263,
            cumulativeDurationSeconds: 742,
            initialAltitudeFeetMsl: 1_800,
            mode: heading == nil ? .noWind : .wind,
            supportsWindMode: true,
            references: populated ? [
                .init(id: UUID(), endpointName: hebrew ? "עירון" : "Long Arrival Reporting Point", station: "HDF", frequencyMHz: 113.5, magneticRadialFromDegrees: 245, slantRangeNauticalMiles: 18.6, source: .automatic)
            ] : [],
            frequencies: populated ? [
                .departure: [.init(id: "preview-frequency", phase: .departure, role: "Pilot override", service: "Very Long Preview Tower Service", frequencyMHz: 118.4, source: .user)]
            ] : [:],
            displayFrequencies: populated ? [
                .init(id: "preview-frequency", phases: [.departure], service: "Very Long Preview Tower Service", serviceType: "Pilot override", frequencyMHz: 118.4, source: .user)
            ] : [],
            frequencyPlan: populated ? CockpitPresentationAdapter().makeFrequencyPlan(
                frequencies: [
                    .departure: [.init(id: "preview-frequency", phase: .departure, role: "Tower", service: "Very Long Preview Tower Service", frequencyMHz: 118.4, source: .user)]
                ],
                references: []
            ) : CockpitFrequencyPlan(entries: []),
            routeEvents: populated ? [
                .init(id: UUID(), entityIDs: [UUID()], kinds: [.altitudeChange], normalizedX: 0.40, normalizedY: 0.57, position: .init(latitudeDegrees: 32.2, longitudeDegrees: 34.6), timeFromLegStartSeconds: 132, title: "Altitude change", detail: "After passing anchor: 2,500 ft MSL"),
                .init(id: UUID(), entityIDs: [UUID()], kinds: [.radioFrequencyChange], normalizedX: 0.61, normalizedY: 0.44, position: .init(latitudeDegrees: 32.25, longitudeDegrees: 34.65), timeFromLegStartSeconds: 190, title: "Frequency change", detail: "Very Long Preview Control Service · 120.600 MHz")
            ] : []
        )
    }
}

private extension Flight {
    static let preview = Flight(
        flightPlanID: UUID(),
        legIDs: [UUID(), UUID()],
        activeLegIndex: 1,
        executionMode: .wind
    )
}

private extension AviationMapPresentation {
    static let preview: AviationMapPresentation = {
        let from = AviationMapCoordinate(latitude: 32.45, longitude: 34.90)
        let to = AviationMapCoordinate(latitude: 32.60, longitude: 35.03)
        let fromID = UUID()
        let toID = UUID()
        let legID = UUID()
        return AviationMapPresentation(
            waypoints: [
                .init(id: fromID, name: "Departure", coordinate: from, role: .from),
                .init(id: toID, name: "Destination", coordinate: to, role: .to)
            ],
            legs: [.init(id: legID, index: 0, from: from, to: to)],
            activeLegIndex: 0,
            nextLegPreview: nil,
            endpointReferences: [],
            plannedDurationSeconds: 382,
            minuteMarkers: AviationMapSymbology.minuteMarkers(
                from: from,
                to: to,
                plannedDurationSeconds: 382
            ),
            identificationPoints: [],
            destinationTarget: .init(
                id: NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: toID),
                name: "Destination",
                plannedElapsedSeconds: 382,
                committedETASeconds: nil
            ),
            driftReferenceArms: AviationMapGeometry.driftReferenceArms(from: from, to: to, angleDegrees: 10)
        )
    }()
}

#Preview("11-inch iPad Portrait · Wind", traits: .fixedLayout(width: 834, height: 1210)) {
    CockpitView(data: .cockpitPreview(heading: 74, populated: true), mapPresentation: .preview, nextLegPreparation: nil, previousLegSummary: nil, legStartChecklist: nil, checklistState: nil, flight: .preview, areDriftLinesVisible: true, onStartLeg: {}, onIdentifyDestination: {}, onWaypointReached: { _ in }, onIdentificationPointReached: { _, _, _ in }, onOpenPilotETA: { _ in }, onAdjustPilotETA: { _, _ in }, onCommitPilotETA: { _ in }, onCancelPilotETA: { _ in }, onEditPilotETA: { _ in }, onShowPilotETACheck: { _ in }, onHidePilotETACheck: { _ in }, onCollapseChecklist: {}, onReopenChecklist: {}, onNoteChecklist: {}, onToggleDriftLines: {}, onShowPlanInspection: {})
}

#Preview("11-inch iPad Portrait · No Wind · Hebrew", traits: .fixedLayout(width: 834, height: 1210)) {
    CockpitView(data: .cockpitPreview(heading: nil, populated: true, hebrew: true), mapPresentation: .preview, nextLegPreparation: nil, previousLegSummary: nil, legStartChecklist: nil, checklistState: nil, flight: .preview, areDriftLinesVisible: true, onStartLeg: {}, onIdentifyDestination: {}, onWaypointReached: { _ in }, onIdentificationPointReached: { _, _, _ in }, onOpenPilotETA: { _ in }, onAdjustPilotETA: { _, _ in }, onCommitPilotETA: { _ in }, onCancelPilotETA: { _ in }, onEditPilotETA: { _ in }, onShowPilotETACheck: { _ in }, onHidePilotETACheck: { _ in }, onCollapseChecklist: {}, onReopenChecklist: {}, onNoteChecklist: {}, onToggleDriftLines: {}, onShowPlanInspection: {})
}

#Preview("11-inch iPad Landscape · Missing Optional Data", traits: .fixedLayout(width: 1210, height: 834)) {
    CockpitView(data: .cockpitPreview(heading: nil, populated: false), mapPresentation: .preview, nextLegPreparation: nil, previousLegSummary: nil, legStartChecklist: nil, checklistState: nil, flight: .preview, areDriftLinesVisible: true, onStartLeg: {}, onIdentifyDestination: {}, onWaypointReached: { _ in }, onIdentificationPointReached: { _, _, _ in }, onOpenPilotETA: { _ in }, onAdjustPilotETA: { _, _ in }, onCommitPilotETA: { _ in }, onCancelPilotETA: { _ in }, onEditPilotETA: { _ in }, onShowPilotETACheck: { _ in }, onHidePilotETACheck: { _ in }, onCollapseChecklist: {}, onReopenChecklist: {}, onNoteChecklist: {}, onToggleDriftLines: {}, onShowPlanInspection: {})
}

#Preview("11-inch iPad Landscape · Dark", traits: .fixedLayout(width: 1210, height: 834)) {
    CockpitView(data: .cockpitPreview(heading: 74, populated: true), mapPresentation: .preview, nextLegPreparation: nil, previousLegSummary: nil, legStartChecklist: nil, checklistState: nil, flight: .preview, areDriftLinesVisible: true, onStartLeg: {}, onIdentifyDestination: {}, onWaypointReached: { _ in }, onIdentificationPointReached: { _, _, _ in }, onOpenPilotETA: { _ in }, onAdjustPilotETA: { _, _ in }, onCommitPilotETA: { _ in }, onCancelPilotETA: { _ in }, onEditPilotETA: { _ in }, onShowPilotETACheck: { _ in }, onHidePilotETACheck: { _ in }, onCollapseChecklist: {}, onReopenChecklist: {}, onNoteChecklist: {}, onToggleDriftLines: {}, onShowPlanInspection: {})
        .preferredColorScheme(.dark)
}
#endif

enum SelectedMapCallout: Equatable, Sendable {
    case identificationPoint(IdentificationPointKey)
    case timingTarget(NavigationTimingTargetKey)
}

struct CockpitRestoration: Equatable, Sendable {
    let camera: AviationMapCameraState?
    let isCameraUserControlled: Bool
    let selectedCallout: SelectedMapCallout?
    let focusRequest: AviationMapFocusRequest
    var positionCheckCameraSessionID: UUID? = nil
}

extension CockpitRestoration {
    static let empty = CockpitRestoration(
        camera: nil,
        isCameraUserControlled: false,
        selectedCallout: nil,
        focusRequest: AviationMapFocusRequest(mode: .leg)
    )
}

struct CockpitView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    private let visualStyle = AviationMapVisualStyle.default
    let data: CockpitPresentationData
    let mapPresentation: AviationMapPresentation
    let nextLegPreparation: NextLegPreparation?
    let previousLegSummary: PreviousLegSummary?
    let legStartChecklist: LegStartChecklistPresentation?
    let checklistState: CockpitFeatureState.LegStartChecklistState?
    let flight: Flight
    let areDriftLinesVisible: Bool
    var destinationReporting: DestinationReportingMode = .identifyThenReached
    var isSectionSelected = true
    var chartCatalog: ChartCatalog?
    var chartResources: ChartResources = .bundled
    var navigationMaps: NavigationMapLibrary?
    var onOpenDownloads: (() -> Void)?
    var operationalContext: OperationalContext?
    var operationalCues: CockpitOperationalCueState? = nil
    var emphasizedCueEvents: Set<CockpitOperationalCueState.DueEvent> = []
    var pendingReachUndo: CockpitFeatureState.PendingReachUndo? = nil
    var retriedUndoRestoration: CockpitRestoration? = nil
    var progressionNotice: CockpitProgressionNotice? = nil
    var positionCheck: PositionCheckPresentation? = nil
    var recordingStatus: RecordingStatusPresentation? = nil
    var recordingPhase: FlightPhasePresentation? = nil
    var offersDetectedCompletion = false
    var isFlightEnded = false
    var onDetectedCompletion: () -> Void = {}
    var onRetryCompletion: (() -> Void)? = nil
    var isRecordingCommitInFlight = false
    var isNavigationCompletionCommitted = false
    var positionCheckMapRestoration: PositionCheckMapRestorationCommand? = nil
    var onPositionCheckMapRestored: (UUID) -> Void = { _ in }
    var routeForAmendment: RouteAmendmentRoute?
    var routeAmendmentDraft: RouteAmendmentDraft?
    var isAmendmentWorkspaceVisible = false
    var isAmendmentPlotting = false
    @State private var isAmendmentPointPickerPresented = false
    var amendmentDisplayDate: Date?
    var editorClockDate: Date?
    var isReplacingPendingAmendment = false
    var pendingAmendmentManagement: PendingAmendmentManagement?
    var pendingManagementSave: CockpitFeatureState.PendingAmendmentManagementSave?
    var onManagePendingAmendment: (PendingAmendmentManagement.Intent) -> Void = { _ in }
    var amendmentSaveStatus: CockpitFeatureState.RouteAmendmentSave.Status?
    var draftPersistenceStatus: AmendmentDraftPersistence.Status?
    var onRetryDraftSave: () -> Void = {}
    var onRetryDraftDiscard: () -> Void = {}
    var onConfirmAmendment: () -> Void = {}
    var onStartAmendmentNow: () -> Void = {}
    var canStartAmendmentNow = false
    var canConfirmAmendmentForLater = false
    var activatedAmendmentSourceRoute: RouteAmendmentRoute?
    var onKeepEditingAmendment: () -> Void = {}
    @FocusState private var amendmentField: RouteAmendmentLegEntry.Field?
    @State private var nativeAmendmentField: RouteAmendmentLegEntry.Field?
    private var isEditingAmendmentField: Bool { amendmentField != nil || nativeAmendmentField != nil }
    @State private var restingLayoutSize: CGSize?
    @State private var amendmentMapWidth: CGFloat = 0
    var onRouteAmendment: (RouteAmendmentDraft.Intent) -> Void = { _ in }
    var onPositionCheckAction: (PositionCheckControlAction, CockpitRestoration) async -> Bool = { _, _ in false }
    var onEndRecording: () -> Void = {}
    var onRecordingDisclosure: () -> Void = {}
    var onPresentationActivityChanged: (Bool) -> Void = { _ in }
    var offersFlightSummary = false
    var offersContinuation = false
    var onContinueFlight: () -> Void = {}
    var onViewFlightSummary: () -> Void = {}
    var onNavigationComplete: () -> Void = {}
    let onStartLeg: () -> Void
    let onIdentifyDestination: () -> Void
    let onWaypointReached: (CockpitRestoration) -> Void
    let onIdentificationPointReached: (IdentificationPointKey, AviationMapPresentation, CockpitRestoration) throws -> Void
    var onUndoReach: (Date) async -> CockpitRestoration? = { _ in nil }
    let onOpenPilotETA: (AviationMapETATarget) -> Void
    let onAdjustPilotETA: (NavigationTimingTargetKey, Int) -> Void
    let onCommitPilotETA: (NavigationTimingTargetKey) -> Void
    let onCancelPilotETA: (NavigationTimingTargetKey) -> Void
    let onEditPilotETA: (NavigationTimingTargetKey) -> Void
    let onShowPilotETACheck: (NavigationTimingTargetKey) -> Void
    let onHidePilotETACheck: (NavigationTimingTargetKey) -> Void
    var onOpenPilotHeading: (Int) -> Void = { _ in }
    var onSelectPilotHeading: (UUID, UUID, Int) -> Void = { _, _, _ in }
    var onCommitPilotHeading: () -> Void = {}
    var onCancelPilotHeading: () -> Void = {}
    let onCollapseChecklist: () -> Void
    let onReopenChecklist: () -> Void
    let onNoteChecklist: () -> Void
    var onChecklistDismissed: () -> Void = {}
    let onToggleDriftLines: () -> Void
    let onShowPlanInspection: () -> Void
    @State private var mapFocusRequest = AviationMapFocusRequest(mode: .leg)
    @State private var preservedMapCamera: AviationMapCameraState?
    @State private var isMapCameraUserControlled = false
    @State private var timingTargetCalloutOffsets: [NavigationTimingTargetKey: AviationMapCalloutOffset] = [:]
    @State private var selectedMapCallout: SelectedMapCallout?
    @State private var identificationPointCalloutOffsets: [IdentificationPointKey: AviationMapCalloutOffset] = [:]
    @State private var vorDMECalloutOffsets: [UUID: AviationMapCalloutOffset] = [:]
    @State private var identificationPointReportError: Flight.TransitionError?
    @State private var showsHeadingCommitConfirmation = false
    @State private var isRestoringReach = false
    @State private var mapIdentity = UUID()
    @State private var showsCompactFrequencies = false
    @State private var isRecordingStatusPresented = false
    @State private var isCompactMapChromeVisible = true
    @State private var isCompactChecklistPresented = false
    @State private var compactMapChromeVisibilityID = 0
    @State private var positionCheckRestoration: CockpitRestoration?
    @State private var positionCheckCameraSession = PositionCheckMapCameraSession()
    @State private var preparedPositionCheckRestoration: PositionCheckMapRestorationCommand?
    @State private var mapRendererObservationForUITests = ""
    @State private var positionCheckCalloutOffsets: (
        timing: [NavigationTimingTargetKey: AviationMapCalloutOffset],
        identification: [IdentificationPointKey: AviationMapCalloutOffset],
        vor: [UUID: AviationMapCalloutOffset]
    )?
    @State private var cockpitPresentationState = CockpitPresentationState()
    @State private var compactMapDetent: PresentationDetent = .large
    @State private var amendmentCenterRequest: UUID?
    @State private var amendmentLegendHeight: CGFloat = 0
    @State private var amendmentDiscardConfirmation = false
    @State private var isDisarmDiscardConfirmationPresented = false
    @State private var isPendingAmendmentMenuPresented = false
    @State private var isPendingDraftRecoveryErrorPresented = false
    @State private var pendingAmendmentConfirmation: PendingAmendmentManagement.Confirmation?
    @AccessibilityFocusState(for: .voiceOver) private var pendingAmendmentPencilFocused: Bool

    private var pendingAmendmentDialogContent: PendingAmendmentDialog.Content? {
        if let pendingManagementSave { return .save(pendingManagementSave.status) }
        return pendingAmendmentConfirmation.map(PendingAmendmentDialog.Content.confirm)
    }
    @State private var mapHeaderHeight: CGFloat = 0
    @State private var positionCheckMapExclusions: [CGRect] = []
    @State private var positionCheckControlBounds: CGRect = .zero
    @State private var mapStyleReloadStatusForUITests = "Not reloaded"
#if DEBUG
    @State private var rasterProof = MapRasterProof.launchFixture()
#endif

    private var amendmentMapPresentation: RouteAmendmentMapOverlay.Presentation? {
        guard isAmendmentWorkspaceVisible, let routeForAmendment, let routeAmendmentDraft else { return nil }
        return .init(draft: routeAmendmentDraft, route: routeForAmendment, isPlotting: isAmendmentPlotting,
                     showsDrift: areDriftLinesVisible)
    }

    private var pendingAmendmentMapPresentation: RouteAmendmentMapOverlay.Pending? {
        guard amendmentMapPresentation == nil,
              let amendment = flight.pendingRouteAmendment ?? flight.activatedRouteAmendment?.amendment,
              let route = flight.pendingRouteAmendment == nil ? activatedAmendmentSourceRoute : routeForAmendment else { return nil }
        return .init(
            amendment: amendment,
            route: route,
            activePartwayDeparture: flight.legState == .active ? flight.activePartwayDeparture?.departureStop : nil,
            departureHeaderInset: mapHeaderHeight,
            isActivated: flight.activatedRouteAmendment != nil,
            activeReplacementLegID: flight.amendmentLeg?.id,
            activeLeg: mapPresentation.activeLeg
        )
    }

    private var isEditingRouteAmendment: Bool { amendmentMapPresentation != nil }

    private var hasPilotPresentation: Bool {
        cockpitPresentationState.activeDisclosure != nil || cockpitPresentationState.chartTransition != nil
            || isRecordingStatusPresented || showsCompactFrequencies || isCompactChecklistPresented
            || checklistState?.presentationState == .expanded || activeHeadingState?.isEditing == true
            || isEditingRouteAmendment || selectedMapCallout != nil
    }

    private var amendmentFocusAnchor: RouteAmendmentAnchor? {
        if case .confirmRejoin(let anchor) = routeAmendmentDraft?.step { return anchor }
        return routeAmendmentDraft?.rejoin
    }

    private var replacementReviewFocus: ReplacementReviewMapFocus? {
        guard isReplacingPendingAmendment, let presentation = amendmentMapPresentation,
              presentation.draft.step == .review, presentation.draft.legPanel == nil,
              let departure = presentation.draft.departure, let rejoin = presentation.draft.rejoin,
              amendmentLegendHeight > 0 else { return nil }
        let route = presentation.route
        let stops = [route.coordinate(at: departure)] + presentation.draft.points.map(\.position)
            + [route.coordinate(at: rejoin)]
        let legendAtBottom = dynamicTypeSize.isAccessibilitySize
        let legendTop = horizontalSizeClass == .compact ? 76.0 : 84.0
        return .init(
            coordinates: stops.map { .init(latitude: $0.latitudeDegrees, longitude: $0.longitudeDegrees) },
            topPadding: legendAtBottom ? 100 : legendTop + amendmentLegendHeight + 16,
            bottomPadding: legendAtBottom ? amendmentLegendHeight + 24 : 42
        )
    }

    var body: some View {
        operationalContent
            .overlay {
                if let content = pendingAmendmentDialogContent {
                    ModalDismissBackdrop(isDimmed: true) {
                        if content.canDismiss { dismissPendingAmendmentDialog() }
                    }
                    PendingAmendmentDialog(content: content, onDismiss: dismissPendingAmendmentDialog) {
                        if let confirmation = pendingAmendmentConfirmation {
                            pendingAmendmentConfirmation = nil
                            onManagePendingAmendment(.confirm(confirmation, cockpitRestoration))
                        } else {
                            onManagePendingAmendment(.retry)
                        }
                    }
                }
            }
            .environment(\.positionCheckControlBounds, positionCheckControlBounds)
            .onPreferenceChange(PositionCheckControlBounds.self) { positionCheckControlBounds = $0 }
    }

    private var operationalContent: some View {
        cockpitContent
        .accessibilityHidden(pendingAmendmentDialogContent != nil)
        .background(Color(.systemBackground))
        .alert("Discard amendment?", isPresented: $amendmentDiscardConfirmation) {
            Button("Keep draft", role: .cancel) {}
            Button("Discard", role: .destructive) { onRouteAmendment(.discard) }
        } message: {
            Text("Remove the prepared route and its saved entries?")
        }
        .onChange(of: retriedUndoRestoration) { _, restoration in
            if let restoration { applyReachRestoration(restoration) }
        }
        .onChange(of: isEditingRouteAmendment) { _, editing in
            guard editing else { return }
            dismissMapCallout()
            dismissTransientPresentations()
            onCancelPilotHeading()
        }
        .onChange(of: replacementReviewFocus, initial: true) { _, focus in
            // Visibility and editor transitions can restore this value from nil. They
            // are not explicit camera commands and must respect a manual pan/zoom.
            guard let focus, !isMapCameraUserControlled else { return }
            focusMap(.replacementReview(focus))
        }
        .onChange(of: amendmentFocusAnchor) { _, rejoin in
            guard routeAmendmentDraft?.isAcceptedInspection != true,
                  !(isReplacingPendingAmendment && routeAmendmentDraft?.step == .review),
                  let rejoin, let amendmentMapPresentation,
                  let departure = amendmentMapPresentation.draft.departure else { return }
            let route = amendmentMapPresentation.route
            let stops = [route.coordinate(at: departure)] + amendmentMapPresentation.draft.points.map(\.position)
                + [route.coordinate(at: rejoin)]
            focusMap(.amendment(stops.map {
                AviationMapCoordinate(latitude: $0.latitudeDegrees, longitude: $0.longitudeDegrees)
            }))
        }
        .onChange(of: isSectionSelected) { _, selected in
            if !selected {
                dismissTransientPresentations()
                isPendingAmendmentMenuPresented = false
                pendingAmendmentConfirmation = nil
            }
        }
        .onChange(of: isPendingAmendmentMenuPresented) { _, shown in
            if !shown && pendingAmendmentDialogContent == nil { pendingAmendmentPencilFocused = true }
        }
        .onChange(of: pendingAmendmentDialogContent != nil) { _, shown in
            if !shown { pendingAmendmentPencilFocused = true }
        }
        .overlay {
            ZStack {
                if let headingState = activeHeadingState, headingState.isEditing {
                    ModalDismissBackdrop(onDismiss: onCancelPilotHeading)
                    headingEditor(state: headingState)
                }
                if cockpitPresentationState.isFrequencyPlanPresented {
                    ModalDismissBackdrop(isDimmed: true) {
                        cockpitPresentationState.setFrequencyPlanPresented(false)
                    }
                    frequencyPlanPanel
                        .frame(maxWidth: horizontalSizeClass == .compact ? .infinity : 380)
                        .frame(maxHeight: 760)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: .black.opacity(0.18), radius: 12, y: 8)
                        .padding(horizontalSizeClass == .compact ? 16 : 18)
                        .frame(
                            maxWidth: .infinity,
                            maxHeight: .infinity,
                            alignment: horizontalSizeClass == .compact ? .center : .topTrailing
                        )
                        .accessibilityElement(children: .contain)
                        .accessibilityAddTraits(.isModal)
                        .accessibilitySortPriority(1)
                }
                if horizontalSizeClass != .compact,
                   cockpitPresentationState.isPreviousLegPresented,
                   let previousLegSummary {
                    ModalDismissBackdrop {
                        cockpitPresentationState.setPreviousLegPresented(false)
                    }
                    PreviousLegSummaryCard(summary: previousLegSummary) {
                        cockpitPresentationState.setPreviousLegPresented(false)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(18)
                }
                if horizontalSizeClass != .compact,
                   cockpitPresentationState.isNextLegPresented,
                   let nextLegPreparation {
                    ModalDismissBackdrop {
                        cockpitPresentationState.setNextLegPresented(false)
                    }
                    NextLegPreparationCard(
                        preparation: nextLegPreparation,
                        onShowOnMap: showNextLegOnMap,
                        onCollapse: { cockpitPresentationState.setNextLegPresented(false) }
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(18)
                }
                if !isEditingRouteAmendment, horizontalSizeClass != .compact,
                   checklistState?.presentationState == .expanded {
                    LegStartChecklistOverlay(
                        checklist: legStartChecklist,
                        state: checklistState,
                        legStartedAt: flight.legStartedAt,
                        isCompact: false,
                        onCollapse: onCollapseChecklist,
                        onReopen: onReopenChecklist,
                        onNoted: onNoteChecklist
                    )
                }
                if showsHeadingCommitConfirmation,
                   let committed = activeHeadingState?.committedDegrees {
                    VStack {
                        Spacer()
                        Label("Revised Heading \(Self.heading(committed)) is now operational", systemImage: "checkmark")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(.systemGreen))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 14)
                            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 14))
                            .shadow(color: .black.opacity(0.16), radius: 8, y: 3)
                            .padding(.bottom, 24)
                            .accessibilityIdentifier("heading-commit-confirmation")
                    }
                }
            }
        }
        .onChange(of: hasPilotPresentation, initial: true) { _, active in
            onPresentationActivityChanged(active)
        }
        .sheet(isPresented: compactNavigationMapBinding) {
            if let navigationMaps {
                navigationMapChooser(navigationMaps, compact: true)
                    .presentationDetents([.height(navigationMapSheetHeight(navigationMaps)), .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(Color(.systemBackground))
            }
        }
        .sheet(isPresented: compactMapToolsBinding, onDismiss: {
            cockpitPresentationState.mapSheetDidDismiss()
        }) {
            mapDisclosurePanel
                .presentationDetents([.fraction(0.84), .large], selection: $compactMapDetent)
                .presentationDragIndicator(.visible)
        }
        .onChange(of: isCompactChartsPresented) { _, presented in
            if presented {
                compactMapDetent = dynamicTypeSize.isAccessibilitySize ? .large : .fraction(0.84)
            }
        }
        .fullScreenCover(item: chartViewerBinding, onDismiss: {
            cockpitPresentationState.chartViewerDidDismiss()
        }) { row in
            if let chartCatalog {
                ChartViewer(
                    selection: row.selection,
                    catalog: chartCatalog,
                    resources: chartResources,
                    cockpitContext: row.context,
                    onClose: { cockpitPresentationState.dismissChartViewer(returnToCharts: false) },
                    onBack: { cockpitPresentationState.dismissChartViewer(returnToCharts: true) }
                )
            }
        }
        .onChange(of: flight.id) { _, _ in
            cockpitPresentationState.closeCharts()
            cockpitPresentationState.setNavigationMapPresented(false)
        }
        .sheet(isPresented: compactChecklistBinding, onDismiss: onChecklistDismissed) {
            if let legStartChecklist,
               let legStartedAt = flight.legStartedAt {
                CompactLegStartChecklistSheet(
                    checklist: legStartChecklist,
                    legStartedAt: legStartedAt,
                    onCollapse: onCollapseChecklist,
                    onNoted: onNoteChecklist
                )
                .presentationDetents([.fraction(0.84), .large])
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: compactPreviousLegBinding) {
            if let previousLegSummary {
                PreviousLegSummaryCard(summary: previousLegSummary) {
                    cockpitPresentationState.setPreviousLegPresented(false)
                }
                .padding()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: compactNextLegBinding) {
            if let nextLegPreparation {
                NextLegPreparationCard(
                    preparation: nextLegPreparation,
                    onShowOnMap: showNextLegOnMap,
                    onCollapse: { cockpitPresentationState.setNextLegPresented(false) }
                )
                .padding()
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
        }
        .onChange(of: flight.activeLegID) { _, _ in
            if isRestoringReach {
                isRestoringReach = false
                return
            }
            cockpitPresentationState.activeLegDidChange()
            selectedMapCallout = nil
            showsHeadingCommitConfirmation = false
            showsCompactFrequencies = false
        }
        .onChange(of: flight.pendingRouteAmendment?.id, initial: true) { _, pendingID in
            guard pendingID != nil, let pendingAmendmentMapPresentation,
                  flight.activePartwayDeparture != nil, let active = mapPresentation.activeLeg else { return }
            let stops = pendingAmendmentMapPresentation.amendment.replacementLegs.map {
                AviationMapCoordinate(latitude: $0.to.latitude, longitude: $0.to.longitude)
            }
            focusMap(.amendment([active.from, active.to] + stops))
        }
        .onChange(of: mapPresentation.destinationTarget.id) { old, new in
            if old.legID == new.legID && old.targetID != new.targetID {
                selectedMapCallout = nil
            }
        }
        .onChange(of: flight.legState) { _, newValue in
            guard horizontalSizeClass == .compact else { return }
            isCompactMapChromeVisible = newValue != .active
            compactMapChromeVisibilityID += 1
        }
        .onChange(of: checklistState, initial: true) { _, newValue in
            syncCompactChecklistPresentation(with: newValue)
            if horizontalSizeClass != .compact, newValue?.presentationState != .expanded {
                onChecklistDismissed()
            }
        }
        .task(id: compactMapChromeVisibilityID) {
            guard horizontalSizeClass == .compact,
                  flight.legState == .active,
                  isCompactMapChromeVisible else { return }
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            isCompactMapChromeVisible = false
        }
        .task(id: cockpitPresentationState.quickFocusHideDeadline) {
            guard let deadline = cockpitPresentationState.quickFocusHideDeadline else { return }
            let remaining = deadline.timeIntervalSinceNow
            if remaining > 0 {
                try? await Task.sleep(for: .seconds(remaining))
            }
            guard !Task.isCancelled else { return }
            cockpitPresentationState.hideQuickFocusControlsIfExpired(at: .now)
        }
        .task(id: showsHeadingCommitConfirmation) {
            guard showsHeadingCommitConfirmation else { return }
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            withAnimation {
                showsHeadingCommitConfirmation = false
            }
        }
        .onChange(of: previousLegSummary?.legIndex) { _, _ in
            cockpitPresentationState.setPreviousLegPresented(false)
        }
        .onChange(of: cockpitPresentationState.mapFocusRequest) { _, request in
            if let request {
                positionCheckCameraSession.manualCameraInput()
                mapFocusRequest = request
            }
        }
        .onChange(of: positionCheckMapRestoration, initial: true) { _, command in
            guard let command else {
                preparedPositionCheckRestoration = nil
                return
            }
            let restoration = command.restoration
            preservedMapCamera = restoration.camera
            isMapCameraUserControlled = restoration.isCameraUserControlled
            selectedMapCallout = restoration.selectedCallout
            mapFocusRequest = restoration.focusRequest
            if let offsets = positionCheckCalloutOffsets {
                timingTargetCalloutOffsets = offsets.timing
                identificationPointCalloutOffsets = offsets.identification
                vorDMECalloutOffsets = offsets.vor
            }
            preparedPositionCheckRestoration = command
        }
        .onChange(of: positionCheck?.status) { _, status in
            if status != .requesting, status != .active {
                positionCheckCameraSession.discardTentativeCapture()
                if !positionCheckCameraSession.hasDisclosed {
                    positionCheckRestoration = nil
                    positionCheckCalloutOffsets = nil
                }
            }
        }
    }

    private var cockpitContent: some View {
        GeometryReader { geometry in
            ZStack {
                restingCockpitLayout(in: geometry.size)
                    .onChange(of: geometry.size, initial: true) { _, size in
                        if !isEditingAmendmentField { restingLayoutSize = size }
                    }
                    .accessibilityHidden(
                        activeHeadingState?.isEditing == true
                            || cockpitPresentationState.isFrequencyPlanPresented
                    )
                if let presentation = amendmentMapPresentation, presentation.draft.legPanel == .editor {
                    // The editor may cover the console without resizing it (D03-F).
                    // This leaves a usable scroll viewport at accessibility text sizes.
                    amendmentChartPanel(presentation, landscape: geometry.size.width > geometry.size.height)
                        .frame(width: amendmentMapWidth > 0 ? amendmentMapWidth : geometry.size.width)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                if isPilotETAEditing {
                    etaConsoleDismissBackdrop(in: geometry.size)
                }
            }
        }
        .ignoresSafeArea(.keyboard, edges: isAmendmentWorkspaceVisible ? .bottom : [])
        .onChange(of: routeAmendmentDraft?.legPanel) { _, panel in
            if panel != .editor {
                amendmentField = nil
                nativeAmendmentField = nil
            }
        }
        .onChange(of: routeAmendmentDraft?.isPaused) { _, paused in
            if paused == true {
                amendmentField = nil
                nativeAmendmentField = nil
            }
        }
    }

    private func dismissTransientPresentations() {
        cockpitPresentationState.closeCharts()
        showsHeadingCommitConfirmation = false
        showsCompactFrequencies = false
        isRecordingStatusPresented = false
        isCompactChecklistPresented = false
        identificationPointReportError = nil
        positionCheckRestoration = nil
        cockpitPresentationState.setMapToolsPresented(false)
        cockpitPresentationState.setNavigationMapPresented(false)
        cockpitPresentationState.setFrequencyPlanPresented(false)
        cockpitPresentationState.setChecklistPresented(false)
        cockpitPresentationState.setPreviousLegPresented(false)
        cockpitPresentationState.setNextLegPresented(false)
    }

    @ViewBuilder
    private func restingCockpitLayout(in size: CGSize) -> some View {
        let layoutSize = isEditingAmendmentField ? restingLayoutSize ?? size : size
        let layout = CockpitRestingLayoutPolicy.layout(
            for: .init(
                width: layoutSize.width,
                height: layoutSize.height,
                horizontalSizeClass: horizontalSizeClass == .compact ? .compact : .regular
            )
        )

        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 0) {
                mapSurface(isLandscape: false, mapWidth: size.width)
                    .frame(width: size.width, height: layoutSize.height * 0.47)
                if let amendmentMapPresentation {
                    amendmentConsole(amendmentMapPresentation, compact: true)
                        .frame(width: size.width)
                        .frame(maxHeight: .infinity)
                } else {
                    ScrollView {
                        accessibilityControlPanel
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityIdentifier("compact-cockpit-console")
                }
            }
        } else if layout.composition == .sideRail {
            HStack(spacing: 0) {
                mapSurface(isLandscape: true, mapWidth: layout.mapExtent)
                    .frame(width: layout.mapExtent)
                Group {
                    if let amendmentMapPresentation {
                        amendmentConsole(amendmentMapPresentation, compact: true)
                    } else {
                        landscapeControlPanel
                    }
                }
                .frame(width: layout.consoleExtent)
                .frame(maxHeight: .infinity)
            }
        } else {
            VStack(spacing: 0) {
                let continuationExtent: CGFloat = offersFlightSummary && offersContinuation
                    ? (horizontalSizeClass == .compact ? 64 : 32) : 0
                let retainedReportExtent = min(retainedCompactReportExtent + continuationExtent, layout.mapExtent)
                let mapHeight = layout.mapExtent - retainedReportExtent
                mapSurface(isLandscape: false, mapWidth: size.width)
                    .frame(width: size.width, height: mapHeight)
                if let amendmentMapPresentation {
                    amendmentConsole(amendmentMapPresentation, compact: horizontalSizeClass == .compact)
                        .frame(height: size.height - mapHeight)
                } else if horizontalSizeClass == .compact {
                    compactControlPanel
                        .frame(height: layout.consoleExtent + retainedReportExtent, alignment: .top)
                        .frame(maxWidth: .infinity)
                } else {
                    portraitControlPanel
                        .frame(height: layout.consoleExtent + continuationExtent, alignment: .top)
                        .frame(maxWidth: .infinity)
                        // Intrinsic content can exceed the resting extent slightly. Keep its
                        // background inside the console instead of painting over the map.
                        .clipped()
                }
            }
        }
    }

    // Narrow iPad windows retain their approved geometry; only iPhone reclaims
    // the footprint of the removed secondary report action.
    private var retainsCompactReportSpace: Bool {
        UIDevice.current.userInterfaceIdiom != .phone && usesUnidentifiedDestinationLayout
    }

    private var retainedCompactReportExtent: CGFloat {
        horizontalSizeClass == .compact && retainsCompactReportSpace ? 48 : 0
    }

    private func amendmentConsole(
        _ presentation: RouteAmendmentMapOverlay.Presentation, compact: Bool
    ) -> some View {
        RouteAmendmentConsole(
            draft: presentation.draft,
            route: presentation.route,
            currentLegTiming: amendmentLegTiming,
            compact: compact,
            isPlotting: isAmendmentPlotting,
            acceptedStatus: presentation.draft.isAcceptedInspection ? amendmentLifecycle : nil,
            onDisarmAndEdit: {
                if let pending = flight.pendingRouteAmendment { onManagePendingAmendment(.disarmAndEdit(pending.id)) }
            },
            onDisarmAndDiscard: { isDisarmDiscardConfirmationPresented = true },
            onReportOriginalDestination: pendingAmendmentManagement?.originalDestination.map { original in
                { pendingAmendmentConfirmation = .reportOriginalDestination(original) }
            },
            onIntent: onRouteAmendment,
            saveStatus: amendmentSaveStatus,
            draftPersistenceStatus: draftPersistenceStatus,
            onRetryDraftSave: onRetryDraftSave,
            onRetryDraftDiscard: onRetryDraftDiscard,
            isReplacing: isReplacingPendingAmendment,
            confirmationUnavailableWhileAmended: flight.activatedRouteAmendment != nil,
            onConfirm: onConfirmAmendment,
            canConfirmReplacement: canConfirmAmendmentForLater,
            canArm: canConfirmAmendmentForLater,
            onKeepEditing: onKeepEditingAmendment,
            onPlaceAtMapCenter: { amendmentCenterRequest = UUID() },
            onDiscard: {
                if presentation.draft.hasContent {
                    amendmentDiscardConfirmation = true
                } else {
                    onRouteAmendment(.discard)
                }
            },
            isPointPickerPresented: $isAmendmentPointPickerPresented
        )
        .alert("Disarm and discard?", isPresented: $isDisarmDiscardConfirmationPresented) {
            Button("Keep armed", role: .cancel) {}
            Button("Discard", role: .destructive) {
                if let pending = flight.pendingRouteAmendment {
                    onManagePendingAmendment(.confirm(.disarmAndDiscard(pending.id), cockpitRestoration))
                }
            }
        } message: {
            Text("Restore the preceding operational route and remove this amendment?")
        }
    }

    private var amendmentLegTiming: RouteAmendmentLegTiming? {
        guard flight.legState == .active, let startedAt = flight.legStartedAt else { return nil }
        return RouteAmendmentLegTiming(
            startedAt: startedAt,
            destination: data.destination,
            etaSeconds: mapPresentation.operationalDestinationETASeconds,
            isRevised: mapPresentation.isDestinationETARevised,
            origin: data.origin,
            legPosition: data.legPosition,
            plannedDurationSeconds: data.legDurationSeconds,
            displayDate: amendmentDisplayDate,
            legNumber: flight.activeLegIndex + 1
        )
    }

    private var accessibilityControlPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            positionCheckAndProgressionControls
            activeLegInstrumentsHeader
            portraitTimerMetric
            readyETAMetric
            compactHeadingButton
            readyAltitudeMetric
            fixedImmediateFrequencyColumn
            Button("Frequency plan ›") {
                cockpitPresentationState.setFrequencyPlanPresented(true)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
            .accessibilityIdentifier("open-frequency-plan")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color(.systemBackground))
    }

    private func mapSurface(isLandscape: Bool, mapWidth: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                OfflineAviationMapView(
                presentation: mapPresentation,
                legState: flight.legState,
                showsDriftReferenceArms: areDriftLinesVisible,
                focusRequest: mapFocusRequest,
                navigationRaster: cockpitRaster,
                etaCalloutOffset: destinationCalloutOffset,
                vorDMECalloutOffset: destinationVORDMECalloutOffset,
                identificationPointCalloutOffsets: $identificationPointCalloutOffsets,
                identificationContext: isEditingRouteAmendment ? nil : identificationContext,
                timingTargetContext: isEditingRouteAmendment ? nil : timingTargetContext(at: timeline.date),
                preservedCamera: $preservedMapCamera,
                isCameraUserControlled: $isMapCameraUserControlled,
                onSelectIdentificationPoint: selectIdentificationPoint,
                onSelectTimingTarget: selectTimingTarget,
                onDismissCallout: dismissMapCallout,
                onReachIdentificationPoint: reachSelectedIdentificationPoint,
                onAdjustPilotETA: onAdjustPilotETA,
                onCommitPilotETA: commitPilotETA,
                onEditPilotETA: onEditPilotETA,
                onShowPilotETACheck: onShowPilotETACheck,
                onHidePilotETACheck: onHidePilotETACheck,
                amendment: amendmentMapPresentation,
                pendingAmendment: pendingAmendmentMapPresentation,
                amendmentCenterRequest: amendmentCenterRequest,
                onAmendmentPlot: { onRouteAmendment(.plot($0)) },
                onAmendmentCorrection: onRouteAmendment,
                onMapInteraction: mapInteractionOccurred,
                styleReloadStatusForUITests: $mapStyleReloadStatusForUITests,
                positionCheckCameraSession: positionCheckCameraSession,
                positionCheckMapExclusions: positionCheckMapExclusions,
                positionCheckRestorationCommand: preparedPositionCheckRestoration,
                onPositionCheckRestored: { id in
                    guard preparedPositionCheckRestoration?.id == id else { return }
                    preparedPositionCheckRestoration = nil
                    positionCheckRestoration = nil
                    positionCheckCalloutOffsets = nil
                    onPositionCheckMapRestored(id)
                },
                rendererObservationForUITests: $mapRendererObservationForUITests
                )
#if DEBUG
                .environment(\.mapRasterProof, rasterProof)
#endif
                .id(mapIdentity)
                .accessibilityIdentifier("aviation-map")
                .cameraObservationForUITests(preservedMapCamera, isUserControlled: isMapCameraUserControlled,
                                            rendererObservation: mapRendererObservationForUITests)
                .accessibilitySortPriority(90)
            }
#if DEBUG
            if ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_STYLE_RELOAD"] == "1" {
                Button {
                    mapFocusRequest = .init(mode: .styleReloadFixture)
                } label: {
                    Image(systemName: "arrow.clockwise").frame(width: 44, height: 44)
                }
                .background(.background)
                .accessibilityIdentifier("ui-test-reload-map-style")
                .accessibilityLabel("Reload map style test fixture")
                .accessibilityValue(mapStyleReloadStatusForUITests)
                .padding(.top, 150)
                .padding(.leading, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
#endif
            if shouldShowMapChrome, !isPilotETAEditing {
                legHeader
                    .accessibilitySortPriority(100)
            }
            if !shouldShowMapChrome, routeForAmendment != nil, !isPilotETAEditing {
                amendmentToolbar
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                    .padding(12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
            if amendmentMapPresentation != nil {
                RouteAmendmentLegend()
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                        amendmentLegendHeight = height
                    }
                    .padding(.top, dynamicTypeSize.isAccessibilitySize ? 8 : (horizontalSizeClass == .compact ? 76 : 84))
                    .padding(.leading, horizontalSizeClass == .compact ? 12 : 20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: dynamicTypeSize.isAccessibilitySize ? .bottomLeading : .topLeading)
            }
            if let amendmentMapPresentation, amendmentMapPresentation.draft.legPanel != nil,
               amendmentMapPresentation.draft.legPanel != .editor {
                amendmentChartPanel(amendmentMapPresentation, landscape: isLandscape)
            }
            navigationMapOverlays(mapWidth: mapWidth)
            if !isEditingRouteAmendment, let recovery = positionCheck?.recovery {
                PositionCheckRecoveryGuidanceView(recovery: recovery)
                    .positionCheckMapOcclusion()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.leading, horizontalSizeClass == .compact ? 12 : 20)
                    .padding(.top, horizontalSizeClass == .compact ? 58 : 80)
                    .accessibilitySortPriority(85)
            }
            if !isEditingRouteAmendment, horizontalSizeClass == .compact,
               checklistState?.presentationState == .expanded {
                LegStartChecklistOverlay(
                    checklist: legStartChecklist,
                    state: checklistState,
                    legStartedAt: flight.legStartedAt,
                    isCompact: horizontalSizeClass == .compact,
                    onCollapse: onCollapseChecklist,
                    onReopen: onReopenChecklist,
                    onNoted: onNoteChecklist
                )
            }
            if !isEditingRouteAmendment, !isPilotETAEditing {
                CockpitDisclosureStrip(
                    checklistTitle: checklistState?.presentationState == .collapsed
                        ? (checklistState?.reviewState == .noted ? "Checklist · Noted" : "Checklist")
                        : nil,
                    previousLeg: previousLegSummary,
                    nextLeg: nextLegPreparation,
                    onChecklist: openChecklistDisclosure,
                    onPreviousLeg: {
                        selectedMapCallout = nil
                        cockpitPresentationState.setPreviousLegPresented(true)
                    },
                    onNextLeg: { cockpitPresentationState.setNextLegPresented(true) }
                )
                .positionCheckMapOcclusion()
                .padding(.bottom, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
            if horizontalSizeClass != .compact, isMapDisclosurePresented {
                mapDisclosurePanel
                    .frame(width: max(0, min(cockpitPresentationState.isChartsPresented ? 394 : 380, mapWidth - 40)))
                    .frame(maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: .black.opacity(0.18), radius: 12, y: 8)
                    .positionCheckMapOcclusion()
                    .padding(.vertical, 18)
                    .padding(.trailing, 18)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .accessibilitySortPriority(95)
            }
        }
        .coordinateSpace(.named("position-check-map"))
        .onPreferenceChange(PositionCheckMapOcclusion.self) { positionCheckMapExclusions = $0 }
        .clipped()
#if DEBUG
        .overlay(alignment: .bottomTrailing) {
            if let rasterProof {
                MapRasterProofControls(proof: rasterProof)
            }
        }
#endif
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { amendmentMapWidth = $0 }
    }

    @ViewBuilder
    private func navigationMapOverlays(mapWidth: CGFloat) -> some View {
        if !isEditingRouteAmendment {
            cockpitMapNotices
            if horizontalSizeClass != .compact, cockpitPresentationState.isNavigationMapPresented,
               let navigationMaps {
                Button(action: { closeNavigationMapChooser() }) {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close navigation map chooser")
                navigationMapChooser(navigationMaps, compact: false)
                    .frame(width: min(348, max(0, mapWidth - 84)))
                    .background {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color(.systemBackground))
                            .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
                    }
                    .positionCheckMapOcclusion()
                    .padding(.bottom, 12)
                    .padding(.top, 195)
                    .padding(.trailing, 72)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
            if cockpitPresentationState.areQuickFocusControlsVisible || cockpitPresentationState.isNavigationMapPresented {
                MapQuickFocusControls(
                    onShowWholeActiveLeg: { focusMap(.leg) },
                    onShowDestinationWaypoint: { focusMap(.waypoint) },
                    isMapChooserPresented: cockpitPresentationState.isNavigationMapPresented,
                    showsNavigationMapLayers: navigationMaps != nil,
                    onShowMapChooser: { toggleNavigationMapChooser() }
                )
                .positionCheckMapOcclusion()
                .padding(.top, horizontalSizeClass == .compact ? 72 : 100)
                .padding(.trailing, horizontalSizeClass == .compact ? 12 : 20)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .accessibilitySortPriority(80)
            }
        }
    }

    private var cockpitMapNotices: some View {
        let mapNotice = navigationMaps?.selectionNotice
        return VStack(spacing: 8) {
            if let progressionNotice, !progressionNotice.supportsUndo {
                ProgressionNoticeBanner(notice: progressionNotice, expiresAt: nil, now: .now, onUndo: {})
                    .positionCheckMapOcclusion()
                    .padding(.horizontal, 18)
            }
            if let mapNotice {
                CockpitNavigationMapNotice(
                    notice: mapNotice, onDismiss: { navigationMaps?.dismissSelectionNotice() },
                    canOpenDownloads: onOpenDownloads != nil, onOpenDownloads: { onOpenDownloads?() }
                )
                .positionCheckMapOcclusion()
                .padding(.horizontal, 12)
            }
        }
        .padding(.bottom, mapNotice == nil ? 72 : (hasMapDisclosureStrip ? 60 : 12))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    private var cockpitRaster: NavigationMapRasterInput? {
        guard let navigationMaps else { return nil }
        return NavigationMapRasterInput(library: navigationMaps, acceptsSelection: isSectionSelected)
    }

    private var hasMapDisclosureStrip: Bool {
        checklistState?.presentationState == .collapsed || previousLegSummary != nil || nextLegPreparation != nil
    }

    private var compactNavigationMapBinding: Binding<Bool> {
        Binding(
            get: { horizontalSizeClass == .compact && cockpitPresentationState.isNavigationMapPresented },
            set: { if !$0, horizontalSizeClass == .compact { closeNavigationMapChooser() } }
        )
    }

    private func navigationMapSheetHeight(_ library: NavigationMapLibrary) -> CGFloat {
        let installedCount = library.selectableMaps.count
        // The grabber, heading and close stay above the scrollable rows.
        return installedCount == 0 ? 244 : 104 + 48 * CGFloat(installedCount + 1)
    }

    private func navigationMapChooser(_ library: NavigationMapLibrary, compact: Bool) -> some View {
        CockpitNavigationMapChooser(
            library: library,
            compact: compact,
            onClose: { closeNavigationMapChooser() },
            canOpenDownloads: onOpenDownloads != nil,
            onOpenDownloads: {
                closeNavigationMapChooser()
                onOpenDownloads?()
            }
        )
    }

    private func closeNavigationMapChooser() {
        cockpitPresentationState.setNavigationMapPresented(false)
    }

    private func toggleNavigationMapChooser() {
        cockpitPresentationState.setNavigationMapPresented(!cockpitPresentationState.isNavigationMapPresented)
#if DEBUG && targetEnvironment(simulator)
        if cockpitPresentationState.isNavigationMapPresented, let navigationMaps {
            NavigationMapSelectionFixture.invalidateCandidateIfRequested(in: navigationMaps)
        }
#endif
    }

    private func amendmentChartPanel(_ presentation: RouteAmendmentMapOverlay.Presentation, landscape: Bool) -> some View {
        RouteAmendmentChartPanel(
            draft: presentation.draft,
            route: presentation.route,
            compact: horizontalSizeClass == .compact,
            landscape: landscape,
            camera: preservedMapCamera,
            headerInset: mapHeaderHeight,
            onIntent: onRouteAmendment,
            swiftUIFocus: $amendmentField,
            nativeFocus: $nativeAmendmentField
        )
        .accessibilitySortPriority(110)
    }

    private var shouldShowMapChrome: Bool {
        horizontalSizeClass != .compact || flight.legState != .active
            || isCompactMapChromeVisible || isMapDisclosurePresented || routeAmendmentDraft != nil
            || flight.activePartwayDeparture != nil || flight.amendmentLeg != nil || flight.isFirstRetainedLeg
    }

    private var isPilotETAEditing: Bool {
        guard let selectedTimingTargetKey else { return false }
        return flight.pilotETAState(targetKey: selectedTimingTargetKey)?.isEditing == true
    }

    @ViewBuilder
    private func etaConsoleDismissBackdrop(in size: CGSize) -> some View {
        let layout = CockpitRestingLayoutPolicy.layout(
            for: .init(
                width: size.width,
                height: size.height,
                horizontalSizeClass: horizontalSizeClass == .compact ? .compact : .regular
            )
        )
        if dynamicTypeSize.isAccessibilitySize {
            ModalDismissBackdrop(onDismiss: dismissMapCallout)
                .frame(height: size.height * 0.53)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        } else if layout.composition == .sideRail {
            ModalDismissBackdrop(onDismiss: dismissMapCallout)
                .frame(width: layout.consoleExtent)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        } else {
            ModalDismissBackdrop(onDismiss: dismissMapCallout)
                .frame(height: layout.consoleExtent + min(retainedCompactReportExtent, layout.mapExtent))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
    }

    private func syncCompactChecklistPresentation(
        with state: CockpitFeatureState.LegStartChecklistState?
    ) {
        guard horizontalSizeClass == .compact,
              let state,
              state.phaseState == .available,
              state.presentationState == .expanded,
              legStartChecklist?.legID == state.legID else {
            isCompactChecklistPresented = false
            return
        }
        isCompactChecklistPresented = true
    }

    private func revealCompactMapChrome() {
        guard horizontalSizeClass == .compact, flight.legState == .active else { return }
        isCompactMapChromeVisible = true
        compactMapChromeVisibilityID += 1
    }

    private func mapInteractionOccurred() {
        revealCompactMapChrome()
        cockpitPresentationState.mapInteractionOccurred(at: .now)
    }

    private func focusMap(_ mode: AviationMapFocusMode) {
        positionCheckCameraSession.manualCameraInput()
        isMapCameraUserControlled = false
        mapFocusRequest = AviationMapFocusRequest(mode: mode)
    }

    private func showMapTools() {
        cockpitPresentationState.setMapToolsPresented(true)
        if cockpitPresentationState.isMapToolsPresented {
            compactMapDetent = .large
        }
    }

    private var isMapDisclosurePresented: Bool {
        cockpitPresentationState.isMapToolsPresented || cockpitPresentationState.isChartsPresented
    }

    private var isCompactChartsPresented: Bool {
        horizontalSizeClass == .compact && cockpitPresentationState.isChartsPresented
    }

    private var compactMapToolsBinding: Binding<Bool> {
        Binding(
            get: { horizontalSizeClass == .compact && isMapDisclosurePresented },
            set: { presented in
                guard !presented, horizontalSizeClass == .compact else { return }
                cockpitPresentationState.setMapToolsPresented(false)
                if cockpitPresentationState.isChartsPresented {
                    cockpitPresentationState.closeCharts()
                }
            }
        )
    }

    private var chartViewerBinding: Binding<CockpitChartList.Row?> {
        Binding(
            get: {
                guard let id = cockpitPresentationState.viewerChartID else { return nil }
                return chartList?.row(for: id)
            },
            set: { row in
                if row == nil { cockpitPresentationState.dismissChartViewer(returnToCharts: false) }
            }
        )
    }

    private var chartList: CockpitChartList? {
        chartCatalog.map { catalog in
            CockpitChartList(
                catalog: catalog,
                departure: operationalContext?.departureAerodrome,
                arrival: operationalContext?.arrivalAerodrome
            )
        }
    }

    private var compactChecklistBinding: Binding<Bool> {
        Binding(
            get: { isCompactChecklistPresented },
            set: { isPresented in
                isCompactChecklistPresented = isPresented
                if !isPresented {
                    onCollapseChecklist()
                }
            }
        )
    }

    private var compactPreviousLegBinding: Binding<Bool> {
        Binding(
            get: { horizontalSizeClass == .compact && cockpitPresentationState.isPreviousLegPresented },
            set: { cockpitPresentationState.setPreviousLegPresented($0) }
        )
    }

    private var compactNextLegBinding: Binding<Bool> {
        Binding(
            get: { horizontalSizeClass == .compact && cockpitPresentationState.isNextLegPresented },
            set: { cockpitPresentationState.setNextLegPresented($0) }
        )
    }

    private func openChecklistDisclosure() {
        cockpitPresentationState.setChecklistPresented(true)
        if horizontalSizeClass == .compact {
            isCompactChecklistPresented = true
        }
        onReopenChecklist()
    }

    private func showNextLegOnMap() {
        positionCheckCameraSession.manualCameraInput()
        cockpitPresentationState.setNextLegMapPreviewPresented(true)
        if let request = cockpitPresentationState.mapFocusRequest {
            mapFocusRequest = request
        }
    }

    @ViewBuilder
    private var mapDisclosurePanel: some View {
        if cockpitPresentationState.isChartsPresented {
            CockpitChartsPanel(
                list: chartList,
                returnFocus: cockpitPresentationState.chartReturnFocus,
                onOpen: { id in
                    cockpitPresentationState.openChart(id, fromCompactSheet: horizontalSizeClass == .compact)
                },
                onClose: { cockpitPresentationState.closeCharts() }
            )
        } else {
            mapToolsPanel
        }
    }

    private var mapToolsPanel: some View {
        CockpitMapToolsPanel(
            areDriftLinesVisible: areDriftLinesVisible,
            onToggleDriftLines: onToggleDriftLines,
            onShowCharts: { cockpitPresentationState.showCharts() },
            onInspectFlightPlan: {
                cockpitPresentationState.setMapToolsPresented(false)
                onShowPlanInspection()
            },
            onClose: { cockpitPresentationState.setMapToolsPresented(false) },
            onAmendmentPointInput: isEditingRouteAmendment && routeAmendmentDraft?.isAcceptedInspection != true
                && routeAmendmentDraft?.legPanel == nil ? {
                cockpitPresentationState.setMapToolsPresented(false)
                isAmendmentPointPickerPresented = true
            } : nil
        )
    }

    private var frequencyPlanPanel: some View {
        CockpitFrequencyPlanView(
            plan: data.frequencyPlan,
            communicationPlan: operationalCues?.communicationPlan,
            navigationAidPlan: operationalCues?.navigationAidPlan,
            references: data.references,
            showsAmendmentAdvisories: flight.amendmentLeg != nil,
            onClose: { cockpitPresentationState.setFrequencyPlanPresented(false) }
        )
    }

    @ViewBuilder
    private var legHeader: some View {
        if horizontalSizeClass == .compact,
           !dynamicTypeSize.isAccessibilitySize || showsCompactRouteDetails {
            Group {
                if showsCompactRouteDetails {
                    compactRouteDetailsHeader
                } else {
                    compactLegHeader
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.08)) }
            .positionCheckMapOcclusion()
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                mapHeaderHeight = height + 12
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(12)
        } else {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    accessibilityLegHeader
                } else {
                    ViewThatFits(in: .horizontal) {
                        regularLegHeader
                        accessibilityLegHeader
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(.primary.opacity(0.08))
                    .allowsHitTesting(false)
            }
            .positionCheckMapOcclusion()
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { mapHeaderHeight = $0 + 20 }
            .frame(maxHeight: .infinity, alignment: .top).padding(20)
        }
    }

    private var showsCompactRouteDetails: Bool {
        flight.amendmentLeg != nil || flight.isFirstRetainedLeg
            || (flight.legState == .active && flight.activePartwayDeparture != nil)
    }

    private var compactRouteAccessibilityPrefix: String {
        if flight.amendmentLeg != nil { return "amendment-leg" }
        if flight.isFirstRetainedLeg { return "retained-leg" }
        return "pending-departure-leg"
    }

    private var compactRouteDetailsHeader: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(legStatusText)
                        .font(.caption.weight(.bold))
                        .accessibilityIdentifier("leg-status")
                    Text("·").foregroundStyle(.secondary).accessibilityHidden(true)
                    Text(data.legPosition.uppercased())
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("\(compactRouteAccessibilityPrefix)-position")
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(data.origin)
                    Image(systemName: "arrow.right").font(.caption)
                    Text(data.destination)
                }
                .font(.subheadline.weight(.semibold))
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("From \(data.origin) to \(data.destination)")
                .accessibilityIdentifier("\(compactRouteAccessibilityPrefix)-route")
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            amendmentToolbar
            compactMapToolsButton
        }
    }

    private var compactLegHeader: some View {
        HStack(spacing: 6) {
            Text(legStatusText)
                .font(.caption.weight(.bold))
                .lineLimit(1)
                .accessibilityIdentifier("leg-status")
            Text("·").foregroundStyle(.secondary)
            Text(data.legPosition.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text("·").foregroundStyle(.secondary)
            ViewThatFits(in: .horizontal) {
                Text("\(data.origin) → \(data.destination)")
                    .fixedSize(horizontal: true, vertical: false)
                Text(data.destination)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("From \(data.origin) to \(data.destination)")
            Spacer(minLength: 4)
            amendmentToolbar
            compactMapToolsButton
        }
    }

    private var compactMapToolsButton: some View {
        Button(action: showMapTools) {
            Image(systemName: "map")
                .font(.headline)
        }
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
        .accessibilityLabel("Map tools")
    }

    private var regularLegHeader: some View {
        HStack(spacing: 16) {
            HStack(spacing: 12) {
                Text(legStatusText)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                    .accessibilityIdentifier("leg-status")
                Text("·").foregroundStyle(.secondary)
                Text(data.legPosition.uppercased()).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                if showsLegRouteInHeader {
                    Text("·").foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        Text(data.origin).lineLimit(1)
                        Image(systemName: "arrow.right").font(.caption)
                        Text(data.destination).lineLimit(1)
                    }
                    .font(.headline)
                    .environment(\.layoutDirection, .leftToRight)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("From \(data.origin) to \(data.destination)")
                }
            }
            Spacer(minLength: 8)
            amendmentToolbar
            Button(action: showMapTools) {
                Label("Map tools", systemImage: "map")
                    .font(.headline)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain).foregroundStyle(.primary)
        }
    }

    private var amendmentLifecycle: AmendmentLifecycleStatus {
        .project(flight: flight, draft: routeAmendmentDraft, route: routeForAmendment)
    }

    private var hasUnsavedAmendmentChanges: Bool {
        if draftPersistenceStatus == .saveFailed || draftPersistenceStatus == .deleteFailed
            || draftPersistenceStatus == .recoveryFailed || draftPersistenceStatus == .saving { return true }
        if case .failed = amendmentSaveStatus { return true }
        return false
    }

    private var amendmentStatusDescription: String {
        if draftPersistenceStatus == .recoveryFailed { return "Saved draft unavailable; data preserved" }
        let status = routeAmendmentDraft?.departureInvalidation != nil ? "Departure unavailable" : amendmentLifecycle.title
        return status + (hasUnsavedAmendmentChanges ? ", changes not saved" : "")
    }

    @ViewBuilder
    private var amendmentToolbar: some View {
        if routeForAmendment != nil && !isFlightEnded && !isNavigationCompletionCommitted {
            if let management = pendingAmendmentManagement {
                pendingAmendmentPencil(management)
            } else if flight.activatedRouteAmendment != nil {
                Button { onRouteAmendment(.toggleWorkspace) } label: {
                    amendmentPencilLabel(highlighted: isAmendmentWorkspaceVisible)
                }
                    .buttonStyle(.plain)
                    .accessibilityLabel(amendmentLifecycle == .flying
                        ? "Flying amendment, read-only" : "Armed amendment, awaiting Start leg")
                    .accessibilityValue(amendmentStatusDescription)
                    .accessibilityIdentifier("flying-amendment-pencil")
            } else {
                Button { onRouteAmendment(.toggleWorkspace) } label: {
                    amendmentPencilLabel(highlighted: isAmendmentWorkspaceVisible)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isAmendmentWorkspaceVisible ? "Hide amendment workspace" : "Amend route")
                .accessibilityValue(amendmentStatusDescription)
                .accessibilityIdentifier("amend-route")
            }
        }
    }

    private func amendmentPencilLabel(highlighted: Bool) -> some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: "pencil")
                .font(.title3)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(amendmentLifecycle == .flying ? Color.green : Color.secondary)
            if let symbol = amendmentLifecycle.badgeSymbol {
                Image(systemName: symbol)
                    .font(.system(size: amendmentLifecycle == .incomplete ? 7 : 9, weight: .semibold))
                    .foregroundStyle(amendmentLifecycle == .incomplete ? Color.orange :
                        amendmentLifecycle == .flying ? Color.green : Color.secondary)
                    .padding(5)
            }
        }
        .frame(width: 48, height: 48)
        .overlay(alignment: .topTrailing) {
            if hasUnsavedAmendmentChanges {
                Image(systemName: "circle.fill")
                    .font(.system(size: 7))
                    .foregroundStyle(.orange)
                    .padding(5)
            }
        }
        .background(highlighted ? Color(RouteAmendmentMapOverlay.proposedColor).opacity(0.1) : .clear,
                    in: .rect(cornerRadius: 13))
        .contentShape(.rect)
    }

    private func pendingAmendmentPencil(_ management: PendingAmendmentManagement) -> some View {
        Button {
            dismissMapCallout()
            dismissTransientPresentations()
            onRouteAmendment(.toggleWorkspace)
        } label: {
            amendmentPencilLabel(highlighted: isAmendmentWorkspaceVisible)
        }
        .buttonStyle(.plain)
        .disabled(isRecordingCommitInFlight)
        .accessibilityLabel("Amend route, armed, not flying")
        .accessibilityValue(amendmentLifecycle.title)
        .accessibilityIdentifier("pending-amendment-pencil")
        .accessibilityFocused($pendingAmendmentPencilFocused)
    }

    private func dismissPendingAmendmentDialog() {
        pendingAmendmentConfirmation = nil
        if pendingManagementSave != nil { onManagePendingAmendment(.dismissFailedSave) }
    }

    private var accessibilityLegHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(legStatusText)
                    .font(.subheadline.weight(.bold))
                    .accessibilityIdentifier("leg-status")
                Spacer()
                amendmentToolbar
                Button(action: showMapTools) {
                    Label("Map tools", systemImage: "map")
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            Text(data.legPosition.uppercased())
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text("\(data.origin) → \(data.destination)")
                .font(.headline)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityLabel("From \(data.origin) to \(data.destination)")
        }
    }

    private var activeLegInstrumentsHeader: some View {
        HStack(spacing: 8) {
            reachUndoOrStatus
            Spacer(minLength: 8)
            recordingStatusControl
        }
        .frame(height: 44)
    }

    private var reachUndoOrStatus: some View {
        ReachUndoHeaderStatus(window: pendingReachUndo?.window, status: portraitConsoleTitle) {
            restoreReach(at: .now)
        }
    }

    @ViewBuilder
    private var recordingStatusControl: some View {
        if let recordingStatus {
            Button {
                onRecordingDisclosure()
                isRecordingStatusPresented = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: recordingStatus.systemImage)
                    ViewThatFits(in: .horizontal) {
                        Text(recordingStatus.title)
                        Text(recordingStatus.compactTitle)
                    }
                    Image(systemName: "chevron.down")
                        .font(.caption2)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(recordingStatusControlColor(recordingStatus))
                .padding(.horizontal, 4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(recordingStatus.title)
            .accessibilityHint(recordingStatus.detail)
            .accessibilityIdentifier("recording-status")
            .popover(isPresented: $isRecordingStatusPresented, arrowEdge: nil) {
                recordingStatusDetails(recordingStatus)
                    .presentationCompactAdaptation(.popover)
            }
        }
    }

    private func recordingStatusDetails(
        _ recordingStatus: RecordingStatusPresentation
    ) -> some View {
        Group {
            if let recordingPhase {
                RecordingDisclosureView(phase: recordingPhase, status: recordingStatus, onEndFlight: {
                    isRecordingStatusPresented = false
                    onEndRecording()
                }, offersCompletion: offersDetectedCompletion, onCompleteNavigation: {
                    isRecordingStatusPresented = false
                    onDetectedCompletion()
                }, onRetryCompletion: onRetryCompletion.map { retry in
                    { isRecordingStatusPresented = false; retry() }
                })
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Label(recordingStatus.title, systemImage: recordingStatus.systemImage)
                        .font(.headline)
                        .foregroundStyle(recordingStatusColor(recordingStatus.tone))
                    Text(recordingStatus.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .frame(idealWidth: 300, alignment: .leading)
            }
        }
    }

    private func recordingStatusColor(_ tone: RecordingStatusPresentation.Tone) -> Color {
        switch tone {
        case .neutral: Color.secondary
        case .caution, .destructive: Color.primary
        }
    }

    private func recordingStatusControlColor(_ recordingStatus: RecordingStatusPresentation) -> Color {
        recordingStatus.showsEndRecordingAction
            ? Color(.systemRed)
            : recordingStatusColor(recordingStatus.tone)
    }

    private var portraitControlPanel: some View {
        VStack(alignment: .leading, spacing: 2) {
            activeLegInstrumentsHeader
            VStack(alignment: .leading, spacing: 12) {
                portraitOperationalScanLine
                Divider()
                HStack(alignment: .top, spacing: 18) {
                    fixedImmediateFrequencyRow
                        .frame(width: 382)
                    portraitPositionCheckAndDestinationActions
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 18)
        .background(Color(.systemBackground))
    }

    private var portraitOperationalScanLine: some View {
        HStack(alignment: .top, spacing: 0) {
            Button {
                showsHeadingCommitConfirmation = false
                onCollapseChecklist()
                onOpenPilotHeading(importedHeadingDegrees)
            } label: {
                portraitOperationalMetric(
                    label: "Operational heading",
                    value: Self.heading(activeHeadingState?.operationalDegrees ?? importedHeadingDegrees),
                    detail: headingProvenance,
                    identifier: "cockpit-heading"
                )
            }
            .buttonStyle(.plain)
            .disabled(navigationPresentationState != .active)

            portraitInstrumentDivider
            portraitTimerInstrument
            portraitInstrumentDivider
            Button {
                selectTimingTarget(mapPresentation.destinationTarget.id)
            } label: {
                portraitOperationalMetric(
                    label: "Next ETA · \(data.destination)",
                    value: Self.duration(mapPresentation.operationalDestinationETASeconds),
                    detail: mapPresentation.isDestinationETARevised ? "Revised · elapsed" : "Planned · elapsed",
                    identifier: "cockpit-eta"
                )
            }
            .buttonStyle(.plain)
            portraitInstrumentDivider
            portraitOperationalMetric(
                label: "Planned altitude",
                value: "\(Self.feet(operationalCues?.currentAltitude.value ?? data.initialAltitudeFeetMsl)) ft",
                detail: "MSL",
                identifier: "cockpit-altitude",
                cue: altitudeTransitionLabel,
                accessibilityValue: operationalCues?.altitudeAccessibilityDescription,
                emphasizesValue: containsAltitudeEmphasis
            )
        }
        .frame(height: 84)
    }

    private var portraitConsoleTitle: String {
        switch navigationPresentationState {
        case .ready:
            "Ready · \(data.legPosition)"
        case .active:
            "Active leg"
        case .completed:
            "Complete · \(data.legPosition)"
        }
    }

    @ViewBuilder
    private var portraitTimerInstrument: some View {
        if flight.legState == .active, let legStartedAt = flight.legStartedAt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                portraitOperationalMetric(
                    label: "Leg timer",
                    value: Self.duration(max(0, Int((amendmentDisplayDate ?? context.date).timeIntervalSince(legStartedAt)))),
                    detail: activeTimerDetail,
                    identifier: "cockpit-time"
                )
            }
        } else if flight.legState == .ready {
            portraitOperationalMetric(
                label: "Leg timer",
                value: "00:00",
                detail: "Not started",
                identifier: "cockpit-time"
            )
        } else {
            portraitOperationalMetric(
                label: "Leg timer",
                value: showsStoppedAmendedTimer ? completedLegDurationText : "–:––",
                detail: readyTimerDetail,
                identifier: "cockpit-time"
            )
        }
    }

    private func portraitOperationalMetric(
        label: String,
        value: String,
        detail: String,
        identifier: String,
        cue: String? = nil,
        accessibilityValue: String? = nil,
        emphasizesValue: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
                .foregroundStyle(emphasizesValue ? Self.cueAmber : .primary)
                .padding(.horizontal, emphasizesValue && accessibilityReduceMotion ? 5 : 0)
                .padding(.vertical, emphasizesValue && accessibilityReduceMotion ? 2 : 0)
                .background(
                    emphasizesValue && accessibilityReduceMotion ? Self.cueAmber.opacity(0.16) : .clear,
                    in: Capsule()
                )
                .cuePulse(
                    active: emphasizesValue && !accessibilityReduceMotion,
                    scale: 1.08
                )
                .lineLimit(1)
            HStack(spacing: 5) {
                Text(detail)
                    .foregroundStyle(.secondary)
                if let cue {
                    Text(cue)
                        .fontWeight(.semibold)
                        .foregroundStyle(Self.cueAmber)
                }
            }
            .font(.caption)
            .lineLimit(2)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
        .accessibilityElement(children: .combine)
        .accessibilityValue(accessibilityValue ?? "")
        .accessibilityIdentifier(identifier)
    }

    private var portraitInstrumentDivider: some View {
        Rectangle()
            .fill(Color(.separator))
            .frame(width: 1, height: 70)
    }

    private var compactControlPanel: some View {
        VStack(alignment: .leading, spacing: 4) {
            activeLegInstrumentsHeader

            HStack(spacing: 8) {
                compactHeadingInstrument
                compactTimerInstrument
            }
            HStack(spacing: 8) {
                Button {
                    selectTimingTarget(mapPresentation.destinationTarget.id)
                } label: {
                    compactInstrument(label: "Next ETA · \(data.destination)", value: Self.duration(mapPresentation.operationalDestinationETASeconds), detail: mapPresentation.isDestinationETARevised ? "Revised · elapsed" : "Planned · elapsed", identifier: "cockpit-eta")
                }
                .buttonStyle(.plain)
                compactInstrument(
                    label: "Planned altitude",
                    value: "\(Self.feet(operationalCues?.currentAltitude.value ?? data.initialAltitudeFeetMsl)) ft",
                    detail: "MSL",
                    identifier: "cockpit-altitude",
                    cue: altitudeTransitionLabel,
                    accessibilityValue: operationalCues?.altitudeAccessibilityDescription,
                    emphasizesValue: containsAltitudeEmphasis
                )
            }
            .padding(.top, 4)

            compactImmediateFrequencies
                .padding(.top, 4)
            compactPositionCheckAndDestinationAction
                .padding(.top, 4)
            if retainsCompactReportSpace {
                reservedSecondaryReportSpace
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 0)
        .padding(.bottom, 2)
        .background(Color(.systemBackground))
    }

    private var headingProvenance: String {
        activeHeadingState?.committedDegrees == nil ? "Planned · magnetic" : "Revised · magnetic"
    }

    private var altitudeTransitionLabel: String? {
        let transition = containsAltitudeEmphasis
            ? operationalCues?.dueAltitude
            : operationalCues?.nextAltitude
        let status = containsAltitudeEmphasis ? "DUE" : "NEXT"
        return transition.map {
            "\($0.direction == .up ? "↑" : "↓") \(Self.feet($0.target.value)) ft \(status)"
        }
    }

    @ViewBuilder
    private var compactPositionCheckAndDestinationAction: some View {
        if let positionCheck, usesAlignedPhoneActions {
            HStack(spacing: 8) {
                PositionCheckControl(
                    presentation: positionCheck,
                    onAction: handlePositionCheckAction,
                    isCompact: true
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                VStack(spacing: 6) {
                    compactDestinationAction
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .fixedSize(horizontal: false, vertical: true)
        } else if let positionCheck {
            HStack(alignment: .top, spacing: 10) {
                PositionCheckControl(
                    presentation: positionCheck,
                    onAction: handlePositionCheckAction
                )
                .frame(width: usesUnidentifiedDestinationLayout ? 146 : 174)

                compactDestinationAction
                    .frame(maxWidth: .infinity)
            }
        } else {
            compactDestinationAction
        }
    }

    private var navigationPresentationState: Flight.LegState {
        isFlightEnded || isNavigationCompletionCommitted ? .completed : flight.legState
    }

    private var usesAlignedPhoneActions: Bool {
        UIDevice.current.userInterfaceIdiom == .phone
    }

    private var usesUnidentifiedDestinationLayout: Bool {
        flight.legState == .active && flight.destinationIdentifiedAt == nil
    }

    private var showsDestinationIdentification: Bool {
        destinationReporting.requiresIdentification(hasIdentification: flight.destinationIdentifiedAt != nil)
    }

    // Retain the existing report-area footprint without a second interactive action.
    private var reservedSecondaryReportSpace: some View {
        Color.clear.frame(height: 44).accessibilityHidden(true)
    }

    private var departureIdentifiedLabel: some View {
        Text("Departure point identified")
            .font(.caption.weight(.semibold))
            .accessibilityIdentifier("departure-point-identified")
    }

    private var identifyDestinationTitle: LocalizedStringKey {
        flight.activePartwayDeparture == nil ? "Report destination identified" : "Identify departure point"
    }

    private var reachDestinationTitle: LocalizedStringKey {
        flight.activePartwayDeparture == nil ? "Report destination reached" : "Report reached"
    }

    @ViewBuilder
    private var compactDestinationAction: some View {
        switch navigationPresentationState {
        case .ready:
            compactPrimaryAction("Start leg", action: onStartLeg)
                .accessibilityHint("Starts timing the current navigation leg")
                .accessibilityIdentifier("start-leg")
                .disabled(isRecordingCommitInFlight)
        case .active where showsDestinationIdentification:
            destinationReportButton(identifyDestinationTitle, isIdentification: true, isCompact: usesAlignedPhoneActions) {
                selectedMapCallout = nil
                onIdentifyDestination()
            }
            .accessibilityHint("Records identifying the current destination without changing the active leg")
            .accessibilityIdentifier("waypoint-identified")
        case .active:
            if flight.activePartwayDeparture != nil && flight.destinationIdentifiedAt != nil {
                if usesAlignedPhoneActions {
                    departureIdentifiedLabel
                        .frame(minHeight: 18, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    departureIdentifiedLabel
                }
            }
            destinationReportButton(reachDestinationTitle, isCompact: usesAlignedPhoneActions) {
                onWaypointReached(cockpitRestoration)
            }
            .accessibilityHint("Records reaching this waypoint and advances the navigation plan")
            .accessibilityIdentifier("waypoint-reached")
        case .completed:
            if offersFlightSummary {
                compactPrimaryAction("View Flight Summary", action: onViewFlightSummary)
                    .accessibilityIdentifier("view-flight-summary")
                if offersContinuation {
                    Button(action: onContinueFlight) {
                        Text("Continue This Flight").frame(minHeight: 50)
                    }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("continue-this-flight")
                }
            } else if isNavigationCompletionCommitted {
                Text(isFlightEnded ? "Flight completed · Recording ended" : "Navigation complete · Recording continues")
                    .font(usesAlignedPhoneActions ? .subheadline.weight(.semibold) : .headline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: usesAlignedPhoneActions ? 52 : 50)
                    .accessibilityIdentifier("navigation-complete-committed")
            } else {
                compactPrimaryAction("Navigation complete", action: onNavigationComplete)
                    .accessibilityHint("Commits navigation completion while recording continues")
                    .accessibilityIdentifier("navigation-complete")
            }
        }
    }

    private func compactPrimaryAction(
        _ title: LocalizedStringKey,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(usesAlignedPhoneActions ? .subheadline.weight(.semibold) : .headline)
                .multilineTextAlignment(usesAlignedPhoneActions ? .center : .leading)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: usesAlignedPhoneActions ? 52 : 58)
                .frame(maxHeight: usesAlignedPhoneActions ? .infinity : nil)
                .background(
                    Color(uiColor: visualStyle.primaryActionColor),
                    in: RoundedRectangle(cornerRadius: 14)
                )
        }
        .buttonStyle(.plain)
    }

    private var compactHeadingInstrument: some View {
        Button {
            showsHeadingCommitConfirmation = false
            onCollapseChecklist()
            onOpenPilotHeading(importedHeadingDegrees)
        } label: {
            compactInstrument(
                label: "Operational heading",
                value: Self.heading(activeHeadingState?.operationalDegrees ?? importedHeadingDegrees),
                detail: headingProvenance,
                identifier: "cockpit-heading"
            )
        }
        .buttonStyle(.plain)
        .disabled(navigationPresentationState != .active)
        .accessibilityLabel("Operational heading, \(Self.heading(activeHeadingState?.operationalDegrees ?? importedHeadingDegrees)), \(headingProvenance)")
        .accessibilityHint("Opens the magnetic heading editor")
        .accessibilityIdentifier("cockpit-heading")
    }

    @ViewBuilder
    private var compactTimerInstrument: some View {
        if flight.legState == .active, let legStartedAt = flight.legStartedAt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let elapsed = Self.duration(max(0, Int((amendmentDisplayDate ?? context.date).timeIntervalSince(legStartedAt))))
                compactInstrument(
                    label: "Leg timer",
                    value: elapsed,
                    detail: activeTimerDetail,
                    identifier: "cockpit-time"
                )
                .accessibilityLabel("Leg timer, \(elapsed), \(activeTimerDetail)")
            }
        } else {
            let value = showsStoppedAmendedTimer ? completedLegDurationText : flight.legState == .ready ? "00:00" : "–:––"
            compactInstrument(label: "Leg timer", value: value,
                              detail: readyTimerDetail, identifier: "cockpit-time")
        }
    }

    private func compactInstrument(
        label: String,
        value: String,
        detail: String,
        identifier: String,
        cue: String? = nil,
        accessibilityValue: String? = nil,
        emphasizesValue: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            Text(value)
                .font(.headline)
                .monospacedDigit()
                .foregroundStyle(emphasizesValue ? Self.cueAmber : .primary)
                .padding(.horizontal, emphasizesValue && accessibilityReduceMotion ? 4 : 0)
                .background(
                    emphasizesValue && accessibilityReduceMotion ? Self.cueAmber.opacity(0.16) : .clear,
                    in: Capsule()
                )
                .cuePulse(
                    active: emphasizesValue && !accessibilityReduceMotion,
                    scale: 1.06
                )
                .lineLimit(1)
            HStack(spacing: 4) {
                Text(detail).foregroundStyle(.secondary)
                if let cue {
                    Text(cue).fontWeight(.semibold).foregroundStyle(Self.cueAmber)
                }
            }
            .font(.caption2)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityValue(accessibilityValue ?? "")
        .accessibilityIdentifier(identifier)
    }

    private var compactImmediateFrequencies: some View {
        HStack(spacing: 8) {
            ForEach(0..<2, id: \.self) { index in
                let cue = immediateFrequencyCue(at: index)
                Button {
                    cockpitPresentationState.setFrequencyPlanPresented(true)
                } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(index == 0 ? "Planned now" : "Planned next")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(immediateFrequencyValue(cue, ifMissing: "None in imported plan"))
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                    .padding(.horizontal, 8)
                    .background(immediateFrequencyBackground(cue), in: RoundedRectangle(cornerRadius: 10))
                    .cuePulse(
                        active: isImmediateFrequencyEmphasized(cue) && !accessibilityReduceMotion,
                        scale: 1.04
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(immediateFrequencyAccessibilityLabel(cue, index: index))
                .accessibilityHint("Opens the complete imported frequency plan")
                .accessibilityIdentifier(index == 0 ? "planned-now" : "planned-next")
            }
        }
    }

    private var compactSummaryButtons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                compactHeadingButton
                compactSummary("ALT \(Self.feet(data.initialAltitudeFeetMsl)) ft", identifier: "cockpit-altitude")
                compactFrequencyButton
            }
            VStack(spacing: 8) {
                compactHeadingButton
                compactSummary("ALTITUDE \(Self.feet(data.initialAltitudeFeetMsl)) ft", identifier: "cockpit-altitude")
                compactFrequencyButton
            }
        }
    }

    private var compactOperationalSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            compactHeadingButton
            compactSummary(
                "NEXT ETA \(Self.duration(data.legDurationSeconds))",
                identifier: "cockpit-eta"
            )
            compactSummary("ALTITUDE \(Self.feet(data.initialAltitudeFeetMsl)) ft", identifier: "cockpit-altitude")
            compactFrequencyButton
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }

    private var compactHeadingButton: some View {
        Button {
            showsHeadingCommitConfirmation = false
            onCollapseChecklist()
            onOpenPilotHeading(importedHeadingDegrees)
        } label: {
            Text("HEADING \(Self.heading(activeHeadingState?.operationalDegrees ?? importedHeadingDegrees))")
                .font(.subheadline.weight(.bold))
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.plain)
        .disabled(navigationPresentationState != .active)
        .accessibilityLabel("Magnetic heading, \(Self.heading(activeHeadingState?.operationalDegrees ?? importedHeadingDegrees))")
        .accessibilityHint("Opens the magnetic heading editor")
        .accessibilityIdentifier("cockpit-heading")
    }

    private var compactFrequencyButton: some View {
        Button {
            showsCompactFrequencies.toggle()
        } label: {
            Text("FREQUENCIES \(orderedFrequencies.count) \(showsCompactFrequencies ? "▴" : "▾")")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.tint)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Planned frequencies")
        .accessibilityValue(showsCompactFrequencies ? "Expanded" : "Collapsed, \(orderedFrequencies.count) frequencies")
        .accessibilityHint(showsCompactFrequencies ? "Collapses planned frequencies" : "Shows planned frequencies")
        .accessibilityIdentifier("compact-frequencies")
    }

    private func compactSummary(_ label: String, identifier: String) -> some View {
        Text(label)
            .font(.subheadline.weight(.bold))
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .accessibilityIdentifier(identifier)
    }

    @ViewBuilder
    private var portraitTimerMetric: some View {
        if flight.legState == .active, let legStartedAt = flight.legStartedAt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                readyInstrumentCard(
                    title: "LEG TIMER",
                    value: Self.duration(max(0, Int((amendmentDisplayDate ?? context.date).timeIntervalSince(legStartedAt)))),
                    detail: activeTimerDetail,
                    valueColor: Color(.systemTeal),
                    accessibilityIdentifier: "cockpit-time",
                    highlighted: true
                )
            }
        } else {
            readyTimerMetric
        }
    }

    private var readyHeadingMetric: some View {
        Button {
            showsHeadingCommitConfirmation = false
            onCollapseChecklist()
            onOpenPilotHeading(importedHeadingDegrees)
        } label: {
            readyInstrumentCard(
                title: activeHeadingState?.committedDegrees == nil
                    ? (data.magneticHeadingDegrees == nil ? "PLANNED COURSE" : "PLANNED HEADING")
                    : "REVISED HEADING",
                value: Self.heading(activeHeadingState?.operationalDegrees ?? importedHeadingDegrees),
                detail: activeHeadingState?.committedDegrees == nil
                    ? (activeHeadingState?.isEditing == true
                        ? "Operational until Commit"
                        : plannedHeadingProvenance)
                    : "Baseline \(Self.heading(activeHeadingState?.baselineDegrees ?? importedHeadingDegrees)) · magnetic",
                valueColor: Color(uiColor: visualStyle.currentLegAccentColor),
                accessibilityIdentifier: "cockpit-heading",
                highlighted: true,
                highlightColor: activeHeadingState?.committedDegrees == nil ? Color(.systemBlue) : Color(.systemGreen)
            )
        }
        .buttonStyle(.plain)
        .disabled(navigationPresentationState != .active)
        .accessibilityLabel(
            activeHeadingState?.committedDegrees == nil
                ? "\(data.magneticHeadingDegrees == nil ? "PLANNED COURSE" : "PLANNED HEADING"), \(Self.heading(importedHeadingDegrees)), \(plannedHeadingProvenance)"
                : "REVISED HEADING, \(Self.heading(activeHeadingState?.operationalDegrees ?? importedHeadingDegrees)), Pilot-revised · magnetic"
        )
        .accessibilityHint(flight.legState == .active ? "Opens the magnetic heading editor" : "Available while the leg is active")
        .accessibilityIdentifier("cockpit-heading")
    }

    private var plannedHeadingProvenance: String {
        if flight.amendmentLeg != nil { return String(localized: "Confirmed heading · magnetic") }
        return data.magneticHeadingDegrees == nil
            ? String(localized: "No-wind course · magnetic")
            : String(localized: "Planned-wind heading · magnetic")
    }

    private var activeHeadingState: Flight.PilotHeadingState? {
        guard flight.legIDs.indices.contains(flight.activeLegIndex) else { return nil }
        return flight.pilotHeadingState(for: flight.legIDs[flight.activeLegIndex])
    }

    private var importedHeadingDegrees: Int {
        Int((data.magneticHeadingDegrees ?? data.magneticCourseDegrees).rounded())
    }

    private func headingEditor(state: Flight.PilotHeadingState) -> some View {
        GeometryReader { geometry in
            let tight = horizontalSizeClass == .compact || geometry.size.width > geometry.size.height
            VStack(alignment: .leading, spacing: 12) {
                Text("Revise heading").font(.title3.weight(.semibold))
                Text("Pilot-authored · magnetic").font(.footnote).foregroundStyle(NavigationInputPalette.secondary)
                HStack {
                    Text(flight.amendmentLeg == nil ? "Imported baseline" : "Confirmed baseline")
                    Spacer()
                    Text(Self.heading(state.baselineDegrees)).monospacedDigit()
                }
                .font(.body)
                HeadingInputSection(
                    heading: state.draftDegrees, indexColor: RouteAmendmentPanelStyle.reference, showsTitle: !tight,
                    automationIdentifier: "heading-draft"
                ) { degrees in
                    guard flight.legIDs.indices.contains(flight.activeLegIndex) else { return }
                    onSelectPilotHeading(flight.id, flight.legIDs[flight.activeLegIndex], degrees)
                }
                .id(flight.id.uuidString + flight.legIDs[flight.activeLegIndex].uuidString)
                FlightActionButton {
                    onCommitPilotHeading()
                    showsHeadingCommitConfirmation = true
                } label: { Text("Commit revised heading") }
                .accessibilityIdentifier("commit-heading")
                FlightActionButton(emphasis: .secondary, action: onCancelPilotHeading) { Text("Cancel") }
                    .accessibilityIdentifier("cancel-heading")
                if !tight {
                    Text("Cancel keeps the earlier operational value.")
                        .font(.footnote).foregroundStyle(NavigationInputPalette.secondary)
                }
            }
            .tint(Color(uiColor: visualStyle.primaryActionColor))
            .padding(16)
            .frame(width: min(390, geometry.size.width - 12))
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 18))
            .shadow(color: .black.opacity(0.2), radius: 11, y: 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: horizontalSizeClass == .compact ? .top : .topTrailing)
            .padding(.top, horizontalSizeClass == .compact ? 62 : 96)
            .padding(.trailing, horizontalSizeClass == .compact ? 0 : 20)
        }
    }

    private static func heading(_ degrees: Int) -> String {
        String(format: "%03d°", Flight.normalizedHeading(degrees))
    }

    private var readyTimerMetric: some View {
        readyInstrumentCard(
            title: "LEG TIMER",
            value: showsStoppedAmendedTimer ? completedLegDurationText : showsUntimedAmendedLeg ? "00:00" : "–:––",
            detail: readyTimerDetail,
            valueColor: Color(.systemTeal),
            accessibilityIdentifier: "cockpit-time",
            highlighted: true
        )
    }

    private var activeTimerDetail: String {
        if case .automaticSuccessor(let waypoint) = progressionNotice {
            return "Started at \(waypoint) reach"
        }
        return "Elapsed from leg start"
    }

    private var showsUntimedAmendedLeg: Bool {
        flight.legState == .ready && (flight.amendmentLeg != nil || flight.isFirstRetainedLeg)
    }

    private var showsStoppedAmendedTimer: Bool {
        flight.legState == .completed && flight.activatedRouteAmendment != nil
    }

    private var readyTimerDetail: String {
        if showsStoppedAmendedTimer { return "Stopped at final arrival" }
        if showsUntimedAmendedLeg { return "Not started" }
        if case .manualSuccessor = progressionNotice {
            return "Starts when Start next leg is pressed"
        }
        return "Starts when Start Leg is pressed"
    }

    private var readyETAMetric: some View {
        let target = mapPresentation.destinationTarget
        return Button {
            selectTimingTarget(target.id)
        } label: {
            readyInstrumentCard(
                title: "NEXT ETA · \(data.destination.uppercased())",
                value: Self.duration(target.committedETASeconds ?? target.plannedElapsedSeconds),
                detail: target.committedETASeconds == nil ? "Planned · elapsed from leg start" : "Revised · elapsed",
                valueColor: .primary,
                accessibilityIdentifier: "cockpit-eta"
            )
        }
        .buttonStyle(.plain)
        .disabled(navigationPresentationState != .active)
        .accessibilityIdentifier("cockpit-eta")
    }

    private var readyAltitudeMetric: some View {
        let currentAltitude = operationalCues?.currentAltitude.value ?? data.initialAltitudeFeetMsl
        let nextAltitude = operationalCues?.nextAltitude
        let displayedTransition = containsAltitudeEmphasis
            ? operationalCues?.dueAltitude
            : nextAltitude
        let transitionStatus = containsAltitudeEmphasis ? "DUE" : "NEXT"
        return readyInstrumentCard(
            title: "TARGET ALTITUDE",
            value: "\(Self.feet(currentAltitude)) ft",
            detail: "Current planned · MSL",
            valueColor: containsAltitudeEmphasis ? Self.cueAmber : .primary,
            accessibilityIdentifier: "cockpit-altitude",
            trailingTitle: displayedTransition.map {
                "\($0.direction == .up ? "↑" : "↓") \(Self.feet($0.target.value)) \(transitionStatus)"
            },
            accessibilityValue: operationalCues?.altitudeAccessibilityDescription,
            emphasized: containsAltitudeEmphasis
        )
    }

    private func readyInstrumentCard(
        title: String,
        value: String,
        detail: String,
        valueColor: Color,
        accessibilityIdentifier: String,
        highlighted: Bool = false,
        highlightColor: Color = Color(.systemTeal),
        trailingTitle: String? = nil,
        accessibilityValue: String? = nil,
        emphasized: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(title)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 2)
                if let trailingTitle {
                    Text(trailingTitle)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Self.cueAmber)
                        .padding(.horizontal, emphasized && accessibilityReduceMotion ? 5 : 0)
                        .padding(.vertical, emphasized && accessibilityReduceMotion ? 2 : 0)
                        .background(
                            emphasized && accessibilityReduceMotion ? Self.cueAmber.opacity(0.16) : .clear,
                            in: Capsule()
                        )
                        .cuePulse(
                            active: emphasized && !accessibilityReduceMotion,
                            scale: 1.08
                        )
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Text(value)
                .font(.title2.weight(.bold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .padding(.horizontal, emphasized && accessibilityReduceMotion ? 5 : 0)
                .padding(.vertical, emphasized && accessibilityReduceMotion ? 2 : 0)
                .background(
                    emphasized && accessibilityReduceMotion ? Self.cueAmber.opacity(0.16) : .clear,
                    in: Capsule()
                )
                .cuePulse(
                    active: emphasized && !accessibilityReduceMotion,
                    scale: 1.08
                )
                .lineLimit(1)
            Text(detail)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .id(detail)
        }
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .padding(10)
        .background(
            highlighted ? highlightColor.opacity(0.12) : Color(.secondarySystemBackground),
            in: RoundedRectangle(cornerRadius: 14)
        )
        .overlay {
            if highlighted {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(highlightColor.opacity(0.75), lineWidth: 2)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(accessibilityValue ?? "")
        .accessibilityIdentifier(accessibilityIdentifier)
    }

    private var readyFrequencyRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PLANNED FREQUENCIES")
                .font(.caption2.weight(.bold))
                .tracking(0.7)
                .foregroundStyle(.secondary)

            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(orderedFrequencyCues) { readyFrequencyCard($0) }
                        if orderedFrequencies.isEmpty {
                            Text("No planned frequencies")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 12)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .onChange(of: currentFrequencyID, initial: true) { _, frequencyID in
                    centerFrequency(frequencyID, using: proxy)
                }
            }
        }
        .accessibilityIdentifier("planned-frequencies")
        .accessibilitySortPriority(60)
    }

    private var fixedImmediateFrequencyRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Planned frequencies")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("planned-frequencies")
                Spacer()
                Button("Frequency plan ›") {
                    cockpitPresentationState.setFrequencyPlanPresented(true)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .accessibilityIdentifier("open-frequency-plan")
            }
            .font(.caption)
            HStack(spacing: 8) {
                ForEach(0..<2, id: \.self) { index in
                    immediateFrequencyCard(immediateFrequencyCue(at: index), index: index)
                        .frame(width: 190)
                }
            }
        }
    }

    private var fixedImmediateFrequencyColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Planned frequencies")
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(0..<2, id: \.self) { index in
                immediateFrequencyCard(immediateFrequencyCue(at: index), index: index)
            }
        }
        .accessibilityIdentifier("planned-frequencies")
    }

    private func immediateFrequencyCard(
        _ cue: CockpitOperationalCueState.FrequencyCue?,
        index: Int
    ) -> some View {
        let sequence = immediateFrequencyStateLabel(at: index)
        return VStack(alignment: .leading, spacing: 3) {
            Text(sequence)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(immediateFrequencyValue(
                cue, ifMissing: operationalCues == nil ? "None in imported plan" : "None later in plan"
            ))
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if let due = operationalCues?.communicationPlan.compactEntries.indices.contains(index) == true
                ? operationalCues?.communicationPlan.compactEntries[index].dueContext
                : nil {
                Text(due)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
        .background(immediateFrequencyBackground(cue), in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            if isImmediateFrequencyEmphasized(cue) && accessibilityReduceMotion {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Self.cueGreen, lineWidth: 3)
            }
        }
        .cuePulse(
            active: isImmediateFrequencyEmphasized(cue) && !accessibilityReduceMotion,
            scale: 1.04
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(immediateFrequencyAccessibilityLabel(cue, index: index))
        .accessibilityIdentifier(index == 0 ? "planned-now" : "planned-next")
    }

    private func immediateFrequencyValue(
        _ cue: CockpitOperationalCueState.FrequencyCue?, ifMissing: String
    ) -> String {
        guard let cue else { return ifMissing }
        let frequency = String(localized: "\(Self.frequency(cue.frequency.frequencyMHz)) MHz")
        if flight.amendmentLeg != nil { return frequency }
        return "\(cue.frequency.service) · \(frequency)"
    }

    private func immediateFrequencyCue(at index: Int) -> CockpitOperationalCueState.FrequencyCue? {
        if let entries = operationalCues?.communicationPlan.compactEntries,
           entries.indices.contains(index) {
            let entry = entries[index]
            let status: CockpitOperationalCueState.FrequencyCue.Status = switch entry.state {
            case .current, .departurePlan: .current
            case .next: .next
            case .atStart, .later, .past, .arrival: .other
            }
            return CockpitOperationalCueState.FrequencyCue(
                frequency: .init(
                    id: entry.id,
                    phases: [entry.phase],
                    service: entry.service,
                    serviceType: entry.role ?? Self.phaseAbbreviation(entry.phase),
                    frequencyMHz: entry.frequencyMHz,
                    source: .route
                ),
                status: status
            )
        }
        guard let operationalCues else {
            guard data.displayFrequencies.indices.contains(index) else { return nil }
            return CockpitOperationalCueState.FrequencyCue(
                frequency: data.displayFrequencies[index],
                status: index == 0 ? .current : .next
            )
        }
        let presentation = CockpitConsoleCuePresentation(
            cues: operationalCues,
            emphasizedEvents: emphasizedCueEvents
        )
        guard presentation.immediateFrequencyCues.indices.contains(index) else { return nil }
        return presentation.immediateFrequencyCues[index]
    }

    private func immediateFrequencyAccessibilityLabel(
        _ cue: CockpitOperationalCueState.FrequencyCue?,
        index: Int
    ) -> String {
        let sequence = immediateFrequencyStateLabel(at: index)
        guard let cue else { return "\(sequence), none in imported plan" }
        let due: String? = if let entries = operationalCues?.communicationPlan.compactEntries,
                              entries.indices.contains(index) {
            entries[index].dueContext
        } else {
            nil
        }
        return "\(sequence), \(cue.frequency.service), \(Self.frequency(cue.frequency.frequencyMHz)) megahertz\(due.map { ", \($0)" } ?? "")"
    }

    private func immediateFrequencyStateLabel(at index: Int) -> String {
        guard let entries = operationalCues?.communicationPlan.compactEntries,
              entries.indices.contains(index) else {
            return index == 0 ? "Planned now" : "Planned next"
        }
        switch entries[index].state {
        case .departurePlan: return "Departure plan"
        case .atStart: return "Planned at start"
        case .current: return "Planned now"
        case .next: return "Planned next"
        case .later: return "Planned later"
        case .past: return "Planned history"
        case .arrival: return "Planned after navigation"
        }
    }

    private func immediateFrequencyBackground(
        _ cue: CockpitOperationalCueState.FrequencyCue?
    ) -> Color {
        switch cue?.status {
        case .current: Self.cueGreenBackground
        case .next: Self.cueAmberBackground
        case .other, nil: Color(.secondarySystemBackground)
        }
    }

    private func isImmediateFrequencyEmphasized(
        _ cue: CockpitOperationalCueState.FrequencyCue?
    ) -> Bool {
        cue?.status == .current && containsFrequencyEmphasis
    }

    private func readyFrequencyCard(_ cue: CockpitOperationalCueState.FrequencyCue) -> some View {
        let frequency = cue.frequency
        let communicationEntry = operationalCues?.communicationPlan.compactEntries.first { $0.id == cue.id }
        let isEmphasized = cue.status == .current && containsFrequencyEmphasis
        return VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(frequency.service) · \(frequency.serviceType)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                if let statusLabel = communicationEntry.map({ stateLabel(for: $0.state).uppercased() }) ?? cue.statusLabel {
                    Text(statusLabel)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(cueForeground(for: cue.status))
                }
            }
            Text("\(Self.frequency(frequency.frequencyMHz)) MHz")
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(cueForeground(for: cue.status))
            Text(frequency.phases.map(Self.phaseAbbreviation).joined(separator: " → "))
                .font(.caption2)
                .foregroundStyle(.secondary)
            if let dueContext = communicationEntry?.dueContext {
                Text(dueContext)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minWidth: 176, alignment: .leading)
        .background(cueBackground(for: cue.status), in: RoundedRectangle(cornerRadius: 13))
        .overlay {
            RoundedRectangle(cornerRadius: 13)
                .stroke(
                    cueBorder(for: cue.status),
                    lineWidth: isEmphasized && accessibilityReduceMotion ? 4 : (cue.status == .other ? 1 : 2)
                )
        }
        .cuePulse(
            active: isEmphasized && !accessibilityReduceMotion,
            scale: 1.04
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(cue.accessibilityDescription)
        .accessibilityValue(cue.statusLabel?.lowercased() ?? "planned")
        .accessibilityIdentifier("frequency-\(frequency.id)")
    }

    private func stateLabel(for state: CockpitOperationalCueState.CommunicationPlan.Entry.State) -> String {
        switch state {
        case .departurePlan: "Departure plan"
        case .atStart: "Planned at start"
        case .current: "Planned now"
        case .next: "Planned next"
        case .later: "Planned later"
        case .past: "Planned history"
        case .arrival: "Planned after navigation"
        }
    }

    private var readyStartRow: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 5) {
                Text("LEG START · \(data.origin) → \(data.destination)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(previousLegSummary == nil
                    ? "Confirm planned values before beginning."
                    : "The previous leg is complete. Review the successor before starting.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(previousLegSummary == nil
                    ? "Timing starts only after this action."
                    : "This leg remains untimed until Start Leg.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onStartLeg) {
                Label("Start Leg", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(uiColor: visualStyle.primaryActionColor))
            .frame(maxWidth: 350)
            .accessibilityHint("Starts timing the current navigation leg")
            .accessibilityIdentifier("start-leg")
            .disabled(isRecordingCommitInFlight)
        }
    }

    @ViewBuilder
    private var portraitActionRow: some View {
        switch navigationPresentationState {
        case .ready:
            readyStartRow
        case .active:
            positionCheckAndProgressionControls
                .frame(maxWidth: .infinity)
        case .completed:
            HStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("FLIGHT COMPLETE")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text("Final arrival reached at \(completedLegDurationText).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("No successor leg or timer is started.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                positionCheckAndProgressionControls
                    .frame(maxWidth: 350)
            }
        }
    }

    private var legStatusText: String {
        switch navigationPresentationState {
        case .ready:
            previousLegSummary == nil || flight.amendmentLeg != nil || flight.isFirstRetainedLeg ? "READY" : "READY · SUCCESSOR TRACK-UP"
        case .active:
            flight.destinationIdentifiedAt == nil || flight.activePartwayDeparture != nil ? "ACTIVE" : "ACTIVE · DESTINATION IDENTIFIED"
        case .completed:
            "COMPLETE"
        }
    }

    private var showsLegRouteInHeader: Bool {
        switch navigationPresentationState {
        case .ready:
            previousLegSummary == nil || flight.amendmentLeg != nil || flight.isFirstRetainedLeg
        case .active:
            flight.destinationIdentifiedAt == nil || flight.activePartwayDeparture != nil
                || flight.amendmentLeg != nil || flight.isFirstRetainedLeg
        case .completed:
            false
        }
    }

    private var arrivalPrimaryGuidance: String {
        guard let identifiedAt = flight.destinationIdentifiedAt,
              let startedAt = flight.legStartedAt else {
            return "Identify the waypoint when it is positively recognized."
        }
        let elapsedSeconds = max(0, Int(identifiedAt.timeIntervalSince(startedAt).rounded()))
        return "Destination identified at \(Self.duration(elapsedSeconds)). Leg timing continues."
    }

    private var arrivalSecondaryGuidance: String {
        flight.destinationIdentifiedAt == nil
            ? "The active leg continues until you record reaching it."
            : "ETA revisions remain available until reach."
    }

    private var completedLegDurationText: String {
        guard let timing = flight.legTimings.first(where: { $0.legIndex == flight.activeLegIndex }),
              let duration = timing.actualElapsedDuration else { return "–:––" }
        return Self.duration(max(0, Int(duration.rounded())))
    }

    private var landscapeControlPanel: some View {
        ViewThatFits(in: .vertical) {
            VStack(alignment: .leading, spacing: 12) {
                landscapeInstrumentsAndFrequencies
                Divider()
                positionCheckAndProgressionControls
            }
            VStack(alignment: .leading, spacing: 12) {
                // Keep reporting and Position Check available while the reminder
                // reduces height. Instruments/frequencies retain their own viewport.
                ScrollView {
                    landscapeInstrumentsAndFrequencies
                }
                .accessibilityIdentifier("landscape-console-instruments")
                Divider()
                positionCheckAndProgressionControls
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 18)
        .background(Color(.systemBackground)).overlay(alignment: .leading) { Divider() }
    }

    private var landscapeInstrumentsAndFrequencies: some View {
        VStack(alignment: .leading, spacing: 12) {
            activeLegInstrumentsHeader
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                readyHeadingMetric
                portraitTimerMetric
                readyETAMetric
                readyAltitudeMetric
            }
            Divider()
            fixedImmediateFrequencyColumn
            Button("Frequency plan ›") {
                cockpitPresentationState.setFrequencyPlanPresented(true)
            }
            .font(.caption)
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
            .accessibilityIdentifier("open-frequency-plan")
        }
    }

    private var headingMetric: some View {
        Button {
            showsHeadingCommitConfirmation = false
            onOpenPilotHeading(importedHeadingDegrees)
        } label: {
            VStack(spacing: 3) {
            Text(activeHeadingState?.committedDegrees == nil
                ? (data.magneticHeadingDegrees == nil ? "COURSE · MAGNETIC" : "HEADING · MAGNETIC")
                : "REVISED HEADING · MAGNETIC")
                .font(.caption.weight(.semibold)).tracking(0.8).foregroundStyle(.secondary)
            Text(Self.heading(activeHeadingState?.operationalDegrees ?? importedHeadingDegrees))
                .font(.system(size: 30, weight: .semibold, design: .rounded)).monospacedDigit().lineLimit(1)
            if let state = activeHeadingState, state.committedDegrees != nil {
                Text("Baseline \(Self.heading(state.baselineDegrees)) · pilot-revised")
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
            } else if data.magneticHeadingDegrees == nil {
                Text("Saved course · No planned heading")
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
            } else {
                Text("COURSE \(CockpitPresentationFormatter.aviationDegrees(data.magneticCourseDegrees))")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).monospacedDigit().lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .disabled(navigationPresentationState != .active)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(activeHeadingState?.committedDegrees == nil
            ? "Planned magnetic heading, \(Self.heading(importedHeadingDegrees))"
            : "Pilot-revised magnetic heading, \(Self.heading(activeHeadingState?.operationalDegrees ?? importedHeadingDegrees))")
        .accessibilityIdentifier("cockpit-heading")
    }

    private var timeMetric: some View {
        CockpitTimeMetric(
            plannedDurationSeconds: mapPresentation.currentETATarget.committedETASeconds == nil
                ? data.legDurationSeconds
                : mapPresentation.currentETATarget.plannedElapsedSeconds,
            operationalETASeconds: mapPresentation.currentETATarget.committedETASeconds,
            legStartedAt: flight.legState == .active ? flight.legStartedAt : nil
        )
    }

    private var altitudeMetric: some View {
        VStack(spacing: 3) {
            Text("ALTITUDE").font(.caption.weight(.semibold)).tracking(1).foregroundStyle(.secondary)
            Text("\(Self.feet(data.initialAltitudeFeetMsl)) ft")
                .font(.system(size: 30, weight: .semibold, design: .rounded)).monospacedDigit().lineLimit(1)
            Text("Initial planned · MSL").font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity).accessibilityElement(children: .combine).accessibilityIdentifier("cockpit-altitude")
    }

    private var orderedFrequencies: [CockpitPresentationData.DisplayFrequency] {
        data.displayFrequencies
    }

    private var orderedFrequencyCues: [CockpitOperationalCueState.FrequencyCue] {
        if let entries = operationalCues?.communicationPlan.compactEntries, !entries.isEmpty {
            return entries.map { entry in
                let status: CockpitOperationalCueState.FrequencyCue.Status = switch entry.state {
                case .current, .departurePlan: .current
                case .next: .next
                case .atStart, .later, .past, .arrival: .other
                }
                return .init(
                    frequency: .init(
                        id: entry.id,
                        phases: [entry.phase],
                        service: entry.service,
                        serviceType: entry.role ?? Self.phaseAbbreviation(entry.phase),
                        frequencyMHz: entry.frequencyMHz,
                        source: .route
                    ),
                    status: status
                )
            }
        }
        return operationalCues?.frequencies ?? orderedFrequencies.map {
            CockpitOperationalCueState.FrequencyCue(frequency: $0, status: .other)
        }
    }

    private var currentFrequencyID: String? {
        orderedFrequencyCues.first(where: { $0.status == .current })?.id
    }

    private var frequencyRow: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 18) {
                    Text("PLANNED FREQUENCIES").font(.caption2.weight(.bold)).tracking(0.7).foregroundStyle(.secondary)
                    ForEach(orderedFrequencyCues) { frequencyValue($0) }
                    if orderedFrequencies.isEmpty { Text("None").font(.caption).foregroundStyle(.secondary) }
                    Text("Imported plan · receiver state unknown")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollIndicators(.hidden).frame(minHeight: 30).padding(.horizontal, 10)
            .overlay(alignment: .top) { Divider() }.overlay(alignment: .bottom) { Divider() }
            .onChange(of: currentFrequencyID, initial: true) { _, frequencyID in
                centerFrequency(frequencyID, using: proxy)
            }
        }
    }

    private func centerFrequency(_ frequencyID: String?, using proxy: ScrollViewProxy) {
        guard let frequencyID else { return }
        withAnimation(.easeInOut(duration: 0.35)) {
            proxy.scrollTo(frequencyID, anchor: .center)
        }
    }

    private var frequencyColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("PLANNED FREQUENCIES").font(.caption2.weight(.bold)).tracking(0.7).foregroundStyle(.secondary)
                Spacer()
                Text("Imported plan · receiver state unknown")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(orderedFrequencyCues) { frequencyValue($0) }
                    if orderedFrequencies.isEmpty { Text("None").font(.caption).foregroundStyle(.secondary) }
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("planned-frequencies")
    }

    private func frequencyValue(_ cue: CockpitOperationalCueState.FrequencyCue) -> some View {
        readyFrequencyCard(cue)
    }

    private var containsFrequencyEmphasis: Bool {
        emphasizedCueEvents.contains { if case .frequency = $0 { true } else { false } }
    }

    private var containsAltitudeEmphasis: Bool {
        emphasizedCueEvents.contains { if case .altitude = $0 { true } else { false } }
    }

    private func cueForeground(for status: CockpitOperationalCueState.FrequencyCue.Status) -> Color {
        switch status {
        case .current: Self.cueGreen
        case .next: Self.cueAmber
        case .other: .primary
        }
    }

    private func cueBackground(for status: CockpitOperationalCueState.FrequencyCue.Status) -> Color {
        switch status {
        case .current: Self.cueGreenBackground
        case .next: Self.cueAmberBackground
        case .other: Color(.secondarySystemBackground)
        }
    }

    private func cueBorder(for status: CockpitOperationalCueState.FrequencyCue.Status) -> Color {
        switch status {
        case .current: Self.cueGreen
        case .next: Self.cueAmber
        case .other: Color(.separator)
        }
    }

    private static let cueGreen = Color(red: 10 / 255, green: 122 / 255, blue: 74 / 255)
    private static let cueGreenBackground = Color(red: 222 / 255, green: 247 / 255, blue: 232 / 255)
    private static let cueAmber = Color(red: 176 / 255, green: 80 / 255, blue: 0 / 255)
    private static let cueAmberBackground = Color(red: 255 / 255, green: 240 / 255, blue: 209 / 255)

    @ViewBuilder
    private var portraitPositionCheckAndDestinationActions: some View {
        if let positionCheck {
            HStack(alignment: .top, spacing: 12) {
                PositionCheckControl(
                    presentation: positionCheck,
                    onAction: handlePositionCheckAction
                )
                .frame(width: 174)
                .padding(.top, 24)

                portraitDestinationActions
                    .frame(maxWidth: .infinity)
            }
        } else {
            portraitDestinationActions
        }
    }

    private var portraitDestinationActions: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Destination · \(data.destination)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(height: 16, alignment: .leading)

            switch navigationPresentationState {
            case .ready:
                portraitPrimaryAction("Start leg", action: onStartLeg)
                    .accessibilityHint("Starts timing the current navigation leg")
                    .accessibilityIdentifier("start-leg")
                    .disabled(isRecordingCommitInFlight)

                Color.clear.frame(height: 22).accessibilityHidden(true)
            case .active where showsDestinationIdentification:
                destinationReportButton(identifyDestinationTitle, isIdentification: true) {
                    selectedMapCallout = nil
                    onIdentifyDestination()
                }
                .accessibilityHint("Records identifying the current destination without changing the active leg")
                .accessibilityIdentifier("waypoint-identified")

                if usesUnidentifiedDestinationLayout {
                    reservedSecondaryReportSpace
                }
            case .active:
                if flight.activePartwayDeparture != nil && flight.destinationIdentifiedAt != nil { departureIdentifiedLabel }
                destinationReportButton(reachDestinationTitle) {
                    onWaypointReached(cockpitRestoration)
                }
                .accessibilityHint("Records reaching this waypoint and advances the navigation plan")
                .accessibilityIdentifier("waypoint-reached")

                Color.clear
                    .frame(height: 22)
                    .accessibilityHidden(true)
            case .completed:
                waypointReachedButton
            }
        }
        .frame(height: offersFlightSummary && offersContinuation ? 166 : 134, alignment: .top)
    }

    private func portraitPrimaryAction(
        _ title: LocalizedStringKey,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 58)
                .background(
                    Color(uiColor: visualStyle.primaryActionColor),
                    in: RoundedRectangle(cornerRadius: 14)
                )
        }
        .buttonStyle(.plain)
    }

    private static let destinationIdentificationFill = Color(red: 184 / 255, green: 223 / 255, blue: 1)
    private static let destinationIdentificationForeground = Color(red: 18 / 255, green: 58 / 255, blue: 90 / 255)

    private func destinationReportLabel(
        _ title: LocalizedStringKey,
        systemImage: String,
        spacing: CGFloat = 8
    ) -> some View {
        HStack(spacing: spacing) {
            Image(systemName: systemImage)
                .accessibilityHidden(true)
            Text(title)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func destinationReportButton(
        _ title: LocalizedStringKey,
        isIdentification: Bool = false,
        isCompact: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        let isPartwayDeparture = flight.activePartwayDeparture != nil
        let usesIdentificationStyle = isIdentification && !isPartwayDeparture
        return Button(action: action) {
            Group {
                if isPartwayDeparture {
                    Text(title)
                } else {
                    destinationReportLabel(title, systemImage: isIdentification ? "eye" : "checkmark.circle")
                        .padding(.horizontal, 8)
                }
            }
            .font(isCompact ? .subheadline.weight(.semibold) : .headline)
            .multilineTextAlignment(isCompact ? .center : .leading)
            .foregroundStyle(usesIdentificationStyle ? Self.destinationIdentificationForeground : .white)
            .frame(maxWidth: .infinity, minHeight: isCompact ? 52 : 58)
            .frame(maxHeight: isCompact ? .infinity : nil)
            .background(
                usesIdentificationStyle ? Self.destinationIdentificationFill : Color(uiColor: visualStyle.primaryActionColor),
                in: RoundedRectangle(cornerRadius: 14)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var waypointReachedButton: some View {
        switch navigationPresentationState {
        case .ready:
            VStack(alignment: .leading, spacing: 8) {
                Text("Destination · \(data.destination)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button(action: onStartLeg) {
                    Text("Start leg")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .foregroundStyle(.white)
                        .background(
                            Color(uiColor: visualStyle.primaryActionColor),
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityHint("Starts timing the current navigation leg")
                .accessibilityIdentifier("start-leg")
                .disabled(isRecordingCommitInFlight)

                Color.clear.frame(height: 22).accessibilityHidden(true)
            }
        case .active:
            let isPartwayDeparture = flight.activePartwayDeparture != nil
            let identifyTitle: LocalizedStringKey = isPartwayDeparture ? identifyDestinationTitle : "Report Destination Identified"
            let reachTitle: LocalizedStringKey = isPartwayDeparture ? reachDestinationTitle : "Report Destination Reached"
            if showsDestinationIdentification {
                VStack(spacing: 2) {
                    Button {
                        selectedMapCallout = nil
                        onIdentifyDestination()
                    } label: {
                        Group {
                            if isPartwayDeparture {
                                HStack(spacing: 8) {
                                    Text("◉")
                                    Text(identifyTitle)
                                }
                            } else {
                                destinationReportLabel(identifyTitle, systemImage: "eye")
                                    .foregroundStyle(Self.destinationIdentificationForeground)
                            }
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: horizontalSizeClass == .compact ? 40 : 46)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(horizontalSizeClass == .compact ? .small : .regular)
                    .tint(isPartwayDeparture ? Color(uiColor: visualStyle.primaryActionColor) : Self.destinationIdentificationFill)
                    .accessibilityLabel(identifyTitle)
                    .accessibilityHint("Records identifying the current destination without changing the active leg")
                    .accessibilityIdentifier("waypoint-identified")
                    reservedSecondaryReportSpace
                }
            } else {
                VStack(alignment: .leading, spacing: usesUnidentifiedDestinationLayout ? 2 : 6) {
                    if isPartwayDeparture && flight.destinationIdentifiedAt != nil { departureIdentifiedLabel }
                    Button {
                        onWaypointReached(cockpitRestoration)
                    } label: {
                        Group {
                            if isPartwayDeparture {
                                Label(reachTitle, systemImage: "checkmark.circle.fill")
                            } else {
                                destinationReportLabel(reachTitle, systemImage: "checkmark.circle")
                            }
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: usesUnidentifiedDestinationLayout
                            ? (horizontalSizeClass == .compact ? 40 : 46) : 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(uiColor: visualStyle.primaryActionColor))
                    .foregroundStyle(Color(uiColor: visualStyle.cockpitProgressionActionForegroundColor))
                    .accessibilityLabel(reachTitle)
                    .accessibilityHint(isPartwayDeparture
                        ? "Records reaching the current destination"
                        : "Records reaching this waypoint and advances the navigation plan")
                    .accessibilityIdentifier("waypoint-reached")
                    if usesUnidentifiedDestinationLayout { reservedSecondaryReportSpace }
                }
            }
        case .completed:
            if offersFlightSummary {
                if offersContinuation {
                    Button(action: onContinueFlight) {
                        Text("Continue This Flight").frame(minHeight: 50)
                    }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("continue-this-flight")
                }
                Button(action: onViewFlightSummary) {
                    Text("View Flight Summary").frame(maxWidth: .infinity)
                }
                    .controlSize(.large)
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("view-flight-summary")
            } else if isNavigationCompletionCommitted {
                Label(isFlightEnded ? "Flight Completed · Recording Ended" : "Navigation Complete · Recording Continues", systemImage: "checkmark.circle.fill")
                    .font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("navigation-complete-committed")
            } else {
                Button(action: onNavigationComplete) {
                    Label("Navigation Complete", systemImage: "checkmark.circle.fill")
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 8))
                .tint(Color(uiColor: visualStyle.cockpitProgressionActionBackgroundColor))
                .foregroundStyle(.white)
                .accessibilityHint("Commits navigation completion while recording continues")
                .accessibilityIdentifier("navigation-complete")
            }
        }
    }

    @ViewBuilder
    private var positionCheckAndProgressionControls: some View {
        if flight.legState == .active, let positionCheck {
            if horizontalSizeClass == .compact {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: 10) {
                        PositionCheckControl(
                            presentation: positionCheck,
                            onAction: handlePositionCheckAction
                        )
                        waypointReachedButton
                    }
                } else {
                    HStack(alignment: .top, spacing: 10) {
                        PositionCheckControl(
                            presentation: positionCheck,
                            onAction: handlePositionCheckAction
                        )
                        .frame(maxWidth: .infinity)
                        waypointReachedButton
                            .frame(maxWidth: .infinity)
                    }
                }
            } else {
                ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    PositionCheckControl(
                        presentation: positionCheck,
                        onAction: handlePositionCheckAction
                    )
                    .frame(minWidth: 174)
                    waypointReachedButton
                        .frame(minWidth: 204)
                }
                VStack(spacing: 10) {
                    PositionCheckControl(
                        presentation: positionCheck,
                        onAction: handlePositionCheckAction
                    )
                    waypointReachedButton
                }
                }
            }
        } else {
            waypointReachedButton
        }
    }

    private static func feet(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0))) }
    private static func frequency(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(2...3))) }
    private static func duration(_ seconds: Int) -> String { String(format: "%02d:%02d", seconds / 60, seconds % 60) }
    nonisolated private static func phaseAbbreviation(_ phase: FlightPhase) -> String {
        switch phase { case .departure: "DEP"; case .enRoute: "ENR"; case .arrival: "ARR" }
    }

    private var selectedIdentificationPoint: AviationMapIdentificationPoint? {
        guard let selectedIdentificationPointID else { return nil }
        return mapPresentation.identificationPoints.first { $0.id == selectedIdentificationPointID }
    }

    private var selectedIdentificationPointID: IdentificationPointKey? {
        guard case .identificationPoint(let id) = selectedMapCallout else { return nil }
        return id
    }

    private var selectedTimingTargetKey: NavigationTimingTargetKey? {
        guard case .timingTarget(let key) = selectedMapCallout else { return nil }
        return key
    }

    private var destinationCalloutOffset: Binding<AviationMapCalloutOffset> {
        let key = mapPresentation.destinationTarget.id
        return Binding(
            get: { timingTargetCalloutOffsets[key] ?? visualStyle.defaultEtaCalloutOffset },
            set: { timingTargetCalloutOffsets[key] = $0 }
        )
    }

    private var destinationVORDMECalloutOffset: Binding<AviationMapCalloutOffset> {
        let waypointID = mapPresentation.destinationTarget.id.targetID
        return Binding(
            get: { vorDMECalloutOffsets[waypointID] ?? visualStyle.defaultVORDMECalloutOffset },
            set: { vorDMECalloutOffsets[waypointID] = $0 }
        )
    }

    private func selectIdentificationPoint(_ id: IdentificationPointKey) {
        identificationPointReportError = nil
        if selectedIdentificationPointID == id {
            selectedMapCallout = nil
            return
        }
        selectedMapCallout = .identificationPoint(id)
        cockpitPresentationState.setNextLegPresented(false)
        onCollapseChecklist()
    }

    private func commitPilotETA(_ key: NavigationTimingTargetKey) {
        onCommitPilotETA(key)
    }

    private func dismissMapCallout() {
        if let key = selectedTimingTargetKey,
           let etaState = flight.pilotETAState(targetKey: key) {
            if etaState.isEditing {
                onCancelPilotETA(key)
            }
            if etaState.isCheckResultVisible {
                onHidePilotETACheck(key)
            }
        }
        selectedMapCallout = nil
    }

    private func selectTimingTarget(_ key: NavigationTimingTargetKey) {
        guard navigationPresentationState != .completed else { return }
        guard let target = mapPresentation.timingTarget(for: key) else { return }
        if selectedTimingTargetKey == key {
            dismissMapCallout()
        } else {
            if let selectedTimingTargetKey,
               flight.pilotETAState(targetKey: selectedTimingTargetKey)?.isEditing == true {
                onCancelPilotETA(selectedTimingTargetKey)
            }
            selectedMapCallout = .timingTarget(key)
        }
        if selectedTimingTargetKey != nil {
            cockpitPresentationState.setNextLegPresented(false)
            onCollapseChecklist()
            onOpenPilotETA(target)
            focusMap(on: target)
        }
    }

    private func reviseNextETA(_ target: AviationMapETATarget) {
        guard navigationPresentationState != .completed else { return }
        if let selectedTimingTargetKey,
           flight.pilotETAState(targetKey: selectedTimingTargetKey)?.isEditing == true {
            onCancelPilotETA(selectedTimingTargetKey)
        }
        selectedMapCallout = .timingTarget(target.id)
        onOpenPilotETA(target)
        focusMap(on: target)
    }

    private func focusMap(on target: AviationMapETATarget) {
        let coordinate: AviationMapCoordinate?
        switch target.kind {
        case .destination:
            coordinate = mapPresentation.activeLeg?.to
        case .identificationPoint:
            coordinate = mapPresentation.identificationPoints.first {
                $0.id.legID == target.id.legID && $0.id.identificationPointID == target.id.targetID
            }?.coordinate
        }
        if let coordinate {
            positionCheckCameraSession.manualCameraInput()
            mapFocusRequest = AviationMapFocusRequest(mode: .timingTarget(coordinate))
        }
    }

    private func reachSelectedIdentificationPoint() {
        guard let point = selectedIdentificationPoint else { return }
        do {
            try onIdentificationPointReached(point.id, mapPresentation, cockpitRestoration)
            identificationPointReportError = nil
        } catch let error as Flight.TransitionError {
            identificationPointReportError = error
        } catch {
            identificationPointReportError = .invalidIdentificationPointOrder
        }
    }

    private var cockpitRestoration: CockpitRestoration {
        CockpitRestoration(
            camera: preservedMapCamera,
            isCameraUserControlled: isMapCameraUserControlled,
            selectedCallout: selectedMapCallout,
            focusRequest: mapFocusRequest
        )
    }

    private func dismissPositionCheckObstructions() {
        dismissMapCallout() // Cancel ETA edits/check results without committing.
        if activeHeadingState?.isEditing == true { onCancelPilotHeading() }
        cockpitPresentationState.dismissForPositionCheck()
        onCollapseChecklist()
        showsHeadingCommitConfirmation = false
        showsCompactFrequencies = false
        isRecordingStatusPresented = false
        isCompactChecklistPresented = false
        identificationPointReportError = nil
        amendmentDiscardConfirmation = false
        isDisarmDiscardConfirmationPresented = false
        isPendingAmendmentMenuPresented = false
        isPendingDraftRecoveryErrorPresented = false
        isAmendmentPointPickerPresented = false
        dismissPendingAmendmentDialog()
    }

    private func handlePositionCheckAction(_ action: PositionCheckControlAction) {
        // Owner decision: presentations are canceled, not hidden temporarily.
        // Capture the camera after semantic dismissal so End cannot reopen them.
        dismissPositionCheckObstructions()
        if action == .holdCompleted, positionCheckRestoration == nil {
            positionCheckCalloutOffsets = (timingTargetCalloutOffsets, identificationPointCalloutOffsets, vorDMECalloutOffsets)
            positionCheckRestoration = positionCheckCameraSession.begin(cockpitRestoration)
            if let snapshot = positionCheckCameraSession.snapshot {
                // Capture rendered offsets as well as cached bindings: initial
                // UIKit constraint/layout callbacks can precede publication.
                if let offset = snapshot.etaCalloutOffset {
                    positionCheckCalloutOffsets?.timing[mapPresentation.destinationTarget.id] = offset
                }
                if let offset = snapshot.vorDMECalloutOffset {
                    positionCheckCalloutOffsets?.vor[mapPresentation.destinationTarget.id.targetID] = offset
                }
                for (key, offset) in snapshot.identificationCalloutOffsets {
                    positionCheckCalloutOffsets?.identification[key] = offset
                }
            }
        }
        let restoration = positionCheckRestoration ?? cockpitRestoration
        let revision = positionCheckCameraSession.revision
        Task {
            let accepted = await onPositionCheckAction(action, restoration)
            if action == .holdCompleted, !accepted, positionCheckCameraSession.revision == revision {
                positionCheckCameraSession.discardTentativeCapture()
                if !positionCheckCameraSession.hasDisclosed {
                    positionCheckRestoration = nil
                    positionCheckCalloutOffsets = nil
                }
            }
        }
    }

    private func restoreReach(at now: Date) {
        Task {
            guard let restoration = await onUndoReach(now) else { return }
            applyReachRestoration(restoration)
        }
    }

    private func applyReachRestoration(_ restoration: CockpitRestoration) {
        isRestoringReach = true
        preservedMapCamera = restoration.camera
        isMapCameraUserControlled = restoration.isCameraUserControlled
        selectedMapCallout = restoration.selectedCallout
        mapFocusRequest = restoration.focusRequest
        mapIdentity = UUID()
        identificationPointReportError = nil
    }

    private var identificationContext: AviationMapIdentificationContext? {
        guard let point = selectedIdentificationPoint else { return nil }
        let nextTarget = mapPresentation.nextETATarget(after: point.id)
        let actual = flight.actualLegElapsedDuration(atIdentificationPoint: point.id).map {
            IdentificationPointTimingCalculator.displaySeconds($0)
        }
        return AviationMapIdentificationContext(
            pointID: point.id,
            actualElapsedSeconds: actual,
            nextTarget: nextTarget,
            reportError: identificationPointReportError
        )
    }

    private func timingTargetContext(at timestamp: Date) -> AviationMapTimingTargetContext? {
        guard let key = selectedTimingTargetKey,
              let target = mapPresentation.timingTarget(for: key),
              let etaState = flight.pilotETAState(targetKey: key) else { return nil }
        let disclosure = etaState.latestCheckDisclosure
        let reference = disclosure?.referenceSeconds
        let targetIndex = target.kind == .destination
            ? mapPresentation.identificationPoints.endIndex
            : mapPresentation.identificationPoints.firstIndex { $0.id.identificationPointID == target.id.targetID }
        let canCheck = targetIndex.map { index in
            mapPresentation.identificationPoints[..<index].contains {
                $0.plannedElapsedSeconds > 0
                    && flight.identificationPointState(for: $0.id).isReached
                    && flight.actualLegElapsedDuration(atIdentificationPoint: $0.id) != nil
            }
        } ?? false
        let observationBasis = disclosure.flatMap { disclosure -> String? in
            let observationKey = disclosure.observationKey
            guard let point = mapPresentation.identificationPoints.first(where: { $0.id == observationKey }),
                  let actual = flight.actualLegElapsedDuration(atIdentificationPoint: observationKey) else { return nil }
            let actualSeconds = IdentificationPointTimingCalculator.displaySeconds(actual)
            return "\(point.name) · Actual \(AviationMapSymbology.formatDuration(actualSeconds)) / Planned \(AviationMapSymbology.formatDuration(point.plannedElapsedSeconds))"
        }
        return AviationMapTimingTargetContext(
            target: target,
            targetIdentifier: targetIndex.map { index in
                target.kind == .destination ? target.name.uppercased() : "IP \(index + 1)"
            } ?? target.name.uppercased(),
            pilotETAState: etaState,
            timingReferenceSeconds: reference,
            observationBasis: observationBasis,
            canCheck: canCheck,
            minimumETASeconds: Flight.pilotETAMinimumSeconds(
                currentElapsedSeconds: flight.elapsedTime(at: editorClockDate ?? timestamp)
                    .map(IdentificationPointTimingCalculator.displaySeconds) ?? 0
            )
        )
    }
}

private extension View {
    @ViewBuilder
    func cuePulse(active: Bool, scale: CGFloat) -> some View {
        if active {
            phaseAnimator([false, true]) { content, expanded in
                content.scaleEffect(expanded ? scale : 1)
            } animation: { _ in
                .easeInOut(duration: 0.65)
            }
        } else {
            self
        }
    }
}

private struct IdentificationPointContextOverlay: View {
    let point: AviationMapIdentificationPoint?
    let flight: Flight
    let nextTarget: AviationMapETATarget?
    let isChecked: Bool
    let visualStyle: AviationMapVisualStyle
    let onDismiss: () -> Void
    let onReached: () -> Void
    let onAdjust: (NavigationTimingTargetKey, Int) -> Void
    let onCheck: () -> Void

    var body: some View {
        if let point {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("IDENTIFICATION POINT")
                            .font(.caption.weight(.bold))
                            .tracking(0.8)
                            .foregroundStyle(.secondary)
                        Text(point.isReached ? "\(point.name) · Reached" : point.name)
                            .font(.headline)
                    }
                    Spacer()
                    Button("Close", systemImage: "xmark", action: onDismiss)
                        .labelStyle(.iconOnly)
                        .frame(width: 44, height: 44)
                }

                timingRow(title: "PLANNED TIME", seconds: point.plannedElapsedSeconds)
                if let actualSeconds {
                    timingRow(title: "ACTUAL TIME", seconds: actualSeconds)
                    signedTimingRow(title: "Δ", seconds: actualSeconds - point.plannedElapsedSeconds)
                }

                if !point.isReached {
                    Button("Point Reached", systemImage: "checkmark.diamond", action: onReached)
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("identification-point-reached")
                } else if let nextTarget {
                    Divider()
                    Text("NEXT ETA · \(nextTarget.name)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    timingRow(title: "PLAN", seconds: nextTarget.plannedElapsedSeconds)
                    if let pilotETA = flight.pilotETAState(targetKey: nextTarget.id)?.draftSeconds {
                        timingRow(title: "PILOT", seconds: pilotETA)
                        HStack(spacing: 12) {
                            adjustmentButton(label: "−5s", delta: -visualStyle.etaAdjustmentStepSeconds, targetID: nextTarget.id)
                            adjustmentButton(label: "+5s", delta: visualStyle.etaAdjustmentStepSeconds, targetID: nextTarget.id)
                        }
                        if isChecked {
                            checkResult(pilotETA: pilotETA, target: nextTarget)
                        } else {
                            Button("Check", action: onCheck)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .buttonStyle(.bordered)
                        }
                    }
                }
            }
            .padding(14)
            .frame(width: visualStyle.identificationPointPanelWidth)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).stroke(.primary.opacity(0.18)) }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .padding(.leading, 20)
            .padding(.bottom, 16)
            .accessibilityIdentifier("identification-point-panel")
        }
    }

    private var actualSeconds: Int? {
        guard let point else { return nil }
        return flight.actualLegElapsedDuration(atIdentificationPoint: point.id).map {
            IdentificationPointTimingCalculator.displaySeconds($0)
        }
    }

    private func timingRow(title: String, seconds: Int) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(AviationMapSymbology.formatDuration(seconds)).monospacedDigit().bold()
        }
        .font(.subheadline)
    }

    private func signedTimingRow(title: String, seconds: Int) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(signedDuration(seconds)).monospacedDigit().bold()
        }
        .font(.subheadline)
    }

    private func adjustmentButton(
        label: String,
        delta: Int,
        targetID: NavigationTimingTargetKey
    ) -> some View {
        Button(label) { onAdjust(targetID, delta) }
            .font(.headline.monospacedDigit())
            .frame(maxWidth: .infinity, minHeight: 44)
            .buttonStyle(.bordered)
            .buttonRepeatBehavior(.enabled)
    }

    @ViewBuilder
    private func checkResult(pilotETA: Int, target: AviationMapETATarget) -> some View {
        if let reference = IdentificationPointTimingCalculator.referenceTargetElapsed(
            plannedReachedElapsed: point.map { TimeInterval($0.plannedElapsedSeconds) },
            actualReachedElapsed: actualSeconds.map(TimeInterval.init),
            plannedTargetElapsed: TimeInterval(target.plannedElapsedSeconds)
        ) {
            let referenceSeconds = IdentificationPointTimingCalculator.displaySeconds(reference)
            VStack(spacing: 5) {
                timingRow(title: "YOUR ETA", seconds: pilotETA)
                timingRow(title: "REFERENCE", seconds: referenceSeconds)
                signedTimingRow(title: "DIFFERENCE", seconds: pilotETA - referenceSeconds)
            }
        } else {
            Text("Check unavailable")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }

    private func signedDuration(_ seconds: Int) -> String {
        let sign = seconds >= 0 ? "+" : "−"
        return sign + AviationMapSymbology.formatDuration(abs(seconds))
    }
}

private struct LegStartChecklistOverlay: View {
    let checklist: LegStartChecklistPresentation?
    let state: CockpitFeatureState.LegStartChecklistState?
    let legStartedAt: Date?
    let isCompact: Bool
    let onCollapse: () -> Void
    let onReopen: () -> Void
    let onNoted: () -> Void

    var body: some View {
        if let checklist,
           let state,
           state.phaseState == .available,
           checklist.legID == state.legID,
           let legStartedAt {
            Group {
                if state.presentationState == .expanded, !isCompact {
                    GeometryReader { geometry in
                        ZStack {
                            ModalDismissBackdrop(onDismiss: onCollapse)
                            LegStartChecklistCard(
                                checklist: checklist,
                                legStartedAt: legStartedAt,
                                isCompact: false,
                                availableHeight: geometry.size.height,
                                onCollapse: onCollapse,
                                onNoted: onNoted
                            )
                            .positionCheckMapOcclusion()
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        }
                    }
                } else if state.presentationState == .collapsed {
                    Button(action: onReopen) {
                        HStack(spacing: 8) {
                            Text(state.reviewState == .noted ? "Checklist · Noted" : "Checklist")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color(red: 18 / 255, green: 20 / 255, blue: 26 / 255))
                                .lineLimit(2)
                            Spacer(minLength: 8)
                            Text("›")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Color(red: 0, green: 97 / 255, blue: 224 / 255))
                                .frame(width: 14)
                        }
                        .padding(.horizontal, 13)
                        .frame(width: 230, height: 40)
                    }
                    .buttonStyle(.plain)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 13))
                    .overlay {
                        RoundedRectangle(cornerRadius: 13)
                            .stroke(Color(red: 209 / 255, green: 212 / 255, blue: 217 / 255))
                    }
                    .shadow(color: .black.opacity(0.14), radius: 3.5, y: 2)
                    .accessibilityLabel(state.reviewState == .noted ? "Checklist · Noted" : "Checklist")
                    .accessibilityHint("Opens the start of leg checklist")
                    .accessibilityIdentifier("leg-start-checklist-chip")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: state.presentationState == .expanded ? .topTrailing : .bottomLeading)
            .padding(.horizontal, 18)
            .padding(.vertical, state.presentationState == .expanded ? 34 : 14)
        }
    }
}

private struct ModalDismissBackdrop: View {
    @Environment(\.positionCheckControlBounds) private var positionCheckControlBounds
    var isDimmed = false
    let onDismiss: () -> Void

    var body: some View {
        GeometryReader { geometry in
            let origin = geometry.frame(in: .global).origin
            let shape = PositionCheckBackdropShape(controlBounds:
                positionCheckControlBounds.offsetBy(dx: -origin.x, dy: -origin.y))
            Button(action: onDismiss) {
                Color.black.opacity(isDimmed ? 0.22 : 0.001)
                    .ignoresSafeArea()
                    .contentShape(shape, eoFill: true)
            }
            .buttonStyle(.plain)
            .contentShape(shape, eoFill: true)
            .accessibilityHidden(true)
        }
    }
}

private struct LegStartChecklistCard: View {
    let checklist: LegStartChecklistPresentation
    let legStartedAt: Date
    let isCompact: Bool
    var availableHeight: CGFloat? = nil
    let onCollapse: () -> Void
    let onNoted: () -> Void
    private let primaryText = Color(red: 20 / 255, green: 26 / 255, blue: 36 / 255)
    private let secondaryText = Color(red: 87 / 255, green: 99 / 255, blue: 117 / 255)
    private let visualStyle = AviationMapVisualStyle.default

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Checklist")
                        .font(.title2.bold())
                        .foregroundStyle(primaryText)
                    Text("Selected template · \(checklist.template.displayName)")
                        .font(.subheadline)
                        .foregroundStyle(secondaryText)
                }
                Spacer(minLength: 4)
                Button(action: onCollapse) {
                    Text(isCompact ? "Done" : "Close")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.plain)
                .frame(minWidth: 46, minHeight: 46)
                .contentShape(Rectangle())
                .accessibilityLabel(isCompact ? "Done" : "Close checklist")
                .accessibilityIdentifier("leg-start-checklist-close")
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    LegStartFlightCheckSection(
                        checklist: checklist,
                        legStartedAt: legStartedAt
                    )
                    Divider()
                    LegStartCruiseSection(checklist: checklist)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .frame(maxHeight: 320)

            Button(action: onNoted) {
                Text("Mark checklist noted")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 32)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 8))
            .tint(Color(uiColor: visualStyle.primaryActionColor))
            .accessibilityLabel("Mark leg start checklist noted")
            .accessibilityHint("Dismisses the rendered checklist without certifying completion of individual items")
            .accessibilityIdentifier("leg-start-checklist-noted")
            Text("Noting folds the checklist into a compact chip; it does not certify completion of each item.")
                .font(.subheadline)
                .foregroundStyle(secondaryText)
        }
        .padding(.horizontal, isCompact ? 20 : 22)
        .padding(.vertical, isCompact ? 16 : 14)
        .frame(width: isCompact ? nil : 380, height: isCompact ? nil : min(760, availableHeight ?? 760), alignment: .topLeading)
        .frame(maxWidth: isCompact ? .infinity : nil, maxHeight: isCompact ? .infinity : nil, alignment: .topLeading)
        .background(
            Color(red: 251 / 255, green: 252 / 255, blue: 1).opacity(0.97),
            in: RoundedRectangle(cornerRadius: 14)
        )
        .overlay { RoundedRectangle(cornerRadius: 14).stroke(Color(red: 31 / 255, green: 41 / 255, blue: 56 / 255).opacity(0.2), lineWidth: 1) }
        .shadow(color: .black.opacity(0.18), radius: 9, y: 6)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("leg-start-checklist")
    }
}

private struct CompactLegStartChecklistSheet: View {
    @Environment(\.dismiss) private var dismiss
    let checklist: LegStartChecklistPresentation
    let legStartedAt: Date
    let onCollapse: () -> Void
    let onNoted: () -> Void

    var body: some View {
        LegStartChecklistCard(
            checklist: checklist,
            legStartedAt: legStartedAt,
            isCompact: true,
            onCollapse: {
                dismiss()
                onCollapse()
            },
            onNoted: {
                dismiss()
                onNoted()
            }
        )
    }
}

private struct LegStartFlightCheckSection: View {
    let checklist: LegStartChecklistPresentation
    let legStartedAt: Date
    private let primaryText = Color(red: 20 / 255, green: 26 / 255, blue: 36 / 255)
    private let secondaryText = Color(red: 87 / 255, green: 99 / 255, blue: 117 / 255)
    private let headingBlue = Color(red: 0, green: 97 / 255, blue: 191 / 255)

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            if let timerItem = checklist.template.item(.timer) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(timerItem.title).font(.caption.weight(.bold)).foregroundStyle(secondaryText)
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text("Started · \(duration(from: legStartedAt, to: context.date))")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(primaryText).monospacedDigit()
                    }
                }
            }
            if let directionItem = checklist.template.item(.direction) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(directionLabel(templateTitle: directionItem.title))
                        .font(.caption.weight(.bold)).foregroundStyle(secondaryText)
                    Text(directionValue).font(.title2.bold()).foregroundStyle(headingBlue).monospacedDigit()
                    if let instruction = directionItem.instruction {
                        Text(instruction).font(.caption).foregroundStyle(secondaryText)
                    }
                }
            }
        }
    }

    private func directionLabel(templateTitle: String) -> String {
        switch checklist.direction { case .heading: templateTitle; case .course: "COURSE" }
    }

    private var directionValue: String {
        switch checklist.direction {
        case .heading(let value), .course(let value):
            CockpitPresentationFormatter.aviationDegrees(value)
        }
    }

    private func duration(from start: Date, to now: Date) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(start)))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

private struct LegStartCruiseSection: View {
    let checklist: LegStartChecklistPresentation
    private let primaryText = Color(red: 20 / 255, green: 26 / 255, blue: 36 / 255)
    private let secondaryText = Color(red: 87 / 255, green: 99 / 255, blue: 117 / 255)

    var body: some View {
        if let section = checklist.template.cruiseSection {
            VStack(alignment: .leading, spacing: 8) {
                if let title = section.title {
                    Text(title)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(secondaryText)
                        .frame(maxWidth: .infinity, alignment: checklist.template.layoutDirection == .rightToLeft ? .trailing : .leading)
                }
                if let altitudeItem = checklist.template.item(.altitude) {
                    LegStartStaticItem(
                        title: altitudeItem.title,
                        lines: ["\(feet(checklist.plannedAltitudeFeetMsl)) ft"]
                    )
                }
                if let speedItem = checklist.template.item(.speedAndEngine) {
                    LegStartStaticItem(
                        title: speedItem.title,
                        lines: [speedText] + speedItem.staticLines
                    )
                }
                if let reportingItem = checklist.template.item(.reporting) {
                    LegStartStaticItem(
                        title: reportingItem.title,
                        lines: reportingItem.instruction.map { [$0] } ?? []
                    )
                }
            }
        }
    }

    private var speedText: String {
        checklist.plannedIndicatedAirspeedKnots.map { "\(knots($0)) KIAS" } ?? "Planned IAS unavailable"
    }

    private func feet(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)))
    }

    private func knots(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)))
    }
}

private struct LegStartStaticItem: View {
    let title: String
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.caption.weight(.semibold))
                .foregroundStyle(Color(red: 20 / 255, green: 26 / 255, blue: 36 / 255))
            Text(lines.joined(separator: "\n"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color(red: 20 / 255, green: 26 / 255, blue: 36 / 255))
        }
    }
}

private struct CockpitDisclosureStrip: View {
    let checklistTitle: String?
    let previousLeg: PreviousLegSummary?
    let nextLeg: NextLegPreparation?
    let onChecklist: () -> Void
    let onPreviousLeg: () -> Void
    let onNextLeg: () -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let checklistTitle {
                    disclosureButton(checklistTitle, identifier: "leg-start-checklist-chip", action: onChecklist)
                }
                if let previousLeg {
                    disclosureButton(
                        "Previous · \(previousLeg.origin)–\(previousLeg.destination)",
                        identifier: "previous-leg-tab",
                        action: onPreviousLeg
                    )
                }
                if let nextLeg {
                    disclosureButton(
                        "Next · \(nextLeg.origin)–\(nextLeg.destination)",
                        identifier: "next-leg-preview",
                        action: onNextLeg
                    )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
        }
        .accessibilityIdentifier("cockpit-disclosure-strip")
    }

    private func disclosureButton(
        _ title: String,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tint)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 40)
        }
        .buttonStyle(.plain)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 13))
        .overlay { RoundedRectangle(cornerRadius: 13).stroke(Color(.separator)) }
        .shadow(color: .black.opacity(0.14), radius: 3.5, y: 2)
        .accessibilityIdentifier(identifier)
    }
}

private struct NextLegPreparationOverlay: View {
    let preparation: NextLegPreparation?
    @Binding var isPresented: Bool
    private let style = AviationMapVisualStyle.default

    var body: some View {
        if let preparation {
            VStack(alignment: .trailing, spacing: 6) {
                if isPresented {
                    NextLegPreparationCard(
                        preparation: preparation,
                        onShowOnMap: {},
                        onCollapse: {
                            withAnimation(.easeOut(duration: 0.2)) { isPresented = false }
                        }
                    )
                } else {
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) { isPresented = true }
                    } label: {
                        Label("NEXT", systemImage: "arrow.turn.up.right")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color(uiColor: style.nextLegAccentColor))
                    .background(.regularMaterial, in: Capsule())
                    .overlay {
                        Capsule().stroke(Color(uiColor: style.nextLegAccentColor), lineWidth: 1.5)
                    }
                    .accessibilityIdentifier("next-leg-preview")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding(.trailing, 20)
            .padding(.bottom, 20)
        }
    }
}

private struct NextLegPreparationCard: View {
    let preparation: NextLegPreparation
    let onShowOnMap: () -> Void
    let onCollapse: () -> Void
    private let style = AviationMapVisualStyle.default

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next leg")
                        .font(.title2.bold())
                    Text("\(preparation.origin) → \(preparation.destination) · preview only · no timing starts")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: onCollapse) {
                    Text("Close")
                        .font(.subheadline.weight(.semibold))
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close next leg")
            }
            preparationRow(label: directionLabel, value: directionValue)
            preparationRow(label: "Altitude", value: altitudeValue)
            preparationRow(label: "Leg time", value: duration(preparation.plannedDurationSeconds))
            Divider()
            Text("PLANNED COMMUNICATION")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            preparationRow(label: frequencyService, value: frequencyValue)
            Button("Show next leg on map", action: onShowOnMap)
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 8))
                .tint(Color(uiColor: style.primaryActionColor))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("show-next-leg-on-map")
            Text("Previewing never starts timing or advances the flight.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(width: 380, alignment: .leading)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(.separator), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("next-leg-card")
    }

    private func preparationRow(label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.subheadline.weight(.semibold)).monospacedDigit()
        }
    }

    private var directionLabel: String {
        switch preparation.direction {
        case .heading: "Heading"
        case .course: "Course"
        }
    }

    private var directionValue: String {
        switch preparation.direction {
        case .heading(let degrees), .course(let degrees):
            CockpitPresentationFormatter.aviationDegrees(degrees)
        }
    }

    private var altitudeValue: String {
        let value = preparation.immediateAltitudeFeetMsl ?? preparation.initialAltitudeFeetMsl
        let formatted = value.formatted(.number.precision(.fractionLength(0)))
        return preparation.immediateAltitudeFeetMsl == nil ? "\(formatted) ft" : "→ \(formatted) ft"
    }

    private var frequencyValue: String {
        guard let change = preparation.immediateFrequencyChange else { return "No planned change" }
        let frequency = change.frequencyMHz.formatted(.number.precision(.fractionLength(2...3)))
        return frequency
    }

    private var frequencyService: String {
        preparation.immediateFrequencyChange?.service ?? "Communication"
    }

    private func duration(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

private struct PreviousLegDrawer: View {
    let summary: PreviousLegSummary?
    @Binding var isPresented: Bool
    let bottomInset: CGFloat
    let onOpen: () -> Void

    var body: some View {
        if let summary {
            Group {
                if isPresented {
                    PreviousLegSummaryCard(summary: summary) {
                        withAnimation(.easeOut(duration: 0.2)) { isPresented = false }
                    }
                    .gesture(closeGesture)
                } else {
                    Button {
                        onOpen()
                        withAnimation(.easeOut(duration: 0.2)) { isPresented = true }
                    } label: {
                        HStack(spacing: 6) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("PREVIOUS LEG")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Color(red: 97 / 255, green: 110 / 255, blue: 125 / 255))
                                Text("Leg \(summary.legIndex + 1) · \(summary.origin) → \(summary.destination)")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color(red: 10 / 255, green: 28 / 255, blue: 46 / 255))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.up")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Color(red: 0, green: 107 / 255, blue: 199 / 255))
                        }
                        .padding(.horizontal, 13)
                        .frame(width: 236, height: 48)
                    }
                    .buttonStyle(.plain)
                    .background(Color(red: 247 / 255, green: 250 / 255, blue: 252 / 255), in: RoundedRectangle(cornerRadius: 14))
                    .overlay { RoundedRectangle(cornerRadius: 14).stroke(Color(red: 194 / 255, green: 204 / 255, blue: 214 / 255)) }
                    .shadow(color: .black.opacity(0.16), radius: 5, y: 3)
                    .accessibilityIdentifier("previous-leg-tab")
                    .gesture(openGesture)
                }
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: .bottom
            )
            .padding(.bottom, (isPresented ? 62 : 0) + bottomInset)
        }
    }

    private var openGesture: some Gesture {
        DragGesture(minimumDistance: 32).onEnded { value in
            guard value.translation.width > 44,
                  abs(value.translation.width) > abs(value.translation.height) else { return }
            onOpen()
            withAnimation(.easeOut(duration: 0.2)) { isPresented = true }
        }
    }

    private var closeGesture: some Gesture {
        DragGesture(minimumDistance: 32).onEnded { value in
            guard value.translation.width < -44,
                  abs(value.translation.width) > abs(value.translation.height) else { return }
            withAnimation(.easeOut(duration: 0.2)) { isPresented = false }
        }
    }

}

private struct PreviousLegSummaryCard: View {
    let summary: PreviousLegSummary
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Previous leg")
                        .font(.title2.bold())
                    Text("\(summary.origin) → \(summary.destination) · review only · current leg continues")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: onClose) {
                    Text("Close")
                        .font(.subheadline.weight(.semibold))
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close previous leg")
            }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    sectionLabel("COMPLETED")
                    HStack {
                        Text("Planned \(duration(summary.plannedDurationSeconds))")
                        Spacer()
                        Text("Actual \(duration(summary.actualDurationSeconds))")
                            .fontWeight(.semibold)
                    }
                    .font(.body)
                    .monospacedDigit()
                    Text("\(CockpitPresentationFormatter.signedDuration(summary.deltaSeconds)) \(summary.deltaSeconds >= 0 ? "late" : "early")")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(summary.deltaSeconds >= 0 ? Color.orange : Color.green)
                    Divider()
                    sectionLabel("TARGET OUTCOMES")
                    ForEach(summary.targets) { target in
                        targetHistory(target)
                    }
                    Divider()
                    sectionLabel("HEADING HISTORY")
                    historyLine(
                        CockpitPresentationFormatter.aviationDegrees(Double(summary.headingHistory.baselineDegrees)),
                        detail: "planned magnetic"
                    )
                    ForEach(Array(summary.headingHistory.commits.enumerated()), id: \.offset) { _, degrees in
                        historyLine(
                            CockpitPresentationFormatter.aviationDegrees(Double(degrees)),
                            detail: "revised"
                        )
                    }
                }
            }
            Text("Reviewing history does not change the current leg, map, or timer.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: 380, maxHeight: 760, alignment: .topLeading)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 20))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.18), radius: 12, y: 8)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("previous-leg-drawer")
    }

    private func targetHistory(_ target: PreviousLegSummary.Target) -> some View {
        Group {
            switch target.outcome {
            case .reached(let actualETASeconds, let differenceSeconds):
                Text("\(target.name) · Reached \(duration(actualETASeconds)) · \(CockpitPresentationFormatter.signedDuration(differenceSeconds))")
            case .passedWithoutReport:
                Text("\(target.name) · Passed without report")
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
    }

    private func historyLine(_ value: String, detail: String) -> some View {
        Text("\(detail.capitalized) \(value)")
            .font(.subheadline)
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
    }

    private func duration(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

}

private struct CockpitTimeMetric: View {
    let plannedDurationSeconds: Int
    let operationalETASeconds: Int?
    let legStartedAt: Date?

    var body: some View {
        if let legStartedAt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                activeMetric(elapsed: elapsedSeconds(from: legStartedAt, to: context.date))
            }
        } else {
            metric(
                primaryValue: duration(plannedDurationSeconds),
                primaryLabel: "PLANNED",
                secondaryValue: "Elapsed  --:--"
            )
        }
    }

    private func activeMetric(elapsed: Int) -> some View {
        VStack(spacing: 2) {
            Text("TIME").font(.caption.weight(.semibold)).tracking(1).foregroundStyle(.secondary)
            Text(duration(elapsed))
                .font(.system(size: 32, weight: .semibold, design: .rounded)).monospacedDigit().lineLimit(1)
            Text("ELAPSED").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            if let operationalETASeconds {
                Text("ETA \(duration(operationalETASeconds))")
                    .font(.subheadline.weight(.bold)).monospacedDigit()
                Text("PLAN \(duration(plannedDurationSeconds))")
                    .font(.caption).foregroundStyle(.secondary).monospacedDigit()
            } else {
                Text("PLAN \(duration(plannedDurationSeconds))")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("cockpit-time")
    }

    private func metric(
        primaryValue: String,
        primaryLabel: LocalizedStringKey,
        secondaryValue: String
    ) -> some View {
        VStack(spacing: 2) {
            Text("TIME").font(.caption.weight(.semibold)).tracking(1).foregroundStyle(.secondary)
            Text(primaryValue)
                .font(.system(size: 32, weight: .semibold, design: .rounded)).monospacedDigit().lineLimit(1)
            Text(primaryLabel).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text(secondaryValue).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary).monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("cockpit-time")
    }

    private func elapsedSeconds(from start: Date, to now: Date) -> Int {
        max(0, Int(now.timeIntervalSince(start)))
    }

    private func duration(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

extension View {
    @ViewBuilder
    func cameraObservationForUITests(_ camera: AviationMapCameraState?, isUserControlled: Bool,
                                    rendererObservation: String = "") -> some View {
#if DEBUG
        if ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_CAMERA"] == "1" {
            // Read-only telemetry from the real MapLibre camera; no test-driven camera changes.
            let values = camera.map {
                [$0.center.latitude, $0.center.longitude, $0.zoomLevel, $0.direction, $0.pitch]
                    .map { String($0) }.joined(separator: "|") + "|\(isUserControlled ? 1 : 0)"
            } ?? "Camera not ready"
            accessibilityValue(values + "|" + rendererObservation)
        } else {
            self
        }
#else
        self
#endif
    }
}
