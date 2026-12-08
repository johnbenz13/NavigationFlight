//
//  NavigationFlightTests.swift
//  NavigationFlightTests
//
//  Created by Jonathan Bensaid on 10/10/2026.
//

import Foundation
import Testing
import UIKit
@testable import NavigationFlight

private final class FixtureLocator {}

struct NavigationFlightTests {
    @MainActor
    @Test(arguments: [RouteAmendmentMode.manual, .assisted], ["complete", "heading", "duration", "zero", "cap", "maximum", "return", "stale", "cue"])
    func preparationReadinessAndScheduledAdmission(mode: RouteAmendmentMode, scenario: String) throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        let start = Date(timeIntervalSince1970: 1_000)
        try state.startLeg(at: start)
        let flight = try #require(state.flight)
        let route = try #require(state.routeForAmendment)
        var draft = RouteAmendmentDraft(flightID: flight.id, mode: mode)
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.46)), route: route)
        draft.update(.chooseRejoin, route: route)
        draft.update(.chooseAnchor(route.anchor(at: 1, fraction: 1)), route: route)
        draft.update(.confirmRejoin, route: route)
        for leg in draft.reviewLegs(on: route) {
            draft.update(.editLeg(leg.id), route: route)
            draft.update(.editLegField(.heading, scenario == "heading" ? "" : "087"), route: route)
            let duration = switch scenario {
            case "duration": ""
            case "zero": "00:00"
            case "cap": "60:00"
            case "maximum": "59:59"
            default: "03:20"
            }
            draft.update(.editLegField(.duration, duration), route: route)
            if scenario == "cue" { draft.update(.editLegField(.frequency, "invalid"), route: route) }
            draft.update(.saveLegValues, route: route)
        }
        if scenario == "return" { draft.update(.chooseRejoin, route: route) }
        var current = flight
        if scenario == "stale" { try current.reachCurrentWaypoint(at: start.addingTimeInterval(60)) }
        let currentRoute = try #require(current.routeForAmendment(in: plan))
        let ready = RouteAmendmentReadiness.project(draft: draft, route: currentRoute)
        let expected = ["complete", "maximum"].contains(scenario)
        #expect(ready.isReady == expected)
        #expect((ready.missingReason == nil) == expected)
        if scenario == "cue" { #expect(ready.missingReason?.contains("optional cues") == true) }
        if expected {
            // Completeness, rather than the obsolete Review step, admits Arm.
            let amendment = try PendingRouteAmendment(id: UUID(), draft: draft, flight: current, route: currentRoute)
            #expect(amendment.startsImmediately != true)
            #expect(amendment.mode == mode)
            #expect(amendment.replacementLegs.allSatisfy { $0.durationSeconds == (scenario == "maximum" ? 3599 : 200) })
        } else {
            #expect(throws: PendingRouteAmendment.Validation.self) {
                try PendingRouteAmendment(id: UUID(), draft: draft, flight: current, route: currentRoute)
            }
        }
        #expect(state.flight == flight)
        #expect(state.flight?.pendingRouteAmendment == nil)
    }

    @MainActor
    @Test(arguments: [RouteAmendmentMode.manual, .assisted])
    func amendmentModeIsCapturedUntilTheNextDraft(_ initial: RouteAmendmentMode) throws {
        var state = CockpitFeatureState()
        try state.accept(try twoLegFlight())
        try state.startLeg(at: Date(timeIntervalSince1970: 1000))
        let route = try #require(state.routeForAmendment)
        state.updateRouteAmendment(.open, mode: initial)
        state.updateRouteAmendment(.chooseAnchor(route.anchor(at: 0, fraction: 0.2)))
        state.updateRouteAmendment(.pause)
        let next: RouteAmendmentMode = initial == .manual ? .assisted : .manual
        state.updateRouteAmendment(.open, mode: next)
        #expect(state.routeAmendmentDraft?.mode == initial)
        state.updateRouteAmendment(.discard)
        state.updateRouteAmendment(.open, mode: next)
        #expect(state.routeAmendmentDraft?.mode == next)
    }

    @MainActor
    @Test func assistedGeometryOverrideUndoAndSavedProvenance() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 1000))
        let route = try #require(state.routeForAmendment)
        state.updateRouteAmendment(.open, mode: .assisted)
        state.updateRouteAmendment(.chooseAnchor(route.anchor(at: 0, fraction: 0.2)))
        for offset in [0.01, 0.02] {
            let start = route.coordinate(at: route.anchor(at: 0, fraction: 0.2))
            state.updateRouteAmendment(.plot(.init(position: .init(
                latitudeDegrees: start.latitudeDegrees + offset,
                longitudeDegrees: start.longitudeDegrees + 0.01))))
        }
        state.updateRouteAmendment(.chooseRejoin)
        state.updateRouteAmendment(.chooseAnchor(route.anchor(at: 1, fraction: 1)))
        var draft = try #require(state.routeAmendmentDraft)
        let inputs = RouteAmendmentEstimator.Inputs(mode: .noWind, magneticVariationEast: .init(value: 5),
                                                  planningAirspeed: .init(value: 90), defaultWind: nil)
        let first = try #require(draft.reviewLegs(on: route).first)
        #expect(first.entry.values != nil)
        #expect(first.entry.estimateProvenance?.source == .noWind)
        draft.update(.editLeg(first.id), route: route, estimateInputs: inputs)
        draft.update(.selectLegTime(.minutes, 3), route: route, estimateInputs: inputs)
        draft.update(.selectLegTime(.seconds, 0), route: route, estimateInputs: inputs)
        draft.update(.editLegField(.visualReference, "Preserved cue"), route: route)
        draft.update(.saveLegValues, route: route)
        let before = draft.reviewLegs(on: route)
        #expect(before[0].entry.durationSeconds == 180)
        #expect(before[0].entry.estimateProvenance?.durationOverridden == true)
        let point = try #require(draft.points.first)
        let moved = WGS84Coordinate(latitudeDegrees: point.position.latitudeDegrees + 0.002,
                                    longitudeDegrees: point.position.longitudeDegrees + 0.001)
        draft.update(.plot(.init(position: moved, correction: .move(point.id))), route: route, estimateInputs: inputs)
        let after = draft.reviewLegs(on: route)
        #expect(after.count == 3)
        for index in 0..<2 {
            let leg = after[index]
            let result = RouteAmendmentEstimator.estimate(from: leg.from, to: leg.to, inputs: inputs)
            var expected = before[index].entry
            expected.prefill(result, geometryUpdated: true)
            #expect(leg.entry == expected)
            #expect(leg.entry.estimateStatus == "Estimates updated")
        }
        #expect(after[2] == before[2])
        draft.update(.undo, route: route, estimateInputs: nil)
        #expect(draft.reviewLegs(on: route) == before)
        draft.update(.removePoint(point.id), route: route, estimateInputs: inputs)
        let merged = draft.reviewLegs(on: route)
        #expect(merged.count == 2)
        #expect(merged[0].entry.estimateStatus == "Estimates updated")
        #expect(merged[1].id == before[2].id)
        #expect(merged[1].from == before[2].from && merged[1].to == before[2].to)
        #expect(merged[1].entry == before[2].entry)
        draft.update(.undo, route: route, estimateInputs: nil)
        #expect(draft.reviewLegs(on: route) == before)
        draft.update(.pause, route: route)
        draft.update(.resume, route: route, estimateInputs: nil)
        #expect(draft.reviewLegs(on: route) == before)
        let values = try #require(before[0].entry.values)
        let stop = PendingRouteAmendment.Stop(id: UUID(), name: "Test", position: first.from)
        let saved = PendingRouteAmendment.Leg(id: UUID(), from: stop, to: stop, values: values)
        let restored = try JSONDecoder().decode(PendingRouteAmendment.Leg.self, from: JSONEncoder().encode(saved))
        #expect(restored.estimateProvenance == values.estimateProvenance)
        var legacy = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(saved)) as? [String: Any])
        legacy.removeValue(forKey: "estimateProvenance")
        let oldArchive = try JSONDecoder().decode(PendingRouteAmendment.Leg.self,
                                                from: JSONSerialization.data(withJSONObject: legacy))
        #expect(oldArchive.estimateProvenance == nil)
        #expect(RouteAmendmentLegEntry(values: values).estimateProvenance == before[0].entry.estimateProvenance)
        let flight = try #require(state.flight)
        draft.update(.review, route: route)
        let pending = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        let archive = try JSONDecoder().decode(PendingRouteAmendment.self, from: JSONEncoder().encode(pending))
        let recovered = RouteAmendmentDraft(replacing: archive, on: route).reviewLegs(on: route)
        #expect(recovered.map { $0.entry.values } == before.map { $0.entry.values })
        #expect(recovered.map { $0.entry.estimateProvenance } == before.map { $0.entry.estimateProvenance })
        #expect(state.flight?.pendingRouteAmendment == nil)
    }

    @MainActor
    @Test func assistedUnavailableAndOutOfRangePrefillRequirePilotEntry() {
        var entry = RouteAmendmentLegEntry()
        entry.prefill(.unavailable, geometryUpdated: false)
        #expect(entry.heading.isEmpty && entry.duration.isEmpty)
        #expect(entry.values == nil)
        entry[.heading] = "087"
        entry.selectTime(.minutes, value: 3)
        #expect(entry.values?.durationSeconds == 180)
        entry.prefill(.available(direction: .init(value: 359.8), durationSeconds: 3600, provenance: .noWind),
                      geometryUpdated: true)
        #expect(entry.magneticHeading == 360)
        #expect(entry.durationSeconds == nil)
        #expect(entry.values == nil)
    }

    @MainActor
    @Test(arguments: [RouteAmendmentMode.manual, .assisted])
    func preparationMapAidsUseWorkingDurationIndependentlyOfDrift(_ mode: RouteAmendmentMode) {
        let from = AviationMapCoordinate(latitude: 32, longitude: 35)
        let to = AviationMapCoordinate(latitude: 32.03, longitude: 35.03)
        func aids(_ seconds: Int?, _ drift: Bool) -> ([AviationMapMinuteMarker], [AviationMapDriftReferenceArm]) {
            AviationMapSymbology.preparationAids(from: from, to: to, duration: seconds,
                                                mode: mode, showsDrift: drift, driftAngle: 10)
        }
        let initial = aids(135, true)
        let edited = aids(180, false)
        if mode == .manual {
            #expect(initial.0.isEmpty && initial.1.isEmpty && edited.0.isEmpty && edited.1.isEmpty)
        } else {
            #expect(initial.0.map(\.fraction) == [60.0 / 135, 120.0 / 135])
            #expect(edited.0.map(\.fraction) == [1.0 / 3, 2.0 / 3, 1])
            #expect(initial.1.count == 2 && edited.1.isEmpty)
            #expect(aids(180, true).0 == edited.0)
            #expect(edited.0.allSatisfy { $0.fraction <= 1 })
            #expect(aids(nil, false).0.isEmpty)
        }
    }

    @MainActor
    @Test(arguments: [0, 1, 2])
    func pointCorrectionRetainsOnlySurvivingEdgesAndUndoRestoresAllFields(_ index: Int) throws {
        let (route, original) = try correctionDraft()
        let before = original.reviewLegs(on: route)
        let point = original.points[index]
        var draft = original
        let moved = WGS84Coordinate(latitudeDegrees: point.position.latitudeDegrees + 0.001,
                                    longitudeDegrees: point.position.longitudeDegrees + 0.002)
        draft.update(.plot(.init(position: moved, correction: .move(point.id))), route: route)
        let after = draft.reviewLegs(on: route)
        #expect(draft.points[index].position == moved)
        for edge in before.indices {
            let affected = edge == index || edge == index + 1
            #expect(after[edge].entry.altitude == before[edge].entry.altitude)
            #expect(after[edge].entry.frequency == before[edge].entry.frequency)
            #expect(after[edge].entry.visualReference == before[edge].entry.visualReference)
            if affected {
                #expect(after[edge].entry.heading.isEmpty)
                #expect(after[edge].entry.minutes.isEmpty && after[edge].entry.seconds.isEmpty)
            } else {
                #expect(after[edge].entry == before[edge].entry)
            }
        }
        draft.update(.undo, route: route)
        #expect(draft.points == original.points)
        #expect(draft.departure == original.departure && draft.rejoin == original.rejoin)
        #expect(draft.selectedPointID == original.selectedPointID)
        #expect(draft.reviewLegs(on: route) == before)

        draft.update(.removePoint(point.id), route: route)
        let remaining = draft.reviewLegs(on: route)
        #expect(remaining.count == before.count - 1)
        #expect(remaining[index].entry == RouteAmendmentLegEntry())
        for leg in remaining where leg.id != remaining[index].id {
            #expect(leg.entry == before.first(where: { $0.id == leg.id })?.entry)
        }
        draft.update(.undo, route: route)
        #expect(draft.reviewLegs(on: route) == before)
        #expect(draft.points == original.points)
    }

    @MainActor
    @Test(arguments: [true, false])
    func anchorCorrectionRejectsInvalidDropsAndRecoversDeletion(_ isDeparture: Bool) throws {
        let (route, original) = try correctionDraft()
        let target = try #require(original.correctionPoints(on: route).first {
            $0.name == (isDeparture ? "Departure" : "Rejoin")
        })
        var draft = original
        let before = original.reviewLegs(on: route)
        let invalid = isDeparture ? try #require(original.rejoin) : try #require(original.departure)
        draft.update(.plot(.init(position: route.coordinate(at: invalid), anchors: [invalid],
                                  isRouteTap: true, correction: .move(target.id))), route: route)
        #expect(draft.departure == original.departure && draft.rejoin == original.rejoin)
        #expect(draft.reviewLegs(on: route) == before)
        #expect(draft.selectedPointID == original.selectedPointID)
        #expect(draft.message != nil)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 50, longitudeDegrees: 50),
                                  correction: .move(target.id))), route: route)
        #expect(draft.reviewLegs(on: route) == before)

        draft.update(.offerPointDeletion(target.id), route: route)
        draft.update(.dismissPointDeletion, route: route)
        #expect(draft.reviewLegs(on: route) == before)
        draft.update(.removePoint(target.id), route: route)
        #expect(draft.points == original.points)
        #expect(isDeparture ? draft.departure == nil : draft.rejoin == nil)
        let surviving = draft.reviewLegs(on: route)
        #expect(surviving.count == before.count - 1)
        #expect(surviving.allSatisfy { leg in before.first(where: { $0.id == leg.id })?.entry == leg.entry })
        draft.update(.undo, route: route)
        #expect(draft.reviewLegs(on: route) == before)
        #expect(draft.departure == original.departure && draft.rejoin == original.rejoin)

        draft.update(.removePoint(target.id), route: route)
        let replacement = route.anchor(at: isDeparture ? 0 : 1, fraction: isDeparture ? 0.3 : 0.7)
        draft.update(.plot(.init(position: route.coordinate(at: replacement), anchors: [replacement], isRouteTap: true)), route: route)
        #expect(isDeparture ? draft.departure == replacement : draft.rejoin == replacement)
        #expect(draft.points == original.points)

        draft = original
        draft.update(.movePoint(target.id), route: route)
        draft.update(.plot(.init(position: route.coordinate(at: replacement), anchors: [replacement], isRouteTap: true)), route: route)
        #expect(isDeparture ? draft.departure == replacement : draft.rejoin == replacement)
        let changed = draft.reviewLegs(on: route)[isDeparture ? 0 : before.count - 1]
        #expect(changed.entry.heading.isEmpty)
        #expect(changed.entry.visualReference == before[isDeparture ? 0 : before.count - 1].entry.visualReference)
        draft.update(.undo, route: route)
        #expect(draft.reviewLegs(on: route) == before)
    }

    @MainActor
    @Test func anchorCorrectionsRespectProgressAndCanonicalOccurrences() throws {
        let (route, original) = try correctionDraft()
        let remaining = RouteAmendmentRoute(legs: route.legs, firstAvailable: route.anchor(at: 0, fraction: 0.1))
        var draft = original
        let departure = try #require(draft.correctionPoints(on: remaining).first { $0.name == "Departure" })
        let completed = route.anchor(at: 0, fraction: 0.05)
        let before = draft.reviewLegs(on: remaining)
        draft.update(.plot(.init(position: route.coordinate(at: completed), anchors: [completed],
                                  isRouteTap: true, correction: .move(departure.id))), route: remaining)
        #expect(draft.departure == original.departure)
        #expect(draft.reviewLegs(on: remaining) == before)
        #expect(draft.message != nil)

        let rejoin = try #require(draft.correctionPoints(on: remaining).first { $0.name == "Rejoin" })
        let crossing = [route.anchor(at: 0, fraction: 0.7), route.anchor(at: 1, fraction: 0.7)]
        draft.update(.plot(.init(position: route.coordinate(at: crossing[0]), anchors: crossing,
                                  isRouteTap: true, correction: .move(rejoin.id))), route: remaining)
        #expect(draft.rejoin == original.rejoin)
        #expect(draft.reviewLegs(on: remaining) == before)
        #expect(draft.message != nil)

        let shared = route.anchor(at: 0, fraction: 1)
        draft.update(.plot(.init(position: route.coordinate(at: shared),
                                  anchors: [shared, route.anchor(at: 1, fraction: 0)],
                                  isRouteTap: true, correction: .move(rejoin.id))), route: remaining)
        #expect(draft.rejoin == shared)
        draft.update(.undo, route: remaining)
        #expect(draft.reviewLegs(on: remaining) == before)
        let sameLeg = route.anchor(at: 0, fraction: 0.8)
        draft.update(.plot(.init(position: route.coordinate(at: sameLeg), anchors: [sameLeg],
                                  isRouteTap: true, correction: .move(rejoin.id))), route: remaining)
        #expect(draft.rejoin == sameLeg)
        #expect(draft.points == original.points)
    }

    @MainActor
    @Test func correctionRejectionCancellationAndOperationalIsolation() throws {
        let (route, original) = try correctionDraft()
        var draft = original
        let point = try #require(draft.points.first)
        let originalLegs = draft.reviewLegs(on: route)
        let adjacent = try #require(draft.departure)
        draft.update(.plot(.init(position: route.coordinate(at: adjacent), correction: .move(point.id))), route: route)
        #expect(draft.points == original.points)
        #expect(draft.reviewLegs(on: route) == originalLegs)
        #expect(draft.selectedPointID == original.selectedPointID)
        #expect(draft.message != nil)
        draft.update(.offerPointDeletion(point.id), route: route)
        draft.update(.dismissPointDeletion, route: route)
        #expect(draft.points == original.points && draft.pointDeletionID == nil)
        draft.update(.movePoint(point.id), route: route)
        draft.update(.back, route: route)
        #expect(draft.points == original.points && draft.reviewLegs(on: route) == originalLegs)

        var state = CockpitFeatureState()
        try state.accept(twoLegFlight())
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = state.flight
        let source = try #require(state.routeForAmendment)
        state.updateRouteAmendment(.open)
        state.updateRouteAmendment(.chooseAnchor(source.anchor(at: 0, fraction: 0.2)))
        state.updateRouteAmendment(.plot(.init(position: point.position)))
        let target = try #require(state.routeAmendmentDraft?.points.first)
        state.updateRouteAmendment(.removePoint(target.id))
        state.updateRouteAmendment(.undo)
        #expect(state.flight == flight)
        #expect(state.routeAmendmentDraft?.points.first == target)
    }

    @MainActor
    private func correctionDraft() throws -> (RouteAmendmentRoute, RouteAmendmentDraft) {
        let plan = try twoLegFlight()
        let route = RouteAmendmentRoute(legs: plan.legs,
                                       firstAvailable: .init(legIndex: 0, legID: plan.legs[0].id, fraction: 0))
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.2)), route: route)
        for index in 0..<3 {
            draft.update(.plot(.init(position: .init(latitudeDegrees: 32 + Double(index) * 0.01,
                                                      longitudeDegrees: 35 + Double(index) * 0.01))), route: route)
        }
        draft.update(.plot(.init(position: route.coordinate(at: route.anchor(at: 1, fraction: 0.8)),
                                  anchors: [route.anchor(at: 1, fraction: 0.8)], isRouteTap: true)), route: route)
        for (index, leg) in draft.reviewLegs(on: route).enumerated() {
            draft.update(.editLeg(leg.id), route: route)
            draft.update(.editLegField(.heading, "\(87 + index)"), route: route)
            // Include independent unfinished duration fields in the snapshot contract.
            draft.update(.editLegField(.minutes, index == 1 ? "" : "03"), route: route)
            draft.update(.editLegField(.seconds, "\(20 + index)"), route: route)
            draft.update(.editLegField(.altitude, "\(2500 + index * 100)"), route: route)
            draft.update(.editLegField(.frequency, "123.50"), route: route)
            draft.update(.editLegField(.visualReference, "Cue \(index)"), route: route)
            draft.update(.saveLegValues, route: route)
        }
        return (route, draft)
    }

    @Test(arguments: ["", "00:00", "00:01", "59:59", "60:00", "60:01", "61:00"])
    func legTimeBoundaryValidation(_ duration: String) {
        var entry = RouteAmendmentLegEntry()
        entry[.heading] = "087"
        entry[.duration] = duration
        let expected: Int? = switch duration {
        case "00:01": 1
        case "59:59": 3599
        default: nil
        }
        #expect(entry.durationSeconds == expected)
        #expect(entry.values?.durationSeconds == expected)
        #expect(entry.invalidFields.contains(.duration) == (expected == nil))
        #expect(entry.invalidEnteredFields.contains(.duration) == (expected == nil && !duration.isEmpty))
    }

    @Test(arguments: RouteAmendmentLegEntry.TimeComponent.allCases)
    func deliberateTimeSelectionAndIndependentClearing(_ first: RouteAmendmentLegEntry.TimeComponent) {
        var entry = RouteAmendmentLegEntry()
        #expect(entry.timeSelection(.minutes) == nil)
        #expect(entry.timeSelection(.seconds) == nil)
        #expect(entry.durationSeconds == nil)
        entry.selectTime(first, value: 0)
        #expect(entry.minutes == "00" && entry.seconds == "00")
        #expect(entry.durationSeconds == nil)
        entry.selectTime(.seconds, value: 1)
        #expect(entry.durationSeconds == 1)
        entry.selectTime(.minutes, value: 59)
        entry.selectTime(.seconds, value: 59)
        #expect(entry.durationSeconds == 3599)
        entry.selectTime(.minutes, value: 60)
        #expect(entry.duration == "59:59")
        entry.selectTime(.minutes, value: 61)
        #expect(entry.duration == "59:59")
        entry.selectTime(.minutes, value: nil)
        #expect(entry.minutes.isEmpty && entry.seconds == "59")
        #expect(entry.durationSeconds == 59)
        entry.selectTime(.seconds, value: nil)
        #expect(entry.duration.isEmpty)
        entry.selectTime(.seconds, value: 1)
        #expect(entry.duration == "00:01")
        entry.selectTime(.seconds, value: nil)
        #expect(entry.minutes == "00" && entry.seconds.isEmpty)
    }

    @Test(arguments: [3600, 3601, 5400])
    func acceptedLegTimeIsLosslessUntilDeliberatelyEdited(_ duration: Int) throws {
        let values = RouteAmendmentLegValues(headingMagnetic: 87, durationSeconds: duration,
                                            altitude: .init(value: 2517), frequency: .init(value: 122.525),
                                            visualReference: " Junction ")
        var entry = RouteAmendmentLegEntry(values: values)
        #expect(entry.values == values)
        #expect(entry.durationSeconds == duration)
        entry[.heading] = "088"
        #expect(entry.durationSeconds == duration)
        entry.selectTime(.minutes, value: 59)
        #expect(entry.durationSeconds == 3540 + duration % 60)
        let edited = try #require(entry.values)
        #expect(edited.headingMagnetic == 88)
        #expect(edited.altitude == values.altitude)
        #expect(edited.frequency == values.frequency)
        #expect(edited.visualReference == values.visualReference)
        entry[.duration] = "60:01"
        #expect(entry.durationSeconds == nil)
    }

    @Test func cyclicDurationMatchesAllSecondsAndBothDirections() {
        for total in 0..<3600 {
            for step in [-121, -60, -1, 1, 60, 121] {
                var entry = RouteAmendmentLegEntry()
                entry.duration = RouteAmendmentLegEntry.durationText(total)
                entry.advanceTime(.seconds, steps: step)
                let expected = ((total + step) % 3600 + 3600) % 3600
                #expect(entry.duration == RouteAmendmentLegEntry.durationText(expected))
                #expect(entry.durationSeconds == (expected == 0 ? nil : expected))
            }
        }
    }

    @Test func cyclicDurationPreservesPartialAndLegacyUntilEdited() {
        var entry = RouteAmendmentLegEntry()
        entry.advanceTime(.seconds, steps: 1)
        #expect(entry.duration == "00:00")
        entry.advanceTime(.seconds, steps: 1)
        #expect(entry.duration == "00:01")
        entry.selectTime(.minutes, value: nil)
        entry.selectTime(.seconds, value: 59)
        entry.advanceTime(.seconds, steps: 1)
        #expect(entry.minutes.isEmpty && entry.seconds == "00")
        entry.advanceTime(.seconds, steps: -1)
        #expect(entry.minutes.isEmpty && entry.seconds == "59")
        entry.minutes = "59"
        entry.advanceTime(.minutes, steps: 1)
        #expect(entry.duration == "00:59")
        let original = RouteAmendmentLegValues(headingMagnetic: 176, durationSeconds: 5401,
                                              altitude: nil, frequency: nil, visualReference: nil)
        entry = .init(values: original)
        entry.advanceTime(.seconds, steps: 0)
        #expect(entry.values == original)
        entry.advanceTime(.minutes, steps: 1)
        #expect(entry.duration == "31:01")
    }

    @Test(arguments: RouteAmendmentLegEntry.TimeComponent.allCases)
    func unsetTimeIsOutsideTheNumericCycle(_ component: RouteAmendmentLegEntry.TimeComponent) {
        var entry = RouteAmendmentLegEntry()
        entry.heading = "087"
        entry.advanceTime(component, steps: 1)
        #expect(entry.duration == "00:00")
        #expect(entry.durationSeconds == nil)
        entry.selectTime(component, value: nil)
        entry.advanceTime(component, steps: -1)
        #expect(entry.timeSelection(component) == 59)
        #expect(entry.heading == "087")
    }

    @Test func compassMotionNeverJumpsOnContactAndCrossesNorthContinuously() {
        var motion = MagneticHeadingMotion()
        motion.begin(angle: 47, heading: nil)
        #expect(motion.move(angle: 47) == nil)
        #expect(motion.move(angle: 46) == 1)
        motion.begin(angle: 179, heading: 359)
        #expect(motion.move(angle: 178) == 360)
        #expect(motion.move(angle: 177) == 1)
        #expect(motion.degrees == 361)
        #expect(motion.move(angle: 179) == 359)
        motion.begin(angle: -179, heading: 1)
        #expect(motion.move(angle: 179) == 3)
        for _ in 0..<5 {
            for angle in stride(from: 170.0, through: -170, by: -10) { _ = motion.move(angle: angle) }
            _ = motion.move(angle: 180)
        }
        #expect((1...360).contains(motion.heading))
        #expect(MagneticHeadingMotion.coastTravel(velocity: 89, reduceMotion: false) == 0)
        #expect(MagneticHeadingMotion.coastTravel(velocity: 1000, reduceMotion: true) == 0)
        #expect(MagneticHeadingMotion.coastTravel(velocity: 1000, reduceMotion: false) == 90)
        #expect(MagneticHeadingMotion.coastTravel(velocity: -1000, reduceMotion: false) == -90)
    }

    @MainActor
    @Test(arguments: ["", "00:00", "00:01", "59:59", "60:00", "60:01"])
    func timeReadinessAndPartialExitUseSharedValidation(_ duration: String) throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        state.prepareAmendmentConfirmationFixture()
        let route = try #require(state.routeForAmendment)
        let flight = try #require(state.flight)
        let leg = try #require(state.routeAmendmentDraft?.reviewLegs(on: route).first)
        state.updateRouteAmendment(.editLeg(leg.id))
        state.updateRouteAmendment(.editLegField(.duration, duration))
        let before = try #require(state.routeAmendmentDraft?.editor?.entry)
        state.updateRouteAmendment(.saveLegValues)
        state.updateRouteAmendment(.editLeg(leg.id))
        #expect(state.routeAmendmentDraft?.editor?.entry == before)
        state.updateRouteAmendment(.toggleWorkspace)
        state.updateRouteAmendment(.toggleWorkspace)
        #expect(state.routeAmendmentDraft?.editor?.entry == before)
        state.updateRouteAmendment(.saveLegValues)
        let draft = try #require(state.routeAmendmentDraft)
        let row = try #require(draft.reviewLegs(on: route).first)
        #expect(row.entry == before)
        #expect(row.entry.heading == leg.entry.heading)
        #expect(row.entry.altitude == leg.entry.altitude)
        #expect(row.entry.frequency == leg.entry.frequency)
        #expect(row.entry.visualReference == leg.entry.visualReference)
        if before.durationSeconds != nil {
            _ = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        } else {
            #expect(throws: PendingRouteAmendment.Validation.incompleteLegs) {
                try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
            }
        }
        #expect(state.flight == flight)
    }

    @MainActor
    @Test(arguments: ["", "001", "087", "360"], ["", "02:15"])
    func partialHeadingAndTimeSurviveDoneClearAndPencil(_ heading: String, _ duration: String) throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = try #require(state.flight)
        let route = try #require(state.routeForAmendment)
        state.updateRouteAmendment(.open)
        state.updateRouteAmendment(.chooseAnchor(route.anchor(at: 0, fraction: 0.3)))
        state.updateRouteAmendment(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))))
        let first = try #require(state.routeAmendmentDraft?.reviewLegs(on: route).first)
        state.updateRouteAmendment(.editLeg(first.id))
        #expect(state.routeAmendmentDraft?.editor?.entry == RouteAmendmentLegEntry())
        state.updateRouteAmendment(.saveLegValues)
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route).first?.entry == RouteAmendmentLegEntry())
        state.updateRouteAmendment(.editLeg(first.id))
        state.updateRouteAmendment(.editLegField(.heading, heading))
        state.updateRouteAmendment(.editLegField(.duration, duration))
        state.updateRouteAmendment(.editLegField(.altitude, "2517"))
        state.updateRouteAmendment(.editLegField(.frequency, "122.525"))
        state.updateRouteAmendment(.editLegField(.visualReference, "Road junction"))
        let entry = try #require(state.routeAmendmentDraft?.editor?.entry)
        state.updateRouteAmendment(.saveLegValues)
        #expect(state.routeAmendmentDraft?.editor == nil)
        let stored = try #require(state.routeAmendmentDraft?.reviewLegs(on: route).first)
        #expect(stored.id == first.id)
        #expect(stored.entry == entry)
        #expect((stored.values != nil) == (!heading.isEmpty && !duration.isEmpty))
        state.updateRouteAmendment(.plot(.init(position: first.from, legHits: [.proposed(first.id)])))
        #expect(state.routeAmendmentDraft?.editor?.entry == entry)
        state.updateRouteAmendment(.toggleWorkspace)
        state.updateRouteAmendment(.toggleWorkspace)
        #expect(state.routeAmendmentDraft?.editor?.entry == entry)
        state.updateRouteAmendment(.editLegField(.heading, ""))
        state.updateRouteAmendment(.saveLegValues)
        state.updateRouteAmendment(.editLeg(first.id))
        let cleared = try #require(state.routeAmendmentDraft?.editor?.entry)
        #expect(cleared.magneticHeading == nil)
        #expect(cleared.duration == entry.duration)
        #expect(cleared.altitude == entry.altitude)
        #expect(cleared.frequency == entry.frequency)
        #expect(cleared.visualReference == entry.visualReference)
        #expect(state.flight == flight)
        #expect(state.amendmentSave == nil)
    }

    @MainActor
    @Test func optionalCueWheelsNeverChangeReadinessOrOperationalFlight() throws {
        var state = CockpitFeatureState()
        try state.accept(try twoLegFlight())
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = try #require(state.flight)
        let route = try #require(state.routeForAmendment)
        state.updateRouteAmendment(.open)
        state.updateRouteAmendment(.chooseAnchor(route.anchor(at: 0, fraction: 0.3)))
        state.updateRouteAmendment(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))))
        let end = route.anchor(at: 1, fraction: 1)
        state.updateRouteAmendment(.plot(.init(position: route.coordinate(at: end), anchors: [end])))
        let legs = try #require(state.routeAmendmentDraft?.reviewLegs(on: route))
        for leg in legs {
            state.updateRouteAmendment(.editLeg(leg.id))
            state.updateRouteAmendment(.editLegField(.heading, "087"))
            state.updateRouteAmendment(.editLegField(.duration, "02:15"))
            state.updateRouteAmendment(.saveLegValues)
        }
        let blank = try #require(state.routeAmendmentDraft)
        #expect(AmendmentLifecycleStatus.project(flight: flight, draft: blank, route: route) == .ready)
        _ = try PendingRouteAmendment(id: UUID(), draft: blank, flight: flight, route: route)
        state.updateRouteAmendment(.editLeg(try #require(legs.first).id))
        state.updateRouteAmendment(.selectLegCue(.altitude, .value(-1500)))
        state.updateRouteAmendment(.selectLegCue(.frequencyMHz, .value(122)))
        state.updateRouteAmendment(.selectLegCue(.frequencyFraction, .value(525)))
        state.updateRouteAmendment(.editLegField(.visualReference, "Road junction"))
        state.updateRouteAmendment(.saveLegValues)
        let populated = try #require(state.routeAmendmentDraft)
        #expect(AmendmentLifecycleStatus.project(flight: flight, draft: populated, route: route) == .ready)
        let pending = try PendingRouteAmendment(id: UUID(), draft: populated, flight: flight, route: route)
        #expect(pending.replacementLegs.count == legs.count)
        #expect(populated.reviewLegs(on: route).first?.entry.magneticHeading == 87)
        #expect(populated.reviewLegs(on: route).first?.entry.durationSeconds == 135)
        #expect(state.flight == flight, "Preparation cannot create navigation/timer events or identification targets")
        #expect(state.amendmentSave == nil)
    }

    @MainActor
    @Test(arguments: [RouteAmendmentLegEntry.Field.frequency, .altitude])
    func invalidEnteredCuesRemainVisibleUntilCorrected(_ field: RouteAmendmentLegEntry.Field) throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = try #require(state.flight)
        let route = try #require(state.routeForAmendment)
        var draft = RouteAmendmentDraft(flightID: flight.id, mode: .manual)
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.3)), route: route)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))), route: route)
        let end = route.anchor(at: 1, fraction: 1)
        draft.update(.plot(.init(position: route.coordinate(at: end), anchors: [end])), route: route)
        for leg in draft.reviewLegs(on: route) {
            draft.update(.editLeg(leg.id), route: route)
            draft.update(.editLegField(.heading, "087"), route: route)
            draft.update(.editLegField(.duration, "02:15"), route: route)
            draft.update(.saveLegValues, route: route)
        }
        let first = try #require(draft.reviewLegs(on: route).first)
        draft.update(.editLeg(first.id), route: route)
        draft.update(.editLegField(field, field == .frequency ? "0" : "malformed"), route: route)
        #expect(draft.editor?.entry.invalidEnteredFields == [field])
        draft.update(.saveLegValues, route: route)
        #expect(draft.editor == nil)
        #expect(throws: (any Error).self) {
            try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        }
        draft.update(.editLeg(first.id), route: route)
        #expect(draft.editor?.showsCues == true)
        #expect(draft.editor?.entry.invalidEnteredFields == [field])
        draft.update(.editLegField(field, field == .frequency ? "122.525" : "2500"), route: route)
        #expect(draft.editor?.entry.invalidEnteredFields.isEmpty == true)
        draft.update(.saveLegValues, route: route)
        _ = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        draft.update(.editLeg(first.id), route: route)
        draft.update(.editLegField(.heading, ""), route: route)
        #expect(draft.editor?.entry.invalidEnteredFields.isEmpty == true)
        draft.update(.saveLegValues, route: route)
        #expect(draft.reviewLegs(on: route).first?.entry.magneticHeading == nil)
    }

    @MainActor
    @Test(arguments: [false, true])
    func checkPreservesEveryPilotFieldAndManualAidEligibility(_ available: Bool) throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = try #require(state.flight)
        let route = try #require(state.routeForAmendment)
        var draft = RouteAmendmentDraft(flightID: flight.id, mode: .manual)
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.3)), route: route)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))), route: route)
        let end = route.anchor(at: 1, fraction: 1)
        draft.update(.plot(.init(position: route.coordinate(at: end), anchors: [end])), route: route)
        for leg in draft.reviewLegs(on: route) {
            draft.update(.editLeg(leg.id), route: route)
            for (field, value) in [(RouteAmendmentLegEntry.Field.heading, "176"), (.duration, "02:15"),
                                   (.altitude, "2517"), (.frequency, "122.525"), (.visualReference, "Junction")] {
                draft.update(.editLegField(field, value), route: route)
            }
            draft.update(.saveLegValues, route: route)
        }
        let before = draft.reviewLegs(on: route)
        let inputs: RouteAmendmentEstimator.Inputs? = available
            ? .init(mode: .noWind, magneticVariationEast: .init(value: 5), planningAirspeed: .init(value: 90), defaultWind: nil)
            : nil
        draft.update(.editLeg(before[0].id), route: route)
        draft.update(.toggleCheck, route: route, estimateInputs: inputs)
        #expect(draft.editor?.entry == before[0].entry)
        #expect((draft.editor?.estimate != .unavailable) == available)
        #expect(draft.mode == .manual)
        #expect(draft.reviewLegs(on: route) == before)
        draft.update(.toggleCheck, route: route, estimateInputs: inputs)
        draft.update(.saveLegValues, route: route)
        let pending = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        #expect(pending.mode == .manual)
        var activated = flight
        try activated.installPendingAmendment(pending, in: plan)
        _ = try activated.activateAmendment(id: pending.id, expectedLegID: flight.activeLegID,
                                            targetID: pending.replacementLegs[0].from.id,
                                            at: Date(timeIntervalSince1970: 110))
        let presentation = try AviationMapPresentationFactory().makePresentation(flightPlan: plan, flight: activated)
        #expect(presentation.minuteMarkers.isEmpty)
        #expect(presentation.driftReferenceArms.isEmpty)
        let restored = RouteAmendmentDraft(replacing: pending, on: route)
        #expect(restored.reviewLegs(on: route).map(\.values) == before.map(\.values))
        var incomplete = draft
        incomplete.update(.editLeg(before[0].id), route: route)
        incomplete.update(.editLegField(.heading, ""), route: route)
        incomplete.update(.saveLegValues, route: route)
        #expect(throws: PendingRouteAmendment.Validation.incompleteLegs) {
            try PendingRouteAmendment(id: UUID(), draft: incomplete, flight: flight, route: route)
        }
        #expect(state.flight == flight)
    }

    @Test func cancellingDepartureOccurrencesStillRequiresDeparture() throws {
        let plan = try twoLegFlight()
        let leg = plan.legs[0]
        let reverse = NavigationLeg(id: UUID(), departure: leg.arrival, arrival: leg.departure,
                                    windOverride: nil, remark: nil)
        let route = RouteAmendmentRoute(legs: [leg, reverse],
                                       firstAvailable: .init(legIndex: 0, legID: leg.id, fraction: 0))
        var draft = RouteAmendmentDraft(flightID: UUID())
        let anchors = [route.anchor(at: 0, fraction: 0.2), route.anchor(at: 1, fraction: 0.8)]
        draft.update(.plot(.init(position: route.coordinate(at: anchors[0]), anchors: anchors)), route: route)
        #expect(draft.step == .crossing(anchors, .departure))
        draft.update(.back, route: route)
        #expect(draft.step == .departure)
        #expect(draft.departure == nil)
        #expect(draft.points.isEmpty)
    }

    @MainActor
    @Test(arguments: [false, true])
    func cancellingAutomaticRejoinResumesFreeDrawingAndLegEditing(_ throughOverlap: Bool) throws {
        let plan = try twoLegFlight()
        let leg = plan.legs[0]
        let reverse = NavigationLeg(id: UUID(), departure: leg.arrival, arrival: leg.departure,
                                    windOverride: nil, remark: nil)
        let route = RouteAmendmentRoute(legs: [leg, reverse],
                                       firstAvailable: .init(legIndex: 0, legID: leg.id, fraction: 0))
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.3)), route: route)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))), route: route)
        let existing = try #require(draft.reviewLegs(on: route).first)
        let anchors = [route.anchor(at: 0, fraction: 0.8), route.anchor(at: 1, fraction: 0.2)]
        let before = draft
        draft.update(.plot(.init(position: route.coordinate(at: anchors[0]), anchors: anchors,
                                 legHits: throughOverlap ? [.proposed(existing.id)] : nil,
                                 isRouteTap: true)), route: route)
        if throughOverlap { draft.update(.resolveDrawingOverlap(rejoin: true), route: route) }
        #expect(draft.step == .crossing(anchors, .rejoin))
        draft.update(.back, route: route)
        #expect(draft == before)

        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.6, longitudeDegrees: 35.1))), route: route)
        #expect(draft.points.count == 2)
        #expect(draft.rejoin == nil)
        #expect(draft.reviewLegs(on: route).first == existing)
        draft.update(.plot(.init(position: existing.from, legHits: [.proposed(existing.id)])), route: route)
        #expect(draft.editor?.id == existing.id)
        #expect(draft.legPanel == .editor)
    }

    @MainActor
    @Test(arguments: [false, true])
    func directDrawingOverlapResolvesEditOrRejoin(_ rejoin: Bool) throws {
        let plan = try twoLegFlight()
        let route = RouteAmendmentRoute(legs: plan.legs, firstAvailable: .init(legIndex: 0, legID: plan.legs[0].id, fraction: 0))
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.3)), route: route)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))), route: route)
        let leg = try #require(draft.reviewLegs(on: route).first)
        let anchor = route.anchor(at: 0, fraction: 0.8)
        draft.update(.plot(.init(position: route.coordinate(at: anchor), anchors: [anchor], legHits: [.proposed(leg.id)], isRouteTap: true)), route: route)
        #expect(draft.legPanel == .drawingOverlap([.proposed(leg.id)], [anchor]))
        let points = draft.points
        draft.update(.resolveDrawingOverlap(rejoin: rejoin), route: route)
        #expect(draft.points == points)
        #expect(rejoin ? draft.rejoin == anchor : draft.editor?.id == leg.id)
        if rejoin {
            draft.update(.plot(.init(position: leg.from, legHits: [.proposed(leg.id)])), route: route)
            #expect(draft.editor?.id == leg.id)
        }
    }


    @MainActor
    @Test(arguments: [(0, 0.8, true), (0, 0.3, false), (0, 0.2, false), (1, 0.5, true)])
    func deliberateRejoinValidatesRouteOrder(_ index: Int, _ fraction: Double, _ valid: Bool) throws {
        let plan = try twoLegFlight()
        let route = RouteAmendmentRoute(legs: plan.legs,
                                       firstAvailable: .init(legIndex: 0, legID: plan.legs[0].id, fraction: 0))
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.3)), route: route)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))), route: route)
        let before = draft.reviewLegs(on: route)
        let anchor = route.anchor(at: index, fraction: fraction)
        draft.update(.plot(.init(position: route.coordinate(at: anchor), anchors: [anchor])), route: route)
        #expect(draft.rejoin == (valid ? anchor : nil))
        #expect(draft.reviewLegs(on: route).first == before.first)
        #expect(draft.points.count == 1)
        #expect(valid ? draft.step == .review : draft.message != nil)
    }

    @MainActor
    @Test func deliberateRejoinClosesDrawingAndRetainsGeometryAndValues() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = state.flight
        let route = try #require(state.routeForAmendment)
        state.updateRouteAmendment(.open)
        state.updateRouteAmendment(.togglePlotting)
        state.updateRouteAmendment(.chooseAnchor(route.anchor(at: 0, fraction: 0.3)))
        state.updateRouteAmendment(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))))
        let partial = try #require(state.routeAmendmentDraft?.reviewLegs(on: route).first)
        let anchor = route.anchor(at: 0, fraction: 0.8)
        state.updateRouteAmendment(.plot(.init(position: route.coordinate(at: anchor), anchors: [anchor])))
        #expect(!state.isAmendmentPlotting)
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route).first == partial)
        let last = try #require(state.routeAmendmentDraft?.reviewLegs(on: route).last)
        state.updateRouteAmendment(.editLeg(last.id))
        state.updateRouteAmendment(.editLegField(.heading, "087"))
        state.updateRouteAmendment(.editLegField(.minutes, "03"))
        state.updateRouteAmendment(.editLegField(.seconds, "20"))
        state.updateRouteAmendment(.saveLegValues)
        let saved = state.routeAmendmentDraft?.reviewLegs(on: route).last?.values
        state.updateRouteAmendment(.togglePlotting)
        #expect(!state.isAmendmentPlotting)
        let closed = try #require(state.routeAmendmentDraft)
        state.updateRouteAmendment(.plot(.init(position: .init(latitudeDegrees: 32.6, longitudeDegrees: 35.1))))
        state.updateRouteAmendment(.plot(.init(position: route.coordinate(at: route.firstAvailable), anchors: [route.firstAvailable])))
        #expect(state.routeAmendmentDraft == closed)
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route).last?.values == saved)
        #expect(state.flight == flight)
        #expect(state.amendmentSave == nil)
    }

    @MainActor
    @Test func deliberateRejoinChoiceRevalidatesProgress() throws {
        let plan = try twoLegFlight()
        let leg = plan.legs[0]
        let reverse = NavigationLeg(id: UUID(), departure: leg.arrival, arrival: leg.departure,
                                    windOverride: nil, remark: nil)
        let route = RouteAmendmentRoute(legs: [leg, reverse],
                                       firstAvailable: .init(legIndex: 0, legID: leg.id, fraction: 0))
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.3)), route: route)
        let first = route.anchor(at: 0, fraction: 0.8)
        let later = route.anchor(at: 1, fraction: 0.2)
        let input = RouteAmendmentDraft.MapInput(position: route.coordinate(at: first), anchors: [later, first, first])
        draft.update(.plot(input), route: route)
        #expect(draft.step == .crossing([first, later], .rejoin))
        #expect(draft.points.isEmpty)
        #expect(draft.rejoin == nil)
        let originalChoice = draft
        let progressed = RouteAmendmentRoute(legs: route.legs,
                                             firstAvailable: route.anchor(at: 1, fraction: 0.4))
        draft.update(.chooseAnchor(first), route: progressed)
        #expect(draft.step == .staleDeparture)
        #expect(draft.rejoin == nil)
        var eligible = originalChoice
        eligible.update(.chooseAnchor(later), route: route)
        #expect(eligible.rejoin == later)
        #expect(eligible.points.isEmpty)

    }

    @MainActor
    @Test func changingReturnRetainsIntermediateIdentitiesAndRejectsCompletedTap() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        state.prepareAmendmentConfirmationFixture(workspaceFixture: true)
        let route = try #require(state.routeForAmendment)
        let before = try #require(state.routeAmendmentDraft)
        state.updateRouteAmendment(.chooseRejoin)
        #expect(state.isAmendmentPlotting)
        #expect(state.routeAmendmentDraft?.rejoin == nil)
        #expect(state.routeAmendmentDraft?.points == before.points)
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route) == Array(before.reviewLegs(on: route).dropLast()))
        state.updateRouteAmendment(.chooseAnchor(route.anchor(at: 1, fraction: 0.8)))
        #expect(!state.isAmendmentPlotting)
        #expect(state.routeAmendmentDraft?.rejoin == route.anchor(at: 1, fraction: 0.8))
        let progressed = RouteAmendmentRoute(legs: route.legs, firstAvailable: route.anchor(at: 0, fraction: 0.4))
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.5)), route: progressed)
        let completed = route.anchor(at: 0, fraction: 0.2)
        draft.update(.plot(.init(position: route.coordinate(at: completed), anchors: [completed])), route: progressed)
        #expect(draft.points.isEmpty)
        #expect(draft.rejoin == nil)
        #expect(draft.message != nil)
    }

    @MainActor
    @Test func partialAmendmentProjectsAdjacentLegsWithStableIdentities() throws {
        let plan = try twoLegFlight()
        let route = RouteAmendmentRoute(legs: plan.legs,
                                       firstAvailable: .init(legIndex: 0, legID: plan.legs[0].id, fraction: 0))
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.anchor(at: 0, fraction: 0.46)), route: route)
        #expect(draft.reviewLegs(on: route).isEmpty)
        let firstPosition = WGS84Coordinate(latitudeDegrees: 32.5, longitudeDegrees: 35)
        draft.update(.plot(.init(position: firstPosition)), route: route)
        let first = try #require(draft.reviewLegs(on: route).first)
        #expect(first.values == nil)
        #expect(first.to == firstPosition)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.6, longitudeDegrees: 35.1))), route: route)
        let legs = draft.reviewLegs(on: route)
        #expect(legs.count == 2)
        #expect(legs[0].id == first.id)
        #expect(legs[0].to == legs[1].from)
        #expect(draft.rejoin == nil)
        #expect(Set(legs.map(\.id)).count == 2)
        draft.update(.undo, route: route)
        #expect(draft.reviewLegs(on: route) == [first])
    }

    @MainActor
    @Test func partialAmendmentStopsEditsAndResumesWithoutFlightEffects() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = try #require(state.flight)
        let route = try #require(state.routeForAmendment)
        state.updateRouteAmendment(.open)
        state.updateRouteAmendment(.togglePlotting)
        state.updateRouteAmendment(.chooseAnchor(route.anchor(at: 0, fraction: 0.46)))
        state.updateRouteAmendment(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))))
        let leg = try #require(state.routeAmendmentDraft?.reviewLegs(on: route).first)
        state.updateRouteAmendment(.editLeg(leg.id))
        #expect(state.routeAmendmentDraft?.editor?.id == leg.id)
        state.updateRouteAmendment(.togglePlotting)
        #expect(state.isAmendmentPlotting)
        state.updateRouteAmendment(.editLeg(leg.id))
        #expect(state.routeAmendmentDraft?.editor?.id == leg.id)
        state.updateRouteAmendment(.editLegField(.heading, "087"))
        state.updateRouteAmendment(.saveLegValues)
        #expect(state.routeAmendmentDraft?.editor == nil)
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route).first?.entry.magneticHeading == 87)
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route).first?.values == nil)
        state.updateRouteAmendment(.editLeg(leg.id))
        state.updateRouteAmendment(.editLegField(.minutes, "03"))
        state.updateRouteAmendment(.editLegField(.seconds, "20"))
        state.updateRouteAmendment(.saveLegValues)
        let draft = try #require(state.routeAmendmentDraft)
        #expect(draft.editor == nil)
        #expect(draft.reviewLegs(on: route).first?.values?.headingMagnetic == 87)
        #expect(draft.reviewLegs(on: route).first?.values?.durationSeconds == 200)
        #expect(AmendmentLifecycleStatus.project(flight: flight, draft: draft, route: route) == .incomplete)
        #expect(throws: PendingRouteAmendment.Validation.invalidGeometry) {
            try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        }
        state.updateRouteAmendment(.togglePlotting)
        #expect(state.isAmendmentPlotting)
        state.updateRouteAmendment(.plot(.init(position: .init(latitudeDegrees: 32.6, longitudeDegrees: 35.1))))
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route).count == 2)
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route).first?.id == leg.id)
        #expect(state.flight == flight)
        #expect(state.flightPlan == plan)
        #expect(state.amendmentSave == nil)
    }

    @MainActor
    @Test func amendmentRoutesPlottingAndSelectionInputsSeparately() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let route = try #require(state.routeForAmendment)
        state.updateRouteAmendment(.open)
        state.updateRouteAmendment(.togglePlotting)
        state.updateRouteAmendment(.chooseAnchor(route.firstAvailable))
        let position = WGS84Coordinate(latitudeDegrees: 32.5, longitudeDegrees: 35)
        state.updateRouteAmendment(.plot(.init(position: position, legHits: [.original(plan.legs[0].id)])))
        let leg = try #require(state.routeAmendmentDraft?.reviewLegs(on: route).first)
        #expect(state.routeAmendmentDraft?.legPanel == nil)
        state.updateRouteAmendment(.plot(.init(position: position)))
        #expect(state.routeAmendmentDraft?.points.count == 1)
        #expect(state.routeAmendmentDraft?.message == "Consecutive points must be at different locations.")
        state.updateRouteAmendment(.togglePlotting)
        #expect(state.routeAmendmentDraft?.points.count == 1)
        state.updateRouteAmendment(.plot(.init(position: position, legHits: [.proposed(leg.id)])))
        #expect(state.routeAmendmentDraft?.editor?.id == leg.id)
        #expect(state.routeAmendmentDraft?.points.count == 1)
    }

    @MainActor
    @Test func movedPointKeepsLegIdentityWhileGeometryInvalidatesValues() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        state.prepareAmendmentConfirmationFixture(workspaceFixture: true)
        let route = try #require(state.routeForAmendment)
        var draft = try #require(state.routeAmendmentDraft)
        let before = draft.reviewLegs(on: route)
        try #require(before.count == 3)
        let point = try #require(draft.points.first)
        draft.update(.back, route: route)
        draft.update(.movePoint(point.id), route: route)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.7, longitudeDegrees: 35.3))), route: route)
        let moved = draft.reviewLegs(on: route)
        #expect(moved.map(\.id) == before.map(\.id))
        #expect(moved[0].values == nil)
        #expect(moved[1].values == nil)
        #expect(moved[2].values == before[2].values)
        draft.update(.undo, route: route)
        #expect(draft.reviewLegs(on: route) == before)
    }

    @MainActor
    @Test func stoppingPlottingCancelsOccurrenceOrReturnChoiceWithoutLosingPartialLegs() throws {
        let plan = try twoLegFlight()
        let route = RouteAmendmentRoute(legs: plan.legs,
                                       firstAvailable: .init(legIndex: 0, legID: plan.legs[0].id, fraction: 0))
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.firstAvailable), route: route)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))), route: route)
        let legs = draft.reviewLegs(on: route)
        draft.update(.chooseRejoin, route: route)
        draft.update(.stopPlotting, route: route)
        #expect(draft.step == .review)
        #expect(draft.reviewLegs(on: route) == legs)
        #expect(draft.rejoin == nil)
        draft.update(.editLeg(try #require(legs.first?.id)), route: route)
        #expect(draft.legPanel == .editor)
    }

    @MainActor
    @Test func amendmentWorkspaceUntouchedExitHasNoDraftOrFlightEffects() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = state.flight
        state.updateRouteAmendment(.toggleWorkspace)
        #expect(state.isAmendmentWorkspaceVisible)
        #expect(state.isAmendmentPlotting)
        #expect(AmendmentLifecycleStatus.project(flight: state.flight, draft: state.routeAmendmentDraft,
                                               route: state.routeForAmendment) == .none)
        state.updateRouteAmendment(.togglePlotting)
        state.updateRouteAmendment(.toggleWorkspace)
        #expect(!state.isAmendmentWorkspaceVisible)
        #expect(!state.isAmendmentPlotting)
        #expect(state.routeAmendmentDraft == nil)
        #expect(state.flight == flight)
    }

    @MainActor
    @Test func amendmentDrawingStartsAtPencilAndStopsOnExit() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let route = try #require(state.routeForAmendment)
        let departure = route.anchor(at: 0, fraction: 0.46)
        let tap = RouteAmendmentDraft.MapInput(position: route.coordinate(at: departure), anchors: [departure])
        state.updateRouteAmendment(.toggleWorkspace)
        state.updateRouteAmendment(.plot(tap))
        #expect(state.routeAmendmentDraft?.departure == departure)
        #expect(state.isAmendmentWorkspaceVisible)
        #expect(AmendmentLifecycleStatus.project(flight: state.flight, draft: state.routeAmendmentDraft,
                                               route: route) == .incomplete)
        state.updateRouteAmendment(.toggleWorkspace)
        #expect(!state.isAmendmentPlotting)
        let draft = state.routeAmendmentDraft
        state.updateRouteAmendment(.plot(.init(position: .init(latitudeDegrees: 1, longitudeDegrees: 1))))
        #expect(state.routeAmendmentDraft == draft)
    }

    @MainActor
    @Test func amendmentWorkspaceRetainsSelectionAndUnfinishedEntriesWithPlottingOffOnReturn() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        state.prepareAmendmentConfirmationFixture()
        let route = try #require(state.routeForAmendment)
        let flight = state.flight
        let leg = try #require(state.routeAmendmentDraft?.reviewLegs(on: route).first)
        state.updateRouteAmendment(.editLeg(leg.id))
        state.updateRouteAmendment(.editLegField(.heading, "12"))
        state.updateRouteAmendment(.editLegField(.minutes, ""))
        let editor = state.routeAmendmentDraft?.editor
        let selection = state.routeAmendmentDraft?.selectedPointID
        state.updateRouteAmendment(.toggleWorkspace)
        #expect(state.routeAmendmentDraft?.editor == editor)
        state.updateRouteAmendment(.toggleWorkspace)
        #expect(state.isAmendmentWorkspaceVisible)
        #expect(!state.isAmendmentPlotting)
        #expect(state.routeAmendmentDraft?.editor == editor)
        #expect(state.routeAmendmentDraft?.selectedPointID == selection)
        #expect(state.flight == flight)
        #expect(state.amendmentSave == nil)
    }

    @MainActor
    @Test func amendmentWorkspaceReusesGeometryUndoFromReviewWithoutAFlightTransition() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        state.prepareAmendmentConfirmationFixture()
        let flight = state.flight
        #expect(state.routeAmendmentDraft?.step == .review)
        state.updateRouteAmendment(.undo)
        #expect(state.routeAmendmentDraft?.rejoin == nil)
        #expect(state.routeAmendmentDraft?.step == .drawing)
        #expect(state.flight == flight)
        #expect(state.amendmentSave == nil)
    }

    @MainActor
    @Test func amendmentFailedSaveCanBeHiddenAndReopenedWithoutAFlightCommand() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        let start = Date(timeIntervalSince1970: 100)
        try state.startLeg(at: start)
        state.prepareAmendmentConfirmationFixture()
        let route = try #require(state.routeForAmendment)
        let draft = try #require(state.routeAmendmentDraft)
        let flight = try #require(state.flight)
        let amendment = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        state.amendmentSave = .init(amendment: amendment, replacingPendingID: nil, timestamp: start,
                                   elapsed: .zero, status: .failed(canEdit: true))
        let save = state.amendmentSave
        state.updateRouteAmendment(.toggleWorkspace)
        #expect(!state.isAmendmentWorkspaceVisible)
        state.updateRouteAmendment(.toggleWorkspace)
        #expect(state.isAmendmentWorkspaceVisible)
        #expect(!state.isAmendmentPlotting)
        #expect(state.routeAmendmentDraft?.isPaused == false)
        #expect(state.amendmentSave == save)
        #expect(state.flight == flight)
        #expect(AmendmentLifecycleStatus.project(flight: state.flight, draft: state.routeAmendmentDraft,
                                               route: route) == .ready)
    }

    @MainActor
    @Test func amendmentLifecycleUsesFlightTimingRatherThanWorkspaceOrLegReadiness() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState(progressionPolicy: .manualNextLeg)
        try state.accept(plan)
        let start = Date(timeIntervalSince1970: 100)
        try state.startLeg(at: start)
        state.prepareAmendmentConfirmationFixture()
        let route = try #require(state.routeForAmendment)
        let draft = try #require(state.routeAmendmentDraft)
        var flight = try #require(state.flight)
        #expect(AmendmentLifecycleStatus.project(flight: flight, draft: draft, route: route) == .ready)
        let amendment = try PendingRouteAmendment(id: UUID(), draft: draft, flight: flight, route: route)
        try flight.installPendingAmendment(amendment, in: plan)
        #expect(AmendmentLifecycleStatus.project(flight: flight, draft: nil, route: route) == .armed)
        let first = try #require(amendment.replacementLegs.first)
        _ = try flight.activateAmendment(id: amendment.id, expectedLegID: flight.activeLegID,
                                        targetID: first.from.id, at: start.addingTimeInterval(60))
        #expect(flight.legState == .ready)
        #expect(AmendmentLifecycleStatus.project(flight: flight, draft: nil, route: route) == .awaitingStartLeg)
        try flight.startLeg(at: start.addingTimeInterval(70))
        #expect(AmendmentLifecycleStatus.project(flight: flight, draft: nil, route: route) == .flying)
    }

    @Test func flightsHaveDistinctIdentityAndShareTheirSourceFlightPlanIdentity() throws {
        let flightPlan = try FPLNavDecoder().decode(try representativeData())
        let firstFlightID = try #require(UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
        let secondFlightID = try #require(UUID(uuidString: "22222222-2222-2222-2222-222222222222"))

        let firstFlight = Flight(
            id: firstFlightID,
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .noWind
        )
        let secondFlight = Flight(
            id: secondFlightID,
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .noWind
        )

        #expect(firstFlight.id != secondFlight.id)
        #expect(firstFlight.flightPlanID == flightPlan.id)
        #expect(secondFlight.flightPlanID == flightPlan.id)
    }

    @Test(arguments: [
        (-721, 359), (-360, 360), (-1, 359), (0, 360), (360, 360), (361, 1), (721, 1)
    ])
    func headingNormalization(input: Int, expected: Int) {
        #expect(Flight.normalizedHeading(input) == expected)
    }

    @MainActor
    @Test func sharedHeadingSelectionRejectsOtherFlightLegAndDismissedDraft() throws {
        var state = CockpitFeatureState()
        try state.accept(try twoLegFlight())
        try state.startLeg(at: Date(timeIntervalSince1970: 1000))
        let flight = try #require(state.flight)
        let leg = flight.legIDs[0]
        state.openPilotHeadingEditor(baselineDegrees: 359)
        state.selectPilotHeading(flightID: UUID(), legID: leg, degrees: 176)
        state.selectPilotHeading(flightID: flight.id, legID: flight.legIDs[1], degrees: 176)
        #expect(state.flight?.pilotHeadingState(for: leg)?.draftDegrees == 359)
        state.selectPilotHeading(flightID: flight.id, legID: leg, degrees: 360)
        #expect(state.flight?.pilotHeadingState(for: leg)?.draftDegrees == 360)
        state.selectPilotHeading(flightID: flight.id, legID: leg, degrees: 1)
        #expect(state.flight?.pilotHeadingState(for: leg)?.draftDegrees == 1)
        #expect(state.flight?.pilotHeadingState(for: leg)?.operationalDegrees == 359)
        state.cancelPilotHeadingEditing()
        state.selectPilotHeading(flightID: flight.id, legID: leg, degrees: 176)
        #expect(state.flight?.pilotHeadingState(for: leg) == nil)
    }

    @Test func pilotHeadingHistoryAndLegLifecycleAreScoped() throws {
        let firstLegID = UUID()
        let secondLegID = UUID()
        let pointID = UUID()
        let startedAt = Date(timeIntervalSince1970: 1_000)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [firstLegID, secondLegID],
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try flight.startLeg(at: startedAt)

        flight.openPilotHeadingEditor(baselineDegrees: 81)
        flight.adjustPilotHeading(by: 4)
        flight.commitPilotHeading()
        flight.openPilotHeadingEditor(baselineDegrees: 81)
        flight.adjustPilotHeading(by: 2)
        flight.commitPilotHeading()
        flight.openPilotHeadingEditor(baselineDegrees: 81)
        flight.adjustPilotHeading(by: 2)

        let pointKey = IdentificationPointKey(legID: firstLegID, identificationPointID: pointID)
        try flight.reachIdentificationPoint(
            key: pointKey,
            orderedActiveLegPointKeys: [pointKey],
            at: startedAt.addingTimeInterval(60)
        )
        let afterPoint = try #require(flight.pilotHeadingState(for: firstLegID))
        #expect(afterPoint.commits.map(\.degrees) == [85, 87])
        #expect(afterPoint.operationalDegrees == 87)
        #expect(afterPoint.draftDegrees == 89)
        #expect(afterPoint.isEditing)

        try flight.reachCurrentWaypoint(
            orderedActiveLegPointKeys: [pointKey],
            at: startedAt.addingTimeInterval(120)
        )
        let completed = try #require(flight.pilotHeadingState(for: firstLegID))
        #expect(completed.commits.map(\.degrees) == [85, 87])
        #expect(completed.operationalDegrees == 87)
        #expect(completed.draftDegrees == 87)
        #expect(!completed.isEditing)
        #expect(flight.pilotHeadingState(for: secondLegID) == nil)

        flight.openPilotHeadingEditor(baselineDegrees: 143)
        let successor = try #require(flight.pilotHeadingState(for: secondLegID))
        #expect(successor.baselineDegrees == 143)
        #expect(successor.draftDegrees == 143)
        #expect(successor.commits.isEmpty)
    }

    @Test func representativeV5MapsIntoDomain() throws {
        let flightPlan = try FPLNavDecoder().decode(try representativeData())

        #expect(flightPlan.title == "Coastal training navigation")
        #expect(flightPlan.waypoints.map(\.name) == ["BAZRA", "Visual checkpoint"])
        #expect(flightPlan.legs.count == 1)
        #expect(flightPlan.legs[0].departure.id == flightPlan.waypoints[0].id)
        #expect(flightPlan.legs[0].arrival.id == flightPlan.waypoints[1].id)
        #expect(flightPlan.waypoints[0].position == WGS84Coordinate(latitudeDegrees: 32.1, longitudeDegrees: 34.5))
        #expect(flightPlan.waypoints[1].plannedAltitude == AltitudeFeet(value: 3500))

        // V5 explicitly distinguishes east-positive magnetic variation and true wind direction.
        #expect(flightPlan.parameters.magneticVariationEast == Degrees(value: 5))
        #expect(flightPlan.operationalContext.defaultWind?.directionFromTrue == Degrees(value: 270))

        #expect(flightPlan.identificationPoints[0].progress == LegProgress(fraction: 0.4))
        #expect(flightPlan.altitudeChanges.map(\.targetAltitude.value) == [4000, 2500, 3200])
        #expect(flightPlan.frequencyChanges[0].service.name == "Tel Aviv Control")
        #expect(flightPlan.frequencyChanges[0].frequency == FrequencyMHz(value: 120.5))
        #expect(flightPlan.vorDmeReferences.count == 2)
        #expect(flightPlan.vorDmeReferences[0].calculation == .automatic)
        #expect(
            flightPlan.vorDmeReferences[1].calculation
                == .manual(radial: Degrees(value: 270), distance: NauticalMiles(value: 12.4))
        )
        #expect(flightPlan.operationalContext.departureAerodrome?.icao == "LLHZ")
        #expect(flightPlan.operationalContext.arrivalAerodrome?.localCode == "LLMG")
        #expect(flightPlan.plannedNavigation == .unavailableLegacyFormat(version: 5))
    }

    @Test func documentMetadataIdentifiesV5() throws {
        let object = try representativeJSONObject()
        #expect(object["formatVersion"] as? Int == 5)
        #expect(object["format"] as? String == "fpl-navigation-project")
    }

    @Test func editorOnlyAndUnknownPropertiesAreIgnored() throws {
        var object = try representativeJSONObject()
        object["futureEditorState"] = ["selection": "ignored"]
        var navigation = try #require(object["navigation"] as? [String: Any])
        navigation["futureEditorTool"] = true
        object["navigation"] = navigation

        let flightPlan = try FPLNavDecoder().decode(try JSONSerialization.data(withJSONObject: object))
        #expect(flightPlan.waypoints.count == 2)
    }

    @Test func unsupportedVersionIsTyped() throws {
        var object = try representativeJSONObject()
        object["formatVersion"] = 6

        #expect(throws: FPLNavDecoderError.unsupportedFormatVersion(6)) {
            try FPLNavDecoder().decode(try JSONSerialization.data(withJSONObject: object))
        }
    }

    @Test func brokenWaypointRelationshipIsTyped() throws {
        var object = try representativeJSONObject()
        var navigation = try #require(object["navigation"] as? [String: Any])
        var route = try #require(navigation["route"] as? [String: Any])
        var order = try #require(route["waypointOrder"] as? [String])
        order[0] = "00000000-0000-4000-8000-000000000099"
        route["waypointOrder"] = order
        navigation["route"] = route
        object["navigation"] = navigation

        let expectedID = try #require(UUID(uuidString: order[0]))
        #expect(throws: FPLNavDecoderError.mapping(.missingWaypointInOrder(expectedID))) {
            try FPLNavDecoder().decode(try JSONSerialization.data(withJSONObject: object))
        }
    }

    @Test func samePositionEventsRemainIndependentAndRepresentable() throws {
        var object = try representativeJSONObject()
        var navigation = try #require(object["navigation"] as? [String: Any])
        var frequencyChanges = try #require(navigation["radioFrequencyChanges"] as? [[String: Any]])
        frequencyChanges[0]["legProgress"] = 0.25
        navigation["radioFrequencyChanges"] = frequencyChanges
        object["navigation"] = navigation

        let flightPlan = try FPLNavDecoder().decode(try JSONSerialization.data(withJSONObject: object))
        #expect(flightPlan.altitudeChanges[0].anchor == .legProgress(LegProgress(fraction: 0.25)))
        #expect(flightPlan.frequencyChanges[0].progress == LegProgress(fraction: 0.25))
    }

    @Test func officialV7MapsSavedExecutionWithoutRecalculation() throws {
        var object = try fixtureJSONObject("representative-v7", directory: "V7/Official")
        var plannedNavigation = try #require(object["execution"] as? [String: Any])
        var legs = try #require(plannedNavigation["legs"] as? [[String: Any]])
        legs[0]["trueCourseDegrees"] = 123.456789
        legs[0]["distanceNauticalMiles"] = 9.87654321
        legs[0]["initialAltitudeFeetMsl"] = 4100
        var withWind = try #require(legs[0]["withWind"] as? [String: Any])
        withWind["trueHeadingDegrees"] = 222.25
        legs[0]["withWind"] = withWind
        plannedNavigation["legs"] = legs
        var references = try #require(plannedNavigation["vorDmeReferences"] as? [[String: Any]])
        references[0]["magneticRadialFromDegrees"] = 17.125
        references[0]["slantRangeNauticalMiles"] = 8.7654321
        plannedNavigation["vorDmeReferences"] = references
        object["execution"] = plannedNavigation

        let flightPlan = try decode(object)
        let saved = try eligiblePlannedNavigation(flightPlan)
        #expect(saved.calculationVersion == "synthetic-conformance-1")
        #expect(saved.altitudeReference == .msl)
        #expect(saved.legs[0].trueCourse.value == 123.456789)
        #expect(saved.legs[0].groundDistance.value == 9.87654321)
        #expect(saved.legs[0].initialAltitudeMsl.value == 4100)
        #expect(flightPlan.waypoints[0].plannedAltitude.value == 2000)
        #expect(saved.legs[0].withWind?.trueHeading.value == 222.25)
        #expect(saved.vorDmeReferences[0].magneticRadialFrom.value == 17.125)
        #expect(saved.vorDmeReferences[0].slantRange.value == 8.7654321)
        #expect(saved.legs[0].noWind.groundSpeed == Knots(value: 90))
    }

    @Test func suppliedLLHZLLIBV7FixtureProvidesPopulatedFrequencyPlan() throws {
        let flightPlan = try FPLNavDecoder().decode(
            try fixtureData("llhz-llib-via-jerusalem-v7", directory: "V7/Official")
        )
        let plannedNavigation = try eligiblePlannedNavigation(flightPlan)
        let phaseCounts = plannedNavigation.frequenciesByPhase.mapValues(\.count)

        #expect(flightPlan.title == "LLHZ - LLIB via Jerusalem")
        #expect(flightPlan.frequencyChanges.count == 6)
        #expect(phaseCounts[.departure] == 3)
        #expect(phaseCounts[.enRoute] == 15)
        #expect(phaseCounts[.arrival] == 4)

        let presentation = try CockpitPresentationAdapter().makePresentation(
            flightPlan: flightPlan,
            legIndex: 0,
            mode: .noWind
        )
        #expect(presentation.displayFrequencies.count == 14)
        #expect(presentation.frequencyPlan.entries.count == 14)
        #expect(presentation.frequencyPlan.entries.prefix(2).map(\.sequence) == [.now, .next])
        #expect(presentation.frequencyPlan.entries.first?.service == "HERZLIA")
    }

    @Test(arguments: ["editor-wind", "editor-no-wind", "editor-calm"])
    func editorV7VectorsDecode(_ name: String) throws {
        let flightPlan = try FPLNavDecoder().decode(try fixtureData(name, directory: "V7/Editor"))
        let plannedNavigation = try eligiblePlannedNavigation(flightPlan)
        #expect(plannedNavigation.legs.count == 1)
        #expect(plannedNavigation.annotations.count == 5)
        #expect(plannedNavigation.vorDmeReferences.count == 2)
        #expect(plannedNavigation.legs[0].initialAltitudeMsl.value == 3000)
        #expect(flightPlan.waypoints[0].plannedAltitude.value == 3000)
        #expect(flightPlan.waypoints[1].plannedAltitude.value == 3500)
        #expect(flightPlan.altitudeChanges.map(\.targetAltitude.value) == [4000, 2500, 3200])
        #expect(plannedNavigation.annotations[0].position.longitudeDegrees == 34.58082289823876)
        #expect(plannedNavigation.annotations[0].noWindTimeFromLegStartSeconds == 238)
        #expect(plannedNavigation.vorDmeReferences[1].source == .manual)
        #expect(plannedNavigation.vorDmeReferences[0].slantRange.value == 20.08342967034671)
        #expect(plannedNavigation.vorDmeReferences[1].magneticRadialFrom.value == 270)
        #expect(plannedNavigation.vorDmeReferences[1].slantRange.value == 12.4)
        #expect(plannedNavigation.frequenciesByPhase[.departure]?.map(\.id) == [
            "user:handoff-override", "vor-dme:00000000-0000-4000-8000-00000000000a",
            "catalog:herzlia:secondary", "catalog:herzlia:cpt"
        ])
        #expect(plannedNavigation.frequenciesByPhase[.departure]?.first?.role == "Override")

        if name == "editor-no-wind" {
            #expect(plannedNavigation.defaultMode == .noWind)
            #expect(plannedNavigation.legs[0].withWind == nil)
            #expect(plannedNavigation.annotations[0].withWindTimeFromLegStartSeconds == nil)
        } else {
            #expect(plannedNavigation.defaultMode == .wind)
            #expect(plannedNavigation.legs[0].withWind != nil)
            #expect(plannedNavigation.annotations[0].withWindTimeFromLegStartSeconds == (name == "editor-wind" ? 222 : 238))
        }
        if name == "editor-wind" {
            #expect(plannedNavigation.legs[0].withWind?.effectiveWind == Wind(directionFromTrue: .init(value: 250), speed: .init(value: 8)))
            #expect(plannedNavigation.legs[0].withWind?.windCorrection.value == -2.395800157284725)
        }
        if name == "editor-calm" {
            #expect(plannedNavigation.legs[0].withWind?.effectiveWind.speed.value == 0)
            #expect(plannedNavigation.legs[0].withWind?.trueHeading.value == plannedNavigation.legs[0].trueCourse.value)
        }
    }

    @Test func validEmptyV7IsDecodedButNotFlightEligible() throws {
        var object = try fixtureJSONObject("representative-v7", directory: "V7/Official")
        var navigation = try #require(object["navigation"] as? [String: Any])
        var route = try #require(navigation["route"] as? [String: Any])
        route["waypointOrder"] = []
        route["waypoints"] = []
        route["legs"] = []
        navigation["route"] = route
        navigation["identificationPoints"] = []
        navigation["altitudeChanges"] = []
        navigation["radioFrequencyChanges"] = []
        navigation["vorDmeReferences"] = []
        object["navigation"] = navigation
        var plannedNavigation = try #require(object["execution"] as? [String: Any])
        plannedNavigation["legs"] = []
        plannedNavigation["annotations"] = []
        plannedNavigation["vorDmeReferences"] = []
        plannedNavigation["frequenciesByPhase"] = ["departure": [], "en-route": [], "arrival": []]
        object["execution"] = plannedNavigation

        let flightPlan = try decode(object)
        #expect(!flightPlan.plannedNavigation.isFlightEligible)
        guard case .emptyPlan(let saved) = flightPlan.plannedNavigation else { Issue.record("Expected empty V7 execution"); return }
        #expect(saved.legs.isEmpty)
    }

    @Test(arguments: V7Mutation.allCases)
    func invalidV7ExecutionIsRejected(_ mutation: V7Mutation) throws {
        var object = try fixtureJSONObject("representative-v7", directory: "V7/Official")
        try mutation.apply(to: &object)
        do {
            _ = try decode(object)
            Issue.record("Expected mutation to be rejected: \(mutation)")
        } catch let FPLNavDecoderError.invalidV7Execution(error) {
            #expect(!error.path.isEmpty)
            #expect(!error.reason.isEmpty)
        } catch {
            Issue.record("Expected typed V7 execution error for \(mutation), received \(error)")
        }
    }

    @Test(arguments: ["editor-wind", "editor-no-wind", "editor-calm"])
    func cockpitPresentationUsesSavedModes(_ name: String) throws {
        let flightPlan = try FPLNavDecoder().decode(try fixtureData(name, directory: "V7/Editor"))
        let plannedNavigation = try eligiblePlannedNavigation(flightPlan)
        let adapter = CockpitPresentationAdapter()
        let noWind = try adapter.makePresentation(flightPlan: flightPlan, legIndex: 0, mode: .noWind)

        #expect(noWind.magneticCourseDegrees == 35.23764544187969)
        #expect(noWind.magneticHeadingDegrees == nil)
        #expect(noWind.groundSpeedKnots == 95)
        #expect(noWind.legDurationSeconds == 596)
        #expect(noWind.initialAltitudeFeetMsl == 3000)
        #expect(noWind.destinationCrossingAltitudeFeet == 3500)
        #expect(noWind.routeEvents[0].id == plannedNavigation.annotations[0].entityID)
        #expect(noWind.routeEvents[0].entityIDs == [plannedNavigation.annotations[0].entityID, plannedNavigation.annotations[3].entityID])
        #expect(noWind.routeEvents[0].kinds == [.identificationPoint, .altitudeChange])
        #expect(noWind.routeEvents[0].position == plannedNavigation.annotations[0].position)
        #expect(noWind.routeEvents[0].timeFromLegStartSeconds == 238)
        #expect(noWind.references[0].slantRangeNauticalMiles == 20.08342967034671)
        #expect(noWind.references[1].slantRangeNauticalMiles == 12.4)
        #expect(noWind.frequencies[.departure]?.map(\.id) == [
            "user:handoff-override", "vor-dme:00000000-0000-4000-8000-00000000000a",
            "catalog:herzlia:secondary", "catalog:herzlia:cpt"
        ])
        #expect(noWind.frequencies[.departure]?.first?.role == "Override")

        if name == "editor-no-wind" {
            #expect(!noWind.supportsWindMode)
            #expect(throws: CockpitPresentationError.unavailableWindMode) {
                try adapter.makePresentation(flightPlan: flightPlan, legIndex: 0, mode: .wind)
            }
        } else {
            let wind = try adapter.makePresentation(flightPlan: flightPlan, legIndex: 0, mode: .wind)
            #expect(wind.supportsWindMode)
            #expect(wind.magneticHeadingDegrees != nil)
            #expect(wind.routeEvents[0].timeFromLegStartSeconds == (name == "editor-wind" ? 222 : 238))
            if name == "editor-wind" {
                #expect(wind.groundSpeedKnots == 101.86169458001739)
                #expect(wind.legDurationSeconds == 556)
            } else {
                #expect(wind.groundSpeedKnots == 95)
                #expect(wind.legDurationSeconds == 596)
                #expect(wind.magneticHeadingDegrees == wind.magneticCourseDegrees)
            }
        }
    }

    @Test(arguments: [
        (2.0, "002°"),
        (5.0, "005°"),
        (348.0, "348°")
    ])
    func cockpitUsesThreeDigitAviationDegrees(_ value: Double, _ expected: String) {
        let formatted = CockpitPresentationFormatter.aviationDegrees(value)

        #expect(formatted == expected)
        #expect(!formatted.contains("M"))
    }

    @Test func cockpitCollapsesIdenticalFrequenciesAcrossPhasesForDisplayOnly() throws {
        let enRoute = CockpitPresentationData.Frequency(
            id: "en-route-nat",
            phase: .enRoute,
            role: nil,
            service: "NAT",
            frequencyMHz: 112.4,
            source: .vorDme
        )
        let arrival = CockpitPresentationData.Frequency(
            id: "arrival-nat",
            phase: .arrival,
            role: nil,
            service: "NAT",
            frequencyMHz: 112.4,
            source: .vorDme
        )
        let frequencies: [FlightPhase: [CockpitPresentationData.Frequency]] = [
            .enRoute: [enRoute],
            .arrival: [arrival]
        ]

        let display = CockpitPresentationAdapter().makeDisplayFrequencies(from: frequencies)

        #expect(display.count == 1)
        let collapsed = try #require(display.first)
        #expect(collapsed.service == "NAT")
        #expect(collapsed.serviceType == "VOR/DME")
        #expect(collapsed.frequencyMHz == 112.4)
        #expect(collapsed.phases == [.enRoute, .arrival])
        #expect(frequencies[.enRoute] == [enRoute])
        #expect(frequencies[.arrival] == [arrival])
    }

    @Test func cockpitKeepsMeaningfullyDifferentFrequenciesDistinct() {
        let frequencies: [FlightPhase: [CockpitPresentationData.Frequency]] = [
            .enRoute: [
                .init(id: "en-route-nat", phase: .enRoute, role: nil, service: "NAT", frequencyMHz: 112.4, source: .vorDme)
            ],
            .arrival: [
                .init(id: "arrival-nat", phase: .arrival, role: nil, service: "NAT", frequencyMHz: 113.5, source: .vorDme)
            ]
        ]

        let display = CockpitPresentationAdapter().makeDisplayFrequencies(from: frequencies)

        #expect(display.count == 2)
        #expect(display.map(\.frequencyMHz) == [112.4, 113.5])
        #expect(display.allSatisfy { $0.serviceType == "VOR/DME" })
    }

    @Test func newFlightSessionIsReadyForExpectedLegAndMode() {
        let flightPlanID = UUID()
        let legIDs = [UUID(), UUID(), UUID()]
        let flight = Flight(
            flightPlanID: flightPlanID,
            legIDs: legIDs,
            activeLegIndex: 2,
            executionMode: .wind
        )

        #expect(flight.flightPlanID == flightPlanID)
        #expect(flight.legIDs == legIDs)
        #expect(flight.activeLegIndex == 2)
        #expect(flight.executionMode == .wind)
        #expect(flight.legState == .ready)
        #expect(flight.legStartedAt == nil)
    }

    @Test func startingLegRecordsTimestampAndDerivesElapsedTime() throws {
        let startedAt = Date(timeIntervalSince1970: 1_000)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID()],
            activeLegIndex: 0,
            executionMode: .noWind
        )

        try flight.startLeg(at: startedAt)
        #expect(flight.legState == .active)
        #expect(flight.legStartedAt == startedAt)
        #expect(try #require(flight.elapsedTime(at: startedAt.addingTimeInterval(37))) == 37)
    }

    @Test func startingActiveLegDoesNotReplaceOriginalTimestamp() throws {
        let originalStart = Date(timeIntervalSince1970: 1_000)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID()],
            activeLegIndex: 0,
            executionMode: .wind
        )

        try flight.startLeg(at: originalStart)
        #expect(throws: Flight.TransitionError.legAlreadyStarted(0)) {
            try flight.startLeg(at: originalStart.addingTimeInterval(20))
        }
        #expect(flight.legStartedAt == originalStart)
    }

    @Test func startingLegDoesNotMutateImportedPlannedNavigation() throws {
        let flightPlan = try FPLNavDecoder().decode(
            try fixtureData("editor-wind", directory: "V7/Editor")
        )
        let originalFlight = flightPlan
        let originalPlannedNavigation = try eligiblePlannedNavigation(flightPlan)
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: originalPlannedNavigation.defaultMode
        )

        try flight.startLeg(at: Date(timeIntervalSince1970: 1_000))

        #expect(flightPlan == originalFlight)
        #expect(try eligiblePlannedNavigation(flightPlan) == originalPlannedNavigation)
        #expect(flight.executionMode == originalPlannedNavigation.defaultMode)
    }

    @Test func featureStartIsAtomicAndPreservesOriginalStartAfterDuplicateCommand() throws {
        let flightPlan = try twoLegFlight()
        let originalStart = Date(timeIntervalSince1970: 1_000)
        var state = CockpitFeatureState()
        try state.accept(flightPlan)

        try state.startLeg(at: originalStart)
        let startedState = state

        #expect(throws: Flight.TransitionError.legAlreadyStarted(0)) {
            try state.startLeg(at: originalStart.addingTimeInterval(20))
        }
        #expect(state == startedState)
        #expect(state.flight?.legTimings.count == 1)
        #expect(state.flight?.legStartedAt == originalStart)
        #expect(state.activeLegStartChecklist?.legID == flightPlan.legs[0].id)
    }

    @Test func positionCheckLifecycleNeverMutatesFlightContracts() throws {
        let flightPlan = try twoLegFlight()
        var cockpit = CockpitFeatureState()
        try cockpit.accept(flightPlan)
        try cockpit.startLeg(at: Date(timeIntervalSince1970: 1_000))
        let authoritativeFlight = try #require(cockpit.flight)
        let sample = AircraftLocationSample(
            coordinate: WGS84Coordinate(latitudeDegrees: 32.1, longitudeDegrees: 34.8),
            observedAt: Date(timeIntervalSince1970: 1_001),
            horizontalAccuracyMeters: 35,
            trueCourseDegrees: 72,
            courseAccuracyDegrees: 5,
            groundSpeedMetersPerSecond: 40,
            speedAccuracyMetersPerSecond: 1
        )

        let active = PositionCheckState.idle.transition(
            .holdCompleted(availability: .ready(sample), restoration: .empty),
            now: .zero
        ).state
        _ = active.transition(
            .locationAvailabilityChanged(.unavailable(.signalLost)),
            now: .seconds(2)
        )
        let acquiring = PositionCheckState.idle.transition(
            .holdCompleted(availability: .acquiring, restoration: .empty),
            now: .seconds(3)
        ).state
        let request = try #require(acquiring.acquisitionRequest)
        _ = acquiring.transition(.deadlineReached(request.generation), now: .seconds(13))
        _ = active.transition(.end, now: .seconds(4))

        #expect(cockpit.flight == authoritativeFlight)
        #expect(cockpit.flight?.activeLegIndex == 0)
        #expect(cockpit.flight?.legStartedAt == Date(timeIntervalSince1970: 1_000))
    }

    @Test func elapsedTimeIncludesIntervalsWithoutUITimerUpdates() throws {
        let startedAt = Date(timeIntervalSince1970: 10_000)
        let returnedToForegroundAt = startedAt.addingTimeInterval(187)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID()],
            activeLegIndex: 0,
            executionMode: .noWind
        )

        try flight.startLeg(at: startedAt)

        #expect(flight.elapsedTime(at: returnedToForegroundAt) == 187)
        #expect(flight.legStartedAt == startedAt)
    }

    @Test func automaticWaypointProgressionUsesOneAtomicTimestamp() throws {
        let legIDs = [UUID(), UUID()]
        let startedAt = Date(timeIntervalSince1970: 36_000)
        let reachedAt = Date(timeIntervalSince1970: 36_314)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: legIDs,
            activeLegIndex: 0,
            executionMode: .noWind,
            progressionPolicy: .automaticNextLeg
        )

        try flight.startLeg(at: startedAt)
        try flight.reachCurrentWaypoint(at: reachedAt)

        #expect(flight.activeLegIndex == 1)
        #expect(flight.legState == .active)
        #expect(flight.legTimings[0].legID == legIDs[0])
        #expect(flight.legTimings[0].reachedAt == reachedAt)
        #expect(flight.legTimings[0].actualElapsedDuration == 314)
        #expect(flight.legTimings[1].startedAt == reachedAt)
        #expect(flight.legTimings[0].reachedAt == flight.legTimings[1].startedAt)
        #expect(flight.legStartedAt == reachedAt)
    }

    @Test func destinationIdentificationRecordsOnceWithoutChangingActiveTiming() throws {
        let startedAt = Date(timeIntervalSince1970: 100)
        let identifiedAt = Date(timeIntervalSince1970: 140)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID(), UUID()],
            activeLegIndex: 0,
            executionMode: .wind
        )
        try flight.startLeg(at: startedAt)

        try flight.identifyDestination(at: identifiedAt)

        #expect(flight.destinationIdentifiedAt == identifiedAt)
        #expect(flight.legTimings[0].destinationIdentifiedAt == identifiedAt)
        #expect(flight.legStartedAt == startedAt)
        #expect(flight.elapsedTime(at: Date(timeIntervalSince1970: 175)) == 75)
        #expect(flight.activeLegIndex == 0)
        #expect(flight.legState == .active)
        #expect(throws: Flight.TransitionError.destinationAlreadyIdentified(0)) {
            try flight.identifyDestination(at: Date(timeIntervalSince1970: 160))
        }
        #expect(flight.destinationIdentifiedAt == identifiedAt)
    }

    @Test func reachingWithoutIdentificationDoesNotFabricateIdentification() throws {
        let reachedAt = Date(timeIntervalSince1970: 200)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID(), UUID()],
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try flight.startLeg(at: Date(timeIntervalSince1970: 100))

        try flight.reachCurrentWaypoint(at: reachedAt)

        #expect(flight.legTimings[0].destinationIdentifiedAt == nil)
        #expect(flight.legTimings[0].reachedAt == reachedAt)
        #expect(flight.legTimings[1].startedAt == reachedAt)
    }

    @Test func identifyThenReachPreservesDistinctObservationsAndActualETA() throws {
        let startedAt = Date(timeIntervalSince1970: 100)
        let identifiedAt = Date(timeIntervalSince1970: 140)
        let reachedAt = Date(timeIntervalSince1970: 175)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID()],
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try flight.startLeg(at: startedAt)

        try flight.identifyDestination(at: identifiedAt)
        try flight.reachCurrentWaypoint(at: reachedAt)

        let timing = try #require(flight.legTimings.first)
        #expect(timing.destinationIdentifiedAt == identifiedAt)
        #expect(timing.reachedAt == reachedAt)
        #expect(timing.actualElapsedDuration == 75)
        #expect(flight.legState == .completed)
        #expect(flight.legStartedAt == startedAt)
    }

    @Test func manualWaypointProgressionWaitsForASecondStartTimestamp() throws {
        let reachedAt = Date(timeIntervalSince1970: 36_314)
        let secondStart = Date(timeIntervalSince1970: 36_400)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID(), UUID()],
            activeLegIndex: 0,
            executionMode: .wind,
            progressionPolicy: .manualNextLeg
        )

        try flight.startLeg(at: Date(timeIntervalSince1970: 36_000))
        try flight.reachCurrentWaypoint(at: reachedAt)

        #expect(flight.activeLegIndex == 1)
        #expect(flight.legState == .ready)
        #expect(flight.legStartedAt == nil)
        #expect(flight.legTimings.count == 1)

        try flight.startLeg(at: secondStart)
        #expect(flight.legState == .active)
        #expect(flight.legStartedAt == secondStart)
    }

    @Test func waypointCannotBeReachedWhileReady() {
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID()],
            activeLegIndex: 0,
            executionMode: .noWind
        )

        #expect(throws: Flight.TransitionError.legNotActive) {
            try flight.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 100))
        }
        #expect(flight.legTimings.isEmpty)
    }

    @Test func duplicateFinalWaypointDoesNotOverwriteRecordedTimestamp() throws {
        let reachedAt = Date(timeIntervalSince1970: 200)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [UUID()],
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try flight.startLeg(at: Date(timeIntervalSince1970: 100))
        try flight.reachCurrentWaypoint(at: reachedAt)

        #expect(throws: Flight.TransitionError.waypointAlreadyReached(0)) {
            try flight.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 300))
        }
        #expect(flight.legTimings[0].reachedAt == reachedAt)
        #expect(flight.activeLegIndex == 0)
        #expect(flight.legState == .completed)
    }

    @Test func progressionDoesNotMutateImportedPlannedNavigation() throws {
        let flightPlan = try twoLegFlight()
        let originalFlight = flightPlan
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )

        try flight.startLeg(at: Date(timeIntervalSince1970: 100))
        try flight.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 200))

        #expect(flightPlan == originalFlight)
        #expect(flight.activeLegIndex == 1)
    }

    @Test func cockpitFeatureStateAdvancesPresentationInManualMode() throws {
        let flightPlan = try twoLegFlight()
        var state = CockpitFeatureState(progressionPolicy: .manualNextLeg)
        try state.accept(flightPlan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        try state.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 200))

        let flight = try #require(state.flight)
        let cockpit = try CockpitPresentationAdapter().makePresentation(
            flightPlan: flightPlan,
            legIndex: state.selectedLegIndex,
            mode: state.mode
        )
        let map = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: flight
        )

        #expect(state.selectedLegIndex == 1)
        #expect(flight.legState == .ready)
        #expect(flight.legStartedAt == nil)
        #expect(cockpit.origin == flightPlan.legs[1].departure.name)
        #expect(cockpit.destination == flightPlan.legs[1].arrival.name)
        #expect(map.activeLeg?.id == flightPlan.legs[1].id)
        #expect(map.nextLegPreview == nil)
        #expect(map.readyFocusTarget == map.activeLeg?.from)
    }

    @Test func nextLegPreparationUsesSavedResolvedValuesAndIsAbsentOnFinalLeg() throws {
        let flightPlan = try twoLegFlight()
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let adapter = CockpitPresentationAdapter()

        let next = try #require(try adapter.makeNextLegPreparation(flightPlan: flightPlan, flight: flight))
        #expect(next.legIndex == 1)
        #expect(next.origin == flightPlan.legs[1].departure.name)
        #expect(next.destination == flightPlan.legs[1].arrival.name)
        #expect(next.direction == .heading(355))
        #expect(next.initialAltitudeFeetMsl == 2000)
        #expect(next.plannedDurationSeconds == 40)
        #expect(next.immediateAltitudeFeetMsl == nil)
        #expect(next.immediateFrequencyChange == nil)

        try flight.startLeg(at: Date(timeIntervalSince1970: 100))
        try flight.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 140))
        #expect(try adapter.makeNextLegPreparation(flightPlan: flightPlan, flight: flight) == nil)
    }

    @Test func nextLegPreparationLabelsSavedCourseWhenNoHeadingExists() throws {
        let flightPlan = try twoLegFlight()
        let flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .noWind
        )

        let next = try #require(
            try CockpitPresentationAdapter().makeNextLegPreparation(flightPlan: flightPlan, flight: flight)
        )
        #expect(next.direction == .course(355))
    }

    @Test func nextLegPreparationUsesExplicitSavedStartChanges() throws {
        let flightPlan = try twoLegFlight(withImmediateChanges: true)
        let flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )

        let next = try #require(
            try CockpitPresentationAdapter().makeNextLegPreparation(flightPlan: flightPlan, flight: flight)
        )
        #expect(next.immediateAltitudeFeetMsl == 1500)
        #expect(next.immediateFrequencyChange == .init(service: "Next Control", frequencyMHz: 120.6))
    }

    @Test func previousLegSummaryUsesSavedValuesAndSessionTiming() throws {
        let flightPlan = try summaryFlight()
        let originalFlight = flightPlan
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let adapter = CockpitPresentationAdapter()
        #expect(try adapter.makePreviousLegSummary(flightPlan: flightPlan, flight: flight) == nil)

        try flight.startLeg(at: Date(timeIntervalSince1970: 1_000))
        try flight.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_375))
        let summary = try #require(try adapter.makePreviousLegSummary(flightPlan: flightPlan, flight: flight))

        #expect(summary.plannedDurationSeconds == 382)
        #expect(summary.revisedETASeconds == nil)
        #expect(summary.actualDurationSeconds == 375)
        #expect(summary.deltaSeconds == -7)
        #expect(CockpitPresentationFormatter.signedDuration(summary.deltaSeconds) == "-00:07")
        #expect(summary.magneticHeadingDegrees == 355)
        #expect(summary.magneticCourseDegrees == 355)
        #expect(summary.vorDme?.station == "SYN")
        #expect(summary.vorDme?.magneticRadialFromDegrees == 270)
        #expect(summary.vorDme?.slantRangeNauticalMiles == 12.4)
        #expect(summary.targets.map(\.name) == ["IP1", flightPlan.legs[0].arrival.name])
        if case .passedWithoutReport = summary.targets[0].outcome {
            // Expected: completing the leg retains no fabricated actual ETA for an unreported point.
        } else {
            Issue.record("Expected the unreported target to be passed without report")
        }
        #expect(summary.targets.allSatisfy { $0.referenceETADisclosures.isEmpty })
        #expect(summary.headingHistory.baselineDegrees == 355)
        #expect(summary.headingHistory.commits.isEmpty)
        #expect(summary.headingHistory.operationalDegrees == 355)
        #expect(flightPlan == originalFlight)
    }

    @Test func previousLegHistoryProjectsTargetsETACommitOrderDisclosuresAndHeadingCommits() throws {
        let flightPlan = try FPLNavDecoder().decode(try fixtureData("editor-wind", directory: "V7/Editor"))
        let start = Date(timeIntervalSince1970: 10_000)
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let map = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let points = map.identificationPoints
        let first = try #require(points.first)
        let reported = try #require(points.last)
        let target = NavigationTimingTargetKey(
            legID: reported.id.legID,
            kind: .identificationPoint,
            targetID: reported.id.identificationPointID
        )

        try flight.startLeg(at: start)
        flight.initializePilotETA(targetKey: target, plannedElapsedSeconds: reported.plannedElapsedSeconds)
        flight.adjustPilotETA(targetKey: target, by: 5)
        flight.commitPilotETA(targetKey: target)
        flight.beginEditingPilotETA(targetKey: target)
        flight.adjustPilotETA(targetKey: target, by: 5)
        flight.commitPilotETA(targetKey: target)
        let didShowReference = flight.showPilotETACheck(
            targetKey: target,
            observationKey: first.id,
            plannedObservationElapsed: TimeInterval(first.plannedElapsedSeconds),
            actualObservationElapsed: TimeInterval(first.plannedElapsedSeconds + 10),
            plannedTargetElapsed: TimeInterval(reported.plannedElapsedSeconds)
        )
        #expect(didShowReference)
        flight.openPilotHeadingEditor(baselineDegrees: 355)
        flight.adjustPilotHeading(by: 2)
        flight.commitPilotHeading()
        flight.openPilotHeadingEditor(baselineDegrees: 355)
        flight.adjustPilotHeading(by: 3)
        flight.commitPilotHeading()
        try flight.reachIdentificationPoint(
            key: reported.id,
            orderedActiveLegPointKeys: points.map(\.id),
            at: start.addingTimeInterval(TimeInterval(reported.plannedElapsedSeconds + 14))
        )
        try flight.reachCurrentWaypoint(
            at: start.addingTimeInterval(TimeInterval(map.plannedDurationSeconds + 8))
        )

        let summary = try #require(
            try CockpitPresentationAdapter().makePreviousLegSummary(flightPlan: flightPlan, flight: flight)
        )
        #expect(summary.targets.map(\.name) == points.map(\.name) + [flightPlan.legs[0].arrival.name])
        let initialRevision = IdentificationPointTimingCalculator.roundToNearestFiveSeconds(
            reported.plannedElapsedSeconds
        )
        #expect(summary.targets.last(where: { $0.id == target })?.revisedETACommits == [
            initialRevision + 5,
            initialRevision + 10
        ])
        #expect(summary.targets.last(where: { $0.id == target })?.referenceETADisclosures.count == 1)
        if case .reached(let actual, let difference) = summary.targets[0].outcome {
            #expect(actual == reported.plannedElapsedSeconds + 14)
            #expect(difference == actual - (initialRevision + 10))
        } else {
            Issue.record("Expected the reported target to retain actual ETA and signed difference")
        }
        #expect(summary.headingHistory.commits == [357, 360])
        #expect(summary.headingHistory.operationalDegrees == 360)
    }

    @Test func previousLegSummaryUsesCompletedLegRevisedDestinationETAAsComparisonBasis() throws {
        let flightPlan = try summaryFlight()
        let originalFlight = flightPlan
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let target = NavigationTimingTargetKey(
            legID: flightPlan.legs[0].id,
            kind: .destination,
            targetID: flightPlan.legs[0].arrival.id
        )
        flight.initializePilotETA(targetKey: target, plannedElapsedSeconds: 382)
        for _ in 0..<4 { flight.adjustPilotETA(targetKey: target, by: 5) }
        flight.commitPilotETA(targetKey: target)
        try flight.startLeg(at: Date(timeIntervalSince1970: 1_000))
        try flight.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_407))

        let summary = try #require(
            try CockpitPresentationAdapter().makePreviousLegSummary(flightPlan: flightPlan, flight: flight)
        )
        #expect(summary.plannedDurationSeconds == 382)
        #expect(summary.revisedETASeconds == 400)
        #expect(summary.actualDurationSeconds == 407)
        #expect(summary.deltaSeconds == 7)
        #expect(CockpitPresentationFormatter.signedDuration(summary.deltaSeconds) == "+00:07")
        #expect(flightPlan == originalFlight)
    }

    @Test func previousLegSummaryOnlyExposesMostRecentlyCompletedLeg() throws {
        let flightPlan = try twoLegFlight()
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        try flight.startLeg(at: Date(timeIntervalSince1970: 100))
        try flight.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 140))
        try flight.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 180))

        let summary = try #require(
            try CockpitPresentationAdapter().makePreviousLegSummary(flightPlan: flightPlan, flight: flight)
        )
        #expect(summary.legIndex == 1)
        #expect(summary.origin == flightPlan.legs[1].departure.name)
        #expect(summary.destination == flightPlan.legs[1].arrival.name)
    }

    @Test func advancingToSecondLegPreservesFirstLegRevisedETAHistoricalComparison() throws {
        let flightPlan = try twoLegFlight()
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let map = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let planned = map.destinationTarget.plannedElapsedSeconds
        flight.initializePilotETA(targetKey: map.destinationTarget.id, plannedElapsedSeconds: planned)
        flight.adjustPilotETA(targetKey: map.destinationTarget.id, by: 10)
        flight.commitPilotETA(targetKey: map.destinationTarget.id)
        let revised = try #require(flight.committedPilotETA(targetKey: map.destinationTarget.id))
        let start = Date(timeIntervalSince1970: 2_000)
        try flight.startLeg(at: start)
        try flight.reachCurrentWaypoint(at: start.addingTimeInterval(TimeInterval(revised + 2)))

        #expect(flight.activeLegIndex == 1)
        let summary = try #require(
            try CockpitPresentationAdapter().makePreviousLegSummary(flightPlan: flightPlan, flight: flight)
        )
        #expect(summary.legIndex == 0)
        #expect(summary.plannedDurationSeconds == planned)
        #expect(summary.revisedETASeconds == revised)
        #expect(summary.actualDurationSeconds == revised + 2)
        #expect(summary.deltaSeconds == 2)
    }

    @Test func startingFirstLegCreatesPendingChecklistWithoutChangingTimingOrPlannedNavigation() throws {
        let flightPlan = try twoLegFlight()
        let originalFlight = flightPlan
        let startedAt = Date(timeIntervalSince1970: 1_000)
        var state = CockpitFeatureState()
        try state.accept(flightPlan)

        try state.startLeg(at: startedAt)

        let checklist = try #require(state.activeLegStartChecklist)
        #expect(checklist.legID == flightPlan.legs[0].id)
        #expect(checklist.reviewState == .pending)
        #expect(checklist.presentationState == .expanded)
        #expect(checklist.phaseState == .available)
        #expect(state.flight?.legStartedAt == startedAt)
        #expect(state.flight?.elapsedTime(at: startedAt.addingTimeInterval(17)) == 17)
        #expect(state.flightPlan == originalFlight)
    }

    @Test func builtInLegStartTemplateDefinesTzeKivunAndGamadWithoutFlightValues() throws {
        let template = LegStartChecklistTemplate.tzeKivun
        let gamad = try #require(template.cruiseSection)
        let allTemplateText = ([template.featureTitle, template.displayName, template.collapsedTitle] +
            template.sections.flatMap { section in
                [section.title].compactMap { $0 } + section.items.flatMap {
                    [$0.title, $0.instruction].compactMap { $0 } + $0.staticLines
                }
            }).joined(separator: " ")

        #expect(template.id == "tze-kivun-gamad")
        #expect(template.displayName == "צא כיוון")
        #expect(gamad.title == "גמ״ד")
        #expect(gamad.items.map(\.kind) == [.altitude, .speedAndEngine, .reporting])
        #expect(template.item(.direction)?.instruction == "Check magnetic compass")
        #expect(template.item(.speedAndEngine)?.staticLines == [
            "Oil pressure", "Oil temperature", "Amperage · Suction · Fuel"
        ])
        #expect(!allTemplateText.contains("002°"))
        #expect(!allTemplateText.contains("3,000"))
        #expect(!allTemplateText.contains("KIAS"))
    }

    @Test func bundledLegStartTemplatesAreValidatedAndEquivalent() throws {
        let templates = LegStartChecklistTemplate.bundled

        #expect(templates.map(\.id) == [
            "tze-kivun-gamad",
            "establish-heading-cruise-check"
        ])
        for template in templates {
            #expect(try template.validated() == template)
            #expect(template.sections.flatMap(\.items).map(\.kind) == [
                .timer, .direction, .altitude, .speedAndEngine, .reporting
            ])
        }
        #expect(templates[0].layoutDirection == .rightToLeft)
        #expect(templates[1].layoutDirection == .leftToRight)
        #expect(templates[1].displayName == "Establish Heading")
        #expect(templates[1].cruiseSection?.title == "CRUISE CHECK")
        #expect(templates[1].item(.reporting)?.instruction == "What is the next report?")
    }

    @Test(arguments: [false, true])
    func waypointIdentificationHidesChecklistWithoutChangingReviewOrTiming(wasNoted: Bool) throws {
        let flightPlan = try twoLegFlight()
        let originalFlight = flightPlan
        let start = Date(timeIntervalSince1970: 100)
        let identified = Date(timeIntervalSince1970: 125)
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        try state.startLeg(at: start)
        if wasNoted {
            state.noteLegStartChecklist()
        }

        try state.identifyDestination(at: identified)

        let checklist = try #require(state.activeLegStartChecklist)
        #expect(checklist.phaseState == .hiddenForPhase)
        #expect(checklist.reviewState == (wasNoted ? .noted : .pending))
        #expect(state.flight?.destinationIdentifiedAt == identified)
        #expect(state.flight?.legStartedAt == start)
        #expect(state.flight?.elapsedTime(at: Date(timeIntervalSince1970: 140)) == 40)
        #expect(state.flightPlan == originalFlight)
        state.reopenLegStartChecklist()
        #expect(state.activeLegStartChecklist?.phaseState == .hiddenForPhase)
    }

    @Test func reachedNowHidesPendingChecklistWithoutFabricatingNoted() throws {
        let flightPlan = try twoLegFlight()
        var state = CockpitFeatureState(progressionPolicy: .manualNextLeg)
        try state.accept(flightPlan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))

        try state.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 140))

        let firstLegChecklist = try #require(state.legStartChecklists[flightPlan.legs[0].id])
        #expect(firstLegChecklist.phaseState == .hiddenForPhase)
        #expect(firstLegChecklist.reviewState == .pending)
        #expect(state.activeLegStartChecklist == nil)
    }

    @Test func amendmentLegChooserDistinguishesRepeatedOriginalOccurrences() throws {
        let base = try twoLegFlight()
        let first = base.legs[0]
        let second = base.legs[1]
        let repeated = NavigationLeg(id: UUID(), departure: first.departure, arrival: first.arrival,
                                     windOverride: first.windOverride, remark: first.remark)
        let route = RouteAmendmentRoute(
            legs: [first, second, repeated],
            firstAvailable: .init(legIndex: 0, legID: first.id, fraction: 0)
        )
        let draft = RouteAmendmentDraft(flightID: UUID())
        let name = try #require(route.originalLeg(first.id)?.name)
        let choices = draft.legChoices(on: route, originalsOnly: true)
        let rows = draft.legChoiceRows(choices, on: route)
        #expect(rows.map(\.id) == choices)
        #expect(rows[0].name == "Leg 1 · \(name)")
        #expect(rows[2].name == "Leg 3 · \(name)")
        #expect(rows[1].name == route.originalLeg(second.id)?.name)
        #expect(draft.legChoiceRows([.original(first.id)], on: route).first?.name == name)
    }

    @Test func amendmentOriginalReferenceUsesFullPlannedValuesInTheFlightMode() throws {
        let base = try twoLegFlight()
        let leg = base.legs[0]
        let planned = PlannedLegNavigation(
            legID: leg.id,
            trueCourse: .init(value: 40),
            magneticCourse: .init(value: 35),
            groundDistance: .init(value: 12),
            initialAltitudeMsl: .init(value: 2500),
            noWind: .init(durationSeconds: 520, groundSpeed: .init(value: 83)),
            withWind: .init(timing: .init(durationSeconds: 610, groundSpeed: .init(value: 71)),
                            effectiveWind: .init(directionFromTrue: .init(value: 90), speed: .init(value: 10)),
                            trueHeading: .init(value: 45), magneticHeading: .init(value: 40),
                            windCorrection: .init(value: 5))
        )
        let partialDeparture = RouteAmendmentAnchor(legIndex: 0, legID: leg.id, fraction: 0.5)
        let noWind = RouteAmendmentRoute(legs: base.legs, firstAvailable: partialDeparture, planning: [planned])
        let wind = RouteAmendmentRoute(legs: base.legs, firstAvailable: partialDeparture,
                                      planning: [planned], navigationMode: .wind)
        #expect(noWind.originalLeg(leg.id)?.mode == .noWind)
        #expect(noWind.originalLeg(leg.id)?.direction == 35)
        #expect(noWind.originalLeg(leg.id)?.durationSeconds == 520)
        #expect(wind.originalLeg(leg.id)?.mode == .wind)
        #expect(wind.originalLeg(leg.id)?.direction == 40)
        #expect(wind.originalLeg(leg.id)?.durationSeconds == 610)
    }

    @MainActor
    @Test func manualAmendmentKeepsCapturedModeAndPilotEntriesThroughCheckAndPause() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = try #require(state.flight)
        let route = try #require(state.routeForAmendment)
        let end = route.anchor(at: 1, fraction: 1)
        let via = WGS84Coordinate(latitudeDegrees: 32.5, longitudeDegrees: 35)
        state.updateRouteAmendment(.open, mode: .manual)
        state.updateRouteAmendment(.togglePlotting)
        state.updateRouteAmendment(.chooseAnchor(route.firstAvailable))
        state.updateRouteAmendment(.plot(.init(position: via)))
        state.updateRouteAmendment(.plot(.init(position: route.coordinate(at: end), anchors: [end])))
        state.updateRouteAmendment(.finishHere)

        let draft = try #require(state.routeAmendmentDraft)
        let legs = draft.reviewLegs(on: route)
        try #require(legs.count == 2)
        let leg = legs[0]
        state.updateRouteAmendment(.editLeg(leg.id))
        state.updateRouteAmendment(.saveLegValues)
        #expect(state.routeAmendmentDraft?.editor == nil)
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route)[0].values == nil)
        state.updateRouteAmendment(.editLeg(leg.id))
        state.updateRouteAmendment(.editLegField(.heading, "87"))
        state.updateRouteAmendment(.editLegField(.duration, "03:20"))
        state.updateRouteAmendment(.editLegField(.visualReference, "Road junction"))
        state.updateRouteAmendment(.saveLegValues)
        let firstSave = try #require(state.routeAmendmentDraft?.reviewLegs(on: route))
        #expect(firstSave[0].values?.headingMagnetic == 87)
        #expect(firstSave[0].values?.durationSeconds == 200)
        #expect(firstSave[0].values?.visualReference == "Road junction")
        #expect(firstSave[1].values == nil)

        state.updateRouteAmendment(.editLeg(legs[1].id))
        state.updateRouteAmendment(.editLegField(.heading, "024"))
        state.updateRouteAmendment(.editLegField(.duration, "0540"))
        state.updateRouteAmendment(.saveLegValues)
        let saved = try #require(state.routeAmendmentDraft?.reviewLegs(on: route))
        #expect(saved[0] == firstSave[0])
        #expect(saved[1].values?.headingMagnetic == 24)
        #expect(saved[1].values?.durationSeconds == 340)

        state.updateRouteAmendment(.checkLeg(leg.id))
        guard case .available(_, _, .noWind)? = state.routeAmendmentDraft?.editor?.estimate else {
            Issue.record("Expected a no-wind estimate for the first leg")
            return
        }
        #expect(state.routeAmendmentDraft?.editor?.entry.magneticHeading == 87)
        state.updateRouteAmendment(.editLegField(.heading, "150"))
        state.updateRouteAmendment(.editLegField(.minutes, "05"))
        state.updateRouteAmendment(.editLegField(.seconds, "13"))
        state.updateRouteAmendment(.adjustFlightTime(5))
        state.updateRouteAmendment(.adjustHeading(-1))
        state.updateRouteAmendment(.toggleCheck)
        state.updateRouteAmendment(.toggleCheck)
        state.updateRouteAmendment(.inspectOriginal)
        let original = RouteAmendmentDraft.LegChoice.original(plan.legs[0].id)
        let another = RouteAmendmentDraft.LegChoice.original(plan.legs[1].id)
        state.updateRouteAmendment(.plot(.init(position: via, legHits: [.proposed(leg.id)])))
        #expect(state.routeAmendmentDraft?.isInspecting == true)
        state.updateRouteAmendment(.plot(.init(position: via, legHits: [original, .proposed(leg.id), another])))
        #expect(state.routeAmendmentDraft?.legPanel == .chooser([original, another], inspecting: true, overlap: true))
        state.updateRouteAmendment(.selectLeg(another))
        #expect(state.routeAmendmentDraft?.legPanel == .original(plan.legs[1].id, inspecting: true))
        state.updateRouteAmendment(.closeLegPanel)
        #expect(state.routeAmendmentDraft?.legPanel == .editor)
        state.updateRouteAmendment(.inspectOriginal)
        state.updateRouteAmendment(.closeLegPanel)
        let comparison = try #require(state.routeAmendmentDraft?.editor)
        #expect(comparison.entry.heading == "149")
        #expect(comparison.entry.durationSeconds == 318)
        #expect(comparison.entry.visualReference == "Road junction")
        #expect(comparison.referenceID == plan.legs[1].id)
        state.updateRouteAmendment(.pause)
        state.updateRouteAmendment(.resume, mode: .assisted)
        #expect(state.routeAmendmentDraft?.mode == .manual)
        #expect(state.routeAmendmentDraft?.editor == comparison)
        let retained = try #require(state.routeAmendmentDraft?.reviewLegs(on: route))
        #expect(retained[0].entry == comparison.entry)
        #expect(retained[1] == saved[1])
        #expect(state.flight == flight)

        state.updateRouteAmendment(.backToLegReview)
        state.updateRouteAmendment(.plot(.init(position: via, legHits: [original, .proposed(leg.id)])))
        #expect(state.routeAmendmentDraft?.editor?.id == leg.id)
        state.updateRouteAmendment(.backToLegReview)
        #expect(state.routeAmendmentDraft?.step == .review)
        #expect(state.routeAmendmentDraft?.reviewLegs(on: route) == retained)

        state.updateRouteAmendment(.discard)
        state.updateRouteAmendment(.open, mode: .assisted)
        state.updateRouteAmendment(.togglePlotting)
        #expect(state.routeAmendmentDraft?.mode == .assisted)
    }

    @Test func amendmentTimingUsesTheLegStartAndFlagsOnlyAnExceededETA() {
        let start = Date(timeIntervalSince1970: 100)
        let timing = RouteAmendmentLegTiming(startedAt: start, destination: "Ramat", etaSeconds: 330, isRevised: true)
        #expect(timing.elapsedSeconds(at: start.addingTimeInterval(-1)) == 0)
        #expect(timing.elapsedSeconds(at: start.addingTimeInterval(168)) == 168)
        #expect(!timing.hasPassedETA(at: start.addingTimeInterval(330)))
        #expect(timing.hasPassedETA(at: start.addingTimeInterval(331)))
    }

    @Test func partwayAnchorsRoundTripAndSplitAlongTheProjectedLine() throws {
        let plan = try twoLegFlight()
        let template = try #require(plan.legs.first)
        let from = RouteWaypoint(
            id: template.departure.id, name: "From", position: .init(latitudeDegrees: 20, longitudeDegrees: 170),
            plannedAltitude: template.departure.plannedAltitude, generatedNumber: 1, reportingPointReference: nil
        )
        let to = RouteWaypoint(
            id: template.arrival.id, name: "To", position: .init(latitudeDegrees: 70, longitudeDegrees: -170),
            plannedAltitude: template.arrival.plannedAltitude, generatedNumber: 2, reportingPointReference: nil
        )
        let leg = NavigationLeg(id: template.id, departure: from, arrival: to, windOverride: nil, remark: nil)
        let route = RouteAmendmentRoute(legs: [leg], firstAvailable: .init(legIndex: 0, legID: leg.id, fraction: 0))
        let midpoint = route.coordinate(on: leg, at: 0.5)
        let radiansPerDegree = Double.pi / 180
        let averageProjectedLatitude = (asinh(tan(20 * radiansPerDegree)) + asinh(tan(70 * radiansPerDegree))) / 2
        let expectedLatitude = atan(sinh(averageProjectedLatitude)) / radiansPerDegree
        #expect(abs(midpoint.latitudeDegrees - expectedLatitude) < 1e-10)
        #expect(abs(midpoint.longitudeDegrees) == 180)
        #expect(abs(route.fraction(on: leg, at: midpoint) - 0.5) < 1e-10)
        #expect(route.coordinate(on: leg, at: 0) == from.position)
        #expect(route.coordinate(on: leg, at: 1) == to.position)

        let departure = route.anchor(at: 0, fraction: 0.5)
        let rejoin = route.anchor(at: 0, fraction: 0.75)
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(departure), route: route)
        draft.update(.chooseRejoin, route: route)
        draft.update(.chooseAnchor(rejoin), route: route)
        draft.update(.confirmRejoin, route: route)
        let segments = draft.segments(on: route)
        try #require(segments.count == 4)
        #expect(segments[0].to == midpoint)
        #expect(segments[1].from == midpoint)
        #expect(segments[1].to == segments[2].from)
    }

    @Test func drawingNearAnAnchorKeepsTheFreeLocationUntilAnExactRouteTap() throws {
        let plan = try twoLegFlight()
        let leg = try #require(plan.legs.first)
        let route = RouteAmendmentRoute(legs: [leg], firstAvailable: .init(legIndex: 0, legID: leg.id, fraction: 0))
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.firstAvailable), route: route)
        let returnAnchor = route.anchor(at: 0, fraction: 0.7)
        let onRoute = route.coordinate(at: returnAnchor)
        let offRoute = WGS84Coordinate(latitudeDegrees: onRoute.latitudeDegrees, longitudeDegrees: onRoute.longitudeDegrees + 0.0001)
        draft.update(.plot(.init(position: offRoute, anchors: [returnAnchor])), route: route)
        #expect(draft.points.last?.position == offRoute)
        #expect(draft.finishCandidates(on: route).isEmpty)
        draft.update(.finishHere, route: route)
        #expect(draft.step == .drawing)
        #expect(draft.rejoin == nil)
        draft.update(.undo, route: route)

        draft.update(.plot(.init(position: onRoute, anchors: [returnAnchor])), route: route)
        #expect(draft.rejoin == returnAnchor)
        draft.update(.finishHere, route: route)
        #expect(draft.step == .review)
        #expect(draft.segments(on: route).last?.to == onRoute)
    }

    @Test func anExactWaypointCanonicalizesTheSameLegBeforeAutomaticRejoin() throws {
        let plan = try twoLegFlight()
        let leg = try #require(plan.legs.first)
        let route = RouteAmendmentRoute(legs: plan.legs, firstAvailable: .init(legIndex: 0, legID: leg.id, fraction: 0))
        let waypoint = route.anchor(at: 0, fraction: 1)
        let almostWaypoint = route.anchor(at: 0, fraction: 1 - 1e-9)
        var draft = RouteAmendmentDraft(flightID: UUID())
        draft.update(.chooseAnchor(route.firstAvailable), route: route)
        draft.update(.plot(.init(position: leg.arrival.position, anchors: [almostWaypoint, waypoint])), route: route)
        #expect(draft.rejoin == waypoint)
        #expect(draft.step == .review)
        draft.update(.finishHere, route: route)
        #expect(draft.step == .review)
        #expect(draft.rejoin == waypoint)
    }

    @Test func waypointPickerRespectsProgressAndTheOppositeAnchor() throws {
        let plan = try twoLegFlight()
        let leg = try #require(plan.legs.first)
        let route = RouteAmendmentRoute(legs: plan.legs, firstAvailable: .init(legIndex: 0, legID: leg.id, fraction: 0.1))
        var draft = RouteAmendmentDraft(flightID: UUID())
        let shared = route.anchor(at: 0, fraction: 1)
        let end = route.anchor(at: 1, fraction: 1)
        #expect(draft.availableStops(on: route).map(\.id) == [shared])
        draft.update(.chooseAnchor(shared), route: route)
        draft.update(.chooseRejoin, route: route)
        #expect(draft.availableStops(on: route).map(\.id) == [end])
        draft.update(.chooseAnchor(end), route: route)
        draft.update(.confirmRejoin, route: route)
        draft.update(.chooseDeparture, route: route)
        #expect(draft.availableStops(on: route).map(\.id) == [shared])
    }

    @MainActor
    @Test func automaticRejoinRetainsIntermediatePointsAndCanBeUndone() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let flight = try #require(state.flight)
        let route = try #require(state.routeForAmendment)
        let departure = route.anchor(at: 0, fraction: 0.2)
        let anchor = route.anchor(at: 1, fraction: 1)
        let stop = try #require(route.stops.first { $0.id == anchor })
        let via = WGS84Coordinate(latitudeDegrees: 32.5, longitudeDegrees: 35)
        state.updateRouteAmendment(.open)
        state.updateRouteAmendment(.togglePlotting)
        state.updateRouteAmendment(.chooseAnchor(departure))
        state.updateRouteAmendment(.plot(.init(position: via)))
        #expect(state.routeAmendmentDraft?.finishCandidates(on: route).isEmpty == true)
        state.updateRouteAmendment(.plot(.init(position: stop.position, waypoint: stop)))
        let before = try #require(state.routeAmendmentDraft)
        let first = try #require(before.points.first)

        #expect(state.routeAmendmentDraft?.rejoin == anchor)
        #expect(!state.isAmendmentPlotting)
        let finished = try #require(state.routeAmendmentDraft)
        #expect(finished.step == .review)
        #expect(finished.rejoin == anchor)
        #expect(finished.points == [first])
        #expect(finished.segments(on: route).filter { $0.role == .proposed }.count == 2)
        #expect(state.flight == flight)

        state.updateRouteAmendment(.back)
        state.updateRouteAmendment(.undo)
        #expect(state.routeAmendmentDraft?.points == before.points)
        #expect(state.routeAmendmentDraft?.selectedPointID == first.id)
        #expect(state.routeAmendmentDraft?.rejoin == nil)
    }

    @Test func automaticRejoinDisambiguatesOverlappingLegsAndKeepsFreePointCorrection() throws {
        let plan = try twoLegFlight()
        let leg = try #require(plan.legs.first)
        let reverse = NavigationLeg(id: UUID(), departure: leg.arrival, arrival: leg.departure,
                                    windOverride: nil, remark: nil)
        let route = RouteAmendmentRoute(
            legs: [leg, reverse], firstAvailable: .init(legIndex: 0, legID: leg.id, fraction: 0)
        )
        var draft = RouteAmendmentDraft(flightID: UUID())
        let departure = route.anchor(at: 0, fraction: 0.1)
        let first = route.anchor(at: 0, fraction: 0.7)
        let later = route.anchor(at: 1, fraction: 0.3)
        let location = route.coordinate(at: first)

        draft.update(.chooseAnchor(departure), route: route)
        draft.update(.plot(.init(position: location, anchors: [later, first, first])), route: route)
        draft.update(.finishHere, route: route)
        #expect(draft.step == .crossing([first, later], .rejoin))
        #expect(draft.rejoin == nil)
        draft.update(.chooseAnchor(later), route: route)
        #expect(draft.step == .review)
        #expect(draft.rejoin == later)

        draft.update(.chooseRejoin, route: route)
        draft.update(.back, route: route)
        draft.update(.plot(.init(position: route.coordinate(at: later))), route: route)
        let endpoint = try #require(draft.points.last)
        draft.update(.movePoint(endpoint.id), route: route)
        draft.update(.plot(.init(position: .init(latitudeDegrees: 32.5, longitudeDegrees: 35))), route: route)
        #expect(draft.finishCandidates(on: route).isEmpty)
        draft.update(.finishHere, route: route)
        #expect(draft.step == .drawing)
        #expect(draft.rejoin == nil)
    }

    @MainActor
    @Test func draftPausesAcrossReportedProgressAndRetainsPointsWhenDepartureIsOvertaken() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState(progressionPolicy: .manualNextLeg)
        try state.accept(plan)
        #expect(state.routeForAmendment == nil)
        let start = Date(timeIntervalSince1970: 100)
        try state.startLeg(at: start)
        let route = try #require(state.routeForAmendment)
        let departure = route.anchor(at: 0, fraction: 0.4)
        let rejoin = route.anchor(at: 1, fraction: 0.8)
        let planned = try #require(state.flight)
        let via = WGS84Coordinate(latitudeDegrees: 32.25, longitudeDegrees: 35)

        state.updateRouteAmendment(.open)

        state.updateRouteAmendment(.togglePlotting)
        state.updateRouteAmendment(.chooseAnchor(departure))
        state.updateRouteAmendment(.plot(.init(position: via)))
        state.updateRouteAmendment(.chooseRejoin)
        state.updateRouteAmendment(.chooseAnchor(rejoin))
        #expect(state.routeAmendmentDraft?.rejoin == rejoin)
        #expect(!state.isAmendmentPlotting)
        state.updateRouteAmendment(.review)
        state.updateRouteAmendment(.pause)
        state.prepareForSectionDeparture()
        #expect(state.flight == planned)
        #expect(state.routeAmendmentDraft?.step == .review)
        #expect(state.routeAmendmentDraft?.isPaused == true)
        state.updateRouteAmendment(.resume)
        #expect(state.routeAmendmentDraft?.step == .review)
        state.updateRouteAmendment(.pause)

        try state.reachCurrentWaypoint(at: start.addingTimeInterval(60))
        let progressed = try #require(state.flight)
        #expect(progressed.legState == .ready)
        let remainingRoute = try #require(state.routeForAmendment)
        #expect(remainingRoute.firstAvailable == route.anchor(at: 0, fraction: 1))
        state.updateRouteAmendment(.resume)

        #expect(state.routeAmendmentDraft?.step == .staleDeparture)
        #expect(state.routeAmendmentDraft?.points.map(\.position) == [via])
        #expect(state.routeAmendmentDraft?.rejoin == rejoin)
        state.updateRouteAmendment(.chooseDeparture)
        state.updateRouteAmendment(.chooseAnchor(remainingRoute.firstAvailable))
        #expect(state.routeAmendmentDraft?.step == .drawing)
        #expect(state.flight == progressed)

        state.restore(flightPlan: plan, flight: progressed, sourceData: nil)
        #expect(state.routeAmendmentDraft == nil)
        state.updateRouteAmendment(.open)
        state.updateRouteAmendment(.togglePlotting)
        #expect(state.routeAmendmentDraft?.flightID == progressed.id)
        try state.accept(plan)
        #expect(state.routeAmendmentDraft == nil)
    }

    @MainActor
    @Test func draftRequiresForwardRejoinAndBypassesExactlyTheChosenInterval() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let route = try #require(state.routeForAmendment)
        let start = route.anchor(at: 0, fraction: 0.25)
        let end = route.anchor(at: 0, fraction: 0.75)
        let via = WGS84Coordinate(latitudeDegrees: 32.5, longitudeDegrees: 35)
        var draft = RouteAmendmentDraft(flightID: try #require(state.flight?.id))

        draft.update(.chooseAnchor(start), route: route)
        draft.update(.plot(.init(position: route.coordinate(at: start))), route: route)
        #expect(draft.points.isEmpty)
        #expect(draft.message != nil)
        draft.update(.plot(.init(position: via)), route: route)
        draft.update(.chooseRejoin, route: route)
        draft.update(.chooseAnchor(start), route: route)
        #expect(draft.step == .rejoin)
        #expect(draft.message != nil)
        draft.update(.chooseAnchor(end), route: route)
        #expect(draft.step == .review)
        #expect(draft.rejoin == end)
        let segments = draft.segments(on: route)
        #expect(segments.filter { $0.role == .bypassed } == [
            .init(from: route.coordinate(at: start), to: route.coordinate(at: end), role: .bypassed)
        ])
        #expect(segments.filter { $0.role == .proposed }.count == 2)

        let point = try #require(draft.points.first)
        let newPosition = WGS84Coordinate(latitudeDegrees: 32.55, longitudeDegrees: 35.1)
        draft.update(.movePoint(point.id), route: route)
        draft.update(.plot(.init(position: newPosition)), route: route)
        #expect(draft.points.first?.position == newPosition)
        draft.update(.removePoint(point.id), route: route)
        #expect(draft.points.isEmpty)
        draft.update(.undo, route: route)
        #expect(draft.points.first?.position == newPosition)
        #expect(draft.selectedPointID == point.id)

        draft.update(.chooseDeparture, route: route)
        let movedStart = route.anchor(at: 0, fraction: 0.35)
        draft.update(.chooseAnchor(movedStart), route: route)
        #expect(draft.departure == movedStart)
        #expect(draft.rejoin == end)
        #expect(draft.points.first?.id == point.id)

        draft.update(.chooseRejoin, route: route)
        let downstream = route.anchor(at: 1, fraction: 0.5)
        draft.update(.chooseAnchor(downstream), route: route)
        draft.update(.confirmRejoin, route: route)
        #expect(draft.segments(on: route).filter { $0.role == .bypassed }.count == 2)
    }

    @MainActor
    @Test func draftCanonicalizesAdjacentWaypointsAndOffersCrossingOccurrences() throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        let route = try #require(state.routeForAmendment)
        #expect(route.anchor(at: 0, fraction: 1) == route.anchor(at: 1, fraction: 0))
        let first = route.anchor(at: 0, fraction: 0.5)
        let second = route.anchor(at: 1, fraction: 0.5)
        var draft = RouteAmendmentDraft(flightID: try #require(state.flight?.id))
        let coordinate = route.coordinate(at: first)

        draft.update(.plot(.init(position: coordinate, anchors: [second, first, first])), route: route)
        #expect(draft.step == .crossing([first, second], .departure))
        draft.update(.chooseAnchor(second), route: route)
        #expect(draft.departure == second)
        draft.update(.chooseRejoin, route: route)
        draft.update(.plot(.init(position: coordinate, anchors: [second, first])), route: route)
        #expect(draft.step == .rejoin)
        #expect(draft.rejoin == nil)
    }

    @Test func previousDrawerCollapseDoesNotAcknowledgeChecklist() throws {
        let flightPlan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))

        state.collapseLegStartChecklist()

        #expect(state.activeLegStartChecklist?.presentationState == .collapsed)
        #expect(state.activeLegStartChecklist?.reviewState == .pending)
        #expect(state.activeLegStartChecklist?.phaseState == .available)
    }

    @Test func automaticProgressionCreatesFreshPendingChecklistForNewLeg() throws {
        let flightPlan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        state.noteLegStartChecklist()

        try state.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 140))

        let checklist = try #require(state.activeLegStartChecklist)
        #expect(checklist.legID == flightPlan.legs[1].id)
        #expect(checklist.reviewState == .pending)
        #expect(checklist.presentationState == .expanded)
        #expect(state.legStartChecklists[flightPlan.legs[0].id]?.reviewState == .noted)
        #expect(state.legStartChecklists[flightPlan.legs[0].id]?.phaseState == .hiddenForPhase)
        #expect(state.flight?.legStartedAt == Date(timeIntervalSince1970: 140))
    }

    @Test func manualProgressionWaitsUntilStartBeforeCreatingChecklist() throws {
        let flightPlan = try twoLegFlight()
        var state = CockpitFeatureState(progressionPolicy: .manualNextLeg)
        try state.accept(flightPlan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))
        state.noteLegStartChecklist()

        try state.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 140))
        #expect(state.flight?.legState == .ready)
        #expect(state.activeLegStartChecklist == nil)
        #expect(state.legStartChecklists[flightPlan.legs[1].id] == nil)

        try state.startLeg(at: Date(timeIntervalSince1970: 150))
        #expect(state.activeLegStartChecklist?.legID == flightPlan.legs[1].id)
        #expect(state.activeLegStartChecklist?.reviewState == .pending)
        #expect(state.flight?.legStartedAt == Date(timeIntervalSince1970: 150))
    }

    @Test func checklistCollapseReopenAndNotedAreScopedToActiveLeg() throws {
        let flightPlan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        try state.startLeg(at: Date(timeIntervalSince1970: 100))

        state.collapseLegStartChecklist()
        #expect(state.activeLegStartChecklist?.reviewState == .pending)
        #expect(state.activeLegStartChecklist?.presentationState == .collapsed)
        state.reopenLegStartChecklist()
        #expect(state.activeLegStartChecklist?.presentationState == .expanded)
        state.noteLegStartChecklist()
        #expect(state.activeLegStartChecklist?.reviewState == .noted)
        #expect(state.activeLegStartChecklist?.presentationState == .collapsed)
        state.reopenLegStartChecklist()
        #expect(state.activeLegStartChecklist?.reviewState == .noted)
        #expect(state.activeLegStartChecklist?.presentationState == .expanded)
    }

    @Test func checklistInteractionsDoNotChangeTimerOrResolvedNavigationValues() throws {
        let flightPlan = try twoLegFlight()
        let originalFlight = flightPlan
        let start = Date(timeIntervalSince1970: 200)
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        try state.startLeg(at: start)

        state.collapseLegStartChecklist()
        state.reopenLegStartChecklist()
        state.noteLegStartChecklist()

        #expect(state.flight?.legStartedAt == start)
        #expect(state.flight?.elapsedTime(at: start.addingTimeInterval(42)) == 42)
        #expect(state.flightPlan == originalFlight)
    }

    @Test func checklistUsesOnlySavedDirectionAltitudeAndContractSupportedIAS() throws {
        let flightPlan = try twoLegFlight()
        var noWindSession = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try noWindSession.startLeg(at: Date(timeIntervalSince1970: 100))

        let noWind = try #require(
            try CockpitPresentationAdapter().makeLegStartChecklist(
                flightPlan: flightPlan,
                flight: noWindSession
            )
        )
        #expect(noWind.direction == .course(355))
        #expect(noWind.plannedAltitudeFeetMsl == 2000)
        #expect(noWind.plannedIndicatedAirspeedKnots == nil)
        #expect(noWind.template == .tzeKivun)

        let english = try #require(
            try CockpitPresentationAdapter().makeLegStartChecklist(
                flightPlan: flightPlan,
                flight: noWindSession,
                template: .establishHeading
            )
        )
        #expect(english.template == .establishHeading)
        #expect(english.direction == .course(355))
        #expect(english.plannedAltitudeFeetMsl == 2000)
        #expect(english.plannedIndicatedAirspeedKnots == nil)

        var windSession = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        try windSession.startLeg(at: Date(timeIntervalSince1970: 100))
        let wind = try #require(
            try CockpitPresentationAdapter().makeLegStartChecklist(
                flightPlan: flightPlan,
                flight: windSession
            )
        )
        #expect(wind.direction == .heading(355))
    }

    @Test func cockpitFeatureStateLoadsWindPlanUsingNoWindAndPreservesLegWhileBrowsing() throws {
        let flightPlan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        #expect(state.selectedLegIndex == 0)
        #expect(state.mode == .noWind)
        #expect(state.flight?.executionMode == .noWind)

        state.selectNextLeg()
        #expect(state.selectedLegIndex == 1)
        #expect(state.mode == .noWind)
        try state.startLeg(at: Date(timeIntervalSince1970: 1_000))
        #expect(state.flight?.activeLegIndex == 1)
        #expect(state.flight?.executionMode == .noWind)

        let preserved = state
        state.cancelImport()
        #expect(state == preserved)
        do {
            try state.accept(FPLNavDecoder().decode(try representativeData()))
            Issue.record("V5 should not enter the executable Cockpit")
        } catch CockpitPlanError.legacyPlan(version: 5) {
            #expect(state == preserved)
        }
        do {
            try state.accept(try emptyV7Flight())
            Issue.record("Empty V7 should not enter the executable Cockpit")
        } catch CockpitPlanError.emptyPlan {
            #expect(state == preserved)
        }
    }

    @Test func fileLoaderOpensAStagedV7Fixture() throws {
        let bundle = Bundle(for: FixtureLocator.self)
        let nested = bundle.url(forResource: "editor-wind", withExtension: "fplnav", subdirectory: "Fixtures/FPLNav/V7/Editor")
        let url = try #require(nested ?? bundle.url(forResource: "editor-wind", withExtension: "fplnav"))
        let flightPlan = try FPLNavFileLoader().load(url)
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        #expect(state.flightPlan?.title == "Synthetic Editor V7 wind handoff")
    }

    @Test func cockpitAdapterPresentsTheSelectedResolvedLegAndOnlySumsSavedTime() throws {
        let flightPlan = try twoLegFlight()
        let presentation = try CockpitPresentationAdapter().makePresentation(
            flightPlan: flightPlan,
            legIndex: 1,
            mode: .wind
        )

        #expect(presentation.legPosition == "Leg 2 of 2")
        #expect(presentation.origin == "Synthetic waypoint 2")
        #expect(presentation.destination == "Third waypoint")
        #expect(presentation.magneticCourseDegrees == 355)
        #expect(presentation.magneticHeadingDegrees == 355)
        #expect(presentation.legDurationSeconds == 40)
        #expect(presentation.cumulativeDurationSeconds == 80)
        #expect(presentation.initialAltitudeFeetMsl == 2000)
        #expect(presentation.routeEvents.isEmpty)
    }

    @Test func mapPresentationUsesDomainRouteOrderAndSessionActiveLeg() throws {
        let flightPlan = try twoLegFlight()
        let originalFlight = flightPlan
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 1,
            executionMode: .wind
        )

        let presentation = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: flight
        )

        #expect(presentation.waypoints.map(\.name) == flightPlan.waypoints.map(\.name))
        #expect(presentation.legs.map(\.id) == flightPlan.legs.map(\.id))
        #expect(presentation.activeLegIndex == flight.activeLegIndex)
        #expect(presentation.activeLeg?.id == flightPlan.legs[1].id)
        #expect(presentation.nextLegPreview == nil)
        #expect(presentation.readyFocusTarget == presentation.activeLeg?.from)
        #expect(presentation.activeFocusTarget == presentation.activeLeg?.to)
        #expect(presentation.plannedDurationSeconds == 40)
        #expect(presentation.plannedDurationText == "00:40")
        #expect(presentation.minuteMarkers.isEmpty)
        #expect(flightPlan == originalFlight)

        try flight.startLeg(at: Date(timeIntervalSince1970: 1_000))
        let activePresentation = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: flight
        )
        #expect(activePresentation == presentation)
        #expect(flightPlan == originalFlight)
    }

    @Test func mapPresentationSelectsBeginningOfFollowingLeg() throws {
        let flightPlan = try twoLegFlight()
        let flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )

        let presentation = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: flight
        )

        #expect(presentation.activeLeg?.id == flightPlan.legs[0].id)
        #expect(presentation.nextLegPreview?.id == flightPlan.legs[1].id)
        #expect(presentation.nextLegPreview?.from == presentation.activeLeg?.to)
        #expect(presentation.readyFocusTarget?.latitude == flightPlan.legs[0].departure.position.latitudeDegrees)
        #expect(presentation.activeFocusTarget?.longitude == flightPlan.legs[0].arrival.position.longitudeDegrees)
    }

    @Test func destinationIdentificationDoesNotChangeMapPresentation() throws {
        let flightPlan = try twoLegFlight()
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        try flight.startLeg(at: Date(timeIntervalSince1970: 100))
        let before = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)

        try flight.identifyDestination(at: Date(timeIntervalSince1970: 120))
        let after = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)

        #expect(after == before)
    }

    @Test(arguments: [
        (AviationMapCoordinate(latitude: 0, longitude: 0), AviationMapCoordinate(latitude: 1, longitude: 0), 0.0),
        (AviationMapCoordinate(latitude: 0, longitude: 0), AviationMapCoordinate(latitude: 0, longitude: 1), 90.0),
        (AviationMapCoordinate(latitude: 0, longitude: 0), AviationMapCoordinate(latitude: -1, longitude: 0), 180.0),
        (AviationMapCoordinate(latitude: 0, longitude: 0), AviationMapCoordinate(latitude: 0, longitude: -1), 270.0)
    ])
    func mapBearingIsStable(
        from: AviationMapCoordinate,
        to: AviationMapCoordinate,
        expected: Double
    ) {
        #expect(abs(AviationMapGeometry.bearing(from: from, to: to) - expected) < 0.000_001)
    }

    @Test func selectedMapCalloutRepresentsOnlyOneOperationalTarget() {
        let legID = UUID()
        let pointID = UUID()
        let waypointID = UUID()
        let pointKey = IdentificationPointKey(legID: legID, identificationPointID: pointID)
        let targetKey = NavigationTimingTargetKey(
            legID: legID,
            kind: .destination,
            targetID: waypointID
        )

        var selection: SelectedMapCallout? = .identificationPoint(pointKey)
        #expect(selection == .identificationPoint(pointKey))

        selection = .timingTarget(targetKey)
        #expect(selection == .timingTarget(targetKey))
        #expect(selection != .identificationPoint(pointKey))

        selection = nil
        #expect(selection == nil)
    }

    @Test func mapMinuteMarkersUseEveryFullMinuteOfSavedPlannedDuration() {
        let from = AviationMapCoordinate(latitude: 32, longitude: 34)
        let to = AviationMapCoordinate(latitude: 33, longitude: 35)

        let markers = AviationMapSymbology.minuteMarkers(
            from: from,
            to: to,
            plannedDurationSeconds: 382
        )

        #expect(markers.map(\.minute) == [1, 2, 3, 4, 5, 6])
        #expect(markers.map(\.level) == [.odd, .even, .odd, .even, .odd, .even])
        for marker in markers {
            #expect(abs(marker.fraction - Double(marker.minute * 60) / 382) < 0.000_001)
        }
        #expect(markers.filter(\.showsLabel).map(\.minute) == [2, 4, 6])
    }

    @Test func mapVisualStyleMakesEvenMinuteTicksLonger() {
        let style = AviationMapVisualStyle.default

        #expect(style.minuteTickLengthFraction(for: .even) > style.minuteTickLengthFraction(for: .odd))
        #expect(style.evenMinuteTickLengthFraction / style.oddMinuteTickLengthFraction >= 1.6)
        #expect(style.evenMinuteTickLengthFraction / style.oddMinuteTickLengthFraction <= 2)
    }

    @Test func mapVisualStyleUsesTranslucentSurfacesAndOpaqueDetails() {
        let style = AviationMapVisualStyle.default

        #expect(abs(style.destinationWaypointFillOpacity - 0.20) < 0.001)
        #expect(style.destinationWaypointStrokeOpacity == 1)
        #expect(abs(style.etaCalloutBackgroundOpacity - 0.72) < 0.001)
        #expect(abs(style.etaExpandedCalloutBackgroundOpacity - 0.90) < 0.001)
        #expect(style.etaCalloutBorderOpacity == 1)
        #expect(style.etaCalloutTextOpacity == 1)
        #expect(style.currentLegAccentColor != style.nextLegAccentColor)
        #expect(style.activeLegColor == style.currentLegAccentColor)
        #expect(style.activeLegColor == UIColor(red: 8 / 255, green: 99 / 255, blue: 235 / 255, alpha: 1))
        #expect(style.primaryActionColor == UIColor(red: 0, green: 107 / 255, blue: 199 / 255, alpha: 1))
        #expect(style.checklistHeadingColor == UIColor(red: 0, green: 97 / 255, blue: 191 / 255, alpha: 1))
        #expect(style.defaultEtaCalloutOffset.x <= -160)
        #expect(style.defaultVORDMECalloutOffset.x == -148)
        #expect(style.defaultVORDMECalloutOffset.y == 50)
        #expect(abs(style.identificationPointCollapsedCalloutBackgroundOpacity - 0.72) < 0.001)
        #expect(abs(style.identificationPointExpandedCalloutBackgroundOpacity - 0.90) < 0.001)
        #expect(style.identificationPointColor != style.currentLegAccentColor)
        #expect(style.identificationPointColor != style.identificationPointReachedColor)
        #expect(style.defaultIdentificationPointCalloutOffset.x > 0)
        #expect(style.defaultIdentificationPointCalloutOffset.y == 0)
        #expect(style.identificationPointEllipseFillOpacity == 1)
        #expect(style.identificationPointEllipseOutlineOpacity >= 0.9)
    }

    @Test func movingIdentificationLabelKeepsResolvedEllipseAnchorAndPlanUnchanged() throws {
        let flightPlan = try FPLNavDecoder().decode(try fixtureData("editor-wind", directory: "V7/Editor"))
        let originalFlight = flightPlan
        let flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let presentation = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let point = try #require(presentation.identificationPoints.first)
        let initial = AviationMapVisualStyle.default.defaultIdentificationPointCalloutOffset
        let moved = initial.translated(x: 85, y: 35)

        #expect(initial.x != 0)
        #expect(moved != initial)
        #expect(point.coordinate == presentation.identificationPoints.first?.coordinate)
        #expect(point.plannedElapsedSeconds == presentation.identificationPoints.first?.plannedElapsedSeconds)
        #expect(flightPlan == originalFlight)
    }

    @Test func committedETAPropagatesToMapPresentationWithoutMutatingFlight() throws {
        let flightPlan = try FPLNavDecoder().decode(try fixtureData("editor-wind", directory: "V7/Editor"))
        let originalFlight = flightPlan
        let destinationID = try #require(flightPlan.legs.first?.arrival.id)
        let legID = try #require(flightPlan.legs.first?.id)
        let targetKey = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: destinationID)
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        flight.initializePilotETA(targetKey: targetKey, plannedElapsedSeconds: 556)
        flight.adjustPilotETA(targetKey: targetKey, by: 25)

        let beforeCommit = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        #expect(beforeCommit.destinationTarget.committedETASeconds == nil)
        #expect(beforeCommit.destinationTarget.plannedElapsedSeconds == 556)

        flight.commitPilotETA(targetKey: targetKey)
        let afterCommit = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        #expect(afterCommit.destinationTarget.committedETASeconds == 580)
        #expect(afterCommit.destinationTarget.plannedElapsedSeconds == 556)
        #expect(flightPlan == originalFlight)
        #expect(flight.legTimings.isEmpty)
        #expect(flight.activeLegIndex == 0)
        #expect(flight.legState == .ready)
    }

    @Test func movingEtaCalloutOffsetDoesNotMoveDestinationOrPlannedNavigation() throws {
        let flightPlan = try twoLegFlight()
        let originalFlight = flightPlan
        let flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let presentation = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: flight
        )
        let destination = try #require(presentation.activeFocusTarget)
        let initial = AviationMapVisualStyle.default.defaultEtaCalloutOffset
        let moved = initial.translated(x: 42, y: -18)

        #expect(moved == AviationMapCalloutOffset(x: initial.x + 42, y: initial.y - 18))
        #expect(presentation.activeFocusTarget == destination)
        #expect(flightPlan == originalFlight)
    }

    @Test func mapMinuteMarkersOmitDurationsShorterThanOneMinute() {
        let point = AviationMapCoordinate(latitude: 32, longitude: 34)
        #expect(AviationMapSymbology.minuteMarkers(
            from: point,
            to: point,
            plannedDurationSeconds: 59
        ).isEmpty)
    }

    @Test func mapMinuteMarkersAtExactMinuteDoNotExtendBeyondArrival() {
        let from = AviationMapCoordinate(latitude: 0, longitude: 0)
        let to = AviationMapCoordinate(latitude: 1, longitude: 1)
        let markers = AviationMapSymbology.minuteMarkers(
            from: from,
            to: to,
            plannedDurationSeconds: 300
        )

        #expect(markers.map(\.minute) == [1, 2, 3, 4, 5])
        #expect(markers.last?.fraction == 1)
        #expect(markers.allSatisfy { $0.fraction <= 1 })
    }

    @Test func mapDestinationCalloutFormatsSavedDurationWithoutChangingIt() {
        let savedDuration = 382
        #expect(AviationMapSymbology.formatDuration(savedDuration) == "06:22")
        #expect(savedDuration == 382)
    }

    @Test func importedIdentificationPointOrderingAndResolvedLegETAArePreserved() throws {
        let flightPlan = try FPLNavDecoder().decode(try fixtureData("editor-wind", directory: "V7/Editor"))
        let pointID = try #require(flightPlan.identificationPoints.first?.id)
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        try flight.startLeg(at: Date(timeIntervalSince1970: 1_000))

        let presentation = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)

        #expect(presentation.identificationPoints.map(\.id.identificationPointID) == flightPlan.identificationPoints.map(\.id))
        #expect(presentation.identificationPoints.first?.id.identificationPointID == pointID)
        #expect(presentation.identificationPoints.first?.coordinate.latitude == 32.179463389700274)
        #expect(presentation.identificationPoints.first?.plannedElapsedSeconds == 222)
    }

    @Test func identificationPointReachRecordsOnceWithoutChangingLeg() throws {
        let pointA = UUID()
        let pointB = UUID()
        let legIDs = [UUID(), UUID()]
        let keyA = IdentificationPointKey(legID: legIDs[0], identificationPointID: pointA)
        let keyB = IdentificationPointKey(legID: legIDs[0], identificationPointID: pointB)
        let startedAt = Date(timeIntervalSince1970: 36_000)
        let reachedA = startedAt.addingTimeInterval(173)
        let reachedB = startedAt.addingTimeInterval(240)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: legIDs,
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try flight.startLeg(at: startedAt)

        try flight.reachIdentificationPoint(
            key: keyA,
            orderedActiveLegPointKeys: [keyA, keyB],
            at: reachedA
        )
        try flight.reachIdentificationPoint(
            key: keyB,
            orderedActiveLegPointKeys: [keyA, keyB],
            at: reachedB
        )

        #expect(flight.identificationPointTiming(for: keyA)?.reachedAt == reachedA)
        #expect(flight.actualLegElapsedDuration(atIdentificationPoint: keyA) == 173)
        #expect(flight.identificationPointTiming(for: keyB)?.reachedAt == reachedB)
        #expect(flight.identificationPointTimings.count == 2)
        #expect(flight.activeLegIndex == 0)
        #expect(flight.legState == .active)
        #expect(flight.legStartedAt == startedAt)
        #expect(flight.elapsedTime(at: startedAt.addingTimeInterval(300)) == 300)
        #expect(throws: Flight.TransitionError.identificationPointAlreadyReached(pointA)) {
            try flight.reachIdentificationPoint(
                key: keyA,
                orderedActiveLegPointKeys: [keyA, keyB],
                at: startedAt.addingTimeInterval(400)
            )
        }
        #expect(flight.identificationPointTiming(for: keyA)?.reachedAt == reachedA)
    }

    @Test func reportingLaterIdentificationPointPassesEarlierFuturePointsAtomically() throws {
        let legID = UUID()
        let keys = (0..<3).map { _ in
            IdentificationPointKey(legID: legID, identificationPointID: UUID())
        }
        let targetKey = NavigationTimingTargetKey(
            legID: legID,
            kind: .identificationPoint,
            targetID: keys[1].identificationPointID
        )
        let start = Date(timeIntervalSince1970: 50_000)
        let report = start.addingTimeInterval(208)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [legID],
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try flight.startLeg(at: start)
        flight.initializePilotETA(targetKey: targetKey, plannedElapsedSeconds: 200)
        flight.adjustPilotETA(targetKey: targetKey, by: 5)
        flight.commitPilotETA(targetKey: targetKey)
        flight.beginEditingPilotETA(targetKey: targetKey)
        flight.adjustPilotETA(targetKey: targetKey, by: 10)

        try flight.reachIdentificationPoint(
            key: keys[1],
            orderedActiveLegPointKeys: keys,
            at: report
        )

        #expect(flight.identificationPointState(for: keys[0]) == .passedWithoutReport)
        #expect(flight.identificationPointTiming(for: keys[0])?.reachedAt == nil)
        #expect(flight.actualLegElapsedDuration(atIdentificationPoint: keys[0]) == nil)
        #expect(flight.identificationPointState(for: keys[1]) == .reached(report))
        #expect(flight.actualLegElapsedDuration(atIdentificationPoint: keys[1]) == 208)
        #expect(flight.identificationPointState(for: keys[2]) == .future)
        let retainedETA = try #require(flight.pilotETAState(targetKey: targetKey))
        #expect(retainedETA.committedSeconds == 205)
        #expect(retainedETA.draftSeconds == 205)
        #expect(retainedETA.isEditing == false)

        flight.beginEditingPilotETA(targetKey: targetKey)
        flight.adjustPilotETA(targetKey: targetKey, by: 5)
        #expect(flight.pilotETAState(targetKey: targetKey) == retainedETA)
    }

    @Test(arguments: [
        Flight.ProgressionPolicy.automaticNextLeg,
        Flight.ProgressionPolicy.manualNextLeg
    ])
    func destinationReachPassesEveryRemainingIdentificationPointAtomically(
        progressionPolicy: Flight.ProgressionPolicy
    ) throws {
        let legIDs = [UUID(), UUID()]
        let keys = (0..<3).map { _ in
            IdentificationPointKey(legID: legIDs[0], identificationPointID: UUID())
        }
        let committedTarget = NavigationTimingTargetKey(
            legID: legIDs[0],
            kind: .identificationPoint,
            targetID: keys[1].identificationPointID
        )
        let transientTarget = NavigationTimingTargetKey(
            legID: legIDs[0],
            kind: .identificationPoint,
            targetID: keys[2].identificationPointID
        )
        let destinationTarget = NavigationTimingTargetKey(
            legID: legIDs[0],
            kind: .destination,
            targetID: UUID()
        )
        let start = Date(timeIntervalSince1970: 80_000)
        let firstReport = start.addingTimeInterval(100)
        let destinationReport = start.addingTimeInterval(300)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: legIDs,
            activeLegIndex: 0,
            executionMode: .noWind,
            progressionPolicy: progressionPolicy
        )
        try flight.startLeg(at: start)
        try flight.reachIdentificationPoint(
            key: keys[0],
            orderedActiveLegPointKeys: keys,
            at: firstReport
        )
        flight.initializePilotETA(targetKey: committedTarget, plannedElapsedSeconds: 200)
        flight.adjustPilotETA(targetKey: committedTarget, by: 5)
        flight.commitPilotETA(targetKey: committedTarget)
        flight.beginEditingPilotETA(targetKey: committedTarget)
        flight.adjustPilotETA(targetKey: committedTarget, by: 10)
        flight.initializePilotETA(targetKey: transientTarget, plannedElapsedSeconds: 250)
        flight.initializePilotETA(targetKey: destinationTarget, plannedElapsedSeconds: 300)

        try flight.reachCurrentWaypoint(
            orderedActiveLegPointKeys: keys,
            at: destinationReport
        )

        #expect(flight.identificationPointState(for: keys[0]) == .reached(firstReport))
        #expect(flight.identificationPointState(for: keys[1]) == .passedWithoutReport)
        #expect(flight.identificationPointState(for: keys[2]) == .passedWithoutReport)
        #expect(flight.actualLegElapsedDuration(atIdentificationPoint: keys[1]) == nil)
        #expect(flight.actualLegElapsedDuration(atIdentificationPoint: keys[2]) == nil)
        #expect(flight.pilotETAState(targetKey: committedTarget)?.committedSeconds == 205)
        #expect(flight.pilotETAState(targetKey: committedTarget)?.draftSeconds == 205)
        #expect(flight.pilotETAState(targetKey: committedTarget)?.isEditing == false)
        #expect(flight.pilotETAState(targetKey: transientTarget) == nil)
        #expect(flight.pilotETAState(targetKey: destinationTarget) == nil)
        #expect(flight.legTimings[0].reachedAt == destinationReport)
        #expect(flight.activeLegIndex == 1)
        switch progressionPolicy {
        case .automaticNextLeg:
            #expect(flight.legState == .active)
            #expect(flight.legStartedAt == destinationReport)
        case .manualNextLeg:
            #expect(flight.legState == .ready)
            #expect(flight.legStartedAt == nil)
        }
    }

    @Test func finalDestinationReachPassesRemainingPointsWithoutStartingSuccessor() throws {
        let legID = UUID()
        let keys = (0..<2).map { _ in
            IdentificationPointKey(legID: legID, identificationPointID: UUID())
        }
        let start = Date(timeIntervalSince1970: 90_000)
        let report = start.addingTimeInterval(240)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [legID],
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try flight.startLeg(at: start)

        try flight.reachCurrentWaypoint(
            orderedActiveLegPointKeys: keys,
            at: report
        )

        #expect(keys.allSatisfy { flight.identificationPointState(for: $0) == .passedWithoutReport })
        #expect(flight.identificationPointTimings.allSatisfy { $0.reachedAt == nil })
        #expect(flight.legState == .completed)
        #expect(flight.activeLegIndex == 0)
        #expect(flight.legTimings.count == 1)
        #expect(flight.legTimings[0].reachedAt == report)
    }

    @Test func invalidDestinationReachContextDoesNotMutateSession() throws {
        let legID = UUID()
        let start = Date(timeIntervalSince1970: 100_000)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [legID],
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try flight.startLeg(at: start)
        let before = flight
        let wrongLegPoint = IdentificationPointKey(
            legID: UUID(),
            identificationPointID: UUID()
        )

        #expect(throws: Flight.TransitionError.invalidIdentificationPointOrder) {
            try flight.reachCurrentWaypoint(
                orderedActiveLegPointKeys: [wrongLegPoint],
                at: start.addingTimeInterval(60)
            )
        }
        #expect(flight == before)
    }

    @Test func rejectedIdentificationPointReportsDoNotMutateState() throws {
        let legID = UUID()
        let key = IdentificationPointKey(legID: legID, identificationPointID: UUID())
        let wrongLegKey = IdentificationPointKey(legID: UUID(), identificationPointID: UUID())
        let start = Date(timeIntervalSince1970: 60_000)
        var flight = Flight(
            flightPlanID: UUID(),
            legIDs: [legID],
            activeLegIndex: 0,
            executionMode: .noWind
        )
        try flight.startLeg(at: start)

        let beforeWrongLeg = flight
        #expect(throws: Flight.TransitionError.identificationPointWrongLeg(wrongLegKey.identificationPointID)) {
            try flight.reachIdentificationPoint(
                key: wrongLegKey,
                orderedActiveLegPointKeys: [wrongLegKey],
                at: start.addingTimeInterval(10)
            )
        }
        #expect(flight == beforeWrongLeg)

        try flight.reachIdentificationPoint(
            key: key,
            orderedActiveLegPointKeys: [key],
            at: start.addingTimeInterval(20)
        )
        let beforeDuplicate = flight
        #expect(throws: Flight.TransitionError.identificationPointAlreadyReached(key.identificationPointID)) {
            try flight.reachIdentificationPoint(
                key: key,
                orderedActiveLegPointKeys: [key],
                at: start.addingTimeInterval(30)
            )
        }
        #expect(flight == beforeDuplicate)
    }

    @Test func featureAndMapPresentationProjectPassedReachedAndFutureOutcomes() throws {
        let flightPlan = try flightWithThreeIdentificationPoints()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        let start = Date(timeIntervalSince1970: 70_000)
        try state.startLeg(at: start)
        let before = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )
        #expect(before.identificationPoints.map(\.status) == [.future, .future, .future])

        try state.reachIdentificationPoint(
            key: before.identificationPoints[1].id,
            mapPresentation: before,
            at: start.addingTimeInterval(150)
        )

        let after = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )
        #expect(after.identificationPoints.map(\.status) == [
            .passedWithoutReport,
            .reached,
            .future
        ])
        #expect(after.identificationPoints[0].operationalState.canMarkReached == false)
        #expect(after.identificationPoints[0].operationalState.canEditETA == false)
        #expect(state.flight?.actualLegElapsedDuration(
            atIdentificationPoint: after.identificationPoints[0].id
        ) == nil)
        #expect(state.flight?.actualLegElapsedDuration(
            atIdentificationPoint: after.identificationPoints[1].id
        ) == 150)
    }

    @Test(arguments: UndoDuration.allCases)
    func configuredIdentificationPointOffer(duration: UndoDuration) throws {
        let plan = try flightWithThreeIdentificationPoints()
        var state = CockpitFeatureState()
        try state.accept(plan)
        let start = Date(timeIntervalSince1970: 100_000)
        try state.startLeg(at: start)
        var committed = try #require(state.flight)
        let map = try AviationMapPresentationFactory().makePresentation(flightPlan: plan, flight: committed)
        let point = try #require(map.identificationPoints.first)
        try committed.reachIdentificationPoint(key: point.id, orderedActiveLegPointKeys: map.identificationPoints.map(\.id),
            at: start.addingTimeInterval(10))
        let acknowledgement = start.addingTimeInterval(45)
        try state.installCommittedIdentificationPointReach(committed, originalEventID: UUID(), key: point.id,
            mapPresentation: map, cockpitRestoration: .empty, at: acknowledgement, duration: duration)
        #expect(state.flight == committed)
        #expect(state.pendingReachUndo?.window.duration == (duration == .none ? nil : duration))
        #expect((state.availableReachUndo(at: acknowledgement) != nil) == (duration != .none))
    }

    @Test(arguments: UndoDuration.allCases)
    func configuredReachOfferStartsAtAcknowledgement(duration: UndoDuration) throws {
        let plan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(plan)
        let start = Date(timeIntervalSince1970: 100_000)
        try state.startLeg(at: start)
        let prior = try #require(state.flight)
        var committed = prior
        try committed.reachCurrentWaypoint(orderedActiveLegPointKeys: [], at: start.addingTimeInterval(10))
        let acknowledgedAt = start.addingTimeInterval(45)
        state.installCommittedWaypointReach(committed, originalEventID: UUID(), cockpitRestoration: .empty,
            at: acknowledgedAt, duration: duration)
        #expect(state.flight == committed)
        if duration == .none {
            #expect(state.pendingReachUndo == nil)
        } else {
            let offer = try #require(state.availableReachUndo(at: acknowledgedAt))
            #expect(offer.window.duration == duration)
            #expect(offer.expiresAt == acknowledgedAt.addingTimeInterval(Double(duration.rawValue)))
            #expect(state.availableReachUndo(at: offer.expiresAt.addingTimeInterval(-0.001)) != nil)
            #expect(state.availableReachUndo(at: offer.expiresAt) == nil)
            #expect(state.undoMostRecentReach(at: acknowledgedAt.addingTimeInterval(1)) == .empty)
            #expect(state.flight == prior)
        }
    }

    @Test func identificationPointReachUndoRestoresCompleteAtomicSnapshot() throws {
        let flightPlan = try flightWithThreeIdentificationPoints()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        let start = Date(timeIntervalSince1970: 70_000)
        try state.startLeg(at: start)
        let map = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )
        let etaTarget = map.destinationTarget
        state.openPilotETAEditor(target: etaTarget)
        state.adjustPilotETA(targetKey: etaTarget.id, by: 15)
        state.openPilotHeadingEditor(baselineDegrees: 81)
        state.adjustPilotHeading(by: 4)
        state.commitPilotHeading()
        let expectedSession = try #require(state.flight)
        let restoration = CockpitRestoration(
            camera: AviationMapCameraState(
                center: .init(latitude: 32.1, longitude: 34.8),
                zoomLevel: 10.5,
                direction: 123,
                pitch: 37
            ),
            isCameraUserControlled: true,
            selectedCallout: .identificationPoint(map.identificationPoints[1].id),
            focusRequest: AviationMapFocusRequest(mode: .overview)
        )

        try state.reachIdentificationPoint(
            key: map.identificationPoints[1].id,
            mapPresentation: map,
            cockpitRestoration: restoration,
            at: start.addingTimeInterval(150), duration: .twentySeconds
        )
        #expect(state.flight?.identificationPointState(for: map.identificationPoints[0].id) == .passedWithoutReport)

        let restored = state.undoMostRecentReach(at: start.addingTimeInterval(169))
        #expect(restored == restoration)
        #expect(state.flight == expectedSession)
        #expect(state.flight?.identificationPointState(for: map.identificationPoints[0].id) == .future)
        #expect(state.flight?.identificationPointState(for: map.identificationPoints[1].id) == .future)
        #expect(state.pendingReachUndo == nil)
    }

    @Test func reachUndoUsesStrictWallClockDeadlineAndPassiveActionsPreserveIt() throws {
        let flightPlan = try flightWithThreeIdentificationPoints()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        let start = Date(timeIntervalSince1970: 80_000)
        try state.startLeg(at: start)
        let map = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )
        try state.reachIdentificationPoint(
            key: map.identificationPoints[0].id,
            mapPresentation: map,
            at: start.addingTimeInterval(10), duration: .twentySeconds
        )
        let pending = try #require(state.pendingReachUndo)

        state.toggleDriftLines()
        state.collapseLegStartChecklist()
        #expect(state.pendingReachUndo == pending)
        #expect(state.availableReachUndo(at: start.addingTimeInterval(29.999)) != nil)
        #expect(state.availableReachUndo(at: start.addingTimeInterval(30)) == nil)
        #expect(state.undoMostRecentReach(at: start.addingTimeInterval(30)) == nil)
    }

    @Test func reachUndoExpiresAcrossProcessTermination() throws {
        let flightPlan = try flightWithThreeIdentificationPoints()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        try state.startLeg(at: Date(timeIntervalSince1970: 85_000))
        let map = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )
        try state.reachIdentificationPoint(
            key: map.identificationPoints[0].id,
            mapPresentation: map,
            at: Date(timeIntervalSince1970: 85_010)
        )
        #expect(state.pendingReachUndo != nil)

        let relaunchedState = CockpitFeatureState()
        #expect(relaunchedState.pendingReachUndo == nil)
    }

    @Test func rejectedReachPreservesUndoWhileSuccessfulFlightStateCommitInvalidatesIt() throws {
        let flightPlan = try flightWithThreeIdentificationPoints()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        let start = Date(timeIntervalSince1970: 90_000)
        try state.startLeg(at: start)
        let map = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )
        let point = map.identificationPoints[0]
        try state.reachIdentificationPoint(key: point.id, mapPresentation: map, at: start.addingTimeInterval(10))
        let beforeRejected = state

        #expect(throws: Flight.TransitionError.identificationPointAlreadyReached(point.id.identificationPointID)) {
            try state.reachIdentificationPoint(key: point.id, mapPresentation: map, at: start.addingTimeInterval(11))
        }
        #expect(state == beforeRejected)

        let target = map.destinationTarget
        state.openPilotETAEditor(target: target)
        state.adjustPilotETA(targetKey: target.id, by: 15)
        state.commitPilotETA(targetKey: target.id)
        #expect(state.pendingReachUndo == nil)
    }

    @Test(arguments: [
        Flight.ProgressionPolicy.automaticNextLeg,
        Flight.ProgressionPolicy.manualNextLeg
    ])
    func arrivalReachUndoRestoresAtomicSnapshotAcrossProgressionPolicies(
        progressionPolicy: Flight.ProgressionPolicy
    ) throws {
        let flightPlan = try twoLegFlight()
        var state = CockpitFeatureState(progressionPolicy: progressionPolicy)
        try state.accept(flightPlan)
        let start = Date(timeIntervalSince1970: 100_000)
        let arrival = start.addingTimeInterval(300)
        try state.startLeg(at: start)
        state.noteLegStartChecklist()

        let map = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )
        state.openPilotETAEditor(target: map.destinationTarget)
        state.adjustPilotETA(targetKey: map.destinationTarget.id, by: 15)
        state.commitPilotETA(targetKey: map.destinationTarget.id)
        state.openPilotHeadingEditor(baselineDegrees: 81)
        state.adjustPilotHeading(by: 6)
        state.commitPilotHeading()

        let expectedSession = try #require(state.flight)
        let expectedChecklists = state.legStartChecklists
        let restoration = CockpitRestoration(
            camera: AviationMapCameraState(
                center: .init(latitude: 32.31, longitude: 34.87),
                zoomLevel: 11.25,
                direction: 147,
                pitch: 28
            ),
            isCameraUserControlled: true,
            selectedCallout: .timingTarget(map.destinationTarget.id),
            focusRequest: AviationMapFocusRequest(mode: .waypoint)
        )

        try state.reachCurrentWaypoint(cockpitRestoration: restoration, at: arrival, duration: .twentySeconds)

        let progressed = try #require(state.flight)
        #expect(state.pendingReachUndo?.kind.label == "Leg 1 arrival reached")
        #expect(progressed.activeLegIndex == 1)
        #expect(state.selectedLegIndex == 1)
        switch progressionPolicy {
        case .automaticNextLeg:
            #expect(progressed.legState == .active)
            #expect(progressed.legStartedAt == arrival)
            #expect(state.activeLegStartChecklist != nil)
        case .manualNextLeg:
            #expect(progressed.legState == .ready)
            #expect(progressed.legStartedAt == nil)
            #expect(state.activeLegStartChecklist == nil)
        }

        let restored = state.undoMostRecentReach(at: arrival.addingTimeInterval(19))

        #expect(restored == restoration)
        #expect(state.flight == expectedSession)
        #expect(state.legStartChecklists == expectedChecklists)
        #expect(state.selectedLegIndex == 0)
        #expect(state.flight?.legState == .active)
        #expect(state.flight?.legStartedAt == start)
        #expect(state.flight?.elapsedTime(at: arrival.addingTimeInterval(19)) == 319)
        #expect(state.pendingReachUndo == nil)
    }

    @Test func finalNavigationCompletionUndoRestoresActiveFinalLeg() throws {
        let flightPlan = try twoLegFlight()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        let firstStart = Date(timeIntervalSince1970: 110_000)
        let finalStart = firstStart.addingTimeInterval(200)
        try state.startLeg(at: firstStart)
        try state.reachCurrentWaypoint(at: finalStart)
        state.commitPilotHeading()
        let finalMap = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )
        state.openPilotETAEditor(target: finalMap.destinationTarget)
        state.adjustPilotETA(targetKey: finalMap.destinationTarget.id, by: 10)
        let expectedSession = try #require(state.flight)
        let expectedChecklists = state.legStartChecklists
        let restoration = CockpitRestoration(
            camera: AviationMapCameraState(
                center: .init(latitude: 32.4, longitude: 34.9),
                zoomLevel: 10,
                direction: 93,
                pitch: 0
            ),
            isCameraUserControlled: true,
            selectedCallout: .timingTarget(finalMap.destinationTarget.id),
            focusRequest: AviationMapFocusRequest(mode: .waypoint)
        )
        let finalArrival = finalStart.addingTimeInterval(240)

        try state.reachCurrentWaypoint(cockpitRestoration: restoration, at: finalArrival, duration: .twentySeconds)
        #expect(state.pendingReachUndo?.kind.label == "Final arrival reached")
        #expect(state.flight?.legState == .completed)
        #expect(state.flight?.activeLegIndex == 1)

        #expect(state.undoMostRecentReach(at: finalArrival.addingTimeInterval(10)) == restoration)
        #expect(state.flight == expectedSession)
        #expect(state.legStartChecklists == expectedChecklists)
        #expect(state.selectedLegIndex == 1)
        #expect(state.flight?.legState == .active)
        #expect(state.flight?.legStartedAt == finalStart)
    }

    @Test func arrivalUndoExpiresAcrossBackgroundTimeAndLaterSuccessorActivityInvalidatesIt() throws {
        let flightPlan = try twoLegFlight()
        let start = Date(timeIntervalSince1970: 120_000)
        let arrival = start.addingTimeInterval(300)

        var automatic = CockpitFeatureState()
        try automatic.accept(flightPlan)
        try automatic.startLeg(at: start)
        try automatic.reachCurrentWaypoint(at: arrival, duration: .twentySeconds)
        #expect(automatic.availableReachUndo(at: arrival.addingTimeInterval(19.999)) != nil)
        #expect(automatic.availableReachUndo(at: arrival.addingTimeInterval(20)) == nil)
        #expect(automatic.undoMostRecentReach(at: arrival.addingTimeInterval(45)) == nil)

        var manual = CockpitFeatureState(progressionPolicy: .manualNextLeg)
        try manual.accept(flightPlan)
        try manual.startLeg(at: start)
        try manual.reachCurrentWaypoint(at: arrival)
        #expect(manual.pendingReachUndo != nil)
        try manual.startLeg(at: arrival.addingTimeInterval(5))
        #expect(manual.pendingReachUndo == nil)
        #expect(manual.undoMostRecentReach(at: arrival.addingTimeInterval(6)) == nil)
    }

    @Test func driftReferenceGeometryUsesConfiguredAngleAndResolvedEndpoints() throws {
        let from = AviationMapCoordinate(latitude: 32.0, longitude: 34.0)
        let to = AviationMapCoordinate(latitude: 32.1, longitude: 34.2)
        let shallow = AviationMapGeometry.driftReferenceArms(from: from, to: to, angleDegrees: 5)
        let configured = AviationMapGeometry.driftReferenceArms(from: from, to: to, angleDegrees: 10)

        #expect(configured.count == 2)
        #expect(configured[0].from == from)
        #expect(configured[1].from == to)
        #expect(configured[0].to != configured[1].to)
        #expect(configured[0].to != shallow[0].to)

        let midpoint = AviationMapCoordinate(
            latitude: (from.latitude + to.latitude) / 2,
            longitude: (from.longitude + to.longitude) / 2
        )
        let trackEast = to.longitude - from.longitude
        let trackNorth = to.latitude - from.latitude
        let departureSide = trackEast * (configured[0].to.latitude - midpoint.latitude)
            - trackNorth * (configured[0].to.longitude - midpoint.longitude)
        let arrivalSide = trackEast * (configured[1].to.latitude - midpoint.latitude)
            - trackNorth * (configured[1].to.longitude - midpoint.longitude)
        #expect(departureSide * arrivalSide < 0)

        let flightPlan = try twoLegFlight(withIdentificationPointsOnBothLegs: false)
        let flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .noWind
        )
        let presentation = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: flight
        )
        let activeLeg = try #require(presentation.activeLeg)
        let expected = AviationMapGeometry.driftReferenceArms(
            from: activeLeg.from,
            to: activeLeg.to,
            angleDegrees: flightPlan.parameters.driftAngle.value
        )
        #expect(presentation.driftReferenceArms == expected)
    }

    @Test func driftVisibilityIsCurrentFlightPresentationState() throws {
        let flightPlan = try twoLegFlight(withIdentificationPointsOnBothLegs: false)
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        #expect(state.areDriftLinesVisible)

        state.toggleDriftLines()
        #expect(!state.areDriftLinesVisible)
        try state.startLeg(at: Date(timeIntervalSince1970: 1_000))
        try state.reachCurrentWaypoint(at: Date(timeIntervalSince1970: 1_100))
        #expect(!state.areDriftLinesVisible)

        try state.accept(flightPlan)
        #expect(state.areDriftLinesVisible)
    }

    @Test func timingAndReachChangesDoNotAlterActiveLegDriftGeometry() throws {
        let flightPlan = try flightWithThreeIdentificationPoints()
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        let start = Date(timeIntervalSince1970: 2_000)
        try state.startLeg(at: start)
        let initial = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )
        let target = initial.currentETATarget
        state.openPilotETAEditor(target: target)
        state.adjustPilotETA(targetKey: target.id, by: 15)
        state.commitPilotETA(targetKey: target.id)
        try state.reachIdentificationPoint(
            key: initial.identificationPoints[0].id,
            mapPresentation: initial,
            at: start.addingTimeInterval(60)
        )
        let changed = try AviationMapPresentationFactory().makePresentation(
            flightPlan: flightPlan,
            flight: try #require(state.flight)
        )

        #expect(changed.driftReferenceArms == initial.driftReferenceArms)
    }

    @Test func identificationPointTimingDeltaAndTargetProgressionAreDeterministic() throws {
        let pointA = UUID()
        let pointB = UUID()
        let destination = UUID()
        let legID = UUID()
        let pointAKey = IdentificationPointKey(legID: legID, identificationPointID: pointA)
        let pointBKey = IdentificationPointKey(legID: legID, identificationPointID: pointB)
        let destinationKey = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: destination)
        let points = [
            AviationMapIdentificationPoint(id: pointAKey, name: "A", coordinate: .init(latitude: 1, longitude: 1), plannedElapsedSeconds: 160, isReached: true, committedETASeconds: nil),
            AviationMapIdentificationPoint(id: pointBKey, name: "B", coordinate: .init(latitude: 2, longitude: 2), plannedElapsedSeconds: 256, isReached: false, committedETASeconds: nil)
        ]
        let presentation = AviationMapPresentation(
            waypoints: [], legs: [], activeLegIndex: 0, nextLegPreview: nil,
            endpointReferences: [], plannedDurationSeconds: 338, minuteMarkers: [],
            identificationPoints: points,
            destinationTarget: .init(id: destinationKey, name: "Destination", plannedElapsedSeconds: 338, committedETASeconds: nil),
            driftReferenceArms: []
        )

        #expect(presentation.nextETATarget(after: pointAKey)?.id.targetID == pointB)
        let completedPoints = points.map {
            AviationMapIdentificationPoint(id: $0.id, name: $0.name, coordinate: $0.coordinate, plannedElapsedSeconds: $0.plannedElapsedSeconds, isReached: true, committedETASeconds: nil)
        }
        let completedPresentation = AviationMapPresentation(
            waypoints: [], legs: [], activeLegIndex: 0, nextLegPreview: nil,
            endpointReferences: [], plannedDurationSeconds: 338, minuteMarkers: [],
            identificationPoints: completedPoints,
            destinationTarget: presentation.destinationTarget,
            driftReferenceArms: []
        )
        #expect(completedPresentation.nextETATarget(after: pointAKey)?.id == destinationKey)
        #expect(completedPresentation.nextETATarget(after: pointBKey)?.id == destinationKey)

        let actual = 173
        #expect(actual - points[0].plannedElapsedSeconds == 13)
    }

    @Test("Lower-console arrival ETA uses the committed destination revision")
    func lowerConsoleArrivalETAUsesDestinationRevision() {
        let legID = UUID()
        let destinationKey = NavigationTimingTargetKey(
            legID: legID,
            kind: .destination,
            targetID: UUID()
        )
        let pointKey = IdentificationPointKey(legID: legID, identificationPointID: UUID())
        let presentation = AviationMapPresentation(
            waypoints: [],
            legs: [],
            activeLegIndex: 0,
            nextLegPreview: nil,
            endpointReferences: [],
            plannedDurationSeconds: 600,
            minuteMarkers: [],
            identificationPoints: [
                AviationMapIdentificationPoint(
                    id: pointKey,
                    name: "IP 1",
                    coordinate: .init(latitude: 1, longitude: 1),
                    plannedElapsedSeconds: 300,
                    isReached: false,
                    committedETASeconds: 320
                )
            ],
            destinationTarget: .init(
                id: destinationKey,
                name: "Arrival",
                plannedElapsedSeconds: 600,
                committedETASeconds: 645
            ),
            driftReferenceArms: []
        )

        #expect(presentation.operationalDestinationETASeconds == 645)
        #expect(presentation.isDestinationETARevised)
    }

    @Test func pilotETARoundsAndAdjustsWithoutMutatingPlan() {
        let legID = UUID()
        let targetID = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: UUID())
        let plan = 338
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )

        flight.initializePilotETA(targetKey: targetID, plannedElapsedSeconds: plan)
        #expect(flight.pilotETAState(targetKey: targetID)?.draftSeconds == 340)
        #expect(flight.committedPilotETA(targetKey: targetID) == nil)
        flight.adjustPilotETA(targetKey: targetID, by: 5)
        #expect(flight.pilotETAState(targetKey: targetID)?.draftSeconds == 345)
        #expect(flight.committedPilotETA(targetKey: targetID) == nil)
        flight.commitPilotETA(targetKey: targetID)
        #expect(flight.committedPilotETA(targetKey: targetID) == 345)
        #expect(flight.pilotETAState(targetKey: targetID)?.isEditing == false)
        _ = flight.showPilotETACheck(
            targetKey: targetID,
            observationKey: .init(legID: legID, identificationPointID: UUID()),
            plannedObservationElapsed: 100,
            actualObservationElapsed: 101,
            plannedTargetElapsed: 338
        )
        #expect(flight.pilotETAState(targetKey: targetID)?.isCheckResultVisible == true)
        flight.beginEditingPilotETA(targetKey: targetID)
        #expect(flight.pilotETAState(targetKey: targetID)?.draftSeconds == 345)
        #expect(flight.pilotETAState(targetKey: targetID)?.isCheckResultVisible == false)
        flight.adjustPilotETA(targetKey: targetID, by: 5)
        #expect(flight.committedPilotETA(targetKey: targetID) == 345)
        #expect(flight.pilotETAState(targetKey: targetID)?.draftSeconds == 350)
        flight.commitPilotETA(targetKey: targetID)
        #expect(flight.committedPilotETA(targetKey: targetID) == 350)

        var earlierSession = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )
        earlierSession.initializePilotETA(targetKey: targetID, plannedElapsedSeconds: plan)
        earlierSession.adjustPilotETA(targetKey: targetID, by: -5)
        #expect(earlierSession.pilotETAState(targetKey: targetID)?.draftSeconds == 335)
        #expect(earlierSession.committedPilotETA(targetKey: targetID) == nil)
        #expect(plan == 338)
    }

    @Test func pilotETAMinimumUsesExactAndRoundedRunningTimerFloors() {
        #expect(Flight.pilotETAMinimumSeconds(currentElapsedSeconds: 170) == 170)
        #expect(Flight.pilotETAMinimumSeconds(currentElapsedSeconds: 172) == 175)
    }

    @Test func pilotETADecrementStopsAtCurrentRunningTimerFloor() {
        let legID = UUID()
        let target = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: UUID())
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )

        flight.initializePilotETA(
            targetKey: target,
            plannedElapsedSeconds: 200,
            currentElapsedSeconds: 172
        )
        for _ in 0..<20 {
            flight.adjustPilotETA(targetKey: target, by: -5, currentElapsedSeconds: 172)
        }

        #expect(flight.pilotETAState(targetKey: target)?.draftSeconds == 175)
    }

    @Test func stalePilotETADraftReturnsTypedErrorAndRemainsOpenWithoutCommit() {
        let legID = UUID()
        let target = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: UUID())
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )
        flight.initializePilotETA(
            targetKey: target,
            plannedElapsedSeconds: 175,
            currentElapsedSeconds: 170
        )

        let error = flight.commitPilotETA(targetKey: target, currentElapsedSeconds: 176)

        #expect(error == .staleDraft(minimumSeconds: 180))
        #expect(flight.pilotETAState(targetKey: target)?.isEditing == true)
        #expect(flight.pilotETAState(targetKey: target)?.validationError == error)
        #expect(flight.pilotETACommitHistory(targetKey: target).isEmpty)
    }

    @Test func repeatedPilotETACommitsRetainOrderedHistoryAndCancelPreservesIt() {
        let legID = UUID()
        let target = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: UUID())
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )
        flight.initializePilotETA(targetKey: target, plannedElapsedSeconds: 200)
        flight.commitPilotETA(targetKey: target)
        flight.beginEditingPilotETA(targetKey: target)
        flight.adjustPilotETA(targetKey: target, by: 5)
        flight.commitPilotETA(targetKey: target)
        flight.beginEditingPilotETA(targetKey: target)
        flight.adjustPilotETA(targetKey: target, by: 5)
        flight.cancelPilotETAEditing(targetKey: target)

        #expect(flight.pilotETACommitHistory(targetKey: target).map(\.seconds) == [200, 205])
        #expect(flight.committedPilotETA(targetKey: target) == 205)
        #expect(flight.pilotETAState(targetKey: target)?.draftSeconds == 205)
        #expect(flight.pilotETAState(targetKey: target)?.isEditing == false)
    }

    @Test func destinationAndIdentificationTargetsUseTheSameCanonicalETAStateMachine() throws {
        let legID = UUID()
        let observation = IdentificationPointKey(legID: legID, identificationPointID: UUID())
        let destination = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: UUID())
        let identification = NavigationTimingTargetKey(
            legID: legID,
            kind: .identificationPoint,
            targetID: UUID()
        )
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )

        flight.initializePilotETA(targetKey: destination, plannedElapsedSeconds: 256)
        flight.initializePilotETA(targetKey: identification, plannedElapsedSeconds: 190)
        flight.adjustPilotETA(targetKey: destination, by: 5)
        flight.commitPilotETA(targetKey: destination)

        #expect(flight.pilotETAState(targetKey: destination)?.draftSeconds == 260)
        #expect(flight.pilotETAState(targetKey: destination)?.committedSeconds == 260)
        #expect(flight.pilotETAState(targetKey: destination)?.checkDisclosures.isEmpty == true)
        #expect(flight.pilotETAState(targetKey: identification)?.draftSeconds == 190)
        #expect(flight.pilotETAState(targetKey: identification)?.committedSeconds == nil)
        _ = flight.showPilotETACheck(
            targetKey: destination,
            observationKey: observation,
            plannedObservationElapsed: 100,
            actualObservationElapsed: 101,
            plannedTargetElapsed: 256
        )
        #expect(flight.pilotETAState(targetKey: destination)?.isCheckResultVisible == true)
        flight.beginEditingPilotETA(targetKey: destination)
        #expect(flight.pilotETAState(targetKey: destination)?.isCheckResultVisible == false)
        #expect(flight.pilotETAState(targetKey: destination)?.draftSeconds == 260)
    }

    @Test func unreachedIdentificationPointWithoutAmendmentKeepsReachPrimaryAndETASecondary() {
        let point = AviationMapIdentificationPoint(
            id: .init(legID: UUID(), identificationPointID: UUID()),
            name: "Identification Point 1",
            coordinate: .init(latitude: 0, longitude: 0),
            plannedElapsedSeconds: 94,
            isReached: false,
            committedETASeconds: nil
        )

        #expect(point.operationalState.isReached == false)
        #expect(point.operationalState.canMarkReached)
        #expect(point.operationalState.canEditETA)
        #expect(point.operationalState.operationalETASeconds == 94)
    }

    @Test func unreachedIdentificationPointWithRevisedETAKeepsReachPrimary() {
        let point = AviationMapIdentificationPoint(
            id: .init(legID: UUID(), identificationPointID: UUID()),
            name: "Identification Point 1",
            coordinate: .init(latitude: 0, longitude: 0),
            plannedElapsedSeconds: 94,
            isReached: false,
            committedETASeconds: 95
        )

        #expect(point.operationalState.isReached == false)
        #expect(point.operationalState.canMarkReached)
        #expect(point.operationalState.canEditETA)
        #expect(point.operationalState.operationalETASeconds == 95)
        #expect(point.operationalState.plannedElapsedSeconds == 94)
    }

    @Test func settingIdentificationPointETADoesNotReachOrProgressTheLeg() throws {
        let legID = UUID()
        let pointID = UUID()
        let targetKey = NavigationTimingTargetKey(
            legID: legID,
            kind: .identificationPoint,
            targetID: pointID
        )
        let startedAt = Date(timeIntervalSince1970: 12_000)
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID, UUID()], activeLegIndex: 0, executionMode: .noWind
        )
        try flight.startLeg(at: startedAt)

        flight.initializePilotETA(targetKey: targetKey, plannedElapsedSeconds: 94)
        flight.adjustPilotETA(targetKey: targetKey, by: 5)
        flight.commitPilotETA(targetKey: targetKey)

        #expect(flight.committedPilotETA(targetKey: targetKey) == 100)
        #expect(flight.identificationPointTiming(for: .init(legID: legID, identificationPointID: pointID)) == nil)
        #expect(flight.legStartedAt == startedAt)
        #expect(flight.activeLegIndex == 0)
        #expect(flight.legState == .active)
    }

    @Test func reachingIdentificationPointAfterETARevisionRecordsReachAndPreservesRevision() throws {
        let flightPlan = try twoLegFlight(withIdentificationPointsOnBothLegs: true)
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let startedAt = Date(timeIntervalSince1970: 13_000)
        let reachedAt = startedAt.addingTimeInterval(17)
        try flight.startLeg(at: startedAt)
        let before = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let point = try #require(before.identificationPoints.first)
        let targetKey = NavigationTimingTargetKey(
            legID: point.id.legID,
            kind: .identificationPoint,
            targetID: point.id.identificationPointID
        )
        flight.initializePilotETA(targetKey: targetKey, plannedElapsedSeconds: point.plannedElapsedSeconds)
        flight.adjustPilotETA(targetKey: targetKey, by: 5)
        flight.commitPilotETA(targetKey: targetKey)
        let revised = try #require(flight.committedPilotETA(targetKey: targetKey))

        try flight.reachIdentificationPoint(
            key: point.id,
            orderedActiveLegPointKeys: before.identificationPoints.map(\.id),
            at: reachedAt
        )

        #expect(flight.identificationPointTiming(for: point.id)?.reachedAt == reachedAt)
        #expect(flight.committedPilotETA(targetKey: targetKey) == revised)
        let after = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let reachedPoint = try #require(after.identificationPoints.first)
        #expect(reachedPoint.isReached)
        #expect(reachedPoint.operationalState.canMarkReached == false)
    }

    @Test func legTwoIdentificationPointRevisionDoesNotImplyReachAndRemainsLegScoped() throws {
        let flightPlan = try twoLegFlight(withIdentificationPointsOnBothLegs: true)
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let startedAt = Date(timeIntervalSince1970: 14_000)
        try flight.startLeg(at: startedAt)
        try flight.reachCurrentWaypoint(at: startedAt.addingTimeInterval(40))
        let presentation = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let point = try #require(presentation.identificationPoints.first)
        let key = NavigationTimingTargetKey(
            legID: point.id.legID,
            kind: .identificationPoint,
            targetID: point.id.identificationPointID
        )
        flight.initializePilotETA(targetKey: key, plannedElapsedSeconds: point.plannedElapsedSeconds)
        flight.adjustPilotETA(targetKey: key, by: 5)
        flight.commitPilotETA(targetKey: key)

        let revisedPresentation = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let revisedPoint = try #require(revisedPresentation.identificationPoints.first)
        #expect(revisedPoint.id.legID == flightPlan.legs[1].id)
        #expect(revisedPoint.isReached == false)
        #expect(revisedPoint.operationalState.canMarkReached)
        #expect(revisedPoint.committedETASeconds == flight.committedPilotETA(targetKey: key))
        #expect(flight.identificationPointTiming(for: revisedPoint.id) == nil)
    }

    @Test func nextTargetShortcutAndDirectLookupResolveTheSameCanonicalKey() {
        let legID = UUID()
        let first = IdentificationPointKey(legID: legID, identificationPointID: UUID())
        let second = IdentificationPointKey(legID: legID, identificationPointID: UUID())
        let expected = NavigationTimingTargetKey(
            legID: legID,
            kind: .identificationPoint,
            targetID: second.identificationPointID
        )
        let presentation = AviationMapPresentation(
            waypoints: [], legs: [], activeLegIndex: 0, nextLegPreview: nil,
            endpointReferences: [], plannedDurationSeconds: 256, minuteMarkers: [],
            identificationPoints: [
                .init(id: first, name: "Identification Point 1", coordinate: .init(latitude: 0, longitude: 0), plannedElapsedSeconds: 90, isReached: true, committedETASeconds: nil),
                .init(id: second, name: "Identification Point 2", coordinate: .init(latitude: 1, longitude: 1), plannedElapsedSeconds: 180, isReached: false, committedETASeconds: nil)
            ],
            destinationTarget: .init(
                id: .init(legID: legID, kind: .destination, targetID: UUID()),
                name: "Destination", plannedElapsedSeconds: 256, committedETASeconds: nil
            ),
            driftReferenceArms: []
        )

        #expect(presentation.nextETATarget(after: first)?.id == expected)
        #expect(presentation.timingTarget(for: expected)?.id == expected)
    }

    @Test func directTargetEditorReusesShortcutStateAndKeepsItsObservationSource() throws {
        let flightPlan = try twoLegFlight(withIdentificationPointsOnBothLegs: true)
        var state = CockpitFeatureState()
        try state.accept(flightPlan)
        try state.startLeg(at: Date(timeIntervalSince1970: 10_000))
        let flight = try #require(state.flight)
        let presentation = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let point = try #require(presentation.identificationPoints.first)
        let target = try #require(presentation.nextETATarget(after: point.id))
        try state.reachIdentificationPoint(
            key: point.id,
            mapPresentation: presentation,
            at: Date(timeIntervalSince1970: 10_015)
        )
        state.adjustPilotETA(targetKey: target.id, by: 5)
        state.commitPilotETA(targetKey: target.id)
        state.openPilotETAEditor(target: target)

        let etaState = try #require(state.flight?.pilotETAState(targetKey: target.id))
        #expect(etaState.checkDisclosures.isEmpty)
        #expect(etaState.isEditing == false)
        #expect(etaState.draftSeconds == etaState.committedSeconds)
    }

    @Test func consecutiveLegIdentificationPointStateIsIsolated() throws {
        let flightPlan = try twoLegFlight(withIdentificationPointsOnBothLegs: true)
        let originalFlight = flightPlan
        var flight = Flight(
            flightPlanID: flightPlan.id,
            legIDs: flightPlan.legs.map(\.id),
            activeLegIndex: 0,
            executionMode: .wind
        )
        let start = Date(timeIntervalSince1970: 40_000)
        try flight.startLeg(at: start)

        let firstPresentation = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let firstPoint = try #require(firstPresentation.identificationPoints.first)
        #expect(firstPresentation.identificationPoints.count == 1)
        #expect(firstPoint.name == "IP1")
        let firstTarget = firstPresentation.destinationTarget.id
        let firstOffset = AviationMapCalloutOffset(x: 91, y: -63)
        let storedOffsets = [firstPoint.id: firstOffset]

        try flight.reachIdentificationPoint(
            key: firstPoint.id,
            orderedActiveLegPointKeys: firstPresentation.identificationPoints.map(\.id),
            at: start.addingTimeInterval(16)
        )
        flight.initializePilotETA(targetKey: firstTarget, plannedElapsedSeconds: 40)
        flight.adjustPilotETA(targetKey: firstTarget, by: 5)
        flight.commitPilotETA(targetKey: firstTarget)
        _ = flight.showPilotETACheck(
            targetKey: firstTarget,
            observationKey: firstPoint.id,
            plannedObservationElapsed: TimeInterval(firstPoint.plannedElapsedSeconds),
            actualObservationElapsed: 16,
            plannedTargetElapsed: 40
        )
        try flight.identifyDestination(at: start.addingTimeInterval(35))
        try flight.reachCurrentWaypoint(at: start.addingTimeInterval(40))

        let secondPresentation = try AviationMapPresentationFactory().makePresentation(flightPlan: flightPlan, flight: flight)
        let secondPoint = try #require(secondPresentation.identificationPoints.first)
        #expect(secondPresentation.identificationPoints.count == 1)
        #expect(secondPoint.name == "IP1")
        #expect(firstPoint.id != secondPoint.id)
        #expect(firstPoint.id.legID != secondPoint.id.legID)
        #expect(secondPoint.isReached == false)
        #expect(secondPoint.committedETASeconds == nil)
        #expect(storedOffsets[secondPoint.id] == nil)
        #expect(flight.pilotETAState(targetKey: secondPresentation.destinationTarget.id) == nil)
        #expect(flight.pilotETAState(targetKey: firstTarget)?.committedSeconds == 45)
        #expect(flight.pilotETAState(targetKey: firstTarget)?.isCheckResultVisible == true)
        #expect(flight.identificationPointTiming(for: firstPoint.id) != nil)
        #expect(flight.identificationPointTiming(for: secondPoint.id) == nil)
        #expect(Set(secondPresentation.identificationPoints.map(\.id.legID)) == [flightPlan.legs[1].id])
        #expect(flightPlan == originalFlight)
    }

    @Test func checkDisclosureRoundsOnlyAfterFullPrecisionCalculationAndNeverChangesRevision() {
        let legID = UUID()
        let target = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: UUID())
        let observation = IdentificationPointKey(legID: legID, identificationPointID: UUID())
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )
        flight.initializePilotETA(targetKey: target, plannedElapsedSeconds: 100)
        flight.adjustPilotETA(targetKey: target, by: 5)
        flight.commitPilotETA(targetKey: target)

        let requested = flight.showPilotETACheck(
            targetKey: target,
            observationKey: observation,
            plannedObservationElapsed: 3,
            actualObservationElapsed: 2,
            plannedTargetElapsed: 100
        )

        #expect(requested)
        #expect(flight.committedPilotETA(targetKey: target) == 105)
        #expect(flight.pilotETAState(targetKey: target)?.latestCheckDisclosure?.referenceSeconds == 67)
    }

    @Test func checkSelectsLatestReachedPredecessorAtRequestTime() throws {
        let legID = UUID()
        let first = IdentificationPointKey(legID: legID, identificationPointID: UUID())
        let second = IdentificationPointKey(legID: legID, identificationPointID: UUID())
        let destination = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: UUID())
        let start = Date(timeIntervalSince1970: 1_000)
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )
        try flight.startLeg(at: start)
        try flight.reachIdentificationPoint(
            key: first,
            orderedActiveLegPointKeys: [first, second],
            at: start.addingTimeInterval(10)
        )
        flight.initializePilotETA(targetKey: destination, plannedElapsedSeconds: 100)
        flight.commitPilotETA(targetKey: destination)
        try flight.reachIdentificationPoint(
            key: second,
            orderedActiveLegPointKeys: [first, second],
            at: start.addingTimeInterval(20)
        )

        #expect(flight.latestEligibleTimingObservation(
            before: destination,
            orderedPointKeys: [first, second]
        ) == second)
    }

    @Test func hidingCheckPreservesRequestedHistoryAndNeverRequestedCheckHasNone() {
        let legID = UUID()
        let target = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: UUID())
        let observation = IdentificationPointKey(legID: legID, identificationPointID: UUID())
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )
        flight.initializePilotETA(targetKey: target, plannedElapsedSeconds: 100)
        flight.commitPilotETA(targetKey: target)
        #expect(flight.pilotETAState(targetKey: target)?.checkDisclosures.isEmpty == true)

        _ = flight.showPilotETACheck(
            targetKey: target,
            observationKey: observation,
            plannedObservationElapsed: 50,
            actualObservationElapsed: 51,
            plannedTargetElapsed: 100
        )
        flight.hidePilotETACheck(targetKey: target)

        #expect(flight.pilotETAState(targetKey: target)?.isCheckResultVisible == false)
        #expect(flight.pilotETAState(targetKey: target)?.checkDisclosures.map(\.referenceSeconds) == [102])
    }

    @Test func invalidCheckTimingProducesNoPartialMutation() {
        let legID = UUID()
        let target = NavigationTimingTargetKey(legID: legID, kind: .destination, targetID: UUID())
        var flight = Flight(
            flightPlanID: UUID(), legIDs: [legID], activeLegIndex: 0, executionMode: .noWind
        )
        flight.initializePilotETA(targetKey: target, plannedElapsedSeconds: 100)
        flight.commitPilotETA(targetKey: target)
        let before = flight

        let requested = flight.showPilotETACheck(
            targetKey: target,
            observationKey: .init(legID: legID, identificationPointID: UUID()),
            plannedObservationElapsed: 0,
            actualObservationElapsed: 20,
            plannedTargetElapsed: 100
        )

        #expect(!requested)
        #expect(flight == before)
    }

    @Test func proportionalReferenceAndInvalidCases() throws {
        let reference = try #require(IdentificationPointTimingCalculator.referenceTargetElapsed(
            plannedReachedElapsed: 160,
            actualReachedElapsed: 173,
            plannedTargetElapsed: 256
        ))
        #expect(abs(reference - 276.8) < 0.000_001)
        let displayed = IdentificationPointTimingCalculator.displaySeconds(reference)
        #expect(displayed == 277)
        #expect(280 - displayed == 3)
        #expect(IdentificationPointTimingCalculator.referenceTargetElapsed(
            plannedReachedElapsed: 0, actualReachedElapsed: 173, plannedTargetElapsed: 256
        ) == nil)
        #expect(IdentificationPointTimingCalculator.referenceTargetElapsed(
            plannedReachedElapsed: nil, actualReachedElapsed: 173, plannedTargetElapsed: 256
        ) == nil)
        #expect(IdentificationPointTimingCalculator.referenceTargetElapsed(
            plannedReachedElapsed: 160, actualReachedElapsed: nil, plannedTargetElapsed: 256
        ) == nil)
        #expect(IdentificationPointTimingCalculator.referenceTargetElapsed(
            plannedReachedElapsed: 160, actualReachedElapsed: 173, plannedTargetElapsed: nil
        ) == nil)
    }

    private func representativeData() throws -> Data {
        let bundle = Bundle(for: FixtureLocator.self)
        let nestedURL = bundle.url(
            forResource: "representative",
            withExtension: "fplnav",
            subdirectory: "Fixtures/FPLNav/V5"
        )
        let url = nestedURL ?? bundle.url(forResource: "representative", withExtension: "fplnav")
        return try Data(contentsOf: #require(url))
    }

    private func representativeJSONObject() throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: representativeData()) as? [String: Any])
    }

    private func fixtureData(_ name: String, directory: String) throws -> Data {
        let bundle = Bundle(for: FixtureLocator.self)
        let nested = bundle.url(forResource: name, withExtension: "fplnav", subdirectory: "Fixtures/FPLNav/\(directory)")
        let flat = bundle.url(forResource: name, withExtension: "fplnav")
        return try Data(contentsOf: #require(nested ?? flat))
    }

    private func fixtureJSONObject(_ name: String, directory: String) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: fixtureData(name, directory: directory)) as? [String: Any])
    }

    private func decode(_ object: [String: Any]) throws -> FlightPlan {
        try FPLNavDecoder().decode(JSONSerialization.data(withJSONObject: object))
    }

    private func eligiblePlannedNavigation(_ flightPlan: FlightPlan) throws -> PlannedNavigation {
        guard case .eligible(let plannedNavigation) = flightPlan.plannedNavigation else {
            throw FPLNavV7ValidationError(path: "execution", reason: "expected eligible execution")
        }
        return plannedNavigation
    }

    private func emptyV7Flight() throws -> FlightPlan {
        var object = try fixtureJSONObject("representative-v7", directory: "V7/Official")
        var navigation = try #require(object["navigation"] as? [String: Any])
        var route = try #require(navigation["route"] as? [String: Any])
        route["waypointOrder"] = []; route["waypoints"] = []; route["legs"] = []
        navigation["route"] = route
        navigation["identificationPoints"] = []; navigation["altitudeChanges"] = []
        navigation["radioFrequencyChanges"] = []; navigation["vorDmeReferences"] = []
        object["navigation"] = navigation
        var plannedNavigation = try #require(object["execution"] as? [String: Any])
        plannedNavigation["legs"] = []; plannedNavigation["annotations"] = []; plannedNavigation["vorDmeReferences"] = []
        plannedNavigation["frequenciesByPhase"] = ["departure": [], "en-route": [], "arrival": []]
        object["execution"] = plannedNavigation
        return try decode(object)
    }

    private func twoLegFlight(
        withImmediateChanges: Bool = false,
        withIdentificationPointsOnBothLegs: Bool = false
    ) throws -> FlightPlan {
        var object = try fixtureJSONObject("representative-v7", directory: "V7/Official")
        var navigation = try #require(object["navigation"] as? [String: Any])
        var route = try #require(navigation["route"] as? [String: Any])
        var waypoints = try #require(route["waypoints"] as? [[String: Any]])
        var third = waypoints[1]
        let thirdID = "00000000-0000-4000-8000-000000000020"
        third["id"] = thirdID; third["name"] = "Third waypoint"
        third["position"] = ["latitude": 0.03, "longitude": 0.01]
        waypoints.append(third); route["waypoints"] = waypoints
        let firstID = try #require(waypoints[0]["id"] as? String)
        let secondWaypointID = try #require(waypoints[1]["id"] as? String)
        route["waypointOrder"] = [firstID, secondWaypointID, thirdID]
        var sourceLegs = try #require(route["legs"] as? [[String: Any]])
        var second = sourceLegs[0]
        let secondID = "00000000-0000-4000-8000-000000000021"
        second["id"] = secondID; second["departureWaypointId"] = secondWaypointID; second["arrivalWaypointId"] = thirdID
        sourceLegs.append(second); route["legs"] = sourceLegs
        navigation["route"] = route
        var plannedNavigation = try #require(object["execution"] as? [String: Any])
        var legs = try #require(plannedNavigation["legs"] as? [[String: Any]])
        var resolved = legs[0]; resolved["legId"] = secondID
        legs.append(resolved); plannedNavigation["legs"] = legs
        if withIdentificationPointsOnBothLegs {
            let pointID = "00000000-0000-4000-8000-000000000024"
            var points = try #require(navigation["identificationPoints"] as? [[String: Any]])
            var point = points[0]
            point["id"] = pointID
            point["legId"] = secondID
            points.append(point)
            navigation["identificationPoints"] = points

            var annotations = try #require(plannedNavigation["annotations"] as? [[String: Any]])
            var annotation = annotations[0]
            annotation["entityId"] = pointID
            annotation["legId"] = secondID
            annotation["position"] = ["latitude": 0.023, "longitude": 0.006]
            annotations.append(annotation)
            plannedNavigation["annotations"] = annotations
        }
        if withImmediateChanges {
            let altitudeID = "00000000-0000-4000-8000-000000000022"
            let frequencyID = "00000000-0000-4000-8000-000000000023"
            var altitudeChanges = try #require(navigation["altitudeChanges"] as? [[String: Any]])
            var altitude = altitudeChanges[0]
            altitude["id"] = altitudeID
            altitude["legId"] = secondID
            altitude["anchor"] = ["kind": "leg-progress", "legProgress": 0]
            altitude["targetAltitudeFeet"] = 1500
            altitudeChanges.append(altitude)
            navigation["altitudeChanges"] = altitudeChanges

            var frequencyChanges = try #require(navigation["radioFrequencyChanges"] as? [[String: Any]])
            var frequency = frequencyChanges[0]
            frequency["id"] = frequencyID
            frequency["legId"] = secondID
            frequency["legProgress"] = 0
            frequency["service"] = ["name": "Next Control"]
            frequency["frequencyMhz"] = 120.6
            frequencyChanges.append(frequency)
            navigation["radioFrequencyChanges"] = frequencyChanges

            let departurePosition = try #require(waypoints[1]["position"] as? [String: Any])
            var annotations = try #require(plannedNavigation["annotations"] as? [[String: Any]])
            var altitudeExecution = annotations[1]
            altitudeExecution["entityId"] = altitudeID
            altitudeExecution["legId"] = secondID
            altitudeExecution["position"] = departurePosition
            altitudeExecution["noWindTimeFromLegStartSeconds"] = 0
            altitudeExecution["withWindTimeFromLegStartSeconds"] = 0
            annotations.append(altitudeExecution)
            var frequencyExecution = annotations[4]
            frequencyExecution["entityId"] = frequencyID
            frequencyExecution["legId"] = secondID
            frequencyExecution["position"] = departurePosition
            frequencyExecution["noWindTimeFromLegStartSeconds"] = 0
            frequencyExecution["withWindTimeFromLegStartSeconds"] = 0
            annotations.append(frequencyExecution)
            plannedNavigation["annotations"] = annotations
            var frequenciesByPhase = try #require(plannedNavigation["frequenciesByPhase"] as? [String: Any])
            var enRoute = try #require(frequenciesByPhase["en-route"] as? [[String: Any]])
            enRoute.append([
                "id": "route:\(frequencyID)",
                "name": "Next Control",
                "frequencyMhz": 120.6,
                "source": "route"
            ])
            frequenciesByPhase["en-route"] = enRoute
            plannedNavigation["frequenciesByPhase"] = frequenciesByPhase
        }
        object["navigation"] = navigation
        object["execution"] = plannedNavigation
        return try decode(object)
    }

    private func flightWithThreeIdentificationPoints() throws -> FlightPlan {
        var object = try fixtureJSONObject("representative-v7", directory: "V7/Official")
        var navigation = try #require(object["navigation"] as? [String: Any])
        var points = try #require(navigation["identificationPoints"] as? [[String: Any]])
        let originalPoint = try #require(points.first)
        let legID = try #require(originalPoint["legId"] as? String)
        var plannedNavigation = try #require(object["execution"] as? [String: Any])
        var annotations = try #require(plannedNavigation["annotations"] as? [[String: Any]])
        let originalPointID = try #require(originalPoint["id"] as? String)
        let sourceAnnotation = try #require(annotations.first {
            $0["entityId"] as? String == originalPointID
        })
        let sourceAnnotationIndex = try #require(annotations.firstIndex {
            $0["entityId"] as? String == originalPointID
        })
        annotations[sourceAnnotationIndex]["noWindTimeFromLegStartSeconds"] = 10
        if sourceAnnotation["withWindTimeFromLegStartSeconds"] != nil {
            annotations[sourceAnnotationIndex]["withWindTimeFromLegStartSeconds"] = 10
        }

        for (offset, pointID) in [
            "00000000-0000-4000-8000-000000000030",
            "00000000-0000-4000-8000-000000000031"
        ].enumerated() {
            var point = originalPoint
            point["id"] = pointID
            point["legId"] = legID
            points.append(point)

            var annotation = sourceAnnotation
            annotation["entityId"] = pointID
            annotation["legId"] = legID
            annotation["noWindTimeFromLegStartSeconds"] = (offset + 2) * 10
            if sourceAnnotation["withWindTimeFromLegStartSeconds"] != nil {
                annotation["withWindTimeFromLegStartSeconds"] = (offset + 2) * 10
            }
            annotations.append(annotation)
        }
        navigation["identificationPoints"] = points
        plannedNavigation["annotations"] = annotations
        object["navigation"] = navigation
        object["execution"] = plannedNavigation
        return try decode(object)
    }

    private func summaryFlight() throws -> FlightPlan {
        var object = try fixtureJSONObject("representative-v7", directory: "V7/Official")
        var plannedNavigation = try #require(object["execution"] as? [String: Any])
        var legs = try #require(plannedNavigation["legs"] as? [[String: Any]])
        var leg = legs[0]
        var noWind = try #require(leg["noWind"] as? [String: Any])
        noWind["plannedDurationSeconds"] = 382
        leg["noWind"] = noWind
        var withWind = try #require(leg["withWind"] as? [String: Any])
        withWind["plannedDurationSeconds"] = 382
        leg["withWind"] = withWind
        legs[0] = leg
        plannedNavigation["legs"] = legs
        object["execution"] = plannedNavigation
        return try decode(object)
    }
}

