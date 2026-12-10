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
        let rendering = SDKMarkerRenderingObserver()
        map.delegate = rendering
        map.automaticallyAdjustsContentInset = false
        for _ in 0..<100 where map.style == nil { try await Task.sleep(for: .milliseconds(20)) }
        let style = try #require(map.style)
        // Isolate the native marker's ink from chart labels and raster colors.
        for layer in style.layers { style.removeLayer(layer) }
        let background = MLNBackgroundStyleLayer(identifier: "sdk-background")
        background.backgroundColor = NSExpression(forConstantValue: UIColor.white)
        style.addLayer(background)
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
            observedAt: .now, horizontalAccuracyMeters: 50,
            trueCourseDegrees: 124, courseAccuracyDegrees: 2, groundSpeedMetersPerSecond: 40, speedAccuracyMetersPerSecond: 1)))
        let feature = MLNPointFeature()
        feature.coordinate = fix
        let source = MLNShapeSource(identifier: "sdk-marker", shape: feature, options: nil)
        style.addSource(source)
        let halo = MLNCircleStyleLayer(identifier: "sdk-halo", source: source)
        halo.circleColor = NSExpression(forConstantValue: UIColor.red)
        halo.circleStrokeColor = NSExpression(forConstantValue: UIColor.red)
        halo.circleRadius = NSExpression(forConstantValue: GPSDisclosureMapContract.visualHaloRadius)
        halo.circleStrokeWidth = NSExpression(forConstantValue: 0)
        style.addLayer(halo)
        let symbol = MLNSymbolStyleLayer(identifier: "sdk-symbol", source: source)
        symbol.iconImageName = NSExpression(forConstantValue: "position-check-aircraft")
        symbol.iconRotation = NSExpression(forConstantValue: 124)
        symbol.iconRotationAlignment = NSExpression(forConstantValue: "map")
        symbol.iconAllowsOverlap = NSExpression(forConstantValue: true)
        style.addLayer(symbol)
        let adapter = PositionCheckCandidateProjection(map: map, overlay: overlay,
            exclusions: [CGRect(x: 20, y: 80, width: 284, height: 100)], callouts: [])
        try #require(overlay.marker == .directional(trueCourseDegrees: 124))
        try #require(adapter.markerSize == CGSize(width: 40, height: 40))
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
        rendering.isIdle = false
        map.setCamera(candidate, withDuration: 0, animationTimingFunction: nil, edgePadding: padding, completionHandler: nil)
        let actual = map.convert(fix, toPointTo: map)
        let predicted = adapter.project(zoom).marker
        #expect(abs(actual.x - predicted.midX) < 1)
        #expect(abs(actual.y - predicted.midY) < 1)
        #expect(abs(map.zoomLevel - zoom) < 0.01)
        #expect(map.cameraEdgeInsets == originalInsets)
        let rendered = try await renderedMarkerBounds(on: map, around: actual, rendering: rendering)
        #expect(map.cameraEdgeInsets == originalInsets)
        print("SDK rendered footprint pitch=\(pitch) predicted=\(predicted) pixels=\(rendered.bounds)")
        Attachment.record(rendered.image, named: "SDK full marker pitch \(pitch)")
        #expect(abs(rendered.bounds.minX - predicted.minX) < 1)
        #expect(abs(rendered.bounds.minY - predicted.minY) < 1)
        #expect(abs(rendered.bounds.maxX - predicted.maxX) < 1)
        #expect(abs(rendered.bounds.maxY - predicted.maxY) < 1)
        // Verify the full 12-point margin with native pixels independently of
        // the projection, including the actual occluding guidance rectangle.
        let footprintWithMargin = rendered.bounds.insetBy(dx: -12, dy: -12)
        #expect(map.bounds.contains(footprintWithMargin))
        #expect(!adapter.project(zoom).exclusions.contains { $0.intersects(footprintWithMargin) })

        // Prove minimality against rendered ink too, not just projected math.
        rendering.isIdle = false
        map.setCamera(adapter.camera(at: zoom + 0.01), withDuration: 0,
                      animationTimingFunction: nil, edgePadding: padding, completionHandler: nil)
        let tighterPoint = map.convert(fix, toPointTo: map)
        let tighter = try await renderedMarkerBounds(on: map, around: tighterPoint, rendering: rendering)
        print("SDK tighter footprint pitch=\(pitch) zoom=\(zoom + 0.01) pixels=\(tighter.bounds)")
        Attachment.record(tighter.image, named: "SDK tighter marker pitch \(pitch)")
        #expect(!map.bounds.contains(tighter.bounds.insetBy(dx: -12, dy: -12)))
    }

    @Test("Packaged nose follows true course relative to a rotated map", arguments: [0.0, 90.0, 180.0, 270.0])
    func packagedSpriteRotation(course: Double) async throws {
        let map = MLNMapView(frame: CGRect(x: 0, y: 0, width: 300, height: 300),
            styleURL: BundledAviationMapResourceProvider().styleURL())
        let observer = SDKMarkerRenderingObserver()
        map.delegate = observer
        map.automaticallyAdjustsContentInset = false
        for _ in 0..<100 where map.style == nil { try await Task.sleep(for: .milliseconds(20)) }
        let style = try #require(map.style)
        for layer in style.layers { style.removeLayer(layer) }
        let background = MLNBackgroundStyleLayer(identifier: "white")
        background.backgroundColor = NSExpression(forConstantValue: UIColor.white)
        style.addLayer(background)
        let aircraft = try #require(UIImage(named: "PositionCheckAircraft"))
        style.setImage(aircraft, forName: "approved")
        let fix = CLLocationCoordinate2D(latitude: 32.1, longitude: 34.8)
        map.setCenter(fix, zoomLevel: 10, animated: false)
        map.direction = 37
        let feature = MLNPointFeature()
        feature.coordinate = fix
        let source = MLNShapeSource(identifier: "fix", shape: feature, options: nil)
        style.addSource(source)
        let layer = MLNSymbolStyleLayer(identifier: "plane", source: source)
        layer.iconImageName = NSExpression(forConstantValue: "approved")
        layer.iconRotation = NSExpression(forConstantValue: course)
        layer.iconRotationAlignment = NSExpression(forConstantValue: "map")
        layer.iconAllowsOverlap = NSExpression(forConstantValue: true)
        style.addLayer(layer)
        let host = UIViewController()
        host.view.addSubview(map)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = map.bounds
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        for _ in 0..<150 where !observer.isIdle { try await Task.sleep(for: .milliseconds(20)) }
        try #require(observer.isIdle)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let actual = UIGraphicsImageRenderer(bounds: map.bounds, format: format).image { _ in
            map.drawHierarchy(in: map.bounds, afterScreenUpdates: true)
        }
        let expected = UIGraphicsImageRenderer(bounds: map.bounds, format: format).image { context in
            UIColor.white.setFill()
            context.fill(map.bounds)
            context.cgContext.translateBy(x: 150, y: 150)
            context.cgContext.rotate(by: (course - map.direction) * .pi / 180)
            aircraft.draw(in: CGRect(x: -20, y: -20, width: 40, height: 40))
        }
        func pinkMask(_ image: UIImage) throws -> Set<Int> {
            let cg = try #require(image.cgImage)
            var bytes = [UInt8](repeating: 0, count: cg.width * cg.height * 4)
            try bytes.withUnsafeMutableBytes { buffer in
                let context = try #require(CGContext(data: buffer.baseAddress, width: cg.width, height: cg.height,
                    bitsPerComponent: 8, bytesPerRow: cg.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
                context.draw(cg, in: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
            }
            return Set(stride(from: 0, to: bytes.count, by: 4).filter {
                bytes[$0] > 200 && bytes[$0 + 1] < 90 && bytes[$0 + 2] > 50 && bytes[$0 + 2] < 140
            }.map { $0 / 4 })
        }
        let actualMask = try pinkMask(actual)
        let expectedMask = try pinkMask(expected)
        let overlap = Double(actualMask.intersection(expectedMask).count) / Double(max(1, actualMask.union(expectedMask).count))
        Attachment.record(actual, named: "Actual course \(course) bearing 37")
        Attachment.record(expected, named: "Expected course \(course) bearing 37")
        #expect(overlap > 0.75, "Native map rotation must match the nose-up vector rotated by true course minus map bearing: \(overlap)")
    }

    private func renderedMarkerBounds(
        on map: MLNMapView, around center: CGPoint, rendering: SDKMarkerRenderingObserver
    ) async throws -> (bounds: CGRect, image: UIImage) {
        // Idle means camera transitions, tile loads and symbol fades completed.
        // Waiting only for the halo lets a missing icon falsely pass this proof.
        for _ in 0..<150 where !rendering.isIdle { try await Task.sleep(for: .milliseconds(20)) }
        try #require(rendering.isIdle)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        var didDraw = false
        let image = UIGraphicsImageRenderer(bounds: map.bounds, format: format).image { _ in
            didDraw = map.drawHierarchy(in: map.bounds, afterScreenUpdates: true)
        }
        try #require(didDraw)
        let cgImage = try #require(image.cgImage)
        var rgba = [UInt8](repeating: 0, count: cgImage.width * cgImage.height * 4)
        try rgba.withUnsafeMutableBytes { buffer in
            let context = try #require(CGContext(data: buffer.baseAddress, width: cgImage.width, height: cgImage.height,
                bitsPerComponent: 8, bytesPerRow: cgImage.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height))
        }
        let scale = image.scale
        var bounds = CGRect.null
        var iconPixels = 0
        var haloPixels = 0
        // The isolated fixture has a 40-point icon and 64-point halo. Restrict
        // sampling around its actual SDK anchor to exclude native map chrome.
        for y in max(0, Int((center.y - 100) * scale))..<min(cgImage.height, Int((center.y + 100) * scale)) {
            for x in max(0, Int((center.x - 100) * scale))..<min(cgImage.width, Int((center.x + 100) * scale)) {
                let offset = (y * cgImage.width + x) * 4
                let red = rgba[offset] > 200 && rgba[offset + 1] < 50 && rgba[offset + 2] < 50
                let blue = rgba[offset + 2] > 200 && rgba[offset] < 50 && rgba[offset + 1] < 50
                guard red || blue else { continue }
                if blue { iconPixels += 1 } else { haloPixels += 1 }
                bounds = bounds.union(CGRect(x: CGFloat(x) / scale, y: CGFloat(y) / scale,
                                            width: 1 / scale, height: 1 / scale))
            }
        }
        try #require(iconPixels > 0, "Native rendered icon must be present")
        try #require(haloPixels > 0, "Native rendered halo must be present")
        return (bounds, image)
    }
}

@MainActor
private final class SDKMarkerRenderingObserver: NSObject, MLNMapViewDelegate {
    var isIdle = false

    func mapViewDidBecomeIdle(_ mapView: MLNMapView) {
        isIdle = true
    }
}
