# Story 2: Collapse the iPhone console while retaining the timer and primary action

Status: approved and published as [#321](https://github.com/johnbenz13/NavigationFlight/issues/321), 2026-12-12. Blocked by: no other story.

Starting condition: iPhone Pro portrait with the normal console expanded.

1. Collapse the console.
2. Read the timer and use the current primary action.
3. Expand it to inspect instruments or Position Check.
4. Leave/return to Cockpit and relaunch using the same disposable preferences identity.

Expected: the explicit choice persists; collapse releases map space without changing
Flight timing, progression or camera. iPad console presentation stays unchanged.

![Before: owner-provided current iPhone console](../assets/owner-iphone-console-2026-12-11.png)

![Approved expanded target: preserve source body spacing and columns](../assets/restored-phone-expanded.png)

The expanded body is a fidelity contract. Collapsed target is linked below; a
retained standalone collapsed preview is not available, so inspect its exact frame.

## Behavior, design and reuse

Requirements: CT-06/07/12/14; technical T-01/07.
- Active collapsed [331:886](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-886).
- Ready expanded/collapsed [331:978](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-978),
  [331:1148](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1148).
- Approved source-faithful expanded body [322:859](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=322-859),
  component 322:675; long route [331:1264](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1264).

Reuse the existing timer and state-derived primary-action builders, frequency cards
and Position Check. Keep the header changes of Story 1 separate if not yet landed;
shared file edits alone do not block this story. Reference extents are 268pt expanded
and 72pt collapsed at 402×874. Derive actual map space from safe container bounds.

Initially expanded. Persist explicit choice via existing Settings; iPad ignores
it. Collapse only the normal phone console; keep amendment layout and restore the
normal preference on exit. No new row, styles or secondary actions in collapsed view.

## Implementation and verification

Extend AppPreferences/PreferenceChange/DiskSettingsStore and the existing layout
policy. Failure keeps the previous effective preference and uses the existing
save-failure pattern without masking operational alerts. Retain alerts outside
the collapsed/expanded view branch.

Fixtures: one-leg Ready/Active progression; completed/summary state; long Hebrew
route; Position Check and failure/recovery fixtures. Relaunch tests reuse the
same disposable storage identity rather than generating a new library each time.

- [ ] Default/remembered choice and failed save/Retry pass disk/controller tests.
- [ ] Timer, correct primary action and 44pt expand remain available when collapsed.
- [ ] Ready, Active and completed actions reuse existing state logic.
- [ ] Original expanded margins/gaps/columns/colors are preserved; no extra
      console-to-tab spacer is introduced.
- [ ] Collapse gives map remaining space and preserves MapLibre identity/camera.
- [ ] Position Check, recording/recovery confirmations and checklist behavior
      remain available when appropriate; no prompt is hidden or approved by collapse.
- [ ] iPad portrait/landscape and narrow-iPad layout do not become phone layouts.
- [ ] Reduce Motion remains usable; Hebrew fits at default text size.
- [ ] Human accepts approved expanded/collapsed region comparisons.

Extend Settings and CockpitRestingLayoutPolicy tests; adapt compact resting-console
UI coverage without removing its expanded-state assertions.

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
