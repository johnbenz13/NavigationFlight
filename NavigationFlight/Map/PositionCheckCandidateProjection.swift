import MapLibre
import UIKit

/// One synchronous evaluation against one immutable map frame. Candidate cameras
/// preserve the SDK camera's look-at center, pitch, bearing and effective padding.
@MainActor
final class PositionCheckCandidateProjection {
    private let map: MLNMapView
    private let projection: MLNMapProjection
    private let original: MLNMapCamera
    private let zoom: Double
    private let insets: UIEdgeInsets
    private let coordinate: CLLocationCoordinate2D
    private let exclusions: [CGRect]
    private let callouts: [UIView]
    let markerSize: CGSize
    private let trueCourse: Double?

    init(map: MLNMapView, overlay: GPSDisclosureOverlay, exclusions: [CGRect], callouts: [UIView]) {
        self.map = map
        projection = MLNMapProjection(mapView: map)
        original = map.camera
        zoom = map.zoomLevel
        insets = map.cameraEdgeInsets
        coordinate = .init(latitude: overlay.coordinate.latitude, longitude: overlay.coordinate.longitude)
        self.callouts = callouts
        self.exclusions = exclusions + [map.compassView, map.logoView, map.attributionButton]
            .filter { !$0.isHidden && $0.alpha > 0 }.map { $0.convert($0.bounds, to: map) }
        switch overlay.marker {
        case .directional(let course):
            markerSize = map.style?.image(forName: "position-check-aircraft")?.size ?? .zero
            trueCourse = course
        case .neutral:
            markerSize = map.style?.image(forName: "position-check-neutral")?.size ?? .zero
            trueCourse = nil
        }
    }

    func camera(at candidateZoom: Double) -> MLNMapCamera {
        MLNMapCamera(lookingAtCenter: original.centerCoordinate,
            altitude: original.altitude * pow(2, zoom - candidateZoom),
            pitch: original.pitch, heading: original.heading)
    }

    func project(_ candidateZoom: Double) -> PositionCheckViewportPolicy.Projection {
        projection.setCamera(camera(at: candidateZoom), with: insets)
        let point = projection.convert(coordinate)
        let moving = callouts.compactMap { view -> CGRect? in
            guard let annotationView = view as? MLNAnnotationView,
                  let annotation = annotationView.annotation, !view.isHidden else { return nil }
            let current = map.convert(annotation.coordinate, toPointTo: map)
            let candidate = projection.convert(annotation.coordinate)
            return view.convert(view.bounds, to: map).offsetBy(dx: candidate.x - current.x, dy: candidate.y - current.y)
        }
        return .init(marker: markerBounds(at: point, zoom: candidateZoom), exclusions: exclusions + moving)
    }

    private func markerBounds(at point: CGPoint, zoom candidateZoom: Double) -> CGRect {
        let pitch = original.pitch * .pi / 180
        let center = projection.convert(original.centerCoordinate)
        // Recover camera distance in screen points from public SDK values. The
        // ground-plane perspective factor is d / clip.w, matching the pinned
        // circle and symbol shaders; asymmetric padding shifts the center above.
        let distance = camera(at: candidateZoom).altitude / (projection.metersPerPoint * cos(pitch))
        let scale = max(0.000001, 1 + (point.y - center.y) * tan(pitch) / distance)
        let haloDiameter = GPSDisclosureMapContract.visualHaloRadius * 2 * scale
        var bounds = CGRect(x: point.x - haloDiameter / 2, y: point.y - haloDiameter / 2,
                            width: haloDiameter, height: haloDiameter)
        if let trueCourse {
            let perspective = min(4, max(0, 0.5 + 0.5 / scale))
            let radiansPerPoint = projection.metersPerPoint / (6_378_137 * cos(original.centerCoordinate.latitude * .pi / 180))
            let angle = trueCourse * .pi / 180
            let mercatorY = log(tan(.pi / 4 + coordinate.latitude * .pi / 360))
            let corners = [-1.0, 1.0].flatMap { x in
                [-1.0, 1.0].map { y -> CGPoint in
                    let dx = x * markerSize.width / 2 * perspective
                    let dy = y * markerSize.height / 2 * perspective
                    let east = dx * cos(angle) - dy * sin(angle)
                    let south = dx * sin(angle) + dy * cos(angle)
                    let location = CLLocationCoordinate2D(
                        latitude: atan(sinh(mercatorY - south * radiansPerPoint)) * 180 / .pi,
                        longitude: coordinate.longitude + east * radiansPerPoint * 180 / .pi)
                    return projection.convert(location)
                }
            }
            for corner in corners {
                bounds = bounds.union(CGRect(x: corner.x, y: corner.y, width: 0.000001, height: 0.000001))
            }
        } else {
            let perspective = min(4, max(0, 0.5 + 0.5 * scale))
            let size = CGSize(width: markerSize.width * perspective, height: markerSize.height * perspective)
            bounds = bounds.union(CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2,
                                         width: size.width, height: size.height))
        }
        return bounds
    }

}
