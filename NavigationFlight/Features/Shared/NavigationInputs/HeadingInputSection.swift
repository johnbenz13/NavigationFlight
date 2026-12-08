import SwiftUI

struct HeadingInputSection: View {
    let heading: Int?
    var indexColor: Color = Color(uiColor: .systemTeal)
    var showsTitle = true
    var automationIdentifier = "amendment-field-heading"
    var onClear: (() -> Void)?
    let onSelection: (Int) -> Void

    var body: some View {
        VStack(spacing: 6) {
            if showsTitle || onClear != nil {
                HStack {
                    Text("Magnetic heading").font(.body).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    if let onClear {
                        Button(action: onClear) {
                            Text("Clear").frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityLabel("Clear magnetic heading")
                        .accessibilityIdentifier("clear-amendment-heading")
                    }
                }
                .frame(minHeight: 44)
            }
            MagneticHeadingControl(heading: heading, indexColor: indexColor, automationIdentifier: automationIdentifier, onSelection: onSelection)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
