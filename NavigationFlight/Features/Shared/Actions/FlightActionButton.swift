import SwiftUI

/// Native content actions. Features retain availability, confirmation and dispatch.
struct FlightActionButton<Label: View>: View {
    let emphasis: FlightActionEmphasis
    let width: FlightActionWidth
    let role: ButtonRole?
    let action: @MainActor () -> Void
    let label: Label

    init(
        emphasis: FlightActionEmphasis = .primary,
        width: FlightActionWidth = .fill,
        role: ButtonRole? = nil,
        action: @escaping @MainActor () -> Void,
        @ViewBuilder label: () -> Label
    ) {
        self.emphasis = emphasis
        self.width = width
        self.role = role
        self.action = action
        self.label = label()
    }

    var body: some View {
        styledButton
            .font(.body)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
    }

    @ViewBuilder
    private var styledButton: some View {
        switch emphasis {
        case .primary:
            button.buttonStyle(.borderedProminent)
        case .secondary:
            button.buttonStyle(.bordered)
        case .plain:
            button.buttonStyle(.borderless)
        }
    }

    private var button: some View {
        Button(role: role, action: action) {
            label
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                // Expand the label so the native background expands with it.
                // Borderless controls have no native platter padding to size them.
                .frame(minWidth: 44, maxWidth: width == .fill ? .infinity : nil,
                       minHeight: emphasis == .plain ? 50 : nil)
                .contentShape(.rect)
        }
    }
}
