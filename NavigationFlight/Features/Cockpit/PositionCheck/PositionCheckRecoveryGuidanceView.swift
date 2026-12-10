import SwiftUI

struct PositionCheckRecoveryGuidanceView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption2) private var headingSize = 12.0
    @ScaledMetric(relativeTo: .caption2) private var metricLabelSize = 10.0
    @ScaledMetric(relativeTo: .title2) private var metricValueSize = 27.0
    @ScaledMetric(relativeTo: .caption2) private var noteSize = 11.0
    @ScaledMetric(relativeTo: .caption) private var detailSize = 13.0
    let recovery: PositionCheckPresentation.Recovery

    var body: some View {
        Group {
            switch recovery {
            case .guidance(let course, let time, _):
                guidanceCard(course: course, time: time)
            case .onTrack:
                explanation(title: "ON TRACK", detail: "Position remains visible; no corrective course is needed.")
            case .positionOnly:
                explanation(title: "POSITION ONLY", detail: "Position available — recovery guidance unavailable.")
            case .noSensibleIntercept(let detail):
                explanation(title: "NO SENSIBLE INTERCEPT", detail: detail)
            case .extremeDisplacement:
                explanation(
                    title: "OUTSIDE RECOVERY RANGE",
                    detail: "Outside recovery-guidance range — review navigation."
                )
            }
        }
        .accessibilityIdentifier("position-check-recovery")
    }

    private func guidanceCard(course: String, time: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("REJOIN ACTIVE LEG")
                .font(.system(size: headingSize, weight: .bold))
                .foregroundStyle(accessibleOrange)
                .frame(minHeight: 18, alignment: .leading)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 0) {
                    metric(title: "SUGGESTED COURSE", value: course)
                        .frame(minWidth: 140, alignment: .leading)
                    metric(title: "REJOIN IN", value: time)
                }
                VStack(alignment: .leading, spacing: 8) {
                    metric(title: "SUGGESTED COURSE", value: course)
                    metric(title: "REJOIN IN", value: time)
                }
            }
            Text("Apply wind correction")
                .font(.system(size: noteSize, weight: .medium))
                .foregroundStyle(secondaryInk)
                .frame(minHeight: 18, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : 284, alignment: .leading)
        .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? 360 : nil, alignment: .leading)
        .frame(minHeight: 122, alignment: .topLeading)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).stroke(borderOrange, lineWidth: 1.5) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: "Rejoin active leg. Suggested magnetic course \(course). Rejoin in \(time). Apply wind correction."))
    }

    private func metric(title: LocalizedStringKey, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: metricLabelSize, weight: .bold)).foregroundStyle(secondaryInk)
            Text(value).font(.system(size: metricValueSize, weight: .bold)).monospacedDigit().foregroundStyle(primaryInk)
        }
    }

    private func explanation(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: title).font(.system(size: noteSize, weight: .bold)).foregroundStyle(.primary)
            Text(verbatim: detail).font(.system(size: detailSize)).foregroundStyle(.primary)
        }
        .padding(12)
        .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : 284, alignment: .leading)
        .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? 360 : nil, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).stroke(borderOrange, lineWidth: 1.5) }
        .accessibilityElement(children: .combine)
    }

    private var primaryInk: Color {
        colorScheme == .dark ? .primary : Color(red: 21 / 255, green: 24 / 255, blue: 33 / 255)
    }
    private var secondaryInk: Color {
        colorScheme == .dark ? .secondary : Color(red: 89 / 255, green: 98 / 255, blue: 115 / 255)
    }
    private var borderOrange: Color { Color(red: 1, green: 138 / 255, blue: 0) }

    private var accessibleOrange: Color {
        Color(red: 154 / 255, green: 74 / 255, blue: 0)
    }
}
