import SwiftUI

/// Development evidence collection, using native adaptive controls.
struct ArrivalShadowView: View {
    let controller: ArrivalShadowController

    var body: some View {
        Form {
            Section("Next-flight evidence") {
                Text("Experimental diagnostics only. Recording decisions stay with the existing detector.")
                Text(controller.status)
                    .accessibilityIdentifier("arrival-shadow-status")
                if let failure = controller.failure {
                    Text(failure).foregroundStyle(.red)
                }
                if controller.isCapturing {
                    Button("Stop shadow capture", role: .destructive) {
                        Task { await controller.stop() }
                    }
                    .accessibilityIdentifier("arrival-shadow-stop")
                } else {
                    Button("Start shadow capture for this Flight") {
                        Task { await controller.start() }
                    }
                    .disabled(controller.flightID == nil || controller.productionHasClosed || controller.isTransitioning)
                    .accessibilityIdentifier("arrival-shadow-start")
                }
            }
            Section("Capture limits") {
                Text("Start before departure with a Flight loaded. Capture stops after four hours, 30,000 fixes or 32 MiB, or ten minutes after production recording ends. End Recording and replacing the Flight also stop it.")
                Text("Location stays active after production closure while shadow capture continues, using additional battery. Leave the device in the parked aircraft for at least five minutes when practical. No extra in-flight action is needed.")
            }
            Section("Private local exports") {
                Text("Contains precise tracks and sensor timing. Only the three latest sessions are kept. Capture does not resume after app termination. Share only when you choose; partial interrupted files remain useful.")
                if controller.isCapturing {
                    Text("Stop shadow capture before exporting a stable sidecar.")
                } else {
                    ForEach(controller.files, id: \.self) { file in
                        ShareLink("Export shadow evidence", item: file,
                                  preview: SharePreview(file.lastPathComponent))
                            .accessibilityIdentifier("arrival-shadow-export")
                    }
                }
            }
            Section("After the flight") {
                Text("Note approximate local landing and parking times, any go-around or prolonged taxi hold, and when the device left the aircraft. Mark uncertain recollections as approximate. Export the normal diagnostic bundle separately; navigation actions are not touchdown ground truth.")
            }
        }
        .navigationTitle("Arrival Diagnostics")
    }
}
