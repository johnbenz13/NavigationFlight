# [FC-T01] Replay a departure-independent landing detector

Status: breakdown and GitHub publication approved by John, 2026-12-01.
Published issue: https://github.com/johnbenz13/NavigationFlight/issues/267. Immutable contract linkage and approved Figma pairing completed at revision 8975c1832f916c3b0a68ff84d22104eb1f48f351.
Product, Direction 02 revision 02 and technical direction approved by John.
Implementation approval: **not granted**. No tests/builds/simulator runs performed.

## Outcome and scope

An engineer can deterministically compare the retained detector and the replacement candidate, explaining landing/stop decisions without changing private evidence or production closure behavior.

Extend PhysicalFlightDetector through the pure observation/time seam in the approved technical contract. Implement arrival-v2-candidate-1 and bounded robust trend features, optional barometer handling, evidence freshness expiry and reversible pre-closure stop. Preserve preparation/takeoff and partial-start contracts. Add a local replay entry point taking opt-in bundle paths; reuse existing analysis/codec modules where suitable. No broad comparative-analyzer redesign or terrain provider. Do not change production policy defaults in this slice.

Requirements: FC-008, FC-009, FC-010, FC-011, FC-019, FC-021, FC-022.
Blocking drafts: none.
Related work: #149 truthful closure presentation; #180 comparative detector analysis
(related contracts, not blanket prerequisites; reuse delivered capabilities rather
than duplicating the broad analyzer). No source parent issue has been identified.

## Authority and interfaces

- [Product](../FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md), including owner clarifications.
- [Approved technical direction](../../technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md).
- [Trace annotations and input limits](../../technical/FLIGHT-COMPLETION-OWNER-BUNDLE-INSPECTION.md).
- [Design inventory](../FLIGHT-COMPLETION-DESIGN-COVERAGE.md).
- Inspected source baseline: `ada05ca4c302362136fd1c84aa887e9dc5bae7aa`.
  Reconcile current source before editing; proposed interfaces are not claims of delivery.

PhysicalFlightDetector.swift; FlightRecordingEngine.swift observation/supplemental association; PhysicalFlightDetectorTests.swift; diagnostic readers. Proposed replay/derived-observation types remain pure Sendable values.

## Visual contract and reproduction

Nonvisual algorithm/replay contract; Figma not applicable. No UI change.

## Acceptance and verification contract

- [ ] Implement deterministic synthetic observations for high/low destinations, airborne partial start, pre-takeoff holding, strong-headwind slow flight, low pass, touch-and-go, go-around and short-stop/resumed-motion sequences.
- [ ] Inject observation and receipt clocks; stale, invalid, reordered or duplicate evidence never advances a candidate. Exact 120 s does not qualify; the next valid sample beyond it can. Separate stops do not sum.
- [ ] GPS-only remains supported; barometer disagreement blocks confidence; unavailable terrain is optional. Candidate selection never compares arrival altitude with departure reference.
- [ ] Replay outputs distinguish recorded facts/current baseline/candidate and explain evidence rejection, transitions, policy version, Unknown periods and truncation. Retain all segment/gap identities.
- [ ] Use the six external owner bundles only when available and expressly opted in; never commit raw tracks. The confirmed 23 November go-around must not end at the first approach. Do not pad truncated one-minute tails or reinterpret old outcomes.
- [ ] Focused Swift Testing plus relevant replay/codec checks and application build during implementation; no tests/builds are authorized by planning.

## Delivery and readiness

Update the product/technical delivery notes and relevant domain/glossary contracts
when implemented, preserving approved-versus-delivered distinctions. Map acceptance
criteria to evidence in a GitHub comment before completion. Human product/visual
criteria stay unchecked until explicit owner acceptance. Close only after PR merge
unless the owner chooses another closure point.

Shared blocker before tracker handoff is complete: publish approved specification
and technical artifacts at reachable immutable commit URLs and pair the Figma index
with the approved-spec permalink. No commit/push permission is inferred. Local
relative references must become reachable repository permalinks in published bodies.
Use `needs-triage` while blocked; `ready-for-agent` only after specification,
publication and ticket blockers are resolved, or `ready-for-human` for evidence
collection/owner judgment. Readiness does not authorize coding. Publication must
preserve real native blockers, falling back to explicit issue links if unsupported.


## Completed source-publication handoff

- [Product immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md)
- [Technical immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md)
- [Design immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-DESIGN-COVERAGE.md)
- [Research immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-PHASE-DETECTION-RESEARCH.md)

Figma index 22:700 is paired with this product-spec revision. No native blockers remain; ready for implementation.
