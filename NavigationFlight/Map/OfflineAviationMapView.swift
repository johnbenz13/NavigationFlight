import CoreLocation
import MapLibre
import SwiftUI
import UIKit

enum AviationMapFocusMode: Equatable, Sendable {
    case leg
    case nextLeg
    case waypoint
    case overview
    case timingTarget(AviationMapCoordinate)
    case amendment([AviationMapCoordinate])
    case replacementReview(ReplacementReviewMapFocus)
    case positionCheck(aircraft: AviationMapCoordinate, intercept: AviationMapCoordinate?)
#if DEBUG
    case styleReloadFixture
#endif
}

struct ReplacementReviewMapFocus: Equatable, Sendable {
    let coordinates: [AviationMapCoordinate]
    let topPadding: CGFloat
    let bottomPadding: CGFloat
}

struct AviationMapFocusRequest: Equatable, Sendable {
    let id = UUID()
    let mode: AviationMapFocusMode
}

protocol AviationMapResourceProviding: Sendable {
    func styleURL() -> URL?
    func chartURL() -> URL?
}

struct BundledAviationMapResourceProvider: AviationMapResourceProviding {
    let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func styleURL() -> URL? {
        bundle.url(forResource: "blank-style", withExtension: "json")
    }

    func chartURL() -> URL? {
        bundle.url(forResource: "navigation-north", withExtension: "pmtiles")
    }
}

struct OfflineAviationMapView: UIViewRepresentable {
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
#if DEBUG
    @Environment(\.mapRasterProof) private var rasterProof
#endif
    let presentation: AviationMapPresentation
    let legState: Flight.LegState
    let showsDriftReferenceArms: Bool
    let focusRequest: AviationMapFocusRequest
    let placesEndpointLabelsOutward: Bool
    let resources: any AviationMapResourceProviding
    let visualStyle: AviationMapVisualStyle
    let navigationRaster: NavigationMapRasterInput?
    @Binding var etaCalloutOffset: AviationMapCalloutOffset
    @Binding var vorDMECalloutOffset: AviationMapCalloutOffset
    @Binding var identificationPointCalloutOffsets: [IdentificationPointKey: AviationMapCalloutOffset]
    let identificationContext: AviationMapIdentificationContext?
    let timingTargetContext: AviationMapTimingTargetContext?
    @Binding var preservedCamera: AviationMapCameraState?
    @Binding var isCameraUserControlled: Bool
    let onSelectIdentificationPoint: (IdentificationPointKey) -> Void
    let onSelectTimingTarget: (NavigationTimingTargetKey) -> Void
    let onDismissCallout: () -> Void
    let onReachIdentificationPoint: () -> Void
    let onAdjustPilotETA: (NavigationTimingTargetKey, Int) -> Void
    let onCommitPilotETA: (NavigationTimingTargetKey) -> Void
    let onEditPilotETA: (NavigationTimingTargetKey) -> Void
    let onShowPilotETACheck: (NavigationTimingTargetKey) -> Void
    let onHidePilotETACheck: (NavigationTimingTargetKey) -> Void
    let amendment: RouteAmendmentMapOverlay.Presentation?
    let pendingAmendment: RouteAmendmentMapOverlay.Pending?
    let amendmentCenterRequest: UUID?
    let onAmendmentPlot: (RouteAmendmentDraft.MapInput) -> Void
    let onAmendmentCorrection: (RouteAmendmentDraft.Intent) -> Void
    let onMapInteraction: () -> Void
    let onEmptyMapTap: () -> Void
    let hasTrailingToolbar: Bool
    let showsCompass: Bool
    let styleReloadStatusForUITests: Binding<String>?
    let positionCheckCameraSession: PositionCheckMapCameraSession?
    let positionCheckMapExclusions: [CGRect]
    let topUnderlap: CGFloat
    let positionCheckRestorationCommand: PositionCheckMapRestorationCommand?
    let onPositionCheckRestored: (UUID) -> Void
    let rendererObservationForUITests: Binding<String>?

    init(
        presentation: AviationMapPresentation,
        legState: Flight.LegState,
        showsDriftReferenceArms: Bool,
        focusRequest: AviationMapFocusRequest,
        placesEndpointLabelsOutward: Bool = false,
        resources: any AviationMapResourceProviding = BundledAviationMapResourceProvider(),
        visualStyle: AviationMapVisualStyle = .default,
        navigationRaster: NavigationMapRasterInput? = nil,
        etaCalloutOffset: Binding<AviationMapCalloutOffset>,
        vorDMECalloutOffset: Binding<AviationMapCalloutOffset>,
        identificationPointCalloutOffsets: Binding<[IdentificationPointKey: AviationMapCalloutOffset]>,
        identificationContext: AviationMapIdentificationContext?,
        timingTargetContext: AviationMapTimingTargetContext?,
        preservedCamera: Binding<AviationMapCameraState?>,
        isCameraUserControlled: Binding<Bool>,
        onSelectIdentificationPoint: @escaping (IdentificationPointKey) -> Void,
        onSelectTimingTarget: @escaping (NavigationTimingTargetKey) -> Void,
        onDismissCallout: @escaping () -> Void,
        onReachIdentificationPoint: @escaping () -> Void,
        onAdjustPilotETA: @escaping (NavigationTimingTargetKey, Int) -> Void,
        onCommitPilotETA: @escaping (NavigationTimingTargetKey) -> Void,
        onEditPilotETA: @escaping (NavigationTimingTargetKey) -> Void,
        onShowPilotETACheck: @escaping (NavigationTimingTargetKey) -> Void,
        onHidePilotETACheck: @escaping (NavigationTimingTargetKey) -> Void,
        amendment: RouteAmendmentMapOverlay.Presentation? = nil,
        pendingAmendment: RouteAmendmentMapOverlay.Pending? = nil,
        amendmentCenterRequest: UUID? = nil,
        onAmendmentPlot: @escaping (RouteAmendmentDraft.MapInput) -> Void = { _ in },
        onAmendmentCorrection: @escaping (RouteAmendmentDraft.Intent) -> Void = { _ in },
        onMapInteraction: @escaping () -> Void = {},
        onEmptyMapTap: @escaping () -> Void = {},
        hasTrailingToolbar: Bool = false,
        showsCompass: Bool = true,
        styleReloadStatusForUITests: Binding<String>? = nil,
        positionCheckCameraSession: PositionCheckMapCameraSession? = nil,
        positionCheckMapExclusions: [CGRect] = [],
        topUnderlap: CGFloat = 0,
        positionCheckRestorationCommand: PositionCheckMapRestorationCommand? = nil,
        onPositionCheckRestored: @escaping (UUID) -> Void = { _ in },
        rendererObservationForUITests: Binding<String>? = nil
    ) {
        self.presentation = presentation
        self.legState = legState
        self.showsDriftReferenceArms = showsDriftReferenceArms
        self.focusRequest = focusRequest
        self.placesEndpointLabelsOutward = placesEndpointLabelsOutward
        self.resources = resources
        self.visualStyle = visualStyle
        self.navigationRaster = navigationRaster
        _etaCalloutOffset = etaCalloutOffset
        _vorDMECalloutOffset = vorDMECalloutOffset
        _identificationPointCalloutOffsets = identificationPointCalloutOffsets
        self.identificationContext = identificationContext
        self.timingTargetContext = timingTargetContext
        _preservedCamera = preservedCamera
        _isCameraUserControlled = isCameraUserControlled
        self.onSelectIdentificationPoint = onSelectIdentificationPoint
        self.onSelectTimingTarget = onSelectTimingTarget
        self.onDismissCallout = onDismissCallout
        self.onReachIdentificationPoint = onReachIdentificationPoint
        self.onAdjustPilotETA = onAdjustPilotETA
        self.onCommitPilotETA = onCommitPilotETA
        self.onEditPilotETA = onEditPilotETA
        self.onShowPilotETACheck = onShowPilotETACheck
        self.onHidePilotETACheck = onHidePilotETACheck
        self.amendment = amendment
        self.pendingAmendment = pendingAmendment
        self.amendmentCenterRequest = amendmentCenterRequest
        self.onAmendmentCorrection = onAmendmentCorrection
        self.onAmendmentPlot = onAmendmentPlot
        self.onMapInteraction = onMapInteraction
        self.onEmptyMapTap = onEmptyMapTap
        self.hasTrailingToolbar = hasTrailingToolbar
        self.showsCompass = showsCompass
        self.styleReloadStatusForUITests = styleReloadStatusForUITests
        self.positionCheckCameraSession = positionCheckCameraSession
        self.positionCheckMapExclusions = positionCheckMapExclusions
        self.topUnderlap = topUnderlap
        self.positionCheckRestorationCommand = positionCheckRestorationCommand
        self.onPositionCheckRestored = onPositionCheckRestored
        self.rendererObservationForUITests = rendererObservationForUITests
    }

    func makeCoordinator() -> Coordinator {
        let coordinator = Coordinator(
            presentation: presentation,
            legState: legState,
            showsDriftReferenceArms: showsDriftReferenceArms,
            focusRequest: focusRequest,
            chartURL: resources.chartURL(),
            visualStyle: visualStyle,
            placesEndpointLabelsOutward: placesEndpointLabelsOutward,
            etaCalloutOffset: $etaCalloutOffset,
            vorDMECalloutOffset: $vorDMECalloutOffset,
            identificationPointCalloutOffsets: $identificationPointCalloutOffsets,
            identificationContext: identificationContext,
            timingTargetContext: timingTargetContext,
            initialCamera: preservedCamera,
            preservedCamera: $preservedCamera,
            isCameraUserControlled: $isCameraUserControlled,
            reducesMotion: accessibilityReduceMotion,
            onSelectIdentificationPoint: onSelectIdentificationPoint,
            onSelectTimingTarget: onSelectTimingTarget,
            onDismissCallout: onDismissCallout,
            onReachIdentificationPoint: onReachIdentificationPoint,
            onAdjustPilotETA: onAdjustPilotETA,
            onCommitPilotETA: onCommitPilotETA,
            onEditPilotETA: onEditPilotETA,
            onShowPilotETACheck: onShowPilotETACheck,
            onHidePilotETACheck: onHidePilotETACheck,
            onEmptyMapTap: onEmptyMapTap,
            onMapInteraction: onMapInteraction
        )
#if DEBUG
        coordinator.rasterProof = rasterProof
        if ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_STYLE_RELOAD"] == "1" {
            coordinator.styleReloadStatusForUITests = styleReloadStatusForUITests
        }
#endif
        coordinator.navigationRaster.input = navigationRaster
        return coordinator
    }

    func makeUIView(context: Context) -> MLNMapView {
        let mapView = MLNMapView(frame: .zero, styleURL: resources.styleURL())
        mapView.delegate = context.coordinator
        context.coordinator.attachPositionCheckSession(positionCheckCameraSession, on: mapView)
        mapView.automaticallyAdjustsContentInset = false
        mapView.showsUserLocation = false
        mapView.minimumZoomLevel = 8
        mapView.maximumZoomLevel = 13
        mapView.compassViewPosition = hasTrailingToolbar ? .topLeft : .topRight
        mapView.showsCompassView = showsCompass
        mapView.logoView.isHidden = true
        mapView.attributionButton.isHidden = true
        let backgroundTap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.didTapMapBackground)
        )
        backgroundTap.cancelsTouchesInView = false
        backgroundTap.delegate = context.coordinator
        mapView.addGestureRecognizer(backgroundTap)
        let pointPress = UILongPressGestureRecognizer(
            target: context.coordinator, action: #selector(Coordinator.didPressAmendmentPoint)
        )
        pointPress.minimumPressDuration = 0.5
        pointPress.delegate = context.coordinator
        mapView.addGestureRecognizer(pointPress)
        backgroundTap.require(toFail: pointPress)
        context.coordinator.installAmendmentOverlay(on: mapView)
        return mapView
    }

    static func dismantleUIView(_ mapView: MLNMapView, coordinator: Coordinator) {
        coordinator.detachPositionCheckSession()
        mapView.delegate = nil
        coordinator.navigationRaster.stop()
    }

    func updateUIView(_ mapView: MLNMapView, context: Context) {
        mapView.showsCompassView = showsCompass
        context.coordinator.topUnderlap = topUnderlap
        context.coordinator.positionCheckMapExclusions = positionCheckMapExclusions
        context.coordinator.positionCheckRestorationCommand = positionCheckRestorationCommand
        context.coordinator.onPositionCheckRestored = onPositionCheckRestored
        context.coordinator.rendererObservationForUITests = rendererObservationForUITests
        context.coordinator.navigationRaster.input = navigationRaster
        context.coordinator.updateCameraOwnership($isCameraUserControlled)
        context.coordinator.updateHandlers(
            onSelectIdentificationPoint: onSelectIdentificationPoint,
            onSelectTimingTarget: onSelectTimingTarget,
            onDismissCallout: onDismissCallout,
            onReachIdentificationPoint: onReachIdentificationPoint,
            onAdjustPilotETA: onAdjustPilotETA,
            onCommitPilotETA: onCommitPilotETA,
            onEditPilotETA: onEditPilotETA,
            onShowPilotETACheck: onShowPilotETACheck,
            onHidePilotETACheck: onHidePilotETACheck,
            onEmptyMapTap: onEmptyMapTap,
            onMapInteraction: onMapInteraction
        )
        context.coordinator.onAmendmentCorrection = onAmendmentCorrection
        let departureHeaderChanged = context.coordinator.updateAmendment(
            amendment, pending: pendingAmendment, centerRequest: amendmentCenterRequest, onPlot: onAmendmentPlot, on: mapView
        )
        context.coordinator.update(
            presentation: presentation,
            legState: legState,
            showsDriftReferenceArms: showsDriftReferenceArms,
            identificationContext: identificationContext,
            timingTargetContext: timingTargetContext,
            focusRequest: focusRequest,
            reducesMotion: accessibilityReduceMotion,
            departureHeaderChanged: departureHeaderChanged,
            mapView: mapView
        )
        if let style = mapView.style {
            context.coordinator.installOperationalStyle(style, on: mapView)
            context.coordinator.updateNavigationRaster(style, on: mapView)
        }
    }

    final class Coordinator: NSObject, MLNMapViewDelegate, UIGestureRecognizerDelegate, PositionCheckMapCameraRendering {
        private weak var positionCheckMap: MLNMapView?
        private var positionCheckSession: PositionCheckMapCameraSession?
        var positionCheckMapExclusions: [CGRect] = []
        var topUnderlap: CGFloat = 0
        private(set) var positionCheckViewportResult: PositionCheckViewportPolicy.Result?
        var positionCheckRestorationCommand: PositionCheckMapRestorationCommand?
        var onPositionCheckRestored: (UUID) -> Void = { _ in }
        private var appliedPositionCheckCommand: UUID?
        private var cameraRevision = UUID()

        private func publishMapContext(_ update: @escaping @MainActor () -> Void) {
            let revision = cameraRevision
            let sessionRevision = positionCheckSession?.revision
            DispatchQueue.main.async { [weak self] in
                guard let self, self.cameraRevision == revision,
                      self.positionCheckSession?.revision == sessionRevision else { return }
                update()
            }
        }
        var rendererObservationForUITests: Binding<String>?
#if DEBUG
        private let rendererID = UUID()
        private var lastRendererObservation = ""
        private var seededPositionCheckCameraForUITests = false

        private func seedPositionCheckCameraForUITests(on map: MLNMapView) {
            guard !seededPositionCheckCameraForUITests, styleIsReady, !needsInitialFocus,
                  !map.bounds.isEmpty, map.window != nil,
                  ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_CAMERA"] == "1" else { return }
            seededPositionCheckCameraForUITests = true
            map.contentInset = .init(top: 5, left: 9, bottom: 13, right: 17)
            let camera = map.camera
            camera.pitch = 24
            camera.heading = 79
            map.setCamera(camera, withDuration: 0, animationTimingFunction: nil,
                          edgePadding: .init(top: 31, left: 47, bottom: 59, right: 71), completionHandler: nil)
        }

        private func publishRendererObservation(on map: MLNMapView) {
            guard ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_CAMERA"] == "1" else { return }
            func edges(_ value: UIEdgeInsets) -> [Double] {
                [value.top, value.left, value.bottom, value.right].map(Double.init)
            }
            let annotations = (map.annotations ?? []).map {
                "\(type(of: $0))/\($0.coordinate.latitude)/\($0.coordinate.longitude)"
            }.sorted()
            let calloutFrames = (map.annotations ?? []).compactMap { annotation -> [Double]? in
                guard annotation is DestinationCalloutAnnotation || annotation is IdentificationPointLabelAnnotation,
                      let view = map.view(for: annotation) else { return nil }
                return [view.frame.minX, view.frame.minY, view.frame.width, view.frame.height].map(Double.init)
            }
            let gpsSources = [Identifier.gpsAccuracySource, Identifier.gpsMarkerSource,
                              Identifier.gpsRecoverySource, Identifier.gpsInterceptSource]
            let populatedGPS = gpsSources.filter {
                (map.style?.source(withIdentifier: $0) as? MLNShapeSource)?.shape != nil
            }
            var marker: [String: Any] = [:]
            if let overlay = presentation.gpsDisclosureOverlay {
                let point = map.convert(coordinate(overlay.coordinate), toPointTo: map)
                let imageName: String
                switch overlay.marker {
                case .neutral:
                    marker["kind"] = "neutral"
                    imageName = "position-check-neutral"
                case .directional(let course):
                    marker["kind"] = "directional"
                    marker["trueCourse"] = course
                    imageName = "position-check-aircraft"
                }
                let size = map.style?.image(forName: imageName)?.size ?? .zero
                marker["size"] = [size.width, size.height]
                marker["point"] = [point.x, point.y]
                marker["alignment"] = (map.style?.layer(withIdentifier: Identifier.gpsMarkerLayer) as? MLNSymbolStyleLayer)?
                    .iconRotationAlignment.constantValue as? String
            }
            let value: [String: Any] = [
                "renderer": rendererID.uuidString, "gpsMarker": marker,
                "viewport": [map.bounds.width, map.bounds.height], "topUnderlap": topUnderlap,
                "camera": [map.centerCoordinate.latitude, map.centerCoordinate.longitude,
                           map.zoomLevel, map.direction, map.camera.pitch, map.camera.altitude],
                "contentInset": edges(map.contentInset), "cameraEdgeInsets": edges(map.cameraEdgeInsets),
                "annotations": annotations, "gpsSources": populatedGPS,
                "calloutFrames": calloutFrames,
                "userControlled": isCameraUserControlled.wrappedValue,
                "viewportResult": positionCheckViewportResult.map { String(describing: $0) } ?? "none",
                "viewportSetters": positionCheckCameraSetterCount,
                "manualOverride": positionCheckSession?.hasManualOverride ?? false,
                "viewportExclusions": positionCheckMapExclusions.map { [$0.minX, $0.minY, $0.width, $0.height] }
            ]
            guard let data = try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]),
                  let json = String(data: data, encoding: .utf8), json != lastRendererObservation else { return }
            lastRendererObservation = json
            let revision = cameraRevision
            DispatchQueue.main.async { [weak self] in
                guard let self, self.cameraRevision == revision else { return }
                self.rendererObservationForUITests?.wrappedValue = json
            }
        }
