# Cockpit toolbar and map space · Story breakdown

Status: breakdown approved by John, 2026-12-12: “I approve the breakdown”.
Product, reviewed Figma and technical approach approvals remain recorded.
Four stories and the Story 4 → Story 1 blocking edge approved; not published.

[Continuing plan](../../COCKPIT-TOOLBAR-AND-MAP-SPACE_PLAN.md) ·
[Technical contract](../../../technical/COCKPIT-TOOLBAR-AND-MAP-SPACE_TECHNICAL.md) ·
[Approved designs](../DESIGN-REVIEW.md).

## Proposed stories

| Story | Demonstrable outcome | Blocking dependency |
| --- | --- | --- |
| [1: Clear the map header and provide direct cockpit tools](01-cockpit-toolbar.md) | Console route identity, direct controls, combined Map display, Settings visibility and amendment-only Route input | None |
| [2: Collapse the iPhone console while retaining the timer and primary action](02-collapse-phone-console.md) | More map space, unchanged expanded body, remembered presentation choice | None |
| [3: Extend the iPad cockpit map behind the native tab bar](03-ipad-tab-underlap.md) | Reclaimed top map area with native tabs/sidebar and safe controls | None |
| [4: Provide phase-aware cockpit charts and remembered selections](04-cockpit-charts.md) | Phase defaults plus complete selection, persistence, unavailable-chart recovery and review entry | Story 1 |

Stories 1–3 can each land as a scoped working change. Shared files may require
ordinary conflict resolution, which is not a product blocking edge. Story 4 builds
on Story 1's direct-entry/disclosure integration. Its phase defaults and saved
choices form one complete workflow; no dead chooser or substitute recovery route
is proposed between them. No standalone schema-only or tests-only tickets.

Each draft embeds relevant available previews, exact approved frame links,
unchanged-pattern reuse, fixture setup, proposed interfaces and unchecked
behavior/visual acceptance criteria. Local-only image embeds must be made
accessible before tracker publication.

## Requirement coverage

| Product requirement | Story | Design target | Verification |
| --- | --- | --- | --- |
| CT-01 remove header | 1 | B02 309:135; B06 322:859 | Scoped screenshots and absence of old map header |
| CT-02 leg identity | 1 | 309:135; 322:859; long route 331:1264 | Header footprint, Hebrew, no new phone row |
| CT-03 toolbar visibility | 1 | 331:1346; 339:1716/1727/1738/1751 | Fake-time deadline, tap routing, pinning, persisted preference/failure |
| CT-04 map display | 1 | 334:64; 345:1856; 341:1534/1745 | Selected map, Drift lines, map failures and Downloads |
| CT-05 amendment | 1 | 339:1758 plus existing workspace/picker | Route input order/guards; Undo/Discard/Arm and map-center regression |
| CT-06 phone collapse | 2 | 331:886/978/1148; 322:859 | Layout, remembered choice, correct primary action and visible prompts |
| CT-07 presentation invariants | 1–4 | Approved affected regions and existing operational patterns | Flight/timing/camera assertions and interaction checks |
| CT-08 chart phase/override | 4 | 337:234/348/469; 338:1148 | Roles, deduplication, first start/recovery, explicit selection, viewer stability |
| CT-09 selection lifetime | 4 | 338:1025/1398/1755/1760; 345:1972 | Per-plan disk persistence, drafts, cancel, same-UUID revision, plan switch |
| CT-10 missing charts | 4 | 337:576/664/777; 338:1271/1658 | Missing/default/explicit state, failed saves, Retry and replacement |
| CT-11 Flight Plan access | 1, 4 | Existing library/review; new section 338:1755/1760 | Tab preserves navigation; Continue to cockpit; source/route unchanged |
| CT-12 pilot usability | 1–4 | Each story's approved nodes | Default-size legibility/contrast, 44pt controls, relevant Reduce Motion |
| CT-13 iPad underlap | 3 | 309:135; 314:297; native sidebar pattern | Portrait/landscape, sidebar/rotation, viewport/camera and safe overlays |
| CT-14 unchanged presentation | 1–4 | B02/B06 and owner original screenshot | Pre-edit baseline and exact Figma/simulator comparisons; human acceptance |

All node IDs refer to the [stable feature file](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I).
The individual drafts contain direct node URLs and slice-specific test contracts.

## Readiness and publication

- Owner approvals: product, reviewed design and technical approach recorded.
- Approved: four-story granularity and Story 4 blocked by Story 1, John, 2026-12-12.
- Authorized: commit/push planning documents and publish the four issues, John,
  2026-12-12. Shareable revision and issue readback pending. Destination is GitHub
  `johnbenz13/NavigationFlight`, one issue per story.
  No source parent issue has been identified; do not invent one.
- Use native blocked-by relationships where supported, otherwise explicit issue
  links. Read back published bodies and dependencies before declaring publication
  complete. Issue numbers and labels are not yet assigned.
- Implementation remains unauthorized. Readiness labels are separate from permission
  to code; apply repository policy only after publication and blocker resolution.
- Each implementation begins with ticket-workflow preflight and current runtime
  visual baseline. Figma approval is not runtime verification.
- Acceptance remains unchecked until evidence and required human judgment exist.
  Merge/closure decisions remain separate; no PR is requested.

Validation for these local drafts: documentation/link review and `git diff --check`
only. No app tests, build or simulator run has been performed.
