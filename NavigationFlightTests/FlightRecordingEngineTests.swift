import Foundation
import Testing
@testable import NavigationFlight

@Suite("Flight recording engine")
struct FlightRecordingEngineTests {
    @Test("Start Leg promotes the ordered two-minute rolling track buffer")
    func rollingBufferPromotion() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let old = trackSample(at: fixture.startedAt.addingTimeInterval(-121), latitude: 32)
        let retained = trackSample(at: fixture.startedAt.addingTimeInterval(-120), latitude: 32.1, accuracy: 4_000)
        let stationary = trackSample(at: fixture.startedAt, latitude: 32.1, speed: 0)

        await engine.arm()
        await engine.ingest(.sample(old, receivedAt: old.observedAt))
        await engine.ingest(.sample(retained, receivedAt: retained.observedAt))
        await engine.ingest(.sample(stationary, receivedAt: stationary.observedAt))
        let started = try await engine.promoteForStartLeg(
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        let snapshot = try await store.readSnapshot(id: started.recording.id)
        #expect(snapshot.trackSegments.flatMap(\.samples).map(\.observedAt) == [retained.observedAt, stationary.observedAt])
    }

    @Test("Only exact duplicate track deliveries are rejected")
    func exactDuplicateOnly() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let sample = trackSample(at: fixture.startedAt, latitude: 32)
        let repeatedPositionLater = trackSample(at: fixture.startedAt.addingTimeInterval(1), latitude: 32)

