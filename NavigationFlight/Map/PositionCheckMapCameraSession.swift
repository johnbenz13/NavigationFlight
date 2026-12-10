import Foundation
import UIKit

/// Altitude and camera padding travel together: cached zoom/center alone cannot
/// reproduce the renderer's padded viewpoint.
struct PositionCheckMapCameraSnapshot: Equatable {
    let camera: AviationMapCameraState
    let altitude: Double
    let contentInset: UIEdgeInsets
    let cameraEdgeInsets: UIEdgeInsets
    var etaCalloutOffset: AviationMapCalloutOffset? = nil
    var vorDMECalloutOffset: AviationMapCalloutOffset? = nil
    var identificationCalloutOffsets: [IdentificationPointKey: AviationMapCalloutOffset] = [:]
}

@MainActor
protocol PositionCheckMapCameraRendering: AnyObject {
    func capturePositionCheckCamera() -> PositionCheckMapCameraSnapshot?
    func restorePositionCheckCamera(_ snapshot: PositionCheckMapCameraSnapshot) -> Bool
}

/// Scene lifetime, independent of disclosure deadlines and renderer attachment.
@MainActor
final class PositionCheckMapCameraSession {
    private weak var renderer: (any PositionCheckMapCameraRendering)?
    private(set) var original: CockpitRestoration?
    private(set) var snapshot: PositionCheckMapCameraSnapshot?
    private(set) var hasDisclosed = false
    private(set) var hasManualOverride = false
    private(set) var revision = UUID()
    private var pendingCommandID: UUID?

    func attach(_ renderer: any PositionCheckMapCameraRendering) {
        self.renderer = renderer
    }

    func detach(_ renderer: any PositionCheckMapCameraRendering) {
        guard self.renderer === renderer else { return }
        self.renderer = nil
    }

    @discardableResult
    func begin(_ context: CockpitRestoration) -> CockpitRestoration {
        if let original { return original }
        revision = UUID()
        snapshot = renderer?.capturePositionCheckCamera()
        let captured = CockpitRestoration(
            camera: snapshot?.camera ?? context.camera,
            isCameraUserControlled: context.isCameraUserControlled,
            selectedCallout: context.selectedCallout,
            focusRequest: context.focusRequest,
            positionCheckCameraSessionID: revision
        )
        original = captured
        return captured
    }

    func rendererBecameReady() {
        guard original != nil, snapshot == nil, !hasDisclosed else { return }
        snapshot = renderer?.capturePositionCheckCamera()
    }

    func disclosureBegan() {
        rendererBecameReady()
        hasDisclosed = true
    }

    /// Set before asynchronous camera binding publication; restart retains it.
    func manualCameraInput() {
        guard original != nil else { return }
        hasManualOverride = true
    }

    func discardTentativeCapture() {
        guard !hasDisclosed else { return }
        clear()
    }

    /// Called after GPS cleanup and semantic restoration. No drawable renderer
    /// leaves the command pending for its next attachment/frame.
    func restore(_ command: PositionCheckMapRestorationCommand) -> Bool {
        guard original != nil else { return true }
        guard command.restoration.positionCheckCameraSessionID == original?.positionCheckCameraSessionID else { return false }
        let commandID = command.id
        if pendingCommandID != commandID {
            pendingCommandID = commandID
            revision = UUID()
        }
        guard let renderer else { return false }
        if let snapshot, !renderer.restorePositionCheckCamera(snapshot) { return false }
        clear()
        return true
    }

    private func clear() {
        original = nil
        snapshot = nil
        hasDisclosed = false
        hasManualOverride = false
        pendingCommandID = nil
        revision = UUID()
    }
}
