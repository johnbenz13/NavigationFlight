import Foundation
import Testing
@testable import NavigationFlight

@Suite("Debrief amendment route history")
@MainActor
struct FlightDebriefRouteHistoryTests {
    @Test("Accepted sequence, cancellation and Undo survive disk reopen",
          arguments: ["full", "gapped", "zero", "poor"], [0, 1, 2, 3])
    func selectedHistory(track: String, geometry: Int) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DiskFlightRecordingStore(rootDirectory: directory)
        let snapshot = try await DebriefAmendmentFixture.populate(
            store: store, template: template(), track: track,
            departureFraction: geometry == 0 ? 1 : 0.3,
            rejoinIndex: geometry == 2 ? 3 : 2,
            rejoinFraction: geometry == 1 || geometry == 3 ? 0.7 : 1,
            sameLeg: geometry == 3
        )
        let reopened = try await DiskFlightRecordingStore(rootDirectory: directory).readSnapshot(id: snapshot.recording.id)
        let evidence = FlightEvidenceSnapshot(capturedAt: snapshot.recording.closure?.closedAt ?? Date(),
            recording: reopened, context: .current)
        let debrief = try FlightDebriefProjector().project(evidence)
        let history = debrief.routeHistory
        func state(_ event: UInt8) throws -> FlightDebriefRouteHistory.State {
            let sequence = try #require(debrief.events.first { $0.id == DebriefAmendmentFixture.id(event) }?.sequence)
            return history.state(at: sequence)
        }
        #expect(history.initial.phase == .original)
        #expect(try state(110).phase == .original)
        #expect(try state(125).phase == .flying)
        #expect(try state(135).phase == .rejoined)
        #expect(try state(140).phase == .flying)
        #expect(try state(145).phase == .rejoined)
        let originalRejoin = try #require(history.actions.first { $0.id == DebriefAmendmentFixture.id(135) })
        #expect(originalRejoin.undoActionIDs == [DebriefAmendmentFixture.id(140)])
        #expect(history.actions.first { $0.id == DebriefAmendmentFixture.id(140) }?.originalActionID == originalRejoin.id)
        #expect(history.actions.contains { $0.id == DebriefAmendmentFixture.id(145) })
        let flying = try state(125)
        let rejoined = try state(145)
        #expect(flying.amendmentID == rejoined.amendmentID)
        #expect(flying.segments == rejoined.segments)
        #expect(Set(flying.segments.map(\.id)).count == flying.segments.count)
        let replacement = flying.segments.filter { $0.role == .replacement }
        #expect(replacement.count == 2)
        #expect(replacement[0].coordinates.last == replacement[1].coordinates.first)
        #expect(flying.stops.count == 3)
        #expect(replacement.first?.coordinates.first?.latitudeDegrees == flying.stops.first?.latitude)
        #expect(replacement.last?.coordinates.last?.longitudeDegrees == flying.stops.last?.longitude)
        let bypassed = flying.segments.filter { $0.role == .bypassed }
        #expect(!bypassed.isEmpty)
        #expect(bypassed.first?.sourceInterval?.lowerBound == (geometry == 0 ? 0 : 0.3))
        if geometry == 1 || geometry == 3 {
            #expect(flying.segments.first { $0.role == .retained }?.legID == flying.amendmentID)
        }
        #expect(bypassed.allSatisfy { ($0.sourceInterval?.lowerBound ?? 1) < ($0.sourceInterval?.upperBound ?? 0) })
        #expect(debrief.selection(at: .seconds(119)).routeSequence
            == debrief.events.last { $0.elapsed <= .seconds(119) }?.sequence)
        #expect(history.state(at: debrief.selection(at: .seconds(119)).routeSequence).phase == .armed)
        #expect(debrief.hasTrustworthyPosition == (track == "full" || track == "gapped"))
        if track == "zero" || track == "poor" {
            #expect(debrief.selection(at: .seconds(576)).sample == nil)
            #expect(debrief.events.allSatisfy { $0.position == .unavailable })
        }
        if track == "gapped" { #expect(debrief.hasTrackGaps) }
        #expect(debrief.trackSegments == snapshot.trackSegments.map { .init(id: $0.id, samples: $0.samples) })
        #expect(debrief.events.map(\.id) == reopened.events.filter { $0.payload != .cockpitPresentationChanged }.map(\.id))
        #expect(try FlightDebriefRouteHistory(recording: snapshot, plan: FPLNavDecoder().decode(
            #require(snapshot.recording.flightPlanSnapshot.sourceData))) == history)
    }

    @Test("Unavailable source retains action and observed evidence without an imported-route fallback")
    func unavailableSource() async throws {
        let store = InMemoryFlightRecordingStore()
        let snapshot = try await DebriefAmendmentFixture.populate(store: store, template: template())
        let history = try FlightDebriefRouteHistory(recording: snapshot, plan: nil)
        #expect(history.initial.phase == .unavailable)
        #expect(history.initial.segments.isEmpty)
        #expect(history.states.isEmpty)
        #expect(history.actions.contains { $0.id == DebriefAmendmentFixture.id(140) })
        #expect(!snapshot.events.isEmpty)
        #expect(!snapshot.trackSegments.isEmpty)
    }

    @Test("Pending replacement, departure Undo and re-report preserve distinct accepted history")
    func replacementAndDepartureUndo() async throws {
        let store = InMemoryFlightRecordingStore()
        let snapshot = try await DebriefAmendmentFixture.populate(store: store, template: template(), track: "zero",
            includesReplacement: true, undoDeparture: true)
        let debrief = try FlightDebriefProjector().project(.init(capturedAt: Date(), recording: snapshot, context: .current))
        let history = debrief.routeHistory
        let undo = try #require(debrief.events.first { $0.id == DebriefAmendmentFixture.id(200) })
        #expect(undo.title == "Undo departure")
        #expect(history.state(at: undo.sequence).phase == .armed)
        let departure = try #require(debrief.events.first { $0.id == DebriefAmendmentFixture.id(125) })
        #expect(departure.routeAction?.undoActionIDs == [undo.id])
        #expect(undo.routeAction?.originalActionID == departure.id)
        let repeated = try #require(debrief.events.first { $0.id == DebriefAmendmentFixture.id(201) })
        #expect(history.state(at: repeated.sequence).phase == .flying)
        #expect(history.state(at: repeated.sequence).amendmentID == history.state(at: departure.sequence).amendmentID)
        let replacements = snapshot.events.filter {
            if case .pendingRouteAmendmentReplaced = $0.payload { return true }
            return false
        }
        #expect(replacements.count == 1)
        #expect(history.actions.contains { $0.id == replacements.first?.id })
        let cancel = try #require(debrief.events.first { $0.id == DebriefAmendmentFixture.id(110) })
        #expect(history.state(at: cancel.sequence).phase == .original)
    }

    @Test("Invalid accepted geometry preserves actions and GPS while refusing route fallback")
    func invalidAcceptedGeometry() async throws {
        let snapshot = try await DebriefAmendmentFixture.populate(store: InMemoryFlightRecordingStore(), template: template())
        let malformed = try snapshot.events.map { event -> RecordedFlightEvent in
            guard case .pendingRouteAmendmentConfirmed(let amendment) = event.payload else { return event }
            var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(amendment)) as? [String: Any])
            var legs = try #require(object["replacementLegs"] as? [[String: Any]])
            legs[0]["headingMagnetic"] = 0
            object["replacementLegs"] = legs
            let invalid = try JSONDecoder().decode(PendingRouteAmendment.self, from: JSONSerialization.data(withJSONObject: object))
            return .init(id: event.id, sequence: event.sequence, occurredAt: event.occurredAt, elapsed: event.elapsed,
                         origin: event.origin, payload: .pendingRouteAmendmentConfirmed(invalid), cockpitContext: event.cockpitContext)
        }
        let evidence = FlightEvidenceSnapshot(capturedAt: Date(), recording: .init(recording: snapshot.recording,
            events: malformed, trackSegments: snapshot.trackSegments), context: .current)
        let debrief = try FlightDebriefProjector().project(evidence)
        #expect(debrief.routeHistory.initial.phase == .unavailable)
        #expect(debrief.routeHistory.initial.segments.isEmpty)
        #expect(debrief.hasTrustworthyPosition)
        #expect(debrief.events.map(\.id) == malformed.filter { $0.payload != .cockpitPresentationChanged }.map(\.id))
    }

    @Test("Bundled original-destination cancellation and ordinary Undo select whole transactions")
    func bundledCancellationSelection() async throws {
        let snapshot = try await DebriefAmendmentFixture.populate(store: InMemoryFlightRecordingStore(),
            template: template(), track: "zero", departureFraction: 0.3)
        let plan = try FPLNavDecoder().decode(#require(snapshot.recording.flightPlanSnapshot.sourceData))
        let confirmed = try #require(snapshot.events.first {
            if case .pendingRouteAmendmentConfirmed = $0.payload { return true }
            return false
        })
        guard case .pendingRouteAmendmentConfirmed(let amendment) = confirmed.payload else { return }
        var events = Array(snapshot.events.prefix(through: Int(confirmed.sequence)))
        let context = try #require(confirmed.cockpitContext)
            .starting(legID: plan.legs[1].id, selection: .none)
        func append(_ id: UInt8, at seconds: Int, _ origin: RecordedFlightEvent.Origin,
                    _ payload: RecordedFlightEventPayload) {
            events.append(.init(id: DebriefAmendmentFixture.id(id), sequence: UInt64(events.count),
                occurredAt: snapshot.recording.startedAt.addingTimeInterval(Double(seconds)),
                elapsed: .seconds(seconds), origin: origin, payload: payload, cockpitContext: context))
        }
        append(210, at: 8, .pilot, .waypointReached(legID: plan.legs[0].id))
        append(211, at: 8, .automatic, .automaticNextLegTransition(fromLegID: plan.legs[0].id, toLegID: plan.legs[1].id))
        append(212, at: 10, .pilot, .pendingRouteAmendmentCancelled(amendmentID: amendment.id,
            originalDestination: .init(amendmentID: amendment.id, legID: plan.legs[1].id,
                                       targetID: plan.legs[1].arrival.id), linkedReachEventID: DebriefAmendmentFixture.id(213)))
        append(213, at: 10, .pilot, .waypointReached(legID: plan.legs[1].id))
        append(214, at: 10, .automatic, .automaticNextLegTransition(fromLegID: plan.legs[1].id, toLegID: plan.legs[2].id))
        append(215, at: 12, .pilot, .reachUndone(originalEventID: DebriefAmendmentFixture.id(213)))
        let projected = try FlightDebriefRouteHistory(recording: .init(recording: snapshot.recording, events: events), plan: plan)
        let cancellation = try #require(events.first { $0.id == DebriefAmendmentFixture.id(212) })
        #expect(projected.state(at: cancellation.sequence).phase == .original)
        #expect(projected.state(at: events.last?.sequence).phase == .armed)
        #expect(projected.actions.contains { $0.id == DebriefAmendmentFixture.id(215) })
        #expect(projected.actions.first { $0.id == DebriefAmendmentFixture.id(213) }?.undoActionIDs == [DebriefAmendmentFixture.id(215)])
        let journal = try RouteBoundaryJournalProjection(recordingID: snapshot.recording.id, events: events,
            schemaVersion: 5, originalLegIDs: plan.legs.map(\.id))
        #expect(journal.transactionEndSequences[cancellation.id] == cancellation.sequence + 2)
    }

    private func template() throws -> Data {
        let bundle = Bundle(for: DebriefRouteFixtureLocator.self)
        let url = bundle.url(forResource: "representative-v7", withExtension: "fplnav",
                             subdirectory: "Fixtures/FPLNav/V7/Official")
            ?? bundle.url(forResource: "representative-v7", withExtension: "fplnav")
        return try Data(contentsOf: #require(url))
    }
}

private final class DebriefRouteFixtureLocator {}
