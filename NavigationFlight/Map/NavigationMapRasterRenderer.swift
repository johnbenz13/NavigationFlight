import MapLibre

struct NavigationMapRasterInput {
    var active: InstalledNavigationMap?
    var request: NavigationMapLibrary.SelectionRequest?
    var onSelection: (NavigationMapLibrary.SelectionRequest, Bool) async -> Void
    var onFault: (InstalledNavigationMap) async -> Void

    init(library: NavigationMapLibrary, acceptsSelection: Bool = false) {
        active = library.activeMap
        request = acceptsSelection ? library.selectionRequest : nil
        onSelection = library.finishMapSelection
        onFault = { await library.checkActiveArchive($0, rendererFault: true) }
    }
}

@MainActor
final class NavigationMapRasterRenderer {
    private struct Attachment {
        let map: InstalledNavigationMap?
        let source: MLNRasterTileSource
        let layer: MLNRasterStyleLayer
    }

    var input: NavigationMapRasterInput?
    private weak var style: MLNStyle?
    private var current: Attachment?
    private var prepared: (request: NavigationMapLibrary.SelectionRequest, attachment: Attachment)?
    private var reportedRequest: UUID?

    func update(on mapView: MLNMapView, style: MLNStyle, below anchor: MLNStyleLayer, bundledURL: URL?) {
        guard let input else { return }
        if style !== self.style {
            self.style = style
            current = nil
            prepared = nil
            reportedRequest = nil
        }

        if current == nil || current?.map != input.active {
            if let prepared, prepared.attachment.map == input.active {
                self.prepared = nil
                display(prepared.attachment, in: style, on: mapView)
            } else if let attached = attach(input.active, to: style, below: anchor, bundledURL: bundledURL) {
                display(attached, in: style, on: mapView)
            }
        }

        if let prepared, prepared.request != input.request {
            detach(prepared.attachment, from: style)
            self.prepared = nil
        }
        guard let request = input.request, request.id != reportedRequest else { return }
        let candidate = attach(request.map, to: style, below: anchor, bundledURL: bundledURL)
        if let candidate { prepared = (request, candidate) }
        reportedRequest = request.id

        Task { [weak self, weak style] in
            guard let self, let style, style === self.style,
                  self.input?.request == request, self.reportedRequest == request.id else { return }
            // The library already checked an in-coverage tile. The live style
            // must also own the proposed attachment before selection is saved.
            let attached = candidate.map {
                style.source(withIdentifier: $0.source.identifier) != nil
                    && style.layer(withIdentifier: $0.layer.identifier) != nil
            } ?? false
            await self.input?.onSelection(request, attached)
        }
    }

    func tileDidFail(sourceID: String) async {
        guard let current, current.source.identifier == sourceID,
              let map = current.map, input?.active == map else { return }
        await input?.onFault(map)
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

    private func display(_ next: Attachment, in style: MLNStyle, on mapView: MLNMapView) {
        next.layer.rasterOpacity = NSExpression(forConstantValue: 1)
        if let current { detach(current, from: style) }
        current = next
        let minimum = Double(next.map?.offer.minZoom ?? 8)
        let maximum = Double(next.map?.offer.maxZoom ?? 13)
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

    private func detach(_ attachment: Attachment, from style: MLNStyle) {
        style.removeLayer(attachment.layer)
        style.removeSource(attachment.source)
    }
}
