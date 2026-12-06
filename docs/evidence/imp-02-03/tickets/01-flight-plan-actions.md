# Shared action components in Flight Plan review

Outcome: the pilot sees consistent primary, update and destructive actions in
Flight Plan review, with the same workflow behavior and readable consequences.
Blocked by: immutable baseline/readiness gate only; no sibling dependency.
Product requirements: Behavior 1–4, 6, 8–9. Behavior 7 is excluded IMP-04.

## Scope and integration contract

Introduce the presentation-only action family under
`NavigationFlight/Features/Shared/Actions/` and migrate the action region in
`NavigationFlight/Features/FlightPlans/FlightPlanReviewView.swift` together.
Proposed interfaces are `FlightActionButton`, emphasis/width policies,
`FlightActionGroup` and `FlightDestructiveActionSection`, as specified in the
technical design. Use native styles, roles, enabled-state propagation and Large
content-control sizing. Native pressed feedback is not a custom opacity rule.
Provide local previews grouped by component and variations; no production gallery
route is needed. Record the Figma-to-code mapping and remaining consumers.

`FlightPlanInspectionPresentation` continues to choose labels, consequences and
actions. Caller retains stable action identities, disabled guards, `onAction`,
`onRemove`, identifiers and all confirmations. Keep library removal separate from
Flight Actions. Keep the existing review ScrollView and map split. No domain
command model, async loading state or persistence change belongs in the component.

## Visual contract and reproducible setup

Use [NF/Action gallery 77:47](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=77-47)
(component 77:46; footer 79:98) and
[Flight Plan integration 161:17](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=161-17).
Retained [integration render](../integration-flightPlan.png) and
[node/state record](../integration-state.json) were inspected during planning;
implementer must retrieve the authoritative current nodes before editing.

| Region/state | Exact target in integration file | Fixture/navigation |
| --- | --- | --- |
| Loaded primary/helper and Flight Actions | 160:313 iPad portrait; 160:421 landscape; 160:504 phone | `launchFlightPlans(seedData: [data], loadedPlanData: data)`, tap saved row |
| Update secondary | 160:581 iPad; 160:691 phone | Saved revision from `changingRevision(in:by: 60)`, original loaded |
| Saved, not loaded and separate removal | 160:770 | `launchFlightPlans(seedData: [data])`, tap row |
| Disabled actions/helper | 160:841 | Existing request-in-flight availability; use deterministic preview/fixture to hold disabled state |
| Scrolled loaded/update/disabled | 163:34, 163:105, 163:177 respectively | Scroll the same review to reveal all action groups |
| Confirm/cancel, removal dialogs and errors | Existing feature-owned native patterns; preserve | Protected loaded-flight fixture and existing error paths |

Primary and update actions fill their action region; helper text stays associated
with its action; destructive actions retain red semantic styling and section
separation. Reuse surrounding cards, map, headings and system dialogs unchanged.
The phone study is a compact adaptation, not permission to hardcode its frame
width on iPhone 16 Pro. Use the baseline devices and the approved layout rules.

## Acceptance and test contract

- [ ] Shared components and the review consumer ship together; preview variants
  demonstrate primary/secondary/plain, native destructive/cancel, intrinsic/fill
  and enabled/disabled states without new app navigation.
- [ ] Load creates a ready Flight; Continue returns without changing progress;
  update adopts the saved revision and restart retains the loaded snapshot.
- [ ] Protected confirmation cancellation preserves inspection/Flight; confirmation
  retains existing behavior. Removal remains a separate library operation.
- [ ] Disabled actions cannot fire; labels/helpers are readable and reachable,
  including long and mixed Hebrew/English content and scrolled destructive groups.
- [ ] Existing identifiers and native pressed/disabled semantics are preserved.
- [ ] Component inventory identifies these migrated consumers and explicit
  Heading/amendment and IMP-05 exclusions.
- [ ] Exact-node simulator comparisons pass objective checks on the baseline;
  John explicitly accepts the rendered visual result.

Retain/run existing UI tests `testListInspectionLoadCreatesReadyFlightInCockpit`,
`testReturnToCockpitAndBackRetainsInspection`,
`testRestartKeepsLoadedSnapshotAndLoadUpdatedPlanAdoptsSavedRevision` and
`testProtectedRestartRequiresConfirmationAndCancellationPreservesInspection`.
Add focused assertions/coverage for disabled activation, wrapping, scrolling,
removal separation and touch areas. Reuse deterministic plan fixtures; inspect
whether existing fixture controls can hold request-in-flight before proposing a
DEBUG-only seam. No production busy flag solely for tests. Do not add unit tests
that only duplicate appearance constants; use Swift Testing if domain logic
unexpectedly changes, and reassess scope first.

## Authority and implementation gate

Published as [#286](https://github.com/johnbenz13/NavigationFlight/issues/286).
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