#endif

        func attachPositionCheckSession(_ session: PositionCheckMapCameraSession?, on map: MLNMapView) {
            positionCheckMap = map
            positionCheckSession = session
            session?.attach(self)
        }

        func detachPositionCheckSession() {
            cameraRevision = UUID()
            positionCheckSession?.detach(self)
            positionCheckMap = nil
        }

        func capturePositionCheckCamera() -> PositionCheckMapCameraSnapshot? {
            guard let map = positionCheckMap, styleIsReady, !needsInitialFocus,
                  map.window != nil, !map.bounds.isEmpty else { return nil }
            cameraRevision = UUID()
            let snapshot = PositionCheckMapCameraSnapshot(
                camera: AviationMapCameraState(
                    center: .init(latitude: map.centerCoordinate.latitude, longitude: map.centerCoordinate.longitude),
                    zoomLevel: map.zoomLevel, direction: map.direction, pitch: map.camera.pitch
                ),
                altitude: map.camera.altitude,
                contentInset: map.contentInset,
                cameraEdgeInsets: map.cameraEdgeInsets,
                etaCalloutOffset: etaCalloutView.map { .init(x: $0.centerOffset.dx, y: $0.centerOffset.dy) },
                vorDMECalloutOffset: vorDMECalloutView.map { .init(x: $0.centerOffset.dx, y: $0.centerOffset.dy) },
                identificationCalloutOffsets: Dictionary(uniqueKeysWithValues: endpointAnnotations.compactMap { annotation in
                    guard let label = annotation as? IdentificationPointLabelAnnotation,
                          let view = map.view(for: label) else { return nil }
                    return (label.point.id, AviationMapCalloutOffset(x: view.centerOffset.dx, y: view.centerOffset.dy))
                })
            )
            // Reapply the live camera immediately, cancelling any in-flight flight
            // at its current viewpoint rather than at its old destination.
            if cameraTransitionInFlight { applyPositionCheckSnapshot(snapshot, on: map) }
            return snapshot
        }

        func restorePositionCheckCamera(_ snapshot: PositionCheckMapCameraSnapshot) -> Bool {
            guard let map = positionCheckMap, styleIsReady, map.window != nil,
                  !map.bounds.isEmpty else { return false }
            cameraRevision = UUID()
            needsInitialFocus = false
            applyPositionCheckSnapshot(snapshot, on: map, animated: !reducesMotion)
            // Annotation views can be created against temporary camera B before
            // the SDK applies A. Invalidating their queued binding writes alone
            // does not undo the centerOffset already installed in UIKit.
            etaCalloutView?.apply(offset: snapshot.etaCalloutOffset ?? etaCalloutOffset.wrappedValue)
            vorDMECalloutView?.apply(offset: snapshot.vorDMECalloutOffset ?? vorDMECalloutOffset.wrappedValue)
            for annotation in endpointAnnotations {
                guard let label = annotation as? IdentificationPointLabelAnnotation,
                      let view = map.view(for: label) as? IdentificationPointLabelAnnotationView else { continue }
                view.apply(offset: snapshot.identificationCalloutOffsets[label.point.id]
                    ?? identificationPointCalloutOffsets.wrappedValue[label.point.id]
                    ?? visualStyle.defaultIdentificationPointCalloutOffset)
            }
            return true
        }

        private func applyPositionCheckSnapshot(
            _ snapshot: PositionCheckMapCameraSnapshot, on map: MLNMapView, animated: Bool = false
        ) {
            // Invalidate any disclosure completion before cancelling its animation.
            positionCheckViewportTransition = nil
            map.contentInset = snapshot.contentInset
            let camera = MLNMapCamera(
                lookingAtCenter: coordinate(snapshot.camera.center), altitude: snapshot.altitude,
                pitch: snapshot.camera.pitch, heading: snapshot.camera.direction
            )
            // cameraEdgeInsets includes contentInset; the setter adds it again.
            let padding = UIEdgeInsets(
                top: snapshot.cameraEdgeInsets.top - snapshot.contentInset.top,
                left: snapshot.cameraEdgeInsets.left - snapshot.contentInset.left,
                bottom: snapshot.cameraEdgeInsets.bottom - snapshot.contentInset.bottom,
                right: snapshot.cameraEdgeInsets.right - snapshot.contentInset.right
            )
            map.setCamera(camera, withDuration: animated ? Self.positionCheckCameraDuration : 0,
                          animationTimingFunction: CAMediaTimingFunction(name: .easeInEaseOut),
                          edgePadding: padding, completionHandler: nil)
        }

        private func applyPendingPositionCheckRestoration(on map: MLNMapView) -> Bool {
            guard let command = positionCheckRestorationCommand else { return false }
            guard appliedPositionCheckCommand != command.id else { return true }
            // Shape updates remove GPS content before applying the viewpoint.
            guard presentation.gpsDisclosureOverlay == nil, styleIsReady else { return true }
            lastFocusRequest = command.restoration.focusRequest
            cachedIdentificationPointCalloutOffsets = identificationPointCalloutOffsets.wrappedValue
            let restoredCamera = positionCheckSession?.snapshot?.camera ?? command.restoration.camera
            guard positionCheckSession?.restore(command) != false else { return true }
            appliedPositionCheckCommand = command.id
            let revision = cameraRevision
            DispatchQueue.main.async { [weak self] in
                guard let self, self.cameraRevision == revision,
                      self.positionCheckRestorationCommand?.id == command.id else { return }
                self.isCameraUserControlled.wrappedValue = command.restoration.isCameraUserControlled
                self.preservedCamera.wrappedValue = restoredCamera
                self.onPositionCheckRestored(command.id)
            }
            return true
        }
        private enum Identifier {
            static let chartSource = "offline-aviation-chart-source"
            static let chartLayer = "offline-aviation-chart-layer"
            static let routeSource = "planned-route-source"
            static let routeLayer = "planned-route-layer"
            static let activeLayer = "active-leg-layer"
            static let replacementLayer = "replacement-route-layer"
            static let driftReferenceSource = "drift-reference-source"
            static let driftReferenceLayer = "drift-reference-layer"
            static let previewSource = "next-leg-preview-source"
            static let previewLayer = "next-leg-preview-layer"
            static let waypointSource = "route-waypoint-source"
            static let waypointLayer = "route-waypoint-layer"
            static let minuteMarkSource = "active-leg-minute-mark-source"
            static let minuteMarkCasingLayer = "active-leg-minute-mark-casing-layer"
            static let minuteMarkLayer = "active-leg-minute-mark-layer"
            static let gpsAccuracySource = GPSDisclosureMapContract.accuracySourceID
            static let gpsAccuracyLayer = GPSDisclosureMapContract.accuracyLayerID
            static let gpsMarkerSource = GPSDisclosureMapContract.markerSourceID
            static let gpsMarkerLayer = GPSDisclosureMapContract.markerLayerID
            static let gpsNeutralLayer = "position-check-neutral-marker-layer"
            static let gpsVisualHaloLayer = "position-check-visual-halo-layer"
            static let gpsRecoverySource = GPSDisclosureMapContract.recoverySourceID
            static let gpsRecoveryLayer = GPSDisclosureMapContract.recoveryLayerID
            static let gpsInterceptSource = GPSDisclosureMapContract.interceptSourceID
            static let gpsInterceptLayer = GPSDisclosureMapContract.interceptLayerID
        }

        private var amendmentOverlay: RouteAmendmentMapOverlay?
        private var fittedReplacementReview: (requestID: UUID, viewport: CGSize)?
        private var replacementReviewFitScheduled = false
        private var amendmentCenterRequest: UUID?
        private var onAmendmentPlot: (RouteAmendmentDraft.MapInput) -> Void = { _ in }
        var onAmendmentCorrection: (RouteAmendmentDraft.Intent) -> Void = { _ in }
        private var pressedAmendmentPoint: RouteAmendmentDraft.CorrectionPoint?
        private var pointPressOrigin = CGPoint.zero
        private var pointPressMoved = false

        func installAmendmentOverlay(on mapView: MLNMapView) {
            let overlay = RouteAmendmentMapOverlay(map: mapView)
            overlay.viewportDidLayout = { [weak self, weak mapView] in
                guard let mapView else { return }
                self?.scheduleReplacementReviewFit(on: mapView)
            }
            mapView.addSubview(overlay)
            amendmentOverlay = overlay
        }

        func updateCameraOwnership(_ ownership: Binding<Bool>) {
            // A coordinator outlives a representable update. Refresh the binding's
            // current value before deciding whether a presentation change may fit.
            isCameraUserControlled = ownership
        }

        func updateAmendment(
            _ amendment: RouteAmendmentMapOverlay.Presentation?,
            pending: RouteAmendmentMapOverlay.Pending?,
            centerRequest: UUID?,
            onPlot: @escaping (RouteAmendmentDraft.MapInput) -> Void,
            on mapView: MLNMapView
        ) -> Bool {
            onAmendmentPlot = onPlot
            let modeChanged = (amendmentOverlay?.presentation == nil) != (amendment == nil)
            amendmentOverlay?.presentation = amendment
            let previousPending = amendmentOverlay?.pending
            let pendingChanged = (previousPending == nil) != (pending == nil) ||
                previousPending?.isActivated != pending?.isActivated
            amendmentOverlay?.pending = pending
            if modeChanged || pendingChanged, let style = mapView.style {
                updateOperationalLayers(in: style)
                updateEndpointAnnotations(on: mapView)
            }
            let previousRequest = amendmentCenterRequest
            amendmentCenterRequest = centerRequest
            if let centerRequest, previousRequest != centerRequest, amendment != nil {
                let center = CGPoint(x: mapView.bounds.midX, y: mapView.bounds.midY)
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.amendmentCenterRequest == centerRequest,
                          let input = self.amendmentOverlay?.input(at: center, placingAtCenter: true) else { return }
                    self.onAmendmentPlot(input)
                }
            }
            return pending?.activePartwayDeparture != nil &&
                previousPending?.departureHeaderInset != pending?.departureHeaderInset
        }

        private func updateOperationalLayers(in style: MLNStyle) {
            let visible = amendmentOverlay?.presentation == nil
            let layers = [
                Identifier.routeLayer, Identifier.replacementLayer, Identifier.activeLayer, Identifier.previewLayer, Identifier.waypointLayer,
                Identifier.minuteMarkCasingLayer, Identifier.minuteMarkLayer,
                Identifier.gpsAccuracyLayer, Identifier.gpsMarkerLayer, Identifier.gpsNeutralLayer,
                Identifier.gpsVisualHaloLayer, Identifier.gpsRecoveryLayer, Identifier.gpsInterceptLayer
            ]
            for identifier in layers {
                style.layer(withIdentifier: identifier)?.isVisible = visible
            }
            if let pending = amendmentOverlay?.pending, !pending.isActivated {
                for layer in [Identifier.routeLayer, Identifier.replacementLayer, Identifier.activeLayer, Identifier.previewLayer] {
                    style.layer(withIdentifier: layer)?.isVisible = false
                }
            }
            style.layer(withIdentifier: Identifier.driftReferenceLayer)?.isVisible = visible && showsDriftReferenceArms
        }

        private var presentation: AviationMapPresentation
        private var legState: Flight.LegState
        private var showsDriftReferenceArms: Bool
        private var identificationContext: AviationMapIdentificationContext?
        private var timingTargetContext: AviationMapTimingTargetContext?
        private var lastFocusRequest: AviationMapFocusRequest
        private let chartURL: URL?
        private let visualStyle: AviationMapVisualStyle
        private let placesEndpointLabelsOutward: Bool
        private let etaCalloutOffset: Binding<AviationMapCalloutOffset>
        private let vorDMECalloutOffset: Binding<AviationMapCalloutOffset>
        private let identificationPointCalloutOffsets: Binding<[IdentificationPointKey: AviationMapCalloutOffset]>
        private var cachedIdentificationPointCalloutOffsets: [IdentificationPointKey: AviationMapCalloutOffset]
        private let initialCamera: AviationMapCameraState?
        private let preservedCamera: Binding<AviationMapCameraState?>
        private var isCameraUserControlled: Binding<Bool>
        private var reducesMotion: Bool
        private var styleIsReady = false
        let navigationRaster = NavigationMapRasterRenderer()
#if DEBUG
        var styleReloadStatusForUITests: Binding<String>?
        var rasterProof: MapRasterProof?
        private var loadedStyleCount = 0
#endif
        private var cameraTransitionInFlight = false
        private var positionCheckCameraSetterCount = 0
        private var positionCheckViewportTransition: UUID?
        private static let positionCheckCameraDuration: TimeInterval = 0.45
        private var needsInitialFocus = true
        private var endpointAnnotations: [MLNPointAnnotation] = []
        private weak var etaCalloutView: DestinationCalloutAnnotationView?
        private weak var vorDMECalloutView: VORDMECalloutAnnotationView?
        private var onSelectIdentificationPoint: (IdentificationPointKey) -> Void
        private var onSelectTimingTarget: (NavigationTimingTargetKey) -> Void
        private var onDismissCallout: () -> Void
        private var onReachIdentificationPoint: () -> Void
        private var onAdjustPilotETA: (NavigationTimingTargetKey, Int) -> Void
        private var onCommitPilotETA: (NavigationTimingTargetKey) -> Void
        private var onEditPilotETA: (NavigationTimingTargetKey) -> Void
        private var onShowPilotETACheck: (NavigationTimingTargetKey) -> Void
        private var onHidePilotETACheck: (NavigationTimingTargetKey) -> Void
        private var onEmptyMapTap: () -> Void
        private var onMapInteraction: () -> Void

        init(
            presentation: AviationMapPresentation,
            legState: Flight.LegState,
            showsDriftReferenceArms: Bool,
            focusRequest: AviationMapFocusRequest,
            chartURL: URL?,
            visualStyle: AviationMapVisualStyle,
            placesEndpointLabelsOutward: Bool,
            etaCalloutOffset: Binding<AviationMapCalloutOffset>,
            vorDMECalloutOffset: Binding<AviationMapCalloutOffset>,
            identificationPointCalloutOffsets: Binding<[IdentificationPointKey: AviationMapCalloutOffset]>,
            identificationContext: AviationMapIdentificationContext?,
            timingTargetContext: AviationMapTimingTargetContext?,
            initialCamera: AviationMapCameraState?,
            preservedCamera: Binding<AviationMapCameraState?>,
            isCameraUserControlled: Binding<Bool>,
            reducesMotion: Bool,
            onSelectIdentificationPoint: @escaping (IdentificationPointKey) -> Void,
            onSelectTimingTarget: @escaping (NavigationTimingTargetKey) -> Void,
            onDismissCallout: @escaping () -> Void,
            onReachIdentificationPoint: @escaping () -> Void,
            onAdjustPilotETA: @escaping (NavigationTimingTargetKey, Int) -> Void,
            onCommitPilotETA: @escaping (NavigationTimingTargetKey) -> Void,
            onEditPilotETA: @escaping (NavigationTimingTargetKey) -> Void,
            onShowPilotETACheck: @escaping (NavigationTimingTargetKey) -> Void,
            onHidePilotETACheck: @escaping (NavigationTimingTargetKey) -> Void,
            onEmptyMapTap: @escaping () -> Void,
            onMapInteraction: @escaping () -> Void
        ) {
            self.presentation = presentation
            self.legState = legState
            self.showsDriftReferenceArms = showsDriftReferenceArms
            self.identificationContext = identificationContext
            self.timingTargetContext = timingTargetContext
            self.lastFocusRequest = focusRequest
            self.chartURL = chartURL
            self.visualStyle = visualStyle
            self.placesEndpointLabelsOutward = placesEndpointLabelsOutward
            self.etaCalloutOffset = etaCalloutOffset
            self.vorDMECalloutOffset = vorDMECalloutOffset
            self.identificationPointCalloutOffsets = identificationPointCalloutOffsets
            cachedIdentificationPointCalloutOffsets = identificationPointCalloutOffsets.wrappedValue
            self.initialCamera = initialCamera
            self.preservedCamera = preservedCamera
            self.isCameraUserControlled = isCameraUserControlled
            self.reducesMotion = reducesMotion
            self.onSelectIdentificationPoint = onSelectIdentificationPoint
            self.onSelectTimingTarget = onSelectTimingTarget
            self.onDismissCallout = onDismissCallout
            self.onReachIdentificationPoint = onReachIdentificationPoint
            self.onAdjustPilotETA = onAdjustPilotETA
            self.onCommitPilotETA = onCommitPilotETA
            self.onEditPilotETA = onEditPilotETA
            self.onShowPilotETACheck = onShowPilotETACheck
            self.onHidePilotETACheck = onHidePilotETACheck
            self.onMapInteraction = onMapInteraction
            self.onEmptyMapTap = onEmptyMapTap
        }

        func updateHandlers(
            onSelectIdentificationPoint: @escaping (IdentificationPointKey) -> Void,
            onSelectTimingTarget: @escaping (NavigationTimingTargetKey) -> Void,
            onDismissCallout: @escaping () -> Void,
            onReachIdentificationPoint: @escaping () -> Void,
            onAdjustPilotETA: @escaping (NavigationTimingTargetKey, Int) -> Void,
            onCommitPilotETA: @escaping (NavigationTimingTargetKey) -> Void,
            onEditPilotETA: @escaping (NavigationTimingTargetKey) -> Void,
            onShowPilotETACheck: @escaping (NavigationTimingTargetKey) -> Void,
            onHidePilotETACheck: @escaping (NavigationTimingTargetKey) -> Void,
            onEmptyMapTap: @escaping () -> Void,
            onMapInteraction: @escaping () -> Void
        ) {
            self.onSelectIdentificationPoint = onSelectIdentificationPoint
            self.onSelectTimingTarget = onSelectTimingTarget
            self.onDismissCallout = onDismissCallout
            self.onReachIdentificationPoint = onReachIdentificationPoint
            self.onAdjustPilotETA = onAdjustPilotETA
            self.onCommitPilotETA = onCommitPilotETA
            self.onEditPilotETA = onEditPilotETA
            self.onShowPilotETACheck = onShowPilotETACheck
            self.onHidePilotETACheck = onHidePilotETACheck
            self.onMapInteraction = onMapInteraction
            self.onEmptyMapTap = onEmptyMapTap
        }

        func mapView(_ mapView: MLNMapView, didFinishLoading style: MLNStyle) {
            installOperationalStyle(style, on: mapView)
            updateNavigationRaster(style, on: mapView)
#if DEBUG
            rasterProof?.styleLoaded(style, on: mapView) { [weak self, weak mapView] in
                self?.rasterProofFlightContext(on: mapView)
            }
            loadedStyleCount += 1
            let layers = [Identifier.routeLayer, Identifier.replacementLayer, Identifier.activeLayer,
                          Identifier.minuteMarkLayer, Identifier.driftReferenceLayer]
            let complete = layers.allSatisfy { style.layer(withIdentifier: $0) != nil }
            let status = "\(complete ? "Ready" : "Missing layers") \(loadedStyleCount)"
            DispatchQueue.main.async { [weak self] in
                self?.styleReloadStatusForUITests?.wrappedValue = status
            }
#endif
        }

        func installOperationalStyle(_ style: MLNStyle, on mapView: MLNMapView) {
            // Sources belong to each loaded style, while this coordinator and
            // its user camera survive reload. A coordinator-wide flag would
            // incorrectly skip restoring all operational layers in the new style.
            guard style.source(withIdentifier: Identifier.routeSource) == nil else { return }
#if DEBUG
            if rasterProof == nil, navigationRaster.input == nil { addChart(to: style) }
#else
            if navigationRaster.input == nil { addChart(to: style) }
#endif
            addRoute(to: style)
            addDriftReferences(to: style)
            addWaypoints(to: style)
            addMinuteMarks(to: style)
            addGPSDisclosure(to: style)
            updateOperationalLayers(in: style)
            updateEndpointAnnotations(on: mapView)
            styleIsReady = true
        }

        func updateNavigationRaster(_ style: MLNStyle, on mapView: MLNMapView) {
#if DEBUG
            guard rasterProof == nil else { return }
#endif
            guard let anchor = style.layer(withIdentifier: Identifier.routeLayer) else { return }
            navigationRaster.update(on: mapView, style: style, below: anchor, bundledURL: chartURL)
        }

        nonisolated func mapView(
            _ mapView: MLNMapView, tileDidTriggerAction operation: MLNTileOperation,
            x: Int, y: Int, z: Int, wrap: Int, overscaledZ: Int, sourceID: String
        ) {
            if operation == .error, sourceID.hasPrefix("navigation-raster-") {
                Task { @MainActor [weak self] in
                    await self?.navigationRaster.tileDidFail(sourceID: sourceID)
                }
            }
#if DEBUG
            if (operation == .endParse || operation == .error), sourceID.hasPrefix("proof-") {
                Task { @MainActor [weak self] in
                    self?.rasterProof?.tileEvent(operation, sourceID: sourceID, z: z, x: x, y: y)
                }
            }
#endif
        }

