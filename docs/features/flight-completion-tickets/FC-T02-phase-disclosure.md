# [FC-T02] Show live detected phases and sensor availability

Status: breakdown and GitHub publication approved by John, 2026-12-01.
Published issue: https://github.com/johnbenz13/NavigationFlight/issues/268. Immutable contract linkage and approved Figma pairing completed at revision 8975c1832f916c3b0a68ff84d22104eb1f48f351.
Product, Direction 02 revision 02 and technical direction approved by John.
Implementation approval: **not granted**. No tests/builds/simulator runs performed.

## Outcome and scope

A pilot can open Recording and see a fresh advisory phase, its approved color and separate GPS/recording availability without losing the cockpit.

Integrate detector observations and freshness expiry with the existing engine/coordinator capture lifecycle; keep closure authority independent from phase presentation. Wire the expanded Recording disclosure. Support GPS-only and fresh optional barometer input, Unknown/invalid/stale cases and recording interruption. Do not add live position, raw sensor controls or permissions. Do not activate unvalidated automatic-ending transitions; final activation is FC-T07.

Requirements: FC-001, FC-006, FC-009, FC-010, FC-012, FC-016, FC-019, FC-022, FC-026.
Blocking drafts: FC-T01.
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

FlightRecordingEngine actor owns detection; FlightRecordingCoordinator owns capture tasks/main-actor snapshot publication; RecordingStatusPresentation and Cockpit views project values. Proposed phase snapshot is independent of durable closure and coverage.

## Visual contract and reproduction

[all phases and availability](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-315), [expanded Recording](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-455), [390 pt disclosure](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-676), [GPS gap cockpit](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-384). DC-02/05/06/17–20. Reuse existing Recording popover adaptation and native End Flight action; FC-T03 supplies changed completion intent.

Use the existing app fixture infrastructure with a new deterministic synthetic
scenario for this slice; inject times/state rather than private recordings. Exact
launch argument names are implementation work, not existing commands. Primary:
iPad Pro 11-inch portrait (834 pt design width), then iPad landscape and iPhone 16
Pro portrait (402 pt), with 390/440 pt compact adaptation and window resizing when
affected. Default system text size only; no iPhone landscape, Larger Text or new
screen-reader gates. Preserve legibility, contrast, 44 pt actions and Reduce Motion.

Reuse existing native buttons/popovers/confirmations, typography, metrics and map
presentation. The Figma Apple-library instances are design references; use current
app/native SwiftUI equivalents rather than copying generated code. Approved phase
palette comes from the coverage document. Cockpit drawings locate changed regions;
existing header, console, frequencies, controls and menu-based Charts remain the
authority. No new map-only mode. Use the ticket-workflow pre-edit visual contract
and rendered comparison gates. An uninspected or missing design target stays blocked.

Design evidence inspected during planning: exact-node screenshots retained in
`docs/assets/figma/flight-completion-direction-02/`, with `revision-02/` overriding
older summary label/phase palette/state-board renders; reference the manifest and
approval record. This is design evidence, not runtime validation. At implementation,
retrieve current approved nodes and pair them with simulator screenshots.

## Acceptance and verification contract

- [ ] Use synthetic phase-disclosure fixture with explicit injected phase/quality timestamps, barometer absent/conflicting, no-GPS, stale and interrupted modes. Reopen Recording after each state transition.
- [ ] Show every approved phase with text and approved palette; colors never imply confidence. Descending is airborne descent; Landing is qualified touchdown/rollout context, not approach.
- [ ] Expire phase to Unknown even without another callback. Navigation Complete alone does not hide the map or stop capture. Missing optional sensors alone does not force Unknown.
- [ ] Cancellation/Flight replacement prevents stale task publication; no extra recording owner or automatic walking classifier.
- [ ] Add focused detector/coordinator/presentation tests, build, then verify Recording tap, popover dismissal, GPS expiry and sensor degradation on the required simulator targets. Preserve map/header/console/Charts and Position Check.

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

Figma index 22:700 is paired with this product-spec revision. Native ticket blockers remain; this ticket is not marked ready.
