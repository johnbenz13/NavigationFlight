import Foundation

/// One immutable logical completion operation. Route reports are deliberately absent.
nonisolated struct FlightCompletionRecord: Codable, Equatable, Sendable {
    enum Action: String, Codable, Sendable {
        case candidateAvailable, keepRecording, manualEnd, detectedEnd
    }

    struct Candidate: Codable, Equatable, Sendable {
        let id: UUID
        private let landingEstimateReferenceSeconds: Double?
        private let landingConfirmedReferenceSeconds: Double
        private let stopEstimateReferenceSeconds: Double?
        private let stopConfirmedReferenceSeconds: Double
        let policyVersion: String

        var landingEstimate: Date? { landingEstimateReferenceSeconds.map(Date.init(timeIntervalSinceReferenceDate:)) }
        var landingConfirmedAt: Date { Date(timeIntervalSinceReferenceDate: landingConfirmedReferenceSeconds) }
        var stopEstimate: Date? { stopEstimateReferenceSeconds.map(Date.init(timeIntervalSinceReferenceDate:)) }
        var stopConfirmedAt: Date { Date(timeIntervalSinceReferenceDate: stopConfirmedReferenceSeconds) }

        init(id: UUID, landingEstimate: Date?, landingConfirmedAt: Date,
             stopEstimate: Date?, stopConfirmedAt: Date, policyVersion: String) {
            self.id = id
            landingEstimateReferenceSeconds = landingEstimate?.timeIntervalSinceReferenceDate
            landingConfirmedReferenceSeconds = landingConfirmedAt.timeIntervalSinceReferenceDate
            stopEstimateReferenceSeconds = stopEstimate?.timeIntervalSinceReferenceDate
            stopConfirmedReferenceSeconds = stopConfirmedAt.timeIntervalSinceReferenceDate
            self.policyVersion = policyVersion
        }
    }

    let operationID: UUID
    let recordingID: UUID
    let flightID: UUID
    let generation: UUID
    let expectedSequence: UInt64
    let action: Action
    private let confirmationReferenceSeconds: Double
    var confirmedAt: Date { Date(timeIntervalSinceReferenceDate: confirmationReferenceSeconds) }
    let confirmsNavigation: Bool
    let candidate: Candidate?

    init(operationID: UUID, recordingID: UUID, flightID: UUID, generation: UUID,
         expectedSequence: UInt64, action: Action, confirmedAt: Date,
         confirmsNavigation: Bool, candidate: Candidate?) {
        self.operationID = operationID
        self.recordingID = recordingID
        self.flightID = flightID
        self.generation = generation
        self.expectedSequence = expectedSequence
        self.action = action
        // The legacy package encoder rounds Date to whole-second ISO8601.
        // New completion facts keep numerical reference seconds without changing it.
        confirmationReferenceSeconds = confirmedAt.timeIntervalSinceReferenceDate
        self.confirmsNavigation = confirmsNavigation
        self.candidate = candidate
    }

    var endsFlight: Bool { action == .manualEnd || action == .detectedEnd }

    func event(startedAt: Date) -> RecordedFlightEvent {
        .init(id: operationID, sequence: expectedSequence, occurredAt: confirmedAt,
              elapsed: .seconds(confirmedAt.timeIntervalSince(startedAt)),
              origin: action == .candidateAvailable ? .system : (action == .detectedEnd && !confirmsNavigation ? .automatic : .pilot),
              payload: .flightCompletion(self))
    }

    func applying(to recording: FlightRecording, elapsed: Duration? = nil) throws -> FlightRecording {
        guard recording.id == recordingID, recording.flightID == flightID,
              recording.closure == nil, recording.nextEventSequence == expectedSequence,
              confirmedAt >= recording.startedAt,
              confirmedAt.timeIntervalSinceReferenceDate.isFinite,
              endsFlight || !confirmsNavigation,
              action == .manualEnd ? candidate == nil : candidate != nil else {
            throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
        }
        if let candidate {
            guard !candidate.policyVersion.isEmpty,
                  candidate.landingConfirmedAt >= recording.startedAt,
                  candidate.stopConfirmedAt >= candidate.landingConfirmedAt,
                  confirmedAt >= candidate.stopConfirmedAt,
                  candidate.landingEstimate.map({ $0 >= recording.startedAt && $0 <= candidate.landingConfirmedAt }) ?? true,
                  candidate.stopEstimate.map({ $0 >= candidate.landingConfirmedAt && $0 <= candidate.stopConfirmedAt }) ?? true else {
                throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
            }
        }
        var result = recording.restoring(
            navigationState: confirmsNavigation ? .complete : recording.navigationState,
            nextEventSequence: expectedSequence + 1
        )
        if recording.sourceSchemaVersion < 3 { result.cockpitContextStartSequence = expectedSequence }
        result.sourceSchemaVersion = 7
        if endsFlight {
            guard result.navigationState == .complete else {
                throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
            }
            result = result.restoring(closure: .init(
                outcome: .complete, cause: action == .manualEnd ? .manual : .automatic,
                closedAt: confirmedAt, elapsed: elapsed ?? .seconds(confirmedAt.timeIntervalSince(recording.startedAt)),
                landingEvidenceAvailable: action == .detectedEnd
            ))
        }
        return result
    }
}
