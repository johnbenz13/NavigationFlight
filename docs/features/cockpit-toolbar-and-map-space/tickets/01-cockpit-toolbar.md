# Story 1: Clear the map header and provide direct cockpit tools

Status: approved and published as [#320](https://github.com/johnbenz13/NavigationFlight/issues/320), 2026-12-12. Blocked by: no other story.

With a Flight loaded, pilots can reach map focus, map display, charts and amendment
controls without the full-width header covering the chart.

Starting condition: iPad Active Flight or iPhone Ready/Active Flight.

1. Open Cockpit. Status, leg count and From → To share the existing console header.
2. Use fit-leg or arrival focus, then open Map display and toggle Drift lines.
3. Open Flight charts directly; enter amendment mode with the existing pencil.
4. In amendment mode, use Route input after Discard and before Arm.

Expected: the header is gone, direct controls work, and no presentation action
starts timing, reports a target or commits an amendment.

![Target B02: approved toolbar and console header](../assets/option-b02-ipad-portrait.png)

Target design, not a runtime screenshot. This story changes the map toolbar and
console header; Story 3 separately extends the map behind native iPad tabs.

## iPhone toolbar design

This story covers **iPhone Pro portrait as well as iPad**: remove the map header,
place leg identity in the existing console header, and use the vertical toolbar.
Preserve the approved original console body. Console collapse belongs to #321.

![Approved B06 iPhone portrait: vertical toolbar and existing expanded console](../assets/restored-phone-expanded.png)

Target design, not a runtime screenshot. [Open the approved iPhone frame](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=322-859).
Also verify [Ready](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-978),
[long Hebrew route](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1264)
and [hidden toolbar](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1346).
The Ready specimen shows pre-first-start pencil eligibility; preserve existing
amendment access on later Ready legs while a Flight is underway.

## iPad landscape toolbar design

This story covers iPad portrait and landscape. Preserve the existing landscape
side rail while moving map controls to the vertical toolbar and leg identity into
the console header. Native tab underlap remains #322's separate implementation.

![Approved iPad landscape: toolbar, map and existing side rail](../assets/adaptive-ipad-landscape.png)

Target design, not a runtime screenshot. [Open the approved landscape frame](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=314-297).
Keep Recording red and Frequency Plan blue/aligned; preserve source console spacing.

## Behavior, design and reuse

Requirements: CT-01/02/03/04/05/07/11/12/14; technical T-01/02/03/09.
Reuse existing focus requests, map selection, Drift lines preference, chart viewer,
amendment guards and route picker. Flight Plans tab navigation stays unchanged.
Charts retains its current contents until Story 4; the direct entry works now.

Exact approved targets:
- Main toolbar/header: [309:135](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=309-135);
  phone header/body [322:859](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=322-859).
- Map choices/Drift lines: [334:64](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=334-64);
  bundled-only [345:1856](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=345-1856);
  iPad on/off [341:1534](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-1534),
  [341:1745](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-1745).
- Settings default/alternate/failure: [339:1716](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1716),
  [339:1727](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1727),
  [339:1738](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1738);
  entry [339:1751](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1751).
- Hidden toolbar [331:1346](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1346);
  Route input [339:1758](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1758).

Reuse Apple's existing glass buttons and approved source map-choice component
343:1889. Keep pencil appearance, red Recording icon/text/chevron, blue aligned
iPad Frequency Plan and all console body proportions. Native sheets/panels,
map failures and Downloads routing retain their existing patterns. No new overlays.

## Implementation and verification

Extend CockpitPresentationState and existing Settings persistence. Add the narrow
empty-background-tap callback; the generic map interaction callback also fires
for gestures/plotting and is insufficient. Use cancellation and deadline generation
checks; toolbar panels pin visibility and dismissal starts a fresh four seconds.
Always visible is the default. Preserve map identity and Position Check camera state.

Reproducible fixtures: current llhz-llib navigation fixture for focus/chart entry;
navigation-map selection fixture with installed maps and bundled-only state;
partial amendment fixture for Route input; settings write-failure seam.

- [ ] Header removal and route placement match approved regions on all three targets.
- [ ] Every toolbar control has at least 44pt touch region; icons match approved choices.
- [ ] Map display groups maps/overlays, omits Charts and Flight Plan entries, preserves
      selected-row style and conditional Downloads.
- [ ] Preference round-trip, missing/invalid fallback, failed save and Retry pass.
- [ ] Deterministic tests cover 3.999/4 seconds, activity, panel hold, lifecycle,
      always-visible mode and canceled expiry.
- [ ] Empty-map tap reveals; waypoint taps, panning and amendment plotting retain
      their behavior without accidental reveal or report.
- [ ] Direct chart entry retains serialized sheet/viewer transitions and existing PDF errors.
- [ ] Route input appears only under existing amendment guards, in confirmed order;
      Undo/Discard/Arm behavior and later-Ready pencil eligibility remain intact.
- [ ] Flight Plans/Continue to cockpit and map focus regression checks pass.
- [ ] Human accepts rendered toolbar/header, panel and Settings comparisons.

Update obsolete Map tools and map-chooser UI entry helpers, presentation-state
tests and SettingsTests. Do not include deferred similarly named Larger Text cases.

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
