import Foundation
import MapLibre
import UIKit
import FlightEvidenceCore
import Testing
@testable import NavigationFlight

@Suite("Completed Flight summary")
struct FlightCompletionSummaryTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("Navigation completion and advisory stopped never admit a summary")
    func requiresDurableCompletion() async throws {
        let (engine, store) = try await fixture()
        try await engine.completeNavigationForTesting(at: start.addingTimeInterval(10))
        await engine.installPhaseForTesting(.init(phase: .stopped, gps: .receiving))
        let recording = try #require(await engine.snapshot().recording)
        #expect(FlightCompletionSummaryProjector().project(try await store.readSnapshot(id: recording.id)) == nil)
    }

    @Test("Normal, late, manual, gap, missing endpoint and delayed confirmation retain their distinct facts",
          arguments: ["normal", "late", "manual", "partial", "missing", "delayed"])
    func completedEvidence(mode: String) async throws {
        let (engine, store) = try await fixture()
        let recording = try #require(await engine.snapshot().recording)
        let ended = try await CompletedFlightSummaryFixture.prepare(mode: mode, engine: engine, store: store,
                                                                   recording: recording, receivedAt: .seconds(10))
        let read = try await store.readSnapshot(id: recording.id)
        let summary = try #require(FlightCompletionSummaryProjector().project(read))
        #expect(summary.flightID == ended.flight.id)
        #expect(summary.revision == read.recording.nextEventSequence)
        #expect(summary.method == (mode == "manual" ? .pilotConfirmed : (mode == "normal" ? .detected : .lateConfirmation)))
        #expect(summary.takeoffEstimate == nil)
        #expect(summary.airborneDuration == nil)
        #expect(summary.landingEstimate == (["manual", "missing"].contains(mode) ? nil : start.addingTimeInterval(1620)))
        #expect(summary.confirmedAt == start.addingTimeInterval(mode == "normal" ? 1800 : (mode == "delayed" ? 2400 : 1830)))
        #expect(summary.plannedDeparture == nil)
        #expect(summary.plannedDestination == nil)
        if mode == "manual" {
            #expect(summary.distanceMeters == nil)
            #expect(summary.trackSegments.isEmpty)
        } else {
            #expect(try #require(summary.distanceMeters) > 10_000)
        }
        if mode == "partial" {
            #expect(summary.isPartial)
            #expect(summary.trackSegments.count == 2)
            let full = FlightRecordingSummaryProjector().project(trackSegments: [
                .init(id: UUID(), samples: read.trackSegments.flatMap(\.samples))
            ], startedAt: start, endedAt: summary.confirmedAt, knownGapIntervals: [])
            #expect(try #require(summary.distanceMeters) < #require(full.distanceMeters))
        }
        // Read-only summary and Debrief preserve every retained fact and identity.
        let library = FlightRecordingLibrary(store: store)
        #expect(try await library.completionSummary(id: recording.id) == summary)
        _ = try await library.debriefEvidence(id: recording.id, sourceState: .closed)
        #expect(try await store.readSnapshot(id: recording.id) == read)
    }

    @Test("Incomplete closure is never a successfully completed summary")
    func incompleteExcluded() async throws {
        let (_, store) = try await fixture()
        let package = try #require(await store.packages().first)
        guard case .available(let snapshot) = package else { Issue.record("Missing package"); return }
        try await store.close(id: snapshot.recording.id, closure: .init(outcome: .incomplete,
            cause: .recoveryExpired, closedAt: start.addingTimeInterval(100), elapsed: .seconds(100),
            landingEvidenceAvailable: false))
        #expect(FlightCompletionSummaryProjector().project(try await store.readSnapshot(id: snapshot.recording.id)) == nil)
    }

    @MainActor
    @Test("Completed recording handle is absent before closure, after disarm and for a replacement Flight")
    func completedHandleIdentity() async throws {
        let store = InMemoryFlightRecordingStore()
        let planID = UUID(), legID = UUID()
        let plan = RecordedFlightPlanSnapshot(id: planID, title: "Synthetic summary", legIDs: [legID])
        let first = Flight(flightPlanID: planID, legIDs: [legID], activeLegIndex: 0, executionMode: .noWind)
        let coordinator = FlightRecordingCoordinator(store: store, wallClockNow: { start.addingTimeInterval(30) })
        #expect(coordinator.completedRecording == nil)
        await coordinator.arm(flight: first, flightPlanSnapshot: plan)
        _ = try await coordinator.startLeg(flight: first, flightPlanSnapshot: plan, at: start,
            recordingID: UUID(), eventIDs: [UUID(), UUID()])
        #expect(coordinator.completedRecording == nil)
        await coordinator.completeFlight(try #require(coordinator.completionIntent(.manualEnd)))
        let completed = try #require(coordinator.completedRecording)
        #expect(completed.flightID == first.id)
        #expect(completed.closure?.outcome == .complete)
        await coordinator.disarm()
        #expect(coordinator.completedRecording == nil)
        let replacement = Flight(flightPlanID: planID, legIDs: [legID], activeLegIndex: 0, executionMode: .noWind)
        await coordinator.arm(flight: replacement, flightPlanSnapshot: plan)
        #expect(coordinator.completedRecording == nil)
        await coordinator.disarm()
    }

    @MainActor
    @Test("Full endpoint annotation bounds fit at every camera edge", arguments: [351.0, 366, 378, 416, 471, 690, 786])
    func endpointBounds(width: Double) throws {
        let titles = ["Herzliya · Planned departure", "Hadera CTR · Planned destination"]
        let height = width / 1.83
        let viewport = CGRect(x: 0, y: 0, width: width, height: height)
        let padding = FlightCompletionOverview.Coordinator.endpointPadding(titles: titles, width: width)
        var eastWestFrames: [CGRect] = []
        for (index, title) in titles.enumerated() {
            let view = FlightCompletionOverview.Coordinator.endpointView(title: title, width: width)
            let label = try #require(view.subviews.compactMap { $0 as? UILabel }.first)
            let required = label.sizeThatFits(.init(width: label.bounds.width - 16, height: .greatestFiniteMagnitude))
            #expect(label.bounds.height >= required.height + 12)
            for x in [padding.left, width - padding.right] {
                for y in [padding.top, height - padding.bottom] {
                    let frame = CGRect(x: x - view.bounds.width / 2 + view.centerOffset.dx,
                        y: y - view.bounds.height / 2 + view.centerOffset.dy,
                        width: view.bounds.width, height: view.bounds.height)
                    #expect(viewport.contains(frame))
                    if y == padding.top && x == (index == 0 ? padding.left : width - padding.right) {
                        eastWestFrames.append(frame)
                    }
                }
            }
        }
        try #require(eastWestFrames.count == 2)
        #expect(!eastWestFrames[0].intersects(eastWestFrames[1]))
    }

    private func fixture() async throws -> (FlightRecordingEngine, InMemoryFlightRecordingStore) {
        let store = InMemoryFlightRecordingStore()
        let planID = UUID(), legID = UUID()
        let flight = await MainActor.run {
            Flight(flightPlanID: planID, legIDs: [legID], activeLegIndex: 0, executionMode: .noWind)
        }
        let engine = FlightRecordingEngine(store: store, flight: flight,
            flightPlanSnapshot: .init(id: planID, title: "Synthetic summary", legIDs: [legID]))
        await engine.arm()
        _ = try await engine.promoteForStartLeg(at: start, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        return (engine, store)
    }
}
