import Foundation
import Testing
import UIKit
@testable import NavigationFlight

@Suite("Aviation map Position Check disclosure")
struct AviationMapPositionDisclosureTests {
    @Test("Overlay projects a directional marker only from trustworthy course")
    func directionalAndNeutralMarkers() {
        let directional = GPSDisclosureOverlay(projection: projection(course: 72))
        let neutral = GPSDisclosureOverlay(projection: projection(course: nil))

        #expect(directional.marker == .directional(trueCourseDegrees: 72))
        #expect(neutral.marker == .neutral)
        #expect(directional.accuracyRadiusMeters == 35)
    }

    @Test("Accuracy geometry is a closed ring around the disclosed position")
    func accuracyGeometry() throws {
        let overlay = GPSDisclosureOverlay(projection: projection(course: nil))
        let ring = GPSDisclosureMapContract.accuracyRing(for: overlay)

        #expect(ring.count == 49)
        #expect(try #require(ring.first) == ring.last)
        #expect(ring.allSatisfy { $0 != overlay.coordinate })
    }

    @Test("Position Check map sources and layers have stable distinct identifiers")
    func stableIdentifiers() {
        let identifiers = [
            GPSDisclosureMapContract.accuracySourceID,
            GPSDisclosureMapContract.accuracyLayerID,
            GPSDisclosureMapContract.markerSourceID,
            GPSDisclosureMapContract.markerLayerID,
            GPSDisclosureMapContract.recoverySourceID,
            GPSDisclosureMapContract.recoveryLayerID,
            GPSDisclosureMapContract.interceptSourceID,
            GPSDisclosureMapContract.interceptLayerID
        ]
        #expect(Set(identifiers).count == identifiers.count)
        #expect(identifiers.allSatisfy { $0.hasPrefix("position-check-") })
    }

    @MainActor
    @Test("Approved vector sprites are packaged at their native footprint")
    func packagedMarkers() throws {
        let aircraft = try #require(UIImage(named: "PositionCheckAircraft"))
        let neutral = try #require(UIImage(named: "PositionCheckNeutral"))
        #expect(aircraft.size == CGSize(width: 40, height: 40))
        // Figma includes the outer edge effect in the PDF export bounds.
        #expect(neutral.size == CGSize(width: 21, height: 24))
        for (name, image) in [("aircraft", aircraft), ("neutral", neutral)] {
            let rendered = UIGraphicsImageRenderer(size: image.size).image { _ in image.draw(at: .zero) }
            let cgImage = try #require(rendered.cgImage)
            var pixels = [UInt8](repeating: 0, count: cgImage.width * cgImage.height * 4)
            try pixels.withUnsafeMutableBytes { bytes in
                let context = try #require(CGContext(data: bytes.baseAddress, width: cgImage.width,
                    height: cgImage.height, bitsPerComponent: 8, bytesPerRow: cgImage.width * 4,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
                context.draw(cgImage, in: CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height))
            }
            let colors = stride(from: 0, to: pixels.count, by: 4).map { Array(pixels[$0..<$0 + 4]) }
            #expect(colors.filter { $0[0] > 200 && $0[1] < 90 && $0[2] > 50 && $0[2] < 140 }.count > 20)
            #expect(colors.contains { $0[0] < 100 && $0[1] < 100 && $0[2] < 100 && $0[3] > 100 })
            #expect(colors.contains { $0[0] > 240 && $0[1] > 240 && $0[2] > 240 && $0[3] > 100 })
            Attachment.record(rendered, named: "Approved packaged \(name)")
        }
    }

    @Test("Marker ignores magnetic rejoin course")
    func trueCourseIndependentOfGuidance() {
        let guidance = RecoveryGuidance(magneticCourseDegrees: 240, rejoinTimeSeconds: 80,
            distanceNauticalMiles: 1, interceptCoordinate: .init(latitudeDegrees: 32.2, longitudeDegrees: 34.9),
            interceptAngleDegrees: 20)
        let overlay = GPSDisclosureOverlay(projection: projection(course: 72), recoveryOutcome: .guidance(guidance))
        #expect(overlay.marker == .directional(trueCourseDegrees: 72))
    }

    @Test(arguments: [-1.0, 360.0, .nan, .infinity])
    func unusableCourseIsNeutral(course: Double) {
        #expect(GPSDisclosureOverlay(projection: projection(course: course)).marker == .neutral)
    }

    private func projection(course: Double?) -> PositionCheckProjection {
        PositionCheckProjection(
            sample: AircraftLocationSample(
                coordinate: WGS84Coordinate(latitudeDegrees: 32.1, longitudeDegrees: 34.8),
                observedAt: Date(timeIntervalSince1970: 1_000),
                horizontalAccuracyMeters: 35,
                trueCourseDegrees: course,
                courseAccuracyDegrees: course == nil ? nil : 5,
                groundSpeedMetersPerSecond: course == nil ? nil : 40,
                speedAccuracyMetersPerSecond: course == nil ? nil : 1
            )
        )
    }
}
