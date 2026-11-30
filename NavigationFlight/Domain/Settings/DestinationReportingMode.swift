import Foundation

nonisolated enum DestinationReportingMode: String, Codable, CaseIterable, Sendable {
    case identifyThenReached
    case reachedOnly

    func requiresIdentification(hasIdentification: Bool) -> Bool {
        self == .identifyThenReached && !hasIdentification
    }
}
