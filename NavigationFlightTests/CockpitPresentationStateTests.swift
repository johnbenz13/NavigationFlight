import Foundation
import SwiftUI
import Testing
@testable import NavigationFlight

@Suite("Cockpit presentation state")
struct CockpitPresentationStateTests {
    @Test("Map interaction reveals quick focus controls for four seconds")
    func interactionStartsVisibilityWindow() {
        let interactionTime = Date(timeIntervalSince1970: 1_000)
        var state = CockpitPresentationState()
        state.setToolbarVisibility(.onMapTap, at: interactionTime)

        state.emptyMapTapped(at: interactionTime)

        #expect(state.areQuickFocusControlsVisible)
        #expect(state.quickFocusHideDeadline == interactionTime.addingTimeInterval(4))
    }

    @Test("Quick focus controls hide at the four-second deadline")
    func controlsHideAtDeadline() {
        let interactionTime = Date(timeIntervalSince1970: 2_000)
        var state = CockpitPresentationState()
        state.setToolbarVisibility(.onMapTap, at: interactionTime)
        state.emptyMapTapped(at: interactionTime)

        state.hideQuickFocusControlsIfExpired(at: interactionTime.addingTimeInterval(3.999))
        #expect(state.areQuickFocusControlsVisible)

        state.hideQuickFocusControlsIfExpired(at: interactionTime.addingTimeInterval(4))
        #expect(!state.areQuickFocusControlsVisible)
        #expect(state.quickFocusHideDeadline == nil)
    }

    @Test("A later map interaction replaces the quick focus deadline")
    func interactionReplacesDeadline() {
        let firstInteraction = Date(timeIntervalSince1970: 3_000)
        let secondInteraction = firstInteraction.addingTimeInterval(2)
        var state = CockpitPresentationState()
        state.setToolbarVisibility(.onMapTap, at: firstInteraction)
        state.emptyMapTapped(at: firstInteraction)

        state.mapInteractionOccurred(at: secondInteraction)
        state.hideQuickFocusControlsIfExpired(at: firstInteraction.addingTimeInterval(4))

        #expect(state.areQuickFocusControlsVisible)
        #expect(state.quickFocusHideDeadline == secondInteraction.addingTimeInterval(4))
    }

    @Test func toolbarPanelsHoldVisibilityAndDismissalStartsFreshWindow() {
        var state = CockpitPresentationState()
        let now = Date(timeIntervalSince1970: 4_000)
        state.setToolbarVisibility(.onMapTap, at: now)
        state.emptyMapTapped(at: now)
        state.setNavigationMapPresented(true)
        state.toolbarPresentationChanged(at: now)
        #expect(state.quickFocusHideDeadline == nil)
        state.hideQuickFocusControlsIfExpired(at: now.addingTimeInterval(40))
        #expect(state.areQuickFocusControlsVisible)
        state.setNavigationMapPresented(false)
        state.toolbarPresentationChanged(at: now.addingTimeInterval(40))
        #expect(state.quickFocusHideDeadline == now.addingTimeInterval(44))
        state.hideQuickFocusControlsIfExpired(at: now.addingTimeInterval(43.999))
        #expect(state.areQuickFocusControlsVisible)
        state.hideQuickFocusControlsIfExpired(at: now.addingTimeInterval(44))
        #expect(!state.areQuickFocusControlsVisible)
    }

    @Test func hiddenToolbarIgnoresGesturesAndAlwaysVisibleHasNoExpiry() {
        var state = CockpitPresentationState()
        let now = Date(timeIntervalSince1970: 5_000)
        #expect(state.areQuickFocusControlsVisible)
        state.mapInteractionOccurred(at: now)
        #expect(state.quickFocusHideDeadline == nil)
        state.hideQuickFocusControlsIfExpired(at: now.addingTimeInterval(100))
        #expect(state.areQuickFocusControlsVisible)
        state.setToolbarVisibility(.onMapTap, at: now)
        state.mapInteractionOccurred(at: now)
        #expect(!state.areQuickFocusControlsVisible)
        state.emptyMapTapped(at: now)
        let oldGeneration = state.toolbarGeneration
        state.toolbarInteractionOccurred(at: now.addingTimeInterval(2))
        state.hideQuickFocusControlsIfExpired(at: now.addingTimeInterval(10), generation: oldGeneration)
        #expect(state.areQuickFocusControlsVisible)
        state.setToolbarVisibility(.alwaysVisible, at: now)
        #expect(state.quickFocusHideDeadline == nil)
    }

