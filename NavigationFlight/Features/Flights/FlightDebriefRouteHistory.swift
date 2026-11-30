import Foundation

/// Planned evidence is independent of measured track and event correlation.
nonisolated struct FlightDebriefRouteHistory: Equatable, Sendable {
    enum Role: String, CaseIterable, Sendable {
        case original, bypassed, replacement, retained
    }

    struct Segment: Equatable, Sendable, Identifiable {
        let id: String
        let legID: UUID
        let role: Role
        let coordinates: [WGS84Coordinate]
        let sourceInterval: ClosedRange<Double>?
    }

    struct State: Equatable, Sendable {
        enum Phase: Equatable, Sendable { case original, armed, flying, rejoined, unavailable }
        let sequence: UInt64?
        let amendmentID: UUID?
        let phase: Phase
        let segments: [Segment]
        let stops: [PendingRouteAmendment.Stop]
    }

    struct Action: Equatable, Sendable, Identifiable {
        let id: UUID
        let sequence: UInt64
        let originalActionID: UUID?
        let undoActionIDs: [UUID]
    }

    let initial: State
    let states: [State]
    let actions: [Action]

    init(unavailable: Bool) {
        initial = State(sequence: nil, amendmentID: nil, phase: .unavailable, segments: [], stops: [])
        states = []
        actions = []
    }

    func state(at sequence: UInt64?) -> State {
        guard let sequence else { return initial }
        return states.last { ($0.sequence ?? 0) <= sequence } ?? initial
    }

    /// Uses the shared journal interpreter at accepted transaction boundaries.
    /// A selected root includes its atomic companions, but never a later Undo.
    init(recording: FlightRecordingReadSnapshot, plan: FlightPlan?) throws {
        let events = recording.events.sorted { $0.sequence < $1.sequence }
        // Legacy action-only fixtures may have sparse sequences. The shared
        // boundary validator is required only when amendment facts exist.
        let hasAmendment = events.contains {
            if case .pendingRouteAmendmentConfirmed = $0.payload { return true }
            return false
        }
        let journal = try hasAmendment ? RouteBoundaryJournalProjection(
            recordingID: recording.recording.id, events: events,
            schemaVersion: recording.recording.sourceSchemaVersion,
            originalLegIDs: recording.recording.flightPlanSnapshot.legIDs
        ) : nil
        actions = (journal?.routeHistory ?? []).map { event in
            let target: UUID? = if case .reachUndone(let id) = event.payload { id } else { nil }
            let undos = (journal?.routeHistory ?? []).compactMap { other -> UUID? in
                if case .reachUndone(let id) = other.payload, id == event.id { return other.id }
                return nil
            }
            return Action(id: event.id, sequence: event.sequence, originalActionID: target, undoActionIDs: undos)
        }
        guard let plan, plan.legs.map(\.id) == recording.recording.flightPlanSnapshot.legIDs else {
            initial = State(sequence: nil, amendmentID: nil, phase: .unavailable, segments: [], stops: [])
            states = []
            return
        }
        let original = plan.legs.map {
            Segment(id: $0.id.uuidString, legID: $0.id, role: .original,
                    coordinates: [$0.departure.position, $0.arrival.position], sourceInterval: 0...1)
        }
        initial = State(sequence: nil, amendmentID: nil, phase: .original, segments: original, stops: [])
        guard let journal else {
            states = []
            return
        }
        var projected: [State] = []
        for event in journal.routeHistory {
            let groupEnd = journal.transactionEndSequences[event.id] ?? event.sequence
            let prefix = events.filter { $0.sequence <= groupEnd }
            let selected = try RouteBoundaryJournalProjection(
                recordingID: recording.recording.id, events: prefix,
                schemaVersion: recording.recording.sourceSchemaVersion, originalLegIDs: plan.legs.map(\.id)
            )
            let accepted = prefix.last { fact in
                guard !selected.suppressedEventIDs.contains(fact.id) else { return false }
                return switch fact.payload {
                case .pendingRouteAmendmentConfirmed, .pendingRouteAmendmentReplaced: true
                default: false
                }
            }
            let amendment: PendingRouteAmendment? = switch accepted?.payload {
            case .pendingRouteAmendmentConfirmed(let value), .pendingRouteAmendmentReplaced(_, let value): value
            default: nil
            }
            guard let amendment,
                  selected.pendingAmendmentID == amendment.id
                    || selected.groups.values.contains(where: {
                        $0.amendmentID == amendment.id && !selected.suppressedEventIDs.contains($0.root.id)
                    }) else {
                projected.append(State(sequence: event.sequence, amendmentID: nil, phase: .original,
                                       segments: original, stops: []))
                continue
            }
            let phase: State.Phase = selected.pendingAmendmentID != nil ? .armed
                : selected.awaitingRejoinID != nil ? .flying : .rejoined
            projected.append(try Self.makeState(amendment, sequence: event.sequence, phase: phase, plan: plan))
        }
        states = projected
    }

    private static func makeState(_ amendment: PendingRouteAmendment, sequence: UInt64,
                                  phase: State.Phase, plan: FlightPlan) throws -> State {
        let departure = amendment.departure
        let rejoin = amendment.rejoin
        let invalid = PendingRouteAmendment.Validation.invalidGeometry
        guard plan.legs.indices.contains(departure.legIndex), plan.legs.indices.contains(rejoin.legIndex),
              plan.legs[departure.legIndex].id == departure.legID,
              plan.legs[rejoin.legIndex].id == rejoin.legID,
              (0...1).contains(departure.fraction), (0...1).contains(rejoin.fraction),
              (departure.legIndex, departure.fraction) < (rejoin.legIndex, rejoin.fraction),
              !amendment.replacementLegs.isEmpty,
              amendment.replacementLegs.allSatisfy(\.isValid),
              Set(amendment.replacementLegs.map(\.id)).count == amendment.replacementLegs.count,
              Set(amendment.replacementLegs.map(\.id)).isDisjoint(with: plan.legs.map(\.id)),
              amendment.replacementLegs.allSatisfy({ !near(position($0.from), position($0.to)) }),
              zip(amendment.replacementLegs, amendment.replacementLegs.dropFirst()).allSatisfy({ $0.to == $1.from })
        else { throw invalid }
        var segments: [Segment] = []
        for (index, leg) in plan.legs.enumerated() {
            let start = index < departure.legIndex ? 1 : index == departure.legIndex ? departure.fraction : 0
            let end = index > rejoin.legIndex ? 0 : index == rejoin.legIndex ? rejoin.fraction : 1
            func append(_ role: Role, _ lower: Double, _ upper: Double) {
                guard upper > lower else { return }
                let legID = role == .retained && index == rejoin.legIndex && rejoin.fraction > 0 && rejoin.fraction < 1
                    ? amendment.id : leg.id
                segments.append(Segment(id: "\(legID)-\(role.rawValue)", legID: legID, role: role,
                    coordinates: [coordinate(on: leg, fraction: lower), coordinate(on: leg, fraction: upper)],
                    sourceInterval: lower...upper))
            }
            append(.original, 0, start)
            append(.bypassed, start, end)
            append(.retained, end, 1)
        }
        for leg in amendment.replacementLegs {
            segments.append(Segment(id: leg.id.uuidString, legID: leg.id, role: .replacement,
                                    coordinates: [position(leg.from), position(leg.to)], sourceInterval: nil))
        }
        guard let first = amendment.replacementLegs.first?.from, let last = amendment.replacementLegs.last?.to,
              near(position(first), coordinate(on: plan.legs[departure.legIndex], fraction: departure.fraction)),
              near(position(last), coordinate(on: plan.legs[rejoin.legIndex], fraction: rejoin.fraction))
        else { throw invalid }
        return State(sequence: sequence, amendmentID: amendment.id, phase: phase, segments: segments,
                     stops: [first] + amendment.replacementLegs.map(\.to))
    }

    private static func position(_ stop: PendingRouteAmendment.Stop) -> WGS84Coordinate {
        .init(latitudeDegrees: stop.latitude, longitudeDegrees: stop.longitude)
    }

    private static func near(_ lhs: WGS84Coordinate, _ rhs: WGS84Coordinate) -> Bool {
        abs(lhs.latitudeDegrees - rhs.latitudeDegrees) < 0.000_001
            && abs(RouteAmendmentRoute.longitudeDelta(lhs.longitudeDegrees, rhs.longitudeDegrees)) < 0.000_001
    }

    private static func coordinate(on leg: NavigationLeg, fraction: Double) -> WGS84Coordinate {
        if fraction == 0 { return leg.departure.position }
        if fraction == 1 { return leg.arrival.position }
        let from = leg.departure.position
        let to = leg.arrival.position
        let y = RouteAmendmentRoute.mercatorY(from.latitudeDegrees)
            + (RouteAmendmentRoute.mercatorY(to.latitudeDegrees) - RouteAmendmentRoute.mercatorY(from.latitudeDegrees)) * fraction
        return .init(latitudeDegrees: atan(sinh(y)) * 180 / .pi,
                     longitudeDegrees: RouteAmendmentRoute.longitudeDelta(0, from.longitudeDegrees
                        + RouteAmendmentRoute.longitudeDelta(from.longitudeDegrees, to.longitudeDegrees) * fraction))
    }
}
