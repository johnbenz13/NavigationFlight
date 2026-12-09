import Foundation
#if DEBUG && targetEnvironment(simulator)
import CryptoKit
#endif

/// Resolves fixture configuration before any store or live location source is constructed.
nonisolated enum NavigationFlightLaunch {
    static var environment: [String: String] {
#if DEBUG && targetEnvironment(simulator)
        if let fixture = PositionCheckNavigationFixture.current {
            return fixture.environment
        }
#endif
        return ProcessInfo.processInfo.environment
    }
}

#if DEBUG && targetEnvironment(simulator)
nonisolated struct PositionCheckNavigationFixture {
    enum Failure: Error { case invalidScenario, invalidPlan, conflictingConfiguration }

    static let current: Self? = {
        do { return try Self.parse(ProcessInfo.processInfo.environment) }
        catch { preconditionFailure("Position Check navigation fixture configuration failed: \(error)") }
    }()

    let scenario: PositionCheckNavigationScenario
    let plan: FlightPlan
    let environment: [String: String]

    static func parse(_ environment: [String: String], launchID: UUID = UUID()) throws -> Self? {
        guard let name = environment["NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE"] else { return nil }
        guard let scenario = PositionCheckNavigationScenario(rawValue: name) else { throw Failure.invalidScenario }
        // A requested fixture may never inherit another test's storage or source configuration.
        guard environment["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] == nil,
              environment["NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_STATE"] == nil else {
            throw Failure.conflictingConfiguration
        }
        guard let encoded = environment["NAVIGATION_FLIGHT_UI_TEST_PLAN"],
              let data = Data(base64Encoded: encoded),
              SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined()
                == "87eded11437736e5efbe434b56e66e441174df29946be621f72ded8ae1069e89",
              let plan = try? FPLNavDecoder().decode(data),
              plan.id.uuidString.lowercased() == "9c6ef812-089a-4d97-8fa4-8d67b134d893",
              let leg = plan.legs.first,
              leg.departure.reportingPointReference?.catalogID == "sfaim",
              leg.arrival.reportingPointReference?.catalogID == "ridng" else {
            throw Failure.invalidPlan
        }
        var isolated = environment
        isolated["NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID"] = "position-check-\(launchID.uuidString)"
        return Self(scenario: scenario, plan: plan, environment: isolated)
    }
}
#endif
