# Flight completion — approved ticket breakdown

Status: seven-ticket breakdown and publication approved by John, 2026-12-01.
All seven issues are published; product/design/technical approvals are recorded.
Immutable Git contract linkage remains outstanding; implementation is not approved.
No application changes or test/build/simulator execution.

## Slices

| Draft | Outcome | Blocked by |
| --- | --- | --- |
| [FC-T01](FC-T01-detector-replay.md) | Replay a departure-independent landing detector | None |
| [FC-T02](FC-T02-phase-disclosure.md) | Show live detected phases and sensor availability | FC-T01 |
| [FC-T03](FC-T03-completion-actions.md) | Finish a landed Flight when navigation completion was forgotten | FC-T02 |
| [FC-T04](FC-T04-reminder-recovery.md) | Recover an unanswered completion reminder without extending its window | FC-T03 |
| [FC-T05](FC-T05-completed-summary.md) | Review a completed Flight and open Debrief | FC-T03 |
| [FC-T06](FC-T06-mistaken-ending.md) | Continue the same Flight after a mistaken ending | FC-T04, FC-T05 |
| [FC-T07](FC-T07-validation-release.md) | Validate and enable automatic flight completion | FC-T01, FC-T02, FC-T03, FC-T04, FC-T05, FC-T06 |

FC-T01 is an independently verifiable detector/replay contract, not an all-tests
ticket. FC-T02–06 each include UI, domain, storage/integration and tests needed for
their behavior. They can be reviewed behind a disabled candidate-automatic-ending
activation path; existing production behavior remains in place until FC-T07. This
staging does not make the old detector correct or mark the feature delivered.
FC-T07 owns real evidence, policy freeze and production activation, not postponed
tests from earlier tickets. No ticket requires an integration branch merely to
keep intermediate commits building.

## Requirement coverage

| Requirement | Responsible drafts | Design coverage | Verification |
| --- | --- | --- | --- |
| FC-001 | FC-T02, FC-T03, FC-T05; FC-T07 final audit | DC-02/10 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-002 | FC-T03; FC-T07 final audit | DC-03 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-003 | FC-T03, FC-T05; FC-T07 final audit | DC-01 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-004 | FC-T03, FC-T06; FC-T07 final audit | DC-03/11 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-005 | FC-T03, FC-T04; FC-T07 final audit | DC-04/13 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-006 | FC-T02, FC-T03, FC-T04, FC-T05; FC-T07 final audit | DC-02/06 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-007 | FC-T03, FC-T05; FC-T07 final audit | DC-07/08 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-008 | FC-T01; FC-T07 final audit | Nonvisual | Detector synthetic/replay and held-out gate |
| FC-009 | FC-T01, FC-T02; FC-T07 final audit | DC-06; algorithm | Detector synthetic/replay and held-out gate |
| FC-010 | FC-T01, FC-T02; FC-T07 final audit | DC-02/06; algorithm | Detector synthetic/replay and held-out gate |
| FC-011 | FC-T01; FC-T07 final audit | Nonvisual | Detector synthetic/replay and held-out gate |
| FC-012 | FC-T02; FC-T07 final audit | DC-05 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-013 | FC-T03, FC-T05; FC-T07 final audit | DC-01 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-014 | FC-T05; FC-T07 final audit | DC-09/15 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-015 | FC-T05; FC-T07 final audit | DC-10 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-016 | FC-T02, FC-T03, FC-T04, FC-T05, FC-T06; FC-T07 final audit | DC-17–20 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-017 | FC-T06; FC-T07 final audit | DC-11 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-018 | FC-T04; FC-T07 final audit | DC-13 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-019 | FC-T01, FC-T02; FC-T07 final audit | DC-02/05 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-020 | FC-T05; FC-T07 final audit | DC-09 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-021 | FC-T01; FC-T07 final audit | Nonvisual research/policy | Detector synthetic/replay and held-out gate |
| FC-022 | FC-T01, FC-T02; FC-T07 final audit | DC-06; optional input | Detector synthetic/replay and held-out gate |
| FC-023 | FC-T06; FC-T07 final audit | DC-12 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-024 | FC-T03; FC-T07 final audit | DC-07/08 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-025 | FC-T05, FC-T06; FC-T07 final audit | DC-10/11 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-026 | FC-T02, FC-T03; FC-T07 final audit | DC-05/06 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-027 | FC-T05, FC-T06; FC-T07 final audit | DC-09 | Focused domain/store/feature tests; exact-node simulator evidence where visual |
| FC-028 | FC-T03, FC-T04, FC-T05, FC-T06; FC-T07 final audit | DC-14/15 | Focused domain/store/feature tests; exact-node simulator evidence where visual |

