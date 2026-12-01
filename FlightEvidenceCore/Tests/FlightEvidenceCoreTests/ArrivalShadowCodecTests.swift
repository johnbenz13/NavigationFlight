import Foundation
import Testing
@testable import FlightEvidenceCore

struct ArrivalShadowCodecTests {
    @Test func preciseClocksAndUnknownVersions() throws {
        let codec = ArrivalShadowCodec()
        var row = ArrivalShadowRecord(kind: .header, flightIdentifier: UUID(), wallClock: Date(timeIntervalSince1970: 100.125))
        row.policyJSON = "{\"version\":\"synthetic\"}"
        row.monotonicSeconds = 99.125
        #expect(try codec.decodeLine(codec.encode(row)) == row)
        row.schemaVersion = 3
        #expect(throws: DiagnosticBundleCodecError.unsupportedSchemaVersion(3)) { try codec.encode(row) }
    }
    @Test func missingReceiptClockCannotSilentlySkipAnObservation() throws {
        var row = ArrivalShadowRecord(kind: .observation, flightIdentifier: UUID(), wallClock: Date(timeIntervalSince1970: 100))
        row.sequence = 1
        row.segmentIdentifier = UUID()
        row.sample = .init(latitudeDegrees: 0, longitudeDegrees: 0, observedAt: row.wallClock, horizontalAccuracyMeters: 3)
        #expect(throws: DiagnosticBundleCodecError.invalidEventPayload(kind: "shadowObservation")) { try ArrivalShadowCodec().encode(row) }
    }

    @Test func unrepresentableMonotonicTimeFailsBeforeDurationConversion() throws {
        var row = ArrivalShadowRecord(kind: .header, flightIdentifier: UUID(), wallClock: Date(timeIntervalSince1970: 100))
        row.policyJSON = "{}"
        row.monotonicSeconds = 1e100
        #expect(throws: DiagnosticBundleCodecError.invalidMeasurement) { try ArrivalShadowCodec().encode(row) }
    }

    @Test func barometerClocksRoundTripAndLegacyRemainsReadable() throws {
        let codec = ArrivalShadowCodec()
        var row = ArrivalShadowRecord(kind: .header, flightIdentifier: UUID(), wallClock: Date(timeIntervalSince1970: 1000))
        row.policyJSON = "{}"
        row.barometerObservedAt = Date(timeIntervalSince1970: 990)
        row.barometerMeasurementUptimeSeconds = 100
        row.barometerReceiptUptimeSeconds = 110
        row.barometerReceivedAt = row.wallClock
        #expect(try codec.decodeLine(codec.encode(row)) == row)
        row.barometerReceiptUptimeSeconds = 99
        #expect(throws: DiagnosticBundleCodecError.invalidMeasurement) { try codec.encode(row) }
        row.schemaVersion = 1
        row.barometerMeasurementUptimeSeconds = nil
        row.barometerReceiptUptimeSeconds = nil
        row.barometerReceivedAt = nil
        let legacy = try codec.decodeLine(codec.encode(row))
        #expect(legacy.barometerMeasurementUptimeSeconds == nil)
        #expect(legacy.barometerObservedAt == row.barometerObservedAt)
    }

}
