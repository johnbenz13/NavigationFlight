import SwiftUI

struct FlightActionGroup<Content: View>: View {
    let consequence: String?
    let content: Content

    init(consequence: String? = nil, @ViewBuilder content: () -> Content) {
        self.consequence = consequence
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
            if let consequence {
                Text(consequence)
                    .font(.footnote)
                    .foregroundStyle(FlightActionPalette.supportingText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
