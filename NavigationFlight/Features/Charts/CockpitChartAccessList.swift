import Foundation

struct CockpitChartAccessList {
    struct Row: Identifiable {
        let reference: CockpitChartReference
        let selection: ChartSelection?
        let context: String
        var id: String { reference.id }
    }

    let explanation: String
    let heading: String
    let rows: [Row]
    let notice: String?

    init(catalog: ChartCatalog, departure: AerodromeReference?, arrival: AerodromeReference?, hasRecordedLegTiming: Bool, selected: [CockpitChartReference]) {
        let selected = CockpitChartReference.unique(selected)
        if !selected.isEmpty {
            explanation = "Your saved cockpit selection overrides the phase defaults."
            heading = "SELECTED CHARTS · \(selected.count)"
            rows = selected.map { reference in
                let selection = catalog.selection(for: reference.id)
                return Row(reference: selection.map(CockpitChartReference.init) ?? reference, selection: selection,
                           context: selection.map { "\($0.aerodrome.code) · Selected for this Flight Plan" } ?? "Unavailable · selection retained")
            }
            notice = rows.contains { $0.selection == nil }
                ? "Choose a replacement or remove the selection. No other chart is substituted automatically." : nil
            return
        }
        let endpoint: CockpitChartList.Endpoint = hasRecordedLegTiming ? .arrival : .departure
        let reference = hasRecordedLegTiming ? arrival : departure
        explanation = hasRecordedLegTiming
            ? "After navigation starts · Arrival procedures and circuit."
            : "Before the first Start leg · Departure procedures and circuit."
        guard let reference, let aerodrome = catalog.aerodrome(matching: reference) else {
            heading = "CHARTS UNAVAILABLE"
            rows = []
            notice = reference == nil
                ? "The loaded Flight Plan does not specify a \(endpoint.rawValue.lowercased()) aerodrome. Choose charts from the catalog for cockpit access."
                : "The AIP could not identify the Flight’s \(endpoint.rawValue.lowercased()) aerodrome from its identifiers. Choose charts from the catalog for cockpit access."
            return
        }
        var seen: Set<String> = []
        rows = aerodrome.charts.filter {
            ($0.roles.contains(endpoint.role) || $0.roles.contains(.circuit)) && seen.insert($0.id).inserted
        }.map { chart in
            let selection = ChartSelection(aerodrome: aerodrome, chart: chart)
            return Row(reference: CockpitChartReference(selection), selection: selection,
                       context: "\(aerodrome.code) · \(chart.roles.map(\.rawValue).joined(separator: " / "))")
        }
        heading = rows.isEmpty ? "CHARTS UNAVAILABLE" : "\(endpoint.rawValue.uppercased()) · \(aerodrome.code)"
        if rows.isEmpty {
            notice = "No matching charts are available for this Flight’s \(endpoint.rawValue.lowercased()) aerodrome. Choose charts from the catalog for cockpit access."
        } else if !rows.contains(where: { $0.selection?.chart.roles.contains(.circuit) == true }) {
            notice = "Circuit chart unavailable. Available \(endpoint.rawValue.lowercased()) charts are still listed."
        } else { notice = nil }
    }

    func viewerRow(for id: String) -> CockpitChartList.Row? {
        guard let selection = rows.first(where: { $0.id == id })?.selection else { return nil }
        return CockpitChartList.Row(selection: selection, endpoints: [])
    }
}
