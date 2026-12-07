#if DEBUG
import MapLibre
import SwiftUI

extension EnvironmentValues {
    @Entry var mapRasterProof: MapRasterProof?
}

/// Opt-in driver for the real Cockpit renderer. Each attachment has a unique
/// source ID, even when a reload reinstalls the same committed request.
@Observable
final class MapRasterProof {
    typealias Fixture = MapRasterProofArchive.Fixture

    enum Command: String, CaseIterable {
        case full, compact, frame, edge, uncovered, missing, truncated, unusable, stale, reload, snapshot

        var title: String {
            switch self {
            case .full: "Full detail"
            case .compact: "Compact"
            case .frame: "Frame covered area"
            case .edge: "Pan to coverage edge"
            case .uncovered: "Pan beyond coverage"
            case .missing: "Missing archive"
            case .truncated: "Truncated archive"
            case .unusable: "Unusable PNG"
            case .stale: "Deliver old tile error"
            case .reload: "Reload style"
            case .snapshot: "Read renderer state"
            }
        }
    }

    struct FlightContext: Codable {
        let state: String
        let leg: String?
        let route: [String]
        let annotations: [String]
        let userControlled: Bool
    }

    private struct Source: Equatable {
        let fixture: Fixture
        let styleGeneration: Int
        let request: Int
        var id: String { "proof-\(fixture.rawValue)-s\(styleGeneration)-r\(request)" }
        var layerID: String { id + "-raster" }
    }

    private struct State: Codable {
        let action: String
        let outcome: String
        let source: String?
        let request: Int
        let candidate: String?
        let generation: Int
        let map: String
        let camera: [Double]
        let layers: [String]
        let flight: FlightContext
        let sourceChanged: Bool
        let maximumParsedZoom: Int?
        let coveredParses: Int
        let uncoveredParses: Int
        let tileErrors: Int
        let ignoredError: String?
    }

    static func launchFixture() -> MapRasterProof? {
        guard ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_RASTER_PROOF"] == "1" else { return nil }
        return MapRasterProof()
    }

    private(set) var status = "Starting"
    private(set) var isAvailable = false
    private let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("map-raster-proof-\(UUID().uuidString)", isDirectory: true)
    @ObservationIgnored private weak var map: MLNMapView?
    @ObservationIgnored private weak var style: MLNStyle?
    @ObservationIgnored private var flightContext: (() -> FlightContext?)?
    private var mapIdentity = UUID()
    private var active: Source?
    private var previous: Source?
    private var generation = 0
    private var request = 0
    private var candidate: Source?
    private var sourceChanged = false
    private var maximumParsedZoom: Int?
    private var coveredParses = 0
    private var uncoveredParses = 0
    private var tileErrors = 0
    private var lastAction = "start"
    private var lastOutcome = "ready"
    private var ignoredError: String?
    private var prepared = false

    deinit { try? FileManager.default.removeItem(at: directory) }

    func styleLoaded(_ style: MLNStyle, on map: MLNMapView, flight: @escaping () -> FlightContext?) {
        guard self.style !== style else { return }
        if self.map !== map { mapIdentity = UUID() }
        self.map = map
        self.style = style
        flightContext = flight
        generation += 1
        do {
            if !prepared {
                try MapRasterProofArchive.prepare(in: directory)
                prepared = true
            }
            guard let anchor = style.layers.first(where: { !($0 is MLNBackgroundStyleLayer) }) else {
                lastOutcome = "missing-overlay-anchor"
                publish()
                return
            }
            let next = Source(fixture: active?.fixture ?? .compact, styleGeneration: generation, request: active?.request ?? request)
            try install(next, below: anchor, in: style, on: map)
            lastOutcome = "ready"
            isAvailable = true
        } catch {
            lastOutcome = String(describing: error)
        }
        publish()
    }

    func run(_ command: Command) {
        guard let map, let style, let active else { return }
        lastAction = command.rawValue
        lastOutcome = "ready"
        candidate = nil
        ignoredError = nil

        switch command {
        case .full, .compact, .missing, .truncated, .unusable:
            guard let fixture = Fixture(rawValue: command.rawValue) else { return }
            request += 1
            let next = Source(fixture: fixture, styleGeneration: generation, request: request)
            candidate = next
            do {
                guard let currentLayer = style.layer(withIdentifier: active.layerID) else {
                    lastOutcome = "missing-raster-layer"
                    break
                }
                try install(next, below: currentLayer, in: style, on: map)
            } catch {
                lastOutcome = (error as? MapRasterProofArchive.Failure)?.rawValue ?? "unreadable"
            }
        case .frame:
            let camera = map.camera
            camera.centerCoordinate = MapRasterProofArchive.center
            camera.heading = 31
            camera.pitch = 25
            map.setCamera(camera, withDuration: 0, animationTimingFunction: nil)
            map.setZoomLevel(14, animated: false)
        case .edge, .uncovered:
            maximumParsedZoom = nil
            coveredParses = 0
            uncoveredParses = 0
            tileErrors = 0
            let longitude = MapRasterProofArchive.eastEdge + (command == .edge ? 0 : 0.092)
            map.setCenter(CLLocationCoordinate2D(latitude: map.centerCoordinate.latitude, longitude: longitude), animated: false)
        case .reload:
            isAvailable = false
            self.style = nil
            map.reloadStyle(nil)
            return
        case .stale:
            if let previous { tileEvent(.error, sourceID: previous.id, z: 0, x: 0, y: 0) }
        case .snapshot:
            break
        }
        publish()
    }

