import Foundation

/// One interpretation of immutable route groups and their compensating links.
/// Original facts remain in the journal; replay omits every effect of an undone group.
nonisolated struct RouteBoundaryJournalProjection: Sendable {
    struct Group: Sendable {
        let root: RecordedFlightEvent
        let events: [RecordedFlightEvent]
        let amendmentID: UUID
        let isScheduled: Bool
    }

    let groups: [UUID: Group]
    /// Atomic transaction boundary for every root and companion (including legacy confirmation and bundled cancellation).
    let transactionEndSequences: [UUID: UInt64]
    let suppressedEventIDs: Set<UUID>
    let pendingAmendmentID: UUID?
    let awaitingRejoinID: UUID?
    let greatestAmendmentSequence: UInt64?
    let legitimateLegIDsBySequence: [UInt64: Set<UUID>]
    let routeHistory: [RecordedFlightEvent]

    init(recordingID: UUID, events: [RecordedFlightEvent], schemaVersion: Int,
         originalLegIDs: [UUID] = [], progression: AppPreferences.Progression? = nil) throws {
        let invalid = FlightRecordingStoreError.invalidEventSequence(id: recordingID)
        guard Set(events.map(\.id)).count == events.count,
              events.enumerated().allSatisfy({ $0.element.sequence == UInt64($0.offset) }) else { throw invalid }
        for event in events where event.reachUndoWindow != nil {
            guard schemaVersion >= 6, case .reachUndone = event.payload else { throw invalid }
        }
        let hasAmendment = events.contains {
            if case .pendingRouteAmendmentConfirmed = $0.payload { return true }
            return false
        }
        if !hasAmendment {
            guard events.allSatisfy({ $0.reachUndoWindow == nil }) else { throw invalid }
            groups = [:]
            transactionEndSequences = [:]
            suppressedEventIDs = Set(events.compactMap {
                if case .reachUndone(let target) = $0.payload { return target }
                return nil
            })
            pendingAmendmentID = nil
            awaitingRejoinID = nil
            greatestAmendmentSequence = nil
            routeHistory = []
            legitimateLegIDsBySequence = Dictionary(uniqueKeysWithValues: events.map {
                ($0.sequence, Set(originalLegIDs))
            })
            return
        }
        var groups: [UUID: Group] = [:]
        var transactionEnds: [UUID: UInt64] = [:]
        var companions = Set<UUID>()
        var knownLegIDs = Set(originalLegIDs)
        var identities: [UInt64: Set<UUID>] = [:]
        var amendmentSequence: UInt64?

        for (index, event) in events.enumerated() {
            switch event.payload {
            case .pendingRouteAmendmentConfirmed(let amendment), .pendingRouteAmendmentReplaced(_, let amendment):
                knownLegIDs.formUnion(amendment.replacementLegs.map(\.id))
                amendmentSequence = event.sequence
            case .pendingRouteAmendmentCancelled:
                amendmentSequence = event.sequence
                if case .pendingRouteAmendmentCancelled(let amendmentID, let report?, let reachID?) = event.payload {
                    guard report.amendmentID == amendmentID else { throw invalid }
                    var expectedCompanion: RecordedFlightEventPayload?
                    if let legIndex = originalLegIDs.firstIndex(of: report.legID) {
                        if legIndex + 1 == originalLegIDs.count {
                            expectedCompanion = .finalWaypointReached(legID: report.legID)
                        } else if progression == .automatic {
                            expectedCompanion = .automaticNextLegTransition(fromLegID: report.legID,
                                                                          toLegID: originalLegIDs[legIndex + 1])
                        }
                    }
                    let hasCompanion = expectedCompanion != nil || (progression == nil && events.indices.contains(index + 2) && {
                        switch events[index + 2].payload {
                        case .automaticNextLegTransition, .finalWaypointReached: true
                        default: false
                        }
                    }())
                    let entries = Array(events.dropFirst(index).prefix(hasCompanion ? 3 : 2))
                    try FlightRouteTransaction(recordingID: recordingID, expectedSequence: event.sequence, events: entries).validate()
                    guard entries.count >= 2, entries[1].id == reachID,
                          expectedCompanion == nil || entries.last?.payload == expectedCompanion else { throw invalid }
                    if let end = entries.last?.sequence {
                        for entry in entries { transactionEnds[entry.id] = end }
                    }
                } else if case .pendingRouteAmendmentCancelled(_, nil, nil) = event.payload {
                    break
                } else { throw invalid }
            case .routeAmendmentActivated(let departure):
                let immediate = index > 0 && {
                    if case .pendingRouteAmendmentConfirmed(let amendment) = events[index - 1].payload {
                        return amendment.id == departure.amendmentID && amendment.startsImmediately == true
                    }
                    return false
                }()
                let count = RecordedFlightEventPayload.routeActivationCompanions(departure, immediate: immediate).count
                let start = immediate ? index - 1 : index
                guard index + count < events.count else { throw invalid }
                let entries = Array(events[start...(index + count)])
                try FlightRouteTransaction(recordingID: recordingID, expectedSequence: entries[0].sequence,
                                           events: entries).validate()
                groups[event.id] = Group(root: event, events: entries, amendmentID: departure.amendmentID,
                                         isScheduled: !immediate)
                if let end = entries.last?.sequence {
                    for entry in entries { transactionEnds[entry.id] = end }
                }
                companions.formUnion(events.dropFirst(index + 1).prefix(count).map(\.id))
                amendmentSequence = event.sequence
            case .routeAmendmentRejoined(let rejoin):
                if let retainedLegID = rejoin.retainedLegID { knownLegIDs.insert(retainedLegID) }
                let count = RecordedFlightEventPayload.rejoinCompanions(rejoin).count
                guard index + count < events.count else { throw invalid }
                let entries = Array(events[index...(index + count)])
                try FlightRouteTransaction(recordingID: recordingID, expectedSequence: event.sequence,
                                           events: entries).validate()
                groups[event.id] = Group(root: event, events: entries, amendmentID: rejoin.amendmentID,
                                         isScheduled: true)
                if let end = entries.last?.sequence {
                    for entry in entries { transactionEnds[entry.id] = end }
                }
                companions.formUnion(entries.dropFirst().map(\.id))
                amendmentSequence = event.sequence
            default: break
            }
            identities[event.sequence] = knownLegIDs
        }

        var eligible: RecordedFlightEvent?
        var suppressed = Set<UUID>()
        var linkedCancellations: [UUID: UUID] = [:]
        for event in events {
            if companions.contains(event.id) { continue }
            switch event.payload {
            case .routeAmendmentActivated, .routeAmendmentRejoined:
                eligible = groups[event.id]?.isScheduled == true ? event : nil
            case .waypointReached, .identificationPointReached:
                eligible = event
            case .pendingRouteAmendmentCancelled(_, _?, let reachID?):
                linkedCancellations[reachID] = event.id
                eligible = nil
            case .reachUndone(let target):
                guard let original = eligible, original.id == target, !suppressed.contains(target) else { throw invalid }
                if let group = groups[target] {
                    guard schemaVersion >= 5, group.isScheduled, event.origin == .pilot,
                          let context = event.cockpitContext,
                          context.flightID == original.cockpitContext?.flightID,
                          event.occurredAt >= original.occurredAt,
                          event.elapsed >= original.elapsed else { throw invalid }
                    if let window = event.reachUndoWindow {
                        guard schemaVersion >= 6, window.availableAt >= original.occurredAt,
                              window.contains(event.occurredAt),
                              event.elapsed - original.elapsed < .seconds(window.expiresAt.timeIntervalSince(original.occurredAt)) else { throw invalid }
                    } else {
                        // Existing recordings retain their original strict 20-second contract.
                        guard event.occurredAt < original.occurredAt.addingTimeInterval(20),
                              event.elapsed - original.elapsed < .seconds(20) else { throw invalid }
                    }
                    suppressed.formUnion(group.events.map(\.id))
                    amendmentSequence = max(amendmentSequence ?? event.sequence, event.sequence)
                } else {
                    guard event.reachUndoWindow == nil else { throw invalid }
                    suppressed.insert(target)
                    if let cancellation = linkedCancellations[target] { suppressed.insert(cancellation) }
                }
                eligible = nil
            case .legStarted, .destinationIdentified, .amendmentDepartureIdentified,
                 .etaRevised, .headingRevised, .navigationCompleted,
                 .pendingRouteAmendmentConfirmed, .pendingRouteAmendmentReplaced,
                 .pendingRouteAmendmentCancelled:
                eligible = nil
            default: break
            }
        }

        var pending: UUID?
        var awaiting: UUID?
        var activated: UUID?
        for event in events where !suppressed.contains(event.id) {
            switch event.payload {
            case .pendingRouteAmendmentConfirmed(let amendment):
                guard pending == nil, activated == nil else { throw invalid }
                pending = amendment.id
            case .pendingRouteAmendmentReplaced(let previous, let amendment):
                guard pending == previous, activated == nil else { throw invalid }
                pending = amendment.id
            case .pendingRouteAmendmentCancelled(let previous, _, _):
                guard pending == previous else { throw invalid }
                pending = nil
            case .routeAmendmentActivated(let departure):
                guard pending == departure.amendmentID, activated == nil else { throw invalid }
                pending = nil
                awaiting = departure.amendmentID
                activated = departure.amendmentID
            case .routeAmendmentRejoined(let rejoin):
                guard awaiting == rejoin.amendmentID else { throw invalid }
                awaiting = nil
            default: break
            }
        }
        self.groups = groups
        transactionEndSequences = transactionEnds
        suppressedEventIDs = suppressed
        pendingAmendmentID = pending
        awaitingRejoinID = awaiting
        greatestAmendmentSequence = amendmentSequence
        legitimateLegIDsBySequence = identities
        routeHistory = events.filter {
            switch $0.payload {
            case .pendingRouteAmendmentConfirmed, .pendingRouteAmendmentReplaced,
                 .pendingRouteAmendmentCancelled, .routeAmendmentActivated, .routeAmendmentRejoined: true
            case .waypointReached: linkedCancellations[$0.id] != nil
            case .reachUndone(let target): groups[target] != nil || linkedCancellations[target] != nil
            default: false
            }
        }
    }
}
