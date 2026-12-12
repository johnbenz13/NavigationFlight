import Foundation

nonisolated struct CockpitChartSelectionRecord: Codable, Equatable, Sendable {
    let version: Int
    let planID: UUID
    let revision: UUID
    let charts: [CockpitChartReference]

    init(planID: UUID, charts: [CockpitChartReference]) {
        version = 1
        self.planID = planID
        revision = UUID()
        self.charts = CockpitChartReference.unique(charts)
    }
}

nonisolated enum CockpitChartSelectionError: Error, Equatable {
    case unreadableRecord, staleRevision
}

nonisolated protocol CockpitChartSelectionStore: Sendable {
    func load(planID: UUID) async throws -> CockpitChartSelectionRecord?
    func save(planID: UUID, charts: [CockpitChartReference], expectedRevision: UUID?) async throws -> CockpitChartSelectionRecord
}
