import CoreLocation
import Foundation

struct CockpitPresentationData: Equatable, Sendable {
    struct PlannedReference: Identifiable, Equatable, Sendable {
        let id: UUID
        let endpointName: String
        let station: String
        let frequencyMHz: Double
        let magneticRadialFromDegrees: Double
        let slantRangeNauticalMiles: Double
        let source: PlannedVORDMESource
    }

    struct Frequency: Identifiable, Equatable, Sendable {
        let id: String
        let phase: FlightPhase
        let role: String?
        let service: String
        let frequencyMHz: Double
        let source: PlannedFrequencySource
    }

    struct DisplayFrequency: Identifiable, Equatable, Sendable {
        let id: String
        let phases: [FlightPhase]
        let service: String
        let serviceType: String
        let frequencyMHz: Double
        let source: PlannedFrequencySource
    }

    struct RouteEvent: Identifiable, Equatable, Sendable {
        let id: UUID
        let entityIDs: [UUID]
        let kinds: [PlannedNavigationAnnotationKind]
        let normalizedX: Double
        let normalizedY: Double
        let position: WGS84Coordinate
        let timeFromLegStartSeconds: Int
        let title: String
        let detail: String
    }

    let planTitle: String
    let legPosition: String
    let origin: String
    let destination: String
    let originNormalizedX: Double
    let originNormalizedY: Double
    let destinationNormalizedX: Double
    let destinationNormalizedY: Double
    let originCrossingAltitudeFeet: Double
    let destinationCrossingAltitudeFeet: Double
    let magneticCourseDegrees: Double
    let magneticHeadingDegrees: Double?
    let distanceNauticalMiles: Double
    let groundSpeedKnots: Double
    let legDurationSeconds: Int
    let cumulativeDurationSeconds: Int
    let initialAltitudeFeetMsl: Double
    let mode: NavigationMode
    let supportsWindMode: Bool
    let references: [PlannedReference]
    let frequencies: [FlightPhase: [Frequency]]
    let displayFrequencies: [DisplayFrequency]
    let frequencyPlan: CockpitFrequencyPlan
    let routeEvents: [RouteEvent]
}

struct CockpitFrequencyPlan: Equatable, Sendable {
    struct Entry: Identifiable, Equatable, Sendable {
        enum Sequence: Equatable, Sendable {
            case now
            case next
            case later
        }

        enum Kind: Equatable, Sendable {
            case communication
            case navigationAid
        }

        let id: String
        let sequence: Sequence
        let kind: Kind
        let service: String
        let role: String?
        let frequencyMHz: Double
        let association: String
    }

    let entries: [Entry]

    var immediateEntries: [Entry] {
        Array(entries.prefix(2))
    }
}

enum CockpitPresentationError: Error, Equatable, Sendable {
    case unavailablePlannedNavigation
    case invalidLegIndex(Int)
    case unavailableWindMode
    case missingSourceLeg(UUID)
}

struct NextLegPreparation: Equatable, Sendable {
    enum Direction: Equatable, Sendable {
        case heading(Double)
        case course(Double)
    }

    struct FrequencyChange: Equatable, Sendable {
        let service: String
        let frequencyMHz: Double
    }

    let legID: UUID
    let legIndex: Int
    let originPosition: WGS84Coordinate
    let destinationPosition: WGS84Coordinate
    let origin: String
    let destination: String
    let direction: Direction
    let initialAltitudeFeetMsl: Double
    let plannedDurationSeconds: Int
    let immediateAltitudeFeetMsl: Double?
    let immediateFrequencyChange: FrequencyChange?
}

struct PreviousLegSummary: Equatable, Sendable {
    struct Target: Identifiable, Equatable, Sendable {
        enum Outcome: Equatable, Sendable {
            case reached(actualETASeconds: Int, differenceSeconds: Int)
            case passedWithoutReport
        }

        let id: NavigationTimingTargetKey
        let name: String
        let plannedETASeconds: Int
        let revisedETACommits: [Int]
        let referenceETADisclosures: [Int]
        let outcome: Outcome
    }

    struct HeadingHistory: Equatable, Sendable {
        let baselineDegrees: Int
        let baselineLabel: String
        let commits: [Int]
        let operationalDegrees: Int
    }

    struct VORDME: Equatable, Sendable {
        let station: String
        let magneticRadialFromDegrees: Double
        let slantRangeNauticalMiles: Double
    }

    let legIndex: Int
    let origin: String
    let destination: String
    let plannedDurationSeconds: Int
    let revisedETASeconds: Int?
    let actualDurationSeconds: Int
    let deltaSeconds: Int
    let magneticHeadingDegrees: Double?
    let magneticCourseDegrees: Double
    let vorDme: VORDME?
    let targets: [Target]
    let headingHistory: HeadingHistory
}

struct LegStartChecklistTemplate: Equatable, Sendable {
    enum LayoutDirection: Equatable, Sendable {
        case leftToRight
        case rightToLeft
    }

    struct Section: Identifiable, Equatable, Sendable {
        let id: String
        let title: String?
        let items: [Item]
    }

    struct Item: Identifiable, Equatable, Sendable {
        enum Kind: String, CaseIterable, Equatable, Sendable {
            case timer
            case direction
            case altitude
            case speedAndEngine
            case reporting
        }

        var id: String { kind.rawValue }
        let kind: Kind
        let title: String
        let instruction: String?
        let staticLines: [String]
    }

    let id: String
    let featureTitle: String
    let displayName: String
    let collapsedTitle: String
    let layoutDirection: LayoutDirection
    let sections: [Section]

    static let tzeKivunRevision1 = LegStartChecklistTemplate(
        id: "tze-kivun-gamad",
        featureTitle: "LEG START CHECKLIST",
        displayName: "צא כיוון",
        collapsedTitle: "צא כיוון · גמ״ד",
        layoutDirection: .rightToLeft,
        sections: [
            Section(
                id: "leg-start",
                title: nil,
                items: [
                    Item(kind: .timer, title: "TIMER", instruction: nil, staticLines: []),
                    Item(
                        kind: .direction,
                        title: "HEADING",
                        instruction: "Check magnetic compass",
                        staticLines: []
                    )
                ]
            ),
            Section(
                id: "gamad",
                title: "גמ״ד",
                items: [
                    Item(kind: .altitude, title: "גובה", instruction: nil, staticLines: []),
                    Item(
                        kind: .speedAndEngine,
                        title: "מהירות ומנוע",
                        instruction: nil,
                        staticLines: [
                            "Oil pressure",
                            "Oil temperature",
                            "Amperage · Suction · Fuel"
                        ]
                    ),
                    Item(
                        kind: .reporting,
                        title: "דיווח",
                        instruction: "מה הדיווח הבא?",
                        staticLines: []
                    )
                ]
            )
        ]
    )

