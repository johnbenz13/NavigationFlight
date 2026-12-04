import Foundation

nonisolated struct FlightCompletionTransaction: Sendable {
    let record: FlightCompletionRecord
    let event: RecordedFlightEvent

    init(record: FlightCompletionRecord, startedAt: Date) {
        self.record = record
        event = record.event(startedAt: startedAt)
    }

    func validate(in snapshot: FlightRecordingReadSnapshot) throws {
        _ = try record.applying(to: snapshot.recording)
        guard record.action == .continueFlight else { return }
        guard let ending = snapshot.events.last,
              ending.id == record.correctedEndingID,
              case .flightCompletion(let prior) = ending.payload, prior.endsFlight,
              prior.confirmedAt == snapshot.recording.closure?.closedAt,
              !snapshot.events.contains(where: { event in
                  if case .flightCompletion(let previous) = event.payload {
                      return previous.captureSegmentID == record.captureSegmentID
                  }
                  return false
              }),
              !snapshot.trackSegments.contains(where: { $0.id == record.captureSegmentID }) else {
            throw FlightRecordingStoreError.invalidEventSequence(id: record.recordingID)
        }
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
