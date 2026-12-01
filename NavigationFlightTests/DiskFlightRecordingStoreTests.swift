import CryptoKit
import Foundation
import Synchronization
import Testing
@testable import NavigationFlight

@Suite("Disk flight recording store")
struct DiskFlightRecordingStoreTests {
    @Test("Checksummed track batches round-trip and a torn tail preserves prior samples")
    func trackBatchChecksumAndTornTail() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)
        let segmentID = UUID()
        let first = recordedSample(at: seed.recording.startedAt, latitude: 32)
        let second = recordedSample(at: seed.recording.startedAt.addingTimeInterval(1), latitude: 33)
        try await store.appendTrackBatch(RecordedTrackBatch(
            recordingID: seed.recording.id,
            segmentID: segmentID,
            samples: [first, second]
        ))
        try await store.synchronizeTrack(recordingID: seed.recording.id)
        let file = root
            .appending(path: seed.recording.id.uuidString.lowercased())
            .appending(path: "track")
            .appending(path: "\(segmentID.uuidString.lowercased()).ndjson")
        let handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data("{\"torn\":".utf8))
        try handle.close()

        let snapshot = try await store.readSnapshot(id: seed.recording.id)

        #expect(snapshot.trackSegments == [RecordedTrackSegment(id: segmentID, samples: [first, second])])
    }

    @Test("Track payload version three round-trips optional supplemental evidence")
    func supplementalTrackPayloadRoundTrip() throws {
        let sample = recordedSample(at: Date(timeIntervalSince1970: 100), latitude: 32)
            .addingSupplemental(
                barometricAltitudeMeters: 123,
                deviceHeadingDegrees: 271,
                deviceHeadingAccuracyDegrees: 4
            )
        let batch = RecordedTrackBatch(recordingID: UUID(), segmentID: UUID(), samples: [sample])

        let encoded = try FlightRecordingCoding.encoder.encode(RecordedTrackBatchEnvelopeDTO(batch: batch))
        let decoded = try FlightRecordingCoding.decoder.decode(RecordedTrackBatchEnvelopeDTO.self, from: encoded)
        let restored = try decoded.domain().samples[0]

        #expect(decoded.payloadVersion == 3)
        #expect(restored.barometricAltitudeMeters == 123)
        #expect(restored.deviceHeadingDegrees == 271)
        #expect(restored.deviceHeadingAccuracyDegrees == 4)
    }

    @Test("Disk track payload preserves conflicting fixes at distinct subsecond timestamps")
    func preciseTrackTimestamps() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)
        let time = seed.recording.startedAt
        let samples = [recordedSample(at: time.addingTimeInterval(0.1), latitude: 32),
                       recordedSample(at: time.addingTimeInterval(0.9), latitude: 32.001)]
        try await store.appendTrackBatch(.init(recordingID: seed.recording.id, segmentID: UUID(), samples: samples))
        let restored = try await store.readSnapshot(id: seed.recording.id)
        #expect(restored.trackSegments.flatMap(\.samples) == samples)
        // Reproduce why legacy ISO-8601 storage can create conflicting equal times.
        let legacy = try FlightRecordingCoding.encoder.encode(samples.map(\.observedAt))
        let dates = try FlightRecordingCoding.decoder.decode([Date].self, from: legacy)
        #expect(dates[0] == dates[1])
    }

    @Test("A legacy v2 track envelope keeps its original checksum representation")
    func legacyTrackChecksum() throws {
        let sample = recordedSample(at: Date(timeIntervalSince1970: 100), latitude: 32)
        let envelope = try RecordedTrackBatchEnvelopeDTO(batch: .init(recordingID: UUID(), segmentID: UUID(), samples: [sample]))
        var object = try #require(JSONSerialization.jsonObject(with: FlightRecordingCoding.encoder.encode(envelope)) as? [String: Any])
        var batch = try #require(object["batch"] as? [String: Any])
        var samples = try #require(batch["samples"] as? [[String: Any]])
        samples[0].removeValue(forKey: "observedAtReferenceSeconds")
        batch["samples"] = samples
        let legacyBatch = try FlightRecordingCoding.decoder.decode(RecordedTrackBatchDTO.self, from: JSONSerialization.data(withJSONObject: batch))
        let canonical = try FlightRecordingCoding.encoder.encode(legacyBatch)
        object["batch"] = batch
        object["payloadVersion"] = 2
        object["checksum"] = SHA256.hash(data: canonical).map { String(format: "%02x", $0) }.joined()
        let decoded = try FlightRecordingCoding.decoder.decode(RecordedTrackBatchEnvelopeDTO.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(try decoded.domain().samples == [sample])
    }

    @Test("Legacy track samples decode with supplemental evidence unavailable")
    func legacyTrackSampleMigration() throws {
        let dto = RecordedTrackSampleDTO(sample: recordedSample(at: Date(timeIntervalSince1970: 100), latitude: 32))
        var object = try #require(
            try JSONSerialization.jsonObject(with: FlightRecordingCoding.encoder.encode(dto)) as? [String: Any]
        )
        object.removeValue(forKey: "barometricAltitudeMeters")
        object.removeValue(forKey: "deviceHeadingDegrees")
        object.removeValue(forKey: "deviceHeadingAccuracyDegrees")

        let legacyData = try JSONSerialization.data(withJSONObject: object)
        let restored = try FlightRecordingCoding.decoder.decode(RecordedTrackSampleDTO.self, from: legacyData).domain

        #expect(restored.barometricAltitudeMeters == nil)
        #expect(restored.deviceHeadingDegrees == nil)
        #expect(restored.deviceHeadingAccuracyDegrees == nil)
    }

    @Test("Track synchronization is triggered at the configured five-second boundary")
    func configuredSynchronizationInterval() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let now = Mutex(seed.recording.startedAt)
        let synchronizationAttempts = Mutex(0)
        let store = DiskFlightRecordingStore(
            rootDirectory: root,
            synchronizationInterval: 5,
            now: { now.withLock { $0 } },
            beforeTrackSynchronization: { _ in synchronizationAttempts.withLock { $0 += 1 } }
        )
        try await store.create(seed)
        let segmentID = UUID()
        now.withLock { $0 = $0.addingTimeInterval(4) }
        try await store.appendTrackBatch(RecordedTrackBatch(
            recordingID: seed.recording.id,
            segmentID: segmentID,
            samples: [recordedSample(at: seed.recording.startedAt, latitude: 32)]
        ))
        #expect(synchronizationAttempts.withLock { $0 } == 0)
        now.withLock { $0 = $0.addingTimeInterval(1) }
        try await store.appendTrackBatch(RecordedTrackBatch(
            recordingID: seed.recording.id,
            segmentID: segmentID,
            samples: [recordedSample(at: seed.recording.startedAt.addingTimeInterval(1), latitude: 33)]
        ))

        #expect(synchronizationAttempts.withLock { $0 } == 1)
    }
    @Test("Package creation is atomic and persists versioned immutable inputs")
    func atomicCreation() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)

        try await store.create(seed)

        let package = root.appending(path: seed.recording.id.uuidString.lowercased(), directoryHint: .isDirectory)
        #expect(FileManager.default.fileExists(atPath: package.appending(path: "manifest.json").path()))
        #expect(FileManager.default.fileExists(atPath: package.appending(path: "flight-plan.json").path()))
        #expect(FileManager.default.fileExists(atPath: package.appending(path: "events.ndjson").path()))
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path()).contains { $0.hasSuffix(".tmp") } == false)

        let snapshot = try await store.readSnapshot(id: seed.recording.id)
        #expect(snapshot.recording == seed.recording)
        #expect(snapshot.recording.flightPlanSnapshot.sourceData == Data("immutable-plan".utf8))
        #expect(snapshot.events == seed.events)
        #expect(try #require(snapshot.approximateSizeBytes) > 0)
        #expect(await store.packages() == [.available(snapshot)])
    }

    @Test("Manifest version two preserves the detector policy through checkpoint and closure")
    func detectorPolicyPersistence() async throws {
        let root = temporaryDirectory()
        let policy = PhysicalFlightDetectionPolicySnapshot(
            version: "recorded-policy-7",
            policy: .production
        )
        let baseSeed = try makeSeed()
        let seed = FlightRecordingSeed(
            recording: baseSeed.recording,
            events: baseSeed.events,
            trackSegments: baseSeed.trackSegments,
            detectorPolicy: policy
        )
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)

        let manifestURL = packageDirectory(for: seed.recording.id, root: root)
            .appending(path: "manifest.json")
        let manifest = try FlightRecordingCoding.decoder.decode(
            FlightRecordingManifestDTO.self,
            from: Data(contentsOf: manifestURL)
        )
        #expect(manifest.schemaVersion == 2)
        #expect(manifest.detectorPolicy == policy)

        let checkpoint = seed.recording.startedAt.addingTimeInterval(30)
        try await store.updateRecoveryCheckpoint(recordingID: seed.recording.id, at: checkpoint)
        #expect(try await store.readSnapshot(id: seed.recording.id).detectorPolicy == policy)

        try await store.close(id: seed.recording.id, closure: FlightRecordingClosure(
            outcome: .incomplete,
            cause: .manual,
            closedAt: seed.recording.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            landingEvidenceAvailable: false
        ))
        #expect(try await store.readSnapshot(id: seed.recording.id).detectorPolicy == policy)
    }

    @Test("Legacy manifest remains readable with detector policy unavailable")
    func legacyManifestHasUnavailableDetectorPolicy() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)
        let manifestURL = packageDirectory(for: seed.recording.id, root: root)
            .appending(path: "manifest.json")
        var object = try #require(
            try JSONSerialization.jsonObject(with: Data(contentsOf: manifestURL)) as? [String: Any]
        )
        object["schemaVersion"] = 1
        object.removeValue(forKey: "detectorPolicy")
        try JSONSerialization.data(withJSONObject: object).write(to: manifestURL)

        let snapshot = try await store.readSnapshot(id: seed.recording.id)

        #expect(snapshot.detectorPolicy == nil)
        #expect(snapshot.recording.id == seed.recording.id)
    }

    @Test("Missing or corrupt summary cache is recalculated without corrupting the package")
    func corruptSummaryCacheFallsBackToEvidence() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)
        let summaryURL = root
            .appending(path: seed.recording.id.uuidString.lowercased(), directoryHint: .isDirectory)
            .appending(path: "summary.json")
        try FileManager.default.removeItem(at: summaryURL)

        let missingCacheSnapshot = try await store.readSnapshot(id: seed.recording.id)

        #expect(missingCacheSnapshot.evidenceSummary.distanceMeters == nil)
        #expect(FileManager.default.fileExists(atPath: summaryURL.path))
        try Data("not-json".utf8).write(to: summaryURL)

        let snapshot = try await store.readSnapshot(id: seed.recording.id)

        #expect(snapshot.evidenceSummary.distanceMeters == nil)
        #expect(snapshot.evidenceSummary.duration == nil)
        #expect(try JSONSerialization.jsonObject(with: Data(contentsOf: summaryURL)) is [String: Any])
    }

    @Test("An active recording cannot be deleted, while a closed recording can")
    func activeRecordingDeletionGuard() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)

        await #expect(throws: FlightRecordingStoreError.recordingActive(id: seed.recording.id)) {
            try await store.remove(id: seed.recording.id)
        }
        try await store.close(id: seed.recording.id, closure: FlightRecordingClosure(
            outcome: .incomplete,
            cause: .manual,
            closedAt: seed.recording.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            landingEvidenceAvailable: false
        ))
        try await store.remove(id: seed.recording.id)

        #expect(await store.packages().isEmpty)
    }

    @Test("Package creation succeeds in the application support hierarchy")
    func applicationSupportCreation() async throws {
        let applicationSupport = try #require(
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        )
        let container = applicationSupport.appending(
            path: "FlightRecordingStoreTests-\(UUID().uuidString)",
            directoryHint: .isDirectory
        )
        defer { try? FileManager.default.removeItem(at: container) }
        let root = container.appending(path: "Flights", directoryHint: .isDirectory)
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)

        try await store.create(seed)

        let snapshot = try await store.readSnapshot(id: seed.recording.id)
        #expect(snapshot.recording == seed.recording)
        #expect(snapshot.events == seed.events)
        #expect(await store.packages() == [.available(snapshot)])
    }

    @Test("Failed atomic installation exposes no partial package")
    func failedCreationLeavesNoPackage() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(
            rootDirectory: root,
            beforeInstall: { _ in throw TestFailure.expected }
        )

        await #expect(throws: FlightRecordingStoreError.operationFailed(id: seed.recording.id)) {
            try await store.create(seed)
        }
        let results = await store.packages()
        #expect(results.isEmpty)
    }

    @Test("Synchronized append preserves sequence order")
    func synchronizedAppend() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)
        let appended = RecordedFlightEvent(
            id: UUID(),
            sequence: 2,
            occurredAt: seed.recording.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            origin: .pilot,
            payload: .manualEnd
        )

        try await store.appendEvent(appended, recordingID: seed.recording.id, synchronize: true)

        let snapshot = try await store.readSnapshot(id: seed.recording.id)
        #expect(snapshot.events.map(\.sequence) == [0, 1, 2])
        #expect(snapshot.events.last == appended)
    }

    @Test("Unsupported package versions are preserved and reported")
    func unsupportedVersion() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)
        let manifestURL = root
            .appending(path: seed.recording.id.uuidString.lowercased(), directoryHint: .isDirectory)
            .appending(path: "manifest.json")
        var object = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: manifestURL)) as? [String: Any])
        object["schemaVersion"] = 999
        try JSONSerialization.data(withJSONObject: object).write(to: manifestURL)

        let results = await store.packages()

        #expect(results == [.unsupported(id: seed.recording.id, schemaVersion: 999)])
        #expect(FileManager.default.fileExists(atPath: manifestURL.path()))
    }

    @Test("Failed close preserves the open manifest and complete journal")
    func failedClosePreservesPackage() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(
            rootDirectory: root,
            beforeClose: { _ in throw TestFailure.expected }
        )
        try await store.create(seed)
        let closure = FlightRecordingClosure(
            outcome: .incomplete,
            cause: .manual,
            closedAt: seed.recording.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            landingEvidenceAvailable: false
        )

        await #expect(throws: FlightRecordingStoreError.operationFailed(id: seed.recording.id)) {
            try await store.close(id: seed.recording.id, closure: closure)
        }
        let snapshot = try await store.readSnapshot(id: seed.recording.id)
        #expect(snapshot.recording.closure == nil)
        #expect(snapshot.events == seed.events)
    }

    @Test("Successful close publishes the closure and next journal sequence together")
    func successfulClose() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)
        var candidate = seed.recording
        let closingEvents = try candidate.endManually(
            at: seed.recording.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            eventIDs: [UUID(), UUID()]
        )
        for event in closingEvents {
            try await store.appendEvent(
                event,
                recordingID: seed.recording.id,
                synchronize: true
            )
        }

        try await store.close(id: seed.recording.id, closure: try #require(candidate.closure))

        let snapshot = try await store.readSnapshot(id: seed.recording.id)
        #expect(snapshot.recording == candidate)
        #expect(snapshot.events == seed.events + closingEvents)
    }

    @Test("Removal rejects a package whose durable manifest is still active")
    func activePackageRemovalIsRejected() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)

        await #expect(throws: FlightRecordingStoreError.recordingActive(id: seed.recording.id)) {
            try await store.remove(id: seed.recording.id)
        }

        #expect(FileManager.default.fileExists(atPath: packageDirectory(for: seed.recording.id, root: root).path))
    }

    @Test("Removal deletes the complete closed package and reports success only after durable absence")
    func closedPackageRemovalIsDurable() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)
        let closure = FlightRecordingClosure(
            outcome: .incomplete,
            cause: .manual,
            closedAt: seed.recording.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            landingEvidenceAvailable: false
        )
        try await store.close(id: seed.recording.id, closure: closure)

        try await store.remove(id: seed.recording.id)

        #expect(FileManager.default.fileExists(atPath: packageDirectory(for: seed.recording.id, root: root).path) == false)
        let packages = await store.packages()
        #expect(packages.isEmpty)
    }

    @Test("Corrupt packages remain removable when their identity is known")
    func corruptPackageRemoval() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(rootDirectory: root)
        try await store.create(seed)
        let manifestURL = packageDirectory(for: seed.recording.id, root: root).appending(path: "manifest.json")
        try Data("not-json".utf8).write(to: manifestURL)

        try await store.remove(id: seed.recording.id)

        #expect(FileManager.default.fileExists(atPath: packageDirectory(for: seed.recording.id, root: root).path) == false)
    }

    @Test("Failed removal preserves every package file")
    func failedRemovalPreservesPackage() async throws {
        let root = temporaryDirectory()
        let seed = try makeSeed()
        let store = DiskFlightRecordingStore(
            rootDirectory: root,
            beforeRemove: { _ in throw TestFailure.expected }
        )
        try await store.create(seed)
        let closure = FlightRecordingClosure(
            outcome: .incomplete,
            cause: .manual,
            closedAt: seed.recording.startedAt.addingTimeInterval(60),
            elapsed: .seconds(60),
            landingEvidenceAvailable: false
        )
        try await store.close(id: seed.recording.id, closure: closure)
        let packageURL = packageDirectory(for: seed.recording.id, root: root)
        let filesBefore = try FileManager.default.subpathsOfDirectory(atPath: packageURL.path).sorted()

        await #expect(throws: FlightRecordingStoreError.operationFailed(id: seed.recording.id)) {
            try await store.remove(id: seed.recording.id)
        }

        #expect(FileManager.default.fileExists(atPath: packageURL.path))
        #expect(try FileManager.default.subpathsOfDirectory(atPath: packageURL.path).sorted() == filesBefore)
    }

    private func makeSeed() throws -> FlightRecordingSeed {
        let legID = UUID()
        let promotion = try FlightRecording.promoteForStartLeg(
            id: UUID(),
            flightID: UUID(),
            flightPlanSnapshot: RecordedFlightPlanSnapshot(
                id: UUID(),
                title: "Training flight",
                legIDs: [legID],
                sourceData: Data("immutable-plan".utf8)
            ),
            legID: legID,
            startedAt: Date(timeIntervalSince1970: 1_000),
            eventIDs: [UUID(), UUID()]
        )
        return FlightRecordingSeed(recording: promotion.recording, events: promotion.events)
    }

    private func temporaryDirectory() -> URL {
        URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    }

    private func packageDirectory(for id: UUID, root: URL) -> URL {
        root.appending(path: id.uuidString.lowercased(), directoryHint: .isDirectory)
    }

    private func recordedSample(at date: Date, latitude: Double) -> RecordedTrackSample {
        RecordedTrackSample(
            coordinate: WGS84Coordinate(latitudeDegrees: latitude, longitudeDegrees: 34.8),
            observedAt: date,
            horizontalAccuracyMeters: 20,
            altitudeMeters: nil,
            verticalAccuracyMeters: nil,
            groundSpeedMetersPerSecond: 0,
            speedAccuracyMetersPerSecond: nil,
            courseDegrees: nil,
            courseAccuracyDegrees: nil
        )
    }

    private enum TestFailure: Error {
        case expected
    }
}
