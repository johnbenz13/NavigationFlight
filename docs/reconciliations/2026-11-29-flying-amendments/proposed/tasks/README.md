# Flying amendments · approved implementation breakdown

Status: **approved by John; published and read back** · 2026-11-29.
Product, C01–C09 design/reuse rules and technical agreement are approved.
John approved the four stories and explicitly requested creating the tickets in
GitHub. Publication is complete; implementation authorization remains separate.

Approved authorities:

- [Product/design paired baseline · 46de2ac](https://github.com/johnbenz13/NavigationFlight/blob/46de2ac82d85a04efababed1f82253546667eac5/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md).
- [Technical agreement · e0bd553](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md).
- [Approved exact Figma state/reuse inventory · 23:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24),
  [retained inspected images and hashes](../design-coverage.md).

## Four user-story slices

| Order / tracker | Independently demonstrable outcome and full draft | Genuine blockers |
| --- | --- | --- |
| 1 · Reconcile #211 | [Fly Armed route consistently](01-fly-armed-route.md): automatic operational Next leg, map roles/labels, current regular controls, accepted Manual/Assisted/recovered aids and operational geometry. Preserve delivered preparation in #232. | Existing #207/#232 are closed; no new open blocker. |
| 2 · Reconcile #210 | [Durable departure/rejoin Undo](02-boundary-undo.md): ordinary offer, complete restoration, schema5, journal interpretation, retry/recovery and compatibility. | Existing #208 is closed; no new open blocker. Independent of #211. |
| 3 · #256 · child of #212 | [Debrief route history](03-debrief-route-history.md): sequence-selected route/action/Undo evidence with or without GPS in existing replay shell. | #210 supplies validated journal groups and schema5 fixtures. |
| 4 · #257 · child of #212 | [Diagnostic v2 evidence](04-diagnostic-evidence.md): full accepted route/action fact round-trip through real exporter/codec, strict v1 compatibility and unchanged GPX. | #210 supplies validated journal groups and schema5 fixtures. Independent of Debrief child. |

1. **As a pilot, I want to fly my Armed amendment using the normal Cockpit.**
   Preview the route I will fly, report departure, fly ordinary legs and rejoin;
   retain accepted values, aids and recovered state.
2. **As a pilot, I want to correct an accidental departure or rejoin report.**
   Undo restores route, target, continuous timer, checklist and map context,
   with durable correction and safe failure/retry handling.
3. **As a pilot, I want to review what happened during my amended Flight.**
   Select reported actions and distinguish route history from recorded track,
   including when GPS is unavailable.
4. **As a pilot, I want to export enough evidence to explain my amended Flight.**
   Export accepted route/values, reported actions and corrections through the
   existing flow, preserving observed-position-only GPX.

Retain #212 as [tracking parent](parent-212-update.md), preserving its original
requirements and history. Its two children together fulfill its original outcome;
it is not a fifth implementation ticket. Parent closure waits for both merged
children and mapped acceptance. Do not reopen #224 or create another umbrella.

```mermaid
flowchart LR
    Flying["#211 · Flying, preview and map"]
    Undo["#210 · Durable boundary Undo"] --> Debrief["#256 · Debrief"]
    Undo --> Export["#257 · Diagnostic v2"]
```

Arrows mean implementation prerequisites, not preferred coding order. #211 and
#210 can run independently. #210 owns notice/restoration while #211 owns Cockpit
map palette/preview; compare each ticket’s changed regions, not an unrelated full
frame. Debrief and diagnostic consume source journal interpretation, not each
other’s view models or serialized output.

No all-schema, all-UI, all-tests or empty prefactoring slice is proposed. Schema5
and the shared journal interpretation land with functioning Undo. Diagnostic v2
lands with actual exported/validated files. Debrief lands with visible sequence
selection. Each slice owns its necessary tests, failure/recovery work and docs.

## Requirement → slice → design → verification

| Product requirement | Responsible slice | Exact approved design / reuse | Verification group(s) |
| --- | --- | --- | --- |
| FA-01 · Unarmed has no operational effect | #211 | Current regular/preparation patterns; D02 contrasts only Armed | FT-01/02 and ordinary/preparation regression |
| FA-02 · Scheduled Armed departure and progression | #211; Undo in #210 | D02, C02/C03; normal Identify/Reach and pencil | FT-02/03/05/08/09/11 |
| FA-03 · Automatic operational successor | #211 | C01/D02; existing NextLegPreparationCard and focus | FT-02 plus preview/focus interaction |
| FA-04 · Regular controls, accepted values and geometry | #211 | C02–C05 map/data; checklist/revisions/Previous leg/Position Check references in 23:24 | FT-03/04/05/11/12/17 |
| FA-05 · Retained route/rejoin/final completion | #211 regression; #210 Undo | C04/C05; Manual Ready reuses C02/ordinary Ready | FT-05/06/08/09/15 |
| FA-06 · Boundary Undo | #210; history in #256/#257 | C05 notice; D02/C04 restore; native failure/recovery and secondary rules | FT-06/07/08/09/13/14/15/17 |
| FA-07 · Captured Assisted/Manual flying aids | #211 | C03/C08/C09; current drift control | FT-10/11 and restored mode/value tests |
| FA-08 · Single activated amendment | #211/#210 guard regressions; repeated capability deferred #255 | Existing accepted inspection; no additional editor | FT-09; no second independent activation, same-amendment re-report supported |
| FA-09 · Debrief/export | #256/#257 | C06/C07 + standard secondary Debrief; export UI unchanged | FT-13/14/16/17 |
| FA-10 · Durable/recoverable consistency | Each slice for its changed path; #210 owns new journal semantics | Native failure/recovery rules 23:24; C02/C03/C05 restored states | FT-03/05/08/09/14/15 |
| FA-11 · Optional notes via accepted inspection | #211; exported accepted facts in #257 | Existing AP-12/23:24; no persistent new notes field | FT-04/09/14 |

All FT-01–FT-17 groups have an implementation owner. UI tickets contain their own
enriched visual checklist; there is no second visual handoff. Exact node IDs and
device/state fixtures are in those same drafts. Nonvisual diagnostic work declares
why no new Figma screen is needed and preserves existing export controls.

## Prior issue reconciliation

- #211’s current preparation portions remain fulfilled by closed #232. Expand its
  remaining flying contract to include the newly approved Next leg/map gap and
  scoped #220 operational-geometry/usability verification. Keep existing controls.
- #210’s old Start Now UI/Undo-entry clauses are superseded for this delivery by
  scheduled departure and the approved one-activation scope. Keep legacy replay
  compatibility. Native failures replace historical yellow-panel references.
- #212 keeps its original Debrief/diagnostic requirements; delegate them explicitly
  to two native child issues. Preserve closed #209 and open #210 prerequisite
  history. Do not silently close parent when only one child is delivered.
- #220 stays open for its separately tracked unrelated recording-library assertion
  and any other still applicable work. Current owner exclusions for screen readers
  and maximum text on small iPhones prevail. Do not import those old gates.
- #224 stays closed at John’s requested preparation boundary. #255 remains open
  deferred scope, not an implementation blocker for this delivery.

## Approved publication and delivery rules

John approved these publication steps and relationships:

1. Publish a committed immutable ticket-contract checkpoint, then update #211 and
   #210 to the approved contracts, retaining original markers/history links and
   explicitly superseding conflicts. No duplicate issues.
2. Reconcile #212 as source/tracking parent; create its Debrief and diagnostic
   children in that order with native parent relationships. Resolve actual IDs
   before updating the parent’s checklist/plan links.
3. Add native blocked-by #210 relationships to both children; preserve existing
   predecessor relationships. Use explicit `Blocked by: #210` only if native
   dependencies are unavailable. Inspect remote state after uncertain writes
   before retrying, avoiding duplicate children.
4. Use `enhancement` plus `ready-for-agent` for fully specified #211/#210 once
   approved and their closed prerequisites are verified. The children remain
   `enhancement` without a readiness label until #210 closes. The tracking parent
   is not an implementation-ready entry. Do not create a new label vocabulary.
5. Read back all issue bodies, parent/dependency relationships and labels. Record
   actual IDs/URLs and rerun the coverage mapping; do not mark publication complete
   from a successful create response alone.

Readiness is specification/readiness status, not permission to code. The user’s
current instruction continues planning; no source change/build/test/simulator
work is authorized by ticket preparation. Once implementation is separately
authorized, follow the repository ticket workflow and exact pre-edit visual
contracts, run each slice’s checks, and post acceptance evidence. Objective checks
require passing evidence; visual/mixed checks require explicit owner acceptance.
Issue closure follows merged PRs unless John explicitly chooses otherwise.

## Approval record

John explicitly approved the user-story breakdown and requested GitHub publication
on 2026-11-29, including expansion of #211, #212's two children and the two #210
blocking edges. Implementation remains separate. Product/design/technical
agreements and #255’s deferral are preserved.

## Publication readback · 2026-11-29

Published stories: [#211](https://github.com/johnbenz13/NavigationFlight/issues/211),
[#210](https://github.com/johnbenz13/NavigationFlight/issues/210),
[#256](https://github.com/johnbenz13/NavigationFlight/issues/256) and
[#257](https://github.com/johnbenz13/NavigationFlight/issues/257).
[#212](https://github.com/johnbenz13/NavigationFlight/issues/212) retains the original
requirements and is the native parent of #256/#257. Both children are natively
blocked by #210. Existing closed prerequisites are preserved.

Exact issue bodies, native relationships and labels were read back and verified;
see [publication evidence](../../evidence/ticket-publication.json). The immutable
approved ticket contracts are at `4fc5a967235f986a0d40ee0482b63c6d34bd27aa`.
#211/#210 carry `enhancement` and `ready-for-agent`; #256/#257 and parent #212
carry `enhancement` only. #224 remains closed; #255 remains open and deferred.
