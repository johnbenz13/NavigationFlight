# [FC-T05] Review a completed Flight and open Debrief

Status: breakdown and GitHub publication approved by John, 2026-12-01.
Published issue: https://github.com/johnbenz13/NavigationFlight/issues/271. Immutable contract linkage and approved Figma pairing completed at revision 8975c1832f916c3b0a68ff84d22104eb1f48f351.
Product, Direction 02 revision 02 and technical direction approved by John.
Implementation approval: **not granted**. No tests/builds/simulator runs performed.

## Outcome and scope

A pilot sees Flight Completed only after durable ending, with an honest historical map/summary, Return to Flight and existing Debrief entry.

Add completion summary projection and feature presentation from the committed snapshot. Include normal/late/manual completion method, planned versus actual endpoint semantics, estimated physical times when supported, airborne duration, partial distance/track and missing values. Wire Return to Flight to the existing cockpit and Debrief loading/cancel/failure/return. FC-T06 later adds eligible Continue This Flight; absence of that action during this slice is a dependency-scoped intermediate state, not a final design exclusion.

Requirements: FC-001, FC-003, FC-006, FC-007, FC-013, FC-014, FC-015, FC-016, FC-020, FC-025, FC-027, FC-028.
Blocking drafts: FC-T03.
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

FlightRecordingSummaryProjector (extend or focused completion projector) reads immutable event/track snapshots, not live GPS. CockpitFeatureView/state owns presentation; existing Debrief loaders/readers remain authoritative. Cache invalidation keys include effective recording revision for later continuation.

## Visual contract and reproduction

[portrait summary](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-35), [landscape summary](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-104), [iPhone Pro](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-177), [440 pt summary](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-258), [manual/no track](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-339), [partial track](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-606), [completion methods](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-766), [Return to Flight](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-523), [Debrief loading/cancel](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-543), [Debrief failure](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-550). Existing Debrief [73:321](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=73-321), adaptations [95:11](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=95-11). DC-01/09/10/14/15/17–20.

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

- [ ] Synthetic completed-summary fixture: normal, late confirmation, manual/no GPS, partial track/gap, missing physical endpoint, delayed confirmation, Debrief failure/cancel. Illustrative Figma data is not an app default.
- [ ] Only durable completion admits summary; navigation-only or uncertain ending retains cockpit. Preserve existing pilot-controlled presentation without adding withdrawn map-only/chart states.
- [ ] Planned endpoints stay labelled planned; no nearest-airport inference. Unknown touchdown means unavailable; recording duration is not airborne duration. Distance excludes gaps and labels partial coverage.
- [ ] Dashed planned route and solid recorded track/legend stay distinguishable. Return to Flight leaves recording ended; Charts remains existing menu. Debrief has no recording side effects and returns to summary.
- [ ] Focused projection/domain/feature tests, build and exact-node/screenshot comparisons for portrait, landscape, compact, empty/partial and Debrief failure states. Human visual approval remains separate.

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