enum V7Mutation: String, CaseIterable, CustomStringConvertible, Sendable {
    case missingLeg, duplicateLeg, reorderedLeg, missingAnnotation, duplicateAnnotation
    case missingReference, duplicateReference, invalidCourse, invalidDuration, invalidAnnotationTime
    case absentWind, unexpectedWind, mismatchedWind, missingAutomaticElevation, inconsistentManualValues
    case invalidFrequency, missingRouteFrequency, missingUserFrequency, duplicatePhaseFrequency, unknownExecutionProperty

    var description: String { rawValue }

    func apply(to object: inout [String: Any]) throws {
        var navigation = try required(object["navigation"] as? [String: Any])
        var plannedNavigation = try required(object["execution"] as? [String: Any])
        switch self {
        case .missingLeg:
            plannedNavigation["legs"] = []
        case .duplicateLeg:
            var legs = try required(plannedNavigation["legs"] as? [[String: Any]])
            legs.append(legs[0]); plannedNavigation["legs"] = legs
        case .reorderedLeg:
            try makeTwoLegPlan(navigation: &navigation, plannedNavigation: &plannedNavigation)
            var legs = try required(plannedNavigation["legs"] as? [[String: Any]])
            legs.swapAt(0, 1); plannedNavigation["legs"] = legs
        case .missingAnnotation:
            var values = try required(plannedNavigation["annotations"] as? [[String: Any]])
            values.removeLast(); plannedNavigation["annotations"] = values
        case .duplicateAnnotation:
            var values = try required(plannedNavigation["annotations"] as? [[String: Any]])
            values[1] = values[0]; plannedNavigation["annotations"] = values
        case .missingReference:
            var values = try required(plannedNavigation["vorDmeReferences"] as? [[String: Any]])
            values.removeLast(); plannedNavigation["vorDmeReferences"] = values
        case .duplicateReference:
            var values = try required(plannedNavigation["vorDmeReferences"] as? [[String: Any]])
            values[1] = values[0]; plannedNavigation["vorDmeReferences"] = values
        case .invalidCourse:
            try mutateFirstLeg(&plannedNavigation) { $0["trueCourseDegrees"] = 360 }
        case .invalidDuration:
            try mutateFirstLeg(&plannedNavigation) { leg in
                var timing = try required(leg["noWind"] as? [String: Any]); timing["plannedDurationSeconds"] = 0; leg["noWind"] = timing
            }
        case .invalidAnnotationTime:
            var values = try required(plannedNavigation["annotations"] as? [[String: Any]])
            values[0]["noWindTimeFromLegStartSeconds"] = 41; plannedNavigation["annotations"] = values
        case .absentWind:
            try mutateFirstLeg(&plannedNavigation) { $0.removeValue(forKey: "withWind") }
        case .unexpectedWind:
            var presentation = try required(navigation["presentation"] as? [String: Any])
            var log = try required(presentation["navigationLog"] as? [String: Any]); log["windEnabled"] = false
            presentation["navigationLog"] = log; navigation["presentation"] = presentation
        case .mismatchedWind:
            try mutateFirstLeg(&plannedNavigation) { leg in
                var wind = try required(leg["withWind"] as? [String: Any])
                wind["effectiveWind"] = ["directionFromTrueDegrees": 90, "speedKnots": 1]; leg["withWind"] = wind
            }
        case .missingAutomaticElevation:
            var values = try required(plannedNavigation["vorDmeReferences"] as? [[String: Any]])
            values[0].removeValue(forKey: "stationElevationFeetMsl"); plannedNavigation["vorDmeReferences"] = values
        case .inconsistentManualValues:
            var values = try required(plannedNavigation["vorDmeReferences"] as? [[String: Any]])
            values[1]["slantRangeNauticalMiles"] = 12.5; plannedNavigation["vorDmeReferences"] = values
        case .invalidFrequency:
            var phases = try required(plannedNavigation["frequenciesByPhase"] as? [String: Any])
            var values = try required(phases["departure"] as? [[String: Any]])
            values[0]["frequencyMhz"] = 1000; phases["departure"] = values; plannedNavigation["frequenciesByPhase"] = phases
        case .missingRouteFrequency:
            var phases = try required(plannedNavigation["frequenciesByPhase"] as? [String: Any]); phases["en-route"] = []; plannedNavigation["frequenciesByPhase"] = phases
        case .missingUserFrequency:
            var context = try required(navigation["operationalContext"] as? [String: Any])
            context["frequencyEntries"] = [["id": "required", "phase": "departure", "name": "Required", "frequencyMhz": 123.4]]
            navigation["operationalContext"] = context
        case .duplicatePhaseFrequency:
            var phases = try required(plannedNavigation["frequenciesByPhase"] as? [String: Any])
            var values = try required(phases["departure"] as? [[String: Any]]); values.append(values[0]); phases["departure"] = values; plannedNavigation["frequenciesByPhase"] = phases
        case .unknownExecutionProperty:
            plannedNavigation["invented"] = true
        }
        object["navigation"] = navigation
        object["execution"] = plannedNavigation
    }

