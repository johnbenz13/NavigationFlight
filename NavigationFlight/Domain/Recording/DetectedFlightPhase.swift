import Foundation

/// Advisory only: never supplies durable closure or navigation authority.
nonisolated enum DetectedFlightPhase: String, CaseIterable, Equatable, Sendable {
    case preparing, taxiing, takeoff, climbing, cruising, descending, landing, stopped, unknown
}

nonisolated struct FlightPhaseSnapshot: Equatable, Sendable {
    enum GPSAvailability: Equatable, Sendable {
        case receiving, unavailable, stale
    }

    var phase: DetectedFlightPhase = .unknown
    var gps: GPSAvailability = .unavailable
    var observedAt: Date?
    var receivedAt: Duration?
    var barometerAvailable = false

    static let unknown = Self()
}
