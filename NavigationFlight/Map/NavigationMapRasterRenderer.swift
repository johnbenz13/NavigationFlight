import MapLibre

struct NavigationMapRasterInput {
    let library: NavigationMapLibrary
    let active: InstalledNavigationMap?
    let request: NavigationMapLibrary.SelectionRequest?

    init(library: NavigationMapLibrary, acceptsSelection: Bool = false) {
        self.library = library
        active = library.renderedMap
        request = acceptsSelection ? library.selectionRequest : nil
    }
}

@MainActor
final class NavigationMapRasterRenderer: NavigationMapRasterConsumer {
    private struct Attachment {
        let map: InstalledNavigationMap?
        let source: MLNRasterTileSource
        let layer: MLNRasterStyleLayer
    }

    var input: NavigationMapRasterInput? {
        didSet {
            guard oldValue?.library !== input?.library else { return }
            clearAttachments()
            oldValue?.library.unregisterRasterConsumer(self)
            input?.library.registerRasterConsumer(self)
        }
    }
    private weak var style: MLNStyle?
    private weak var mapView: MLNMapView?
    private var anchorID: String?
    private var bundledURL: URL?
    private var current: Attachment?
    private var prepared: (request: NavigationMapLibrary.SelectionRequest, attachment: Attachment)?
    private var reportedRequest: UUID?

    func update(on mapView: MLNMapView, style: MLNStyle, below anchor: MLNStyleLayer, bundledURL: URL?) {
        guard let input else { return }
        self.mapView = mapView
        anchorID = anchor.identifier
        self.bundledURL = bundledURL
        // Hidden tabs and style delegates may still hold a previous SwiftUI input.
        // Consult the live library before opening any archive.
        let liveMap = input.library.renderedMap
        let active = input.active == liveMap ? input.active : liveMap
        let request = input.request == input.library.selectionRequest ? input.request : nil
        if style !== self.style {
            self.style = style
            current = nil
            prepared = nil
            reportedRequest = nil
        }

        if current == nil || current?.map != active {
            if let prepared, prepared.attachment.map == active {
                self.prepared = nil
                display(prepared.attachment, in: style)
            } else if let attached = attach(active, to: style, below: anchor, bundledURL: bundledURL) {
                display(attached, in: style)
            }
        }

        // Wait for commit or rollback before clamping a temporarily detached map's camera.
        if let current, current.map == input.library.activeMap {
            applyZoomRange(for: current.map, on: mapView)
        }

        if let prepared, prepared.request != request {
            detach(prepared.attachment, from: style)
            self.prepared = nil
        }
        guard let request, request.id != reportedRequest else { return }
        let candidate = attach(request.map, to: style, below: anchor, bundledURL: bundledURL)
        if let candidate { prepared = (request, candidate) }
        reportedRequest = request.id

        Task { [weak self, weak style] in
            guard let self, let style, style === self.style, let input = self.input,
                  input.request == request, self.reportedRequest == request.id else { return }
            // The library already checked an in-coverage tile. The live style
            // must also own the proposed attachment before selection is saved.
            let attached = self.prepared.map {
                $0.request == request && style.source(withIdentifier: $0.attachment.source.identifier) != nil
                    && style.layer(withIdentifier: $0.attachment.layer.identifier) != nil
            } ?? false
            await input.library.finishMapSelection(request, attached: attached)
        }
    }

    func tileDidFail(sourceID: String) async {
        guard let current, current.source.identifier == sourceID,
              let map = current.map, let input, input.library.renderedMap == map else { return }
        await input.library.checkActiveArchive(map, rendererFault: true)
    }

    func detachArchive(generation: UUID) -> Bool {
        guard let style else { return true }

        if let prepared, prepared.attachment.map?.generation == generation {
            guard detach(prepared.attachment, from: style) else { return false }
            self.prepared = nil
        }
        if let current, current.map?.generation == generation {
            guard detach(current, from: style) else { return false }
            self.current = nil
            if let anchorID, let anchor = style.layer(withIdentifier: anchorID),
               let bundled = attach(nil, to: style, below: anchor, bundledURL: bundledURL) {
                display(bundled, in: style)
            }
        }
        return true
    }

    func refreshRaster() {
        guard let mapView, let style = mapView.style, let anchorID,
              let anchor = style.layer(withIdentifier: anchorID) else { return }
        update(on: mapView, style: style, below: anchor, bundledURL: bundledURL)
    }

    func stop() {
        input = nil
    }

    private func clearAttachments() {
        if let style {
            if let prepared { detach(prepared.attachment, from: style) }
            if let current { detach(current, from: style) }
        }
        prepared = nil
        current = nil
        style = nil
        reportedRequest = nil
    }

    private func attach(
        _ map: InstalledNavigationMap?, to style: MLNStyle, below anchor: MLNStyleLayer, bundledURL: URL?
    ) -> Attachment? {
        guard let archive = map?.archiveURL ?? bundledURL,
              let url = URL(string: "pmtiles://\(archive.absoluteString)") else { return nil }
        let id = "navigation-raster-\(UUID().uuidString)"
        let source = MLNRasterTileSource(identifier: id, configurationURL: url, tileSize: 256)
        let layer = MLNRasterStyleLayer(identifier: id + "-layer", source: source)
        layer.rasterOpacity = NSExpression(forConstantValue: 0)
        style.addSource(source)
        style.insertLayer(layer, below: anchor)
        return Attachment(map: map, source: source, layer: layer)
    }

    private func display(_ next: Attachment, in style: MLNStyle) {
        next.layer.rasterOpacity = NSExpression(forConstantValue: 1)
        if let current { detach(current, from: style) }
        current = next
    }

    private func applyZoomRange(for map: InstalledNavigationMap?, on mapView: MLNMapView) {
        let minimum = Double(map?.offer.minZoom ?? 8)
        let maximum = Double(map?.offer.maxZoom ?? 13)
        guard minimum != mapView.minimumZoomLevel || maximum != mapView.maximumZoomLevel else { return }
        let zoom = min(max(mapView.zoomLevel, minimum), maximum)
        let original = mapView.camera
        mapView.minimumZoomLevel = minimum
        mapView.maximumZoomLevel = maximum
        if abs(mapView.zoomLevel - zoom) > 0.000_001 { mapView.setZoomLevel(zoom, animated: false) }
        let adjusted = mapView.camera
        adjusted.centerCoordinate = original.centerCoordinate
        adjusted.heading = original.heading
        adjusted.pitch = original.pitch
        mapView.setCamera(adjusted, withDuration: 0, animationTimingFunction: nil)
    }

    @discardableResult
    private func detach(_ attachment: Attachment, from style: MLNStyle) -> Bool {
        if let layer = style.layer(withIdentifier: attachment.layer.identifier) { style.removeLayer(layer) }
        if let source = style.source(withIdentifier: attachment.source.identifier) { style.removeSource(source) }
        return style.source(withIdentifier: attachment.source.identifier) == nil
            && style.layer(withIdentifier: attachment.layer.identifier) == nil
    }
}