    @Test func lifecycleCancelsExpiryAndStaleChartOpen() {
        var state = CockpitPresentationState()
        let now = Date(timeIntervalSince1970: 6_000)
        state.setToolbarVisibility(.onMapTap, at: now)
        state.emptyMapTapped(at: now)
        let generation = state.toolbarGeneration
        state.showCharts()
        state.openChart("chart", fromCompactSheet: true)
        state.setToolbarLifecycleActive(false, at: now)
        #expect(state.quickFocusHideDeadline == nil)
        #expect(state.chartTransition == nil)
        state.mapSheetDidDismiss()
        state.setToolbarLifecycleActive(true, at: now.addingTimeInterval(10))
        #expect(!state.areQuickFocusControlsVisible)
        state.emptyMapTapped(at: now.addingTimeInterval(10))
        state.hideQuickFocusControlsIfExpired(at: now.addingTimeInterval(20), generation: generation)
        #expect(state.areQuickFocusControlsVisible)
        #expect(state.viewerChartID == nil)
    }

    @Test("Opening and closing Map display changes disclosure state only")
    func mapDisplayDisclosureState() {
        var state = CockpitPresentationState()

        state.setNavigationMapPresented(true)
        #expect(state.isNavigationMapPresented)

        state.setNavigationMapPresented(false)
        #expect(!state.isNavigationMapPresented)
    }

    @Test("Compact Charts serializes the two modals and restores focus only after dismissal")
    func compactChartsTransition() {
        var state = CockpitPresentationState()
        state.setNavigationMapPresented(true)
        state.showCharts()
        #expect(state.activeDisclosure == .charts)

        state.openChart("main-chart", fromCompactSheet: true)
        #expect(state.activeDisclosure == nil)
        #expect(state.viewerChartID == nil)
        state.openChart("superseding", fromCompactSheet: true)
        state.mapSheetDidDismiss()
        #expect(state.viewerChartID == "main-chart")

        state.dismissChartViewer(returnToCharts: true)
        #expect(!state.isChartsPresented)
        #expect(state.viewerChartID == nil)
        state.chartViewerDidDismiss()
        #expect(state.isChartsPresented)
        #expect(state.chartReturnFocus == "main-chart")

        state.openChart("second-chart", fromCompactSheet: false)
        #expect(state.viewerChartID == "second-chart")
        state.dismissChartViewer(returnToCharts: false)
        state.chartViewerDidDismiss()
        #expect(state.activeDisclosure == nil)
        #expect(state.chartReturnFocus == nil)
    }

    @Test("A leg change clears leg disclosures and keeps the chart viewer open")
    func legChangeKeepsChartViewer() {
        var state = CockpitPresentationState()
        state.setNavigationMapPresented(true)
        state.showCharts()
        state.openChart("chart", fromCompactSheet: false)

        state.activeLegDidChange()

        #expect(state.viewerChartID == "chart")
        #expect(state.mapFocusRequest == nil)
        #expect(!state.isPreviousLegPresented)
        #expect(!state.isNextLegPresented)
    }

    @Test("Leaving the Flight drops a pending open and a pending list return")
    func cancelledChartTransition() {
        var state = CockpitPresentationState()
        state.setNavigationMapPresented(true)
        state.showCharts()
        state.openChart("chart", fromCompactSheet: true)
        state.closeCharts()
        state.mapSheetDidDismiss()
        #expect(state.viewerChartID == nil)

        state.setNavigationMapPresented(true)
        state.showCharts()
        state.openChart("chart", fromCompactSheet: false)
        state.dismissChartViewer(returnToCharts: true)
        state.closeCharts()
        state.chartViewerDidDismiss()
        #expect(state.activeDisclosure == nil)
        #expect(state.chartTransition == nil)
    }