    static let establishHeadingRevision1 = LegStartChecklistTemplate(
        id: "establish-heading-cruise-check",
        featureTitle: "SELECTED TEMPLATE",
        displayName: "Establish Heading",
        collapsedTitle: "Establish Heading · Cruise Check",
        layoutDirection: .leftToRight,
        sections: [
            Section(
                id: "leg-start",
                title: nil,
                items: [
                    Item(kind: .timer, title: "TIMER", instruction: nil, staticLines: []),
                    Item(
                        kind: .direction,
                        title: "HEADING",
                        instruction: "Check magnetic compass",
                        staticLines: []
                    )
                ]
            ),
            Section(
                id: "cruise-check",
                title: "CRUISE CHECK",
                items: [
                    Item(kind: .altitude, title: "ALTITUDE", instruction: nil, staticLines: []),
                    Item(
                        kind: .speedAndEngine,
                        title: "AIRSPEED & ENGINE",
                        instruction: nil,
                        staticLines: [
                            "Oil pressure",
                            "Oil temperature",
                            "Amperage · Suction · Fuel"
                        ]
                    ),
                    Item(
                        kind: .reporting,
                        title: "REPORTING",
                        instruction: "What is the next report?",
                        staticLines: []
                    )
                ]
            )
        ]
    )

    static let tzeKivun = tzeKivunRevision1
    static let establishHeading = establishHeadingRevision1

    static let bundled: [LegStartChecklistTemplate] = [.tzeKivun, .establishHeading]

    func item(_ kind: Item.Kind) -> Item? {
        sections.lazy.flatMap(\.items).first { $0.kind == kind }
    }

    var cruiseSection: Section? {
        sections.first { $0.id != "leg-start" }
    }

    func validated() throws -> LegStartChecklistTemplate {
        guard !id.isEmpty, !displayName.isEmpty, !sections.isEmpty else {
            throw LegStartChecklistTemplateError.invalidStructure
        }
        let items = sections.flatMap(\.items)
        guard Set(items.map(\.kind)).count == items.count,
              Set(items.map(\.kind)) == Set(Item.Kind.allCases),
              items.allSatisfy({ !$0.title.isEmpty }) else {
            throw LegStartChecklistTemplateError.invalidStructure
        }
        return self
    }
}

enum LegStartChecklistTemplateError: Error, Equatable, Sendable {
    case invalidStructure
}

struct LegStartChecklistPresentation: Equatable, Sendable {
    enum Direction: Equatable, Sendable {
        case heading(Double)
        case course(Double)
    }

    let legID: UUID
    let template: LegStartChecklistTemplate
    let direction: Direction
    let plannedAltitudeFeetMsl: Double
    /// The current v7 contract does not identify any saved value as planned IAS.
    let plannedIndicatedAirspeedKnots: Double?
}

struct PositionCheckPresentation: Equatable, Sendable {
    enum Recovery: Equatable, Sendable {
        case onTrack
        case guidance(course: String, time: String, distance: String)
        case positionOnly
        case noSensibleIntercept(String)
        case extremeDisplacement
    }
    enum Status: Equatable, Sendable {
        case ready
        case acquiring
        case unavailable
        case permissionRequired
        case requesting
        case active
        case signalLost
    }

    let status: Status
    let statusLabel: String
    let title: String
    let detail: String
    let explanation: String
    let remedy: String
    let systemImage: String
    let isHoldEligible: Bool
    var disclosedPosition: PositionCheckProjection? = nil
    var recovery: Recovery? = nil
    var remainingSeconds: Int? = nil

    var accessibilityLabel: String {
        let statusText = switch status {
        case .ready: "Ready"
        case .acquiring, .requesting: "Acquiring"
        case .unavailable: "Unavailable"
        case .permissionRequired: "Permission Required"
        case .active: "Active"
        case .signalLost: "GPS Lost"
        }
        return "Position Check, \(statusText)"
    }

    var accessibilityValue: String {
        detail.components(separatedBy: " · ").first ?? detail
    }

    var accessibilityHint: String {
        switch status {
        case .ready:
            "\(remedy). Starts a temporary GPS disclosure."
        case .acquiring:
            "GPS information remains hidden until a deliberate hold is accepted."
        case .requesting:
            "Cancels GPS acquisition without disclosing position."
        case .active:
            "Ends the temporary GPS disclosure."
        case .unavailable, .permissionRequired, .signalLost:
            remedy
        }
    }
}

struct CockpitPresentationAdapter: Sendable {
    func makeFrequencyPlan(
        frequencies: [FlightPhase: [CockpitPresentationData.Frequency]],
        references: [CockpitPresentationData.PlannedReference]
    ) -> CockpitFrequencyPlan {
        let orderedFrequencies = FlightPhase.allCases
            .flatMap { frequencies[$0] ?? [] }
            .reduce(into: [CockpitPresentationData.Frequency]()) { result, frequency in
                guard frequency.source == .vorDme,
                      let duplicateIndex = result.firstIndex(where: {
                          $0.source == .vorDme &&
                          $0.service == frequency.service &&
                          $0.frequencyMHz == frequency.frequencyMHz
                      }) else {
                    result.append(frequency)
                    return
                }
                result[duplicateIndex] = frequency
            }
        let entries = orderedFrequencies.enumerated().map { index, frequency in
            let reference = references.last {
                $0.station == frequency.service && $0.frequencyMHz == frequency.frequencyMHz
            }
            return CockpitFrequencyPlan.Entry(
                id: frequency.id,
                sequence: index == 0 ? .now : (index == 1 ? .next : .later),
                kind: frequency.source == .vorDme ? .navigationAid : .communication,
                service: frequency.service,
                role: frequency.role,
                frequencyMHz: frequency.frequencyMHz,
                association: reference?.endpointName ?? Self.phaseName(frequency.phase)
            )
        }
        return CockpitFrequencyPlan(entries: entries)
    }