    func sourceDidChange(_ id: String) {
        guard isAvailable, active?.id == id, !sourceChanged else { return }
        sourceChanged = true
        publish()
    }

    func tileEvent(_ operation: MLNTileOperation, sourceID: String, z: Int, x: Int, y: Int) {
        guard isAvailable else { return }
        guard let active, sourceID == active.id else {
            if operation == .error, sourceID.hasPrefix("proof-") {
                ignoredError = sourceID
                publish()
            }
            return
        }
        // EndParse can represent empty data. A source change and tile callbacks
        // are diagnostic only. Local readiness is independent of the camera.
        switch operation {
        case .endParse:
            if MapRasterProofArchive.containsTile(z: z, x: x, y: y, maximumZoom: active.fixture.maximumZoom) {
                coveredParses += 1
                if z > (maximumParsedZoom ?? -1) {
                    maximumParsedZoom = z
                    publish()
                }
            } else {
                uncoveredParses += 1
                if uncoveredParses == 1 { publish() }
            }
        case .error:
            tileErrors += 1
            if tileErrors == 1 { publish() }
        default:
            break
        }
    }

    private func install(_ next: Source, below anchor: MLNStyleLayer, in style: MLNStyle, on map: MLNMapView) throws {
        let archive = MapRasterProofArchive.url(for: next.fixture, in: directory)
        try MapRasterProofArchive.probe(archive, maximumZoom: next.fixture.maximumZoom)
        guard let url = URL(string: "pmtiles://\(archive.absoluteString)") else {
            throw MapRasterProofArchive.Failure.unreadable
        }
        let source = MLNRasterTileSource(identifier: next.id, configurationURL: url, tileSize: 256)
        let layer = MLNRasterStyleLayer(identifier: next.layerID, source: source)
        style.addSource(source)
        style.insertLayer(layer, below: anchor)
        if let active {
            if let oldLayer = style.layer(withIdentifier: active.layerID) { style.removeLayer(oldLayer) }
            if let oldSource = style.source(withIdentifier: active.id) { style.removeSource(oldSource) }
        }
        previous = active
        active = next
        sourceChanged = false
        maximumParsedZoom = nil
        coveredParses = 0
        uncoveredParses = 0
        tileErrors = 0

        let targetZoom = min(max(map.zoomLevel, Double(MapRasterProofArchive.minimumZoom)), Double(next.fixture.maximumZoom))
        let originalCamera = map.camera
        map.minimumZoomLevel = Double(MapRasterProofArchive.minimumZoom)
        map.maximumZoomLevel = Double(next.fixture.maximumZoom)
        if abs(map.zoomLevel - targetZoom) > 0.000_001 {
            map.setZoomLevel(targetZoom, animated: false)
        }
        let adjusted = map.camera
        adjusted.centerCoordinate = originalCamera.centerCoordinate
        adjusted.heading = originalCamera.heading
        adjusted.pitch = originalCamera.pitch
        map.setCamera(adjusted, withDuration: 0, animationTimingFunction: nil)
    }

    private func publish() {
        guard let map, let style, let flight = flightContext?() else { return }
        let state = State(action: lastAction, outcome: lastOutcome, source: active?.id,
                          request: request, candidate: candidate?.id, generation: generation,
                          map: mapIdentity.uuidString,
                          camera: [map.centerCoordinate.latitude, map.centerCoordinate.longitude,
                                   map.zoomLevel, map.direction, map.camera.pitch],
                          layers: style.layers.map(\.identifier), flight: flight, sourceChanged: sourceChanged,
                          maximumParsedZoom: maximumParsedZoom, coveredParses: coveredParses, uncoveredParses: uncoveredParses,
                          tileErrors: tileErrors, ignoredError: ignoredError)
        if let data = try? JSONEncoder().encode(state) {
            status = String(decoding: data, as: UTF8.self)
        }
    }
}

struct MapRasterProofControls: View {
    let proof: MapRasterProof
    @State private var showsCommands = false

    var body: some View {
        Button {
            showsCommands = true
        } label: {
            Text("Raster proof")
                .font(.footnote)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(.regularMaterial, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .disabled(!proof.isAvailable)
        .accessibilityIdentifier("raster-proof")
        .accessibilityValue(proof.status)
        .popover(isPresented: $showsCommands) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(MapRasterProof.Command.allCases, id: \.self) { command in
                    Button(command.title) {
                        showsCommands = false
                        proof.run(command)
                    }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("raster-proof-\(command.rawValue)")
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(12)
    }
}
#endif
