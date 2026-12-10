import Foundation
import Testing
import Synchronization
@testable import NavigationFlight

#if DEBUG && targetEnvironment(simulator)
@Suite("Position Check navigation fixtures")
struct PositionCheckNavigationFixtureTests {
    @Test("Unrequested fixture preserves ordinary launch configuration")
    func ordinaryLaunch() throws {
        #expect(try PositionCheckNavigationFixture.parse([:]) == nil)
    }

    @Test("Explicit malformed configuration never falls back", arguments: ["", "bogus", "on-track"])
    func malformedConfiguration(_ name: String) {
        #expect(throws: (any Error).self) {
            try PositionCheckNavigationFixture.parse(["NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE": name])
        }
    }

    @Test("Fresh identity isolates every launch while preserving exact source plan")
    func launchIsolation() throws {
        let data = try planData()
        let environment = ["NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE": "on-track",
                           "NAVIGATION_FLIGHT_UI_TEST_PLAN": data.base64EncodedString()]
        let a = try #require(try PositionCheckNavigationFixture.parse(environment))
        let b = try #require(try PositionCheckNavigationFixture.parse(environment))
        #expect(a.environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] != b.environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"])
        #expect(a.environment["NAVIGATION_FLIGHT_UI_TEST_PLAN"] == data.base64EncodedString())
        #expect(a.plan == (try FPLNavDecoder().decode(data)))
        var changedPlan = environment
        changedPlan["NAVIGATION_FLIGHT_UI_TEST_PLAN"] = (data + Data([0x20])).base64EncodedString()
        #expect(throws: PositionCheckNavigationFixture.Failure.invalidPlan) {
            try PositionCheckNavigationFixture.parse(changedPlan)
        }
        var conflict = environment
        conflict["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = "ordinary-data"
        #expect(throws: PositionCheckNavigationFixture.Failure.conflictingConfiguration) {
            try PositionCheckNavigationFixture.parse(conflict)
        }
    }

    @Test("Evidence samples exercise real quality and guidance decisions")
    func markerEvidenceSamples() throws {
        let leg = try #require(try FPLNavDecoder().decode(planData()).legs.first)
        func source(_ sample: PositionCheckNavigationSource.EvidenceSample) -> PositionCheckNavigationSource {
            PositionCheckNavigationSource(scenario: .offTrackVisible,
                start: leg.departure.position, end: leg.arrival.position, evidenceSample: sample)
        }
        let unknown = source(.unknownCourse).sample(at: 0)
        #expect(PositionCheckProjection(sample: unknown).trueCourseDegrees == nil)
        #expect(PositionCheckQualityPolicy().classify(unknown, receivedAt: unknown.observedAt,
            lastAcceptedObservation: nil).position == .eligible)
        let passed = source(.noIntercept).sample(at: 0)
        #expect(ActiveLegRecoveryCalculator().calculate(sample: passed, legStart: leg.departure.position,
            legEnd: leg.arrival.position, importedMagneticCourseDegrees: 196) == .unavailable(.activeLegPassed))
        let turning = source(.turning)
        #expect([0.0, 2, 4, 6].map { turning.sample(at: $0).trueCourseDegrees } == [0, 90, 180, 270])
    }

    @Test("Repeated midleg samples stay fresh, move consistently and classify On track")
    func replayGeometry() throws {
        let plan = try FPLNavDecoder().decode(planData())
        let leg = try #require(plan.legs.first)
        for scenario in PositionCheckNavigationScenario.allCases {
            let source = PositionCheckNavigationSource(scenario: scenario,
                start: leg.departure.position, end: leg.arrival.position,
                wallOrigin: Date(timeIntervalSince1970: 1_000))
            for second in 0..<181 {
                let sample = source.sample(at: Double(second))
                let next = source.sample(at: Double(second + 1))
                #expect(sample.observedAt == Date(timeIntervalSince1970: 1_000 + Double(second)))
                #expect(PositionCheckNavigationSource.distance(sample.coordinate, next.coordinate) > 19)
                #expect(PositionCheckNavigationSource.distance(sample.coordinate, next.coordinate) < 21)
                #expect(PositionCheckQualityPolicy().classify(sample, receivedAt: sample.observedAt,
                    lastAcceptedObservation: nil).position == .eligible)
                let outcome = ActiveLegRecoveryCalculator().calculate(sample: sample,
                    legStart: leg.departure.position, legEnd: leg.arrival.position, importedMagneticCourseDegrees: 196)
                if scenario == .onTrack {
                    #expect(outcome == .onTrack)
                } else {
                    #expect(outcome != .onTrack)
                    let angularDistance = PositionCheckNavigationSource.distance(leg.departure.position, sample.coordinate) / 6_371_000
                    let bearingDifference = (PositionCheckNavigationSource.bearing(from: leg.departure.position, to: sample.coordinate)
                        - PositionCheckNavigationSource.bearing(from: leg.departure.position, to: leg.arrival.position)) * .pi / 180
                    let crossTrackMeters = abs(asin(sin(angularDistance) * sin(bearingDifference)) * 6_371_000)
                    #expect(crossTrackMeters > 1_000)
                    let onLeg = PositionCheckNavigationSource(scenario: .onTrack,
                        start: leg.departure.position, end: leg.arrival.position).sample(at: Double(second))
                    #expect(abs(PositionCheckNavigationSource.distance(sample.coordinate, onLeg.coordinate)
                        - scenario.lateralOffsetMeters) < 0.01)
                }
            }
        }
    }

    @Test("Stream repeats beyond disclosure windows with injected clock and cancels producer")
    func streamLifetime() async throws {
        let clock = ReplayTestClock()
        let source = PositionCheckNavigationSource(scenario: .onTrack,
            start: .init(latitudeDegrees: 32.21, longitudeDegrees: 34.807),
            end: .init(latitudeDegrees: 32.11, longitudeDegrees: 34.762),
            wallOrigin: Date(timeIntervalSince1970: 1_000), elapsed: { clock.seconds },
            sleep: { duration in try await clock.sleep(duration) })
        let consumer = Task {
            var count = 0
            for try await event in source.updates() {
                guard case .sample(let sample, let receipt) = event else { continue }
                #expect(sample.observedAt == receipt)
                count += 1
                if count == 75 { break }
                clock.advance()
            }
            return count
        }
        #expect(try await consumer.value == 75)
        await clock.waitForCancellation()
        #expect(clock.seconds == 74)
    }

    @Test("A slow consumer receives the newest fix instead of an accumulated backlog")
    func boundedBuffer() async throws {
        struct ReplayFinished: Error {}
        let clock = ReplayTestClock()
        let (finished, signal) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let source = PositionCheckNavigationSource(scenario: .onTrack,
            start: .init(latitudeDegrees: 32.21, longitudeDegrees: 34.807),
            end: .init(latitudeDegrees: 32.11, longitudeDegrees: 34.762),
            wallOrigin: Date(timeIntervalSince1970: 1_000), elapsed: { clock.seconds },
            sleep: { duration in
                #expect(duration == .seconds(1))
                if clock.seconds == 99 {
                    signal.yield(())
                    signal.finish()
                    throw ReplayFinished()
                }
                clock.advance()
            })
        let stream = source.updates()
        for await _ in finished { break }
        var iterator = stream.makeAsyncIterator()
        let event = try #require(try await iterator.next())
        guard case .sample(let sample, _) = event else {
            Issue.record("Expected a location fix")
            return
        }
        #expect(sample.observedAt == Date(timeIntervalSince1970: 1_099))
        await #expect(throws: ReplayFinished.self) { try await iterator.next() }
    }

    private func planData() throws -> Data {
        let bundle = Bundle(for: NavigationFixtureLocator.self)
        let url = try #require(bundle.url(forResource: "llhz-llib-via-jerusalem-v7", withExtension: "fplnav",
            subdirectory: "Fixtures/FPLNav/V7/Official")
            ?? bundle.url(forResource: "llhz-llib-via-jerusalem-v7", withExtension: "fplnav"))
        return try Data(contentsOf: url)
    }
}

