import SwiftUI

#Preview("Actions · roles and availability") {
    ScrollView {
        VStack(alignment: .leading, spacing: 16) {
            ForEach([false, true], id: \.self) { disabled in
                FlightActionGroup {
                    Text(disabled ? "Disabled" : "Enabled")
                    FlightActionButton(action: {}) { Text("Primary action") }
                    FlightActionButton(emphasis: .secondary, action: {}) { Text("Secondary action") }
                    FlightActionButton(emphasis: .plain, role: .cancel, action: {}) { Text("Cancel") }
                    FlightActionButton(emphasis: .plain, role: .destructive, action: {}) { Text("Restart Flight…") }
                }
                .disabled(disabled)
            }
            FlightActionButton(width: .intrinsic, action: {}) {
                Label("Add", systemImage: "plus")
            }
            FlightActionButton(action: {}) {
                Text("Continue to Cockpit · המשך לטיסה · A longer mixed-language action")
            }
        }
        .padding()
    }
}

#Preview("Footers · helper and destructive section") {
    VStack(alignment: .leading, spacing: 12) {
        FlightActionGroup(consequence: "Keeps the current Flight and returns to the cockpit without changing timing or progress.") {
            FlightActionButton(action: {}) { Text("Continue to Cockpit") }
        }
        FlightActionButton(emphasis: .secondary, action: {}) { Text("Load Updated Plan") }
        FlightDestructiveActionSection("Flight Actions") {
            FlightActionGroup(consequence: "Creates a new ready Flight. Existing progress or edits require confirmation.") {
                FlightActionButton(emphasis: .plain, role: .destructive, action: {}) { Text("Restart Flight…") }
            }
        }
    }
    .padding()
}
