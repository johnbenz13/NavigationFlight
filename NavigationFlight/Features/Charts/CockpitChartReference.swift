import Foundation

/// Retained display metadata only; never copies catalog assets or navigation evidence.
nonisolated struct CockpitChartReference: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let aerodromeID: String
    let aerodromeName: String
    let aerodromeCode: String

    init(_ selection: ChartSelection) {
        id = selection.id
        title = selection.chart.title
        aerodromeID = selection.aerodrome.id
        aerodromeName = selection.aerodrome.name
        aerodromeCode = selection.aerodrome.code
    }

    static func unique(_ references: [Self]) -> [Self] {
        var seen: Set<String> = []
        return references.filter { seen.insert($0.id).inserted }
    }
}
