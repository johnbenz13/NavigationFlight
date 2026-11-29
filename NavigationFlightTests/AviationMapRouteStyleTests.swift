import Testing
import UIKit
@testable import NavigationFlight

@MainActor
struct AviationMapRouteStyleTests {
    @Test func replacementStaysSolidTealWhenActiveOrPreviewed() {
        let contextual = AviationMapRouteStyle(role: .replacement, isActive: false)
        let active = AviationMapRouteStyle(role: .replacement, isActive: true)
        #expect(contextual.color == UIColor(red: 0, green: 0.42, blue: 0.41, alpha: 1))
        #expect(active.color == contextual.color)
        #expect(!contextual.isDashed && !active.isDashed)
        #expect(!contextual.allowsPreviewAccent && !active.allowsPreviewAccent)
        #expect(contextual.width == 3.5)
        #expect(active.width == AviationMapVisualStyle.default.activeLegWidth)
    }

    @Test func bypassIsGreyDashedWithoutOperationalEmphasis() {
        let reference = AviationMapRouteStyle(role: .bypassed, isActive: false)
        let emphasized = AviationMapRouteStyle(role: .bypassed, isActive: true)
        #expect(reference == emphasized)
        #expect(reference.color == UIColor(red: 0.39, green: 0.41, blue: 0.43, alpha: 1))
        #expect(reference.isDashed && !reference.allowsPreviewAccent)
    }

    @Test func retainedRouteKeepsOrdinaryPreviewAndEmphasis() {
        let retained = AviationMapRouteStyle(role: .retained, isActive: false)
        let active = AviationMapRouteStyle(role: .retained, isActive: true)
        #expect(retained.color == RouteAmendmentMapOverlay.retainedColor)
        #expect(!retained.isDashed && retained.allowsPreviewAccent)
        #expect(active.width > retained.width)
    }
}
