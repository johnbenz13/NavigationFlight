import Foundation

nonisolated struct FlightCompletionIntent: Equatable, Sendable {
    let operationID: UUID
    let flightID: UUID
    let recordingID: UUID
    let generation: UUID
    let action: FlightCompletionRecord.Action
    let candidateID: UUID?
    let confirmedAt: Date
    var endingOperationID: UUID? = nil
}
