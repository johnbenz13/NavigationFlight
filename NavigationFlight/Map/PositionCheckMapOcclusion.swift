import SwiftUI

struct PositionCheckMapOcclusion: PreferenceKey {
    static let defaultValue: [CGRect] = []

    static func reduce(value: inout [CGRect], nextValue: () -> [CGRect]) {
        value.append(contentsOf: nextValue())
    }
}

extension View {
    /// Apply before the alignment frame so only the visible control excludes chart.
    func positionCheckMapOcclusion() -> some View {
        background {
            GeometryReader { geometry in
                Color.clear.preference(
                    key: PositionCheckMapOcclusion.self,
                    value: [geometry.frame(in: .named("position-check-map"))]
                )
            }
        }
    }
}
