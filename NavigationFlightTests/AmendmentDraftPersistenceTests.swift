import Foundation
import Testing
@testable import NavigationFlight

@MainActor
@Suite("Unfinished amendment persistence")
struct AmendmentDraftPersistenceTests {
    @Test(arguments: [AmendmentDisarmRequest.Disposition.edit, .discard])
    func stagedDisarmRequiresConfirmedCancellationBeforeRecovery(disposition: AmendmentDisarmRequest.Disposition) async throws {
        let cockpit = try state()
        var flight = try #require(cockpit.flight)
        let route = try #require(cockpit.routeForAmendment)
        let draft = try #require(cockpit.routeAmendmentDraft)
        let amendment = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        try flight.installPendingAmendment(amendment, in: #require(cockpit.flightPlan))
        let request = AmendmentDisarmRequest(amendmentID: amendment.id, operationID: UUID(),
            disposition: disposition, timestamp: Date(timeIntervalSince1970: 1_010), elapsedSeconds: 10)
        let store = InMemoryAmendmentDraftStore()
        let persistence = AmendmentDraftPersistence(store: store)
        try await persistence.stageDisarm(request, draft: draft, recordingSequence: 4)
        let armed = flight
        let cold = AmendmentDraftPersistence(store: store)
        #expect(await cold.recover(flight: armed, route: route, lastAmendmentSequence: 3) == nil)
        #expect(cold.stagedDisarms[flight.id] == request)
        #expect(flight == armed)
        // A boundary Undo can return to the same Armed identity after this request
        // was staged. Its later journal fence must still supersede the old intent.
        let afterUndo = AmendmentDraftPersistence(store: store)
        #expect(await afterUndo.recover(flight: armed, route: route, lastAmendmentSequence: 6) == nil)
        #expect(afterUndo.stagedDisarms[flight.id] == nil)
        try flight.cancelPendingAmendment(id: amendment.id)
        let unconfirmed = AmendmentDraftPersistence(store: store)
        #expect(await unconfirmed.recover(flight: flight, route: route, lastAmendmentSequence: 4) == nil)
        #expect(unconfirmed.stagedDisarms[flight.id] == nil)
        let superseded = AmendmentDraftPersistence(store: store)
        #expect(await superseded.recover(flight: flight, route: route, lastAmendmentSequence: 6,
            cancelledOperations: [request.operationID: 4]) == nil)
        #expect(superseded.stagedDisarms[flight.id] == nil)
        let cancelled = AmendmentDraftPersistence(store: store)
        #expect(await cancelled.recover(flight: flight, route: route, lastAmendmentSequence: 4,
            cancelledOperations: [request.operationID: 4]) == nil)
        #expect(cancelled.stagedDisarms[flight.id] == request)
        // No editable preparation until both durable boundaries complete.
        let saved = try await cancelled.finishDisarm(flightID: flight.id, recordingSequence: 5)
        if disposition == .edit {
            let restored = try RouteAmendmentDraft(recovering: #require(saved), flightID: flight.id, route: route)
            #expect(restored.reviewLegs(on: route).map(\.entry) == draft.reviewLegs(on: route).map(\.entry))
            let final = AmendmentDraftPersistence(store: store)
            #expect(await final.recover(flight: flight, route: route, lastAmendmentSequence: 4) != nil)
        } else {
            #expect(saved == nil)
            #expect(try await store.load(flightID: flight.id) == nil)
        }
        #expect(cancelled.stagedDisarms[flight.id] == nil)
    }

    @Test(arguments: [AmendmentDisarmRequest.Disposition.edit, .discard])
    func disarmFailuresRetainIntentAndRetryIdentity(disposition: AmendmentDisarmRequest.Disposition) async throws {
        let cockpit = try state()
        let draft = try #require(cockpit.routeAmendmentDraft)
        let id = draft.flightID
        let request = AmendmentDisarmRequest(amendmentID: UUID(), operationID: UUID(),
            disposition: disposition, timestamp: Date(timeIntervalSince1970: 1_010), elapsedSeconds: 10)
        let store = InMemoryAmendmentDraftStore(failure: .save)
        let persistence = AmendmentDraftPersistence(store: store)
        await #expect(throws: AmendmentDraftStoreError.self) {
            try await persistence.stageDisarm(request, draft: draft, recordingSequence: 4)
        }
        #expect(persistence.stagedDisarms[id] == request)
        #expect(persistence.statuses[id] == .saveFailed)
        await store.setFailure(nil)
        try await persistence.stageDisarm(request, draft: draft, recordingSequence: 4)
        #expect(try await store.load(flightID: id)?.disarm == request)
        await store.setFailure(disposition == .edit ? .save : .remove)
        await #expect(throws: AmendmentDraftStoreError.self) {
            try await persistence.finishDisarm(flightID: id, recordingSequence: 5)
        }
        #expect(persistence.stagedDisarms[id] == request)
        #expect(try await store.load(flightID: id)?.disarm == request)
        // Normal saves cannot overwrite a staged edit/discard intent.
        persistence.save(draft, recordingSequence: 99)
        await persistence.flush()
        #expect(try await store.load(flightID: id)?.disarm == request)
        await store.setFailure(nil)
        _ = try await persistence.finishDisarm(flightID: id, recordingSequence: 5)
        #expect(persistence.stagedDisarms[id] == nil)
    }

    @Test(arguments: ["stage", "finish", "delete"])
    func uncertainDraftStoreOutcomesDoNotResurrectOrDuplicateIntent(boundary: String) async throws {
        let cockpit = try state()
        var flight = try #require(cockpit.flight)
        let draft = try #require(cockpit.routeAmendmentDraft)
        let route = try #require(cockpit.routeForAmendment)
        let amendment = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        try flight.installPendingAmendment(amendment, in: #require(cockpit.flightPlan))
        let request = AmendmentDisarmRequest(amendmentID: amendment.id, operationID: UUID(),
            disposition: boundary == "delete" ? .discard : .edit,
            timestamp: Date(timeIntervalSince1970: 1_010), elapsedSeconds: 10)
        let store = UncertainDisarmDraftStore(failSave: boundary == "stage" ? 1 : boundary == "finish" ? 2 : nil,
                                             failRemove: boundary == "delete")
        let persistence = AmendmentDraftPersistence(store: store)
        if boundary == "stage" {
            await #expect(throws: AmendmentDraftStoreError.self) {
                try await persistence.stageDisarm(request, draft: draft, recordingSequence: 4)
            }
            let restarted = AmendmentDraftPersistence(store: store)
            #expect(await restarted.recover(flight: flight, route: route, lastAmendmentSequence: 3) == nil)
            #expect(restarted.stagedDisarms[flight.id] == request)
        }
        try await persistence.stageDisarm(request, draft: draft, recordingSequence: 4)
        try flight.cancelPendingAmendment(id: amendment.id)
        if boundary != "stage" {
            await #expect(throws: AmendmentDraftStoreError.self) {
                try await persistence.finishDisarm(flightID: flight.id, recordingSequence: 5)
            }
            let cold = AmendmentDraftPersistence(store: store)
            let recovered = await cold.recover(flight: flight, route: route, lastAmendmentSequence: 4,
                                               cancelledOperations: [request.operationID: 4])
            #expect((recovered != nil) == (boundary == "finish"))
            #expect(cold.stagedDisarms[flight.id] == nil)
        }
        _ = try await persistence.finishDisarm(flightID: flight.id, recordingSequence: 5)
        #expect(persistence.stagedDisarms[flight.id] == nil)
    }

    @Test func acceptedInspectionRejectsEveryEditingIntentAndKeepsValues() throws {
        var cockpit = try state()
        var flight = try #require(cockpit.flight)
        let route = try #require(cockpit.routeForAmendment)
        let draft = try #require(cockpit.routeAmendmentDraft)
        let amendment = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        try flight.installPendingAmendment(amendment, in: #require(cockpit.flightPlan))
        cockpit.installCommittedFlight(flight)
        cockpit.clearAmendmentDraft()
        cockpit.updateRouteAmendment(.open)
        let inspection = try #require(cockpit.routeAmendmentDraft)
        #expect(inspection.isAcceptedInspection)
        let legs = inspection.reviewLegs(on: route)
        let leg = try #require(legs.first)
        cockpit.updateRouteAmendment(.editLeg(leg.id))
        for intent: RouteAmendmentDraft.Intent in [.editLegField(.heading, "123"), .selectLegTime(.minutes, 9),
             .toggleCues, .toggleCheck, .chooseDeparture, .chooseRejoin, .clearRejoin, .undo, .discard,
             .saveLegValues, .removePoint(try #require(inspection.points.first).id)] {
            cockpit.updateRouteAmendment(intent)
        }
        #expect(cockpit.routeAmendmentDraft?.reviewLegs(on: route) == legs)
        #expect(cockpit.flight == flight)
        #expect(!cockpit.isAmendmentPlotting)
        cockpit.updateRouteAmendment(.backToLegReview)
        cockpit.updateRouteAmendment(.plot(.init(position: leg.from,
            legHits: [.original(route.legs[0].id), .proposed(leg.id)])))
        #expect(cockpit.routeAmendmentDraft?.editor?.id == leg.id)
        cockpit.updateRouteAmendment(.closeLegPanel)
        let second = try #require(legs.dropFirst().first)
        cockpit.updateRouteAmendment(.plot(.init(position: leg.to,
            legHits: [.proposed(leg.id), .proposed(second.id)])))
        #expect(cockpit.routeAmendmentDraft?.editor == nil)
        cockpit.updateRouteAmendment(.selectLeg(.proposed(second.id)))
        #expect(cockpit.routeAmendmentDraft?.editor?.id == second.id)
        cockpit.updateRouteAmendment(.backToLegReview)
        cockpit.updateRouteAmendment(.toggleWorkspace)
        #expect(!cockpit.isAmendmentWorkspaceVisible)
        cockpit.updateRouteAmendment(.toggleWorkspace)
        #expect(cockpit.isAmendmentWorkspaceVisible)
        #expect(cockpit.routeAmendmentDraft?.reviewLegs(on: route) == legs)
    }

    @Test(arguments: [false, true])
    func reportedProgressInvalidatesOpenAndHiddenDrafts(hidden: Bool) throws {
        var cockpit = try state()
        if hidden { cockpit.updateRouteAmendment(.pause) }
        let original = try #require(cockpit.routeAmendmentDraft)
        let originalRoute = try #require(cockpit.routeForAmendment)
        let entries = original.reviewLegs(on: originalRoute).map(\.entry)
        try cockpit.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_100))
        let invalid = try #require(cockpit.routeAmendmentDraft)
        let route = try #require(cockpit.routeForAmendment)
        let invalidation = try #require(invalid.departureInvalidation)
        #expect(invalid.step == .staleDeparture)
        #expect(invalid.points == original.points)
        #expect(invalid.departure == original.departure)
        #expect(invalid.rejoin == original.rejoin)
        #expect(invalid.reviewLegs(on: route).map(\.entry) == entries)
        #expect(cockpit.isAmendmentWorkspaceVisible == !hidden)
        #expect(AmendmentLifecycleStatus.project(flight: cockpit.flight, draft: invalid, route: route) == .incomplete)
        cockpit.acknowledgeAmendmentDeparture(invalidation.id)
        cockpit.updateRouteAmendment(.open)
        cockpit.updateRouteAmendment(.pause)
        cockpit.updateRouteAmendment(.open)
        #expect(cockpit.routeAmendmentDraft?.departureInvalidation?.id == invalidation.id)
        #expect(cockpit.routeAmendmentDraft?.departureInvalidation?.acknowledged == true)
        #expect(cockpit.flight?.pendingRouteAmendment == nil)
    }

    @Test(arguments: [0.46, 0.47])
    func reportedSameLegFixInvalidatesOnlyStrictlyLaterProgress(fraction: Double) throws {
        let initial = try state()
        let base = try #require(initial.flightPlan)
        let leg = try #require(base.legs.first)
        let point = IdentificationPoint(id: UUID(), legID: leg.id, progress: .init(fraction: fraction),
            lateralOffset: .init(value: 0), timeLabelArrangement: .init(
                longitudinalOffset: .init(value: 0), lateralOffset: .init(value: 0), rotation: .init(value: 0)))
        let plan = FlightPlan(id: base.id, title: base.title, createdAt: base.createdAt, modifiedAt: base.modifiedAt,
            parameters: base.parameters, waypoints: base.waypoints, legs: base.legs, identificationPoints: [point],
            altitudeChanges: base.altitudeChanges, frequencyChanges: base.frequencyChanges,
            vorDmeReferences: base.vorDmeReferences, operationalContext: base.operationalContext,
            plannedNavigation: base.plannedNavigation)
        var cockpit = CockpitFeatureState()
        try cockpit.accept(plan)
        try cockpit.startLeg(at: Date(timeIntervalSince1970: 1_000))
        cockpit.prepareAmendmentConfirmationFixture(workspaceFixture: true)
        let key = IdentificationPointKey(legID: leg.id, identificationPointID: point.id)
        var reported = try #require(cockpit.flight)
        try reported.reachIdentificationPoint(key: key, orderedActiveLegPointKeys: [key],
                                              at: Date(timeIntervalSince1970: 1_100))
        cockpit.installCommittedFlight(reported)
        #expect(cockpit.routeForAmendment?.firstAvailable.fraction == fraction)
        #expect((cockpit.routeAmendmentDraft?.departureInvalidation != nil) == (fraction > 0.46))
        #expect(cockpit.flight?.pendingRouteAmendment == nil)
    }

    @Test func laterAcknowledgmentSurvivesColdRoundTripAndRenewedInvalidation() throws {
        var cockpit = try state()
        try cockpit.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_100))
        let invalidation = try #require(cockpit.routeAmendmentDraft?.departureInvalidation)
        cockpit.acknowledgeAmendmentDeparture(invalidation.id)
        let saved = try #require(cockpit.routeAmendmentDraft?.persistence)
        let data = try JSONEncoder().encode(saved)
        let decoded = try JSONDecoder().decode(RouteAmendmentDraft.Persistence.self, from: data)
        let flight = try #require(cockpit.flight)
        let route = try #require(cockpit.routeForAmendment)
        let recovered = try RouteAmendmentDraft(recovering: decoded, flightID: flight.id, route: route)
        cockpit.clearAmendmentDraft()
        cockpit.restoreAmendmentDraft(recovered)
        #expect(!cockpit.isAmendmentWorkspaceVisible)
        #expect(cockpit.routeAmendmentDraft?.departureInvalidation == .init(
            id: invalidation.id, departure: invalidation.departure, acknowledged: true))
        cockpit.updateRouteAmendment(.open)
        cockpit.updateRouteAmendment(.chooseDeparture)
        cockpit.updateRouteAmendment(.chooseAnchor(route.firstAvailable))
        #expect(cockpit.routeAmendmentDraft?.departureInvalidation == nil)
        try cockpit.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_200))
        let renewed = try #require(cockpit.routeAmendmentDraft?.departureInvalidation)
        #expect(renewed.id != invalidation.id)
        #expect(!renewed.acknowledged)
        #expect(cockpit.flight?.pendingRouteAmendment == nil)
    }

    @Test func legacySnapshotWithoutAcknowledgmentRechecksRecoveredProgress() throws {
        var cockpit = try state()
        let saved = try #require(cockpit.routeAmendmentDraft?.persistence)
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(saved)) as? [String: Any])
        json.removeValue(forKey: "departureInvalidation")
        let legacy = try JSONDecoder().decode(RouteAmendmentDraft.Persistence.self,
                                             from: JSONSerialization.data(withJSONObject: json))
        try cockpit.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_100))
        let route = try #require(cockpit.routeForAmendment)
        let flight = try #require(cockpit.flight)
        let recovered = try RouteAmendmentDraft(recovering: legacy, flightID: flight.id, route: route)
        #expect(recovered.departureInvalidation?.acknowledged == false)
        #expect(recovered.step == .staleDeparture)
        #expect(recovered.points == cockpit.routeAmendmentDraft?.points)
        #expect(recovered.reviewLegs(on: route).map(\.entry) == cockpit.routeAmendmentDraft?.reviewLegs(on: route).map(\.entry))
    }

    @Test func overtakenRejoinCorrectionCanCancelPauseRecoverCommitAndUndo() throws {
        var cockpit = try state()
        try cockpit.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_100))
        try cockpit.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_200))
        let route = try #require(cockpit.routeForAmendment)
        let original = try #require(cockpit.routeAmendmentDraft)
        cockpit.updateRouteAmendment(.chooseDeparture)
        cockpit.updateRouteAmendment(.clearRejoin)
        #expect(cockpit.routeAmendmentDraft?.rejoin == nil)
        // Neither an autosave nor a restart commits provisional anchor removal.
        #expect(cockpit.routeAmendmentDraft?.persistence == original.persistence)
        cockpit.updateRouteAmendment(.back)
        #expect(cockpit.routeAmendmentDraft?.persistence == original.persistence)
        cockpit.updateRouteAmendment(.chooseDeparture)
        cockpit.updateRouteAmendment(.clearRejoin)
        cockpit.updateRouteAmendment(.pause)
        cockpit.updateRouteAmendment(.open)
        #expect(cockpit.routeAmendmentDraft?.persistence == original.persistence)
        cockpit.updateRouteAmendment(.chooseDeparture)
        cockpit.updateRouteAmendment(.clearRejoin)
        cockpit.updateRouteAmendment(.chooseAnchor(route.firstAvailable))
        #expect(cockpit.routeAmendmentDraft?.departure == route.firstAvailable)
        #expect(cockpit.routeAmendmentDraft?.rejoin == nil)
        #expect(cockpit.routeAmendmentDraft?.departureInvalidation == nil)
        cockpit.updateRouteAmendment(.undo)
        #expect(cockpit.routeAmendmentDraft?.departure == original.departure)
        #expect(cockpit.routeAmendmentDraft?.rejoin == original.rejoin)
        #expect(cockpit.routeAmendmentDraft?.reviewLegs(on: route).map(\.entry)
                == original.reviewLegs(on: route).map(\.entry))
        #expect(cockpit.routeAmendmentDraft?.departureInvalidation != nil)
    }

    @Test(arguments: [(false, false), (false, true), (true, false), (true, true)], [false, true])
    func assistedDepartureCancellationPreservesOverrides(
        selection: (pause: Bool, overtakenRejoin: Bool), estimatesAvailable: Bool
    ) throws {
        let (pause, overtakenRejoin) = selection
        let cockpit = try state()
        let initialRoute = try #require(cockpit.routeForAmendment)
        let inputs = RouteAmendmentEstimator.Inputs(
            mode: .noWind, magneticVariationEast: .init(value: 5),
            planningAirspeed: .init(value: 90), defaultWind: nil)
        var draft = RouteAmendmentDraft(flightID: try #require(cockpit.flight).id, mode: .assisted)
        draft.update(.chooseAnchor(initialRoute.anchor(at: 0, fraction: 0.2)), route: initialRoute)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.2, longitudeDegrees: 35.1))),
                     route: initialRoute, estimateInputs: inputs)
        draft.update(.chooseRejoin, route: initialRoute)
        draft.update(.chooseAnchor(initialRoute.anchor(at: 0, fraction: 0.8)),
                     route: initialRoute, estimateInputs: inputs)
        draft.update(.confirmRejoin, route: initialRoute, estimateInputs: inputs)
        #expect(draft.rejoin != nil)
        let last = try #require(draft.reviewLegs(on: initialRoute).last)
        draft.update(.editLeg(last.id), route: initialRoute, estimateInputs: inputs)
        draft.update(.editLegField(.heading, "123"), route: initialRoute)
        draft.update(.editLegField(.duration, "03:20"), route: initialRoute)
        draft.update(.saveLegValues, route: initialRoute)
        let route = RouteAmendmentRoute(legs: initialRoute.legs, firstAvailable:
            initialRoute.anchor(at: 0, fraction: overtakenRejoin ? 0.9 : 0.5))
        draft.validateDeparture(on: route)
        let original = draft
        let entries = original.reviewLegs(on: route).map(\.entry)
        #expect(entries.last?.magneticHeading == 123)
        #expect(entries.last?.durationSeconds == 200)
        #expect(entries.last?.estimateProvenance?.headingOverridden == true)
        #expect(entries.last?.estimateProvenance?.durationOverridden == true)
        draft.update(.chooseDeparture, route: route)
        draft.update(.clearRejoin, route: route)
        draft.update(pause ? .pause : .back, route: route,
                     estimateInputs: estimatesAvailable ? inputs : nil)
        if pause { draft.update(.open, route: route, estimateInputs: inputs) }
        #expect(draft.persistence == original.persistence)
        #expect(draft.reviewLegs(on: route).map(\.entry) == entries)
        let encoded = try JSONEncoder().encode(draft.persistence)
        let saved = try JSONDecoder().decode(RouteAmendmentDraft.Persistence.self, from: encoded)
        let recovered = try RouteAmendmentDraft(recovering: saved, flightID: draft.flightID, route: route)
        #expect(recovered.reviewLegs(on: route).map(\.entry) == entries)
        // Committing replacement still recalculates changed geometry; Undo restores the snapshot.
        draft.update(.chooseDeparture, route: route)
        draft.update(.clearRejoin, route: route)
        draft.update(.chooseAnchor(route.firstAvailable), route: route, estimateInputs: inputs)
        #expect(draft.departure == route.firstAvailable)
        #expect(draft.rejoin == nil)
        #expect(draft.reviewLegs(on: route).first?.entry.estimateProvenance?.headingOverridden == false)
        draft.update(.undo, route: route, estimateInputs: inputs)
        #expect(draft.reviewLegs(on: route).map(\.entry) == entries)
        #expect(draft.rejoin == original.rejoin)
    }

    @Test func cancellingDepartureUpdatePreservesWorkAndReplacementClearsOnlyChangedGeometry() throws {
        var cockpit = try state()
        let initialRoute = try #require(cockpit.routeForAmendment)
        let firstLeg = try #require(cockpit.routeAmendmentDraft?.reviewLegs(on: initialRoute).first)
        cockpit.updateRouteAmendment(.editLeg(firstLeg.id))
        cockpit.updateRouteAmendment(.editLegField(.visualReference, "Retained first-leg cue"))
        cockpit.updateRouteAmendment(.saveLegValues)
        try cockpit.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_100))
        let route = try #require(cockpit.routeForAmendment)
        let before = try #require(cockpit.routeAmendmentDraft)
        let entries = before.reviewLegs(on: route).map(\.entry)
        cockpit.updateRouteAmendment(.chooseDeparture)
        #expect(cockpit.routeAmendmentDraft?.acceptsMapInput == true)
        cockpit.updateRouteAmendment(.chooseAnchor(try #require(before.departure)))
        #expect(cockpit.routeAmendmentDraft?.departure == before.departure)
        cockpit.updateRouteAmendment(.back)
        #expect(cockpit.routeAmendmentDraft?.step == .staleDeparture)
        #expect(cockpit.routeAmendmentDraft?.persistence == before.persistence)
        cockpit.updateRouteAmendment(.chooseDeparture)
        cockpit.updateRouteAmendment(.chooseAnchor(route.firstAvailable))
        let updated = try #require(cockpit.routeAmendmentDraft)
        let changed = updated.reviewLegs(on: route)
        #expect(updated.departure == route.firstAvailable)
        #expect(updated.points == before.points)
        #expect(updated.rejoin == before.rejoin)
        #expect(changed.first?.values == nil)
        #expect(changed.first?.entry.visualReference == "Retained first-leg cue")
        #expect(Array(changed.dropFirst().map(\.entry)) == Array(entries.dropFirst()))
        #expect(updated.departureInvalidation == nil)
        #expect(cockpit.flight?.pendingRouteAmendment == nil)
        cockpit.updateRouteAmendment(.undo)
        #expect(cockpit.routeAmendmentDraft?.departure == before.departure)
        #expect(cockpit.routeAmendmentDraft?.reviewLegs(on: route).map(\.entry) == entries)
        #expect(cockpit.routeAmendmentDraft?.departureInvalidation != nil)
    }

    @Test func equalOccurrenceIsEligibleAndPassivePresentationDoesNotInvalidate() throws {
        var cockpit = try state()
        let draft = try #require(cockpit.routeAmendmentDraft)
        let route = try #require(cockpit.routeForAmendment)
        let departure = try #require(draft.departure)
        var candidate = draft
        candidate.validateDeparture(on: .init(legs: route.legs, firstAvailable: departure))
        #expect(candidate.departureInvalidation == nil)
        candidate.validateDeparture(on: .init(legs: route.legs, firstAvailable:
            route.anchor(at: departure.legIndex, fraction: departure.fraction + 0.01)))
        #expect(candidate.departureInvalidation != nil)
        let leg = route.legs[departure.legIndex]
        let repeated = NavigationLeg(id: UUID(), departure: leg.departure, arrival: leg.arrival,
                                     windOverride: leg.windOverride, remark: leg.remark)
        var repeatedDraft = RouteAmendmentDraft(flightID: draft.flightID)
        let overlapping = RouteAmendmentRoute(legs: [leg, repeated], firstAvailable:
            .init(legIndex: 0, legID: leg.id, fraction: 0))
        repeatedDraft.update(.chooseAnchor(overlapping.anchor(at: 0, fraction: 0.46)), route: overlapping)
        let laterOccurrence = RouteAmendmentRoute(legs: [leg, repeated], firstAvailable:
            overlapping.anchor(at: 1, fraction: 0.46))
        #expect(overlapping.coordinate(at: overlapping.anchor(at: 0, fraction: 0.46))
                == overlapping.coordinate(at: overlapping.anchor(at: 1, fraction: 0.46)))
        repeatedDraft.validateDeparture(on: laterOccurrence)
        #expect(repeatedDraft.departureInvalidation != nil)
        for _ in 0..<3 {
            cockpit.updateRouteAmendment(.pause)
            cockpit.updateRouteAmendment(.open)
        }
        #expect(cockpit.routeAmendmentDraft?.departureInvalidation == nil)
        #expect(cockpit.routeAmendmentDraft?.reviewLegs(on: route).map(\.entry) == draft.reviewLegs(on: route).map(\.entry))
    }

    private func state() throws -> CockpitFeatureState {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "Fixtures/FPLNav/V7/Official/llhz-llib-via-jerusalem-v7.fplnav")
        let data = try Data(contentsOf: url)
        var state = CockpitFeatureState()
        try state.accept(FPLNavDecoder().decode(data), sourceData: data)
        try state.startLeg(at: Date(timeIntervalSince1970: 1_000))
        state.prepareAmendmentConfirmationFixture(workspaceFixture: true)
        return state
    }

    private func partial(_ state: inout CockpitFeatureState) throws {
        let route = try #require(state.routeForAmendment)
        let leg = try #require(state.routeAmendmentDraft?.reviewLegs(on: route).first)
        state.updateRouteAmendment(.editLeg(leg.id))
        state.updateRouteAmendment(.editLegField(.duration, ""))
        state.updateRouteAmendment(.selectLegTime(.seconds, 15))
        state.updateRouteAmendment(.selectLegTime(.minutes, nil))
        state.updateRouteAmendment(.editLegField(.visualReference, "  junction / צומת  "))
        state.updateRouteAmendment(.selectLegCue(.altitude, .value(2600)))
        state.updateRouteAmendment(.toggleCues)
    }

    @Test func losslessPartialEditorAndUndoRoundTrip() async throws {
        var original = try state()
        try partial(&original)
        let flight = try #require(original.flight)
        let route = try #require(original.routeForAmendment)
        let draft = try #require(original.routeAmendmentDraft)
        let store = InMemoryAmendmentDraftStore()
        let persistence = AmendmentDraftPersistence(store: store)
        persistence.save(draft, recordingSequence: 2)
        await persistence.flush()
        let recovered = AmendmentDraftPersistence(store: store)
        let restored = try #require(await recovered.recover(flight: flight, route: route, lastAmendmentSequence: nil))
        #expect(restored.persistence == draft.persistence)
        #expect(restored.isPaused)
        #expect(restored.editor?.entry.minutes == "")
        #expect(restored.editor?.entry.seconds == "15")
        #expect(restored.editor?.entry.visualReference == "  junction / צומת  ")
        var cockpit = CockpitFeatureState()
        cockpit.restore(flightPlan: try #require(original.flightPlan), flight: flight, sourceData: original.flightPlanSourceData)
        cockpit.restoreAmendmentDraft(restored)
        #expect(!cockpit.isAmendmentWorkspaceVisible)
        #expect(cockpit.flight == flight)
        cockpit.updateRouteAmendment(.open)
        #expect(cockpit.routeAmendmentDraft?.editor == draft.editor)
        cockpit.updateRouteAmendment(.saveLegValues)
        original.updateRouteAmendment(.saveLegValues)
        cockpit.updateRouteAmendment(.undo)
        original.updateRouteAmendment(.undo)
        #expect(cockpit.routeAmendmentDraft?.persistence == original.routeAmendmentDraft?.persistence)
        #expect(cockpit.flight == flight)
    }

    @Test func recoveredOpenGeometryResumesDirectDrawingWithoutAddingOnOpen() async throws {
        var cockpit = try state()
        cockpit.updateRouteAmendment(.undo)
        let draft = try #require(cockpit.routeAmendmentDraft)
        #expect(draft.rejoin == nil)
        let flight = try #require(cockpit.flight)
        let route = try #require(cockpit.routeForAmendment)
        let store = InMemoryAmendmentDraftStore()
        let persistence = AmendmentDraftPersistence(store: store)
        persistence.save(draft, recordingSequence: 2)
        await persistence.flush()
        let restored = try #require(await AmendmentDraftPersistence(store: store).recover(
            flight: flight, route: route, lastAmendmentSequence: nil))
        cockpit.clearAmendmentDraft()
        cockpit.restoreAmendmentDraft(restored)
        #expect(!cockpit.isAmendmentWorkspaceVisible)
        cockpit.updateRouteAmendment(.open)
        #expect(cockpit.isAmendmentPlotting)
        #expect(cockpit.routeAmendmentDraft?.points == draft.points)
        #expect(cockpit.routeAmendmentDraft?.step == .drawing)
        let last = try #require(draft.points.last?.position)
        cockpit.updateRouteAmendment(.plot(.init(position: .init(latitudeDegrees: last.latitudeDegrees + 0.01,
                                                                 longitudeDegrees: last.longitudeDegrees + 0.01))))
        #expect(cockpit.routeAmendmentDraft?.points.count == draft.points.count + 1)
        #expect(cockpit.flight == flight)
    }

    @Test func untouchedExitStoresNothing() async throws {
        var cockpit = try state()
        cockpit.clearAmendmentDraft()
        cockpit.updateRouteAmendment(.open)
        let store = InMemoryAmendmentDraftStore()
        let persistence = AmendmentDraftPersistence(store: store)
        persistence.save(try #require(cockpit.routeAmendmentDraft), recordingSequence: 2)
        cockpit.updateRouteAmendment(.pause)
        await persistence.flush()
        #expect(cockpit.routeAmendmentDraft == nil)
        #expect(try await store.load(flightID: #require(cockpit.flight?.id)) == nil)
    }

    @Test func failedSaveRetainsLatestAndRetryPersistsIt() async throws {
        var cockpit = try state()
        let store = InMemoryAmendmentDraftStore(failure: .save)
        let persistence = AmendmentDraftPersistence(store: store)
        let id = try #require(cockpit.flight?.id)
        persistence.save(try #require(cockpit.routeAmendmentDraft), recordingSequence: 2)
        await persistence.flush()
        #expect(persistence.statuses[id] == .saveFailed)
        try partial(&cockpit)
        persistence.save(try #require(cockpit.routeAmendmentDraft), recordingSequence: 2)
        await persistence.flush()
        cockpit.updateRouteAmendment(.pause)
        #expect(cockpit.routeAmendmentDraft?.editor?.entry.seconds == "15")
        await store.setFailure(nil)
        persistence.retry(flightID: id)
        await persistence.flush()
        #expect(persistence.statuses[id] == .saved)
        let flight = try #require(cockpit.flight)
        let restored = try #require(await AmendmentDraftPersistence(store: store).recover(
            flight: flight, route: cockpit.routeForAmendment, lastAmendmentSequence: nil))
        #expect(restored.persistence == cockpit.routeAmendmentDraft?.persistence)
    }

    @Test func failedDeletePreservesDraftThenRetryRemovesIt() async throws {
        let cockpit = try state()
        let store = InMemoryAmendmentDraftStore()
        let persistence = AmendmentDraftPersistence(store: store)
        let id = try #require(cockpit.flight?.id)
        persistence.save(try #require(cockpit.routeAmendmentDraft), recordingSequence: 2)
        await persistence.flush()
        await store.setFailure(.remove)
        #expect(await persistence.discard(flightID: id) == false)
        #expect(persistence.statuses[id] == .deleteFailed)
        #expect(try await store.load(flightID: id) != nil)
        await store.setFailure(nil)
        #expect(await persistence.discard(flightID: id))
        #expect(try await store.load(flightID: id) == nil)
    }

    @Test func flightIsolationClosedAndArmedPrecedence() async throws {
        let cockpit = try state()
        var flight = try #require(cockpit.flight)
        let route = try #require(cockpit.routeForAmendment)
        let store = InMemoryAmendmentDraftStore()
        let persistence = AmendmentDraftPersistence(store: store)
        persistence.save(try #require(cockpit.routeAmendmentDraft), recordingSequence: 2)
        await persistence.flush()
        let other = try #require(try state().flight)
        #expect(await persistence.recover(flight: other, route: route, lastAmendmentSequence: nil) == nil)
        // Durable arm, followed by cancellation, still fences stale preparation.
        await store.setFailure(.remove)
        await persistence.retire(flightID: flight.id)
        #expect(persistence.statuses[flight.id] == nil)
        #expect(try await store.load(flightID: flight.id) != nil)
        #expect(await persistence.recover(flight: flight, route: route, lastAmendmentSequence: 2) == nil)
        let amendment = try PendingRouteAmendment(id: UUID(), draft: #require(cockpit.routeAmendmentDraft), flight: flight, route: route)
        try flight.installPendingAmendment(amendment, in: #require(cockpit.flightPlan))
        #expect(await persistence.recover(flight: flight, route: route, lastAmendmentSequence: nil) == nil)
        #expect(try await store.load(flightID: flight.id) != nil)
        #expect(await persistence.recover(flight: other, route: nil, lastAmendmentSequence: nil) == nil)
        var completed = other
        while completed.legState != .completed {
            if completed.legState == .ready { try completed.startLeg(at: Date(timeIntervalSince1970: 1_000)) }
            try completed.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_000))
        }
        #expect(await persistence.recover(flight: completed, route: route, lastAmendmentSequence: nil) == nil)
    }

    @Test func corruptPayloadIsPreservedAndCannotBeOverwritten() async throws {
        let cockpit = try state()
        let flight = try #require(cockpit.flight)
        let bytes = Data("broken payload".utf8)
        let record = AmendmentDraftRecord(flightID: flight.id, revision: 4, recordingSequence: 2, payload: bytes)
        let store = InMemoryAmendmentDraftStore(records: [flight.id: record])
        let persistence = AmendmentDraftPersistence(store: store)
        #expect(await persistence.recover(flight: flight, route: cockpit.routeForAmendment, lastAmendmentSequence: nil) == nil)
        #expect(persistence.statuses[flight.id] == .recoveryFailed)
        persistence.save(try #require(cockpit.routeAmendmentDraft), recordingSequence: 3)
        persistence.retry(flightID: flight.id)
        await persistence.flush()
        #expect(try await store.load(flightID: flight.id) == record)
    }

    @Test func assistedModeProvenanceAndStaleDepartureSurviveRestart() async throws {
        let cockpit = try state()
        let flight = try #require(cockpit.flight)
        let route = try #require(cockpit.routeForAmendment)
        var draft = RouteAmendmentDraft(flightID: flight.id, mode: .assisted)
        let departure = route.anchor(at: 0, fraction: 0.2)
        draft.update(.chooseAnchor(departure), route: route)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.2, longitudeDegrees: 35.1))), route: route)
        let leg = try #require(draft.reviewLegs(on: route).first)
        draft.update(.editLeg(leg.id), route: route)
        draft.update(.editLegField(.heading, "123"), route: route)
        let savedEditor = draft.editor
        let store = InMemoryAmendmentDraftStore()
        let persistence = AmendmentDraftPersistence(store: store)
        persistence.save(draft, recordingSequence: 2)
        await persistence.flush()
        let staleRoute = RouteAmendmentRoute(legs: route.legs, firstAvailable: route.anchor(at: 0, fraction: 0.8))
        let restored = try #require(await AmendmentDraftPersistence(store: store).recover(
            flight: flight, route: staleRoute, lastAmendmentSequence: nil))
        #expect(restored.mode == .assisted)
        #expect(restored.editor == savedEditor)
        #expect(restored.editor?.entry.estimateProvenance?.headingOverridden == true)
        #expect(restored.step == .staleDeparture)
        #expect(restored.points == draft.points)
        #expect(restored.rejoin == nil)
    }

    @Test func delayedSaveCannotWinOverNewEditsOrRecreateDiscard() async throws {
        var cockpit = try state()
        let id = try #require(cockpit.flight?.id)
        let store = SuspendedDraftStore()
        let persistence = AmendmentDraftPersistence(store: store)
        persistence.save(try #require(cockpit.routeAmendmentDraft), recordingSequence: 2)
        await store.waitForFirstSave()
        try partial(&cockpit)
        let expected = cockpit.routeAmendmentDraft?.persistence
        persistence.save(try #require(cockpit.routeAmendmentDraft), recordingSequence: 2)
        await store.releaseFirstSave()
        await persistence.flush()
        let flight = try #require(cockpit.flight)
        let restored = try #require(await AmendmentDraftPersistence(store: store).recover(
            flight: flight, route: cockpit.routeForAmendment, lastAmendmentSequence: nil))
        #expect(restored.persistence == expected)
        #expect(await persistence.discard(flightID: id))
        #expect(try await store.load(flightID: id) == nil)
    }

    @Test func draftWritesLeaveRecordingAndPlanSnapshotUnchanged() async throws {
        let cockpit = try state()
        let plan = try #require(cockpit.flightPlan)
        let source = try #require(cockpit.flightPlanSourceData)
        let recordingStore = InMemoryFlightRecordingStore()
        let flight = Flight(flightPlanID: plan.id, legIDs: plan.legs.map(\.id), activeLegIndex: 0,
                            executionMode: .noWind, progressionPolicy: .automaticNextLeg)
        let engine = FlightRecordingEngine(store: recordingStore, flight: flight,
                                          flightPlanSnapshot: .init(id: plan.id, title: plan.title,
                                                                   legIDs: flight.legIDs, sourceData: source))
        let started = try await engine.promoteForStartLeg(at: Date(timeIntervalSince1970: 1_000),
                                                         recordingID: UUID(), eventIDs: [UUID(), UUID()])
        let before = try await recordingStore.readSnapshot(id: started.recording.id)
        let persistence = AmendmentDraftPersistence(store: InMemoryAmendmentDraftStore())
        persistence.save(try #require(cockpit.routeAmendmentDraft), recordingSequence: started.recording.nextEventSequence)
        await persistence.flush()
        let after = try await recordingStore.readSnapshot(id: started.recording.id)
        #expect(after == before)
        #expect(after.recording.flightPlanSnapshot.sourceData == source)
        #expect(after.trackSegments == before.trackSegments)
    }

    @Test func failedRetirementRestartCancellationAndNewDraftRoundTrip() async throws {
        var cockpit = try state()
        var flight = try #require(cockpit.flight)
        let route = try #require(cockpit.routeForAmendment)
        let original = try #require(cockpit.routeAmendmentDraft)
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = DiskAmendmentDraftStore(rootDirectory: root, beforeRemove: {
            throw AmendmentDraftStoreError.operationFailed
        })
        try await store.save(.init(flightID: flight.id, revision: 9, recordingSequence: 2,
                                  payload: JSONEncoder().encode(original.persistence)))
        await AmendmentDraftPersistence(store: store).retire(flightID: flight.id)
        #expect(try await store.load(flightID: flight.id)?.revision == 9)
        let amendment = try PendingRouteAmendment(id: UUID(), draft: original, flight: flight, route: route)
        try flight.installPendingAmendment(amendment, in: #require(cockpit.flightPlan))
        let restarted = AmendmentDraftPersistence(store: DiskAmendmentDraftStore(rootDirectory: root))
        #expect(await restarted.recover(flight: flight, route: route, lastAmendmentSequence: 3) == nil)
        #expect(restarted.statuses[flight.id] == nil)
        try flight.cancelPendingAmendment(id: amendment.id)
        try partial(&cockpit)
        let fresh = try #require(cockpit.routeAmendmentDraft)
        restarted.save(fresh, recordingSequence: 5)
        await restarted.flush()
        #expect(restarted.statuses[flight.id] == .saved)
        #expect(try await store.load(flightID: flight.id)?.revision == 10)
        let cold = AmendmentDraftPersistence(store: DiskAmendmentDraftStore(rootDirectory: root))
        let restored = try #require(await cold.recover(flight: flight, route: route, lastAmendmentSequence: 4))
        #expect(restored.persistence == fresh.persistence)
        var expected = fresh
        var actual = restored
        expected.update(.open, route: route)
        actual.update(.open, route: route)
        expected.update(.saveLegValues, route: route)
        actual.update(.saveLegValues, route: route)
        expected.update(.undo, route: route)
        actual.update(.undo, route: route)
        #expect(actual.persistence == expected.persistence)
    }

    @Test(arguments: ["corrupt", "unsupported", "load"])
    func armedLoadFailureRemainsVisibleAfterCancellation(failure: String) async throws {
        let cockpit = try state()
        var flight = try #require(cockpit.flight)
        let route = try #require(cockpit.routeForAmendment)
        let draft = try #require(cockpit.routeAmendmentDraft)
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = root.appending(path: "\(flight.id.uuidString.lowercased()).json")
        let record = AmendmentDraftRecord(flightID: flight.id, revision: 9, recordingSequence: 2,
                                         payload: try JSONEncoder().encode(draft.persistence),
                                         schemaVersion: failure == "unsupported" ? 99 : 1)
        let bytes = failure == "corrupt" ? Data("{broken".utf8) : try JSONEncoder().encode(record)
        try bytes.write(to: file)
        let store = DiskAmendmentDraftStore(rootDirectory: root, beforeLoad: {
            if failure == "load" { throw AmendmentDraftStoreError.operationFailed }
        })
        let amendment = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        try flight.installPendingAmendment(amendment, in: #require(cockpit.flightPlan))
        let armed = flight
        let restarted = AmendmentDraftPersistence(store: store)
        #expect(await restarted.recover(flight: flight, route: route, lastAmendmentSequence: 3) == nil)
        #expect(flight == armed)
        #expect(restarted.statuses[flight.id] == .recoveryFailed)
        try flight.cancelPendingAmendment(id: amendment.id)
        // The editor's existing recoveryFailed gate rejects preparation. Even a
        // direct persistence call must retain the visible error and original bytes.
        restarted.save(draft, recordingSequence: 5)
        await restarted.flush()
        #expect(restarted.statuses[flight.id] == .recoveryFailed)
        restarted.retry(flightID: flight.id)
        await restarted.flush()
        #expect(restarted.statuses[flight.id] == .recoveryFailed)
        #expect(await restarted.discard(flightID: flight.id) == false)
        #expect(restarted.statuses[flight.id] == .recoveryFailed)
        #expect(try Data(contentsOf: file) == bytes)
    }

    @Test func rejectedDiskWriteAndRetryNeverPublishSaved() async throws {
        let cockpit = try state()
        let draft = try #require(cockpit.routeAmendmentDraft)
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = DiskAmendmentDraftStore(rootDirectory: root)
        let newest = AmendmentDraftRecord(flightID: draft.flightID, revision: 9, recordingSequence: 2,
                                         payload: try JSONEncoder().encode(draft.persistence))
        try await store.save(newest)
        let persistence = AmendmentDraftPersistence(store: store)
        persistence.save(draft, recordingSequence: 3)
        await persistence.flush()
        #expect(persistence.statuses[draft.flightID] == .saveFailed)
        persistence.retry(flightID: draft.flightID)
        await persistence.flush()
        #expect(persistence.statuses[draft.flightID] == .saveFailed)
        #expect(try await store.load(flightID: draft.flightID) == newest)
    }

    @Test func diskRejectsOlderRevisionsAndPreservesUnsupportedAndMismatchedBytes() async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = DiskAmendmentDraftStore(rootDirectory: root)
        let id = UUID()
        let newest = AmendmentDraftRecord(flightID: id, revision: 9, recordingSequence: 3, payload: Data("new".utf8))
        try await store.save(newest)
        await #expect(throws: AmendmentDraftStoreError.staleRevision) {
            try await store.save(.init(flightID: id, revision: 2, recordingSequence: 2, payload: Data("old".utf8)))
        }
        #expect(try await store.load(flightID: id) == newest)
        let file = root.appending(path: "\(id.uuidString.lowercased()).json")
        for record in [AmendmentDraftRecord(flightID: id, revision: 10, recordingSequence: 3, payload: Data(), schemaVersion: 99),
                       AmendmentDraftRecord(flightID: UUID(), revision: 10, recordingSequence: 3, payload: Data()),
                       AmendmentDraftRecord(flightID: id, revision: .max, recordingSequence: 3, payload: Data())] {
            let bytes = try JSONEncoder().encode(record)
            try bytes.write(to: file)
            await #expect(throws: (any Error).self) { try await store.load(flightID: id) }
            await #expect(throws: (any Error).self) { try await store.save(newest) }
            #expect(try Data(contentsOf: file) == bytes)
        }
        let corrupt = Data("{corrupt".utf8)
        try corrupt.write(to: file)
        await #expect(throws: AmendmentDraftStoreError.invalidData) { try await store.load(flightID: id) }
        await #expect(throws: (any Error).self) { try await store.save(newest) }
        #expect(try Data(contentsOf: file) == corrupt)
    }
}