    private static func phaseName(_ phase: FlightPhase) -> String {
        switch phase {
        case .departure: "Departure"
        case .enRoute: "En route"
        case .arrival: "Arrival"
        }
    }

    func makePositionCheckPresentation(
        for availability: LocationAvailability,
        state: PositionCheckState,
        remainingSeconds: Int?,
        recoveryOutcome: ActiveLegRecoveryOutcome? = nil
    ) -> PositionCheckPresentation {
        switch state {
        case .acquiring:
            return PositionCheckPresentation(
                status: .requesting,
                statusLabel: "ACQUIRING",
                title: "Acquiring GPS…",
                detail: "Disclosure timer has not started",
                explanation: "Waiting up to ten seconds for a usable GPS position.",
                remedy: "Cancel",
                systemImage: "location.circle",
                isHoldEligible: true
            )
        case .active(let session):
            guard case .ready = availability else {
                return PositionCheckPresentation(
                    status: .active,
                    statusLabel: "ACTIVE",
                    title: "Position Check · \(remainingSeconds ?? 10)s",
                    detail: "GPS signal lost",
                    explanation: "GPS signal lost; stale overlays were cleared.",
                    remedy: "Tap to end",
                    systemImage: "location.slash",
                    isHoldEligible: true
                )
            }
            return PositionCheckPresentation(
                status: .active,
                statusLabel: "ACTIVE",
                title: "Position Check · \(remainingSeconds ?? 10)s",
                detail: "Tap to end",
                explanation: "Position is temporarily visible.",
                remedy: "Tap to end",
                systemImage: "location.fill",
                isHoldEligible: true,
                disclosedPosition: session.projection,
                recovery: makeRecoveryPresentation(recoveryOutcome),
                remainingSeconds: remainingSeconds
            )
        case .transientFailure(let failure):
            switch failure {
            case .signalLost:
                return PositionCheckPresentation(
                    status: .signalLost,
                    statusLabel: "GPS LOST",
                    title: "GPS signal lost",
                    detail: "Position and guidance cleared; cockpit context restored",
                    explanation: "The app never shows a stale GPS position.",
                    remedy: "Dismiss",
                    systemImage: "location.slash",
                    isHoldEligible: false
                )
            case .acquisitionTimedOut:
                return PositionCheckPresentation(
                    status: .unavailable,
                    statusLabel: "UNAVAILABLE",
                    title: "Position Check",
                    detail: "GPS acquisition timed out",
                    explanation: "No usable GPS position arrived within ten seconds.",
                    remedy: "Hold again when needed",
                    systemImage: "location.slash",
                    isHoldEligible: true
                )
            case .servicesDisabled:
                return makePositionCheckPresentation(for: .unavailable(.servicesDisabled))
            case .staleFix:
                return makePositionCheckPresentation(for: .unavailable(.stale))
            case .poorAccuracy:
                return makePositionCheckPresentation(for: .unavailable(.insufficientAccuracy))
            case .sourceFailure:
                return makePositionCheckPresentation(for: .unavailable(.sourceFailure))
            case .permissionRevoked(let reason):
                return makePositionCheckPresentation(for: .permissionRequired(reason))
            }
        case .idle:
            return makePositionCheckPresentation(for: availability)
        }
    }

    func makeRecoveryPresentation(_ outcome: ActiveLegRecoveryOutcome?) -> PositionCheckPresentation.Recovery? {
        switch outcome {
        case .onTrack:
            return .onTrack
        case .guidance(let guidance):
            let roundedCourse = Int(guidance.magneticCourseDegrees.rounded()) % 360
            let course = String(format: "%03d", roundedCourse)
            let seconds = Int((guidance.rejoinTimeSeconds / 10).rounded() * 10)
            return .guidance(
                course: "\(course)°M",
                time: "~\(seconds / 60):\(String(format: "%02d", seconds % 60))",
                distance: "\(guidance.distanceNauticalMiles.formatted(.number.precision(.fractionLength(1)))) NM"
            )
        case .unavailable(.insufficientMovementQuality), .unavailable(.insufficientPositionQuality),
             .unavailable(.noActiveLeg):
            return .positionOnly
        case .unavailable(.activeLegPassed):
            return .noSensibleIntercept("Active leg passed — review flight plan")
        case .unavailable(.insufficientRemainingLeg):
            return .noSensibleIntercept("No sensible forward intercept remains")
        case .unavailable(.extremeDisplacement):
            return .extremeDisplacement
        case nil:
            return nil
        }
    }

    func makePositionCheckPresentation(
        for availability: LocationAvailability
    ) -> PositionCheckPresentation {
        switch availability {
        case .ready:
            return PositionCheckPresentation(
                status: .ready,
                statusLabel: "READY",
                title: "Position Check",
                detail: "GPS Ready · Hold 1 sec",
                explanation: "A recent, accurate GPS position is available.",
                remedy: "Hold for approximately one second",
                systemImage: "location.shield.fill",
                isHoldEligible: true
            )
        case .acquiring:
            return PositionCheckPresentation(
                status: .acquiring,
                statusLabel: "ACQUIRING",
                title: "Position Check",
                detail: "Acquiring GPS…",
                explanation: "Waiting for a recent, accurate GPS position.",
                remedy: "Continue navigating manually",
                systemImage: "location.circle",
                isHoldEligible: false
            )
        case .unavailable(let reason):
            return PositionCheckPresentation(
                status: .unavailable,
                statusLabel: "UNAVAILABLE",
                title: "Position Check",
                detail: "GPS unavailable · Signal or accuracy insufficient",
                explanation: unavailableExplanation(for: reason),
                remedy: "Try again",
                systemImage: "location.slash",
                isHoldEligible: false
            )
        case .permissionRequired(let reason):
            return PositionCheckPresentation(
                status: .permissionRequired,
                statusLabel: "PERMISSION REQUIRED",
                title: "Position Check",
                detail: "Location permission required; manual navigation remains available",
                explanation: permissionExplanation(for: reason),
                remedy: reason == .notDetermined ? "Allow Location" : "Open Settings",
                systemImage: "location.slash.fill",
                isHoldEligible: false
            )
        }
    }

