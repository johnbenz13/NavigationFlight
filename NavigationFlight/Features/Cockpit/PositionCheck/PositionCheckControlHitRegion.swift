import SwiftUI

/// Scene-local geometry lets modal backdrops preserve the existing Position
/// Check control's input without duplicating it or changing cockpit layout.
struct PositionCheckControlBounds: PreferenceKey {
    static let defaultValue: CGRect = .zero

    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if !next.isEmpty { value = next }
    }
}

extension EnvironmentValues {
    @Entry var positionCheckControlBounds: CGRect = .zero
}

struct PositionCheckBackdropShape: Shape {
    let controlBounds: CGRect

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        let exclusion = controlBounds.intersection(rect)
        if !exclusion.isNull, !exclusion.isEmpty { path.addRect(exclusion) }
        return path
    }
}