private final class NavigationFixtureLocator: NSObject {}

// A lock protects synchronous elapsed reads; async gates avoid wall-clock sleeps.
private nonisolated final class ReplayTestClock: Sendable {
    private struct State: Sendable {
        var seconds: Double = 0
        var permits = 0
        var tick: CheckedContinuation<Void, Error>?
        var cancelled = false
        var cancellationWaiter: CheckedContinuation<Void, Never>?
    }
    private let state = Synchronization.Mutex(State())
    var seconds: Double { state.withLock { $0.seconds } }

    func advance() {
        let tick = state.withLock { value in
            value.seconds += 1
            let tick = value.tick
            value.tick = nil
            if tick == nil { value.permits += 1 }
            return tick
        }
        tick?.resume()
    }

    func sleep(_ duration: Duration) async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                state.withLock { value in
                    if value.cancelled { continuation.resume(throwing: CancellationError()) }
                    else if value.permits > 0 {
                        value.permits -= 1
                        continuation.resume()
                    } else { value.tick = continuation }
                }
            }
        } onCancel: {
            let pending = self.state.withLock { value in
                value.cancelled = true
                let result = (value.tick, value.cancellationWaiter)
                value.tick = nil
                value.cancellationWaiter = nil
                return result
            }
            pending.0?.resume(throwing: CancellationError())
            pending.1?.resume()
        }
    }

    func waitForCancellation() async {
        await withCheckedContinuation { continuation in
            state.withLock { value in
                if value.cancelled { continuation.resume() }
                else { value.cancellationWaiter = continuation }
            }
        }
    }
}
#endif