#if DEBUG
        func mapView(_ mapView: MLNMapView, sourceDidChange source: MLNSource) {
            rasterProof?.sourceDidChange(source.identifier)
        }

        private func rasterProofFlightContext(on mapView: MLNMapView?) -> MapRasterProof.FlightContext {
            let annotations = (mapView?.annotations ?? []).compactMap { annotation -> String? in
                if let endpoint = annotation as? EndpointAnnotation { return "endpoint-\(endpoint.identifier)" }
                if let callout = annotation as? DestinationCalloutAnnotation {
                    return "eta-\(callout.targetID.legID)-\(callout.targetID.targetID)"
                }
                return nil
            }
            return .init(state: String(describing: legState),
                         leg: presentation.activeLeg?.id.uuidString,
                         route: presentation.legs.map { $0.id.uuidString },
                         annotations: annotations.sorted(),
                         userControlled: isCameraUserControlled.wrappedValue)
        }
#endif

        func mapViewDidFinishRenderingFrame(_ mapView: MLNMapView, fullyRendered: Bool) {
#if DEBUG
            seedPositionCheckCameraForUITests(on: mapView)
            publishRendererObservation(on: mapView)
#endif
            if applyPendingPositionCheckRestoration(on: mapView) { return }
            positionCheckSession?.rendererBecameReady()
#if DEBUG && targetEnvironment(simulator)
            recordNavigationFixtureViewport(on: mapView)
#endif
            // Fit against the laid-out viewport instead of the zero-sized view
            // that can exist when a restored tab first receives its style.
            guard styleIsReady, needsInitialFocus, mapView.window != nil, !mapView.bounds.isEmpty else { return }
            needsInitialFocus = false
            if isCameraUserControlled.wrappedValue, let initialCamera {
                restore(initialCamera, on: mapView)
            } else if case .replacementReview = lastFocusRequest.mode {
                scheduleReplacementReviewFit(on: mapView)
            } else if amendmentOverlay?.isHidden == false,
                      amendmentOverlay?.pending?.isActivated != true,
                      case .amendment(let coordinates) = lastFocusRequest.mode {
                // A partway departure leaves its preparation focus request behind.
                // Recreating the map for Undo must frame the restored operational
                // leg once activated, rather than replay that stale overview.
                focusAmendment(coordinates, on: mapView)
            } else {
                focusLeg(on: mapView, animated: false)
            }
        }

#if DEBUG && targetEnvironment(simulator)
        private var recordedFixtureViewport: String?
        private var didSeedNavigationFixtureCamera = false

        private func recordNavigationFixtureViewport(on mapView: MLNMapView) {
            guard styleIsReady, !needsInitialFocus, mapView.window != nil, !mapView.bounds.isEmpty,
                  presentation.gpsDisclosureOverlay == nil, legState == .active,
                  initialCamera == nil, abs(mapView.zoomLevel - 10.5) < 0.000001,
                  let fixture = PositionCheckNavigationFixture.current,
                  let leg = fixture.plan.legs.first,
                  let id = fixture.environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] else { return }
            let signature = "\(mapView.bounds)-\(mapView.centerCoordinate)-\(mapView.zoomLevel)-\(mapView.direction)"
            guard recordedFixtureViewport == nil else { return }
            recordedFixtureViewport = signature
            let source = PositionCheckNavigationSource(scenario: fixture.scenario,
                                                       start: leg.departure.position, end: leg.arrival.position)
            // Header and lower chart controls are occlusions, not usable chart edges.
            let usable = mapView.bounds.inset(by: UIEdgeInsets(top: 80, left: 8, bottom: 58, right: 8))
            let points = (0..<60).map { second -> [String: Any] in
                let sample = source.sample(at: Double(second))
                let point = mapView.convert(CLLocationCoordinate2D(latitude: sample.coordinate.latitudeDegrees,
                                                                  longitude: sample.coordinate.longitudeDegrees),
                                            toPointTo: mapView)
                // Conservative envelope for the approved future 40-point aircraft plus 8-point margin.
                let marker = CGRect(x: point.x - 28, y: point.y - 28, width: 56, height: 56)
                return ["second": second, "x": point.x, "y": point.y,
                        "fullMarkerVisible": usable.contains(marker), "centerOutsideMap": !mapView.bounds.contains(point)]
            }
            let values: [String: Any] = [
                "scenario": fixture.scenario.rawValue, "launchID": id,
                "camera": [mapView.centerCoordinate.latitude, mapView.centerCoordinate.longitude,
                           mapView.zoomLevel, mapView.direction, mapView.camera.pitch],
                "userControlled": isCameraUserControlled.wrappedValue,
                "mapBounds": [mapView.bounds.width, mapView.bounds.height],
                "usableBounds": [usable.minX, usable.minY, usable.width, usable.height], "samples": points
            ]
            do {
                let directory = URL.temporaryDirectory.appending(path: id, directoryHint: .isDirectory)
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try JSONSerialization.data(withJSONObject: values, options: [.sortedKeys, .prettyPrinted])
                    .write(to: directory.appending(path: "position-check-viewport.json"), options: .atomic)
            } catch {
                assertionFailure("Position Check fixture viewport evidence failed: \(error)")
            }
        }
