# IMP-02 / IMP-03 implementation ticket drafts

Status: technical design, enriched breakdown and GitHub publication approved by
John, 2026-12-06 (“approved” at each gate). Published issues are authoritative
implementation tickets; these local files retain their planning contracts.
No implementation begun.

## Proposed slices and blockers

| Draft | Demonstrable outcome | Blocking dependency |
| --- | --- | --- |
| [#286 Flight Plan actions](https://github.com/johnbenz13/NavigationFlight/issues/286) ([local](01-flight-plan-actions.md)) | Shared action family exercised in real Flight Plan review | Immutable published baseline and ticket readiness |
| [#287 Summary Close/actions](https://github.com/johnbenz13/NavigationFlight/issues/287) ([local](02-summary-close-and-actions.md)) | Native Close and shared Open Debrief with existing return behavior | 01 plus baseline/readiness |
| [#288 Empty Add](https://github.com/johnbenz13/NavigationFlight/issues/288) ([local](03-empty-flight-plans-add.md)) | Balanced native center Add with importer/cancel preserved | 01 plus baseline/readiness |

02 and 03 can proceed independently once 01 is delivered. No foundations-only
implementation issue, separate all-tests issue or heading-editor migration is
proposed. Parent and duplicate searches found no existing IMP-02/IMP-03 issue.
Native dependencies were created: #287 and #288 are both blocked by #286.
Published bodies, labels and dependency lists were read back and verified. All
three have `enhancement` and `needs-info`; no `ready-for-agent` claim is made.
Commit/push and application implementation remain separate authorizations.

## Requirement coverage

Behavior numbers refer to the
[product specification](../../../features/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS_SPEC.md#behavior).
Each linked draft embeds its exact-node state matrix, fixture, interface and test
contract; no separate visual handoff is needed.

| Requirement | Draft | Design | Verification |
| --- | --- | --- | --- |
| 1 consistent action roles | 01–03 | Gallery 77:47 plus consumer targets | Native states, previews, corresponding simulator images |
| 2 existing actions/availability/navigation | 01–03 | Existing feature patterns; Pass 04 explicitly replaces summary label/pill | Load/return/update/restart, Close/reopen, importer/cancel |
| 3 enabled/pressed/disabled; existing errors | 01–03 | Gallery states, review 160:841; native existing error patterns | Disabled nonactivation, native feedback, retained retry/cancel |
| 4 groups/consequences/destructive separation | 01 | Review loaded/update/scrolled targets | Wrapping, scroll/reachability and confirmations |
| 5 completed Debrief behavior | 02 | Summary 89:235/313/392, manual 465, partial 538 | Primary, landscape, failure/cancel and return/reopen UI tests |
| 6 review workflow state | 01 | Review 160:313/581/770/841 and adaptations | Existing load/revision/restart tests and disabled fixture |
| 7 Heading commit/cancel | Excluded IMP-04 | Historical studies only | Preservation boundary, no editor changes |
| 8 touch regions/readability | 01–03 | Native rules and exact consumer targets | Default-size baseline measurements and visual evidence |
| 9 explicit partial inventory | 01, updated by 02–03 | Gallery/component mapping | Delivered inventory and exclusions reviewed |
| Pass 04 native Close | 02 | Board 89:232 and child Close nodes | Top-trailing touch/return behavior plus owner visual acceptance |
| Pass 04 empty Add spacing | 03 | 91:99 / 91:103 | Baseline label/touch/importer checks plus owner visual acceptance |

## Evidence and approval state

Existing design records/renders were reused and inspected; no current simulator
comparison has run. Exact Figma nodes must be retrieved again at implementation
preflight. Existing dialogs/errors and unchanged surrounding regions have explicit
reuse decisions in each draft. Immutable spec permalink remains a readiness
blocker, not a reason to reopen the approved product/technical direction.

Carry the product validation scope unchanged. This phase uses plan-feature-tickets
and design-ticket, checks local document links and runs `git diff --check` only.
No new scope exceptions. Owner breakdown approval and publication authorization
were granted on 2026-12-06; all implementation acceptance boxes remain unchecked.

Remaining gates: publish the approved product/technical/evidence baseline at an
immutable reference, update the issues with accessible references, resolve ticket
readiness and obtain implementation authorization. No source changes, builds,
tests, simulator sessions, commits or pushes were performed during publication.
