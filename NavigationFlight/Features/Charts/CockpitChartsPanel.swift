import SwiftUI

struct CockpitChartsPanel: View {
    let list: CockpitChartAccessList?
    let selectionError: String?
    let isLoading: Bool
    let returnFocus: String?
    let onOpen: (String) -> Void
    let onChoose: () -> Void
    let onRetry: () -> Void
    let onClose: () -> Void
    var onContentHeight: (CGFloat) -> Void = { _ in }
    @AccessibilityFocusState private var focusedRow: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Flight charts")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("cockpit-charts-title")
                Spacer(minLength: 12)
                Button(action: onClose) {
                    Text("Close").font(.subheadline.weight(.semibold))
                        .frame(minWidth: 60, minHeight: 48).contentShape(.rect)
                }
                    .accessibilityIdentifier("close-cockpit-charts")
            }
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if isLoading {
                            ProgressView("Loading selection…")
                        } else if let selectionError {
                            heading("SAVED SELECTION UNAVAILABLE")
                            detail(selectionError)
                            retry("Retry loading selection")
                        } else if let list {
                            detail(list.explanation)
                            heading(list.heading)
                            ForEach(list.rows) { row in
                                if row.selection != nil {
                                    Button { onOpen(row.id) } label: {
                                        CockpitChartRow(title: row.reference.title, context: row.context, disclosure: true)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("cockpit-chart-\(row.id)")
                                    .accessibilityFocused($focusedRow, equals: row.id)
                                    .id(row.id)
                                } else {
                                    CockpitChartRow(title: row.reference.title, context: row.context, symbol: "exclamationmark.triangle")
                                        .accessibilityIdentifier("cockpit-chart-unavailable-\(row.id)")
                                }
                            }
                            if list.rows.contains(where: { $0.selection == nil }) { retry("Retry unavailable chart") }
                            if let notice = list.notice { detail(notice) }
                        } else {
                            heading("CHART CATALOG UNAVAILABLE")
                            detail("The chart catalog could not be opened. Existing selections are retained.")
                            retry("Retry opening catalog")
                        }
                        Button(action: onChoose) {
                            Text("Choose cockpit charts").font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
                        }
                            .accessibilityIdentifier("choose-cockpit-charts")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { onContentHeight($0 + 104) }
                }
                .accessibilityIdentifier("cockpit-charts-scroll")
                .task(id: returnFocus) {
                    if let returnFocus, list?.rows.contains(where: { $0.id == returnFocus }) == true {
                        scroll.scrollTo(returnFocus, anchor: .center)
                        focusedRow = returnFocus
                    }
                }
            }
        }
        .padding(22)
        .background(Color(.systemBackground))
        .accessibilityElement(children: .contain)
    }

    private func heading(_ title: String) -> some View {
        Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
    }

    private func detail(_ text: String) -> some View {
        Text(text).font(.footnote).foregroundStyle(.secondary)
    }

    private func retry(_ title: String) -> some View {
        Button(action: onRetry) {
            Text(title).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
        }
    }
}
