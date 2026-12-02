import Foundation

nonisolated struct FlightCompletionTransaction: Sendable {
    let record: FlightCompletionRecord
    let event: RecordedFlightEvent

    init(record: FlightCompletionRecord, startedAt: Date) {
        self.record = record
        event = record.event(startedAt: startedAt)
    }

    func isCommitted(in snapshot: FlightRecordingReadSnapshot) throws -> Bool {
        guard let persisted = snapshot.events.first(where: { $0.id == record.operationID }) else { return false }
        guard try FlightRecordingCoding.encoder.encode(RecordedFlightEventDTO(event: persisted))
            == FlightRecordingCoding.encoder.encode(RecordedFlightEventDTO(event: event)) else {
            throw FlightRecordingStoreError.invalidEventSequence(id: record.recordingID)
        }
        return true
    }
}
