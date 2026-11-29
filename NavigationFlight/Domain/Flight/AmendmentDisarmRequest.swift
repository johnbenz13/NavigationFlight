import Foundation

/// Local handoff intent; the operational journal remains the authority for cancellation.
nonisolated struct AmendmentDisarmRequest: Codable, Equatable, Sendable {
    enum Disposition: String, Codable, Sendable { case edit, discard }

    let amendmentID: UUID
    let operationID: UUID
    let disposition: Disposition
    let timestamp: Date
    let elapsedSeconds: Double
}
