import Foundation

nonisolated enum SupplementalSensorEvent: Equatable, Sendable {
    struct BarometerTiming: Equatable, Sendable {
        let measurementUptimeSeconds: Double
        let receivedAt: Date
        let receiptUptimeSeconds: Double

        /// Wall-time estimate anchored at receipt; the original sensor clock is retained separately.
        var observedAt: Date {
            receivedAt.addingTimeInterval(measurementUptimeSeconds - receiptUptimeSeconds)
        }
    }

    case relativeBarometricAltitude(meters: Double, observedAt: Date, timing: BarometerTiming? = nil)
    case deviceHeading(degrees: Double, accuracyDegrees: Double?, observedAt: Date)

    static func measuredBarometricAltitude(
        meters: Double, measurementUptimeSeconds: Double, receivedAt: Date, receiptUptimeSeconds: Double
    ) -> Self? {
        guard measurementUptimeSeconds.isFinite, receiptUptimeSeconds.isFinite,
              measurementUptimeSeconds >= 0, receiptUptimeSeconds >= measurementUptimeSeconds,
              receivedAt.timeIntervalSinceReferenceDate.isFinite else { return nil }
        let timing = BarometerTiming(measurementUptimeSeconds: measurementUptimeSeconds,
            receivedAt: receivedAt, receiptUptimeSeconds: receiptUptimeSeconds)
        return .relativeBarometricAltitude(meters: meters, observedAt: timing.observedAt, timing: timing)
    }
}

@MainActor
protocol SupplementalSensorSource: AnyObject {
    func updates() -> AsyncThrowingStream<SupplementalSensorEvent, Error>
}
