import Foundation

/// Historical values from one durable completion revision; never reads live GPS.
nonisolated struct FlightCompletionSummary: Equatable, Sendable, Identifiable {
    enum Method: Equatable, Sendable {
        case detected, lateConfirmation, pilotConfirmed
    }

    let id: UUID
    let revision: UInt64
    let flightID: UUID
    let startedAt: Date
    let confirmedAt: Date
    let plannedDeparture: String?
    let plannedDestination: String?
    let plannedRoute: [WGS84Coordinate]
    let trackSegments: [RecordedTrackSegment]
    let takeoffEstimate: Date?
    let landingEstimate: Date?
    let airborneDuration: Duration?
    let distanceMeters: Double?
    let isPartial: Bool
    let method: Method

    var methodTitle: String {
        method == .pilotConfirmed ? "Landing and stop confirmed by pilot" : "Landing and sustained stop detected"
    }

    var methodDetail: String {
        switch method {
        case .detected: "Navigation completed before landing · Recording ended"
        case .lateConfirmation: "Navigation confirmed after landing · Recording ended"
        case .pilotConfirmed: "Detected touchdown time unavailable · Confirmation time retained"
        }
    }
}

nonisolated struct FlightCompletionSummaryProjector: Sendable {
    func project(_ snapshot: FlightRecordingReadSnapshot) -> FlightCompletionSummary? {
        let recording = snapshot.recording
        guard recording.closure?.outcome == .complete,
              recording.navigationState == .complete,
              let completion = snapshot.events.reversed().compactMap({ event -> FlightCompletionRecord? in
                  guard case .flightCompletion(let record) = event.payload, record.endsFlight else { return nil }
                  return record
              }).first,
              completion.recordingID == recording.id,
              completion.flightID == recording.flightID else { return nil }
        let plan = recording.flightPlanSnapshot.sourceData.flatMap { try? FPLNavDecoder().decode($0) }
        let evidence = FlightRecordingSummaryProjector().project(snapshot: snapshot)
        let segments = snapshot.trackSegments.filter { $0.samples.count > 1 }
        let partial = recording.gpsCoverage != .available || segments.count > 1
            || (evidence.gpsCoverageFraction.map { $0 < 1 } ?? false)
        // Existing events retain takeoff detection confirmation, not a physical
        // takeoff estimate. Neither recording start nor confirmation is touchdown/takeoff.
        let takeoff: Date? = nil
        let landing = completion.action == .detectedEnd ? completion.candidate?.landingEstimate : nil
        let airborne = takeoff.flatMap { start in
            landing.flatMap { end in end > start ? Duration.seconds(end.timeIntervalSince(start)) : nil }
        }
        return .init(id: recording.id, revision: recording.nextEventSequence,
            flightID: recording.flightID, startedAt: recording.startedAt, confirmedAt: completion.confirmedAt,
            plannedDeparture: plan?.waypoints.first?.name, plannedDestination: plan?.waypoints.last?.name,
            plannedRoute: plan?.waypoints.map(\.position) ?? [],
            trackSegments: segments, takeoffEstimate: takeoff, landingEstimate: landing,
            airborneDuration: airborne, distanceMeters: evidence.distanceMeters, isPartial: partial,
            method: completion.action == .manualEnd ? .pilotConfirmed
                : (completion.confirmsNavigation ? .lateConfirmation : .detected))
    }
}