    private func unavailableExplanation(for reason: LocationUnavailabilityReason) -> String {
        switch reason {
        case .servicesDisabled: "Location Services are disabled"
        case .signalLost: "GPS signal is temporarily unavailable"
        case .stale: "The latest GPS position is stale"
        case .invalidAccuracy: "GPS reported invalid accuracy"
        case .insufficientAccuracy: "GPS accuracy is insufficient"
        case .outOfOrder: "An older GPS position was ignored"
        case .sourceFailure: "GPS is unavailable"
        }
    }

    private func permissionExplanation(for reason: LocationPermissionReason) -> String {
        switch reason {
        case .notDetermined: "Allow While Using the App to prepare Position Check."
        case .denied: "Location permission was denied."
        case .restricted: "Location permission is restricted on this device."
        }
    }

    func makeLegStartChecklist(
        flightPlan: FlightPlan,
        flight: Flight,
        captured: LegStartChecklistCapture
    ) throws -> LegStartChecklistPresentation? {
        guard captured.selection != .none else { return nil }
        guard captured.definitionRevision == 1,
              flight.legIDs.indices.contains(flight.activeLegIndex),
              captured.legID == flight.legIDs[flight.activeLegIndex] else {
            throw LegStartChecklistTemplateError.invalidStructure
        }
        // Revision 1 is the bundled definition published before Settings. Future
        // revisions must retain this catalog rather than reinterpret recovered legs.
        return try makeLegStartChecklist(flightPlan: flightPlan, flight: flight,
            template: captured.selection == .establishHeading ? .establishHeadingRevision1 : .tzeKivunRevision1)
    }

    func makeLegStartChecklist(
        flightPlan sourcePlan: FlightPlan,
        flight: Flight,
        template: LegStartChecklistTemplate = .tzeKivun
    ) throws -> LegStartChecklistPresentation? {
        if flight.legState == .active, let leg = flight.amendmentLeg {
            let cues = try CockpitOperationalCueProjector().projectAmendment(flightPlan: sourcePlan, flight: flight)
            return LegStartChecklistPresentation(
                legID: leg.id, template: try template.validated(),
                direction: .heading(Double(leg.headingMagnetic)),
                plannedAltitudeFeetMsl: cues.currentAltitude.value, plannedIndicatedAirspeedKnots: nil
            )
        }
        let flightPlan = flight.retainedSourcePlan(sourcePlan)
        guard flight.legState == .active,
              let sourceIndex = flight.sourceLegIndex(at: flight.activeLegIndex),
              flightPlan.legs.indices.contains(sourceIndex),
              case .eligible(let plannedNavigation) = flightPlan.plannedNavigation,
              plannedNavigation.legs.indices.contains(sourceIndex) else { return nil }

        let resolvedLeg = plannedNavigation.legs[sourceIndex]
        let direction: LegStartChecklistPresentation.Direction
        switch flight.executionMode {
        case .wind:
            guard let wind = resolvedLeg.withWind else {
                throw CockpitPresentationError.unavailableWindMode
            }
            direction = .heading(wind.magneticHeading.value)
        case .noWind:
            direction = .course(resolvedLeg.magneticCourse.value)
        }

        return LegStartChecklistPresentation(
            legID: flightPlan.legs[sourceIndex].id,
            template: try template.validated(),
            direction: direction,
            plannedAltitudeFeetMsl: resolvedLeg.initialAltitudeMsl.value,
            plannedIndicatedAirspeedKnots: nil
        )
    }

    func makeNextLegPreparation(
        flightPlan sourcePlan: FlightPlan,
        flight: Flight
    ) throws -> NextLegPreparation? {
        guard let successor = OperationalLegSuccessor.project(flight) else { return nil }
        if case .replacement(let id, let index) = successor.reference,
           let amendment = flight.pendingRouteAmendment ?? flight.activatedRouteAmendment?.amendment,
           amendment.replacementLegs.indices.contains(index), amendment.replacementLegs[index].id == id {
            let leg = amendment.replacementLegs[index]
            let inheritedAltitude: Double
            if flight.amendmentLeg != nil {
                inheritedAltitude = try CockpitOperationalCueProjector()
                    .projectAmendment(flightPlan: sourcePlan, flight: flight).currentAltitude.value
            } else {
                // Project the scheduled boundary without reporting it or changing Flight.
                let boundary = (flight.legStartedAt ?? .distantPast)
                    .addingTimeInterval(Double(amendment.departurePlannedElapsedSeconds ?? 0))
                inheritedAltitude = try CockpitOperationalCueProjector()
                    .project(flightPlan: sourcePlan, flight: flight, at: boundary).currentAltitude.value
            }
            return NextLegPreparation(
                legID: leg.id, legIndex: successor.operationalIndex,
                originPosition: leg.from.position, destinationPosition: leg.to.position,
                origin: leg.from.name, destination: leg.to.name,
                direction: .heading(Double(leg.headingMagnetic)),
                initialAltitudeFeetMsl: leg.altitudeFeet ?? inheritedAltitude,
                plannedDurationSeconds: leg.durationSeconds, immediateAltitudeFeetMsl: leg.altitudeFeet,
                immediateFrequencyChange: leg.frequencyMHz.map {
                    .init(service: String(localized: "Amendment advisory"), frequencyMHz: $0)
                }
            )
        }
        guard case .source(_, let sourceIndex) = successor.reference else { return nil }
        let nextIndex = successor.operationalIndex
        let flightPlan = flight.retainedSourcePlan(sourcePlan)
        guard flightPlan.legs.indices.contains(sourceIndex) else { return nil }
        guard case .eligible(let plannedNavigation) = flightPlan.plannedNavigation,
              plannedNavigation.legs.indices.contains(sourceIndex) else {
            throw CockpitPresentationError.unavailablePlannedNavigation
        }

        let sourceLeg = flightPlan.legs[sourceIndex]
        let resolvedLeg = plannedNavigation.legs[sourceIndex]
        let direction: NextLegPreparation.Direction
        switch flight.executionMode {
        case .wind:
            guard let wind = resolvedLeg.withWind else {
                throw CockpitPresentationError.unavailableWindMode
            }
            direction = .heading(wind.magneticHeading.value)
        case .noWind:
            direction = .course(resolvedLeg.magneticCourse.value)
        }

        let immediateAltitude = flightPlan.altitudeChanges.first { change in
            guard change.legID == sourceLeg.id else { return false }
            return switch change.anchor {
            case .waypoint(let waypointID): waypointID == sourceLeg.departure.id
            case .legProgress(let progress): progress.fraction == 0
            case .identificationPoint: false
            }
        }?.targetAltitude.value
        let immediateFrequency = flightPlan.frequencyChanges.first {
            $0.legID == sourceLeg.id && $0.progress.fraction == 0
        }.map {
            NextLegPreparation.FrequencyChange(
                service: $0.service.name,
                frequencyMHz: $0.frequency.value
            )
        }
        let originalDurationSeconds: Int
        switch flight.executionMode {
        case .wind:
            originalDurationSeconds = resolvedLeg.withWind?.timing.durationSeconds
                ?? resolvedLeg.noWind.durationSeconds
        case .noWind:
            originalDurationSeconds = resolvedLeg.noWind.durationSeconds
        }

        let scheduledDeparture = flight.pendingRouteAmendment.flatMap {
            $0.departure.legID == sourceLeg.id ? $0 : nil
        }
        return NextLegPreparation(
            legID: sourceLeg.id,
            legIndex: nextIndex,
            originPosition: sourceLeg.departure.position,
            destinationPosition: flight.operationalArrival(for: sourceLeg).position,
            origin: sourceLeg.departure.name,
            destination: flight.operationalArrival(for: sourceLeg).name,
            direction: direction,
            initialAltitudeFeetMsl: resolvedLeg.initialAltitudeMsl.value,
            plannedDurationSeconds: scheduledDeparture?.departurePlannedElapsedSeconds ?? originalDurationSeconds,
            immediateAltitudeFeetMsl: immediateAltitude,
            immediateFrequencyChange: immediateFrequency
        )
    }

