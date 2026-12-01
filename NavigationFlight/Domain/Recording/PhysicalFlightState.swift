import Foundation

nonisolated enum PhysicalFlightState: String, Equatable, Sendable {
    case preparing
    case groundMovement
    case airborne
    case landedAwaitingStop
    case stopped
    case unavailable
}
