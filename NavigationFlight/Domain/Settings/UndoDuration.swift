import Foundation

nonisolated enum UndoDuration: Int, Codable, CaseIterable, Sendable {
    case none = 0
    case fiveSeconds = 5
    case tenSeconds = 10
    case twentySeconds = 20

    var title: String {
        switch self {
        case .none: "None"
        case .fiveSeconds: "5 seconds"
        case .tenSeconds: "10 seconds"
        case .twentySeconds: "20 seconds"
        }
    }
}
