import SwiftUI

struct TimeInputSection: View {
    enum Component: String { case minutes, seconds }

    let title: LocalizedStringKey
    let readout: String
    var readoutAccessibilityLabel: String?
    let readoutIdentifier: String
    let minutes: Int?
    let seconds: Int?
    var minutePresentation: TimeWheelControl.Presentation = .cyclic
    let automationPrefix: String
    let inputLabel: String
    var onClear: ((Component) -> Void)?
    let onStep: (Component, Int) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var wheelHeight = 108
    @ScaledMetric(relativeTo: .body) private var wheelWidth = 110

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.body).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Text(readout).font(.body).monospacedDigit()
                    .accessibilityIdentifier(readoutIdentifier)
                    .accessibilityLabel(readoutAccessibilityLabel ?? readout)
            }
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 14))
            layout {
                wheel(.minutes, title: "Minutes", selection: minutes)
                wheel(.seconds, title: "Seconds", selection: seconds)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func wheel(_ component: Component, title: LocalizedStringKey, selection: Int?) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(title).font(.footnote).foregroundStyle(NavigationInputPalette.secondary)
                Spacer(minLength: 4)
                if let onClear {
                    Button { onClear(component) } label: {
                        Text("Clear").frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Clear \(inputLabel.lowercased()) \(component.rawValue)")
                    .accessibilityIdentifier("clear-\(automationPrefix)-\(component.rawValue)")
                }
            }
            .frame(minHeight: 44)
            TimeWheelControl(
                selection: selection,
                presentation: component == .minutes ? minutePresentation : .cyclic,
                automationIdentifier: "\(automationPrefix)-field-\(component.rawValue)",
                accessibilityLabel: "\(inputLabel) \(component.rawValue)"
            ) { onStep(component, $0) }
                .accessibilityIdentifier("\(automationPrefix)-field-\(component.rawValue)")
                .frame(width: min(wheelWidth, 240), height: wheelHeight)
                .clipped()
        }
        .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 152)
    }
}
