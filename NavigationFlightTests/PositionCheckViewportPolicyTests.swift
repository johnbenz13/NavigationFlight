import CoreGraphics
import Foundation
import Testing
@testable import NavigationFlight

struct PositionCheckViewportPolicyTests {
    let viewport = CGRect(x: 0, y: 0, width: 400, height: 300)

    @Test func visibleDoesNotSearchOrSetCamera() {
        var candidates: [Double] = []
        let result = PositionCheckViewportPolicy.evaluate(currentZoom: 10, minimumZoom: 0, viewport: viewport) {
            candidates.append($0)
            return .init(marker: CGRect(x: 100, y: 100, width: 40, height: 40), exclusions: [])
        }
        #expect(result == .unchanged)
        #expect(candidates == [10])
    }

    @Test func minimumZoomOutAndStationaryFix() throws {
        let project: (Double) -> PositionCheckViewportPolicy.Projection = { zoom in
            .init(marker: CGRect(x: 200 + 200 * pow(2, zoom - 10), y: 130, width: 40, height: 40), exclusions: [])
        }
        let result = PositionCheckViewportPolicy.evaluate(currentZoom: 10, minimumZoom: 0, viewport: viewport, project: project)
        guard case .zoomOut(let zoom) = result else { Issue.record("Expected zoom-out"); return }
        #expect(PositionCheckViewportPolicy.fits(project(zoom), in: viewport))
        #expect(!PositionCheckViewportPolicy.fits(project(zoom + 0.001), in: viewport))
        #expect(PositionCheckViewportPolicy.evaluate(currentZoom: zoom, minimumZoom: 0, viewport: viewport, project: project) == .unchanged)
        #expect(zoom < 10)
    }

    @Test func nonmonotonicOcclusionFindsFirstIsland() {
        let project: (Double) -> PositionCheckViewportPolicy.Projection = { zoom in
            .init(marker: CGRect(x: 20 + 20 * zoom, y: 100, width: 40, height: 40),
                  exclusions: [CGRect(x: 200, y: 0, width: 200, height: 300), CGRect(x: 0, y: 0, width: 100, height: 300)])
        }
        // Neither endpoint fits, but an unobscured interval exists between cards.
        let result = PositionCheckViewportPolicy.evaluate(currentZoom: 10, minimumZoom: 0, viewport: viewport, project: project)
        guard case .zoomOut(let zoom) = result else { Issue.record("Missed feasible interval"); return }
        #expect(zoom > 6.3 && zoom < 6.5)
        #expect(PositionCheckViewportPolicy.fits(project(zoom), in: viewport))
    }

    @Test func cannotFitAndDeferredLayout() {
        let project: (Double) -> PositionCheckViewportPolicy.Projection = { _ in
            .init(marker: CGRect(x: 180, y: 130, width: 40, height: 40), exclusions: [viewport])
        }
        #expect(PositionCheckViewportPolicy.evaluate(currentZoom: 10, minimumZoom: 0, viewport: viewport, project: project) == .cannotFit)
        #expect(PositionCheckViewportPolicy.evaluate(currentZoom: 10, minimumZoom: 0, viewport: .zero, project: project) == .deferredLayout)
    }

    @Test func laterFixCanOnlyWidenTheCamera() {
        func project(distance: Double, zoom: Double) -> PositionCheckViewportPolicy.Projection {
            .init(marker: CGRect(x: 200 + distance * pow(2, zoom - 10), y: 130, width: 40, height: 40), exclusions: [])
        }
        let first = PositionCheckViewportPolicy.evaluate(currentZoom: 10, minimumZoom: 0, viewport: viewport) {
            project(distance: 400, zoom: $0)
        }
        guard case .zoomOut(let zoom) = first else { Issue.record("Expected first zoom-out"); return }
        let further = PositionCheckViewportPolicy.evaluate(currentZoom: zoom, minimumZoom: 0, viewport: viewport) {
            project(distance: 800, zoom: $0)
        }
        guard case .zoomOut(let wider) = further else { Issue.record("Expected further zoom-out"); return }
        #expect(wider < zoom)
        let returning = PositionCheckViewportPolicy.evaluate(currentZoom: wider, minimumZoom: 0, viewport: viewport) {
            project(distance: 20, zoom: $0)
        }
        #expect(returning == .unchanged)
    }

    @Test func fullFootprintAndMargin() {
        let marker = CGRect(x: 11, y: 100, width: 56.57, height: 56.57)
        #expect(!PositionCheckViewportPolicy.fits(.init(marker: marker, exclusions: []), in: viewport))
        #expect(PositionCheckViewportPolicy.fits(.init(marker: marker.offsetBy(dx: 1, dy: 0), exclusions: []), in: viewport))
        #expect(!PositionCheckViewportPolicy.fits(.init(marker: marker.offsetBy(dx: 1, dy: 0),
            exclusions: [CGRect(x: 75, y: 100, width: 20, height: 100)]), in: viewport))
    }
}
