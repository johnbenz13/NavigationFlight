import Foundation
import Testing
import UIKit
@testable import NavigationFlight

@MainActor
@Suite("Position Check map camera transaction")
struct PositionCheckMapCameraSessionTests {
    @Test("Manual override is synchronous and sticky through restart, but resets after exit")
    func manualOverride() throws {
        let renderer = CameraRenderer()
        let session = PositionCheckMapCameraSession()
        session.attach(renderer)
        session.manualCameraInput()
        #expect(!session.hasManualOverride)
        let context = session.begin(.empty)
        session.disclosureBegan()
        session.manualCameraInput()
        #expect(session.hasManualOverride)
        #expect(session.begin(.empty) == context)
        session.disclosureBegan()
        #expect(session.hasManualOverride)
        #expect(session.restore(.init(id: UUID(), restoration: context)))
        #expect(!session.hasManualOverride)
        session.begin(.empty)
        #expect(!session.hasManualOverride)
    }

    @Test("Captures the live camera once and restores A through restart and renderer replacement")
    func restoresOriginalAcrossAttachments() throws {
        let renderer = CameraRenderer()
        let session = PositionCheckMapCameraSession()
        session.attach(renderer)
        let context = session.begin(.empty)
        let original = try #require(session.snapshot)
        #expect(context.camera == original.camera)
        session.disclosureBegan()
        renderer.live = differentCamera()
        #expect(session.begin(.empty) == context)
        #expect(renderer.captureCount == 1)
        session.detach(renderer)
        let replacement = CameraRenderer()
        session.attach(replacement)
        session.detach(renderer) // A stale dismantle must not detach its successor.
        #expect(session.restore(.init(id: UUID(), restoration: context)))
        #expect(replacement.restored == original)
        #expect(session.original == nil)
    }

    @Test("Rejected or cancelled acquisition does not undo camera changes; the next hold captures afresh")
    func tentativeCaptureIsDiscarded() {
        let renderer = CameraRenderer()
        let session = PositionCheckMapCameraSession()
        session.attach(renderer)
        session.begin(.empty)
        renderer.live = differentCamera()
        session.discardTentativeCapture()
        #expect(renderer.restored == nil)
        #expect(session.original == nil)
        session.begin(.empty)
        #expect(session.snapshot == renderer.live)
        #expect(renderer.captureCount == 2)
    }

    @Test("Restoration waits for application and invalidates old publication generations")
    func delayedRestoration() {
        let renderer = CameraRenderer()
        let session = PositionCheckMapCameraSession()
        session.attach(renderer)
        session.begin(.empty)
        session.disclosureBegan()
        let oldRevision = session.revision
        renderer.canRestore = false
        let command = PositionCheckMapRestorationCommand(id: UUID(), restoration: session.original ?? .empty)
        #expect(!session.restore(command))
        #expect(session.revision != oldRevision)
        let pendingRevision = session.revision
        #expect(!session.restore(command))
        #expect(session.revision == pendingRevision)
        #expect(session.original != nil)
        renderer.canRestore = true
        #expect(session.restore(command))
        #expect(session.original == nil)
    }

    @Test("A zero-sized renderer defers capture without fabricating a viewpoint")
    func deferredCapture() {
        let renderer = CameraRenderer()
        renderer.live = nil
        let session = PositionCheckMapCameraSession()
        session.attach(renderer)
        session.begin(.empty)
        #expect(session.snapshot == nil)
        renderer.live = differentCamera()
        session.rendererBecameReady()
        #expect(session.snapshot == renderer.live)
    }

    @Test("Independent scenes do not restore each other's camera")
    func independentScenes() {
        let first = PositionCheckMapCameraSession()
        let second = PositionCheckMapCameraSession()
        let renderer = CameraRenderer()
        let other = CameraRenderer()
        other.live = differentCamera()
        first.attach(renderer)
        second.attach(other)
        first.begin(.empty)
        second.begin(.empty)
        first.disclosureBegan()
        #expect(first.restore(.init(id: UUID(), restoration: first.original ?? .empty)))
        #expect(other.restored == nil)
        #expect(second.snapshot == other.live)
    }

    @Test("An older terminal command cannot restore over a newer request")
    func staleCommandCannotRestoreNewSession() {
        let renderer = CameraRenderer()
        let session = PositionCheckMapCameraSession()
        session.attach(renderer)
        let old = session.begin(.empty)
        session.discardTentativeCapture()
        renderer.live = differentCamera()
        let current = session.begin(.empty)
        session.disclosureBegan()
        #expect(!session.restore(.init(id: UUID(), restoration: old)))
        #expect(renderer.restored == nil)
        #expect(session.original == current)
        #expect(session.restore(.init(id: UUID(), restoration: current)))
    }

    private func differentCamera() -> PositionCheckMapCameraSnapshot {
        .init(camera: .init(center: .init(latitude: 33, longitude: 35), zoomLevel: 9, direction: 87, pitch: 31),
              altitude: 8_000, contentInset: .init(top: 7, left: 11, bottom: 19, right: 23),
              cameraEdgeInsets: .init(top: 47, left: 21, bottom: 59, right: 83))
    }
}

@MainActor
private final class CameraRenderer: PositionCheckMapCameraRendering {
    var live: PositionCheckMapCameraSnapshot? = .init(
        camera: .init(center: .init(latitude: 32.1, longitude: 34.8), zoomLevel: 10.5, direction: 196, pitch: 17),
        altitude: 12_000, contentInset: .init(top: 3, left: 5, bottom: 7, right: 9),
        cameraEdgeInsets: .init(top: 103, left: 45, bottom: 57, right: 29),
        etaCalloutOffset: .init(x: 14, y: 27)
    )
    var captureCount = 0
    var canRestore = true
    var restored: PositionCheckMapCameraSnapshot?

    func capturePositionCheckCamera() -> PositionCheckMapCameraSnapshot? {
        captureCount += 1
        return live
    }

    func restorePositionCheckCamera(_ snapshot: PositionCheckMapCameraSnapshot) -> Bool {
        guard canRestore else { return false }
        restored = snapshot
        return true
    }
}
