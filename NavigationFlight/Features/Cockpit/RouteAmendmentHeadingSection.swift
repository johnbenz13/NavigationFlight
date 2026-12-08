import SwiftUI

struct RouteAmendmentHeadingSection: View {
    let entry: RouteAmendmentLegEntry
    let onIntent: (RouteAmendmentDraft.Intent) -> Void

    var body: some View {
        HeadingInputSection(heading: entry.magneticHeading, indexColor: RouteAmendmentPanelStyle.reference, onClear: {
            onIntent(.editLegField(.heading, ""))
        }) { value in
            onIntent(.editLegField(.heading, String(format: "%03d", value)))
        }
    }
}
