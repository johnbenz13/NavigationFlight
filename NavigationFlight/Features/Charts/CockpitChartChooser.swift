import SwiftUI

struct CockpitChartChooser: View {
    let controller: CockpitChartSelectionController
    let draftID: UUID
    let departure: AerodromeReference?
    let arrival: AerodromeReference?
    let onClose: () -> Void
    @State private var path: [String] = []
    @State private var initialChoices: [CockpitChartReference] = []

    private var draft: CockpitChartSelectionController.Draft? {
        controller.draft.flatMap { $0.id == draftID ? $0 : nil }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Text("Saved for this Flight Plan before loading and during flight.")
                .font(.footnote).foregroundStyle(.secondary)
            if let draft, draft.isLoading {
                ProgressView("Loading selection…")
                Spacer()
            } else if controller.catalog == nil {
                recovery("CHART CATALOG UNAVAILABLE", detail: "The catalog could not be opened. Existing selections are retained. Retry or cancel without changing cockpit charts.")
                Button { controller.retryCatalog?() } label: {
                    Text("Retry opening catalog").frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
                }
                Spacer()
            } else {
                if let error = draft?.error {
                    recovery(draft?.hasLoadedSelection == true ? "COULDN’T SAVE SELECTION" : "SAVED SELECTION UNAVAILABLE", detail: error)
                }
                NavigationStack(path: $path) {
                    draftContent
                        .navigationDestination(for: String.self) { destination in
                            if destination == "catalog" { catalogContent }
                            else { aerodromeContent(destination) }
                        }
                        .toolbar(.hidden, for: .navigationBar)
                }
            }
        }
        .padding(22)
        .background(Color(.systemBackground))
        .task(id: draftID) {
            await controller.prepareDraft(draftID)
            guard !Task.isCancelled, let current = draft else { return }
            initialChoices = current.charts.isEmpty ? endpointChoices : current.charts
        }
        .onChange(of: draft?.error) { _, error in
            if error != nil, let current = draft, current.hasLoadedSelection {
                // Keep failed-save choices immediately visible in the approved
                // recovery region rather than retaining an offscreen catalog row.
                initialChoices = current.charts.isEmpty ? endpointChoices : current.charts
                path = []
            }
        }
        .onChange(of: controller.completedDraftID) { _, completed in
            if completed == draftID { onClose() }
        }
        .onDisappear { controller.cancel(draftID) }
    }

    private var header: some View {
        HStack {
            Button {
                controller.cancel(draftID)
                onClose()
            } label: { Text("Cancel").frame(minWidth: 64, minHeight: 48).contentShape(.rect) }
            .accessibilityIdentifier("cancel-cockpit-chart-selection")
            Spacer(minLength: 0)
            Text(path.isEmpty ? "Choose charts" : "Chart catalog")
                .font(.subheadline.weight(.semibold))
            Spacer(minLength: 0)
            if draft?.canSave == false, draft?.error != nil {
                Button { Task {
                    await controller.retry(draftID)
                    if initialChoices.isEmpty, let current = draft { initialChoices = current.charts.isEmpty ? endpointChoices : current.charts }
                } } label: {
                    Text("Retry").frame(minWidth: 64, minHeight: 48).contentShape(.rect)
                }
                    .disabled(draft?.isLoading == true)
                    .accessibilityIdentifier("retry-cockpit-chart-selection")
            } else {
                Button { controller.save(draftID) } label: {
                    Text(draft?.isSaving == true ? "Saving…" : "Save").frame(minWidth: 64, minHeight: 48).contentShape(.rect)
                }
                    .disabled(draft?.canSave != true || draft?.isLoading == true || draft?.isSaving == true || controller.catalog == nil)
                    .accessibilityIdentifier("save-cockpit-chart-selection")
            }
        }
        .font(.subheadline)
    }

    private var draftContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                sectionHeading((draft?.charts.isEmpty ?? true) ? "NO SAVED SELECTION · PHASE DEFAULTS" : "SELECTED CHARTS · \(draft?.charts.count ?? 0)")
                ForEach(choices) { reference in selectionRow(reference) }
                NavigationLink(value: "catalog") {
                    Text("Browse all aerodromes").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
                }
                    .accessibilityIdentifier("browse-cockpit-chart-catalog")
                Button { controller.clear(draftID: draftID) } label: {
                    Text("Use phase defaults").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
                }
                    .disabled(draft?.isSaving == true)
                    .accessibilityIdentifier("use-cockpit-chart-defaults")
                Text((draft?.charts.isEmpty ?? true)
                     ? "Save an empty selection to use departure charts before the first Start leg and arrival charts afterward."
                     : "Save replaces the automatic phase defaults with only these charts. Cancel leaves the previous selection unchanged.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("cockpit-chart-selection-scroll")
    }

    private var choices: [CockpitChartReference] {
        CockpitChartReference.unique(initialChoices + (draft?.charts ?? []))
    }

    private var endpointChoices: [CockpitChartReference] {
        let endpoints = [departure, arrival].compactMap { $0 }.compactMap { controller.catalog?.aerodrome(matching: $0) }
        let endpointCharts = endpoints.flatMap { aerodrome in
            aerodrome.charts.map { CockpitChartReference(ChartSelection(aerodrome: aerodrome, chart: $0)) }
        }
        return CockpitChartReference.unique(endpointCharts)
    }

    private var orderedAerodromes: [ChartCatalog.Aerodrome] {
        let endpoints = [departure, arrival].compactMap { $0 }.compactMap { controller.catalog?.aerodrome(matching: $0) }
        var seen: Set<String> = []
        return (endpoints + (controller.catalog?.aerodromes ?? [])).filter { seen.insert($0.id).inserted }
    }

    private var catalogContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(ChartCatalog.Group.allCases, id: \.self) { group in
                    sectionHeading(group.title.uppercased())
                    ForEach(orderedAerodromes.filter { $0.group == group }) { aerodrome in
                        NavigationLink(value: aerodrome.id) {
                            VStack(alignment: .leading, spacing: 0) {
                                Divider()
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(aerodrome.name) · \(aerodrome.code)")
                                        .font(.body).foregroundStyle(.primary)
                                    Text("\(aerodrome.charts.count) charts")
                                        .font(.subheadline).foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, minHeight: 68, alignment: .leading)
                            }
                            .padding(.horizontal, 16)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("choose-chart-aerodrome-\(aerodrome.id)")
                    }
                }
                Text("Open an aerodrome to select any chart. Keep the same draft selection while browsing.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .accessibilityIdentifier("cockpit-chart-catalog-guidance")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("cockpit-chart-catalog-scroll")
        .toolbar(.hidden, for: .navigationBar)
    }

    private func aerodromeContent(_ id: String) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Button { path.removeLast() } label: {
                    Text("Back to aerodromes").frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
                }
                if let aerodrome = controller.catalog?.aerodromes.first(where: { $0.id == id }) {
                    sectionHeading("\(aerodrome.name) · \(aerodrome.code)")
                    ForEach(aerodrome.charts) { chart in
                        selectionRow(CockpitChartReference(ChartSelection(aerodrome: aerodrome, chart: chart)))
                    }
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func selectionRow(_ reference: CockpitChartReference) -> some View {
        let selected = draft?.charts.contains { $0.id == reference.id } == true
        let selection = controller.catalog?.selection(for: reference.id)
        return Button {
            controller.toggle(reference, draftID: draftID)
        } label: {
            CockpitChartRow(title: selection?.chart.title ?? reference.title,
                            context: selection.map { [$0.aerodrome.code, $0.chart.roles.map(\.rawValue).joined(separator: " / ")].filter { !$0.isEmpty }.joined(separator: " · ") } ?? "Unavailable · selection retained",
                            symbol: selected ? "checkmark.circle.fill" : "circle")
        }
        .buttonStyle(.plain)
        .disabled(draft?.isSaving == true)
        .accessibilityValue(selected ? "Selected" : "Not selected")
        .accessibilityIdentifier("choose-cockpit-chart-\(reference.id)")
    }

    private func sectionHeading(_ title: String) -> some View {
        Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
    }

    private func recovery(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeading(title)
            Text(detail).font(.footnote).foregroundStyle(.secondary)
        }
    }
}
