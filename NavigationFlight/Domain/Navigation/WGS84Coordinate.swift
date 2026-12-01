import Foundation

nonisolated struct WGS84Coordinate: Codable, Equatable, Sendable {
    let latitudeDegrees: Double
    let longitudeDegrees: Double
}
