import SwiftUI

enum PositionCheckControlAction: Equatable, Sendable {
    case holdCompleted
    case cancel
    case end
    case retry
    case requestPermission
    case openSettings
    case dismiss
}

struct PositionCheckControl: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var titleSize = 14
    @ScaledMetric(relativeTo: .caption2) private var detailSize = 11
    @State private var isHolding = false
    @State private var holdPolicy = PositionCheckHoldPolicy()

    let presentation: PositionCheckPresentation
    let onAction: (PositionCheckControlAction) -> Void
    var isCompact = false

    var body: some View {
        Group {
            // Keep the same recognizer alive as readiness becomes disclosure.
            // A recognized hold consumes its contact, including the release tap.
            if presentation.status == .ready || presentation.status == .acquiring || presentation.status == .active {
                content
                    .overlay(alignment: .bottomLeading) {
                        GeometryReader { geometry in
                            Capsule()
                                .fill(holdColor)
                                .frame(width: isHolding ? geometry.size.width : 0, height: 4)
                                .animation(
                                    accessibilityReduceMotion || !isHolding ? nil : .linear(duration: PositionCheckHoldPolicy.durationSeconds),
                                    value: isHolding
                                )
                        }
                        .frame(height: 4)
                    }
                    .onLongPressGesture(
                        minimumDuration: PositionCheckHoldPolicy.durationSeconds,
                        maximumDistance: 20
                    ) {
                        guard holdPolicy.acceptContact() else { return }
                        onAction(.holdCompleted)
                    } onPressingChanged: { pressing in
                        if pressing { holdPolicy.contactBegan() }
                        isHolding = pressing
                    }
                    .simultaneousGesture(TapGesture().onEnded {
                        if !holdPolicy.hasAcceptedContact, presentation.status == .active {
                            onAction(.end)
                        }
                    })
            } else if let action {
                Button { onAction(action) } label: { content }
                    .buttonStyle(.plain)
            } else {
                content
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.accessibilityLabel)
        .accessibilityValue(presentation.accessibilityValue)
        .accessibilityHint(presentation.accessibilityHint)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { performAccessibilityAction() }
        .accessibilityIdentifier("position-check-control")
        .background {
            GeometryReader { geometry in
                Color.clear.preference(key: PositionCheckControlBounds.self,
                                       value: geometry.frame(in: .global))
            }
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: dynamicTypeSize.isAccessibilitySize ? 5 : 2) {
            if dynamicTypeSize.isAccessibilitySize {
                PositionCheckStatus(presentation: presentation)
            }
            Text(presentation.title)
                .font((dynamicTypeSize.isAccessibilitySize ? Font.title3 : .system(size: titleSize)).weight(.bold))
                .foregroundStyle(.primary)
            Text(presentation.detail)
                .font(dynamicTypeSize.isAccessibilitySize ? .footnote : .system(size: detailSize, weight: .medium))
                .foregroundStyle(statusColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: dynamicTypeSize.isAccessibilitySize ? 74 : (isCompact ? 52 : 58), alignment: .leading)
        .frame(maxHeight: isCompact ? .infinity : nil)
        .padding(.horizontal, isCompact ? 10 : 14)
        .background(backgroundColor, in: RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(borderColor, lineWidth: 1.5)
        }
        .contentShape(RoundedRectangle(cornerRadius: 14))
    }

    private var action: PositionCheckControlAction? {
        switch presentation.status {
        case .ready, .acquiring:
            nil
        case .requesting:
            .cancel
        case .active:
            .end
        case .unavailable:
            .retry
        case .permissionRequired:
            presentation.remedy == "Allow Location" ? .requestPermission : .openSettings
        case .signalLost:
            .dismiss
        }
    }

    private func performAccessibilityAction() {
        switch presentation.status {
        case .ready, .acquiring:
            onAction(.holdCompleted)
        case .active:
            onAction(.end)
        case .requesting:
            onAction(.cancel)
        case .unavailable:
            onAction(.retry)
        case .permissionRequired:
            onAction(presentation.remedy == "Allow Location" ? .requestPermission : .openSettings)
        case .signalLost:
            onAction(.dismiss)
        }
    }

    private var statusColor: Color {
        switch presentation.status {
        case .ready:
            Color(red: 18 / 255, green: 119 / 255, blue: 58 / 255)
        case .acquiring, .requesting:
            Color(red: 10 / 255, green: 102 / 255, blue: 232 / 255)
        case .unavailable, .permissionRequired, .signalLost:
            Color(red: 196 / 255, green: 75 / 255, blue: 66 / 255)
        case .active:
            Color(red: 154 / 255, green: 74 / 255, blue: 0)
        }
    }

    private var borderColor: Color {
        presentation.status == .ready
            ? Color(red: 255 / 255, green: 138 / 255, blue: 0)
            : statusColor
    }

    private var backgroundColor: Color {
        Color(.systemBackground)
    }

    private var holdColor: Color {
        Color(red: 255 / 255, green: 138 / 255, blue: 0)
    }
}