#endif

        func mapView(_ mapView: MLNMapView, regionWillChangeAnimated animated: Bool) {
            cameraTransitionInFlight = animated
            let hasActiveGesture = mapView.gestureRecognizers?.contains {
                $0.state == .began || $0.state == .changed
            } ?? false
            if hasActiveGesture {
                positionCheckSession?.manualCameraInput()
                cameraRevision = UUID()
                let revision = cameraRevision
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.cameraRevision == revision else { return }
                    self.isCameraUserControlled.wrappedValue = true
                    self.onDismissCallout()
                    self.onMapInteraction()
                }
            }
        }

        func mapViewRegionIsChanging(_ mapView: MLNMapView) {
            if amendmentOverlay?.isHidden == false { amendmentOverlay?.setNeedsDisplay() }
            let hasActiveGesture = mapView.gestureRecognizers?.contains {
                $0.state == .began || $0.state == .changed
            } ?? false
            guard hasActiveGesture else { return }
            onMapInteraction()
        }

        @objc func didTapMapBackground(_ recognizer: UITapGestureRecognizer) {
            onMapInteraction()
            if let amendmentOverlay, amendmentOverlay.presentation != nil, let map = amendmentOverlay.map {
                if let input = amendmentOverlay.input(at: recognizer.location(in: map)) {
                    onAmendmentPlot(input)
                }
            } else {
                onEmptyMapTap()
                onDismissCallout()
            }
        }

        @objc func didPressAmendmentPoint(_ recognizer: UILongPressGestureRecognizer) {
            guard let overlay = amendmentOverlay, let map = overlay.map else { return }
            let location = recognizer.location(in: map)
            switch recognizer.state {
            case .began:
                pressedAmendmentPoint = overlay.correctionPoint(at: location)
                overlay.heldPointID = pressedAmendmentPoint?.id
                pointPressOrigin = location
                pointPressMoved = false
                onMapInteraction()
            case .changed, .ended:
                guard let point = pressedAmendmentPoint else { return }
                pointPressMoved = pointPressMoved || hypot(location.x - pointPressOrigin.x, location.y - pointPressOrigin.y) > 6
                if var input = overlay.input(at: location) {
                    input.correction = pointPressMoved ? .move(point.id) : .offerDelete(point.id)
                    if recognizer.state == .ended {
                        overlay.dragPreview = nil
                        overlay.heldPointID = nil
                        pressedAmendmentPoint = nil
                        if pointPressMoved {
                            onAmendmentPlot(input)
                        } else {
                            offerPointDeletion(point, on: map)
                        }
                    } else if pointPressMoved, let presentation = overlay.presentation {
                        // Preview is disposable. Only release commits one validated history entry.
                        var draft = presentation.draft
                        draft.update(.plot(input), route: presentation.route)
                        overlay.dragPreview = .init(draft: draft, route: presentation.route,
                                                    isPlotting: presentation.isPlotting,
                                                    showsDrift: presentation.showsDrift)
                    }
                }
            case .cancelled, .failed:
                overlay.heldPointID = nil
                overlay.dragPreview = nil
                pressedAmendmentPoint = nil
            default: break
            }
        }

        private func offerPointDeletion(_ point: RouteAmendmentDraft.CorrectionPoint, on map: MLNMapView) {
            var responder: UIResponder? = map
            while let current = responder, !(current is UIViewController) { responder = current.next }
            guard let presenter = responder as? UIViewController, presenter.presentedViewController == nil else { return }
            let usesAlert = map.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
            let offer = UIAlertController(title: point.name, message: nil,
                                          preferredStyle: usesAlert ? .alert : .actionSheet)
            offer.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
                self?.onAmendmentCorrection(.removePoint(point.id))
            })
            offer.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            let anchor = map.convert(CLLocationCoordinate2D(latitude: point.position.latitudeDegrees,
                                                           longitude: point.position.longitudeDegrees), toPointTo: map)
            offer.popoverPresentationController?.sourceView = map
            offer.popoverPresentationController?.sourceRect = CGRect(x: anchor.x - 9, y: anchor.y - 9, width: 18, height: 18)
            presenter.present(offer, animated: !UIAccessibility.isReduceMotionEnabled)
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard gestureRecognizer is UILongPressGestureRecognizer,
                  let map = amendmentOverlay?.map else { return true }
            return amendmentOverlay?.correctionPoint(at: gestureRecognizer.location(in: map)) != nil
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var view: UIView? = touch.view
            while let current = view {
                if current is UIControl || current is MLNAnnotationView {
                    return false
                }
                view = current.superview
            }
            return true
        }

        func mapView(_ mapView: MLNMapView, regionDidChangeAnimated animated: Bool) {
            cameraTransitionInFlight = false
            if amendmentOverlay?.isHidden == false { amendmentOverlay?.setNeedsDisplay() }
            guard styleIsReady else { return }
            let camera = AviationMapCameraState(
                center: AviationMapCoordinate(
                    latitude: mapView.centerCoordinate.latitude,
                    longitude: mapView.centerCoordinate.longitude
                ),
                zoomLevel: mapView.zoomLevel,
                direction: mapView.direction,
                pitch: mapView.camera.pitch
            )
            let revision = cameraRevision
            let sessionRevision = positionCheckSession?.revision
            DispatchQueue.main.async { [weak self, weak mapView] in
                guard let self, let mapView, self.cameraRevision == revision,
                      self.positionCheckSession?.revision == sessionRevision else { return }
                self.preservedCamera.wrappedValue = camera
                self.constrainEtaCallout(on: mapView)
                self.constrainVORDMECallout(on: mapView)
                self.constrainIdentificationPointCallouts(on: mapView)
            }
        }

        func mapView(_ mapView: MLNMapView, viewFor annotation: MLNAnnotation) -> MLNAnnotationView? {
            if let annotation = annotation as? VORDMECalloutAnnotation {
                let callout = VORDMECalloutAnnotationView(
                    annotation: annotation,
                    offset: vorDMECalloutOffset.wrappedValue
                ) { [weak self, weak mapView] proposed, size in
                    guard let self, let mapView else { return proposed }
                    let constrained = self.constrainedVORDMECalloutOffset(proposed, size: size, on: mapView)
                    publishMapContext { [weak self] in
                        self?.vorDMECalloutOffset.wrappedValue = constrained
                    }
                    return constrained
                }
                vorDMECalloutView = callout
                return callout
            }
            if let annotation = annotation as? EndpointAnnotation {
                let identifier = "endpoint-\(annotation.identifier.uuidString)"
                let destinationTargetID = presentation.destinationTarget.id
                return EndpointAnnotationView(
                    annotation: annotation,
                    reuseIdentifier: identifier,
                    visualStyle: visualStyle,
                    placesLabelOutward: placesEndpointLabelsOutward,
                    mapTraits: mapView.traitCollection,
                    onSelectDestination: { [weak self] in
                        self?.onSelectTimingTarget(destinationTargetID)
                    }
                )
            }
            if let annotation = annotation as? DestinationCalloutAnnotation {
                let callout = DestinationCalloutAnnotationView(
                    annotation: annotation,
                    visualStyle: visualStyle,
                    compactHeight: usesCompactEditorHeight(on: mapView),
                    offset: etaCalloutOffset.wrappedValue,
                    context: timingTargetContext?.target.id == presentation.destinationTarget.id
                        ? timingTargetContext : nil,
                    onSelect: onSelectTimingTarget,
                    onAdjust: onAdjustPilotETA,
                    onCommit: onCommitPilotETA,
                    onEdit: onEditPilotETA,
                    onShowCheck: onShowPilotETACheck,
                    onHideCheck: onHidePilotETACheck
                ) { [weak self, weak mapView] proposedOffset, size in
                    guard let self, let mapView else { return proposedOffset }
                    let constrained = self.constrainedEtaCalloutOffset(
                        proposedOffset,
                        calloutSize: size,
                        on: mapView
                    )
                    publishMapContext { [weak self] in
                        self?.etaCalloutOffset.wrappedValue = constrained
                    }
                    return constrained
                }
                etaCalloutView = callout
                return callout
            }
            if let annotation = annotation as? MinuteLabelAnnotation {
                return MinuteLabelAnnotationView(annotation: annotation, visualStyle: visualStyle)
            }
            if let annotation = annotation as? IdentificationPointSymbolAnnotation {
                return IdentificationPointSymbolAnnotationView(
                    annotation: annotation,
                    visualStyle: visualStyle,
                    onSelect: onSelectIdentificationPoint
                )
            }
            if let annotation = annotation as? IdentificationPointLabelAnnotation {
                let savedOffset = cachedIdentificationPointCalloutOffsets[annotation.point.id]
                    ?? identificationPointCalloutOffsets.wrappedValue[annotation.point.id]
                    ?? visualStyle.defaultIdentificationPointCalloutOffset
                return IdentificationPointLabelAnnotationView(
                    annotation: annotation,
                    visualStyle: visualStyle,
                    compactHeight: usesCompactEditorHeight(on: mapView),
                    offset: savedOffset,
                    context: identificationContext?.pointID == annotation.point.id ? identificationContext : nil,
                    targetContext: timingTargetContext?.target.id.targetID == annotation.point.id.identificationPointID
                        && timingTargetContext?.target.id.legID == annotation.point.id.legID
                        ? timingTargetContext : nil,
                    onSelect: onSelectIdentificationPoint,
                    onReach: onReachIdentificationPoint,
                    onAdjust: onAdjustPilotETA,
                    onCommit: onCommitPilotETA,
                    onEdit: onEditPilotETA,
                    onRevise: onSelectTimingTarget,
                    onShowCheck: onShowPilotETACheck,
                    onHideCheck: onHidePilotETACheck
                ) { [weak self, weak mapView] proposed, size in
                    guard let self, let mapView else { return proposed }
                    let constrained = self.constrainedIdentificationPointOffset(
                        proposed,
                        calloutSize: size,
                        point: annotation.point,
                        on: mapView
                    )
                    self.cachedIdentificationPointCalloutOffsets[annotation.point.id] = constrained
                    publishMapContext { [weak self] in
                        self?.identificationPointCalloutOffsets.wrappedValue[annotation.point.id] = constrained
                    }
                    return constrained
                }
            }
            return nil
        }

        func update(
            presentation requestedPresentation: AviationMapPresentation,
            legState: Flight.LegState,
            showsDriftReferenceArms: Bool,
            identificationContext: AviationMapIdentificationContext?,
            timingTargetContext: AviationMapTimingTargetContext?,
            focusRequest: AviationMapFocusRequest,
            reducesMotion: Bool,
            departureHeaderChanged: Bool,
            mapView: MLNMapView
        ) {
            var presentation = requestedPresentation
            let awaitingCapture = positionCheckSession?.original != nil && positionCheckSession?.snapshot == nil
            if awaitingCapture, presentation.gpsDisclosureOverlay != nil {
                positionCheckSession?.rendererBecameReady()
                if positionCheckSession?.snapshot == nil {
                    // Do not render or fit GPS against a zero-sized/new renderer.
                    presentation.gpsDisclosureOverlay = nil
                }
            }
            self.reducesMotion = reducesMotion
            let becameActive = self.legState == .ready && legState == .active
            let activeLegChanged = self.presentation.activeLeg?.id != presentation.activeLeg?.id
            let legStateChanged = self.legState != legState
            let presentationChanged = self.presentation != presentation
            let driftVisibilityChanged = self.showsDriftReferenceArms != showsDriftReferenceArms
            let identificationContextChanged = self.identificationContext != identificationContext
            let timingTargetContextChanged = self.timingTargetContext != timingTargetContext
            self.presentation = presentation
            self.legState = legState
            self.showsDriftReferenceArms = showsDriftReferenceArms
            self.identificationContext = identificationContext
            self.timingTargetContext = timingTargetContext
            amendmentOverlay?.showsPartwayDepartureLabel = timingTargetContext?.target.id != presentation.destinationTarget.id
            if activeLegChanged {
                cachedIdentificationPointCalloutOffsets = identificationPointCalloutOffsets.wrappedValue
            }

            guard styleIsReady else {
                lastFocusRequest = focusRequest
                return
            }

            if presentationChanged, let style = mapView.style {
                if presentation.gpsDisclosureOverlay != nil {
                    positionCheckSession?.disclosureBegan()
                }
                updateShapes(in: style)
            }
            if driftVisibilityChanged, let layer = mapView.style?.layer(withIdentifier: Identifier.driftReferenceLayer) as? MLNLineStyleLayer {
                layer.isVisible = amendmentOverlay?.presentation == nil && showsDriftReferenceArms
            }
            // Apply A before constructing annotations. Their initial constraint
            // handler must project against A, never the temporary disclosure view.
            let isRestoringPositionCheck = applyPendingPositionCheckRestoration(on: mapView)
            if presentationChanged || legStateChanged || identificationContextChanged || timingTargetContextChanged {
                updateEndpointAnnotations(on: mapView, preservingMapContent:
                    !presentationChanged && !legStateChanged && !identificationContextChanged)
            }

            // Replacement legs use the same animated track-up transition as source legs.
            if isRestoringPositionCheck { return }
            if requestedPresentation.gpsDisclosureOverlay != nil, presentation.gpsDisclosureOverlay == nil { return }
            // Amendment overview fitting belongs to explicit preparation/review requests.
            if becameActive || (activeLegChanged && legState == .active) {
                focusLeg(
                    on: mapView,
                    animated: !reducesMotion,
                    duration: activeLegChanged ? 1.0 : nil
                )
            } else if activeLegChanged && legState == .ready {
                focusLeg(on: mapView, animated: !reducesMotion)
            } else if departureHeaderChanged, !isCameraUserControlled.wrappedValue,
                      case .amendment(let coordinates) = focusRequest.mode {
                focusAmendment(coordinates, on: mapView)
            } else if lastFocusRequest.id != focusRequest.id {
                switch focusRequest.mode {
                case .leg:
                    focusLeg(on: mapView, animated: !reducesMotion)
                case .nextLeg:
                    focusNextLeg(on: mapView)
                case .waypoint:
                    focusWaypoint(on: mapView)
                case .overview:
                    focusOverview(on: mapView)
                case .timingTarget(let coordinate):
                    focusTimingTarget(coordinate, on: mapView)
                case .amendment(let coordinates):
                    focusAmendment(coordinates, on: mapView)
                case .replacementReview:
                    break // Fit after MapLibre has laid out the resized review viewport.
                case .positionCheck(let aircraft, let intercept):
                    _ = (aircraft, intercept) // Legacy request consumed; disclosure policy runs below.
#if DEBUG
                case .styleReloadFixture:
                    DispatchQueue.main.async { [weak self, weak mapView] in
                        self?.styleReloadStatusForUITests?.wrappedValue = "Loading"
                        mapView?.reloadStyle(nil)
                    }
#endif
                }
            }
            if let overlay = presentation.gpsDisclosureOverlay {
                considerPositionCheckViewport(overlay, on: mapView)
            }
            lastFocusRequest = focusRequest
            scheduleReplacementReviewFit(on: mapView)
        }

        private func scheduleReplacementReviewFit(on mapView: MLNMapView) {
            guard case .replacementReview = lastFocusRequest.mode, canFitReplacementReview,
                  !replacementReviewFitScheduled,
                  fittedReplacementReview?.requestID != lastFocusRequest.id ||
                    fittedReplacementReview?.viewport != mapView.bounds.size else { return }
            replacementReviewFitScheduled = true
            let revision = cameraRevision
            let sessionRevision = positionCheckSession?.revision
            DispatchQueue.main.async { [weak self, weak mapView] in
                guard let self else { return }
                self.replacementReviewFitScheduled = false
                guard self.cameraRevision == revision, self.positionCheckSession?.revision == sessionRevision else { return }
                guard let mapView, self.canFitReplacementReview,
                      case .replacementReview(let focus) = self.lastFocusRequest.mode else { return }
                let size = CGSize(width: mapView.bounds.width, height: mapView.bounds.height - self.topUnderlap)
                guard size.width > 72, size.height > 36 else { return }
                self.fittedReplacementReview = (self.lastFocusRequest.id, mapView.bounds.size)
                // Reserve label space even when the compact console changes the map height on entry.
                let bottom = min(focus.bottomPadding, (size.height - 36) / 2)
                let top = min(focus.topPadding, size.height - bottom - 36)
                let points = focus.coordinates.map(self.coordinate)
                mapView.setVisibleCoordinates(
                    points, count: UInt(points.count),
                    edgePadding: UIEdgeInsets(top: top + self.topUnderlap, left: 36, bottom: bottom, right: 36),
                    direction: mapView.direction, duration: 0,
                    animationTimingFunction: nil, completionHandler: nil
                )
            }
        }

        private var canFitReplacementReview: Bool {
            styleIsReady && !isCameraUserControlled.wrappedValue && amendmentOverlay?.presentation?.draft.step == .review
                && amendmentOverlay?.presentation?.draft.legPanel == nil
        }

        private func addChart(to style: MLNStyle) {
            guard let chartURL,
                  let pmtilesURL = URL(string: "pmtiles://\(chartURL.absoluteString)") else {
                return
            }
            let source = MLNRasterTileSource(
                identifier: Identifier.chartSource,
                configurationURL: pmtilesURL,
                tileSize: 256
            )
            style.addSource(source)
            style.addLayer(MLNRasterStyleLayer(identifier: Identifier.chartLayer, source: source))
        }

        private func addRoute(to style: MLNStyle) {
            let source = MLNShapeSource(
                identifier: Identifier.routeSource,
                shape: routeShape(),
                options: nil
            )
            style.addSource(source)

            let planned = MLNLineStyleLayer(identifier: Identifier.routeLayer, source: source)
            planned.predicate = NSPredicate(format: "routeRole != %@ AND legIndex != %d",
                                            AviationMapLeg.RouteRole.replacement.rawValue, presentation.activeLegIndex)
            planned.lineColor = NSExpression(forConstantValue: UIColor.black.withAlphaComponent(0.45))
            planned.lineWidth = NSExpression(forConstantValue: 3)
            planned.lineJoin = NSExpression(forConstantValue: "round")
            planned.lineCap = NSExpression(forConstantValue: "round")
            style.addLayer(planned)

            let replacement = MLNLineStyleLayer(identifier: Identifier.replacementLayer, source: source)
            replacement.predicate = NSPredicate(format: "routeRole == %@ AND legIndex != %d",
                                                AviationMapLeg.RouteRole.replacement.rawValue, presentation.activeLegIndex)
            let replacementStyle = AviationMapRouteStyle(role: .replacement, isActive: false)
            replacement.lineColor = NSExpression(forConstantValue: replacementStyle.color)
            replacement.lineWidth = NSExpression(forConstantValue: replacementStyle.width)
            replacement.lineJoin = NSExpression(forConstantValue: "round")
            replacement.lineCap = NSExpression(forConstantValue: "round")
            style.addLayer(replacement)

            let active = MLNLineStyleLayer(identifier: Identifier.activeLayer, source: source)
            active.predicate = NSPredicate(format: "legIndex == %d", presentation.activeLegIndex)
            active.lineColor = NSExpression(forConstantValue: activeRouteColor)
            active.lineWidth = NSExpression(forConstantValue: visualStyle.activeLegWidth)
            active.lineJoin = NSExpression(forConstantValue: "round")
            active.lineCap = NSExpression(forConstantValue: "round")
            style.addLayer(active)

            let previewSource = MLNShapeSource(
                identifier: Identifier.previewSource,
                shape: previewShape(),
                options: nil
            )
            style.addSource(previewSource)
            let preview = MLNLineStyleLayer(identifier: Identifier.previewLayer, source: previewSource)
            preview.lineColor = NSExpression(forConstantValue: visualStyle.nextLegAccentColor)
            preview.lineWidth = NSExpression(forConstantValue: 4)
            preview.lineOpacity = NSExpression(forConstantValue: 0.9)
            preview.lineDashPattern = NSExpression(forConstantValue: [1.5, 1.5])
            preview.lineCap = NSExpression(forConstantValue: "round")
            style.addLayer(preview)
        }

        private func addWaypoints(to style: MLNStyle) {
            let source = MLNShapeSource(
                identifier: Identifier.waypointSource,
                shape: waypointShape(),
                options: nil
            )
            style.addSource(source)
            let points = MLNCircleStyleLayer(identifier: Identifier.waypointLayer, source: source)
            points.circleRadius = NSExpression(forConstantValue: 4)
            points.circleColor = NSExpression(forConstantValue: UIColor.white.withAlphaComponent(0.85))
            points.circleStrokeColor = NSExpression(forConstantValue: UIColor.black.withAlphaComponent(0.7))
            points.circleStrokeWidth = NSExpression(forConstantValue: 1.5)
            style.addLayer(points)
        }

        private func addDriftReferences(to style: MLNStyle) {
            let source = MLNShapeSource(
                identifier: Identifier.driftReferenceSource,
                shape: driftReferenceShape(),
                options: nil
            )
            style.addSource(source)
            let layer = MLNLineStyleLayer(identifier: Identifier.driftReferenceLayer, source: source)
            layer.lineColor = NSExpression(forConstantValue: visualStyle.driftReferenceColor)
            layer.lineOpacity = NSExpression(forConstantValue: visualStyle.driftReferenceOpacity)
            layer.lineWidth = NSExpression(forConstantValue: visualStyle.driftReferenceWidth)
            layer.lineDashPattern = NSExpression(forConstantValue: [2, 2])
            layer.lineCap = NSExpression(forConstantValue: "round")
            layer.isVisible = showsDriftReferenceArms
            style.addLayer(layer)
        }

        private func addMinuteMarks(to style: MLNStyle) {
            let source = MLNShapeSource(
                identifier: Identifier.minuteMarkSource,
                shape: minuteMarkShape(),
                options: nil
            )
            style.addSource(source)

            let casing = MLNLineStyleLayer(identifier: Identifier.minuteMarkCasingLayer, source: source)
            casing.lineColor = NSExpression(
                forConstantValue: visualStyle.minuteTickCasingColor.withAlphaComponent(
                    visualStyle.minuteTickCasingOpacity
                )
            )
            casing.lineWidth = NSExpression(forConstantValue: visualStyle.minuteTickCasingWidth)
            casing.lineCap = NSExpression(forConstantValue: "round")
            style.addLayer(casing)

            let marks = MLNLineStyleLayer(identifier: Identifier.minuteMarkLayer, source: source)
            marks.lineColor = NSExpression(forConstantValue: visualStyle.minuteTickColor)
            marks.lineWidth = NSExpression(forConstantValue: visualStyle.minuteTickWidth)
            marks.lineCap = NSExpression(forConstantValue: "round")
            style.addLayer(marks)
        }

        private func updateShapes(in style: MLNStyle) {
            (style.source(withIdentifier: Identifier.routeSource) as? MLNShapeSource)?.shape = routeShape()
            (style.source(withIdentifier: Identifier.previewSource) as? MLNShapeSource)?.shape = previewShape()
            (style.source(withIdentifier: Identifier.waypointSource) as? MLNShapeSource)?.shape = waypointShape()
            (style.source(withIdentifier: Identifier.minuteMarkSource) as? MLNShapeSource)?.shape = minuteMarkShape()
            (style.source(withIdentifier: Identifier.driftReferenceSource) as? MLNShapeSource)?.shape = driftReferenceShape()
            (style.source(withIdentifier: Identifier.gpsAccuracySource) as? MLNShapeSource)?.shape = gpsAccuracyShape()
            (style.source(withIdentifier: Identifier.gpsMarkerSource) as? MLNShapeSource)?.shape = gpsMarkerShape()
            (style.source(withIdentifier: Identifier.gpsRecoverySource) as? MLNShapeSource)?.shape = gpsRecoveryShape()
            (style.source(withIdentifier: Identifier.gpsInterceptSource) as? MLNShapeSource)?.shape = gpsInterceptShape()
            (style.layer(withIdentifier: Identifier.activeLayer) as? MLNLineStyleLayer)?.predicate =
                NSPredicate(format: "legIndex == %d", presentation.activeLegIndex)
            (style.layer(withIdentifier: Identifier.activeLayer) as? MLNLineStyleLayer)?.lineColor =
                NSExpression(forConstantValue: activeRouteColor)
            (style.layer(withIdentifier: Identifier.routeLayer) as? MLNLineStyleLayer)?.predicate =
                NSPredicate(format: "routeRole != %@ AND legIndex != %d",
                            AviationMapLeg.RouteRole.replacement.rawValue, presentation.activeLegIndex)
            (style.layer(withIdentifier: Identifier.replacementLayer) as? MLNLineStyleLayer)?.predicate =
                NSPredicate(format: "routeRole == %@ AND legIndex != %d",
                            AviationMapLeg.RouteRole.replacement.rawValue, presentation.activeLegIndex)
        }

        private func addGPSDisclosure(to style: MLNStyle) {
            let recoverySource = MLNShapeSource(
                identifier: Identifier.gpsRecoverySource,
                shape: gpsRecoveryShape(),
                options: nil
            )
            style.addSource(recoverySource)
            let recoveryLayer = MLNLineStyleLayer(identifier: Identifier.gpsRecoveryLayer, source: recoverySource)
            recoveryLayer.lineColor = NSExpression(forConstantValue: UIColor.systemOrange)
            recoveryLayer.lineWidth = NSExpression(forConstantValue: 3)
            recoveryLayer.lineDashPattern = NSExpression(forConstantValue: [2, 2])
            recoveryLayer.lineCap = NSExpression(forConstantValue: "round")
            style.addLayer(recoveryLayer)

            let interceptSource = MLNShapeSource(
                identifier: Identifier.gpsInterceptSource,
                shape: gpsInterceptShape(),
                options: nil
            )
            style.addSource(interceptSource)
            let interceptLayer = MLNCircleStyleLayer(identifier: Identifier.gpsInterceptLayer, source: interceptSource)
            interceptLayer.circleRadius = NSExpression(forConstantValue: 8)
            interceptLayer.circleColor = NSExpression(forConstantValue: UIColor.systemBackground)
            interceptLayer.circleStrokeColor = NSExpression(forConstantValue: UIColor.systemOrange)
            interceptLayer.circleStrokeWidth = NSExpression(forConstantValue: 3)
            style.addLayer(interceptLayer)

            let accuracySource = MLNShapeSource(
                identifier: Identifier.gpsAccuracySource,
                shape: gpsAccuracyShape(),
                options: nil
            )
            style.addSource(accuracySource)
            let accuracyLayer = MLNFillStyleLayer(identifier: Identifier.gpsAccuracyLayer, source: accuracySource)
            accuracyLayer.fillColor = NSExpression(forConstantValue: UIColor.systemBlue)
            accuracyLayer.fillOpacity = NSExpression(forConstantValue: 0.14)
            accuracyLayer.fillOutlineColor = NSExpression(forConstantValue: UIColor.systemBlue.withAlphaComponent(0.5))
            style.addLayer(accuracyLayer)

            let markerSource = MLNShapeSource(
                identifier: Identifier.gpsMarkerSource,
                shape: gpsMarkerShape(),
                options: nil
            )
            style.addSource(markerSource)
            let visualHalo = MLNCircleStyleLayer(identifier: Identifier.gpsVisualHaloLayer, source: markerSource)
            visualHalo.circleRadius = NSExpression(forConstantValue: GPSDisclosureMapContract.visualHaloRadius)
            visualHalo.circleColor = NSExpression(forConstantValue: UIColor(red: 1, green: 45 / 255, blue: 85 / 255, alpha: 1))
            visualHalo.circleOpacity = NSExpression(forConstantValue: 0.12)
            visualHalo.circleStrokeColor = NSExpression(forConstantValue: UIColor.systemBlue)
            visualHalo.circleStrokeOpacity = NSExpression(forConstantValue: 0)
            visualHalo.circleStrokeWidth = NSExpression(forConstantValue: 0)
            style.addLayer(visualHalo)
            if let aircraft = UIImage(named: "PositionCheckAircraft")?.withRenderingMode(.alwaysOriginal),
               let neutral = UIImage(named: "PositionCheckNeutral")?.withRenderingMode(.alwaysOriginal) {
                style.setImage(aircraft, forName: "position-check-aircraft")
                style.setImage(neutral, forName: "position-check-neutral")
            }
            let directional = MLNSymbolStyleLayer(identifier: Identifier.gpsMarkerLayer, source: markerSource)
            directional.predicate = NSPredicate(format: "directional == YES")
            directional.iconImageName = NSExpression(forConstantValue: "position-check-aircraft")
            directional.iconRotation = NSExpression(forKeyPath: "course")
            directional.iconRotationAlignment = NSExpression(forConstantValue: "map")
            directional.iconAllowsOverlap = NSExpression(forConstantValue: true)
            style.addLayer(directional)

            let neutral = MLNSymbolStyleLayer(identifier: Identifier.gpsNeutralLayer, source: markerSource)
            neutral.predicate = NSPredicate(format: "directional == NO")
            neutral.iconImageName = NSExpression(forConstantValue: "position-check-neutral")
            neutral.iconAllowsOverlap = NSExpression(forConstantValue: true)
            style.addLayer(neutral)
        }

        private func gpsMarkerShape() -> MLNShapeCollectionFeature {
            guard let overlay = presentation.gpsDisclosureOverlay else {
                return MLNShapeCollectionFeature(shapes: [])
            }
            let feature = MLNPointFeature()
            feature.coordinate = coordinate(overlay.coordinate)
            switch overlay.marker {
            case .neutral:
                feature.attributes = ["directional": false]
            case .directional(let course):
                feature.attributes = ["directional": true, "course": course]
            }
            return MLNShapeCollectionFeature(shapes: [feature])
        }

        private func gpsAccuracyShape() -> MLNShapeCollectionFeature {
            guard let overlay = presentation.gpsDisclosureOverlay else {
                return MLNShapeCollectionFeature(shapes: [])
            }
            var coordinates = GPSDisclosureMapContract.accuracyRing(for: overlay).map(coordinate)
            guard coordinates.count >= 4 else { return MLNShapeCollectionFeature(shapes: []) }
            let polygon = MLNPolygonFeature(coordinates: &coordinates, count: UInt(coordinates.count))
            return MLNShapeCollectionFeature(shapes: [polygon])
        }

        private func gpsRecoveryShape() -> MLNShapeCollectionFeature {
            guard let segment = presentation.gpsDisclosureOverlay?.recoverySegment else {
                return MLNShapeCollectionFeature(shapes: [])
            }
            return MLNShapeCollectionFeature(shapes: [lineFeature(from: segment.from, to: segment.to, attributes: [:])])
        }

        private func gpsInterceptShape() -> MLNShapeCollectionFeature {
            guard let intercept = presentation.gpsDisclosureOverlay?.interceptCoordinate else {
                return MLNShapeCollectionFeature(shapes: [])
            }
            let feature = MLNPointFeature()
            feature.coordinate = coordinate(intercept)
            return MLNShapeCollectionFeature(shapes: [feature])
        }

        private func routeShape() -> MLNShapeCollectionFeature {
            MLNShapeCollectionFeature(shapes: presentation.legs.map { leg in
                lineFeature(from: leg.from, to: leg.to,
                            attributes: ["legIndex": leg.index, "routeRole": leg.routeRole.rawValue])
            })
        }

        private func previewShape() -> MLNShapeCollectionFeature {
            guard let leg = presentation.nextLegPreview,
                  AviationMapRouteStyle(role: leg.routeRole == .replacement ? .replacement : .retained,
                                        isActive: false).allowsPreviewAccent else {
                return MLNShapeCollectionFeature(shapes: [])
            }
            let end = AviationMapGeometry.interpolate(from: leg.from, to: leg.to, fraction: 0.35)
            return MLNShapeCollectionFeature(
                shapes: [lineFeature(from: leg.from, to: end, attributes: [:])]
            )
        }

        private var activeRouteColor: UIColor {
            presentation.activeLeg?.routeRole == .replacement
                ? AviationMapRouteStyle(role: .replacement, isActive: true).color : visualStyle.activeLegColor
        }

        private func waypointShape() -> MLNShapeCollectionFeature {
            MLNShapeCollectionFeature(shapes: presentation.waypoints.map { waypoint in
                let feature = MLNPointFeature()
                feature.coordinate = coordinate(waypoint.coordinate)
                return feature
            })
        }

        private func driftReferenceShape() -> MLNShapeCollectionFeature {
            MLNShapeCollectionFeature(shapes: presentation.driftReferenceArms.map { arm in
                lineFeature(from: arm.from, to: arm.to, attributes: [:])
            })
        }

        private func minuteMarkShape() -> MLNShapeCollectionFeature {
            guard let leg = presentation.activeLeg else {
                return MLNShapeCollectionFeature(shapes: [])
            }
            return MLNShapeCollectionFeature(shapes: presentation.minuteMarkers.map { marker in
                let end = minuteMarkEnd(from: marker.coordinate, on: leg, level: marker.level)
                return lineFeature(from: marker.coordinate, to: end, attributes: [:])
            })
        }

        private func minuteMarkEnd(
            from coordinate: AviationMapCoordinate,
            on leg: AviationMapLeg,
            level: AviationMapMinuteMarkLevel
        ) -> AviationMapCoordinate {
            let latitudeRadians = coordinate.latitude * .pi / 180
            let longitudeScale = max(cos(latitudeRadians), 0.2)
            let east = (leg.to.longitude - leg.from.longitude) * longitudeScale
            let north = leg.to.latitude - leg.from.latitude
            let magnitude = max(hypot(east, north), .leastNonzeroMagnitude)
            let length = magnitude * visualStyle.minuteTickLengthFraction(for: level)
            return AviationMapCoordinate(
                latitude: coordinate.latitude - (east / magnitude) * length,
                longitude: coordinate.longitude + (north / magnitude) * length / longitudeScale
            )
        }

        private func focusLeg(
            on mapView: MLNMapView,
            animated: Bool,
            duration: TimeInterval? = nil
        ) {
            guard let leg = presentation.activeLeg else { return }
            publishCameraOwnership(isUserControlled: false)
#if DEBUG && targetEnvironment(simulator)
            if let fixture = PositionCheckNavigationFixture.current, legState == .active,
               leg.id == fixture.plan.legs.first?.id, initialCamera == nil,
               !didSeedNavigationFixtureCamera {
                // All three developer schemes start from the same automatic-owned chart reference.
                // Seed only the first attachment; later focus/restore commands retain their real behavior.
                didSeedNavigationFixtureCamera = true
                needsInitialFocus = false
                let from = WGS84Coordinate(latitudeDegrees: leg.from.latitude, longitudeDegrees: leg.from.longitude)
                let to = WGS84Coordinate(latitudeDegrees: leg.to.latitude, longitudeDegrees: leg.to.longitude)
                let bearing = PositionCheckNavigationSource.bearing(from: from, to: to)
                let midpoint = PositionCheckNavigationSource.destination(
                    from: from, bearing: bearing, meters: PositionCheckNavigationSource.distance(from, to) / 2
                )
                mapView.setCenter(CLLocationCoordinate2D(latitude: midpoint.latitudeDegrees, longitude: midpoint.longitudeDegrees),
                                  zoomLevel: 10.5, direction: bearing, animated: false)
                return
            }
#endif
            if legState == .ready {
                let padding = UIEdgeInsets(top: 185, left: 105, bottom: 115, right: 190)
                if let pending = amendmentOverlay?.pending, pending.isActivated, pending.activeReplacementLegID == nil {
                    // Fit the retained endpoints and reset the prior replacement bearing in one camera update.
                    let endpoints = [coordinate(leg.from), coordinate(leg.to)]
                    mapView.setVisibleCoordinates(
                        endpoints, count: UInt(endpoints.count), edgePadding: paddingIncludingUnderlap(padding), direction: 0,
                        duration: animated ? duration ?? 0.35 : 0,
                        animationTimingFunction: nil, completionHandler: nil
                    )
                } else {
                    fit([leg.from, leg.to], on: mapView, padding: padding, animated: animated)
                    mapView.setDirection(0, animated: animated)
                }
            } else {
                var coordinates = [leg.from, leg.to]
                if let next = presentation.nextLegPreview {
                    coordinates.append(
                        AviationMapGeometry.interpolate(from: next.from, to: next.to, fraction: 0.18)
                    )
                }
                fitTrackUp(
                    coordinates,
                    on: mapView,
                    direction: AviationMapGeometry.bearing(from: leg.from, to: leg.to),
                    padding: UIEdgeInsets(top: 180, left: 75, bottom: 110, right: 120),
                    animated: animated,
                    duration: duration
                )
            }
        }

        private func focusAmendment(_ coordinates: [AviationMapCoordinate], on mapView: MLNMapView) {
            let points = coordinates.map(coordinate)
            let bottomPadding: CGFloat = 38
            let defaultTopPadding = min(150, (mapView.bounds.height - topUnderlap) * 0.35)
            var topPadding = defaultTopPadding
            if let overlay = amendmentOverlay, let pending = overlay.pending,
               let departure = pending.activePartwayDeparture {
                let marker = RouteAmendmentMapOverlay.DepartureMarker(name: departure.name, traits: overlay.traitCollection)
                let requiredTopPadding = pending.departureHeaderInset + marker.anchor.y + 8
                let maximumTopPadding = max(defaultTopPadding, mapView.bounds.height - topUnderlap - bottomPadding - 36)
                topPadding = min(max(defaultTopPadding, requiredTopPadding), maximumTopPadding)
            }
            mapView.setVisibleCoordinates(
                points,
                count: UInt(points.count),
                edgePadding: UIEdgeInsets(top: topPadding + topUnderlap, left: 36, bottom: bottomPadding, right: 48),
                direction: mapView.direction,
                duration: 0,
                animationTimingFunction: nil,
                completionHandler: nil
            )
        }

        private func focusWaypoint(on mapView: MLNMapView) {
            guard let leg = presentation.activeLeg else { return }
            publishCameraOwnership(isUserControlled: false)
            mapView.setCenter(coordinate(leg.to), animated: !reducesMotion)
        }

        private func focusNextLeg(on mapView: MLNMapView) {
            guard let leg = presentation.nextLegPreview else { return }
            publishCameraOwnership(isUserControlled: false)
            fitTrackUp(
                [leg.from, leg.to],
                on: mapView,
                direction: AviationMapGeometry.bearing(from: leg.from, to: leg.to),
                padding: UIEdgeInsets(top: 180, left: 75, bottom: 110, right: 120),
                animated: !reducesMotion
            )
        }

        private func focusOverview(on mapView: MLNMapView) {
            publishCameraOwnership(isUserControlled: false)
            fit(
                presentation.waypoints.map { $0.coordinate },
                on: mapView,
                padding: UIEdgeInsets(top: 120, left: 110, bottom: 85, right: 220),
                animated: !reducesMotion
            )
            mapView.setDirection(0, animated: !reducesMotion)
        }

        private func focusTimingTarget(_ target: AviationMapCoordinate, on mapView: MLNMapView) {
            publishCameraOwnership(isUserControlled: false)
            mapView.setCenter(
                coordinate(target),
                zoomLevel: mapView.zoomLevel,
                direction: mapView.direction,
                animated: !reducesMotion
            )
        }

        private func considerPositionCheckViewport(_ overlay: GPSDisclosureOverlay, on map: MLNMapView) {
            guard positionCheckSession?.hasManualOverride != true,
                  positionCheckViewportTransition == nil, !map.bounds.isEmpty else { return }
            let adapter = PositionCheckCandidateProjection(map: map, overlay: overlay,
                exclusions: positionCheckMapExclusions,
                callouts: [etaCalloutView as UIView?, vorDMECalloutView as UIView?].compactMap { $0 }
                    + endpointAnnotations.compactMap { annotation in
                        annotation is IdentificationPointLabelAnnotation ? map.view(for: annotation) : nil
                    })
            guard adapter.markerSize.width > 0 else { return }
            let currentZoom = map.zoomLevel
            let insets = map.cameraEdgeInsets
            let result = PositionCheckViewportPolicy.evaluate(currentZoom: currentZoom,
                minimumZoom: map.minimumZoomLevel, viewport: map.bounds, project: adapter.project)
            positionCheckViewportResult = result
            if case .zoomOut(let zoom) = result {
                positionCheckCameraSetterCount += 1
                let padding = UIEdgeInsets(top: insets.top - map.contentInset.top,
                    left: insets.left - map.contentInset.left, bottom: insets.bottom - map.contentInset.bottom,
                    right: insets.right - map.contentInset.right)
                // Updates during the flight must not repeatedly retarget the same zoom.
                // Completion rechecks the latest fix/layout unless pilot input took over.
                let transition = UUID()
                positionCheckViewportTransition = transition
                map.setCamera(adapter.camera(at: zoom),
                              withDuration: reducesMotion ? 0 : Self.positionCheckCameraDuration,
                              animationTimingFunction: CAMediaTimingFunction(name: .easeInEaseOut),
                              edgePadding: padding) { [weak self, weak map] in
                    guard let self, let map, self.positionCheckViewportTransition == transition else { return }
                    self.positionCheckViewportTransition = nil
                    if let latest = self.presentation.gpsDisclosureOverlay {
                        self.considerPositionCheckViewport(latest, on: map)
                    }
                }
            }
        }

        private func fit(
            _ coordinates: [AviationMapCoordinate],
            on mapView: MLNMapView,
            padding: UIEdgeInsets,
            animated: Bool
        ) {
            guard let minimumLatitude = coordinates.map(\.latitude).min(),
                  let maximumLatitude = coordinates.map(\.latitude).max(),
                  let minimumLongitude = coordinates.map(\.longitude).min(),
                  let maximumLongitude = coordinates.map(\.longitude).max() else {
                return
            }
            let latitudeMargin = max((maximumLatitude - minimumLatitude) * 0.08, 0.002)
            let longitudeMargin = max((maximumLongitude - minimumLongitude) * 0.08, 0.002)
            let bounds = MLNCoordinateBounds(
                sw: CLLocationCoordinate2D(
                    latitude: minimumLatitude - latitudeMargin,
                    longitude: minimumLongitude - longitudeMargin
                ),
                ne: CLLocationCoordinate2D(
                    latitude: maximumLatitude + latitudeMargin,
                    longitude: maximumLongitude + longitudeMargin
                )
            )
            mapView.setVisibleCoordinateBounds(
                bounds,
                edgePadding: paddingIncludingUnderlap(padding),
                animated: animated,
                completionHandler: nil
            )
        }

        private func paddingIncludingUnderlap(_ padding: UIEdgeInsets) -> UIEdgeInsets {
            var padding = padding
            padding.top += topUnderlap
            return padding
        }

        private func publishCameraOwnership(isUserControlled: Bool) {
            let revision = cameraRevision
            let sessionRevision = positionCheckSession?.revision
            DispatchQueue.main.async { [weak self] in
                guard let self, self.cameraRevision == revision,
                      self.positionCheckSession?.revision == sessionRevision else { return }
                self.isCameraUserControlled.wrappedValue = isUserControlled
            }
        }

        private func fitTrackUp(
            _ coordinates: [AviationMapCoordinate],
            on mapView: MLNMapView,
            direction: CLLocationDirection,
            padding: UIEdgeInsets,
            animated: Bool,
            duration: TimeInterval? = nil
        ) {
            var mapCoordinates = coordinates.map(coordinate)
            let shape = MLNPolylineFeature(
                coordinates: &mapCoordinates,
                count: UInt(mapCoordinates.count)
            )
            let camera = mapView.cameraThatFitsShape(
                shape,
                direction: direction,
                edgePadding: paddingIncludingUnderlap(padding)
            )
            if animated, let duration {
                mapView.setCamera(
                    camera,
                    withDuration: duration,
                    animationTimingFunction: CAMediaTimingFunction(name: .easeInEaseOut)
                )
            } else {
                mapView.setCamera(camera, animated: animated)
            }
        }

        private func usesCompactEditorHeight(on mapView: MLNMapView) -> Bool {
            guard let window = mapView.window else { return false }
            return window.bounds.width > window.bounds.height
        }

        func mapView(_ mapView: MLNMapView, didAdd annotationViews: [MLNAnnotationView]) {
            // MapLibre positions newly added annotations asynchronously. Restore
            // editor hit-test priority after those siblings have actually arrived.
            for annotation in endpointAnnotations {
                guard let view = mapView.view(for: annotation),
                      (view as? DestinationCalloutAnnotationView)?.editingTarget != nil
                        || (view as? IdentificationPointLabelAnnotationView)?.editingTarget != nil else { continue }
                view.superview?.bringSubviewToFront(view)
            }
        }

        private func updateEndpointAnnotations(on mapView: MLNMapView, preservingMapContent: Bool = false) {
            // A live picker must survive draft and moving-minimum updates. Replacing
            // its annotation would interrupt input and discard UIKit contact state.
            let retainedEditors = endpointAnnotations.filter { annotation in
                guard amendmentOverlay?.presentation == nil,
                      let context = timingTargetContext, context.pilotETAState.isEditing else { return false }
                if let view = mapView.view(for: annotation) as? DestinationCalloutAnnotationView,
                   view.editingTarget == context.target.id {
                    view.updateEditor(context, compactHeight: usesCompactEditorHeight(on: mapView))
                    return true
                }
                if let view = mapView.view(for: annotation) as? IdentificationPointLabelAnnotationView,
                   view.editingTarget == context.target.id {
                    view.updateEditor(context, compactHeight: usesCompactEditorHeight(on: mapView))
                    return true
                }
                return false
            }
            if preservingMapContent, !retainedEditors.isEmpty { return }
            let retainedIDs = Set(retainedEditors.map { ObjectIdentifier($0) })
            let removed = endpointAnnotations.filter { !retainedIDs.contains(ObjectIdentifier($0)) }
            if !removed.isEmpty { mapView.removeAnnotations(removed) }
            guard amendmentOverlay?.presentation == nil else {
                endpointAnnotations = []
                return
            }
            endpointAnnotations = presentation.waypoints.compactMap { waypoint in
                guard waypoint.role != .route else { return nil }
                let reference = presentation.endpointReferences.first { $0.waypointID == waypoint.id }
                return EndpointAnnotation(
                    waypoint: waypoint,
                    reference: reference,
                    isActive: legState == .active,
                    isPartwayDeparture: waypoint.id == amendmentOverlay?.pending?.activePartwayDeparture?.id
                )
            }
            if let destination = presentation.waypoints.first(where: { $0.role == .to }),
               let reference = presentation.endpointReferences.first(where: { $0.waypointID == destination.id }) {
                endpointAnnotations.append(VORDMECalloutAnnotation(waypoint: destination, reference: reference))
            }
            var destinationCallout: DestinationCalloutAnnotation?
            if timingTargetContext?.target.id == presentation.destinationTarget.id,
               let destination = presentation.waypoints.first(where: { $0.role == .to }) {
                let reference = presentation.endpointReferences.first { $0.waypointID == destination.id }
                destinationCallout = DestinationCalloutAnnotation(
                    waypoint: destination,
                    reference: reference,
                    targetID: presentation.destinationTarget.id,
                    plannedElapsedSeconds: presentation.destinationTarget.plannedElapsedSeconds,
                    plannedDurationText: presentation.plannedDurationText,
                    committedETASeconds: presentation.destinationTarget.committedETASeconds
                )
            }
            endpointAnnotations.append(contentsOf: presentation.minuteMarkers.compactMap { marker in
                marker.showsLabel ? MinuteLabelAnnotation(marker: marker) : nil
            })
            for point in presentation.identificationPoints {
                endpointAnnotations.append(IdentificationPointSymbolAnnotation(point: point))
                let hasIdentificationCallout = identificationContext?.pointID == point.id
                let hasTimingCallout = timingTargetContext?.target.id.targetID == point.id.identificationPointID
                    && timingTargetContext?.target.id.legID == point.id.legID
                let retainsEditor = hasTimingCallout && !retainedEditors.isEmpty
                if !retainsEditor && (hasIdentificationCallout || hasTimingCallout || point.status == .passedWithoutReport) {
                    endpointAnnotations.append(IdentificationPointLabelAnnotation(point: point))
                }
            }
            if let destinationCallout, retainedEditors.isEmpty {
                endpointAnnotations.append(destinationCallout)
            }
            mapView.addAnnotations(endpointAnnotations)
            endpointAnnotations.append(contentsOf: retainedEditors)
        }

        private func constrainEtaCallout(on mapView: MLNMapView) {
            guard let etaCalloutView else { return }
            let constrained = constrainedEtaCalloutOffset(
                etaCalloutOffset.wrappedValue,
                calloutSize: etaCalloutView.bounds.size,
                on: mapView
            )
            etaCalloutOffset.wrappedValue = constrained
            etaCalloutView.apply(offset: constrained)
        }

        private func constrainVORDMECallout(on mapView: MLNMapView) {
            guard let vorDMECalloutView else { return }
            let constrained = constrainedVORDMECalloutOffset(
                vorDMECalloutOffset.wrappedValue,
                size: vorDMECalloutView.bounds.size,
                on: mapView
            )
            vorDMECalloutOffset.wrappedValue = constrained
            vorDMECalloutView.apply(offset: constrained)
        }

        private func constrainedVORDMECalloutOffset(
            _ proposed: AviationMapCalloutOffset,
            size: CGSize,
            on mapView: MLNMapView
        ) -> AviationMapCalloutOffset {
            guard let destination = presentation.activeFocusTarget else { return proposed }
            let anchor = mapView.convert(coordinate(destination), toPointTo: mapView)
            let bounds = mapView.bounds.inset(by: UIEdgeInsets(top: 125 + topUnderlap, left: 12, bottom: 12, right: 82))
            let halfWidth = size.width / 2
            let halfHeight = size.height / 2
            return AviationMapCalloutOffset(
                x: min(max(proposed.x, bounds.minX + halfWidth - anchor.x), bounds.maxX - halfWidth - anchor.x),
                y: min(max(proposed.y, bounds.minY + halfHeight - anchor.y), bounds.maxY - halfHeight - anchor.y)
            )
        }

        private func constrainIdentificationPointCallouts(on mapView: MLNMapView) {
            for annotation in endpointAnnotations {
                guard let label = annotation as? IdentificationPointLabelAnnotation,
                      let view = mapView.view(for: label) as? IdentificationPointLabelAnnotationView else {
                    continue
                }
                let proposed = cachedIdentificationPointCalloutOffsets[label.point.id]
                    ?? identificationPointCalloutOffsets.wrappedValue[label.point.id]
                    ?? visualStyle.defaultIdentificationPointCalloutOffset
                let constrained = constrainedIdentificationPointOffset(
                    proposed,
                    calloutSize: view.bounds.size,
                    point: label.point,
                    on: mapView
                )
                cachedIdentificationPointCalloutOffsets[label.point.id] = constrained
                identificationPointCalloutOffsets.wrappedValue[label.point.id] = constrained
                view.apply(offset: constrained)
            }
        }

        private func constrainedEtaCalloutOffset(
            _ proposed: AviationMapCalloutOffset,
            calloutSize: CGSize,
            on mapView: MLNMapView
        ) -> AviationMapCalloutOffset {
            guard let destination = presentation.activeFocusTarget else { return proposed }
            let anchor = mapView.convert(coordinate(destination), toPointTo: mapView)
            let halfWidth = calloutSize.width / 2
            let halfHeight = calloutSize.height / 2
            let usableBounds = calloutUsableBounds(for: calloutSize, on: mapView)
            let minimumX = usableBounds.minX + halfWidth - anchor.x
            let maximumX = usableBounds.maxX - halfWidth - anchor.x
            let minimumY = usableBounds.minY + halfHeight - anchor.y
            let maximumY = usableBounds.maxY - halfHeight - anchor.y
            return AviationMapCalloutOffset(
                x: min(max(proposed.x, minimumX), maximumX),
                y: min(max(proposed.y, minimumY), maximumY)
            )
        }

        private func constrainedIdentificationPointOffset(
            _ proposed: AviationMapCalloutOffset,
            calloutSize: CGSize,
            point: AviationMapIdentificationPoint,
            on mapView: MLNMapView
        ) -> AviationMapCalloutOffset {
            let anchor = mapView.convert(coordinate(point.coordinate), toPointTo: mapView)
            let usableBounds = calloutUsableBounds(for: calloutSize, on: mapView)
            let halfWidth = calloutSize.width / 2
            let halfHeight = calloutSize.height / 2
            var constrained = AviationMapCalloutOffset(
                x: min(max(proposed.x, usableBounds.minX + halfWidth - anchor.x), usableBounds.maxX - halfWidth - anchor.x),
                y: min(max(proposed.y, usableBounds.minY + halfHeight - anchor.y), usableBounds.maxY - halfHeight - anchor.y)
            )
            guard identificationContext?.pointID == point.id,
                  let destinationFrame = etaCalloutView?.frame.insetBy(dx: -10, dy: -10) else {
                return constrained
            }
            var candidate = CGRect(
                x: anchor.x + constrained.x - halfWidth,
                y: anchor.y + constrained.y - halfHeight,
                width: calloutSize.width,
                height: calloutSize.height
            )
            guard candidate.intersects(destinationFrame) else { return constrained }

            let leftX = destinationFrame.minX - 12 - calloutSize.width
            let rightX = destinationFrame.maxX + 12
            if leftX >= usableBounds.minX {
                candidate.origin.x = leftX
            } else if rightX + calloutSize.width <= usableBounds.maxX {
                candidate.origin.x = rightX
            } else {
                let aboveY = destinationFrame.minY - 12 - calloutSize.height
                candidate.origin.y = aboveY >= usableBounds.minY
                    ? aboveY
                    : min(destinationFrame.maxY + 12, usableBounds.maxY - calloutSize.height)
            }
            constrained = AviationMapCalloutOffset(
                x: candidate.midX - anchor.x,
                y: candidate.midY - anchor.y
            )
            return constrained
        }

        private func calloutUsableBounds(for size: CGSize, on mapView: MLNMapView) -> CGRect {
            let preferredTop: CGFloat = 125 + topUnderlap
            let preferredRight: CGFloat = 82
            let margin: CGFloat = 12
            return mapView.bounds.inset(
                by: UIEdgeInsets(
                    top: size.height > mapView.bounds.height - preferredTop - margin ? topUnderlap + margin : preferredTop,
                    left: margin,
                    bottom: margin,
                    right: size.width > mapView.bounds.width - margin - preferredRight ? margin : preferredRight
                )
            )
        }

        private func restore(_ camera: AviationMapCameraState, on mapView: MLNMapView) {
            let restoredCamera = mapView.camera
            restoredCamera.centerCoordinate = coordinate(camera.center)
            restoredCamera.heading = camera.direction
            restoredCamera.pitch = camera.pitch
            mapView.setCamera(restoredCamera, withDuration: 0, animationTimingFunction: nil)
            mapView.setZoomLevel(camera.zoomLevel, animated: false)
        }

        private func lineFeature(
            from: AviationMapCoordinate,
            to: AviationMapCoordinate,
            attributes: [String: Any]
        ) -> MLNPolylineFeature {
            var coordinates = [coordinate(from), coordinate(to)]
            let feature = MLNPolylineFeature(coordinates: &coordinates, count: UInt(coordinates.count))
            feature.attributes = attributes
            return feature
        }

        private func coordinate(_ value: AviationMapCoordinate) -> CLLocationCoordinate2D {
            CLLocationCoordinate2D(latitude: value.latitude, longitude: value.longitude)
        }
    }
}

