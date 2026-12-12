import Foundation

/// Pin the verified snapshot and selected row for the entire viewer lifetime.
struct CockpitChartViewerInput: Identifiable {
    let row: CockpitChartList.Row
    let catalog: ChartCatalog
    let resources: ChartResources
    var id: String { row.id }
}
