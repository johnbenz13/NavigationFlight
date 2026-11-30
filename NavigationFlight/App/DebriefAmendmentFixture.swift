import Foundation

#if DEBUG
/// Shared synthetic engine bootstrap for Debrief unit and UI evidence.
@MainActor
enum DebriefAmendmentFixture {
    enum Failure: Error { case invalidTemplate, missingRoute }

    static func id(_ value: UInt8) -> UUID {
        UUID(uuid: (0x25, 0x60, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, value))
    }

    static func sourceData(from template: Data, longLabels: Bool = false) throws -> Data {
        guard var object = try JSONSerialization.jsonObject(with: template) as? [String: Any],
              var project = object["project"] as? [String: Any],
              var navigation = object["navigation"] as? [String: Any],
              var route = navigation["route"] as? [String: Any],
              let waypointTemplate = (route["waypoints"] as? [[String: Any]])?.first,
              let legTemplate = (route["legs"] as? [[String: Any]])?.first,
              var execution = object["execution"] as? [String: Any],
              let timingTemplate = (execution["legs"] as? [[String: Any]])?.first else { throw Failure.invalidTemplate }
        let coordinates = [(32.10, 34.80), (32.16, 34.84), (32.22, 34.88), (32.30, 35.04), (32.38, 35.08)]
        let waypoints = coordinates.enumerated().map { index, coordinate in
            var waypoint = waypointTemplate
            waypoint["id"] = id(UInt8(index + 1)).uuidString
            let name = String(UnicodeScalar(65 + index) ?? "A")
            waypoint["name"] = longLabels ? name + " · Extended synthetic checkpoint name for route history review" : name
            waypoint["position"] = ["latitude": coordinate.0, "longitude": coordinate.1]
            return waypoint
        }
        let legs = (0..<4).map { index in
            var leg = legTemplate
            leg["id"] = id(UInt8(index + 10)).uuidString
            leg["departureWaypointId"] = id(UInt8(index + 1)).uuidString
            leg["arrivalWaypointId"] = id(UInt8(index + 2)).uuidString
            return leg
        }
        let timings = (0..<4).map { index in
            var timing = timingTemplate
            timing["legId"] = id(UInt8(index + 10)).uuidString
            return timing
        }
        project["title"] = "Training flight · amended route history"
        route["waypoints"] = waypoints
        route["waypointOrder"] = (1...5).map { id(UInt8($0)).uuidString }
        route["legs"] = legs
        navigation["route"] = route
        for key in ["identificationPoints", "altitudeChanges", "radioFrequencyChanges", "vorDmeReferences"] {
            navigation[key] = []
        }
        execution["legs"] = timings
        execution["annotations"] = []
        execution["vorDmeReferences"] = []
        object["project"] = project
        object["navigation"] = navigation
        object["execution"] = execution
        return try JSONSerialization.data(withJSONObject: object, options: .sortedKeys)
    }

    @discardableResult
    static func populate(store: any FlightRecordingStore, template: Data, track: String = "full",
                         departureFraction: Double = 1, rejoinIndex: Int = 3,
                         rejoinFraction: Double = 0, sameLeg: Bool = false,
                         includesReplacement: Bool = false, undoDeparture: Bool = false, longLabels: Bool = false) async throws -> FlightRecordingReadSnapshot {
        let source = try sourceData(from: template, longLabels: longLabels)
        let plan = try FPLNavDecoder().decode(source)
        let start = Date(timeIntervalSince1970: 1_795_000_000)
        let flight = Flight(flightPlanID: plan.id, legIDs: plan.legs.map(\.id), activeLegIndex: 0,
                            executionMode: .noWind, progressionPolicy: .automaticNextLeg)
        let engine = FlightRecordingEngine(store: store, flight: flight,
            flightPlanSnapshot: .init(id: plan.id, title: plan.title, legIDs: flight.legIDs, sourceData: source))
        var state = try await engine.promoteForStartLeg(at: start, recordingID: id(100), eventIDs: [id(101), id(102)])

        func amendment(for flight: Flight) throws -> PendingRouteAmendment {
            guard let route = flight.routeForAmendment(in: plan) else { throw Failure.missingRoute }
            var draft = RouteAmendmentDraft(flightID: flight.id, mode: .manual)
            draft.update(.chooseAnchor(route.anchor(at: 1, fraction: departureFraction)), route: route)
            draft.update(.plot(.init(position: .init(latitudeDegrees: 32.24, longitudeDegrees: 35.03))), route: route)
            draft.update(.chooseRejoin, route: route)
            draft.update(.chooseAnchor(route.anchor(at: sameLeg ? 1 : rejoinIndex, fraction: rejoinFraction)), route: route)
            draft.update(.confirmRejoin, route: route)
            draft.update(.review, route: route)
            for (index, leg) in draft.reviewLegs(on: route).enumerated() {
                draft.update(.editLeg(leg.id), route: route)
                draft.update(.editLegField(.heading, "087"), route: route)
                draft.update(.editLegField(.duration, index == 0 ? "03:20" : "04:10"), route: route)
                draft.update(.saveLegValues, route: route)
            }
            return try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route,
                                             replacing: flight.pendingRouteAmendment?.id)
        }