private final class EndpointAnnotation: MLNPointAnnotation {
    let identifier: UUID
    let role: AviationMapWaypoint.Role
    let waypointName: String
    let referenceText: String?
    let isActive: Bool
    let isPartwayDeparture: Bool

    init(
        waypoint: AviationMapWaypoint,
        reference: AviationMapVORDMEReference?,
        isActive: Bool,
        isPartwayDeparture: Bool
    ) {
        identifier = waypoint.id
        role = waypoint.role
        waypointName = waypoint.name
        self.isActive = isActive
        self.isPartwayDeparture = isPartwayDeparture
        if let reference {
            let radial = Int(reference.magneticRadialFromDegrees.rounded())
            referenceText = "\(reference.stationIdentifier) · \(reference.frequencyMHz.formatted(.number.precision(.fractionLength(2...3)))) · \(radial)° · \(reference.slantRangeNauticalMiles.formatted(.number.precision(.fractionLength(1)))) NM"
        } else {
            referenceText = nil
        }
        super.init()
        coordinate = CLLocationCoordinate2D(
            latitude: waypoint.coordinate.latitude,
            longitude: waypoint.coordinate.longitude
        )
    }

    required init?(coder: NSCoder) {
        return nil
    }
}

private final class VORDMECalloutAnnotation: MLNPointAnnotation {
    let titleText: String