    func makePreviousLegSummary(
        flightPlan sourcePlan: FlightPlan,
        flight: Flight
    ) throws -> PreviousLegSummary? {
        if let amendment = flight.activatedRouteAmendment?.amendment {
            guard let previous = flight.legTimings.last(where: {
                (flight.legState == .completed || $0.legID != flight.activeLegID) && $0.reachedAt != nil
            }), let actualDuration = previous.actualElapsedDuration else { return nil }
            if let leg = amendment.replacementLegs.first(where: { $0.id == previous.legID }) {
                let target = NavigationTimingTargetKey(legID: leg.id, kind: .destination, targetID: leg.to.id)
                let eta = flight.pilotETAState(targetKey: target)
                let heading = flight.pilotHeadingState(for: leg.id)
                let elapsed = max(0, Int(actualDuration.rounded()))
                let difference = elapsed - (eta?.committedSeconds ?? leg.durationSeconds)
                return PreviousLegSummary(
                    legIndex: previous.legIndex, origin: leg.from.name, destination: leg.to.name,
                    plannedDurationSeconds: leg.durationSeconds, revisedETASeconds: eta?.committedSeconds,
                    actualDurationSeconds: elapsed, deltaSeconds: difference,
                    magneticHeadingDegrees: Double(leg.headingMagnetic),
                    magneticCourseDegrees: amendmentCourse(leg, variation: sourcePlan.parameters.magneticVariationEast.value),
                    vorDme: nil,
                    targets: [.init(id: target, name: leg.to.name, plannedETASeconds: leg.durationSeconds,
                                    revisedETACommits: eta?.commits.map(\.seconds) ?? [],
                                    referenceETADisclosures: eta?.checkDisclosures.map(\.referenceSeconds) ?? [],
                                    outcome: .reached(actualETASeconds: elapsed, differenceSeconds: difference))],
                    headingHistory: .init(baselineDegrees: leg.headingMagnetic,
                                          baselineLabel: String(localized: "Confirmed heading"),
                                          commits: heading?.commits.map(\.degrees) ?? [],
                                          operationalDegrees: heading?.operationalDegrees ?? leg.headingMagnetic)
                )
            }
        }
        let flightPlan = flight.retainedSourcePlan(sourcePlan)
        guard let timing = flight.legTimings.last(where: { $0.reachedAt != nil }),
              let sourceIndex = flight.sourceLegIndex(at: timing.legIndex),
              let reachedAt = timing.reachedAt,
              flightPlan.legs.indices.contains(sourceIndex),
              flightPlan.legs[sourceIndex].id == timing.legID,
              case .eligible(let plannedNavigation) = flightPlan.plannedNavigation,
              plannedNavigation.legs.indices.contains(sourceIndex) else {
            return nil
        }
        let sourceLeg = flightPlan.legs[sourceIndex]
        let resolvedLeg = plannedNavigation.legs[sourceIndex]
        let plannedDuration: Int
        let heading: Double?
        switch flight.executionMode {
        case .noWind:
            plannedDuration = resolvedLeg.noWind.durationSeconds
            heading = nil
        case .wind:
            guard let wind = resolvedLeg.withWind else {
                throw CockpitPresentationError.unavailableWindMode
            }
            plannedDuration = wind.timing.durationSeconds
            heading = wind.magneticHeading.value
        }
        let actualDuration = max(0, Int(reachedAt.timeIntervalSince(timing.startedAt).rounded()))
        let destinationTargetKey = NavigationTimingTargetKey(
            legID: timing.legID,
            kind: .destination,
            targetID: sourceLeg.arrival.id
        )
        let revisedETA = flight.committedPilotETA(targetKey: destinationTargetKey)

        let annotationsByID = Dictionary(uniqueKeysWithValues: plannedNavigation.annotations.map { ($0.entityID, $0) })
        let identificationTargets = try flightPlan.identificationPoints
            .filter { $0.legID == timing.legID }
            .enumerated()
            .map { offset, point -> PreviousLegSummary.Target in
                guard let annotation = annotationsByID[point.id],
                      annotation.kind == .identificationPoint,
                      annotation.legID == timing.legID else {
                    throw CockpitPresentationError.missingSourceLeg(point.id)
                }
                let plannedETA: Int
                switch flight.executionMode {
                case .noWind:
                    plannedETA = annotation.noWindTimeFromLegStartSeconds
                case .wind:
                    guard let withWind = annotation.withWindTimeFromLegStartSeconds else {
                        throw CockpitPresentationError.unavailableWindMode
                    }
                    plannedETA = withWind
                }
                let targetKey = NavigationTimingTargetKey(
                    legID: timing.legID,
                    kind: .identificationPoint,
                    targetID: point.id
                )
                let etaState = flight.pilotETAStatesByTargetKey[targetKey]
                let expectation = etaState?.committedSeconds ?? plannedETA
                let pointTiming = flight.identificationPointTimings.first {
                    $0.legID == timing.legID && $0.identificationPointID == point.id
                }
                let outcome: PreviousLegSummary.Target.Outcome
                if let actual = pointTiming?.actualLegElapsedDuration(startedAt: timing.startedAt) {
                    let actualSeconds = max(0, Int(actual.rounded()))
                    outcome = .reached(
                        actualETASeconds: actualSeconds,
                        differenceSeconds: actualSeconds - expectation
                    )
                } else {
                    outcome = .passedWithoutReport
                }
                return PreviousLegSummary.Target(
                    id: targetKey,
                    name: "IP\(offset + 1)",
                    plannedETASeconds: plannedETA,
                    revisedETACommits: etaState?.commits.map(\.seconds) ?? [],
                    referenceETADisclosures: etaState?.checkDisclosures.map(\.referenceSeconds) ?? [],
                    outcome: outcome
                )
            }
        let destinationETAState = flight.pilotETAStatesByTargetKey[destinationTargetKey]
        let destinationTarget = PreviousLegSummary.Target(
            id: destinationTargetKey,
            name: sourceLeg.arrival.name,
            plannedETASeconds: plannedDuration,
            revisedETACommits: destinationETAState?.commits.map(\.seconds) ?? [],
            referenceETADisclosures: destinationETAState?.checkDisclosures.map(\.referenceSeconds) ?? [],
            outcome: .reached(
                actualETASeconds: actualDuration,
                differenceSeconds: actualDuration - (destinationETAState?.committedSeconds ?? plannedDuration)
            )
        )
        let baselineDegrees = Flight.normalizedHeading(
            Int((heading ?? resolvedLeg.magneticCourse.value).rounded())
        )
        let headingState = flight.pilotHeadingStatesByLegID[timing.legID]
        let headingCommits = headingState?.commits.map(\.degrees) ?? []

        let acceptedReferences = Dictionary(
            uniqueKeysWithValues: plannedNavigation.vorDmeReferences.map { ($0.referenceID, $0) }
        )
        let sourceReference = flightPlan.vorDmeReferences.first {
            $0.waypointID == sourceLeg.arrival.id && acceptedReferences[$0.id] != nil
        }
        let vorDme = sourceReference.flatMap { source -> PreviousLegSummary.VORDME? in
            guard let accepted = acceptedReferences[source.id] else { return nil }
            return PreviousLegSummary.VORDME(
                station: source.navigationAid.identifier,
                magneticRadialFromDegrees: accepted.magneticRadialFrom.value,
                slantRangeNauticalMiles: accepted.slantRange.value
            )
        }

        return PreviousLegSummary(
            legIndex: timing.legIndex,
            origin: sourceLeg.departure.name,
            destination: sourceLeg.arrival.name,
            plannedDurationSeconds: plannedDuration,
            revisedETASeconds: revisedETA,
            actualDurationSeconds: actualDuration,
            deltaSeconds: actualDuration - (revisedETA ?? plannedDuration),
            magneticHeadingDegrees: heading,
            magneticCourseDegrees: resolvedLeg.magneticCourse.value,
            vorDme: vorDme,
            targets: identificationTargets + [destinationTarget],
            headingHistory: PreviousLegSummary.HeadingHistory(
                baselineDegrees: baselineDegrees,
                baselineLabel: heading == nil ? "Imported course" : "Imported heading",
                commits: headingCommits,
                operationalDegrees: headingState?.operationalDegrees ?? baselineDegrees
            )
        )
    }

