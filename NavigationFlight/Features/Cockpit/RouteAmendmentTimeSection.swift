import SwiftUI

struct RouteAmendmentTimeSection: View {
    let entry: RouteAmendmentLegEntry
    let onIntent: (RouteAmendmentDraft.Intent) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TimeInputSection(
                title: "Leg time",
                readout: "\(entry.minutes.isEmpty ? "--" : entry.minutes):\(entry.seconds.isEmpty ? "--" : entry.seconds)",
                readoutAccessibilityLabel: "Leg time, \(entry.minutes.isEmpty ? "minutes Not set" : entry.minutes + " minutes"), \(entry.seconds.isEmpty ? "seconds Not set" : entry.seconds + " seconds")",
                readoutIdentifier: "amendment-duration-readout",
                minutes: entry.timeSelection(.minutes), seconds: entry.timeSelection(.seconds),
                automationPrefix: "amendment", inputLabel: "Leg time",
                onClear: { onIntent(.selectLegTime($0 == .minutes ? .minutes : .seconds, nil)) }
            ) { component, steps in
                onIntent(.advanceLegTime(component == .minutes ? .minutes : .seconds, steps))
            }
            if entry.preservesAcceptedDuration, let duration = entry.durationSeconds, duration >= 3600 {
                Text("Existing leg time \(RouteAmendmentLegEntry.durationText(duration)) is unchanged until edited.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if entry.invalidEnteredFields.contains(.duration) {
                Text("Enter a positive leg time up to 59:59.")
                    .font(.caption).foregroundStyle(RouteAmendmentPanelStyle.overPlannedInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("amendment-error-duration")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

}
