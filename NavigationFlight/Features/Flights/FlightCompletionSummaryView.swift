import SwiftUI

struct FlightCompletionSummaryView: View {
    let summary: FlightCompletionSummary
    let library: FlightRecordingLibrary
    let onReturn: () -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var opensDebrief = false
    @State private var overviewReady = false

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.width < 600
            let wide = geometry.size.width > 950
            ScrollView {
                VStack(alignment: .leading, spacing: compact ? 8 : 16) {
                    HStack {
                        Button(action: onReturn) {
                            Text("Return to Flight").frame(maxWidth: .infinity)
                        }
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.capsule)
                            .tint(.gray)
                            .foregroundStyle(.primary)
                            .frame(maxWidth: compact ? .infinity : 264, minHeight: 44)
                            .accessibilityIdentifier("completion-return-to-flight")
                        if !compact {
                            Spacer()
                            Text("Flight summary").font(.footnote)
                        }
                    }
                    identity(compact: compact)
                    if wide {
                        HStack(alignment: .top, spacing: 24) {
                            overview(compact: false)
                                .frame(maxWidth: .infinity)
                            details(columns: 2)
                                .frame(width: (geometry.size.width - 72) * 0.3935)
                        }
                    } else {
                        overview(compact: compact)
                        details(columns: compact ? 2 : 4)
                    }
                }
                .padding(.horizontal, compact ? 12 : 24)
                .padding(.vertical, compact ? 8 : 24)
            }
            .background(Color(.systemBackground))
        }
        .controlSize(.large)
        .accessibilityIdentifier("flight-completion-summary")
        .fullScreenCover(isPresented: $opensDebrief) {
            CompletedFlightDebriefView(summary: summary, library: library) { opensDebrief = false }
                .id("\(summary.id):\(summary.revision)")
        }
    }

    private func identity(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                Text("Flight Completed")
            }
            .font(.largeTitle)
            Text("Planned route · \(summary.plannedDeparture ?? "Unavailable") → \(summary.plannedDestination ?? "Unavailable")")
                .font(compact ? .body : .title2.bold())
                .fixedSize(horizontal: false, vertical: true)
            Text("\(summary.startedAt.formatted(date: .abbreviated, time: .omitted)) · Times shown in local time")
                .font(.footnote)
        }
    }

    private func overview(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Flight overview")
                Spacer()
                Text(compact ? "Historical" : (summary.trackSegments.isEmpty ? "Historical · No recorded track" : "Historical · Recorded track"))
                    .font(.footnote)
            }
            FlightCompletionOverview(summary: summary) { overviewReady = true }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Historical flight overview")
                .accessibilityValue(overviewReady ? "Historical map loaded" : "Loading historical map")
                .accessibilityIdentifier("completion-overview")
                .aspectRatio(1.83, contentMode: .fit)
                .clipShape(.rect(cornerRadius: compact ? 8 : 16))
                .id("\(summary.id):\(summary.revision)")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 24) { legend; coverage }
                VStack(alignment: .leading, spacing: 8) { legend; coverage }
            }
            .font(.footnote)
        }
    }

    private var legend: some View {
        HStack(spacing: 16) {
            HStack(spacing: 8) {
                Line().stroke(.blue, style: StrokeStyle(lineWidth: 3, dash: [3, 3]))
                    .frame(width: 24, height: 3)
                Text("Planned route").foregroundStyle(.blue)
            }
            HStack(spacing: 8) {
                if !summary.trackSegments.isEmpty {
                    Line().stroke(.primary, lineWidth: 3).frame(width: 24, height: 3)
                }
                Text(summary.trackSegments.isEmpty ? "Recorded track unavailable" : "Recorded track")
            }
        }
    }

    private var coverage: some View {
        Text(summary.trackSegments.isEmpty ? "GPS unavailable" : (summary.isPartial ? "Partial GPS coverage" : "Complete GPS coverage"))
            .accessibilityIdentifier("completion-coverage")
    }

    private func details(columns: Int) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Grid(horizontalSpacing: horizontalSizeClass == .compact ? 8 : 12, verticalSpacing: 8) {
                GridRow {
                    metric("Takeoff · estimated", value: time(summary.takeoffEstimate))
                    metric("Landing · estimated", value: time(summary.landingEstimate))
                    if columns == 4 {
                        metric("Airborne", value: airborne)
                        metric(summary.isPartial && summary.distanceMeters != nil ? "Distance · partial" : "Recorded distance", value: distance)
                    }
                }
                if columns == 2 {
                    GridRow {
                        metric("Airborne", value: airborne)
                        metric(summary.isPartial && summary.distanceMeters != nil ? "Distance · partial" : "Recorded distance", value: distance)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(summary.methodTitle).font(horizontalSizeClass == .compact ? .footnote : .body)
                Text(summary.methodDetail).font(.footnote)
            }
            Button { opensDebrief = true } label: {
                Text("Open Debrief").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .accessibilityIdentifier("completion-open-debrief")
        }
    }

    private func metric(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: horizontalSizeClass == .compact ? 2 : 8) {
            Text(title).font(.footnote)
            Text(value).font(.title2.bold())
                .minimumScaleFactor(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, minHeight: horizontalSizeClass == .compact ? 46 : 54, alignment: .leading)
        .padding(.horizontal, horizontalSizeClass == .compact ? 12 : 16)
        .padding(.vertical, horizontalSizeClass == .compact ? 8 : 16)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 16))
    }

    private func time(_ date: Date?) -> String { date?.formatted(date: .omitted, time: .shortened) ?? "Unavailable" }
    private var airborne: String {
        summary.airborneDuration.map { "\(Int($0.components.seconds / 60)) min" } ?? "Unavailable"
    }
    private var distance: String {
        summary.distanceMeters.map { "\(($0 / 1852).formatted(.number.precision(.fractionLength(1)))) NM" } ?? "Unavailable"
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: .init(x: rect.minX, y: rect.midY))
            path.addLine(to: .init(x: rect.maxX, y: rect.midY))
        }
    }
}
