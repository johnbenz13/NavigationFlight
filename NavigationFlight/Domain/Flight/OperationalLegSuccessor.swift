import Foundation

/// The next route occurrence, including an Armed departure not yet activated.
/// This is a read-only projection; it never starts timing or composes another Flight.
struct OperationalLegSuccessor: Equatable, Sendable {
    enum Reference: Equatable, Sendable {
        case source(id: UUID, index: Int)
        case replacement(id: UUID, index: Int)
    }

    let reference: Reference
    let operationalIndex: Int

    var id: UUID {
        switch reference {
        case .source(let id, _), .replacement(let id, _): id
        }
    }

    static func project(_ flight: Flight) -> Self? {
        guard flight.legState != .completed else { return nil }
        let next = flight.activeLegIndex + 1
        if let pending = flight.pendingRouteAmendment,
           pending.blocksArrival(at: flight.activeLegIndex),
           let first = pending.replacementLegs.first {
            return .init(reference: .replacement(id: first.id, index: 0), operationalIndex: next)
        }
        if let activation = flight.activatedRouteAmendment,
           (activation.replacementStartIndex..<activation.retainedStartIndex).contains(next) {
            let index = next - activation.replacementStartIndex
            let leg = activation.amendment.replacementLegs[index]
            return .init(reference: .replacement(id: leg.id, index: index), operationalIndex: next)
        }
        guard let source = flight.sourceLegIndex(at: next), flight.legIDs.indices.contains(next) else { return nil }
        return .init(reference: .source(id: flight.legIDs[next], index: source), operationalIndex: next)
    }
}
