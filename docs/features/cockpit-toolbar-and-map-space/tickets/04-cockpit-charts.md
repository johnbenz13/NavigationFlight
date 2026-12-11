# Story 4: Provide phase-aware cockpit charts and remembered selections

Status: approved and published as [#323](https://github.com/johnbenz13/NavigationFlight/issues/323), 2026-12-12. Blocked by: Story 1's direct chart entry
and presentation integration. No external chart-producer dependency. Phase defaults and saved choices stay in
one story so no intermediate dead selector or substitute navigation is shipped.

Starting condition: a loaded Flight without saved chart choices.

1. Before Start leg, open Flight charts: departure procedures and circuit appear.
2. Start navigation and reopen: arrival procedures and circuit appear.
3. Continue through a later Ready leg or recover the Flight after relaunch.
4. Keep an already-open PDF visible while phase or catalog data changes.

Expected: phase changes once on first successful Start leg; later Ready legs do
not restore departure charts. An open PDF remains unchanged.

![Target: departure defaults from actual role tags](../assets/panel-337-234.png)

## iPad chart designs

This story covers iPad portrait/landscape as well as iPhone portrait. The approved
iPad designs keep charts in a panel over the map and retain the existing console.

![Approved iPad: arrival procedures and circuit](../assets/ipad-charts-arrival.png)

[Open arrival list frame 341:1943](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-1943).

![Approved iPad: only saved cockpit charts](../assets/ipad-charts-selected.png)

[Open selected-only list frame 341:2117](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-2117).

![Approved iPad: chart-selection draft with Save and Cancel](../assets/ipad-charts-chooser.png)

[Open chart chooser frame 345:1972](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=345-1972).

These are approved Figma renders, not runtime captures. For landscape, preserve
[the approved landscape map/side-rail composition](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=314-297)
and the same iPad panel contents and behavior. There is no separately approved
landscape chart-panel frame; native placement, clear controls and rotation must be
verified at implementation. Do not treat the phone sheets as the iPad layout.

## Behavior, design and reuse

Requirements: CT-07/08/10/12; technical T-03/04.
- Departure [337:234](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-234).
- Arrival [337:348](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-348).
- No default [337:576](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-576);
  partial default [337:777](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-777).
- iPad list [341:1943](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-1943).


Reuse source chart-row treatment/component 336:229, strict endpoint matching and
current PDF viewer/errors. Filter role tags directly, deduplicate IDs and retain
catalog order. Missing circuit does not hide available procedures.

## Implementation and verification

Use Flight.hasRecordedLegTiming, including recovered Flight reconstruction; no
persisted phase flag, new recording event or physical-flight heuristic.
Pin viewer selection/snapshot outside the changing list. Back recomputes the list
and restores row focus only if present. Position Check and Flight exit cancel
pending modal transitions.

Fixtures: published pinned llhz/llib roles; synthetic multi-role/shared-endpoint
and absent/conflicting identifiers; failed Start leg; manual progression;
amendment/rejoin; recovered journal and missing/unreadable chart fixture.

- [ ] Departure-or-circuit/arrival-or-circuit resolve exactly once per identity.
- [ ] Successful first start switches phase; failed start, later Ready, reach Undo
      and recovery follow the agreed contract.
- [ ] Missing endpoint/circuit/default uses the approved explanation/recovery region.
- [ ] Open PDF survives phase/catalog change; Back/Close and canceled transitions work.
- [ ] No change to imported route, timing or recording evidence.
- [ ] Resolver, chart lifecycle and recovery tests plus affected UI checks pass.
- [ ] Human accepts chart list/default/error comparisons.

The complete defaults-and-selection flow is the delivery unit. Do not split it
into an incomplete UI or ship a substitute recovery action.


## Save and recover an explicit selection

Starting condition: review a Flight Plan before loading, or return to its review
during a Flight.

1. Open Choose cockpit charts and select endpoint or other catalog charts.
2. Save, then open Flight charts: only the selection appears.
3. Edit and Cancel; the previous selection remains.
4. Clear all choices and Save: phase defaults return.
5. Relaunch, encounter unavailable charts or a failed Save, and Retry or replace them.

Expected: choices persist per Flight Plan, apply to its loaded Flight and future
loads, remain isolated from other plans and never overwrite navigation evidence.

![Target: explicit selection draft with Save/Cancel](../assets/panel-338-1025.png)

## Saved-selection behavior, design and reuse

Requirements: CT-07/08/09/10/11/12/14; technical T-03/05/06.
Approved states:
- Selected-only list [337:469](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-469).
- Draft/defaults/save failure [338:1025](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1025),
  [338:1148](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1148),
  [338:1271](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1271).
- Browse/catalog failure [338:1398](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1398),
  [338:1658](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1658).
- Selected unavailable [337:664](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-664).
- Review entry before/during Flight [338:1755](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1755),
  [338:1760](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1760).
- iPad selected list/draft [341:2117](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-2117),
  [345:1972](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=345-1972).

Use the same chooser from review and cockpit. Insert only the new review section
after the information card and before unchanged Load/Continue actions. Reuse
chart rows, native sheet/stack behavior and existing viewer errors. Endpoint
charts first; full catalog browsing retains the same draft. No new keyboard flow.

## Saved-selection implementation and verification

Add plan-UUID-keyed selection persistence, disk/in-memory/failing adapters and
shared controller at app composition. Versioned atomic per-plan records hold unique
IDs and last-known names for unavailable rows. Keep imported fplnav bytes, revision
matching and recording journal unchanged. Retain preferences when a loaded plan
is removed from the library; no orphan-cleanup feature.

Revision-checked Save publishes only after durable success. Failure/collision
retains draft and committed choices. Retry reloads revision before explicit
resubmission. Catalog failure disables Save. Preserve corrupt/future bytes with
recoverable error; do not reset an unknown saved selection to defaults.
Validate captured plan/draft/request identity after awaits; late completion
cannot dismiss a newer chooser or modify another Flight's presentation.

Fixtures: two plan UUIDs plus same-UUID revision; available and missing IDs;
empty selection; failure/corruption/stale revision adapters; catalog replacement;
one disposable storage identity across relaunch.

- [ ] Selection overrides both phases, persists across relaunch/future loads, and
      changes the matching active plan without route reload.
- [ ] Cancel, clear-to-defaults, duplicate IDs and endpoint/full-catalog draft behavior pass.
- [ ] Unavailable explicit choices remain identifiable and removable with Retry/replacement;
      defaults never silently replace them.
- [ ] Failed Save/load, corrupt/future storage, stale revision and late completion
      preserve the stated data and presentation invariants.
- [ ] Old open PDF remains stable when choices change; return shows recomputed list.
- [ ] Imported source bytes and recording evidence remain unchanged.
- [ ] Store/controller/resolver tests and review/cockpit/relaunch UI scenarios pass.
- [ ] Human accepts review entry, chooser, list and recovery comparisons on
      iPhone portrait and iPad portrait/landscape.

Document delivered behavior and complete the feature's CT-01–14 evidence map
without treating other stories' assertions or visual approval as runtime proof.


## Shared delivery contract

- Product/design/technical approvals: John, 2026-12-11. Breakdown approved by John, 2026-12-12.
  Publication authorized by John, 2026-12-12. Implementation remains unauthorized.
- [Product requirements and approval history](../../COCKPIT-TOOLBAR-AND-MAP-SPACE_PLAN.md).
  [Technical contract](../../../technical/COCKPIT-TOOLBAR-AND-MAP-SPACE_TECHNICAL.md).
  [Design inventory](../DESIGN-REVIEW.md). Source baseline:
  `2bbeefcf7d100282f87de14534a541e7a3bc9c53`.
- Scope record: reuse the plan's validation scope. Default text size; iPad Pro
  11 portrait, iPad landscape and iPhone Pro portrait. No Larger Text, new
  screen-reader audits or iPhone landscape. Preserve existing support.
- Application examples are fixtures, never hardcoded operational defaults.
  Keep existing labels/identifiers where meaningful; revise obsolete entry-path
  helpers without weakening underlying behavior assertions.
- Before editing, follow ticket-workflow's visual-contract gate: capture the
  relevant current app state, inspect exact approved nodes and identify unchanged
  regions. Historical source/Figma evidence is not a new runtime baseline.
- Acceptance checkboxes remain unchecked until implementation evidence exists.
  Human visual judgment requires John's explicit acceptance separately.
- On authorized implementation: focused tests, Xcode build and affected simulator
  interactions; final `git diff --check`. Do not execute those during planning.
  Update owning feature documentation to distinguish delivered and future behavior.
- Publication prerequisite: shareable product/technical revision and accessible
  preview links. These drafts use local image embeds; replace with published
  accessible assets on GitHub. No issue numbers, labels or dependencies have been
  published. No parent issue has been supplied.