    init(waypoint: AviationMapWaypoint, reference: AviationMapVORDMEReference) {
        titleText = reference.compactLabel
        super.init()
        coordinate = CLLocationCoordinate2D(
            latitude: waypoint.coordinate.latitude,
            longitude: waypoint.coordinate.longitude
        )
    }

    required init?(coder: NSCoder) { nil }
}

private final class VORDMECalloutAnnotationView: MLNAnnotationView, UIGestureRecognizerDelegate {
    private var offset: AviationMapCalloutOffset
    private let offsetHandler: (AviationMapCalloutOffset, CGSize) -> AviationMapCalloutOffset

    init(
        annotation: VORDMECalloutAnnotation,
        offset: AviationMapCalloutOffset,
        offsetHandler: @escaping (AviationMapCalloutOffset, CGSize) -> AviationMapCalloutOffset
    ) {
        self.offset = offset
        self.offsetHandler = offsetHandler
        super.init(reuseIdentifier: "vor-dme-callout")
        frame = CGRect(origin: .zero, size: CGSize(width: 236, height: 52))
        backgroundColor = UIColor(red: 1, green: 1, blue: 1, alpha: 0.96)
        layer.cornerRadius = 12
        layer.masksToBounds = true

        let title = UILabel(frame: CGRect(x: 14, y: 8, width: 190, height: 18))
        title.font = .systemFont(ofSize: 13, weight: .bold)
        title.textColor = UIColor(red: 14 / 255, green: 17 / 255, blue: 22 / 255, alpha: 1)
        title.text = annotation.titleText
        addSubview(title)

        let subtitle = UILabel(frame: CGRect(x: 14, y: 28, width: 190, height: 14))
        subtitle.font = .systemFont(ofSize: 10, weight: .medium)
        subtitle.textColor = UIColor(red: 87 / 255, green: 94 / 255, blue: 107 / 255, alpha: 1)
        subtitle.text = "Planned VOR/DME reference"
        addSubview(subtitle)

        let handle = UIImageView(image: UIImage(systemName: "ellipsis"))
        handle.transform = CGAffineTransform(rotationAngle: .pi / 2)
        handle.tintColor = subtitle.textColor
        handle.contentMode = .scaleAspectFit
        handle.frame = CGRect(x: 208, y: 14, width: 16, height: 24)
        addSubview(handle)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.delegate = self
        pan.cancelsTouchesInView = false
        addGestureRecognizer(pan)
        isEnabled = true
        isAccessibilityElement = true
        accessibilityLabel = "Planned VOR DME reference, \(annotation.titleText)"
        accessibilityHint = "Drag to reposition, or use the Reset position action"
        accessibilityCustomActions = [
            UIAccessibilityCustomAction(name: "Reset position", target: self, selector: #selector(resetPosition))
        ]
        apply(offset: offset)
    }

    func apply(offset: AviationMapCalloutOffset) {
        let previous = self.offset
        self.offset = offset
        centerOffset = CGVector(dx: offset.x, dy: offset.y)
        if superview != nil {
            center = CGPoint(x: center.x + offset.x - previous.x, y: center.y + offset.y - previous.y)
        }
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let host = superview else { return }
        let mapView = sequence(first: host, next: { $0.superview }).first { $0 is MLNMapView } as? MLNMapView
        if gesture.state == .began { mapView?.isScrollEnabled = false }
        let translation = gesture.translation(in: host)
        apply(offset: offsetHandler(offset.translated(x: translation.x, y: translation.y), bounds.size))
        gesture.setTranslation(.zero, in: host)
        if gesture.state == .ended || gesture.state == .cancelled || gesture.state == .failed {
            mapView?.isScrollEnabled = true
        }
    }

    @objc private func resetPosition() -> Bool {
        apply(offset: offsetHandler(AviationMapCalloutOffset(x: 0, y: 0), bounds.size))
        return true
    }

    required init?(coder: NSCoder) { nil }
}

private final class EndpointAnnotationView: MLNAnnotationView {
    private let onSelectDestination: () -> Void

    init(
        annotation: EndpointAnnotation,
        reuseIdentifier: String,
        visualStyle: AviationMapVisualStyle,
        placesLabelOutward: Bool,
        mapTraits: UITraitCollection,
        onSelectDestination: @escaping () -> Void
    ) {
        self.onSelectDestination = onSelectDestination
        super.init(reuseIdentifier: reuseIdentifier)
        if annotation.role == .to {
            if annotation.isPartwayDeparture {
                configurePartwayDepartureTarget(annotation, traits: mapTraits)
            } else {
                configureDestination(annotation, visualStyle: visualStyle)
            }
            isAccessibilityElement = true
            accessibilityLabel = "\(annotation.waypointName), arrival ETA target"
            accessibilityTraits = .button
            accessibilityIdentifier = "destination-eta-target"
            addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(selectDestination)))
            isEnabled = true
        } else {
            configureDeparture(annotation, placesLabelOutward: placesLabelOutward)
            isEnabled = false
        }
    }

    @objc private func selectDestination() {
        onSelectDestination()
    }

    private func configureDeparture(_ annotation: EndpointAnnotation, placesLabelOutward: Bool) {
        let label = UILabel()
        label.numberOfLines = 1
        label.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(
            for: .systemFont(ofSize: 12, weight: .bold)
        )
        label.textColor = .label
        label.layer.shadowColor = UIColor.white.cgColor
        label.layer.shadowRadius = 2
        label.layer.shadowOpacity = 1
        label.layer.shadowOffset = .zero
        label.text = annotation.waypointName
        let measured = label.sizeThatFits(CGSize(width: 200, height: 52))
        let labelSize = CGSize(width: measured.width + 10, height: measured.height + 5)
        let size = CGSize(width: labelSize.width + 32, height: max(34, labelSize.height))
        frame = CGRect(origin: .zero, size: size)

        let symbol = WaypointSymbolView(destination: false)
        let symbolX: CGFloat = placesLabelOutward ? labelSize.width + 10 : 4
        symbol.frame = CGRect(x: symbolX, y: bounds.midY - 9, width: 18, height: 18)
        addSubview(symbol)
        let labelX: CGFloat = placesLabelOutward ? 0 : 28
        label.frame = CGRect(x: labelX, y: bounds.midY - labelSize.height / 2, width: labelSize.width, height: labelSize.height)
        addSubview(label)
        centerOffset = placesLabelOutward
            ? CGVector(dx: 13 - bounds.midX, dy: 0)
            : CGVector(dx: bounds.midX - 13, dy: 0)
    }

    private func configureDestination(
        _ annotation: EndpointAnnotation,
        visualStyle: AviationMapVisualStyle
    ) {
        let diameter = (visualStyle.destinationWaypointRadius + 2) * 2
        let waypointLabel = UILabel()
        waypointLabel.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(
            for: .systemFont(ofSize: 13, weight: .bold)
        )
        waypointLabel.textColor = .label
        waypointLabel.text = annotation.waypointName
        waypointLabel.layer.shadowColor = UIColor.white.cgColor
        waypointLabel.layer.shadowRadius = 2
        waypointLabel.layer.shadowOpacity = 1
        waypointLabel.layer.shadowOffset = .zero
        let waypointSize = waypointLabel.sizeThatFits(CGSize(width: 180, height: 20))
        frame = CGRect(origin: .zero, size: CGSize(width: diameter + 8 + waypointSize.width, height: diameter))
        let symbol = WaypointSymbolView(destination: true, visualStyle: visualStyle)
        symbol.frame = CGRect(x: 0, y: 0, width: diameter, height: diameter)
        addSubview(symbol)
        waypointLabel.frame = CGRect(x: diameter + 8, y: bounds.midY - 10, width: waypointSize.width, height: 20)
        addSubview(waypointLabel)
        centerOffset = CGVector(dx: bounds.midX - diameter / 2, dy: bounds.midY - diameter / 2)
    }

    private func configurePartwayDepartureTarget(
        _ annotation: EndpointAnnotation,
        traits: UITraitCollection
    ) {
        // The route overlay draws the marker. Keep the same tappable annotation and ETA action.
        let marker = RouteAmendmentMapOverlay.DepartureMarker(name: annotation.waypointName, traits: traits)
        frame = CGRect(origin: .zero, size: marker.size)
        centerOffset = CGVector(dx: bounds.midX - marker.anchor.x, dy: bounds.midY - marker.anchor.y)
    }

    required init?(coder: NSCoder) {
        return nil
    }
}

private final class WaypointSymbolView: UIView {
    private let destination: Bool
    private let visualStyle: AviationMapVisualStyle

    init(destination: Bool, visualStyle: AviationMapVisualStyle = .default) {
        self.destination = destination
        self.visualStyle = visualStyle
        super.init(frame: .zero)
        backgroundColor = .clear
        isOpaque = false
    }

    override func draw(_ rect: CGRect) {
        let context = UIGraphicsGetCurrentContext()
        let inset: CGFloat = destination ? 5 : 3
        let circle = bounds.insetBy(dx: inset, dy: inset)
        let fillOpacity = destination ? visualStyle.destinationWaypointFillOpacity : 0.88
        let fillColor = destination ? visualStyle.destinationWaypointFillColor : UIColor.systemBackground
        fillColor.withAlphaComponent(fillOpacity).setFill()
        if !destination { context?.fillEllipse(in: circle) }
        let strokeColor = destination ? visualStyle.destinationWaypointStrokeColor : UIColor.label
        let strokeOpacity = destination ? visualStyle.destinationWaypointStrokeOpacity : 1
        strokeColor.withAlphaComponent(strokeOpacity).setStroke()
        context?.setLineWidth(destination ? visualStyle.destinationWaypointStrokeWidth : 2)
        if destination {
            let triangle = UIBezierPath()
            triangle.move(to: CGPoint(x: bounds.midX, y: circle.minY))
            triangle.addLine(to: CGPoint(x: circle.maxX, y: circle.maxY))
            triangle.addLine(to: CGPoint(x: circle.minX, y: circle.maxY))
            triangle.close()
            triangle.lineWidth = visualStyle.destinationWaypointStrokeWidth
            triangle.stroke()
            return
        }
        context?.strokeEllipse(in: circle)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius: CGFloat = 3.5
        let triangle = UIBezierPath()
        triangle.move(to: CGPoint(x: center.x, y: center.y - radius))
        triangle.addLine(to: CGPoint(x: center.x + radius, y: center.y + radius * 0.8))
        triangle.addLine(to: CGPoint(x: center.x - radius, y: center.y + radius * 0.8))
        triangle.close()
        UIColor.systemBlue.setFill()
        triangle.fill()
    }

    required init?(coder: NSCoder) {
        return nil
    }
}

private final class DestinationCalloutAnnotation: MLNPointAnnotation {
    let targetID: NavigationTimingTargetKey
    let plannedElapsedSeconds: Int
    let waypointName: String
    let plannedDurationText: String
    let committedETAText: String?
    let committedETASeconds: Int?
    let referenceText: String?

    init(
        waypoint: AviationMapWaypoint,
        reference: AviationMapVORDMEReference?,
        targetID: NavigationTimingTargetKey,
        plannedElapsedSeconds: Int,
        plannedDurationText: String,
        committedETASeconds: Int?
    ) {
        waypointName = waypoint.name
        self.targetID = targetID
        self.plannedElapsedSeconds = plannedElapsedSeconds
        self.plannedDurationText = plannedDurationText
        self.committedETASeconds = committedETASeconds
        committedETAText = committedETASeconds.map(AviationMapSymbology.formatDuration)
        if let reference {
            referenceText = [
                reference.stationIdentifier,
                reference.serviceAndFrequencyLabel,
                reference.radialAndDistanceLabel,
                reference.provenanceLabel
            ].joined(separator: " · ")
        } else {
            referenceText = nil
        }
        super.init()
        coordinate = CLLocationCoordinate2D(
            latitude: waypoint.coordinate.latitude,
            longitude: waypoint.coordinate.longitude
        )
    }

    required init?(coder: NSCoder) {
        return nil
    }
}

private final class DestinationCalloutAnnotationView: MLNAnnotationView, UIGestureRecognizerDelegate {
    typealias OffsetHandler = (AviationMapCalloutOffset, CGSize) -> AviationMapCalloutOffset

    private var offset: AviationMapCalloutOffset
    private let offsetHandler: OffsetHandler
    private let leader = CAShapeLayer()
    private let onSelect: (NavigationTimingTargetKey) -> Void
    private let targetID: NavigationTimingTargetKey
    private let isExpanded: Bool
    private var hostingController: UIHostingController<TimingTargetCalloutContent>?

    var editingTarget: NavigationTimingTargetKey? {
        guard let context = hostingController?.rootView.context, context.pilotETAState.isEditing else { return nil }
        return context.target.id
    }

    func updateEditor(_ context: AviationMapTimingTargetContext, compactHeight: Bool) {
        guard let host = hostingController else { return }
        host.rootView.context = context
        host.rootView.compactHeight = compactHeight
        let center = self.center
        bounds.size = host.sizeThatFits(in: CGSize(width: 390, height: 560))
        host.view.frame = bounds
        self.center = center
        // Retained editors stay above annotations refreshed by the map.
        layer.zPosition = 1000
        superview?.bringSubviewToFront(self)
        updateLeader()
    }

    override var isAccessibilityElement: Bool {
        get { false }
        set {}
    }

    override var accessibilityElements: [Any]? {
        get { hostingController.map { [$0.view as Any] } }
        set {}
    }

    init(
        annotation: DestinationCalloutAnnotation,
        visualStyle: AviationMapVisualStyle,
        compactHeight: Bool,
        offset: AviationMapCalloutOffset,
        context: AviationMapTimingTargetContext?,
        onSelect: @escaping (NavigationTimingTargetKey) -> Void,
        onAdjust: @escaping (NavigationTimingTargetKey, Int) -> Void,
        onCommit: @escaping (NavigationTimingTargetKey) -> Void,
        onEdit: @escaping (NavigationTimingTargetKey) -> Void,
        onShowCheck: @escaping (NavigationTimingTargetKey) -> Void,
        onHideCheck: @escaping (NavigationTimingTargetKey) -> Void,
        offsetHandler: @escaping OffsetHandler
    ) {
        self.offset = offset
        self.offsetHandler = offsetHandler
        self.onSelect = onSelect
        targetID = annotation.targetID
        isExpanded = context != nil
        super.init(reuseIdentifier: "destination-eta-callout")

        clipsToBounds = false
        layer.masksToBounds = false

        leader.strokeColor = visualStyle.etaCalloutBorderColor
            .withAlphaComponent(visualStyle.etaCalloutBorderOpacity).cgColor
        leader.lineWidth = visualStyle.etaCalloutBorderWidth
        leader.fillColor = UIColor.clear.cgColor
        leader.isHidden = !isExpanded
        layer.insertSublayer(leader, at: 0)

        let target = AviationMapETATarget(
            id: annotation.targetID,
            name: annotation.waypointName,
            plannedElapsedSeconds: annotation.plannedElapsedSeconds,
            committedETASeconds: annotation.committedETASeconds
        )
        let content = TimingTargetCalloutContent(
            target: context?.target ?? target,
            context: context,
            visualStyle: visualStyle,
            accentColor: visualStyle.etaCalloutBorderColor,
            collapsedReferenceText: annotation.referenceText,
            onCollapseOrExpand: { onSelect(annotation.targetID) },
            onAdjust: onAdjust,
            onCommit: onCommit,
            onEdit: onEdit,
            onShowCheck: onShowCheck,
            onHideCheck: onHideCheck
            , onResetPosition: { [weak self] in self?.resetPosition() }, compactHeight: compactHeight
        )
        let host = UIHostingController(rootView: content)
        hostingController = host
        host.view.backgroundColor = .clear
        isAccessibilityElement = false
        host.view.accessibilityViewIsModal = isExpanded
        let fittingSize = host.sizeThatFits(in: CGSize(width: 360, height: 560))
        frame = CGRect(origin: .zero, size: fittingSize)
        host.view.frame = bounds
        addSubview(host.view)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.delegate = self
        pan.cancelsTouchesInView = false
        addGestureRecognizer(pan)
        if !isExpanded {
            addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(selectTarget)))
        }
        isEnabled = true
        apply(offset: offsetHandler(offset, bounds.size))
    }

    @objc private func selectTarget() { onSelect(targetID) }

    func apply(offset: AviationMapCalloutOffset) {
        let previous = self.offset
        self.offset = offset
        centerOffset = CGVector(dx: offset.x, dy: offset.y)
        if superview != nil {
            center = CGPoint(
                x: center.x + offset.x - previous.x,
                y: center.y + offset.y - previous.y
            )
        }
        updateLeader()
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let host = superview else { return }
        let mapView = sequence(first: host, next: { $0.superview })
            .first { $0 is MLNMapView } as? MLNMapView
        if gesture.state == .began {
            mapView?.isScrollEnabled = false
        }
        let translation = gesture.translation(in: host)
        let proposed = offset.translated(x: translation.x, y: translation.y)
        apply(offset: offsetHandler(proposed, bounds.size))
        gesture.setTranslation(.zero, in: host)
        if gesture.state == .ended || gesture.state == .cancelled || gesture.state == .failed {
            mapView?.isScrollEnabled = true
        }
    }

    private func resetPosition() {
        apply(offset: offsetHandler(AviationMapCalloutOffset(x: 0, y: 0), bounds.size))
    }

    private func updateLeader() {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let anchor = CGPoint(x: center.x - offset.x, y: center.y - offset.y)
        let delta = CGPoint(x: anchor.x - center.x, y: anchor.y - center.y)
        let horizontalScale = delta.x == 0 ? .greatestFiniteMagnitude : bounds.width / 2 / abs(delta.x)
        let verticalScale = delta.y == 0 ? .greatestFiniteMagnitude : bounds.height / 2 / abs(delta.y)
        let scale = min(horizontalScale, verticalScale)
        let edge = CGPoint(x: center.x + delta.x * scale, y: center.y + delta.y * scale)
        let path = UIBezierPath()
        path.move(to: edge)
        path.addLine(to: anchor)
        leader.path = path.cgPath
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        false
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard gestureRecognizer is UIPanGestureRecognizer else { return true }
        if touch.view is UIControl { return false }
        return !isExpanded || touch.location(in: self).y <= 58
    }

    required init?(coder: NSCoder) {
        return nil
    }
}

