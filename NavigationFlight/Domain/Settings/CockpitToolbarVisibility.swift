import Foundation

nonisolated enum CockpitToolbarVisibility: String, Codable, CaseIterable, Sendable {
    case alwaysVisible
    case onMapTap

    var title: String {
        switch self {
        case .alwaysVisible: "Always visible"
        case .onMapTap: "Show on map tap"
        }
    }
}