    private func mutateFirstLeg(_ plannedNavigation: inout [String: Any], mutation: (inout [String: Any]) throws -> Void) throws {
        var legs = try required(plannedNavigation["legs"] as? [[String: Any]])
        try mutation(&legs[0]); plannedNavigation["legs"] = legs
    }

    private func makeTwoLegPlan(navigation: inout [String: Any], plannedNavigation: inout [String: Any]) throws {
        var route = try required(navigation["route"] as? [String: Any])
        var waypoints = try required(route["waypoints"] as? [[String: Any]])
        var third = waypoints[1]
        let thirdID = "00000000-0000-4000-8000-000000000020"
        third["id"] = thirdID
        third["position"] = ["latitude": 0.03, "longitude": 0.01]
        waypoints.append(third); route["waypoints"] = waypoints
        let firstID = try required(waypoints[0]["id"] as? String)
        let secondWaypointID = try required(waypoints[1]["id"] as? String)
        route["waypointOrder"] = [firstID, secondWaypointID, thirdID]
        var sourceLegs = try required(route["legs"] as? [[String: Any]])
        var second = sourceLegs[0]
        let secondID = "00000000-0000-4000-8000-000000000021"
        second["id"] = secondID; second["departureWaypointId"] = secondWaypointID; second["arrivalWaypointId"] = thirdID
        sourceLegs.append(second); route["legs"] = sourceLegs; navigation["route"] = route
        var legs = try required(plannedNavigation["legs"] as? [[String: Any]])
        var resolved = legs[0]; resolved["legId"] = secondID; legs.append(resolved); plannedNavigation["legs"] = legs
    }

    private func required<T>(_ value: T?) throws -> T {
        guard let value else { throw FPLNavV7ValidationError(path: "test", reason: "fixture shape") }
        return value
    }
}