private final class IdentificationPointSymbolAnnotation: MLNPointAnnotation {
    let point: AviationMapIdentificationPoint

    init(point: AviationMapIdentificationPoint) {
        self.point = point
        super.init()
        coordinate = CLLocationCoordinate2D(
            latitude: point.coordinate.latitude,
            longitude: point.coordinate.longitude
        )
    }

    required init?(coder: NSCoder) { nil }
}

private final class IdentificationPointLabelAnnotation: MLNPointAnnotation {
    let point: AviationMapIdentificationPoint

    init(point: AviationMapIdentificationPoint) {
        self.point = point
        super.init()
        coordinate = CLLocationCoordinate2D(
            latitude: point.coordinate.latitude,
            longitude: point.coordinate.longitude
        )
    }

    required init?(coder: NSCoder) { nil }
}

private final class IdentificationPointSymbolAnnotationView: MLNAnnotationView {
    private let pointID: IdentificationPointKey
    private let onSelect: (IdentificationPointKey) -> Void

    init(
        annotation: IdentificationPointSymbolAnnotation,
        visualStyle: AviationMapVisualStyle,
        onSelect: @escaping (IdentificationPointKey) -> Void
    ) {
        pointID = annotation.point.id
        self.onSelect = onSelect
        super.init(reuseIdentifier: "identification-symbol-\(annotation.point.id)")
        frame = CGRect(origin: .zero, size: CGSize(width: 100, height: 44))
        let symbolColor: UIColor = switch annotation.point.status {
            case .future: visualStyle.identificationPointColor
            case .reached: visualStyle.identificationPointReachedColor
            case .passedWithoutReport: visualStyle.identificationPointPassedColor
        }
        let symbol = IdentificationPointEllipseView(
            color: symbolColor,
            visualStyle: visualStyle
        )
        symbol.frame = CGRect(x: 0, y: 0, width: 44, height: 44)
        addSubview(symbol)
        let label = UILabel(frame: CGRect(x: 46, y: 12, width: 50, height: 20))
        label.font = UIFontMetrics(forTextStyle: .caption1).scaledFont(
            for: .systemFont(ofSize: 13, weight: .bold)
        )
        label.textColor = .label
        label.text = annotation.point.name.replacingOccurrences(of: "IP", with: "IP ")
        label.layer.shadowColor = UIColor.white.cgColor
        label.layer.shadowRadius = 2
        label.layer.shadowOpacity = 1
        label.layer.shadowOffset = .zero
        addSubview(label)
        centerOffset = CGVector(dx: 28, dy: 0)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(selectPoint)))
        isEnabled = true
        accessibilityLabel = switch annotation.point.status {
        case .future:
            "\(annotation.point.name), future target, planned ETA \(AviationMapSymbology.formatDuration(annotation.point.plannedElapsedSeconds))"
        case .reached:
            "\(annotation.point.name), reached"
        case .passedWithoutReport:
            "\(annotation.point.name), passed without report, no Actual ETA"
        }
        accessibilityTraits = .button
    }

    @objc private func selectPoint() { onSelect(pointID) }
    required init?(coder: NSCoder) { nil }
}

private final class IdentificationPointEllipseView: UIView {
    private let color: UIColor
    private let visualStyle: AviationMapVisualStyle

    init(color: UIColor, visualStyle: AviationMapVisualStyle) {
        self.color = color
        self.visualStyle = visualStyle
        super.init(frame: .zero)
        backgroundColor = .clear
        isOpaque = false
    }

    override func draw(_ rect: CGRect) {
        let ellipse = CGRect(
            x: bounds.midX - visualStyle.identificationPointEllipseWidth / 2,
            y: bounds.midY - visualStyle.identificationPointEllipseHeight / 2,
            width: visualStyle.identificationPointEllipseWidth,
            height: visualStyle.identificationPointEllipseHeight
        )
        color.withAlphaComponent(visualStyle.identificationPointEllipseFillOpacity).setFill()
        UIBezierPath(ovalIn: ellipse).fill()
        visualStyle.identificationPointEllipseHaloColor
            .withAlphaComponent(visualStyle.identificationPointEllipseHaloOpacity).setStroke()
        let outline = UIBezierPath(ovalIn: ellipse)
        outline.lineWidth = visualStyle.identificationPointEllipseHaloWidth
        outline.stroke()
        color.withAlphaComponent(visualStyle.identificationPointEllipseOutlineOpacity).setStroke()
        outline.lineWidth = visualStyle.identificationPointSymbolLineWidth
        outline.stroke()
    }

    required init?(coder: NSCoder) { nil }
}

private final class IdentificationPointLabelAnnotationView: MLNAnnotationView, UIGestureRecognizerDelegate {
    private var offset: AviationMapCalloutOffset
    private let pointID: IdentificationPointKey
    private let onSelect: (IdentificationPointKey) -> Void
    private let onOffsetChange: (AviationMapCalloutOffset, CGSize) -> AviationMapCalloutOffset
    private let leader = CAShapeLayer()
    private let isExpanded: Bool
    private var hostingController: UIHostingController<IdentificationPointCalloutContent>?

    var editingTarget: NavigationTimingTargetKey? {
        guard let context = hostingController?.rootView.targetContext, context.pilotETAState.isEditing else { return nil }
        return context.target.id
    }

    func updateEditor(_ context: AviationMapTimingTargetContext, compactHeight: Bool) {
        guard let host = hostingController else { return }
        host.rootView.targetContext = context
        host.rootView.compactHeight = compactHeight
        let center = self.center
        bounds.size = host.sizeThatFits(in: CGSize(width: 390, height: 560))
        host.view.frame = bounds
        self.center = center
        // Retained editors stay above annotations refreshed by the map.
        layer.zPosition = 1000
        superview?.bringSubviewToFront(self)
        updateLeader()
    }

    override var isAccessibilityElement: Bool {
        get { false }
        set {}
    }

    override var accessibilityElements: [Any]? {
        get { hostingController.map { [$0.view as Any] } }
        set {}
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hostedView = hostingController?.view else {
            return super.hitTest(point, with: event)
        }
        let hostedPoint = convert(point, to: hostedView)
        return hostedView.hitTest(hostedPoint, with: event)
            ?? super.hitTest(point, with: event)
    }

    init(
        annotation: IdentificationPointLabelAnnotation,
        visualStyle: AviationMapVisualStyle,
        compactHeight: Bool,
        offset: AviationMapCalloutOffset,
        context: AviationMapIdentificationContext?,
        targetContext: AviationMapTimingTargetContext?,
        onSelect: @escaping (IdentificationPointKey) -> Void,
        onReach: @escaping () -> Void,
        onAdjust: @escaping (NavigationTimingTargetKey, Int) -> Void,
        onCommit: @escaping (NavigationTimingTargetKey) -> Void,
        onEdit: @escaping (NavigationTimingTargetKey) -> Void,
        onRevise: @escaping (NavigationTimingTargetKey) -> Void,
        onShowCheck: @escaping (NavigationTimingTargetKey) -> Void,
        onHideCheck: @escaping (NavigationTimingTargetKey) -> Void,
        onOffsetChange: @escaping (AviationMapCalloutOffset, CGSize) -> AviationMapCalloutOffset
    ) {
        self.offset = offset
        pointID = annotation.point.id
        self.onSelect = onSelect
        self.onOffsetChange = onOffsetChange
        isExpanded = context != nil || targetContext != nil
        super.init(reuseIdentifier: "identification-label-\(annotation.point.id)")
        clipsToBounds = false
        layer.masksToBounds = false

        let leaderColor: UIColor = switch annotation.point.status {
        case .future: visualStyle.identificationPointColor
        case .reached: visualStyle.identificationPointReachedColor
        case .passedWithoutReport: visualStyle.identificationPointPassedColor
        }
        leader.strokeColor = leaderColor
            .withAlphaComponent(visualStyle.identificationPointCalloutBorderOpacity).cgColor
        leader.lineWidth = visualStyle.identificationPointCalloutBorderWidth
        leader.fillColor = UIColor.clear.cgColor
        leader.isHidden = !isExpanded
        layer.insertSublayer(leader, at: 0)

        let content = IdentificationPointCalloutContent(
            point: annotation.point,
            context: context,
            targetContext: targetContext,
            visualStyle: visualStyle,
            onCollapseOrExpand: { onSelect(annotation.point.id) },
            onReach: onReach,
            onAdjust: onAdjust,
            onCommit: onCommit,
            onEdit: onEdit,
            onRevise: onRevise,
            onShowCheck: onShowCheck,
            onHideCheck: onHideCheck
            , onResetPosition: { [weak self] in self?.resetPosition() }, compactHeight: compactHeight
        )
        let host = UIHostingController(rootView: content)
        hostingController = host
        host.view.backgroundColor = .clear
        isAccessibilityElement = false
        host.view.accessibilityViewIsModal = isExpanded
        let fittingSize = host.sizeThatFits(in: CGSize(width: 360, height: 560))
        frame = CGRect(origin: .zero, size: fittingSize)
        host.view.frame = bounds
        addSubview(host.view)
        self.offset = onOffsetChange(offset, bounds.size)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.delegate = self
        pan.cancelsTouchesInView = false
        pan.delaysTouchesBegan = false
        pan.delaysTouchesEnded = false
        addGestureRecognizer(pan)
        if !isExpanded {
            addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(selectPoint)))
        }
        isEnabled = true
        centerOffset = CGVector(dx: self.offset.x, dy: self.offset.y)
        updateLeader()
        // Keep the annotation container out of the accessibility tree so the
        // hosted SwiftUI callout exposes each operational control separately.
        // The symbol annotation already describes the collapsed target state.
        isAccessibilityElement = false
    }

    @objc private func selectPoint() { onSelect(pointID) }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let host = superview else { return }
        let mapView = sequence(first: host, next: { $0.superview })
            .first { $0 is MLNMapView } as? MLNMapView
        if gesture.state == .began {
            mapView?.isScrollEnabled = false
        }
        let translation = gesture.translation(in: host)
        offset = onOffsetChange(
            offset.translated(x: translation.x, y: translation.y),
            bounds.size
        )
        centerOffset = CGVector(dx: offset.x, dy: offset.y)
        center = CGPoint(x: center.x + translation.x, y: center.y + translation.y)
        updateLeader()
        gesture.setTranslation(.zero, in: host)
        if gesture.state == .ended || gesture.state == .cancelled || gesture.state == .failed {
            mapView?.isScrollEnabled = true
        }
    }

    private func resetPosition() {
        apply(offset: onOffsetChange(AviationMapCalloutOffset(x: 0, y: 0), bounds.size))
    }

    private func updateLeader() {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let anchor = CGPoint(x: center.x - offset.x, y: center.y - offset.y)
        let delta = CGPoint(x: anchor.x - center.x, y: anchor.y - center.y)
        let horizontalScale = delta.x == 0 ? .greatestFiniteMagnitude : bounds.width / 2 / abs(delta.x)
        let verticalScale = delta.y == 0 ? .greatestFiniteMagnitude : bounds.height / 2 / abs(delta.y)
        let scale = min(horizontalScale, verticalScale)
        let path = UIBezierPath()
        path.move(to: CGPoint(x: center.x + delta.x * scale, y: center.y + delta.y * scale))
        path.addLine(to: anchor)
        leader.path = path.cgPath
    }

    func apply(offset: AviationMapCalloutOffset) {
        self.offset = offset
        centerOffset = CGVector(dx: offset.x, dy: offset.y)
        updateLeader()
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool { false }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard gestureRecognizer is UIPanGestureRecognizer else { return true }
        if touch.view is UIControl { return false }
        return !isExpanded || touch.location(in: self).y <= 58
    }

    required init?(coder: NSCoder) { nil }
}

private struct TimingTargetCalloutContent: View {
    let target: AviationMapETATarget
    var context: AviationMapTimingTargetContext?
    let visualStyle: AviationMapVisualStyle
    let accentColor: UIColor
    let collapsedReferenceText: String?
    let onCollapseOrExpand: () -> Void
    let onAdjust: (NavigationTimingTargetKey, Int) -> Void
    let onCommit: (NavigationTimingTargetKey) -> Void
    let onEdit: (NavigationTimingTargetKey) -> Void
    let onShowCheck: (NavigationTimingTargetKey) -> Void
    let onHideCheck: (NavigationTimingTargetKey) -> Void
    let onResetPosition: () -> Void
    var compactHeight = false

    var body: some View {
        let isFocusedRevision = context?.pilotETAState.isEditing == true
        let isCommittedRevision = context?.pilotETAState.committedSeconds != nil && !isFocusedRevision
        let isCommittedCheckVisible = isCommittedRevision
            && context?.pilotETAState.isCheckResultVisible == true
            && context?.timingReferenceSeconds != nil
        VStack(alignment: context == nil ? .center : .leading, spacing: context == nil ? 1 : 9) {
            if let context {
                if isFocusedRevision {
                    focusedRevisionEditor(context)
                } else if let committed = context.pilotETAState.committedSeconds {
                    committedRevision(context, committed: committed)
                }
                if let collapsedReferenceText {
                    Text(collapsedReferenceText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("destination-vor-dme-details")
                }
            } else {
                Text(target.name).font(.caption.weight(.semibold)).lineLimit(1)
                Text(AviationMapSymbology.formatDuration(target.committedETASeconds ?? target.plannedElapsedSeconds))
                    .font(.headline.monospacedDigit()).bold()
                if target.committedETASeconds != nil {
                    Text("ETA").font(.caption.weight(.bold))
                    Text("PLAN \(AviationMapSymbology.formatDuration(target.plannedElapsedSeconds))")
                        .font(.caption2).foregroundStyle(.secondary).monospacedDigit()
                }
                if let collapsedReferenceText {
                    Text(collapsedReferenceText).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
            }
        }
        .padding(context == nil ? 6 : ((isFocusedRevision || isCommittedRevision) ? 0 : 12))
        .frame(
            width: context == nil
                ? (collapsedReferenceText == nil ? 154 : 236)
                : (isFocusedRevision ? 390 : (isCommittedRevision ? 344 : 286)),
            height: isCommittedRevision ? (isCommittedCheckVisible ? 400 : 330) : nil
        )
        .background(
            Color(uiColor: visualStyle.etaCalloutBackgroundColor)
                .opacity(isFocusedRevision ? 1 : (context == nil ? visualStyle.etaCalloutBackgroundOpacity : visualStyle.etaExpandedCalloutBackgroundOpacity)),
            in: RoundedRectangle(cornerRadius: (isFocusedRevision || isCommittedRevision) ? 18 : 7)
        )
        .overlay {
            RoundedRectangle(cornerRadius: (isFocusedRevision || isCommittedRevision) ? 18 : 7).stroke(
                ((isFocusedRevision || isCommittedRevision) ? Color(uiColor: .systemGray4) : Color(uiColor: accentColor))
                    .opacity(visualStyle.etaCalloutBorderOpacity),
                lineWidth: (isFocusedRevision || isCommittedRevision) ? 1 : visualStyle.etaCalloutBorderWidth
            )
        }
        .shadow(color: .black.opacity((isFocusedRevision || isCommittedRevision) ? 0.18 : 0), radius: 8, y: 5)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("timing-target-\(target.id.targetID.uuidString)")
        .accessibilityAction(named: "Reset position", onResetPosition)
    }

    @ViewBuilder
    private func committedRevision(
        _ context: AviationMapTimingTargetContext,
        committed: Int
    ) -> some View {
        if context.pilotETAState.isCheckResultVisible,
           let reference = context.timingReferenceSeconds {
            TimingTargetCrossCheckView(
                targetIdentifier: context.targetIdentifier,
                plannedSeconds: target.plannedElapsedSeconds,
                revisedSeconds: committed,
                referenceSeconds: reference,
                observationBasis: context.observationBasis,
                primaryActionColor: Color(uiColor: visualStyle.primaryActionColor),
                onHide: { onHideCheck(target.id) },
                onEdit: { onEdit(target.id) }
            )
        } else {
            VStack(alignment: .leading, spacing: 0) {
            Text("\(context.targetIdentifier) · FUTURE TARGET")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color(uiColor: visualStyle.primaryActionColor))
                .frame(height: 20, alignment: .leading)
            Text("Revised ETA \(AviationMapSymbology.formatDuration(committed))")
                .font(.body.weight(.semibold).monospacedDigit())
                .frame(height: 20, alignment: .leading)
                .padding(.top, 2)
            Divider().padding(.top, 8)
            Text("Planned \(AviationMapSymbology.formatDuration(target.plannedElapsedSeconds))")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .frame(height: 20, alignment: .leading)
                .padding(.top, 12)
            VStack(alignment: .leading, spacing: 0) {
                Text("REVISED")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color(uiColor: visualStyle.primaryActionColor))
                Text(AviationMapSymbology.formatDuration(committed))
                    .font(.title3.weight(.bold).monospacedDigit())
            }
            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            .padding(.horizontal, 11)
            .background(Color(uiColor: .systemBlue).opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).stroke(Color(uiColor: .systemGray4)) }
            .padding(.top, 8)
                HStack(spacing: 10) {
                    editorButton(
                        "Edit Revision",
                        foreground: .white,
                        background: Color(uiColor: visualStyle.primaryActionColor)
                    ) {
                        onEdit(target.id)
                    }
                    editorButton(
                        "Check",
                        foreground: context.canCheck ? .white : Color(uiColor: .systemGray),
                        background: context.canCheck
                            ? Color(uiColor: visualStyle.cockpitProgressionActionBackgroundColor)
                            : Color(uiColor: .systemGray5),
                        disabled: !context.canCheck
                    ) {
                        onShowCheck(target.id)
                    }
                }
                .padding(.top, 17)
                Text(!context.canCheck
                    ? "Requires a reached preceding identification point."
                    : "Check against the preceding identification point.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(height: 20, alignment: .leading)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 17)
            .padding(.top, 15)
            .padding(.bottom, 15)
        }
    }

    private func focusedRevisionEditor(_ context: AviationMapTimingTargetContext) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Revise ETA · \(context.targetIdentifier)").font(.title3.weight(.semibold))
            Text("Pilot-authored elapsed time").font(.footnote).foregroundStyle(NavigationInputPalette.secondary)
            Text("Minimum now · \(AviationMapSymbology.formatDuration(context.minimumETASeconds))")
                .font(.footnote).foregroundStyle(NavigationInputPalette.secondary)
            TimeInputSection(
                title: "Draft ETA",
                readout: AviationMapSymbology.formatDuration(context.pilotETAState.draftSeconds),
                readoutIdentifier: "eta-draft",
                minutes: context.pilotETAState.draftSeconds / 60,
                seconds: context.pilotETAState.draftSeconds % 60,
                minutePresentation: .linear,
                automationPrefix: "eta", inputLabel: "ETA"
            ) { component, steps in
                let delta = steps.multipliedReportingOverflow(by: component == .minutes ? 60 : 1)
                guard !delta.overflow else { return }
                onAdjust(target.id, delta.partialValue)
            }
            .id(target.id)
            if context.pilotETAState.draftSeconds < context.minimumETASeconds {
                Text("Draft is below the current minimum.")
                    .font(.footnote).foregroundStyle(NavigationInputPalette.error)
                    .accessibilityIdentifier("eta-stale-draft")
            }
            FlightActionButton { onCommit(target.id) } label: { Text("Commit revised ETA") }
                .disabled(!context.canCommit)
                .accessibilityIdentifier("commit-eta")
            FlightActionButton(emphasis: .secondary, action: onCollapseOrExpand) { Text("Cancel") }
                .accessibilityIdentifier("cancel-eta")
            if !compactHeight {
                Text("Cancel keeps the earlier operational value.")
                    .font(.footnote).foregroundStyle(NavigationInputPalette.secondary)
            }
        }
        .tint(Color(uiColor: visualStyle.primaryActionColor))
        .padding(16)
    }

    private func editorButton(
        _ title: LocalizedStringKey,
        foreground: Color,
        background: Color,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.plain)
        .background(background, in: RoundedRectangle(cornerRadius: 8))
        .disabled(disabled)
        .opacity(disabled ? 0.45 : 1)
    }

    private func adjustmentButton(_ title: String, _ delta: Int) -> some View {
        Button(title) { onAdjust(target.id, delta) }
            .font(.headline.monospacedDigit())
            .frame(maxWidth: .infinity, minHeight: 44)
            .buttonStyle(.bordered)
    }

    private func timingRow(_ title: String, _ seconds: Int, strong: Bool) -> some View {
        HStack { Text(title).foregroundStyle(.secondary); Spacer(); Text(AviationMapSymbology.formatDuration(seconds)).monospacedDigit().fontWeight(strong ? .bold : .semibold) }
            .font(.subheadline)
    }

    private func signedTimingRow(_ title: String, _ seconds: Int) -> some View {
        HStack { Text(title).foregroundStyle(.secondary); Spacer(); Text((seconds >= 0 ? "+" : "−") + AviationMapSymbology.formatDuration(abs(seconds))).monospacedDigit().bold() }
            .font(.subheadline)
    }

    private func referenceDifferenceText(_ seconds: Int) -> String {
        if seconds == 0 { return "Revision matches reference" }
        return "Revision is \(AviationMapSymbology.formatDuration(abs(seconds))) \(seconds > 0 ? "later" : "earlier") than reference"
    }
}

