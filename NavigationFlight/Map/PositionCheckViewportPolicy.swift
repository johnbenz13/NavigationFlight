import Foundation
import CoreGraphics

/// Evaluates projected geometry only. The projection adapter must never mutate
/// the live camera. Recovery endpoints and uncertainty are deliberately absent.
enum PositionCheckViewportPolicy {
    enum Result: Equatable {
        case unchanged
        case zoomOut(Double)
        case deferredLayout
        case cannotFit
    }

    struct Projection {
        let marker: CGRect
        let exclusions: [CGRect]
    }

    static let margin: CGFloat = 12
    static let zoomPrecision = 0.005

    static func fits(_ projection: Projection, in viewport: CGRect) -> Bool {
        let marker = projection.marker.insetBy(dx: -margin, dy: -margin)
        return marker.minX.isFinite && marker.minY.isFinite
            && viewport.contains(marker)
            && !projection.exclusions.contains { $0.intersects(marker) }
    }

    static func evaluate(
        currentZoom: Double,
        minimumZoom: Double,
        viewport: CGRect,
        project: (Double) -> Projection
    ) -> Result {
        guard viewport.width > 2 * margin, viewport.height > 2 * margin else { return .deferredLayout }
        guard currentZoom.isFinite, minimumZoom.isFinite, minimumZoom <= currentZoom else { return .cannotFit }
        if fits(project(currentZoom), in: viewport) { return .unchanged }

        // Scan from tightest to widest before refinement. Visibility need not be
        // monotonic: a marker can enter the chart, cross a card, then emerge.
        // Sampling below the accepted 0.01 zoom resolution retains those islands.
        var tighter = currentZoom
        while tighter > minimumZoom {
            let wider = max(minimumZoom, tighter - zoomPrecision)
            if fits(project(wider), in: viewport) {
                var fit = wider
                var miss = tighter
                for _ in 0..<12 {
                    let middle = (fit + miss) / 2
                    if fits(project(middle), in: viewport) { fit = middle } else { miss = middle }
                }
                return .zoomOut(fit)
            }
            tighter = wider
        }
        return .cannotFit
    }
}
