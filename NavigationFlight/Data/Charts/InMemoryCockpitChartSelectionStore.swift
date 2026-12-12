import Foundation

actor InMemoryCockpitChartSelectionStore: CockpitChartSelectionStore {
    private var records: [UUID: CockpitChartSelectionRecord] = [:]
    private var failures: Int

    init(failNextSaves: Int = 0) { failures = failNextSaves }

    func load(planID: UUID) -> CockpitChartSelectionRecord? { records[planID] }

    func save(planID: UUID, charts: [CockpitChartReference], expectedRevision: UUID?) throws -> CockpitChartSelectionRecord {
        guard records[planID]?.revision == expectedRevision else { throw CockpitChartSelectionError.staleRevision }
        if failures > 0 {
            failures -= 1
            throw CocoaError(.fileWriteNoPermission)
        }
        let record = CockpitChartSelectionRecord(planID: planID, charts: charts)
        records[planID] = record
        return record
    }
}
