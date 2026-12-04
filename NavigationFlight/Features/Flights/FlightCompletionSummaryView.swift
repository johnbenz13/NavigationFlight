import SwiftUI

struct FlightCompletionSummaryView: View {
    let summary: FlightCompletionSummary
    let library: FlightRecordingLibrary
    var offersContinuation = false
    var continuationSaving = false
    var continuationFailed = false
    var onContinue: () -> Void = {}
    var onRetry: () -> Void = {}
    let onReturn: () -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var opensDebrief = false
    @State private var overviewReady = false
    @State private var dismissedFailure = false

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.width < 600
            let constrained = compact && geometry.size.height < 650
            CompletionSummaryLayout(compact: compact, constrained: constrained,
                                    continuationVisible: offersContinuation) {
                identity(compact: compact, constrained: constrained)
                overview(compact: compact)
                if offersContinuation {
                    continuation(compact: compact)
                } else {
                    Color.clear.frame(height: 0)
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if constrained { routeIdentity(compact: compact) }
                        details(columns: compact ? 2 : 4)
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .accessibilityIdentifier("completion-summary-details")
                .frame(idealHeight: compact ? 266 : 150)
                Button { opensDebrief = true } label: {
                    Text("Open Debrief").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .accessibilityIdentifier("completion-open-debrief")
            }
            .padding(compact ? 16 : 24)
            .background(Color(.systemBackground))
        }
        .alert("Flight wasn’t continued", isPresented: Binding(
            get: { continuationFailed && !dismissedFailure },
            set: { if !$0 { dismissedFailure = true } }
        )) {
            Button("Retry") { dismissedFailure = false; onRetry() }
            Button("Return to Cockpit", role: .cancel, action: onReturn)
        } message: {
            Text("Recording remains stopped until this correction is saved. Retry to reconcile the operation. Your original ending and history are preserved.")
        }
        .onChange(of: continuationSaving) { _, saving in
            if saving { dismissedFailure = false }
        }
        .controlSize(.large)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("flight-completion-summary")
        .fullScreenCover(isPresented: $opensDebrief) {
            CompletedFlightDebriefView(summary: summary, library: library) { opensDebrief = false }
                .id("\(summary.id):\(summary.revision)")
        }
    }

    private func identity(compact: Bool, constrained: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if compact {
                completionTitle
                returnButton(compact: true)
            } else {
                HStack {
                    completionTitle
                    Spacer(minLength: 16)
                    returnButton(compact: false)
                }
            }
            if !constrained { routeIdentity(compact: compact) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var completionTitle: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            Text("Flight Completed")
        }
        .font(.largeTitle)
    }

    private func returnButton(compact: Bool) -> some View {
        Button(action: onReturn) {
            Text("Return to Cockpit").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .tint(.gray)
        .foregroundStyle(.primary)
        .frame(maxWidth: compact ? .infinity : 220)
        .accessibilityIdentifier("completion-return-to-flight")
    }

    private func routeIdentity(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Planned route · \(summary.plannedDeparture ?? "Unavailable") → \(summary.plannedDestination ?? "Unavailable")")
                .font(compact ? .body : .title2.bold())
                .fixedSize(horizontal: false, vertical: true)
            Text("\(summary.startedAt.formatted(date: .abbreviated, time: .omitted)) · Times shown in local time")
                .font(.footnote)
        }
    }

    private func continuation(compact: Bool) -> some View {
        let layout = compact ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text("Flight ended too soon? Resume the same Flight.").font(.footnote)
            if !compact { Spacer() }
            Button(action: onContinue) {
                Text(continuationSaving ? "Continuing Flight…" : "Continue This Flight")
                    .frame(maxWidth: compact ? .infinity : nil, minHeight: 50)
            }
            .buttonStyle(.borderless)
            .disabled(continuationSaving)
            .accessibilityIdentifier("continue-this-flight")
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
            Group {
                if summary.plannedRoute.isEmpty && summary.trackSegments.allSatisfy({ $0.samples.isEmpty }) {
                    VStack(alignment: .leading) {
                        Text("Chart unavailable").bold()
                        Text("Planned route and recorded track unavailable").bold()
                        Spacer()
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(Color(.secondarySystemBackground))
                    .onAppear { overviewReady = true }
                } else {
                    FlightCompletionOverview(summary: summary) { overviewReady = true }
                }
            }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Historical flight overview")
                .accessibilityValue(overviewReady ? "Historical map loaded" : "Loading historical map")
                .accessibilityIdentifier("completion-overview")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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

        }
    }

    private func metric(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: horizontalSizeClass == .compact ? 2 : 8) {
            Text(title).font(.footnote)
            Text(value).font(.title2.bold())
                .minimumScaleFactor(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
        .padding(.horizontal, horizontalSizeClass == .compact ? 12 : 16)
        .padding(.vertical, 16)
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

/// Keeps actions reachable while the map expands; only the detail region scrolls.
private struct CompletionSummaryLayout: Layout {
    let compact: Bool
    let constrained: Bool
    let continuationVisible: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 5 else { return }
        let width = bounds.width
        let spacing: CGFloat = compact ? 12 : 16
        let header = subviews[0].sizeThatFits(.init(width: width, height: nil)).height
        let continuation = continuationVisible
            ? subviews[2].sizeThatFits(.init(width: width, height: nil)).height : 0
        let action = max(50, subviews[4].sizeThatFits(.init(width: width, height: nil)).height)
        let idealDetails: CGFloat = compact ? 266 : 150
        let gaps = spacing * (continuationVisible ? 4 : 3)
        let available = max(0, bounds.height - header - continuation - action - gaps)
        // Narrow phones need the same geographic fit space as 402 pt devices;
        // a shorter north/south route fit can fall below bundled chart zooms.
        let minimumMap: CGFloat = compact ? (constrained ? 200 : 265) : 200
        let details = min(idealDetails, max(44, available - minimumMap))
        let map = max(0, available - details)
        let heights = [header, map, continuation, details, action]
        var y = bounds.minY
        for index in subviews.indices {
            subviews[index].place(at: .init(x: bounds.minX, y: y), anchor: .topLeading,
                                 proposal: .init(width: width, height: heights[index]))
            y += heights[index]
            if index < 4 && (index != 2 || continuationVisible) { y += spacing }
        }
    }
}
