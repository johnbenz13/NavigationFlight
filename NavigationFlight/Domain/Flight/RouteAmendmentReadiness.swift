import Foundation

/// Preparation admission, independent of editor steps and captured input mode.
/// Flight revalidates the same route again at durable command admission.
struct RouteAmendmentReadiness: Equatable {
    let missingReason: String?
    var isReady: Bool { missingReason == nil }

    static func project(draft: RouteAmendmentDraft, route: RouteAmendmentRoute) -> Self {
        guard let departure = draft.departure else {
            return .init(missingReason: String(localized: "Choose a departure"))
        }
        guard draft.departureInvalidation == nil, !draft.isUpdatingDeparture,
              route.contains(departure), departure.fraction > 0,
              route.precedes(route.firstAvailable, departure) else {
            return .init(missingReason: String(localized: "Choose an eligible departure"))
        }
        guard let rejoin = draft.rejoin, route.contains(rejoin), route.precedes(departure, rejoin) else {
            return .init(missingReason: String(localized: "Choose a forward return point"))
        }
        let legs = draft.reviewLegs(on: route)
        guard !legs.isEmpty, legs.allSatisfy({ !route.sameLocation($0.from, $0.to) }) else {
            return .init(missingReason: String(localized: "Keep consecutive points distinct"))
        }
        for (index, leg) in legs.enumerated() {
            let entry = draft.editor?.id == leg.id ? draft.editor?.entry : leg.entry
            if let entry, entry.magneticHeading != nil, entry.durationSeconds != nil, entry.values == nil {
                return .init(missingReason: String(localized: "Check optional cues for leg \(index + 1)"))
            } else if entry?.values == nil {
                return .init(missingReason: String(localized: "Complete heading and leg time for leg \(index + 1)"))
            }
        }
        if departure.fraction < 1,
           route.originalLeg(departure.legID)?.durationSeconds.map({ $0 > 0 }) != true {
            return .init(missingReason: String(localized: "Departure needs a usable original leg time"))
        }
        return .init(missingReason: nil)
    }
}