        let first = try amendment(for: state.flight)
        state = try await engine.commit(.confirmPendingAmendment(first, plan: plan,
            at: start.addingTimeInterval(5), elapsed: .seconds(5)))
        if includesReplacement {
            let replacement = try amendment(for: state.flight)
            state = try await engine.commit(.managePendingAmendment(.replace(expectedPendingID: first.id, amendment: replacement),
                plan: plan, at: start.addingTimeInterval(7), elapsed: .seconds(7), eventID: replacement.id))
        }
        guard let pendingID = state.flight.pendingRouteAmendment?.id else { throw Failure.missingRoute }
        state = try await engine.commit(.managePendingAmendment(.cancel(expectedPendingID: pendingID), plan: plan,
            at: start.addingTimeInterval(10), elapsed: .seconds(10), eventID: id(110)))
        let accepted = try amendment(for: state.flight)
        state = try await engine.commit(.confirmPendingAmendment(accepted, plan: plan,
            at: start.addingTimeInterval(15), elapsed: .seconds(15)))

        func report(_ prior: CommittedNavigationTransition, at seconds: Int, event: UInt8) async throws -> CommittedNavigationTransition {
            let map = try AviationMapPresentationFactory().makePresentation(flightPlan: plan, flight: prior.flight)
            let isBoundary = prior.flight.awaitsAmendmentRejoin
                || prior.flight.pendingRouteAmendment?.blocksArrival(at: prior.flight.activeLegIndex) == true
            let identifiers = isBoundary ? [id(event), id(event + 1), id(event + 2)] : [id(event), id(event + 1)]
            return try await engine.commit(.reachCurrentWaypoint(
                orderedActiveLegPointKeys: map.identificationPoints.map(\.id),
                at: start.addingTimeInterval(Double(seconds)), elapsed: .seconds(seconds),
                eventIDs: identifiers,
                expectedLegID: map.destinationTarget.id.legID, expectedTargetID: map.destinationTarget.id.targetID))
        }
        state = try await report(state, at: 60, event: 120)
        let beforeDeparture = state
        state = try await report(state, at: 120, event: 125)
        if undoDeparture {
            state = try await engine.commit(.undoReach(originalEventID: id(125), restoredFlight: beforeDeparture.flight,
                at: start.addingTimeInterval(123), elapsed: .seconds(123), eventID: id(200)))
            state = try await report(state, at: 126, event: 201)
        }
        state = try await report(state, at: 320, event: 130)
        let beforeRejoin = state
        state = try await report(state, at: 570, event: 135)
        state = try await engine.commit(.undoReach(originalEventID: id(135), restoredFlight: beforeRejoin.flight,
            at: start.addingTimeInterval(573), elapsed: .seconds(573), eventID: id(140)))
        state = try await report(state, at: 576, event: 145)
        var seconds = 700
        var event: UInt8 = 150
        while state.flight.legState != .completed {
            state = try await report(state, at: seconds, event: event)
            seconds += 100
            event += 3
        }
        _ = try await engine.commit(.completeNavigation(at: start.addingTimeInterval(Double(seconds)),
            elapsed: .seconds(seconds), eventID: id(170)))
        if track != "zero" {
            let samples = stride(from: 0, through: seconds, by: 10).map { elapsed in
                let fraction = Double(elapsed) / Double(seconds)
                return RecordedTrackSample(coordinate: .init(latitudeDegrees: 32.10 + 0.28 * fraction,
                    longitudeDegrees: 34.80 + 0.28 * fraction), observedAt: start.addingTimeInterval(Double(elapsed)),
                    horizontalAccuracyMeters: track == "poor" ? 500 : 8,
                    altitudeMeters: 1_200, verticalAccuracyMeters: 4,
                    groundSpeedMetersPerSecond: 45, speedAccuracyMetersPerSecond: 1,
                    courseDegrees: 87, courseAccuracyDegrees: 3)
            }
            let batches = track == "gapped" ? [Array(samples.prefix(20)), Array(samples.suffix(20))] : [samples]
            for (index, batch) in batches.enumerated() {
                try await store.appendTrackBatch(.init(recordingID: id(100), segmentID: id(UInt8(180 + index)), samples: batch))
            }
        }
        _ = try await engine.endManually(at: start.addingTimeInterval(Double(seconds + 10)),
            elapsed: .seconds(seconds + 10), eventIDs: [id(175), id(176)], forcedOutcome: .complete)
        return try await store.readSnapshot(id: id(100))
    }
}
#endif