private struct TimingTargetCrossCheckView: View {
    let targetIdentifier: String
    let plannedSeconds: Int
    let revisedSeconds: Int
    let referenceSeconds: Int
    let observationBasis: String?
    let primaryActionColor: Color
    let onHide: () -> Void
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(targetIdentifier) · ETA CROSS-CHECK")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(primaryActionColor)
                .lineLimit(1)
            Text("Pilot revision remains operational")
                .font(.body.weight(.semibold))
                .padding(.top, 3)
            Divider().padding(.top, 10)

            HStack(alignment: .bottom, spacing: 20) {
                timingColumn("PLANNED", seconds: plannedSeconds, alignment: .leading)
                timingColumn("REVISED · OPERATIONAL", seconds: revisedSeconds, alignment: .trailing)
            }
            .padding(.vertical, 11)

            Divider()
            HStack(alignment: .firstTextBaseline) {
                Text("REFERENCE ETA")
                    .foregroundStyle(.secondary)
                Spacer(minLength: 12)
                Text(AviationMapSymbology.formatDuration(referenceSeconds))
                    .fontWeight(.bold)
                    .monospacedDigit()
            }
            .font(.subheadline)
            .padding(.top, 11)

            if let observationBasis {
                Text("Based on \(observationBasis)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .padding(.top, 7)
            }

            Text(differenceText)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color(uiColor: .systemGreen))
                .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
                .padding(.horizontal, 12)
                .background(Color(uiColor: .systemGreen).opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                .padding(.top, 11)

            HStack(spacing: 10) {
                actionButton("Hide Check", foreground: .primary, background: Color(uiColor: .systemGray6), action: onHide)
                actionButton("Edit Revision", foreground: .white, background: primaryActionColor, action: onEdit)
            }
            .padding(.top, 11)

            Text("Reference does not replace or verify the pilot's value.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 9)
        }
        .padding(17)
    }

    private func timingColumn(
        _ title: String,
        seconds: Int,
        alignment: HorizontalAlignment
    ) -> some View {
        VStack(alignment: alignment, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(AviationMapSymbology.formatDuration(seconds))
                .font(.body.weight(.semibold).monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }

    private func actionButton(
        _ title: LocalizedStringKey,
        foreground: Color,
        background: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.plain)
        .background(background, in: RoundedRectangle(cornerRadius: 12))
    }

    private var differenceText: String {
        let difference = revisedSeconds - referenceSeconds
        if difference == 0 { return "Revision matches reference" }
        return "Revision is \(AviationMapSymbology.formatDuration(abs(difference))) \(difference > 0 ? "later" : "earlier") than reference"
    }
}

private struct IdentificationPointCalloutContent: View {
    let point: AviationMapIdentificationPoint
    let context: AviationMapIdentificationContext?
    var targetContext: AviationMapTimingTargetContext?
    let visualStyle: AviationMapVisualStyle
    let onCollapseOrExpand: () -> Void
    let onReach: () -> Void
    let onAdjust: (NavigationTimingTargetKey, Int) -> Void
    let onCommit: (NavigationTimingTargetKey) -> Void
    let onEdit: (NavigationTimingTargetKey) -> Void
    let onRevise: (NavigationTimingTargetKey) -> Void
    let onShowCheck: (NavigationTimingTargetKey) -> Void
    let onHideCheck: (NavigationTimingTargetKey) -> Void
    let onResetPosition: () -> Void
    var compactHeight = false

    @ViewBuilder
    var body: some View {
        if let targetContext {
            TimingTargetCalloutContent(
                target: targetContext.target,
                context: targetContext,
                visualStyle: visualStyle,
                accentColor: visualStyle.identificationPointCalloutBorderColor,
                collapsedReferenceText: nil,
                onCollapseOrExpand: onCollapseOrExpand,
                onAdjust: onAdjust,
                onCommit: onCommit,
                onEdit: onEdit,
                onShowCheck: onShowCheck,
                onHideCheck: onHideCheck,
                onResetPosition: onResetPosition, compactHeight: compactHeight
            )
        } else {
            observationCallout
        }
    }

    private var observationCallout: some View {
        let isPassed = point.status == .passedWithoutReport
        let isFutureExpanded = context != nil && point.status == .future
        let isReachedExpanded = context != nil && point.status == .reached
        let isDesignedExpanded = isFutureExpanded || isReachedExpanded
        return Group {
            if let context {
                if isFutureExpanded && context.reportError == nil {
                    futureCallout(point.operationalState)
                } else if isReachedExpanded,
                          context.reportError == nil,
                          let actual = context.actualElapsedSeconds {
                    reachedResultCallout(context: context, actual: actual)
                } else {
                    expanded(context)
                }
            } else {
                collapsed
            }
        }
        .padding(context == nil ? (isPassed ? 8 : 2) : (isDesignedExpanded ? 0 : 12))
        .frame(
            width: context == nil ? (isPassed ? 180 : 42) : (isFutureExpanded ? 344 : (isReachedExpanded ? 330 : 286)),
            height: isFutureExpanded ? 330 : (isReachedExpanded ? 294 : nil)
        )
        .background(
            Color(uiColor: visualStyle.identificationPointCalloutBackgroundColor)
                .opacity(context == nil
                    ? (isPassed ? 0.88 : 0)
                    : visualStyle.identificationPointExpandedCalloutBackgroundOpacity),
            in: RoundedRectangle(cornerRadius: isDesignedExpanded ? 18 : 7)
        )
        .overlay {
            RoundedRectangle(cornerRadius: isDesignedExpanded ? 18 : 7)
                .stroke(
                    (isDesignedExpanded ? Color(uiColor: .systemGray4) : Color(uiColor: calloutAccentColor))
                        .opacity(context == nil && !isPassed ? 0 : visualStyle.identificationPointCalloutBorderOpacity),
                    lineWidth: isDesignedExpanded ? 1 : visualStyle.identificationPointCalloutBorderWidth
                )
        }
        .shadow(color: .black.opacity(isDesignedExpanded ? 0.18 : 0), radius: 8, y: 5)
        .accessibilityAction(named: "Reset position", onResetPosition)
    }

    private func futureCallout(
        _ operationalState: AviationMapIdentificationPointOperationalState
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(point.name)
                .font(.title3.bold())
            Text("Future target · pilot report only")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            Divider().padding(.top, 14)
            timingValueRow("Planned ETA", seconds: operationalState.plannedElapsedSeconds)
                .padding(.top, 14)
            if let committed = operationalState.committedETASeconds {
                timingValueRow("Revised ETA", seconds: committed)
                    .padding(.top, 12)
            }
            let targetKey = NavigationTimingTargetKey(
                legID: point.id.legID,
                kind: .identificationPoint,
                targetID: point.id.identificationPointID
            )
            calloutSecondaryActionButton(operationalState.committedETASeconds == nil ? "Revise ETA" : "Edit ETA") {
                if operationalState.committedETASeconds != nil { onEdit(targetKey) }
                onRevise(targetKey)
            }
            .padding(.top, 20)
            .accessibilityIdentifier("edit-identification-point-eta")
            calloutActionButton(
                "Report \(point.name) reached",
                color: Color(uiColor: visualStyle.primaryActionColor),
                action: onReach
            )
            .padding(.top, 8)
            .accessibilityIdentifier("identification-point-reached")
        }
        .padding(20)
    }

    private func timingValueRow(_ title: String, seconds: Int) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(AviationMapSymbology.formatDuration(seconds))
                .font(.title3.bold().monospacedDigit())
        }
    }

    private func calloutSecondaryActionButton(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, 14)
            .contentShape(Rectangle())
            .onTapGesture(perform: action)
            .accessibilityAddTraits(.isButton)
        .background(Color(uiColor: .systemGray6), in: RoundedRectangle(cornerRadius: 12))
    }

    private func reachedResultCallout(
        context: AviationMapIdentificationContext,
        actual: Int
    ) -> some View {
        let expected = point.committedETASeconds ?? point.plannedElapsedSeconds
        return VStack(alignment: .leading, spacing: 0) {
            Text(kicker(for: point.operationalState))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color(uiColor: visualStyle.primaryActionColor))
                .frame(height: 20, alignment: .leading)
            Text("Actual ETA \(AviationMapSymbology.formatDuration(actual))")
                .font(.body.weight(.semibold).monospacedDigit())
                .frame(height: 20, alignment: .leading)
                .padding(.top, 2)
            Divider().padding(.top, 8)
            HStack(alignment: .top, spacing: 10) {
                timingColumn(
                    point.committedETASeconds == nil ? "EXPECTED · PLANNED" : "EXPECTED · REVISED",
                    expected,
                    color: .primary
                )
                timingColumn(
                    "ACTUAL",
                    actual,
                    color: .primary,
                    titleColor: Color(uiColor: visualStyle.identificationPointReachedColor)
                )
            }
            .padding(.top, 13)
            Text(timingDifferenceDescription(actual - expected))
                .font(.title3.weight(.bold))
                .foregroundStyle(.orange)
                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
                .padding(.horizontal, 13)
                .background(Color.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
                .overlay { RoundedRectangle(cornerRadius: 12).stroke(Color(uiColor: .systemGray4)) }
                .padding(.top, 17)

            if let target = context.nextTarget {
                calloutActionButton(
                    "Revise Next ETA",
                    color: Color(uiColor: visualStyle.primaryActionColor)
                ) {
                    if target.committedETASeconds != nil { onEdit(target.id) }
                    onRevise(target.id)
                }
                .frame(height: 46)
                .padding(.top, 18)
            }
            Text("Pilot-reported position fix · not GPS verified")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(height: 20, alignment: .leading)
                .padding(.top, 8)
        }
        .padding(.horizontal, 17)
        .padding(.top, 15)
        .padding(.bottom, 5)
    }

    private func calloutActionButton(
        _ title: LocalizedStringKey,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
            .onTapGesture(perform: action)
            .accessibilityAddTraits(.isButton)
        .background(color, in: RoundedRectangle(cornerRadius: 12))
    }

    private var collapsed: some View {
        Text(point.status == .passedWithoutReport
            ? "\(point.name) · Passed without report"
            : point.name)
            .font(.caption.weight(.bold))
            .dynamicTypeSize(.xSmall ... .large)
            .foregroundStyle(point.status == .passedWithoutReport ? .secondary : .primary)
            .shadow(color: .white, radius: 2)
            .accessibilityLabel(point.status == .passedWithoutReport
                ? "\(point.name), passed without report, no Actual ETA"
                : point.name)
    }

    private func expanded(_ context: AviationMapIdentificationContext) -> some View {
        let operationalState = point.operationalState
        return VStack(alignment: .leading, spacing: 9) {
            Button(action: onCollapseOrExpand) {
                HStack {
                    Text(kicker(for: operationalState)).font(.caption.weight(.bold)).tracking(0.7)
                    Spacer()
                    Image(systemName: "chevron.up")
                }
                .foregroundStyle(Color(uiColor: calloutAccentColor))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let reportError = context.reportError {
                if let actual = context.actualElapsedSeconds {
                    Text("Actual ETA \(AviationMapSymbology.formatDuration(actual))")
                        .font(.title3.weight(.bold).monospacedDigit())
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("Reach report not recorded")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.red)
                    Text(reportError.localizedDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                Text("Existing timing and reach history remain unchanged.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if operationalState.isPassedWithoutReport {
                Text("Passed without report")
                    .font(.title3.weight(.bold))
                Divider()
                Text("Passed without report")
                    .font(.subheadline.weight(.semibold))
                Text("No reach timestamp or Actual ETA was recorded.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if operationalState.canMarkReached {
                futureContent(operationalState)
            } else if operationalState.isReached, let actual = context.actualElapsedSeconds {
                reachedContent(context: context, actual: actual)
            }
        }
    }

    @ViewBuilder
    private func futureContent(_ operationalState: AviationMapIdentificationPointOperationalState) -> some View {
        Text("Planned ETA \(AviationMapSymbology.formatDuration(operationalState.plannedElapsedSeconds))")
            .font(.title3.weight(.bold).monospacedDigit())
        Divider()
        if let committed = operationalState.committedETASeconds {
            Text("Revised ETA \(AviationMapSymbology.formatDuration(committed))")
                .font(.subheadline.weight(.semibold).monospacedDigit())
        } else {
            Text("No revision committed")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        HStack(spacing: 8) {
            Button(operationalState.committedETASeconds == nil ? "Revise ETA" : "Edit ETA") {
                let targetKey = NavigationTimingTargetKey(
                    legID: point.id.legID,
                    kind: .identificationPoint,
                    targetID: point.id.identificationPointID
                )
                if operationalState.committedETASeconds != nil { onEdit(targetKey) }
                onRevise(targetKey)
            }
            .tint(Color(uiColor: visualStyle.primaryActionColor))
            .accessibilityIdentifier("edit-identification-point-eta")

            Button("Reached", action: onReach)
                .tint(Color(uiColor: visualStyle.cockpitProgressionActionBackgroundColor))
                .accessibilityIdentifier("identification-point-reached")
        }
        .font(.subheadline.weight(.semibold))
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        Text("Reached is available only inside this callout.")
            .font(.caption2)
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private func reachedContent(context: AviationMapIdentificationContext, actual: Int) -> some View {
        let expected = point.committedETASeconds ?? point.plannedElapsedSeconds
        Text("Actual ETA \(AviationMapSymbology.formatDuration(actual))")
            .font(.title3.weight(.bold).monospacedDigit())
        Divider()
        HStack(alignment: .top, spacing: 12) {
            timingColumn(
                point.committedETASeconds == nil ? "EXPECTED · PLANNED" : "EXPECTED · REVISED",
                expected,
                color: .secondary
            )
            timingColumn(
                "ACTUAL",
                actual,
                color: Color(uiColor: visualStyle.identificationPointReachedColor)
            )
        }
        Text(timingDifferenceDescription(actual - expected))
            .font(.caption.weight(.semibold))
            .foregroundStyle(.orange)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Color.orange.opacity(0.12), in: Capsule())

        if let target = context.nextTarget {
                Divider()
            Button("Revise Next ETA") {
                if target.committedETASeconds != nil { onEdit(target.id) }
                onRevise(target.id)
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 44)
            .buttonStyle(.borderedProminent)
            .tint(Color(uiColor: visualStyle.primaryActionColor))
        }
        Text("Pilot-reported position fix · not GPS verified")
            .font(.caption2)
            .foregroundStyle(.secondary)
    }

    private var calloutAccentColor: UIColor {
        switch point.status {
        case .future: visualStyle.identificationPointColor
        case .reached: visualStyle.identificationPointReachedColor
        case .passedWithoutReport: visualStyle.identificationPointPassedColor
        }
    }

    private func kicker(
        for operationalState: AviationMapIdentificationPointOperationalState
    ) -> String {
        switch operationalState.status {
        case .future: "\(point.name.uppercased()) · FUTURE TARGET"
        case .reached: "\(point.name.uppercased()) · REACHED"
        case .passedWithoutReport: "\(point.name.uppercased()) · HISTORICAL"
        }
    }

    private func timingColumn(
        _ title: String,
        _ seconds: Int,
        color: Color,
        titleColor: Color = .secondary
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(titleColor)
            Text(AviationMapSymbology.formatDuration(seconds))
                .monospacedDigit()
                .font(.headline.weight(.bold))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func timingDifferenceDescription(_ seconds: Int) -> String {
        if seconds == 0 { return "On time" }
        return "\(abs(seconds)) seconds \(seconds > 0 ? "late" : "early")"
    }
}

private final class MinuteLabelAnnotation: MLNPointAnnotation {
    let minute: Int
    let isNearDestination: Bool

    init(marker: AviationMapMinuteMarker) {
        minute = marker.minute
        isNearDestination = marker.fraction >= 0.9
        super.init()
        coordinate = CLLocationCoordinate2D(
            latitude: marker.coordinate.latitude,
            longitude: marker.coordinate.longitude
        )
    }

    required init?(coder: NSCoder) {
        return nil
    }
}

private final class MinuteLabelAnnotationView: MLNAnnotationView {
    init(annotation: MinuteLabelAnnotation, visualStyle: AviationMapVisualStyle) {
        super.init(reuseIdentifier: "minute-\(annotation.minute)")
        let label = UILabel()
        label.text = String(annotation.minute)
        label.textAlignment = .center
        label.font = .monospacedDigitSystemFont(
            ofSize: visualStyle.minuteLabelFontSize,
            weight: visualStyle.minuteLabelFontWeight
        )
        label.textColor = .label
        label.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.82)
        label.layer.cornerRadius = 9
        label.layer.masksToBounds = true
        frame = CGRect(x: 0, y: 0, width: 22, height: 20)
        label.frame = bounds
        addSubview(label)
        centerOffset = annotation.isNearDestination
            ? CGVector(dx: 36, dy: 10)
            : CGVector(dx: 23, dy: 0)
        isEnabled = false
    }

    required init?(coder: NSCoder) {
        return nil
    }
}