    func makePresentation(
        flightPlan sourcePlan: FlightPlan,
        legIndex: Int,
        mode: NavigationMode,
        flight: Flight? = nil
    ) throws -> CockpitPresentationData {
        if let flight, let activation = flight.activatedRouteAmendment,
           let index = flight.amendmentLegIndex, let leg = flight.amendmentLeg {
            let cues = try CockpitOperationalCueProjector().projectAmendment(flightPlan: sourcePlan, flight: flight)
            let altitude = cues.currentAltitude.value
            let distance = CLLocation(latitude: leg.from.latitude, longitude: leg.from.longitude)
                .distance(from: CLLocation(latitude: leg.to.latitude, longitude: leg.to.longitude)) / 1_852
            let projected = project(positions: [leg.from.position, leg.to.position],
                                    origin: leg.from.position, destination: leg.to.position)
            let operationalLegCount = flight.legIDs.count
            let frequencyPlan = CockpitFrequencyPlan(entries: cues.communicationPlan.entries.map { entry in
                let sequence: CockpitFrequencyPlan.Entry.Sequence = switch entry.state {
                case .current: .now
                case .next: .next
                default: .later
                }
                return .init(id: entry.id, sequence: sequence, kind: .communication, service: entry.service,
                             role: entry.role, frequencyMHz: entry.frequencyMHz, association: entry.dueContext)
            })
            return .init(
                planTitle: sourcePlan.title, legPosition: String(localized: "Leg \(legIndex + 1) of \(operationalLegCount)"),
                origin: leg.from.name, destination: leg.to.name,
                originNormalizedX: projected[0].0, originNormalizedY: projected[0].1,
                destinationNormalizedX: projected[1].0, destinationNormalizedY: projected[1].1,
                originCrossingAltitudeFeet: altitude, destinationCrossingAltitudeFeet: altitude,
                magneticCourseDegrees: amendmentCourse(leg, variation: sourcePlan.parameters.magneticVariationEast.value),
                magneticHeadingDegrees: Double(leg.headingMagnetic),
                distanceNauticalMiles: distance, groundSpeedKnots: distance * 3_600 / Double(leg.durationSeconds),
                legDurationSeconds: leg.durationSeconds,
                cumulativeDurationSeconds: activation.amendment.replacementLegs.prefix(index + 1)
                    .reduce(0) { $0 + $1.durationSeconds },
                initialAltitudeFeetMsl: altitude, mode: mode, supportsWindMode: false,
                references: [], frequencies: [:], displayFrequencies: cues.frequencies.map(\.frequency),
                frequencyPlan: frequencyPlan, routeEvents: []
            )
        }
        let flightPlan = flight?.retainedSourcePlan(sourcePlan) ?? sourcePlan
        let sourceIndex = flight.flatMap { $0.sourceLegIndex(at: legIndex) } ?? legIndex
        guard case .eligible(let plannedNavigation) = flightPlan.plannedNavigation else {
            throw CockpitPresentationError.unavailablePlannedNavigation
        }
        guard plannedNavigation.legs.indices.contains(sourceIndex), flightPlan.legs.indices.contains(sourceIndex) else {
            throw CockpitPresentationError.invalidLegIndex(legIndex)
        }

        let leg = plannedNavigation.legs[sourceIndex]
        let sourceLeg = flightPlan.legs[sourceIndex]
        let arrival = flight?.operationalArrival(for: sourceLeg) ?? sourceLeg.arrival
        let shortened = arrival.id != sourceLeg.arrival.id ? flight?.pendingRouteAmendment : nil
        let timing: PlannedTiming
        let heading: Double?
        switch mode {
        case .noWind:
            timing = leg.noWind
            heading = nil
        case .wind:
            guard let wind = leg.withWind else { throw CockpitPresentationError.unavailableWindMode }
            timing = wind.timing
            heading = wind.magneticHeading.value
        }

        func duration(_ leg: PlannedLegNavigation) throws -> Int {
            switch mode {
            case .noWind: return leg.noWind.durationSeconds
            case .wind:
                guard let wind = leg.withWind else { throw CockpitPresentationError.unavailableWindMode }
                return wind.timing.durationSeconds
            }
        }
        let cumulative: Int
        if let activation = flight?.activatedRouteAmendment, sourceIndex >= activation.retainedSourceStartIndex {
            let amendment = activation.amendment
            let departure = amendment.departure
            let earlier = try plannedNavigation.legs.prefix(departure.legIndex).map(duration).reduce(0, +)
            let departureDuration: Int
            if departure.fraction == 1 {
                departureDuration = try duration(plannedNavigation.legs[departure.legIndex])
            } else {
                departureDuration = amendment.departurePlannedElapsedSeconds ?? 0
            }
            let replacement = amendment.replacementLegs.map(\.durationSeconds).reduce(0, +)
            let retained = try plannedNavigation.legs[activation.retainedSourceStartIndex...sourceIndex]
                .map(duration).reduce(0, +)
            cumulative = earlier + departureDuration + replacement + retained
        } else {
            cumulative = try plannedNavigation.legs.prefix(through: sourceIndex).map(duration).reduce(0, +)
        }

        let sourceReferences = Dictionary(uniqueKeysWithValues: flightPlan.vorDmeReferences.map { ($0.id, $0) })
        let waypointNames = Dictionary(uniqueKeysWithValues: flightPlan.waypoints.map { ($0.id, $0.name) })
        let references = plannedNavigation.vorDmeReferences.compactMap { resolved -> CockpitPresentationData.PlannedReference? in
            guard let source = sourceReferences[resolved.referenceID],
                  let endpointName = waypointNames[source.waypointID] else { return nil }
            return CockpitPresentationData.PlannedReference(
                id: resolved.referenceID,
                endpointName: endpointName,
                station: source.navigationAid.identifier,
                frequencyMHz: resolved.frequency.value,
                magneticRadialFromDegrees: resolved.magneticRadialFrom.value,
                slantRangeNauticalMiles: resolved.slantRange.value,
                source: resolved.source
            )
        }

        let frequencies = Dictionary(uniqueKeysWithValues: FlightPhase.allCases.map { phase in
            (phase, (plannedNavigation.frequenciesByPhase[phase] ?? []).map {
                CockpitPresentationData.Frequency(
                    id: $0.id,
                    phase: phase,
                    role: $0.role,
                    service: $0.name,
                    frequencyMHz: $0.frequency.value,
                    source: $0.source
                )
            })
        })

        let displayFrequencies = makeDisplayFrequencies(from: frequencies)
        let frequencyPlan = makeFrequencyPlan(frequencies: frequencies, references: references)

        let sourcePoints = Dictionary(uniqueKeysWithValues: flightPlan.identificationPoints.map { ($0.id, $0) })
        let altitudeChanges = Dictionary(uniqueKeysWithValues: flightPlan.altitudeChanges.map { ($0.id, $0) })
        let frequencyChanges = Dictionary(uniqueKeysWithValues: flightPlan.frequencyChanges.map { ($0.id, $0) })
        let annotations = plannedNavigation.annotations.filter {
            $0.legID == leg.legID && shortened?.includes($0, in: flightPlan) != false
        }
        let positions = [sourceLeg.departure.position, arrival.position] + annotations.map(\.position)
        let projected = project(
            positions: positions,
            origin: sourceLeg.departure.position,
            destination: arrival.position
        )
        let individualEvents = try annotations.enumerated().map { index, annotation in
            let time: Int
            switch mode {
            case .noWind:
                time = annotation.noWindTimeFromLegStartSeconds
            case .wind:
                guard let windTime = annotation.withWindTimeFromLegStartSeconds else {
                    throw CockpitPresentationError.unavailableWindMode
                }
                time = windTime
            }
            let label: (String, String)
            switch annotation.kind {
            case .identificationPoint:
                guard sourcePoints[annotation.entityID] != nil else { throw CockpitPresentationError.missingSourceLeg(annotation.entityID) }
                label = ("Identification point", "Passive planned marker")
            case .altitudeChange:
                guard let change = altitudeChanges[annotation.entityID] else { throw CockpitPresentationError.missingSourceLeg(annotation.entityID) }
                label = ("Altitude change", "After passing anchor: \(formatFeet(change.targetAltitude.value)) MSL")
            case .radioFrequencyChange:
                guard let change = frequencyChanges[annotation.entityID] else { throw CockpitPresentationError.missingSourceLeg(annotation.entityID) }
                label = ("Frequency change", "\(change.service.name) · \(formatFrequency(change.frequency.value)) MHz")
            }
            return CockpitPresentationData.RouteEvent(
                id: annotation.entityID,
                entityIDs: [annotation.entityID],
                kinds: [annotation.kind],
                normalizedX: projected[index + 2].0,
                normalizedY: projected[index + 2].1,
                position: annotation.position,
                timeFromLegStartSeconds: time,
                title: label.0,
                detail: label.1
            )
        }
        let routeEvents = groupCoincidentEvents(individualEvents)

        return .init(
            planTitle: flightPlan.title,
            legPosition: "Leg \(legIndex + 1) of \(flight?.legIDs.count ?? plannedNavigation.legs.count)",
            origin: sourceLeg.departure.name,
            destination: arrival.name,
            originNormalizedX: projected[0].0,
            originNormalizedY: projected[0].1,
            destinationNormalizedX: projected[1].0,
            destinationNormalizedY: projected[1].1,
            originCrossingAltitudeFeet: sourceLeg.departure.plannedAltitude.value,
            destinationCrossingAltitudeFeet: arrival.plannedAltitude.value,
            magneticCourseDegrees: leg.magneticCourse.value,
            magneticHeadingDegrees: heading,
            distanceNauticalMiles: leg.groundDistance.value * (shortened?.departure.fraction ?? 1),
            groundSpeedKnots: timing.groundSpeed.value,
            legDurationSeconds: shortened?.departurePlannedElapsedSeconds ?? timing.durationSeconds,
            cumulativeDurationSeconds: cumulative - timing.durationSeconds +
                (shortened?.departurePlannedElapsedSeconds ?? timing.durationSeconds),
            initialAltitudeFeetMsl: leg.initialAltitudeMsl.value,
            mode: mode,
            supportsWindMode: plannedNavigation.legs.allSatisfy { $0.withWind != nil },
            references: references,
            frequencies: frequencies,
            displayFrequencies: displayFrequencies,
            frequencyPlan: frequencyPlan,
            routeEvents: routeEvents
        )
    }

