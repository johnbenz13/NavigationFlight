import SwiftUI

struct FlightDestructiveActionSection<Content: View>: View {
    let title: LocalizedStringKey
    let content: Content

    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()
                .padding(.vertical, 6)
            Text(title)
                .font(.body)
                .foregroundStyle(.secondary)
            content
        }
    }
}
