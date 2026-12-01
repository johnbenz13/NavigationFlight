import Foundation

/// Independently versioned, local-only NDJSON sidecar. It is not a recording journal.
public struct ArrivalShadowRecord: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case header, observation, decision, interruption, productionClosed, stopped }
    public var schemaVersion = 2
    public let kind: Kind
    public let flightIdentifier: UUID
    public var wallClock: Date
    public var monotonicSeconds: Double?
    public var sequence: UInt64?
    public var segmentIdentifier: UUID?
    public var sample: FlightEvidenceBundleV1.TrackSampleEvidence?
    public var originalFixReferenceSeconds: Double?
    public var sourceObservationSequence: UInt64?
    public var sourceAcquisitionIdentifier: UUID?
    public var captureBoundsJSON: String?
    public var sourceReceiptMonotonicSeconds: Double?
    public var deviceHeadingObservedAt: Date?
    public var productionPolicyJSON: String?
    public var barometerObservedAt: Date?
    public var barometerMeasurementUptimeSeconds: Double?
    public var barometerReceivedAt: Date?
    public var barometerReceiptUptimeSeconds: Double?
    public var state: String?
    public var phase: String?
    public var reason: String?
    public var resetReason: String?
    public var landingSupportSeconds: Double?
    public var stopSupportSeconds: Double?
    public var gpsSlopeMetersPerSecond: Double?
    public var gpsResidualMeters: Double?
    public var distanceFromStopAnchorMeters: Double?
    public var lowSpeedSupportSeconds: Double?
    public var highSpeedSupportSeconds: Double?
    public var policyJSON: String?
    public var events: [String]?

    public init(kind: Kind, flightIdentifier: UUID, wallClock: Date) {
        self.kind = kind
        self.flightIdentifier = flightIdentifier
        self.wallClock = wallClock
    }
}

public struct ArrivalShadowCodec: Sendable {
    public init() {}

    public func encode(_ row: ArrivalShadowRecord) throws -> Data {
        try validate(row)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.nonConformingFloatEncodingStrategy = .convertToString(positiveInfinity: "+Infinity", negativeInfinity: "-Infinity", nan: "NaN")
        encoder.outputFormatting = [.sortedKeys]
        var data = try encoder.encode(row)
        data.append(0x0a)
        return data
    }

    public func decodeLine(_ data: Data) throws -> ArrivalShadowRecord {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        decoder.nonConformingFloatDecodingStrategy = .convertFromString(positiveInfinity: "+Infinity", negativeInfinity: "-Infinity", nan: "NaN")
        let row = try decoder.decode(ArrivalShadowRecord.self, from: data)
        try validate(row)
        return row
    }

    private func validate(_ row: ArrivalShadowRecord) throws {
        guard (1...2).contains(row.schemaVersion) else { throw DiagnosticBundleCodecError.unsupportedSchemaVersion(row.schemaVersion) }
        guard row.wallClock.timeIntervalSinceReferenceDate.isFinite,
              row.monotonicSeconds.map({ $0.isFinite && $0 >= 0 && $0 < Double(Int64.max) }) ?? true,
              row.sourceReceiptMonotonicSeconds.map({ $0.isFinite && $0 >= 0 && $0 < Double(Int64.max) }) ?? true else {
            throw DiagnosticBundleCodecError.invalidMeasurement
        }
        if row.barometerMeasurementUptimeSeconds != nil || row.barometerReceivedAt != nil || row.barometerReceiptUptimeSeconds != nil {
            guard let measurement = row.barometerMeasurementUptimeSeconds, measurement.isFinite, measurement >= 0,
                  let receipt = row.barometerReceiptUptimeSeconds, receipt.isFinite, receipt >= measurement,
                  let receivedAt = row.barometerReceivedAt, receivedAt.timeIntervalSinceReferenceDate.isFinite,
                  let observedAt = row.barometerObservedAt, observedAt.timeIntervalSinceReferenceDate.isFinite else {
                throw DiagnosticBundleCodecError.invalidMeasurement
            }
        }
        if row.kind == .header, row.policyJSON == nil { throw DiagnosticBundleCodecError.invalidEventPayload(kind: "shadowHeader") }
        if row.kind == .observation, row.sample == nil || row.sequence == nil || row.segmentIdentifier == nil
            || (row.monotonicSeconds == nil && row.sourceReceiptMonotonicSeconds == nil) {
            throw DiagnosticBundleCodecError.invalidEventPayload(kind: "shadowObservation")
        }
        if row.kind == .decision, row.state == nil || row.reason == nil || row.monotonicSeconds == nil {
            throw DiagnosticBundleCodecError.invalidEventPayload(kind: "shadowDecision")
        }
        if row.kind == .interruption || row.kind == .stopped, row.reason == nil {
            throw DiagnosticBundleCodecError.invalidEventPayload(kind: "shadowBoundary")
        }
    }
}