private actor SuspendedDraftStore: AmendmentDraftStore {
    private var record: AmendmentDraftRecord?
    private var firstSaveStarted = false
    private var startWaiter: CheckedContinuation<Void, Never>?
    private var releaseWaiter: CheckedContinuation<Void, Never>?

    func waitForFirstSave() async {
        if firstSaveStarted { return }
        await withCheckedContinuation { startWaiter = $0 }
    }

    func releaseFirstSave() { releaseWaiter?.resume(); releaseWaiter = nil }

    func load(flightID: UUID) -> AmendmentDraftRecord? { record?.flightID == flightID ? record : nil }

    func save(_ record: AmendmentDraftRecord) async {
        if !firstSaveStarted {
            firstSaveStarted = true
            startWaiter?.resume()
            startWaiter = nil
            await withCheckedContinuation { releaseWaiter = $0 }
        }
        self.record = record
    }

    func remove(flightID: UUID) { if record?.flightID == flightID { record = nil } }
}


private actor UncertainDisarmDraftStore: AmendmentDraftStore {
    private var record: AmendmentDraftRecord?
    private var saves = 0
    private let failSave: Int?
    private var failRemove: Bool

    init(failSave: Int?, failRemove: Bool) {
        self.failSave = failSave
        self.failRemove = failRemove
    }

    func load(flightID: UUID) -> AmendmentDraftRecord? { record }

    func save(_ record: AmendmentDraftRecord) throws {
        guard self.record.map({ $0.revision <= record.revision }) ?? true else {
            throw AmendmentDraftStoreError.staleRevision
        }
        self.record = record
        saves += 1
        if saves == failSave { throw AmendmentDraftStoreError.operationFailed }
    }

    func remove(flightID: UUID) throws {
        record = nil
        if failRemove {
            failRemove = false
            throw AmendmentDraftStoreError.operationFailed
        }
    }
}
