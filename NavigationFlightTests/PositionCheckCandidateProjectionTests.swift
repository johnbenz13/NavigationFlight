import Foundation
import MapLibre
import Testing
import UIKit
@testable import NavigationFlight

@MainActor
@Suite(.serialized)
struct PositionCheckCandidateProjectionTests {
    @Test(arguments: [0.0, 24.0, 45.0])
    func actualSDKProjectionAndMinimumZoom(pitch: Double) async throws {
        let resources = BundledAviationMapResourceProvider()
        let map = MLNMapView(frame: CGRect(x: 0, y: 0, width: 834, height: 790), styleURL: resources.styleURL())
        map.automaticallyAdjustsContentInset = false
        for _ in 0..<100 where map.style == nil { try await Task.sleep(for: .milliseconds(20)) }
        let style = try #require(map.style)
        let icon = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
        }
        style.setImage(icon, forName: "position-check-aircraft")
        map.contentInset = .init(top: 7, left: 11, bottom: 13, right: 17)
        map.setCenter(.init(latitude: 32.16, longitude: 34.8), zoomLevel: 10.5, animated: false)
        let camera = map.camera
        camera.pitch = pitch
        camera.heading = 79
        map.setCamera(camera, withDuration: 0, animationTimingFunction: nil,
                      edgePadding: .init(top: 31, left: 47, bottom: 59, right: 71), completionHandler: nil)
        let host = UIViewController()
        host.view.addSubview(map)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = map.bounds
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        let original = map.camera
        let originalZoom = map.zoomLevel
        let originalInsets = map.cameraEdgeInsets
        let fix = map.convert(CGPoint(x: 1100, y: 430), toCoordinateFrom: map)
        let overlay = GPSDisclosureOverlay(projection: PositionCheckProjection(sample: AircraftLocationSample(
            coordinate: .init(latitudeDegrees: fix.latitude, longitudeDegrees: fix.longitude),
            observedAt: .now, horizontalAccuracyMeters: 500,
            trueCourseDegrees: 124, courseAccuracyDegrees: 2, groundSpeedMetersPerSecond: 40, speedAccuracyMetersPerSecond: 1)))
        let feature = MLNPointFeature()
        feature.coordinate = fix
        let source = MLNShapeSource(identifier: "sdk-marker", shape: feature, options: nil)
        style.addSource(source)
        let halo = MLNCircleStyleLayer(identifier: "sdk-halo", source: source)
        halo.circleRadius = NSExpression(forConstantValue: 24)
        halo.circleStrokeWidth = NSExpression(forConstantValue: 1.5)
        style.addLayer(halo)
        let symbol = MLNSymbolStyleLayer(identifier: "sdk-symbol", source: source)
        symbol.iconImageName = NSExpression(forConstantValue: "position-check-aircraft")
        symbol.iconRotation = NSExpression(forConstantValue: 124)
        symbol.iconRotationAlignment = NSExpression(forConstantValue: "map")
        symbol.iconAllowsOverlap = NSExpression(forConstantValue: true)
        style.addLayer(symbol)
        let adapter = PositionCheckCandidateProjection(map: map, overlay: overlay,
            exclusions: [CGRect(x: 20, y: 80, width: 284, height: 100)], callouts: [])
        let before = adapter.project(originalZoom)
        #expect(abs(before.marker.midX - 1100) < 1)
        #expect(abs(before.marker.midY - 430) < 1)
        let result = PositionCheckViewportPolicy.evaluate(currentZoom: originalZoom, minimumZoom: map.minimumZoomLevel,
            viewport: map.bounds, project: adapter.project)
        guard case .zoomOut(let zoom) = result else { Issue.record("Expected feasible zoom-out: \(result)"); return }
        #expect(PositionCheckViewportPolicy.fits(adapter.project(zoom), in: map.bounds))
        #expect(!PositionCheckViewportPolicy.fits(adapter.project(zoom + 0.01), in: map.bounds))
        #expect(map.zoomLevel == originalZoom)
        #expect(map.camera == original)
        #expect(map.cameraEdgeInsets == originalInsets)
        let candidate = adapter.camera(at: zoom)
        #expect(candidate.centerCoordinate.latitude == original.centerCoordinate.latitude)
        #expect(candidate.centerCoordinate.longitude == original.centerCoordinate.longitude)
        #expect(candidate.pitch == original.pitch)
        #expect(candidate.heading == original.heading)
        let padding = UIEdgeInsets(top: originalInsets.top - map.contentInset.top, left: originalInsets.left - map.contentInset.left,
            bottom: originalInsets.bottom - map.contentInset.bottom, right: originalInsets.right - map.contentInset.right)
        map.setCamera(candidate, withDuration: 0, animationTimingFunction: nil, edgePadding: padding, completionHandler: nil)
        let actual = map.convert(fix, toPointTo: map)
        let predicted = adapter.project(zoom).marker
        #expect(abs(actual.x - predicted.midX) < 1)
        #expect(abs(actual.y - predicted.midY) < 1)
        #expect(abs(map.zoomLevel - zoom) < 0.01)
        #expect(map.cameraEdgeInsets == originalInsets)
        for _ in 0..<100 where map.visibleFeatures(at: actual, styleLayerIdentifiers: ["sdk-halo"]).isEmpty {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(map.cameraEdgeInsets == originalInsets)
        #expect(!map.visibleFeatures(at: actual, styleLayerIdentifiers: ["sdk-halo"]).isEmpty)
        // Query the SDK's actual rendered-feature envelope, not the policy's
        // projection arithmetic. Include both the pitched icon and scaled halo.
        func hasMarker(_ rect: CGRect) -> Bool {
            !map.visibleFeatures(in: rect, styleLayerIdentifiers: ["sdk-halo", "sdk-symbol"]).isEmpty
        }
        func boundary(horizontal: Bool, lower: Bool) -> Double {
            var low = 0.0
            var high = horizontal ? map.bounds.width : map.bounds.height
            for _ in 0..<14 {
                let middle = (low + high) / 2
                let rect: CGRect
                if horizontal {
                    rect = lower ? CGRect(x: 0, y: 0, width: middle, height: map.bounds.height)
                        : CGRect(x: middle, y: 0, width: map.bounds.width - middle, height: map.bounds.height)
                } else {
                    rect = lower ? CGRect(x: 0, y: 0, width: map.bounds.width, height: middle)
                        : CGRect(x: 0, y: middle, width: map.bounds.width, height: map.bounds.height - middle)
                }
                if hasMarker(rect) == lower { high = middle } else { low = middle }
            }
            return (low + high) / 2
        }
        let rendered = CGRect(x: boundary(horizontal: true, lower: true), y: boundary(horizontal: false, lower: true),
            width: 0, height: 0)
        let maxX = boundary(horizontal: true, lower: false)
        let maxY = boundary(horizontal: false, lower: false)
        print("SDK footprint pitch=\(pitch) predicted=\(predicted) actual=\(rendered.minX),\(rendered.minY),\(maxX),\(maxY) camera=\(map.camera) insets=\(map.cameraEdgeInsets)")
        #expect(abs(rendered.minX - predicted.minX) < 1)
        #expect(abs(rendered.minY - predicted.minY) < 1)
        #expect(abs(maxX - predicted.maxX) < 1)
        #expect(abs(maxY - predicted.maxY) < 1)
    }
}
