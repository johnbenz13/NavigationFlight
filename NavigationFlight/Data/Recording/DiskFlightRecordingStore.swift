import Darwin
import Foundation

actor DiskFlightRecordingStore: FlightRecordingStore {
    typealias BeforeInstall = @Sendable (URL) throws -> Void
    typealias BeforeClose = @Sendable (UUID) throws -> Void
    typealias BeforeRemove = @Sendable (UUID) throws -> Void
    typealias BeforeTrackSynchronization = @Sendable (UUID) throws -> Void

    private let rootDirectory: URL
    private let fileManager: FileManager
    private let beforeInstall: BeforeInstall
    private let beforeClose: BeforeClose
    private let beforeRemove: BeforeRemove
    private let synchronizationInterval: TimeInterval
    private let now: @Sendable () -> Date
    private let beforeAppend: @Sendable (RecordedFlightEvent) throws -> Void
    private let beforeTrackSynchronization: BeforeTrackSynchronization
    private let afterRouteInstall: @Sendable () throws -> Void
    private let completionBarrier: @Sendable (String) throws -> Void
    private var lastTrackSynchronization: [UUID: Date] = [:]

    init(
        rootDirectory: URL,
        fileManager: FileManager = .default,
        beforeInstall: @escaping BeforeInstall = { _ in },
        beforeClose: @escaping BeforeClose = { _ in },
        beforeRemove: @escaping BeforeRemove = { _ in },
        synchronizationInterval: TimeInterval = 5,
        now: @escaping @Sendable () -> Date = Date.init,
        beforeTrackSynchronization: @escaping BeforeTrackSynchronization = { _ in },
        beforeAppend: @escaping @Sendable (RecordedFlightEvent) throws -> Void = { _ in },
        afterRouteInstall: @escaping @Sendable () throws -> Void = {},
        completionBarrier: @escaping @Sendable (String) throws -> Void = { _ in }
    ) {
        self.beforeAppend = beforeAppend
        self.afterRouteInstall = afterRouteInstall
        self.completionBarrier = completionBarrier
        self.rootDirectory = rootDirectory
        self.fileManager = fileManager
        self.beforeInstall = beforeInstall
        self.beforeClose = beforeClose
        self.beforeRemove = beforeRemove
        self.synchronizationInterval = synchronizationInterval
        self.now = now
        self.beforeTrackSynchronization = beforeTrackSynchronization
    }

    func create(_ seed: FlightRecordingSeed) throws {
        let destination = packageDirectory(id: seed.recording.id)
        guard !fileManager.fileExists(atPath: destination.path) else {
            throw FlightRecordingStoreError.duplicatePackage(id: seed.recording.id)
        }
        let temporary = rootDirectory.appending(
            path: ".\(seed.recording.id.uuidString.lowercased())-\(UUID().uuidString).tmp",
            directoryHint: .isDirectory
        )
        do {
            try fileManager.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
            try fileManager.createDirectory(at: temporary, withIntermediateDirectories: false)
            try writeAndSynchronize(
                FlightRecordingCoding.encoder.encode(FlightRecordingManifestDTO(
                    recording: seed.recording,
                    detectorPolicy: seed.detectorPolicy
                )),
                to: temporary.appending(path: "manifest.json")
            )
            try writeAndSynchronize(
                FlightRecordingCoding.encoder.encode(
                    RecordedFlightPlanSnapshotDTO(snapshot: seed.recording.flightPlanSnapshot)
                ),
                to: temporary.appending(path: "flight-plan.json")
            )
            let eventData = try seed.events.map { event in
                try FlightRecordingCoding.encoder.encode(RecordedFlightEventEnvelopeDTO(event: event))
            }.reduce(into: Data()) { data, line in
                data.append(line)
                data.append(0x0A)
            }
            try writeAndSynchronize(eventData, to: temporary.appending(path: "events.ndjson"))
            let trackDirectory = temporary.appending(path: "track", directoryHint: .isDirectory)
            try fileManager.createDirectory(at: trackDirectory, withIntermediateDirectories: false)
            for segment in seed.trackSegments {
                let batch = RecordedTrackBatch(
                    recordingID: seed.recording.id,
                    segmentID: segment.id,
                    samples: segment.samples
                )
                var data = try FlightRecordingCoding.encoder.encode(RecordedTrackBatchEnvelopeDTO(batch: batch))
                data.append(0x0A)
                try writeAndSynchronize(data, to: trackFile(recordingID: seed.recording.id, segmentID: segment.id, root: temporary))
            }
            let initialSnapshot = FlightRecordingReadSnapshot(
                recording: seed.recording,
                events: seed.events,
                trackSegments: seed.trackSegments,
                detectorPolicy: seed.detectorPolicy
            )
            try? writeAndSynchronize(
                FlightRecordingCoding.encoder.encode(initialSnapshot.evidenceSummary),
                to: temporary.appending(path: "summary.json")
            )
            try synchronizeDirectory(temporary)
            try beforeInstall(temporary)
            try fileManager.moveItem(at: temporary, to: destination)
            try synchronizeDirectory(rootDirectory)
            lastTrackSynchronization[seed.recording.id] = now()
        } catch let error as FlightRecordingStoreError {
            try? fileManager.removeItem(at: temporary)
            throw error
        } catch {
            try? fileManager.removeItem(at: temporary)
            throw FlightRecordingStoreError.operationFailed(id: seed.recording.id)
        }
    }

    func appendTrackBatch(_ batch: RecordedTrackBatch) throws {
        guard !batch.samples.isEmpty else { return }
        let writer = try acquireWriter(in: packageDirectory(id: batch.recordingID), recordingID: batch.recordingID)
        defer { Darwin.close(writer) }
        let directory = packageDirectory(id: batch.recordingID)
        let manifest = try FlightRecordingCoding.decoder.decode(FlightRecordingManifestDTO.self,
            from: Data(contentsOf: directory.appending(path: "manifest.json")))
        let endingInJournal: Bool
        if manifest.schemaVersion >= 7,
           let last = try Data(contentsOf: directory.appending(path: "events.ndjson")).split(separator: 0x0A).last,
           case .flightCompletion(let record) = try FlightRecordingCoding.decoder.decode(RecordedFlightEventEnvelopeDTO.self, from: Data(last)).domain().payload {
            endingInJournal = record.endsFlight
        } else { endingInJournal = false }
        guard manifest.closure == nil, !endingInJournal else {
            throw FlightRecordingStoreError.recordingActive(id: batch.recordingID)
        }
        if manifest.schemaVersion >= 8 {
            try Self.validateContinuationTrack(batch, in: readSnapshot(at: directory, expectedID: batch.recordingID))
        }
        let trackDirectory = packageDirectory(id: batch.recordingID)
            .appending(path: "track", directoryHint: .isDirectory)
        do {
            try fileManager.createDirectory(at: trackDirectory, withIntermediateDirectories: true)
            let url = trackFile(recordingID: batch.recordingID, segmentID: batch.segmentID)
            if !fileManager.fileExists(atPath: url.path) {
                fileManager.createFile(atPath: url.path, contents: nil)
            }
            let handle = try FileHandle(forWritingTo: url)
            try handle.seekToEnd()
            try handle.write(contentsOf: FlightRecordingCoding.encoder.encode(
                RecordedTrackBatchEnvelopeDTO(batch: batch)
            ))
            try handle.write(contentsOf: Data([0x0A]))
            try handle.close()
            try? fileManager.removeItem(at: packageDirectory(id: batch.recordingID).appending(path: "summary.json"))
            let last = lastTrackSynchronization[batch.recordingID] ?? .distantPast
            if now().timeIntervalSince(last) >= synchronizationInterval {
                try synchronizeTrack(recordingID: batch.recordingID)
            }
        } catch {
            throw FlightRecordingStoreError.operationFailed(id: batch.recordingID)
        }
    }

    func synchronizeTrack(recordingID: UUID) throws {
        let trackDirectory = packageDirectory(id: recordingID).appending(path: "track", directoryHint: .isDirectory)
        guard fileManager.fileExists(atPath: trackDirectory.path) else {
            throw FlightRecordingStoreError.corruptPackage(id: recordingID)
        }
        do {
            try beforeTrackSynchronization(recordingID)
            for file in try fileManager.contentsOfDirectory(at: trackDirectory, includingPropertiesForKeys: nil) {
                let handle = try FileHandle(forWritingTo: file)
                try handle.synchronize()
                try handle.close()
            }
            try synchronizeDirectory(trackDirectory)
            lastTrackSynchronization[recordingID] = now()
        } catch {
            throw FlightRecordingStoreError.operationFailed(id: recordingID)
        }
    }

    func updateRecoveryCheckpoint(recordingID: UUID, at timestamp: Date) throws {
        let directory = packageDirectory(id: recordingID)
        let writer = try acquireWriter(in: directory, recordingID: recordingID)
        defer { Darwin.close(writer) }
        let manifestURL = directory.appending(path: "manifest.json")
        let temporary = directory.appending(path: ".manifest-\(UUID().uuidString).tmp")
        do {
            var manifest = try FlightRecordingCoding.decoder.decode(
                FlightRecordingManifestDTO.self,
                from: Data(contentsOf: manifestURL)
            )
            guard try readSnapshot(at: directory, expectedID: recordingID).recording.closure == nil else {
                throw FlightRecordingStoreError.recordingActive(id: recordingID)
            }
            manifest.lastRecoveryCheckpointAt = timestamp
            try writeAndSynchronize(FlightRecordingCoding.encoder.encode(manifest), to: temporary)
            _ = try fileManager.replaceItemAt(manifestURL, withItemAt: temporary)
        } catch let error as FlightRecordingStoreError {
            try? fileManager.removeItem(at: temporary)
            throw error
        } catch {
            try? fileManager.removeItem(at: temporary)
            throw FlightRecordingStoreError.operationFailed(id: recordingID)
        }
    }

    func appendEvent(
        _ event: RecordedFlightEvent,
        recordingID: UUID,
        synchronize: Bool
    ) throws {
        let writer = try acquireWriter(in: packageDirectory(id: recordingID), recordingID: recordingID)
        defer { Darwin.close(writer) }
        try beforeAppend(event)
        let snapshot = try readSnapshot(at: packageDirectory(id: recordingID), expectedID: recordingID)
        try Self.validateOrdinaryAppend(event, in: snapshot)
        guard snapshot.recording.closure == nil else {
            throw FlightRecordingStoreError.operationFailed(id: recordingID)
        }
        let expectedSequence = snapshot.events.last.map { $0.sequence + 1 } ?? 0
        guard event.sequence == expectedSequence else {
            throw FlightRecordingStoreError.invalidEventSequence(id: recordingID)
        }
        // Upgrade a continued legacy package before writing any new event semantics.
        // Earlier records remain valid legacy history; required context starts here.
        if event.cockpitContext != nil, snapshot.recording.sourceSchemaVersion < 3 {
            let manifestURL = packageDirectory(id: recordingID).appending(path: "manifest.json")
            var manifest = try FlightRecordingCoding.decoder.decode(FlightRecordingManifestDTO.self, from: Data(contentsOf: manifestURL))
            manifest.schemaVersion = 3
            manifest.progressionPolicy = snapshot.recording.recordedProgression
            manifest.cockpitContextStartSequence = event.sequence
            try FlightRecordingCoding.encoder.encode(manifest).write(to: manifestURL, options: .atomic)
        }
        do {
            let handle = try FileHandle(
                forWritingTo: packageDirectory(id: recordingID).appending(path: "events.ndjson")
            )
            try handle.seekToEnd()
            try handle.write(contentsOf: FlightRecordingCoding.encoder.encode(
                RecordedFlightEventEnvelopeDTO(event: event)
            ))
            try handle.write(contentsOf: Data([0x0A]))
            if synchronize { try handle.synchronize() }
            try handle.close()
            try? fileManager.removeItem(at: packageDirectory(id: recordingID).appending(path: "summary.json"))
        } catch let error as FlightRecordingStoreError {
            throw error
        } catch {
            throw FlightRecordingStoreError.operationFailed(id: recordingID)
        }
    }

    func commitRouteTransaction(_ transaction: FlightRouteTransaction) async throws {
        try transaction.validate()
        let id = transaction.recordingID
        let directory = packageDirectory(id: id)
        let writer = try acquireWriter(in: directory, recordingID: id)
        defer { Darwin.close(writer) }
        let snapshot = try readSnapshot(at: directory, expectedID: id)
        if try transaction.isCommitted(in: snapshot.events) {
            try synchronizeDirectory(directory)
            return
        }
        guard snapshot.recording.closure == nil,
              transaction.expectedSequence == snapshot.recording.nextEventSequence else {
            throw FlightRecordingStoreError.invalidEventSequence(id: id)
        }

        try transaction.validatePendingIdentity(in: snapshot.events, schemaVersion: snapshot.recording.sourceSchemaVersion)

        let journal = directory.appending(path: "events.ndjson")
        let nextJournal = directory.appending(path: ".events-\(UUID()).tmp")
        let manifestURL = directory.appending(path: "manifest.json")
        let nextManifest = directory.appending(path: ".manifest-\(UUID()).tmp")
        defer {
            try? fileManager.removeItem(at: nextJournal)
            try? fileManager.removeItem(at: nextManifest)
        }
        do {
            var data = try Data(contentsOf: journal)
            if let last = data.last, last != 0x0A { data.append(0x0A) }
            for event in transaction.events {
                data.append(try FlightRecordingCoding.encoder.encode(RecordedFlightEventEnvelopeDTO(event: event)))
                data.append(0x0A)
            }
            try writeAndSynchronize(data, to: nextJournal)

            // A promoted manifest paired with the old journal is valid after an
            // interruption here. Install it durably before introducing new events.
            if snapshot.recording.sourceSchemaVersion < transaction.requiredSchemaVersion {
                var manifest = try FlightRecordingCoding.decoder.decode(
                    FlightRecordingManifestDTO.self, from: Data(contentsOf: manifestURL)
                )
                manifest.schemaVersion = transaction.requiredSchemaVersion
                manifest.progressionPolicy = snapshot.recording.recordedProgression
                if snapshot.recording.sourceSchemaVersion < 3 {
                    manifest.cockpitContextStartSequence = transaction.expectedSequence
                }
                try writeAndSynchronize(FlightRecordingCoding.encoder.encode(manifest), to: nextManifest)
                try renameFile(nextManifest, to: manifestURL)
                try synchronizeDirectory(directory)
            }

            for event in transaction.events { try beforeAppend(event) }
            try? fileManager.removeItem(at: directory.appending(path: "summary.json"))
            try renameFile(nextJournal, to: journal)
            try afterRouteInstall()
            try synchronizeDirectory(directory)
        } catch {
            throw FlightRecordingStoreError.operationFailed(id: id)
        }
    }

    func routeTransactionIsCommitted(_ transaction: FlightRouteTransaction) async throws -> Bool {
        let directory = packageDirectory(id: transaction.recordingID)
        let writer = try acquireWriter(in: directory, recordingID: transaction.recordingID)
        defer { Darwin.close(writer) }
        let snapshot = try readSnapshot(at: directory, expectedID: transaction.recordingID)
        if try transaction.isCommitted(in: snapshot.events) {
            try synchronizeDirectory(directory)
            return true
        }
        return false
    }

    /// The atomically replaced, synchronized journal is the commit authority.
    /// Manifest closure is a repairable projection, including after process death.
    func commitCompletion(_ transaction: FlightCompletionTransaction) throws {
        let id = transaction.record.recordingID
        let directory = packageDirectory(id: id)
        let writer = try acquireWriter(in: directory, recordingID: id)
        defer { Darwin.close(writer) }
        let current = try readSnapshot(at: directory, expectedID: id)
        if try transaction.isCommitted(in: current) {
            try repairCompletionManifest(current, directory: directory)
            return
        }
        try transaction.validate(in: current)
        let temporary = directory.appending(path: ".completion-\(UUID()).tmp")
        defer { try? fileManager.removeItem(at: temporary) }
        do {
            // Promote the reader contract before introducing the new event encoding.
            var manifest = try FlightRecordingCoding.decoder.decode(FlightRecordingManifestDTO.self,
                from: Data(contentsOf: directory.appending(path: "manifest.json")))
            manifest.schemaVersion = 8
            manifest.progressionPolicy = current.recording.recordedProgression
            manifest.cockpitContextStartSequence = current.recording.sourceSchemaVersion < 3
                ? transaction.record.expectedSequence : current.recording.cockpitContextStartSequence
            try writeAndSynchronize(FlightRecordingCoding.encoder.encode(manifest), to: temporary)
            try renameFile(temporary, to: directory.appending(path: "manifest.json"))
            try synchronizeDirectory(directory)
            try completionBarrier("beforeJournal")
            var journal = try Data(contentsOf: directory.appending(path: "events.ndjson"))
            if let last = journal.last, last != 0x0A { journal.append(0x0A) }
            journal.append(try FlightRecordingCoding.encoder.encode(RecordedFlightEventEnvelopeDTO(event: transaction.event)))
            journal.append(0x0A)
            try writeAndSynchronize(journal, to: temporary)
            try beforeAppend(transaction.event)
            try? fileManager.removeItem(at: directory.appending(path: "summary.json"))
            try renameFile(temporary, to: directory.appending(path: "events.ndjson"))
            try completionBarrier("afterJournal")
            try synchronizeDirectory(directory)
            try completionBarrier("beforeManifest")
            try repairCompletionManifest(try readSnapshot(at: directory, expectedID: id), directory: directory)
            try completionBarrier("afterManifest")
        } catch {
            throw FlightRecordingStoreError.operationFailed(id: id)
        }
    }

    func completionIsCommitted(_ transaction: FlightCompletionTransaction) throws -> Bool {
        try completionBarrier("reconcile")
        let id = transaction.record.recordingID
        let directory = packageDirectory(id: id)
        let writer = try acquireWriter(in: directory, recordingID: id)
        defer { Darwin.close(writer) }
        let current = try readSnapshot(at: directory, expectedID: id)
        guard try transaction.isCommitted(in: current) else { return false }
        // Establish durability even when the original call failed after rename.
        try synchronizeDirectory(directory)
        try repairCompletionManifest(current, directory: directory)
        return true
    }

    private func repairCompletionManifest(_ snapshot: FlightRecordingReadSnapshot, directory: URL) throws {
        let url = directory.appending(path: "manifest.json")
        let temporary = directory.appending(path: ".completion-manifest-\(UUID()).tmp")
        defer { try? fileManager.removeItem(at: temporary) }
        var manifest = try FlightRecordingCoding.decoder.decode(FlightRecordingManifestDTO.self, from: Data(contentsOf: url))
        let closure = snapshot.recording.closure.map(FlightRecordingClosureDTO.init)
        let navigationState = snapshot.recording.navigationState == .complete ? "complete" : manifest.navigationState
        // Consistent retained evidence must remain readable without directory writes.
        // An interrupted journal commit still requires a durable manifest repair.
        // Manifest ISO8601 dates have whole-second precision; the journal retains
        // the exact confirmation time. Compare the representation we can persist.
        let persistedClosure = try FlightRecordingCoding.encoder.encode(manifest.closure)
        let projectedClosure = try FlightRecordingCoding.encoder.encode(closure)
        guard persistedClosure != projectedClosure || manifest.navigationState != navigationState ||
                manifest.nextEventSequence != snapshot.recording.nextEventSequence else { return }
        manifest.closure = closure
        manifest.navigationState = navigationState
        manifest.nextEventSequence = snapshot.recording.nextEventSequence
        try writeAndSynchronize(FlightRecordingCoding.encoder.encode(manifest), to: temporary)
        try renameFile(temporary, to: url)
        try synchronizeDirectory(directory)
    }

    func packages() -> [FlightRecordingPackageResult] {
        guard fileManager.fileExists(atPath: rootDirectory.path) else { return [] }
        guard let directories = try? fileManager.contentsOfDirectory(
            at: rootDirectory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [.corrupt(id: nil)] }
        return directories.compactMap { directory in
            guard (try? directory.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true,
                  !directory.lastPathComponent.hasSuffix(".tmp") else { return nil }
            let id = UUID(uuidString: directory.lastPathComponent)
            do {
                return .available(try readLockedSnapshot(at: directory, expectedID: id))
            } catch let FlightRecordingStoreError.unsupportedVersion(id, version) {
                return .unsupported(id: id, schemaVersion: version)
            } catch {
                return .corrupt(id: id)
            }
        }
    }

    func readSnapshot(id: UUID) throws -> FlightRecordingReadSnapshot {
        try readLockedSnapshot(at: packageDirectory(id: id), expectedID: id)
    }

    func close(id: UUID, closure: FlightRecordingClosure) throws {
        let directory = packageDirectory(id: id)
        let writer = try acquireWriter(in: directory, recordingID: id)
        defer { Darwin.close(writer) }
        let manifestURL = directory.appending(path: "manifest.json")
        let temporary = directory.appending(path: ".manifest-\(UUID().uuidString).tmp")
        do {
            var manifest = try FlightRecordingCoding.decoder.decode(
                FlightRecordingManifestDTO.self,
                from: Data(contentsOf: manifestURL)
            )
            guard manifest.closure == nil else {
                throw FlightRecordingStoreError.operationFailed(id: id)
            }
            try beforeClose(id)
            manifest.closure = FlightRecordingClosureDTO(closure: closure)
            let snapshot = try readSnapshot(at: directory, expectedID: id)
            if snapshot.recording.navigationState == .complete {
                manifest.navigationState = "complete"
            }
            manifest.nextEventSequence = UInt64(snapshot.events.count)
            try writeAndSynchronize(FlightRecordingCoding.encoder.encode(manifest), to: temporary)
            _ = try fileManager.replaceItemAt(manifestURL, withItemAt: temporary)
            try? fileManager.removeItem(at: directory.appending(path: "summary.json"))
            try synchronizeDirectory(directory)
        } catch let error as FlightRecordingStoreError {
            try? fileManager.removeItem(at: temporary)
            throw error
        } catch {
            try? fileManager.removeItem(at: temporary)
            throw FlightRecordingStoreError.operationFailed(id: id)
        }
    }

    func remove(id: UUID) throws {
        let directory = packageDirectory(id: id)
        let writer = try acquireWriter(in: directory, recordingID: id)
        defer { Darwin.close(writer) }
        do {
            let manifestURL = directory.appending(path: "manifest.json")
            if let data = try? Data(contentsOf: manifestURL),
               let manifest = try? FlightRecordingCoding.decoder.decode(FlightRecordingManifestDTO.self, from: data) {
                // A committed continuation can precede manifest repair. Inspect
                // that journal boundary without reading or creating derived caches;
                // unreadable closed packages retain their existing removal path.
                let last = (try? Data(contentsOf: directory.appending(path: "events.ndjson")))?
                    .split(separator: 0x0A).last
                let event = last.flatMap { try? FlightRecordingCoding.decoder.decode(
                    RecordedFlightEventEnvelopeDTO.self, from: Data($0)).domain() }
                let continued: Bool
                if manifest.schemaVersion >= 8, case .flightCompletion(let record) = event?.payload {
                    continued = record.action == .continueFlight
                } else { continued = false }
                if manifest.closure == nil || continued {
                    throw FlightRecordingStoreError.recordingActive(id: id)
                }
            }
            try beforeRemove(id)
            try fileManager.removeItem(at: directory)
            try synchronizeDirectory(rootDirectory)
            guard !fileManager.fileExists(atPath: directory.path) else {
                throw FlightRecordingStoreError.operationFailed(id: id)
            }
            lastTrackSynchronization[id] = nil
        } catch let error as FlightRecordingStoreError {
            throw error
        } catch {
            throw FlightRecordingStoreError.operationFailed(id: id)
        }
    }

    private func readLockedSnapshot(at directory: URL, expectedID: UUID?) throws -> FlightRecordingReadSnapshot {
        let writer = try acquireWriter(in: directory, recordingID: expectedID)
        defer { Darwin.close(writer) }
        let snapshot = try readSnapshot(at: directory, expectedID: expectedID)
        if snapshot.events.contains(where: { if case .flightCompletion = $0.payload { return true }; return false }) {
            // Resolve an installed journal whose manifest acknowledgement was interrupted
            // before recovery, export or the library can publish the committed operation.
            try repairCompletionManifest(snapshot, directory: directory)
        }
        return snapshot
    }

    private func readSnapshot(
        at directory: URL,
        expectedID: UUID?
    ) throws -> FlightRecordingReadSnapshot {
        do {
            let manifest = try FlightRecordingCoding.decoder.decode(
                FlightRecordingManifestDTO.self,
                from: Data(contentsOf: directory.appending(path: "manifest.json"))
            )
            guard expectedID == nil || expectedID == manifest.id else {
                throw FlightRecordingStoreError.corruptPackage(id: expectedID)
            }
            guard (1...FlightRecordingManifestDTO.currentSchemaVersion).contains(manifest.schemaVersion) else {
                throw FlightRecordingStoreError.unsupportedVersion(id: manifest.id, schemaVersion: manifest.schemaVersion)
            }
            let plan = try FlightRecordingCoding.decoder.decode(
                RecordedFlightPlanSnapshotDTO.self,
                from: Data(contentsOf: directory.appending(path: "flight-plan.json"))
            )
            guard plan.schemaVersion == RecordedFlightPlanSnapshotDTO.currentSchemaVersion else {
                throw FlightRecordingStoreError.unsupportedVersion(
                    id: manifest.id,
                    schemaVersion: plan.schemaVersion
                )
            }
            let eventData = try Data(contentsOf: directory.appending(path: "events.ndjson"))
            let events = try eventData.split(separator: 0x0A).map { line in
                try FlightRecordingCoding.decoder.decode(
                    RecordedFlightEventEnvelopeDTO.self,
                    from: Data(line)
                ).domain()
            }
            let containsAmendment = events.contains {
                switch $0.payload {
                case .pendingRouteAmendmentConfirmed, .pendingRouteAmendmentReplaced, .pendingRouteAmendmentCancelled: true
                default: false
                }
            }
            guard events.map(\.sequence) == Array(0..<UInt64(events.count)),
                  !containsAmendment || manifest.schemaVersion >= 4 else {
                throw FlightRecordingStoreError.corruptPackage(id: manifest.id)
            }
            _ = try RouteBoundaryJournalProjection(
                recordingID: manifest.id, events: events, schemaVersion: manifest.schemaVersion,
                originalLegIDs: plan.domain.legIDs
            )
            var trackSegments = try readTrackSegments(recordingID: manifest.id, directory: directory)
            let corrections = events.compactMap { event -> FlightCompletionRecord? in
                if case .flightCompletion(let record) = event.payload, record.action == .continueFlight { return record }
                return nil
            }
            guard corrections.isEmpty || manifest.schemaVersion >= 8 else {
                throw FlightRecordingStoreError.corruptPackage(id: manifest.id)
            }
            for correction in corrections {
                if let segmentID = correction.captureSegmentID, !trackSegments.contains(where: { $0.id == segmentID }) {
                    trackSegments.append(.init(id: segmentID, samples: []))
                }
            }
            let gpsCoverage: GPSCoverageState = trackSegments.isEmpty
                ? .unavailable
                : (trackSegments.count == 1 && corrections.isEmpty ? .available : .partial)
            let restoredPhysicalState = events.reversed().compactMap { event -> PhysicalFlightState? in
                switch event.payload {
                case .physicalStateChanged(_, let to), .physicalStateCorrected(_, _, let to): to
                default: nil
                }
            }.first
            let hasCompletion = events.contains { if case .flightCompletion = $0.payload { return true }; return false }
            guard !hasCompletion || manifest.schemaVersion >= 7 else {
                throw FlightRecordingStoreError.corruptPackage(id: manifest.id)
            }
            var restoredRecording = try manifest.domain(
                    snapshot: plan.domain,
                    physicalState: restoredPhysicalState,
                    navigationState: events.contains { $0.payload == .navigationCompleted }
                        ? .complete
                        : nil,
                    gpsCoverage: gpsCoverage,
                    nextEventSequence: UInt64(events.count), ignoreClosure: hasCompletion
                )
            for (index, event) in events.enumerated() {
                if case .flightCompletion(let record) = event.payload {
                    let before = restoredRecording.restoring(navigationState: restoredRecording.navigationState,
                                                             nextEventSequence: event.sequence)
                    let transaction = FlightCompletionTransaction(record: record, startedAt: before.startedAt)
                    try transaction.validate(in: .init(recording: before, events: Array(events.prefix(index))))
                    restoredRecording = try record.applying(to: before, elapsed: event.elapsed)
                } else if hasCompletion, restoredRecording.closure != nil {
                    throw FlightRecordingStoreError.corruptPackage(id: manifest.id)
                } else if case .recordingClosed(let outcome, let cause) = event.payload, hasCompletion {
                    // Recovery can close a continued recording through the legacy
                    // closure journal. Replay it as well as completion transactions.
                    restoredRecording = restoredRecording.restoring(closure: .init(
                        outcome: outcome, cause: cause, closedAt: event.occurredAt,
                        elapsed: event.elapsed,
                        landingEvidenceAvailable: cause == .automatic &&
                            (restoredRecording.physicalState == .stopped || restoredRecording.physicalState == .landedAwaitingStop)
                    ))
                }
            }
            restoredRecording = restoredRecording.restoring(navigationState: restoredRecording.navigationState,
                                                             nextEventSequence: UInt64(events.count))
            if !hasCompletion, restoredRecording.closure == nil, let legacyClosure = manifest.closure?.domain {
                restoredRecording = restoredRecording.restoring(closure: legacyClosure)
            }
            if let correction = corrections.last {
                let subsequentState = events.reversed().compactMap { event -> PhysicalFlightState? in
                    guard event.sequence > correction.expectedSequence else { return nil }
                    switch event.payload {
                    case .physicalStateChanged(_, let to), .physicalStateCorrected(_, _, let to): return to
                    default: return nil
                    }
                }.first ?? .unavailable
                restoredRecording = restoredRecording.restoring(physicalState: subsequentState,
                    nextEventSequence: UInt64(events.count)).restoring(gpsCoverage: .partial)
            }
            if hasCompletion {
                // Readers may encounter a journal installed by a call that failed
                // before its directory barrier. Establish durability before projecting
                // success through the library, export or recovery readers.
                try synchronizeDirectory(directory)
            }
            let snapshot = FlightRecordingReadSnapshot(
                recording: restoredRecording,
                events: events,
                trackSegments: trackSegments,
                approximateSizeBytes: approximatePackageSize(at: directory),
                detectorPolicy: manifest.detectorPolicy
            )
            let summaryURL = directory.appending(path: "summary.json")
            let summary: FlightRecordingEvidenceSummary
            if let data = try? Data(contentsOf: summaryURL),
               let cached = try? FlightRecordingCoding.decoder.decode(
                   FlightRecordingEvidenceSummary.self,
                   from: data
               ) {
                summary = cached
            } else {
                summary = FlightRecordingSummaryProjector().project(snapshot: snapshot)
                try? replaceSummary(summary, at: summaryURL, directory: directory)
            }
            return FlightRecordingReadSnapshot(
                recording: snapshot.recording,
                events: snapshot.events,
                trackSegments: snapshot.trackSegments,
                approximateSizeBytes: approximatePackageSize(at: directory),
                evidenceSummary: summary,
                detectorPolicy: snapshot.detectorPolicy
            )
        } catch let error as FlightRecordingStoreError {
            throw error
        } catch {
            throw FlightRecordingStoreError.corruptPackage(id: expectedID)
        }
    }

    private func packageDirectory(id: UUID) -> URL {
        rootDirectory.appending(path: id.uuidString.lowercased(), directoryHint: .isDirectory)
    }

    private func trackFile(recordingID: UUID, segmentID: UUID, root: URL? = nil) -> URL {
        (root ?? packageDirectory(id: recordingID))
            .appending(path: "track", directoryHint: .isDirectory)
            .appending(path: "\(segmentID.uuidString.lowercased()).ndjson")
    }

    private func readTrackSegments(recordingID: UUID, directory: URL) throws -> [RecordedTrackSegment] {
        let trackDirectory = directory.appending(path: "track", directoryHint: .isDirectory)
        guard fileManager.fileExists(atPath: trackDirectory.path) else { return [] }
        let files = try fileManager.contentsOfDirectory(at: trackDirectory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "ndjson" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        return try files.compactMap { file in
            guard let segmentID = UUID(uuidString: file.deletingPathExtension().lastPathComponent) else {
                throw FlightRecordingStoreError.corruptPackage(id: recordingID)
            }
            let data = try Data(contentsOf: file)
            let lines = data.split(separator: 0x0A, omittingEmptySubsequences: false)
            var samples: [RecordedTrackSample] = []
            for (index, line) in lines.enumerated() where !line.isEmpty {
                do {
                    let batch = try FlightRecordingCoding.decoder.decode(
                        RecordedTrackBatchEnvelopeDTO.self,
                        from: Data(line)
                    ).domain()
                    guard batch.recordingID == recordingID, batch.segmentID == segmentID else {
                        throw FlightRecordingStoreError.corruptPackage(id: recordingID)
                    }
                    samples.append(contentsOf: batch.samples)
                } catch where index == lines.indices.last {
                    break
                }
            }
            return RecordedTrackSegment(id: segmentID, samples: samples)
        }
    }

    private func approximatePackageSize(at directory: URL) -> Int64? {
        guard let enumerator = fileManager.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }
        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(
                forKeys: [.isRegularFileKey, .fileSizeKey]
            ),
            values.isRegularFile == true,
            let fileSize = values.fileSize else { continue }
            total += Int64(fileSize)
        }
        return total
    }

    private func acquireWriter(in directory: URL, recordingID: UUID?) throws -> Int32 {
        let lock = directory.appending(path: ".journal.lock")
        var descriptor: Int32
        repeat {
            descriptor = Darwin.open(lock.path, O_CREAT | O_RDWR | O_EXLOCK, S_IRUSR | S_IWUSR)
        } while descriptor < 0 && errno == EINTR
        guard descriptor >= 0 else { throw FlightRecordingStoreError.operationFailed(id: recordingID) }
        return descriptor
    }

    private func renameFile(_ source: URL, to destination: URL) throws {
        guard Darwin.rename(source.path, destination.path) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
    }

    private func writeAndSynchronize(_ data: Data, to url: URL) throws {
        try data.write(to: url)
        let handle = try FileHandle(forWritingTo: url)
        try handle.synchronize()
        try handle.close()
    }

    private func replaceSummary(
        _ summary: FlightRecordingEvidenceSummary,
        at destination: URL,
        directory: URL
    ) throws {
        let temporary = directory.appending(path: ".summary-\(UUID().uuidString).tmp")
        try writeAndSynchronize(FlightRecordingCoding.encoder.encode(summary), to: temporary)
        if fileManager.fileExists(atPath: destination.path) {
            _ = try fileManager.replaceItemAt(destination, withItemAt: temporary)
        } else {
            try fileManager.moveItem(at: temporary, to: destination)
        }
        try synchronizeDirectory(directory)
    }

    private func synchronizeDirectory(_ url: URL) throws {
        let descriptor = open(url.path, O_RDONLY)
        guard descriptor >= 0 else { throw CocoaError(.fileWriteUnknown) }
        defer { Darwin.close(descriptor) }
        guard fsync(descriptor) == 0 else { throw CocoaError(.fileWriteUnknown) }
    }
}
