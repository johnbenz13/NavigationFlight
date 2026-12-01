# [FC-T03] Finish a landed Flight when navigation completion was forgotten

Status: breakdown and GitHub publication approved by John, 2026-12-01.
Published issue: https://github.com/johnbenz13/NavigationFlight/issues/269. Immutable contract linkage and approved Figma pairing completed at revision 8975c1832f916c3b0a68ff84d22104eb1f48f351.
Product, Direction 02 revision 02 and technical direction approved by John.
Implementation approval: **not granted**. No tests/builds/simulator runs performed.

## Outcome and scope

A pilot gets the nonblocking forgotten-action reminder and can normally complete navigation, keep recording, or explicitly confirm a manual ending when sensors cannot establish it.

Deliver both navigation-first and landing-first completion orderings end to end, including durable completion transaction, late-confirmation provenance, manual fallback, native confirm/cancel, saving and failure/retry. Keep Recording suppresses the current candidate; a new landing/stop or reopening Recording can expose confirmation. Persist suppression now; recovery projection is FC-T04. A committed closure must project truthful ended state through existing surfaces; the dedicated summary is FC-T05. Automatic candidate-driven release remains blocked by FC-T07.

Requirements: FC-001, FC-002, FC-003, FC-004, FC-005, FC-006, FC-007, FC-013, FC-016, FC-024, FC-026, FC-028.
Blocking drafts: FC-T02.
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

FlightRecording/FlightRecordingEngine own transition eligibility and serialized intents. Extend disk and in-memory stores with stable operation IDs, expected sequence/generation, atomic logical completion and reconciliation. Update storage/diagnostic readers together; select schema numbers against the implementation branch, preserving closed legacy outcomes. UI sends intents through coordinator.

## Visual contract and reproduction

[reminder](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-296), [compact reminder](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-539), [wide reminder](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-588), [Keep Recording](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=20-634), [stopped disclosure](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-426), [both outstanding confirmation](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-506), [physical-only confirmation](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-515), [saving](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-525), [save failure](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-533). DC-01–04/07/08/14/17–20. Native confirmation geometry is platform-owned; no fixed 516 pt custom dialog.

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

- [ ] Use synthetic completion-actions fixture: active route with final waypoint unreported; nav-complete/airborne; stopped/nav-outstanding; missing GPS; stale candidate; save barrier failure; cancellation.
- [ ] Reminder persists without timeout consent or map-covering modal. Confirmation normally completes while retaining physical estimates and recording the actual later pilot time; no fabricated reaches, route completion or touchdown.
- [ ] Keep Recording durably suppresses this candidate, keeps capture and exposes later confirmation through Recording. Missing/conflicting evidence retains cockpit; manual confirmation explicitly covers both outstanding conditions.
- [ ] Reject stale candidate/generation and duplicates. Inject failures before/after journal and manifest barriers; reconcile uncertain outcomes before retry and never publish an undurable successful ending.
- [ ] Post-closure walking never rearms capture. Cancellation leaves state unchanged. Truthful ended status appears consistently in cockpit, library/detail and confirmation; preserve existing privacy/export behavior.
- [ ] Focused domain/store/DTO/coordinator and UI tests, build, simulator confirmation/reminder/failure interactions. Link disposition of overlapping #149 without closing it automatically.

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
