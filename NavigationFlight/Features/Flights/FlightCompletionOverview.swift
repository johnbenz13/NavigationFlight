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
            let view = MLNAnnotationView(annotation: annotation, reuseIdentifier: nil)
            let label = UILabel()
            let title = annotation.title ?? nil
            label.text = mapView.bounds.width < 600 ? title?.components(separatedBy: " · ").last : title
            label.font = .preferredFont(forTextStyle: .footnote)
            label.textColor = .label
            label.backgroundColor = .systemBackground
            label.textAlignment = .center
            label.layer.cornerRadius = 8
            label.clipsToBounds = true
            label.sizeToFit()
            label.frame.size.width = min(label.frame.width + 16, mapView.bounds.width * 0.45)
            label.frame.size.height += 12
            let marker = UIView(frame: .init(x: 0, y: (label.frame.height - 12) / 2, width: 12, height: 12))
            marker.backgroundColor = .systemBackground
            marker.layer.cornerRadius = 6
            marker.layer.borderWidth = 2
            marker.layer.borderColor = UIColor.label.cgColor
            label.frame.origin.x = 18
            view.frame = .init(x: 0, y: 0, width: label.frame.maxX, height: label.frame.height)
            view.centerOffset = .init(dx: view.frame.width / 2 - 6, dy: 0)
            view.addSubview(marker)
            view.addSubview(label)
            return view
        }

        func mapViewDidFinishRenderingFrame(_ mapView: MLNMapView, fullyRendered: Bool) {
            fit(mapView)
            guard fullyRendered, installed, mapView.window != nil, !reportedReady,
                  fittedSize == mapView.bounds.size else { return }
            reportedReady = true
            onReady()
        }

        func fit(_ mapView: MLNMapView) {
            guard installed, mapView.bounds.width > 0, mapView.bounds.height > 0,
                  fittedSize != mapView.bounds.size else { return }
            let points = summary.plannedRoute + summary.trackSegments.flatMap { $0.samples.map(\.coordinate) }
            let coordinates = points.map { CLLocationCoordinate2D(latitude: $0.latitudeDegrees, longitude: $0.longitudeDegrees) }
            guard !coordinates.isEmpty else { return }
            mapView.setVisibleCoordinates(coordinates, count: UInt(coordinates.count),
                edgePadding: UIEdgeInsets(top: 44, left: 36, bottom: 44, right: 36), animated: false)
            let isResize = fittedSize != .zero
            fittedSize = mapView.bounds.size
            // MapLibre retains annotation views across window resizing. Recreate
            // them at the new width so labels remain visible and use compact text.
            if isResize, let annotations = mapView.annotations, !annotations.isEmpty {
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