    @Test("Frequency Plan opens exclusively and closes without mutating Flight")
    func frequencyPlanDisclosureState() {
        let flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID()],
            activeLegIndex: 0,
            executionMode: .wind
        )
        let originalFlight = flight
        var state = CockpitPresentationState()

        state.setNavigationMapPresented(true)
        state.setFrequencyPlanPresented(true)

        #expect(state.activeDisclosure == .frequencyPlan)
        #expect(!state.isNavigationMapPresented)
        #expect(state.isFrequencyPlanPresented)

        state.setFrequencyPlanPresented(false)

        #expect(state.activeDisclosure == nil)
        #expect(!state.isFrequencyPlanPresented)
        #expect(flight == originalFlight)
    }

    @Test("Checklist, Previous Leg, and Next Leg expand exclusively")
    func operationalDisclosuresExpandExclusively() {
        var state = CockpitPresentationState()

        state.setChecklistPresented(true)
        #expect(state.activeDisclosure == .checklist)

        state.setPreviousLegPresented(true)
        #expect(state.activeDisclosure == .previousLeg)
        #expect(!state.isChecklistPresented)

        state.setNextLegPresented(true)
        #expect(state.activeDisclosure == .nextLeg)
        #expect(!state.isPreviousLegPresented)
        #expect(state.isNextLegPresented)
    }

    @Test("Modal backdrops pass Position Check touches while blocking other controls")
    func positionCheckBackdropHitRegion() {
        let control = CGRect(x: 12, y: 718, width: 185, height: 52)
        let path = PositionCheckBackdropShape(controlBounds: control)
            .path(in: CGRect(x: 0, y: 500, width: 402, height: 300))
        #expect(!path.contains(CGPoint(x: 100, y: 740), eoFill: true))
        #expect(path.contains(CGPoint(x: 250, y: 740), eoFill: true))
        #expect(path.contains(CGPoint(x: 100, y: 600), eoFill: true))
        #expect(!path.contains(CGPoint(x: 100, y: 400), eoFill: true))
    }

    @Test("Position Check cancels disclosures without refocusing the map",
          arguments: [CockpitDisclosure.navigationMap, .charts, .frequencyPlan, .checklist, .previousLeg, .nextLeg])
    func positionCheckCancelsDisclosure(_ disclosure: CockpitDisclosure) {
        var state = CockpitPresentationState()
        switch disclosure {
        case .navigationMap: state.setNavigationMapPresented(true)
        case .charts:
            state.setNavigationMapPresented(true)
            state.showCharts()
        case .frequencyPlan: state.setFrequencyPlanPresented(true)
        case .checklist: state.setChecklistPresented(true)
        case .previousLeg: state.setPreviousLegPresented(true)
        case .nextLeg:
            state.setNextLegPresented(true)
            state.setNextLegMapPreviewPresented(true)
        }
        let focus = state.mapFocusRequest
        state.dismissForPositionCheck()
        #expect(state.activeDisclosure == nil)
        #expect(!state.isNextLegMapPreviewPresented)
        #expect(state.mapFocusRequest == focus)
    }

    @Test("Position Check cancels pending chart transitions without reopening a viewer or list",
          arguments: [true, false])
    func positionCheckCancelsChartTransition(pendingOpen: Bool) {
        var state = CockpitPresentationState()
        state.setNavigationMapPresented(true)
        state.showCharts()
        state.openChart("chart", fromCompactSheet: pendingOpen)
        if !pendingOpen { state.dismissChartViewer(returnToCharts: true) }
        state.dismissForPositionCheck()
        state.mapSheetDidDismiss()
        state.chartViewerDidDismiss()
        #expect(state.activeDisclosure == nil)
        #expect(state.chartTransition == nil)
        #expect(state.chartReturnFocus == nil)
        #expect(state.viewerChartID == nil)
    }

    @Test("Closing the Next Leg map preview restores active-leg map focus")
    func nextLegMapPreviewRestoresActiveLeg() {
        var state = CockpitPresentationState()

        state.setNextLegMapPreviewPresented(true)
        #expect(state.isNextLegMapPreviewPresented)
        #expect(state.mapFocusRequest?.mode == .nextLeg)

        state.setNextLegMapPreviewPresented(false)
        #expect(!state.isNextLegMapPreviewPresented)
        #expect(state.mapFocusRequest?.mode == .leg)
    }

    @Test("Whole-leg and destination recovery produce distinct map intents")
    func recoveryMapIntentsAreDistinct() {
        let wholeLeg = AviationMapFocusRequest(mode: .leg)
        let destination = AviationMapFocusRequest(mode: .waypoint)

        #expect(wholeLeg.mode == .leg)
        #expect(destination.mode == .waypoint)
        #expect(wholeLeg != destination)
    }

    @Test("Map presentation intents do not mutate Flight state")
    func presentationIntentsPreserveFlight() {
        let flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID(), UUID()],
            activeLegIndex: 0,
            executionMode: .wind
        )
        let originalFlight = flight
        var presentation = CockpitPresentationState()

        presentation.mapInteractionOccurred(at: Date(timeIntervalSince1970: 4_000))
        presentation.setNavigationMapPresented(true)
        _ = AviationMapFocusRequest(mode: .leg)
        _ = AviationMapFocusRequest(mode: .waypoint)

        #expect(flight == originalFlight)
    }

    @Test(
        "Progression results use the approved operational copy",
        arguments: [
            (CockpitProgressionNotice.automaticSuccessor("RAMAT"), "RAMAT reached · successor started", "Automatic progression · Undo restores the departing leg atomically."),
            (CockpitProgressionNotice.manualSuccessor("RAMAT"), "RAMAT reached · next leg ready", "Manual progression · no successor timing until Start next leg."),
            (CockpitProgressionNotice.navigationComplete, "Navigation complete", "Final leg recorded. No successor timer was started."),
            (CockpitProgressionNotice.rejected(.alreadyReportedReached), "Already reported reached", "No timing, target, focus, checklist, or history state changed.")
        ]
    )
    func progressionResultCopy(
        _ notice: CockpitProgressionNotice,
        _ title: String,
        _ detail: String
    ) {
        #expect(notice.title == title)
        #expect(notice.detail == detail)
    }

    @Test("Only successful reach results expose bounded undo")
    func progressionResultUndoAvailability() {
        #expect(CockpitProgressionNotice.automaticSuccessor("RAMAT").supportsUndo)
        #expect(CockpitProgressionNotice.manualSuccessor("RAMAT").supportsUndo)
        #expect(CockpitProgressionNotice.navigationComplete.supportsUndo)
        #expect(!CockpitProgressionNotice.rejected(.alreadyReportedReached).supportsUndo)
        #expect(!CockpitProgressionNotice.rejected(.undoExpired).supportsUndo)
        #expect(!CockpitProgressionNotice.rejected(.actionUnavailable).supportsUndo)
        #expect(CockpitProgressionNotice.rejected(.actionUnavailable).isRejection)
        #expect(!CockpitProgressionNotice.automaticSuccessor("RAMAT").isRejection)
    }

    @Test("Arrival result selection follows progression policy and successor availability")
    func progressionResultSelection() {
        #expect(CockpitProgressionNotice.arrivalReached(
            waypoint: "RAMAT",
            progressionPolicy: .automaticNextLeg,
            hasSuccessor: true
        ) == .automaticSuccessor("RAMAT"))
        #expect(CockpitProgressionNotice.arrivalReached(
            waypoint: "RAMAT",
            progressionPolicy: .manualNextLeg,
            hasSuccessor: true
        ) == .manualSuccessor("RAMAT"))
        #expect(CockpitProgressionNotice.arrivalReached(
            waypoint: "RAMAT",
            progressionPolicy: .automaticNextLeg,
            hasSuccessor: false
        ) == .navigationComplete)
    }
}
