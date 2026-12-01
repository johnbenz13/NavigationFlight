# [FC-T06] Continue the same Flight after a mistaken ending

Status: breakdown and GitHub publication approved by John, 2026-12-01.
Published issue: https://github.com/johnbenz13/NavigationFlight/issues/272. Immutable contract linkage and approved Figma pairing completed at revision 8975c1832f916c3b0a68ff84d22104eb1f48f351.
Product, Direction 02 revision 02 and technical direction approved by John.
Implementation approval: **not granted**. No tests/builds/simulator runs performed.

## Outcome and scope

A pilot can explicitly continue a mistakenly ended, still-loaded Flight within its captured window, preserving identity, original ending and the capture gap.

Implement eligible Continue This Flight from summary and returned cockpit, append-only correction and a new capture segment. Include transaction failure/recovery, effective-closure projection, export/reader compatibility and cache invalidation. Preserve navigation already confirmed complete. Outside the captured window or after loading another Flight, remove continuation. No general reopening of historical Flights.

Requirements: FC-004, FC-016, FC-017, FC-023, FC-025, FC-027, FC-028.
Blocking drafts: FC-T04, FC-T05.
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

Extend engine completion transaction with explicit continuation operation and expected closure/generation identity. Store permits closed-package append only through this operation. Update disk/in-memory adapters, recovery discovery, diagnostic codec, library/summary/Debrief projection together. Snapshot exports made earlier remain immutable.

## Visual contract and reproduction

[summary escape action](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-35), [completed cockpit eligible](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-523), [continuation unavailable](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-607), [continuation rule](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-567), [expiry rule](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-575), [same Flight resumed](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=20-713). DC-10–12/17–20. Successful continuation goes directly to cockpit; state-board notes are not a new modal.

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

- [ ] Synthetic mistaken-ending fixture: complete Flight loaded, captured closure window, old closure/event IDs, track ending before restart; variants expired, different loaded Flight, nav already complete and transaction failure.
- [ ] Append correction referencing original ending, retain Flight/recording identity and create separate segment; never erase history or bridge missing track.
- [ ] Viewing summary, cockpit, Debrief or export cannot extend eligibility or resume recording. After explicit committed continuation, resume capture in retained navigation state; never synthesize target reports.
- [ ] Fail/relaunch at every write barrier and reconcile exactly once. Ordinary closed append still fails. Legacy recordings keep original outcomes; unsupported versions fail explicitly.
- [ ] Export snapshot before correction remains unchanged; subsequent export includes full correction/gap history. Invalidate summary/Debrief/library caches after commit.
- [ ] Add focused store/codec/recovery/engine/projection tests, build and eligible/expired/replaced-Flight/failure simulator flows with exact screenshot targets. Human visual acceptance required.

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