Every DC row except owner-withdrawn DC-16 is assigned through the slice visual
contracts; no archived chart state is implementation scope. Every draft has
test/error/recovery criteria, explicit source/proposed interfaces and exclusions.

## Tracker reconciliation and publication gates

Destination: GitHub `johnbenz13/NavigationFlight`, using gh per tracker policy.
Read full bodies/comments of related #149 and #180 on 2026-12-01. #149 overlaps
FC-T03 and FC-T05; the new approved contract changes outcome semantics intentionally,
rather than silently preserving the old classification restriction. #180 covers a
broader multi-flight analyzer under FE requirements. FC-T01/T07 reuse appropriate
capabilities but do not implement its analyzer UI or silently close/supersede it.
No source parent was supplied or identified; these related issues are not arbitrarily
made parents or blockers. Publication should cross-link them without changing their
scope/closure absent separate authorization.

Before publication: owner approves this breakdown; replace local-only contract links
with reachable immutable artifacts after authorized publication. Publish drafts in
dependency order, read back bodies and native/fallback blocker relationships, then
record real IDs here. Do not label blocked tickets ready. FC-T07 additionally waits
for held-out recordings and explicit owner evidence acceptance. No private bundle
or screenshots of private flight tracks are attached to issues.

The plan-feature-tickets skill requires approval of the enriched breakdown before
publishing. Ticket publication and implementation remain distinct from technical
direction approval.

## Published issues — 2026-12-01

| Slice | GitHub issue | Native blockers |
| --- | --- | --- |
| FC-T01 | [#267](https://github.com/johnbenz13/NavigationFlight/issues/267) | None |
| FC-T02 | [#268](https://github.com/johnbenz13/NavigationFlight/issues/268) | #267 |
| FC-T03 | [#269](https://github.com/johnbenz13/NavigationFlight/issues/269) | #268 |
| FC-T04 | [#270](https://github.com/johnbenz13/NavigationFlight/issues/270) | #269 |
| FC-T05 | [#271](https://github.com/johnbenz13/NavigationFlight/issues/271) | #269 |
| FC-T06 | [#272](https://github.com/johnbenz13/NavigationFlight/issues/272) | #270, #271 |
| FC-T07 | [#273](https://github.com/johnbenz13/NavigationFlight/issues/273) | #267, #268, #269, #270, #271, #272 |

All seven bodies were read back and matched the published contracts. Native
blocking relationships were written and read back. Labels: enhancement and
needs-triage; none is marked ready while shared handoff linkage remains unresolved.
No application changes, private bundle uploads, commits or pushes were performed.

Issue-hosted contract snapshots make the approved context reachable now:

- [Product snapshot](https://github.com/johnbenz13/NavigationFlight/issues/267#issuecomment-7310309920)
- [Technical snapshot](https://github.com/johnbenz13/NavigationFlight/issues/267#issuecomment-7310310444)
- [Design snapshot](https://github.com/johnbenz13/NavigationFlight/issues/267#issuecomment-7310310982)
- [Research snapshot](https://github.com/johnbenz13/NavigationFlight/issues/267#issuecomment-7310311447)

These are issue comments, not immutable Git permalinks. Required immutable source
publication and Figma spec pairing remain pending separate Git authorization.
FC-T07 also remains blocked by held-out evidence and owner release acceptance.
Earlier publication-gate instructions above are retained as the approved procedure;
owner breakdown approval and tracker publication are now satisfied. #149/#180 were
read for overlap; neither was modified or closed.

## Source-publication handoff completed — 2026-12-01

Owner authorized scoped planning commit and push. Approved artifacts published in
commit `8975c1832f916c3b0a68ff84d22104eb1f48f351`; all seven issue bodies now cite immutable contracts, and the
Figma approved index links to that product revision. Earlier pending-link statements
above are historical; this checkpoint supersedes them. #267 has no native blockers
and is ready for implementation; #268–#273 retain their dependencies/evidence gates.
No implementation, PR, merge or release was performed.
