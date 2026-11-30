import SwiftUI

struct UndoDurationSelectionView: View {
    let selection: UndoDuration
    let onSelect: (UndoDuration) -> Void
    @State private var availableWidth: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Group {
                    Text("Choose how long Undo stays available after a successful navigation report.")
                        .foregroundStyle(.secondary)
                    VStack(spacing: 8) {
                        ForEach(UndoDuration.allCases, id: \.rawValue) { choice in
                            Button { onSelect(choice) } label: {
                                HStack(spacing: 16) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(choice.title)
                                        if choice == .fiveSeconds || choice == .none {
                                            Text(choice == .fiveSeconds ? "Default" : "No Undo opportunity")
                                                .font(.subheadline).foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer(minLength: 12)
                                    if choice == selection {
                                        Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true)
                                    }
                                }
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 16)
                                .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                            .accessibilityAddTraits(choice == selection ? [.isSelected] : [])
                            .accessibilityIdentifier("undo-duration-choice-\(choice.rawValue)")
                        }
                    }
                }
                Text("Selecting saves immediately and returns to Settings. Back keeps your saved choice.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("Applies to the next eligible action, including in the current Flight. An available Undo keeps its original deadline.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.vertical, 24)
            .padding(.horizontal, availableWidth >= 700 ? 72 : 20)
        }
        .background(Color(.systemGroupedBackground))
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { availableWidth = $0 }
        .navigationTitle("Undo duration")
        .toolbarTitleDisplayMode(.large)
        .accessibilityIdentifier("undo-duration-selector")
    }
}
