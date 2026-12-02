import FlightEvidenceCore
import SwiftUI

/// Summary entry reuses the existing evidence reader, model and Debrief destination.
struct CompletedFlightDebriefView: View {
    @State private var model: FlightDebriefModel
    @State private var attempt = 0
    let onReturn: () -> Void

    init(summary: FlightCompletionSummary, library: FlightRecordingLibrary, onReturn: @escaping () -> Void) {
        self.onReturn = onReturn
        _model = State(initialValue: FlightDebriefModel {
#if DEBUG
            if ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] != nil {
                if ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_SUMMARY_DEBRIEF"] == "loading" {
                    try await Task.sleep(for: .seconds(60))
                }
                if ProcessInfo.processInfo.environment["NAVIGATION_FLIGHT_UI_TEST_SUMMARY_DEBRIEF"] == "failure" {
                    throw FlightRecordingStoreError.operationFailed(id: summary.id)
                }
            }
#endif
            return try await library.debriefEvidence(id: summary.id, sourceState: .closed)
        })
    }

    var body: some View {
        NavigationStack {
            Group {
                switch model.state {
                case .loaded(let debrief):
                    FlightDebriefView(model: model, debrief: debrief)
                case .loading:
                    panel(title: "Opening Debrief…", message: "Loading the retained evidence for this Flight.") {
                        Button(action: onReturn) { Text("Cancel").frame(maxWidth: .infinity) }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("completion-debrief-cancel")
                    }
                case .failed:
                    panel(title: "Debrief couldn’t be opened", message: "Your completed Flight is preserved. Try again or return to its summary.") {
                        Button { attempt += 1 } label: { Text("Retry").frame(maxWidth: .infinity) }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("completion-debrief-retry")
                        Button(action: onReturn) { Text("Return to Summary").frame(maxWidth: .infinity) }
                            .buttonStyle(.bordered)
                            .accessibilityIdentifier("completion-debrief-return")
                    }
                }
            }
            .toolbar {
                if case .loaded = model.state {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Return to Summary", action: onReturn)
                            .accessibilityIdentifier("completion-debrief-return")
                    }
                }
            }
        }
        .controlSize(.large)
        .task(id: attempt) { await model.load() }
        .onDisappear { model.pause() }
        .accessibilityIdentifier("completed-flight-debrief")
    }

    private func panel<Actions: View>(title: String, message: String, @ViewBuilder actions: () -> Actions) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title2.bold())
            Text(message)
            actions()
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonBorderShape(.capsule)
        }
        .padding(20)
        .frame(maxWidth: 516)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
