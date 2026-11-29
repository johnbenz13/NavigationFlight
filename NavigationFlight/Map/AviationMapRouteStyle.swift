import UIKit

/// Route meaning stays independent of active emphasis and next-leg focus.
struct AviationMapRouteStyle: Equatable {
    enum Role { case retained, replacement, bypassed }

    let color: UIColor
    let width: CGFloat
    let isDashed: Bool
    let allowsPreviewAccent: Bool

    init(role: Role, isActive: Bool) {
        switch role {
        case .retained:
            color = RouteAmendmentMapOverlay.retainedColor
        case .replacement:
            color = RouteAmendmentMapOverlay.proposedColor
        case .bypassed:
            color = RouteAmendmentMapOverlay.bypassedColor
        }
        width = isActive && role != .bypassed ? AviationMapVisualStyle.default.activeLegWidth : 3.5
        isDashed = role == .bypassed
        allowsPreviewAccent = role == .retained
    }
}