    private func amendmentCourse(_ leg: PendingRouteAmendment.Leg, variation: Double) -> Double {
        let bearing = AviationMapGeometry.bearing(
            from: .init(latitude: leg.from.latitude, longitude: leg.from.longitude),
            to: .init(latitude: leg.to.latitude, longitude: leg.to.longitude)
        )
        let magnetic = (bearing - variation).truncatingRemainder(dividingBy: 360)
        return magnetic >= 0 ? magnetic : magnetic + 360
    }

    func makeDisplayFrequencies(
        from frequencies: [FlightPhase: [CockpitPresentationData.Frequency]]
    ) -> [CockpitPresentationData.DisplayFrequency] {
        FlightPhase.allCases
            .flatMap { frequencies[$0] ?? [] }
            .reduce(into: []) { groups, frequency in
                if let index = groups.firstIndex(where: {
                    $0.service == frequency.service &&
                    $0.serviceType == serviceTypeLabel(for: frequency) &&
                    $0.frequencyMHz == frequency.frequencyMHz &&
                    $0.source == frequency.source
                }) {
                    let existing = groups[index]
                    groups[index] = .init(
                        id: existing.id,
                        phases: existing.phases.contains(frequency.phase)
                            ? existing.phases
                            : existing.phases + [frequency.phase],
                        service: existing.service,
                        serviceType: existing.serviceType,
                        frequencyMHz: existing.frequencyMHz,
                        source: existing.source
                    )
                } else {
                    groups.append(.init(
                        id: frequency.id,
                        phases: [frequency.phase],
                        service: frequency.service,
                        serviceType: serviceTypeLabel(for: frequency),
                        frequencyMHz: frequency.frequencyMHz,
                        source: frequency.source
                    ))
                }
            }
    }

