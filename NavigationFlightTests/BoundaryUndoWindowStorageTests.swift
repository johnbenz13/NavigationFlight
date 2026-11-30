import Foundation
import Testing
@testable import NavigationFlight

struct BoundaryUndoWindowStorageTests {
    @Test("Boundary compensation preserves fractional acknowledgement and admission times",
          arguments: [UndoDuration.fiveSeconds, .tenSeconds, .twentySeconds], [false, true])
    func fractionalTiming(duration: UndoDuration, nearExpiry: Bool) throws {
        let window = ReachUndoWindow(availableAt: Date(timeIntervalSince1970: 100.85), duration: duration)
        let occurredAt = nearExpiry ? window.expiresAt.addingTimeInterval(-0.001) : window.availableAt.addingTimeInterval(0.001)
        let original = RecordedFlightEvent(id: UUID(), sequence: 1, occurredAt: occurredAt, elapsed: .seconds(30),
            origin: .pilot, payload: .reachUndone(originalEventID: UUID()), reachUndoWindow: window)
        let encoded = try FlightRecordingCoding.encoder.encode(RecordedFlightEventDTO(event: original))
        let restored = try FlightRecordingCoding.decoder.decode(RecordedFlightEventDTO.self, from: encoded).domain()
        #expect(restored == original)
        #expect(try FlightRecordingCoding.encoder.encode(RecordedFlightEventDTO(event: restored)) == encoded)
        #expect(restored.reachUndoWindow?.contains(restored.occurredAt) == true)
    }
}