        await engine.arm()
        await engine.ingest(.sample(sample, receivedAt: sample.observedAt))
        await engine.ingest(.sample(sample, receivedAt: sample.observedAt))
        await engine.ingest(.sample(repeatedPositionLater, receivedAt: repeatedPositionLater.observedAt))
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])

        let snapshot = try await store.readSnapshot(id: started.recording.id)
        #expect(snapshot.trackSegments.flatMap(\.samples).map(\.observedAt) == [sample.observedAt, repeatedPositionLater.observedAt])
    }

    @Test("Low storage preserves committed track, stops new track evidence, and keeps operational events")
    func lowStorageStopsTrackButKeepsOperationalEvents() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let committed = trackSample(at: fixture.startedAt, latitude: 32)
        let afterLowStorage = trackSample(at: fixture.startedAt.addingTimeInterval(10), latitude: 33)

        await engine.arm()
        await engine.ingest(.sample(committed, receivedAt: committed.observedAt))
        let started = try await engine.promoteForStartLeg(
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        _ = try await engine.commit(.recordStorageDegradation(
            reason: .lowStorage,
            at: fixture.startedAt.addingTimeInterval(5),
            elapsed: .seconds(5),
            eventID: UUID()
        ))

        await engine.ingest(.signalLost)
        await engine.ingest(.sample(afterLowStorage, receivedAt: afterLowStorage.observedAt))
        await engine.ingest(.sample(
            trackSample(at: fixture.startedAt.addingTimeInterval(12), latitude: 34),
            receivedAt: fixture.startedAt.addingTimeInterval(12)
        ))
        _ = try await engine.commit(.requestPositionCheck(
            at: fixture.startedAt.addingTimeInterval(11),
            elapsed: .seconds(11),
            eventID: UUID()
        ))

        let snapshot = try await store.readSnapshot(id: started.recording.id)
        #expect(snapshot.trackSegments.flatMap(\.samples).map(\.coordinate.latitudeDegrees) == [32])
        #expect(snapshot.events.contains { event in
            event.payload == .storageDegraded(reason: .lowStorage)
        })
        #expect(snapshot.events.contains { event in
            event.payload == .positionCheckRequested
        })
        #expect(snapshot.events.count { event in
            event.payload == .locationAvailabilityChanged(.resumed)
        } == 1)
    }

    @Test("Fresh supplemental evidence is associated with the next track sample")
    func freshSupplementalEvidenceIsAssociated() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let locationTime = fixture.startedAt.addingTimeInterval(2)
        let location = trackSample(at: locationTime, latitude: 32, altitude: 100)

        await engine.arm()
        await engine.ingestSupplemental(.relativeBarometricAltitude(meters: 5, observedAt: fixture.startedAt))
        await engine.ingestSupplemental(.deviceHeading(degrees: 271, accuracyDegrees: 3, observedAt: fixture.startedAt))
        await engine.ingest(.sample(location, receivedAt: locationTime))
        let started = try await engine.promoteForStartLeg(
            at: locationTime,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        let snapshot = try await store.readSnapshot(id: started.recording.id)
        let sample = try #require(snapshot.trackSegments.flatMap(\.samples).last)
        #expect(sample.barometricAltitudeMeters == 100)
        #expect(sample.deviceHeadingDegrees == 271)
        #expect(sample.deviceHeadingAccuracyDegrees == 3)
    }

    @Test("Stale or invalid supplemental evidence is omitted without dropping GPS track")
    func staleOrInvalidSupplementalEvidenceIsOmitted() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let locationTime = fixture.startedAt.addingTimeInterval(6)
        let location = trackSample(at: locationTime, latitude: 32, altitude: 100)

        await engine.arm()
        await engine.ingestSupplemental(.relativeBarometricAltitude(meters: .nan, observedAt: fixture.startedAt))
        await engine.ingestSupplemental(.deviceHeading(degrees: 361, accuracyDegrees: 3, observedAt: fixture.startedAt))
        await engine.ingest(.sample(location, receivedAt: locationTime))
        let started = try await engine.promoteForStartLeg(
            at: locationTime,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        let snapshot = try await store.readSnapshot(id: started.recording.id)
        let sample = try #require(snapshot.trackSegments.flatMap(\.samples).last)
        #expect(sample.altitudeMeters == 100)
        #expect(sample.barometricAltitudeMeters == nil)
        #expect(sample.deviceHeadingDegrees == nil)
    }

    @Test("A known GPS gap closes the segment and fresh delivery reopens another")
    func gapCreatesDistinctSegments() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let first = trackSample(at: fixture.startedAt, latitude: 32)
        let resumed = trackSample(at: fixture.startedAt.addingTimeInterval(10), latitude: 33)

        await engine.arm()
        await engine.ingest(.sample(first, receivedAt: first.observedAt))
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        await engine.ingest(.signalLost)
        await engine.ingest(.sample(resumed, receivedAt: resumed.observedAt))

        let snapshot = try await store.readSnapshot(id: started.recording.id)
        #expect(snapshot.trackSegments.count == 2)
        #expect(snapshot.trackSegments.map { $0.samples.map(\.coordinate.latitudeDegrees) } == [[32], [33]])
    }

    @Test("A GPS gap and fresh-sample resumption are journaled once without bridging segments")
    func gapAndResumptionAreJournaledOnce() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let first = trackSample(at: fixture.startedAt, latitude: 32)
        let resumed = trackSample(at: fixture.startedAt.addingTimeInterval(10), latitude: 33)

        await engine.arm()
        await engine.ingest(.sample(first, receivedAt: first.observedAt))
        let started = try await engine.promoteForStartLeg(
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        await engine.ingest(.signalLost)
        await engine.ingest(.signalLost)
        await engine.ingest(.sample(resumed, receivedAt: resumed.observedAt))

        let snapshot = try await store.readSnapshot(id: started.recording.id)
        #expect(snapshot.events.suffix(2).map(\.payload) == [
            .locationAvailabilityChanged(.signalLost),
            .locationAvailabilityChanged(.resumed)
        ])
        #expect(snapshot.trackSegments.map { $0.samples.map(\.coordinate.latitudeDegrees) } == [[32], [33]])
    }

    private func trackSample(
        at date: Date,
        latitude: Double,
        accuracy: Double = 20,
        speed: Double? = 10,
        altitude: Double? = nil
    ) -> AircraftLocationSample {
        AircraftLocationSample(
            coordinate: WGS84Coordinate(latitudeDegrees: latitude, longitudeDegrees: 34.8),
            observedAt: date,
            horizontalAccuracyMeters: accuracy,
            altitudeMeters: altitude,
            verticalAccuracyMeters: altitude == nil ? nil : 5,
            trueCourseDegrees: nil,
            courseAccuracyDegrees: nil,
            groundSpeedMetersPerSecond: speed,
            speedAccuracyMetersPerSecond: nil
        )
    }

    @Test("Cancelled ETA drafts remain outside the recording journal")
    func cancelledETADraftAppendsNothing() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        let eventCount = started.recording.nextEventSequence
        let target = NavigationTimingTargetKey(
            legID: fixture.snapshot.legIDs[0],
            kind: .destination,
            targetID: UUID()
        )

        await MainActor.run {
            var draft = started.flight
            draft.initializePilotETA(targetKey: target, plannedElapsedSeconds: 300)
            draft.adjustPilotETA(targetKey: target, by: 15)
            draft.cancelPilotETAEditing(targetKey: target)
        }

        let snapshot = await engine.snapshot()
        let persisted = try await store.readSnapshot(id: started.recording.id)
        #expect(snapshot.recording?.nextEventSequence == eventCount)
        #expect(UInt64(persisted.events.count) == eventCount)
    }

    @Test("Start Leg is not published until the durable package is synchronized")
    func publicationWaitsForDurability() async throws {
        let fixture = makeFixture()
        let store = ControlledFlightRecordingStore()
        let engine = FlightRecordingEngine(
            store: store,
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot
        )
        let task = Task {
            try await engine.promoteForStartLeg(
                at: fixture.startedAt,
                recordingID: UUID(),
                eventIDs: [UUID(), UUID()]
            )
        }

        await store.waitForCreateStart()
        let pending = await engine.snapshot()
        #expect(pending.flight.legState == .ready)
        #expect(pending.recording == nil)

        await store.releaseCreate()
        _ = try await task.value
        let committed = await engine.snapshot()
        #expect(committed.flight.legState == .active)
        #expect(committed.recording?.navigationState == .active)
        #expect(committed.recording?.gpsCoverage == .unavailable)
    }

    @Test("Persistence failure leaves the published Flight and recording unchanged")
    func persistenceFailurePreservesPublishedState() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore(failure: .create)
        let engine = FlightRecordingEngine(
            store: store,
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot
        )

        await #expect(throws: FlightRecordingStoreError.operationFailed(id: nil)) {
            try await engine.promoteForStartLeg(
                at: fixture.startedAt,
                recordingID: UUID(),
                eventIDs: [UUID(), UUID()]
            )
        }
        let snapshot = await engine.snapshot()
        #expect(snapshot.flight == fixture.flight)
        #expect(snapshot.recording == nil)
    }

    @Test("Navigation Complete is synchronized before the completed recording state is published")
    func navigationCompletionIsDurable() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(
            store: store,
            flight: fixture.flight,
            flightPlanSnapshot: fixture.snapshot
        )
        let started = try await engine.promoteForStartLeg(
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        let completedFlight = try await MainActor.run {
            var flight = started.flight
            try flight.reachCurrentWaypoint(at: fixture.startedAt.addingTimeInterval(60))
            return flight
        }

        let completed = try await engine.completeNavigation(
            flight: completedFlight,
            at: fixture.startedAt.addingTimeInterval(61),
            elapsed: .seconds(61),
            eventID: UUID()
        )

        #expect(completed.flight.legState == .completed)
        #expect(completed.recording?.navigationState == .complete)
        let recordingID = try #require(completed.recording?.id)
        let persisted = try await store.readSnapshot(id: recordingID)
        #expect(persisted.events.last?.payload == .navigationCompleted)
    }

    @Test("Destination identification is durably committed with the active leg ID")
    func destinationIdentificationIsDurable() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        let transition = try await engine.commit(.identifyDestination(
            at: fixture.startedAt.addingTimeInterval(30),
            elapsed: .seconds(30),
            eventID: UUID()
        ))

        let identifiedAt = await MainActor.run { transition.flight.legTimings.last?.destinationIdentifiedAt }
        #expect(identifiedAt == fixture.startedAt.addingTimeInterval(30))
        let persisted = try await store.readSnapshot(id: started.recording.id)
        #expect(persisted.events.last?.payload == .destinationIdentified(legID: fixture.snapshot.legIDs[0]))
        #expect(persisted.events.last?.origin == .pilot)
    }

    @Test("Identification-point reach records the canonical target and rejected duplicate writes nothing")
    func identificationPointReachIsDurableAndDuplicateIsNoOp() async throws {
        let fixture = makeFixture()
        let point = IdentificationPointKey(legID: fixture.snapshot.legIDs[0], identificationPointID: UUID())
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        let reachedAt = fixture.startedAt.addingTimeInterval(40)

        _ = try await engine.commit(.reachIdentificationPoint(
            key: point,
            orderedActiveLegPointKeys: [point],
            at: reachedAt,
            elapsed: .seconds(40),
            eventID: UUID(),
            nextETATarget: nil,
            nextETAPlannedElapsedSeconds: nil
        ))
        await #expect(throws: Flight.TransitionError.self) {
            try await engine.commit(.reachIdentificationPoint(
                key: point,
                orderedActiveLegPointKeys: [point],
                at: reachedAt,
                elapsed: .seconds(40),
                eventID: UUID(),
                nextETATarget: nil,
                nextETAPlannedElapsedSeconds: nil
            ))
        }

        let persisted = try await store.readSnapshot(id: started.recording.id)
        #expect(persisted.events.count == 3)
        #expect(persisted.events.last?.payload == .identificationPointReached(key: point))
    }

    @Test("Intermediate waypoint reach orders pilot reach before automatic successor start")
    func waypointReachOrdersAutomaticTransition() async throws {
        let fixture = makeFixture(legCount: 2)
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])

        let transition = try await engine.commit(.reachCurrentWaypoint(
            orderedActiveLegPointKeys: [],
            at: fixture.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            eventIDs: [UUID(), UUID()]
        ))

        #expect(transition.flight.activeLegIndex == 1)
        #expect(transition.flight.legState == .active)
        let events = try await store.readSnapshot(id: started.recording.id).events
        #expect(Array(events.suffix(2).map(\.payload)) == [
            .waypointReached(legID: fixture.snapshot.legIDs[0]),
            .automaticNextLegTransition(fromLegID: fixture.snapshot.legIDs[0], toLegID: fixture.snapshot.legIDs[1])
        ])
        #expect(Array(events.suffix(2).map(\.origin)) == [.pilot, .automatic])
    }

    @Test("Final waypoint reach is durable but waits for explicit Navigation Complete")
    func finalWaypointWaitsForExplicitCompletion() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])

        let transition = try await engine.commit(.reachCurrentWaypoint(
            orderedActiveLegPointKeys: [],
            at: fixture.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            eventIDs: [UUID(), UUID()]
        ))

        #expect(transition.flight.legState == .completed)
        #expect(transition.recording.navigationState == .reachedFinalWaypoint)
        #expect(transition.recording.closure == nil)
        let events = try await store.readSnapshot(id: started.recording.id).events
        #expect(Array(events.suffix(2).map(\.payload)) == [
            .waypointReached(legID: fixture.snapshot.legIDs[0]),
            .finalWaypointReached(legID: fixture.snapshot.legIDs[0])
        ])
    }

    @Test("Reach persistence failure preserves the published active Flight")
    func reachPersistenceFailurePreservesPublishedFlight() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore(failure: .append)
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )

        await #expect(throws: FlightRecordingStoreError.self) {
            try await engine.commit(.reachCurrentWaypoint(
                orderedActiveLegPointKeys: [],
                at: fixture.startedAt.addingTimeInterval(60),
                elapsed: .seconds(60),
                eventIDs: [UUID(), UUID()]
            ))
        }

        let snapshot = await engine.snapshot()
        #expect(snapshot.flight == started.flight)
        #expect(snapshot.recording == started.recording)
        let persisted = try await store.readSnapshot(id: started.recording.id)
        #expect(persisted.events.count == 2)
    }

    @Test("Automatic leg recovery is distinguished from pilot actions")
    func automaticLegRecoveryHasRecoveryOrigin() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])

        _ = try await engine.commit(.automaticLegRecovery(
            legID: fixture.snapshot.legIDs[0],
            at: fixture.startedAt.addingTimeInterval(10),
            elapsed: .seconds(10),
            eventID: UUID()
        ))

        let event = try #require(try await store.readSnapshot(id: started.recording.id).events.last)
        #expect(event.origin == .recovery)
        #expect(event.payload == .automaticLegRecovery(legID: fixture.snapshot.legIDs[0]))
    }

    @Test("Committed ETA revision records its canonical target and before/after values")
    func etaRevisionRecordsBeforeAndAfterValues() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        let target = NavigationTimingTargetKey(
            legID: fixture.snapshot.legIDs[0],
            kind: .destination,
            targetID: UUID()
        )

        let transition = try await engine.commit(.reviseETA(
            target: target,
            plannedElapsedSeconds: 600,
            committedSeconds: 720,
            at: fixture.startedAt.addingTimeInterval(30),
            elapsed: .seconds(30),
            eventID: UUID()
        ))

        #expect(transition.flight.committedPilotETA(targetKey: target) == 720)
        let event = try #require(try await store.readSnapshot(id: started.recording.id).events.last)
        #expect(event.payload == .etaRevised(target: target, priorSeconds: nil, committedSeconds: 720))

        await #expect(throws: Flight.TransitionError.self) {
            try await engine.commit(.reviseETA(
                target: target,
                plannedElapsedSeconds: 600,
                committedSeconds: 720,
                at: fixture.startedAt.addingTimeInterval(31),
                elapsed: .seconds(31),
                eventID: UUID()
            ))
        }
        #expect(try await store.readSnapshot(id: started.recording.id).events.count == 3)
    }

    @Test("Committed heading revision records its leg and before/after values")
    func headingRevisionRecordsBeforeAndAfterValues() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])

        _ = try await engine.commit(.reviseHeading(
            legID: fixture.snapshot.legIDs[0],
            baselineDegrees: 74,
            committedDegrees: 82,
            at: fixture.startedAt.addingTimeInterval(30),
            elapsed: .seconds(30),
            eventID: UUID()
        ))

        let event = try #require(try await store.readSnapshot(id: started.recording.id).events.last)
        #expect(event.payload == .headingRevised(legID: fixture.snapshot.legIDs[0], priorDegrees: 74, committedDegrees: 82))
    }

    @MainActor
    @Test("IP Undo uses the captured offer, preserves recording history and restores continuous timing",
          arguments: UndoDuration.allCases)
    func identificationPointUndoHistory(duration: UndoDuration) async throws {
        let fixture = makeFixture()
        let point = IdentificationPointKey(legID: fixture.snapshot.legIDs[0], identificationPointID: UUID())
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        let reachID = UUID()
        let reached = try await engine.commit(.reachIdentificationPoint(key: point, orderedActiveLegPointKeys: [point],
            at: fixture.startedAt.addingTimeInterval(40), elapsed: .seconds(40), eventID: reachID,
            nextETATarget: nil, nextETAPlannedElapsedSeconds: nil))
        let window = ReachUndoWindow(availableAt: fixture.startedAt.addingTimeInterval(100), duration: duration)
        let journalBefore = try await store.readSnapshot(id: started.recording.id)
        await #expect(throws: Flight.TransitionError.self) {
            try await engine.commit(.undoReach(originalEventID: reachID, restoredFlight: started.flight,
                at: window.expiresAt, elapsed: .seconds(100 + duration.rawValue), eventID: UUID(), window: window))
        }
        #expect(try await store.readSnapshot(id: started.recording.id).events == journalBefore.events)
        #expect(await engine.snapshot().flight == reached.flight)
        guard duration != .none else { return }
        let undoID = UUID()
        let restored = try await engine.commit(.undoReach(originalEventID: reachID, restoredFlight: started.flight,
            at: window.expiresAt.addingTimeInterval(-0.001), elapsed: .milliseconds((100 + duration.rawValue) * 1000 - 1),
            eventID: undoID, window: window))
        #expect(restored.flight == started.flight)
        #expect(restored.recording.navigationState == .active)
        let events = try await store.readSnapshot(id: started.recording.id).events
        #expect(events.dropLast() == journalBefore.events[...])
        #expect(events.last?.id == undoID)
        #expect(events.last?.payload == .reachUndone(originalEventID: reachID))
        let retried = try await engine.commit(.reachIdentificationPoint(key: point, orderedActiveLegPointKeys: [point],
            at: fixture.startedAt.addingTimeInterval(130), elapsed: .seconds(130), eventID: UUID(),
            nextETATarget: nil, nextETAPlannedElapsedSeconds: nil))
        #expect(retried.flight.identificationPointState(for: point) == .reached(fixture.startedAt.addingTimeInterval(130)))
        #expect(retried.flight.legStartedAt == started.flight.legStartedAt)
    }

    @Test("Undo appends a linked event and preserves the original reach event")
    func undoLinksWithoutRewritingOriginal() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        let reachID = UUID()
        _ = try await engine.commit(.reachCurrentWaypoint(
            orderedActiveLegPointKeys: [],
            at: fixture.startedAt.addingTimeInterval(30),
            elapsed: .seconds(30),
            eventIDs: [reachID, UUID()]
        ))
        let undoID = UUID()

        _ = try await engine.commit(.undoReach(
            originalEventID: reachID,
            restoredFlight: started.flight,
            at: fixture.startedAt.addingTimeInterval(31),
            elapsed: .seconds(31),
            eventID: undoID
        ))

        let events = try await store.readSnapshot(id: started.recording.id).events
        #expect(events.contains { $0.id == reachID && $0.payload == .waypointReached(legID: fixture.snapshot.legIDs[0]) })
        #expect(events.last?.payload == .reachUndone(originalEventID: reachID))
    }

    @Test("Undoing arrival restores the leg so its identification point and destination can be reported")
    func undoArrivalAllowsIdentificationPointAndDestinationRetry() async throws {
        let fixture = makeFixture(legCount: 2)
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(
            at: fixture.startedAt,
            recordingID: UUID(),
            eventIDs: [UUID(), UUID()]
        )
        let firstLegID = fixture.snapshot.legIDs[0]
        let point = IdentificationPointKey(legID: firstLegID, identificationPointID: UUID())
        let reachID = UUID()

        _ = try await engine.commit(.reachCurrentWaypoint(
            orderedActiveLegPointKeys: [point],
            at: fixture.startedAt.addingTimeInterval(30),
            elapsed: .seconds(30),
            eventIDs: [reachID, UUID()]
        ))
        let undone = try await engine.commit(.undoReach(
            originalEventID: reachID,
            restoredFlight: started.flight,
            at: fixture.startedAt.addingTimeInterval(31),
            elapsed: .seconds(31),
            eventID: UUID()
        ))

        #expect(undone.flight.activeLegIndex == 0)
        #expect(undone.flight.identificationPointState(for: point) == .future)

        _ = try await engine.commit(.reachIdentificationPoint(
            key: point,
            orderedActiveLegPointKeys: [point],
            at: fixture.startedAt.addingTimeInterval(32),
            elapsed: .seconds(32),
            eventID: UUID(),
            nextETATarget: nil,
            nextETAPlannedElapsedSeconds: nil
        ))
        let retriedArrival = try await engine.commit(.reachCurrentWaypoint(
            orderedActiveLegPointKeys: [point],
            at: fixture.startedAt.addingTimeInterval(33),
            elapsed: .seconds(33),
            eventIDs: [UUID(), UUID()]
        ))

        #expect(retriedArrival.flight.activeLegIndex == 1)
        let events = try await store.readSnapshot(id: started.recording.id).events
        #expect(events.contains { $0.payload == .identificationPointReached(key: point) })
    }

    @Test("Position Check request survives acquisition failure and successful end stores only the qualified sample")
    func positionCheckRequestAndOutcomesAreDurable() async throws {
        let fixture = makeFixture()
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(), eventIDs: [UUID(), UUID()])
        _ = try await engine.commit(.requestPositionCheck(at: fixture.startedAt, elapsed: .zero, eventID: UUID()))
        _ = try await engine.commit(.endPositionCheck(
            outcome: .endedWithoutDisclosure,
            at: fixture.startedAt.addingTimeInterval(10),
            elapsed: .seconds(10),
            eventID: UUID()
        ))
        let sample = PositionCheckRecordedSample(
            coordinate: WGS84Coordinate(latitudeDegrees: 32.1, longitudeDegrees: 34.8),
            observedAt: fixture.startedAt.addingTimeInterval(20),
            horizontalAccuracyMeters: 8
        )
        _ = try await engine.commit(.requestPositionCheck(at: fixture.startedAt.addingTimeInterval(20), elapsed: .seconds(20), eventID: UUID()))
        _ = try await engine.commit(.endPositionCheck(
            outcome: .disclosed(sample: sample),
            at: fixture.startedAt.addingTimeInterval(21),
            elapsed: .seconds(21),
            eventID: UUID()
        ))

        let payloads = try await store.readSnapshot(id: started.recording.id).events.map(\.payload)
        #expect(payloads.suffix(4) == [
            .positionCheckRequested,
            .positionCheckEnded(outcome: .endedWithoutDisclosure),
            .positionCheckRequested,
            .positionCheckEnded(outcome: .disclosed(sample: sample))
        ])
    }

    @Test("Explicit and automatic starts capture each choice and keep active identity", arguments: StartChecklistSelection.allCases)
    @MainActor
    func capturedChecklistStarts(_ selection: StartChecklistSelection) async throws {
        let fixture = makeFixture(legCount: 2)
        let store = InMemoryFlightRecordingStore()
        let engine = FlightRecordingEngine(store: store, flight: fixture.flight, flightPlanSnapshot: fixture.snapshot)
        let started = try await engine.promoteForStartLeg(at: fixture.startedAt, recordingID: UUID(),
                                                        eventIDs: [UUID(), UUID()], checklistSelection: selection)
        let firstID = fixture.flight.legIDs[0]
        let secondID = fixture.flight.legIDs[1]
        #expect(started.cockpitContext?.checklists[firstID]?.selection == selection)
        var noted = try #require(started.cockpitContext)
        if selection != .none { noted.checklists[firstID]?.reviewState = .noted }
        noted.checklists[firstID]?.presentationState = .collapsed
        try await engine.recordPresentation(noted, at: fixture.startedAt.addingTimeInterval(1))
        let successorSelection: StartChecklistSelection = switch selection {
        case .tzeKivun: .establishHeading
        case .establishHeading: .none
        case .none: .tzeKivun
        }
        let arrived = try await engine.commit(.reachCurrentWaypoint(orderedActiveLegPointKeys: [],
            at: fixture.startedAt.addingTimeInterval(60), elapsed: .seconds(60), eventIDs: [UUID(), UUID()]),
            context: noted, checklistSelection: successorSelection)
        #expect(arrived.cockpitContext?.checklists[firstID]?.selection == selection)
        #expect(arrived.cockpitContext?.checklists[firstID]?.phaseState == .hiddenForPhase)
        #expect(arrived.cockpitContext?.checklists[secondID]?.selection == successorSelection)
        let undo = try await engine.commit(.undoReach(originalEventID: arrived.eventIDs[0], restoredFlight: started.flight,
            at: fixture.startedAt.addingTimeInterval(61), elapsed: .seconds(61), eventID: UUID()), context: noted)
        #expect(undo.cockpitContext == noted)
        let stored = try await store.readSnapshot(id: started.recording.id)
        #expect(stored.events.last?.cockpitContext == noted)
        #expect(stored.events.first(where: { $0.payload == .legStarted(legID: firstID) })?.cockpitContext?.checklists[firstID]?.selection == selection)
    }

    private func makeFixture(legCount: Int = 1) -> (flight: Flight, snapshot: RecordedFlightPlanSnapshot, startedAt: Date) {
        let planID = UUID()
        let legIDs = (0..<legCount).map { _ in UUID() }
        return (
            Flight(
                flightPlanID: planID,
                legIDs: legIDs,
                activeLegIndex: 0,
                executionMode: .noWind
            ),
            RecordedFlightPlanSnapshot(id: planID, title: "Training flight", legIDs: legIDs),
            Date(timeIntervalSince1970: 1_000)
        )
    }
}

