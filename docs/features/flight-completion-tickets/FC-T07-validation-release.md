# [FC-T07] Validate and enable automatic flight completion

Status: breakdown and GitHub publication approved by John, 2026-12-01.
Published issue: https://github.com/johnbenz13/NavigationFlight/issues/273. Immutable contract linkage and approved Figma pairing completed at revision 8975c1832f916c3b0a68ff84d22104eb1f48f351.
Product, Direction 02 revision 02 and technical direction approved by John.
Implementation approval: **not granted**. No tests/builds/simulator runs performed.

## Outcome and scope

The integrated feature is enabled only after detector evidence and end-to-end acceptance demonstrate the approved contract, with explicit owner acceptance of residual limits.

Run calibration and held-out evaluation under the approved technical gates; freeze the versioned production policy only after passing evidence review. Activate the candidate-driven automatic ending/reminder path, replacing the old departure-reference arrival path. Do not ship only phase/manual UI as the completed feature. Record justified gate deviations only with explicit owner approval; missing data remains a blocker, not a pass.

Requirements: FC-001, FC-002, FC-003, FC-004, FC-005, FC-006, FC-007, FC-008, FC-009, FC-010, FC-011, FC-012, FC-013, FC-014, FC-015, FC-016, FC-017, FC-018, FC-019, FC-020, FC-021, FC-022, FC-023, FC-024, FC-025, FC-026, FC-027, FC-028.
Blocking drafts: FC-T01, FC-T02, FC-T03, FC-T04, FC-T05, FC-T06.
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

Production policy selection/composition, detector replay, engine/coordinator/UI lifecycle, exported retained policy and all end-to-end acceptance surfaces. No unrelated algorithm/architecture refactor.

## Visual contract and reproduction

[approved full design index](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=22-700) and [complete DC inventory](../FLIGHT-COMPLETION-DESIGN-COVERAGE.md). No new design; validate the precise nodes assigned in FC-T02–06. Exclude archived 17:739 and 15:599 standalone chart exploration.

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

- [ ] Externally blocked by new held-out evidence: at least 12 whole flights, 6 airborne hours, 3 arrival airports, 2 device configurations, both GPS-only and barometer-supported modes, independent interval annotations and declared negative-case coverage. Owner review required; private inputs stay external.
- [ ] Zero observed pre-landing automatic completions in the declared set and synthetic adverse suite; at least 90% of adequately observed annotated normal arrivals qualify within the approved 180 s timing criterion. Report denominators, uncertainty, exclusions, mode coverage and limitations; no zero-risk claim.
- [ ] Six owner-reviewed bundles remain development inputs. No first-approach closure on confirmed go-around; no padding truncated traces; walking after closure cannot rearm. Distinguish accepted post-landing holds from false airborne endings.
- [ ] Run appropriate focused/broad integration tests and application build after stable changes. Verify real-device background/lock/offline capture where relevant; simulator screenshots cannot establish sensor accuracy.
- [ ] Audit every FC criterion against concrete test/build/device/replay/design evidence. Exact approved-node/simulator pairs required; objective checks and owner visual/product decisions remain separate.
- [ ] Owner accepts the integrated evidence and remaining limitations before automatic-ending release. Publish a mapped issue acceptance comment when implementation is authorized; merge/closure remain separate decisions.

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
