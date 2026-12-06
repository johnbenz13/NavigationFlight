# Correct the empty Flight Plans Add control spacing

Outcome: the center Add action has balanced native symbol/text spacing and an
adequate touch area, while opening the same Flight Plan importer.
Blocked by: [01 shared action components](01-flight-plan-actions.md), plus the
immutable baseline/readiness gate. No dependency on ticket 02.
Product requirements: Behavior 1–3, 8–9 and approved Pass 04 empty-state Add.

## Scope and integration contract

In `NavigationFlight/Features/FlightPlans/FlightPlansFeatureView.swift`, use the
shared primary action at intrinsic width and native Large content size in
`FlightPlansEmptyView`’s `ContentUnavailableView` actions. Use a system plus/Add
label. Add identifier `empty-add-flight-plan`; retain toolbar `add-flight-plan`.
Keep the same importer handler and native toolbar action. Preserve loading
ProgressView, folder, description, import error handling and offline semantics.
Do not add a new loading state or broaden the toolbar/navigation makeover.

## Visual contract and reproducible setup

[Approved Add frame 91:99](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=91-99),
action 91:103, [retained render](../empty-add-spacing.png) and
[Pass 04 record](../pass-04-state.json) were inspected during planning.
Map Add to the shared primary/intrinsic control using native system label
spacing. The specimen is approximately 50 points high; 140-point width is
illustrative, not a hardcoded app-wide width. Do not expand it across the screen
or shrink its label independently of the system control.

| Region/state | Target/reuse decision | Reproduction |
| --- | --- | --- |
| Empty center Add | 91:99 / 91:103 | Fresh UUID `NAVIGATION_FLIGHT_UI_TEST_LIBRARY_ID`, no seeded plans; Flight Plans tab |
| iPad portrait/landscape and phone portrait | Same approved native intrinsic sizing rule; surrounding layout retained | Empty fixture on each baseline variant |
| Loading | Existing ProgressView pattern, no restyling | Existing loading state; verify Add remains conditionally replaced as before |
| Importer cancel/error | Existing system importer and feature error pattern | Tap center Add, cancel; exercise existing invalid import path |
| Toolbar Add, folder and explanatory text | Existing pattern unchanged | Same empty state; verify both entry points remain available |

## Acceptance and test contract

- [ ] Center Add has native balanced plus/text spacing, readable unclipped label,
  intrinsic width and at least a 44-point touch area on all baseline variants.
- [ ] Both Add controls remain distinguishable in automation and invoke the same
  importer; cancel leaves the empty state usable and does not create a plan.
- [ ] Existing loading and invalid-import handling remain intact; no new success
  or persistence semantics are introduced.
- [ ] Surrounding folder, copy, native navigation and toolbar action remain intact.
- [ ] Component inventory records this consumer; exact-node/rule evidence passes
  objective checks and John explicitly accepts the rendered spacing.

Extend `testFreshLaunchShowsEmptyFlightPlans` to identify and measure center Add,
open the importer and cancel. Retain the toolbar assertion. Add focused coverage
for import failure/loading preservation only where existing tests do not cover
the affected branch; inspect fixtures and launch arguments before execution.
Reuse existing UUID-isolated library fixture, not production state injected for
visual tests. The supplied screenshot establishes a spacing complaint, not a
runtime-proven cause; simulator evidence verifies the proposed correction.

## Authority and implementation gate

Published as [#288](https://github.com/johnbenz13/NavigationFlight/issues/288).
Breakdown and GitHub publication approved by John, 2026-12-06 (“approved”).
Implementation remains separately authorized.
Parent scope: roadmap IMP-02/IMP-03 (no GitHub parent issue identified yet).
Inspected source: `8c3efd70eba9b30a396b53f460a2a1484141d9c2`.
[Product spec](../../../features/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS_SPEC.md),
[approved technical design](../../../technical/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS-TECHNICAL-DESIGN.md).
Technical approval: John, 2026-12-06, “approved”.

Before implementation, resolve the immutable published spec/design reference and
pass the repository ticket readiness and pre-edit visual-contract gates. No
commit/push is authorized by the technical approval; publication was separately
approved.
At publication, resolve any existing source issue and preserve its parent links;
use native blocker relationships or explicit issue links. Do not apply
`ready-for-agent` while readiness blockers remain.

## Validation scope and delivery evidence

Carry the [approved scope record](../../../features/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS_SPEC.md#validation-scope-record):
iPad Pro 11-inch portrait and landscape, iPhone 16 Pro portrait, default system
text size. Preserve existing scaling and accessibility metadata. Larger Text,
new screen-reader audits and iPhone landscape excluded; no exceptions. Check
legibility, contrast, non-color distinctions and minimum 44-point touch regions.
Check Reduce Motion if new motion is introduced. Heading/amendment editors,
map gestures, persistence and broader IMP-05 migrations excluded.

Planning permits documentation checks only. Future implementation requires an
Xcode build, focused tests in Routine, affected simulator interactions and
`git diff --check`. Inspect test bodies/helpers/relaunch arguments before running;
register new methods in the routine inventory/plan. These are future checks,
not passing results. Record exact Figma node, device/orientation, simulator image
and objective result for each comparison; owner visual acceptance remains a
separate unchecked criterion. Post the acceptance-to-evidence mapping on the
issue before reporting completion. Close only after merge unless John directs
otherwise. Update the product inventory and technical notes with delivered
consumers, exceptions and evidence; preserve historical designs and approvals.
