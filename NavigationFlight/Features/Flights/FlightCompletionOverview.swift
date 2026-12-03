import MapLibre
import SwiftUI

/// Reuses the app's bundled chart provider and MapLibre rendering, without live location.
struct FlightCompletionOverview: UIViewRepresentable {
    let summary: FlightCompletionSummary
    let onReady: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(summary: summary, onReady: onReady) }

    func makeUIView(context: Context) -> MLNMapView {
        let resources = BundledAviationMapResourceProvider()
        let view = MLNMapView(frame: .zero, styleURL: resources.styleURL())
        view.delegate = context.coordinator
        view.logoView.isHidden = true
        view.attributionButton.isHidden = true
        view.isRotateEnabled = false
        view.isPitchEnabled = false
        view.showsUserLocation = false
        view.isAccessibilityElement = false
        return view
    }

    func updateUIView(_ view: MLNMapView, context: Context) {
        context.coordinator.fit(view)
    }

    final class Coordinator: NSObject, MLNMapViewDelegate {
        let summary: FlightCompletionSummary
        private var fittedSize = CGSize.zero
        private var installed = false
        private var reportedReady = false
        private let onReady: () -> Void

        init(summary: FlightCompletionSummary, onReady: @escaping () -> Void) {
            self.summary = summary
            self.onReady = onReady
        }

        func mapView(_ mapView: MLNMapView, didFinishLoading style: MLNStyle) {
            let resources = BundledAviationMapResourceProvider()
            if let chart = resources.chartURL(), let url = URL(string: "pmtiles://\(chart.absoluteString)") {
                let source = MLNRasterTileSource(identifier: "completion-chart", configurationURL: url, tileSize: 256)
                style.addSource(source)
                style.addLayer(MLNRasterStyleLayer(identifier: "completion-chart-layer", source: source))
            }
            addLines([summary.plannedRoute], id: "completion-planned", color: .systemBlue, dashed: true, style: style)
            addLines(summary.trackSegments.map { $0.samples.map(\.coordinate) },
                     id: "completion-track", color: .label, dashed: false, style: style)
            if let first = summary.plannedRoute.first {
                addEndpoint(first, title: "\(summary.plannedDeparture ?? "Unavailable") · Planned departure", on: mapView)
            }
            if let last = summary.plannedRoute.last {
                addEndpoint(last, title: "\(summary.plannedDestination ?? "Unavailable") · Planned destination", on: mapView)
            }
            installed = true
            fit(mapView)
        }

        func mapView(_ mapView: MLNMapView, viewFor annotation: MLNAnnotation) -> MLNAnnotationView? {
            Self.endpointView(title: annotation.title ?? nil, width: mapView.bounds.width, annotation: annotation)
        }

        static func endpointView(title: String?, width: CGFloat, annotation: MLNAnnotation? = nil) -> MLNAnnotationView {
            let view = MLNAnnotationView(annotation: annotation, reuseIdentifier: nil)
            let label = UILabel()
            label.text = width < 600 ? title?.components(separatedBy: " · ").last : title
            label.font = .preferredFont(forTextStyle: .footnote)
            label.textColor = .label
            label.backgroundColor = .systemBackground
            label.textAlignment = .center
            label.layer.cornerRadius = 8
            label.clipsToBounds = true
            label.numberOfLines = 0
            let textSize = label.sizeThatFits(.init(width: max(1, width * 0.45 - 16), height: .greatestFiniteMagnitude))
            label.frame.size = .init(width: ceil(textSize.width) + 16, height: ceil(textSize.height) + 12)
            // Center the complete label above its geographic marker. Symmetric
            // camera padding reserves these bounds for routes in any direction.
            let marker = UIView(frame: .init(x: (label.frame.width - 12) / 2,
                                             y: label.frame.height + 6, width: 12, height: 12))
            marker.backgroundColor = .systemBackground
            marker.layer.cornerRadius = 6
            marker.layer.borderWidth = 2
            marker.layer.borderColor = UIColor.label.cgColor
            view.frame = .init(x: 0, y: 0, width: label.frame.width, height: marker.frame.maxY)
            view.centerOffset = .init(dx: 0, dy: 6 - view.frame.height / 2)
            view.addSubview(marker)
            view.addSubview(label)
            return view
        }

        static func endpointPadding(titles: [String], width: CGFloat) -> UIEdgeInsets {
            let sizes = titles.map { endpointView(title: $0, width: width).bounds.size }
            let halfWidth = sizes.map { $0.width / 2 }.max() ?? 0
            let height = sizes.map(\.height).max() ?? 0
            return .init(top: max(44, height + 12), left: max(36, halfWidth + 18),
                         bottom: 44, right: max(36, halfWidth + 18))
        }

        func mapViewDidFinishRenderingFrame(_ mapView: MLNMapView, fullyRendered: Bool) {
            fit(mapView)
            guard fullyRendered, installed, mapView.window != nil, !reportedReady,
                  fittedSize == mapView.bounds.size else { return }
            // Readiness includes actual rendered annotation bounds, not just
            // loaded tiles. This also catches initial-layout clipping in UI tests.
            guard (mapView.annotations ?? []).allSatisfy({ annotation in
                guard let view = mapView.view(for: annotation) else { return false }
                return mapView.bounds.contains(view.convert(view.bounds, to: mapView))
            }) else { return }
            reportedReady = true
            onReady()
        }

        func fit(_ mapView: MLNMapView) {
            guard installed, mapView.bounds.width > 0, mapView.bounds.height > 0,
                  fittedSize != mapView.bounds.size else { return }
            let points = summary.plannedRoute + summary.trackSegments.flatMap { $0.samples.map(\.coordinate) }
            let coordinates = points.map { CLLocationCoordinate2D(latitude: $0.latitudeDegrees, longitude: $0.longitudeDegrees) }
            guard !coordinates.isEmpty else { return }
            let titles = (mapView.annotations ?? []).compactMap { $0.title ?? nil }
            mapView.setVisibleCoordinates(coordinates, count: UInt(coordinates.count),
                edgePadding: Self.endpointPadding(titles: titles, width: mapView.bounds.width), animated: false)
            fittedSize = mapView.bounds.size
            // Annotation views can be created before the map has a nonzero width.
            // Recreate them after every valid fit, including the first layout.
            if let annotations = mapView.annotations, !annotations.isEmpty {
                mapView.removeAnnotations(annotations)
                mapView.addAnnotations(annotations)
            }
        }

        private func addLines(_ paths: [[WGS84Coordinate]], id: String, color: UIColor, dashed: Bool, style: MLNStyle) {
            let lines = paths.filter { $0.count > 1 }.map { path -> MLNPolylineFeature in
                var coordinates = path.map { CLLocationCoordinate2D(latitude: $0.latitudeDegrees, longitude: $0.longitudeDegrees) }
                return MLNPolylineFeature(coordinates: &coordinates, count: UInt(coordinates.count))
            }
            guard !lines.isEmpty else { return }
            let source = MLNShapeSource(identifier: "\(id)-source", features: lines, options: nil)
            style.addSource(source)
            let layer = MLNLineStyleLayer(identifier: id, source: source)
            layer.lineColor = NSExpression(forConstantValue: color)
            layer.lineWidth = NSExpression(forConstantValue: 3)
            if dashed { layer.lineDashPattern = NSExpression(forConstantValue: [2, 2]) }
            style.addLayer(layer)
        }

        private func addEndpoint(_ point: WGS84Coordinate, title: String, on mapView: MLNMapView) {
            let annotation = MLNPointAnnotation()
            annotation.coordinate = .init(latitude: point.latitudeDegrees, longitude: point.longitudeDegrees)
            annotation.title = title
            mapView.addAnnotation(annotation)
        }
    }
}