    private func serviceTypeLabel(for frequency: CockpitPresentationData.Frequency) -> String {
        if let role = frequency.role, !role.isEmpty {
            return role
        }
        return switch frequency.source {
        case .departure: "Departure"
        case .route: "Route"
        case .arrival: "Arrival"
        case .vorDme: "VOR/DME"
        case .user: "User"
        }
    }

    private func project(
        positions: [WGS84Coordinate],
        origin: WGS84Coordinate,
        destination: WGS84Coordinate
    ) -> [(Double, Double)] {
        let all = [origin, destination] + positions
        let latitudes = all.map(\.latitudeDegrees)
        let longitudes = all.map(\.longitudeDegrees)
        let latitudeSpan = max((latitudes.max() ?? 0) - (latitudes.min() ?? 0), 0.000_001)
        let longitudeSpan = max((longitudes.max() ?? 0) - (longitudes.min() ?? 0), 0.000_001)
        let minimumLatitude = latitudes.min() ?? 0
        let minimumLongitude = longitudes.min() ?? 0
        return positions.map {
            let x = 0.18 + (($0.longitudeDegrees - minimumLongitude) / longitudeSpan) * 0.58
            let y = 0.78 - (($0.latitudeDegrees - minimumLatitude) / latitudeSpan) * 0.50
            return (x, y)
        }
    }

    private func groupCoincidentEvents(
        _ events: [CockpitPresentationData.RouteEvent]
    ) -> [CockpitPresentationData.RouteEvent] {
        events.reduce(into: []) { grouped, event in
            if let index = grouped.firstIndex(where: {
                $0.position == event.position && $0.timeFromLegStartSeconds == event.timeFromLegStartSeconds
            }) {
                let existing = grouped[index]
                grouped[index] = .init(
                    id: existing.id,
                    entityIDs: existing.entityIDs + event.entityIDs,
                    kinds: existing.kinds + event.kinds,
                    normalizedX: existing.normalizedX,
                    normalizedY: existing.normalizedY,
                    position: existing.position,
                    timeFromLegStartSeconds: existing.timeFromLegStartSeconds,
                    title: "Combined planned events",
                    detail: "\(existing.detail) · \(event.detail)"
                )
            } else {
                grouped.append(event)
            }
        }
    }

    private func formatFeet(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0))) }
    private func formatFrequency(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(2...3))) }
}

enum CockpitPresentationFormatter {
    static func aviationDegrees(_ value: Double) -> String {
        let roundedDegrees = Int(value.rounded())
        let normalizedDegrees = ((roundedDegrees % 360) + 360) % 360
        return String(format: "%03d°", normalizedDegrees)
    }

    static func signedDuration(_ seconds: Int) -> String {
        let sign = seconds >= 0 ? "+" : "-"
        let absolute = abs(seconds)
        return String(format: "%@%02d:%02d", sign, absolute / 60, absolute % 60)
    }
}