actor ControlledFlightRecordingStore: FlightRecordingStore {
    init() {}

    private var createStarted = false
    private var createWaiters: [CheckedContinuation<Void, Never>] = []
    private var createRelease: CheckedContinuation<Void, Never>?

    func create(_ seed: FlightRecordingSeed) async throws {
        createStarted = true
        createWaiters.forEach { $0.resume() }
        createWaiters.removeAll()
        await withCheckedContinuation { continuation in
            createRelease = continuation
        }
    }

    func waitForCreateStart() async {
        guard !createStarted else { return }
        await withCheckedContinuation { continuation in
            createWaiters.append(continuation)
        }
    }

    func releaseCreate() {
        createRelease?.resume()
        createRelease = nil
    }

    func appendEvent(
        _ event: RecordedFlightEvent,
        recordingID: UUID,
        synchronize: Bool
    ) async throws {}

    func commitCompletion(_ transaction: FlightCompletionTransaction) async throws {
        throw FlightRecordingStoreError.operationFailed(id: transaction.record.recordingID)
    }

    func completionIsCommitted(_ transaction: FlightCompletionTransaction) async throws -> Bool {
        false
    }

    func appendTrackBatch(_ batch: RecordedTrackBatch) async throws {}

    func synchronizeTrack(recordingID: UUID) async throws {}

    func updateRecoveryCheckpoint(recordingID: UUID, at timestamp: Date) async throws {}

    func packages() async -> [FlightRecordingPackageResult] { [] }

    func readSnapshot(id: UUID) async throws -> FlightRecordingReadSnapshot {
        throw FlightRecordingStoreError.corruptPackage(id: id)
    }

    func close(id: UUID, closure: FlightRecordingClosure) async throws {}

    func remove(id: UUID) async throws {}
}
