import Foundation

actor DiskCockpitChartSelectionStore: CockpitChartSelectionStore {
    private let directory: URL
    private var failures: Int
    private let beforeWrite: @Sendable () throws -> Void

    init(directory: URL, failNextSaves: Int = 0, beforeWrite: @escaping @Sendable () throws -> Void = {}) {
        self.directory = directory
        failures = failNextSaves
        self.beforeWrite = beforeWrite
    }

    func load(planID: UUID) throws -> CockpitChartSelectionRecord? {
        let data: Data
        do { data = try Data(contentsOf: path(planID)) }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile { return nil }
        // Unreadable, malformed and future records remain untouched, never defaults.
        guard let record = try? JSONDecoder().decode(CockpitChartSelectionRecord.self, from: data),
              record.version == 1, record.planID == planID else {
            throw CockpitChartSelectionError.unreadableRecord
        }
        return record
    }

    func save(planID: UUID, charts: [CockpitChartReference], expectedRevision: UUID?) throws -> CockpitChartSelectionRecord {
        // No suspension between revision validation and replacement on this store actor.
        guard try load(planID: planID)?.revision == expectedRevision else {
            throw CockpitChartSelectionError.staleRevision
        }
        let record = CockpitChartSelectionRecord(planID: planID, charts: charts)
        let data = try JSONEncoder().encode(record)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if failures > 0 {
            failures -= 1
            throw CocoaError(.fileWriteNoPermission)
        }
        try beforeWrite()
        try data.write(to: path(planID), options: .atomic)
        return record
    }

    private func path(_ id: UUID) -> URL { directory.appending(path: id.uuidString + ".json") }
}
