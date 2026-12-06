# Native Close and shared Open Debrief in completed Flight summary

Outcome: the pilot closes the summary with a standard top-trailing Close control
and opens Debrief with the shared primary action, preserving the ended Flight.
Blocked by: [01 shared action components](01-flight-plan-actions.md), plus the
immutable baseline/readiness gate. No dependency on ticket 03.
Product requirements: Behavior 1–5, 8–9 and approved Pass 04 Close exception to
Behavior 2’s existing-label preservation.

## Scope and integration contract

In `NavigationFlight/Features/Flights/FlightCompletionSummaryView.swift`, introduce
a local `NavigationStack` for a native toolbar and `Button(role: .close,
action: onReturn)`; no path or destinations. Retain the overlay owner in
`CockpitFeatureView`, tab-bar behavior and `onReturn` callback. Do not use
`dismiss()` or convert to a sheet. Preserve `completion-return-to-flight` on
Close and `completion-open-debrief` on the shared full-width primary action.

Remove the old content return pill. Measure content inside the toolbar container
and preserve the five-slot custom layout contract. Recheck available map/details/
action height without cropping controls. Keep summary content/route evidence,
continuation, failure/retry alert and full-screen Debrief ownership unchanged.
No changes to continuation ordering, data or persistence are authorized.

## Visual contract and reproducible setup

[Pass 04 board 89:232](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=89-232),
[retained render](../summary-close-board.png) and
[node record](../pass-04-state.json) were inspected during planning. Close uses
the native circular xmark toolbar treatment, independently of content button
styling. Reuse native system geometry/material; do not draw a fake glass circle.
Open Debrief maps to NF/Action primary, fill. All other controls reuse existing
feature patterns, not an additional makeover.

| Region/state | Exact node in summary file | Reproduction |
| --- | --- | --- |
| Normal iPad portrait | 89:235; Close 89:304 | Existing `completedSummaryPlanData` cockpit fixture; complete/open summary |
| iPad landscape | 89:313; Close 89:386 | Same fixture, landscape as `verifyCompletedSummary` |
| iPhone portrait | 89:392; Close 89:458 | Same fixture, portrait baseline |
| Manual/no recorded track | 89:465; Close 89:532 | `verifyCompletedSummary(mode: "manual")` setup |
| Partial track | 89:538; Close 89:607 | `verifyCompletedSummary(mode: "partial")` setup |
| Debrief loading/error and continuation retry | Existing native feature patterns; preserve | Existing summary Debrief outcome fixtures and continuation failure path |

Preserve historical-map meaning, unavailable values and continuation visibility.
Source frames are design references, not fixed runtime dimensions. If toolbar
height prevents the approved content hierarchy on a baseline device, report the
design discrepancy before making a user-visible layout compromise.

## Acceptance and test contract

- [ ] Native top-trailing Close replaces the gray return pill; no back history is
  introduced. It remains visible, hittable and at least 44 points in touch area.
- [ ] Close invokes existing return behavior once, reveals the ended read-only
  cockpit and allows reopening the same summary without data mutation.
- [ ] Shared Open Debrief opens the same completed Flight; error/retry/cancel
  preserve existing navigation and summary identity.
- [ ] Continuation and its retry/failure handling retain existing behavior; Close
  does not continue or restart the Flight.
- [ ] Map, details and primary action remain usable after toolbar space is
  deducted, including normal/manual/partial summary states and landscape.
- [ ] Existing identifiers are retained and component inventory is updated.
- [ ] Exact-node simulator evidence passes objective baseline checks; John
  explicitly accepts the rendered result.

Retain/run `testCompletedFlightSummaryPrimary`, `testCompletedSummaryLandscape`
and `testCompletedSummaryDebriefFailureAndCancel`. Extend summary coverage with
Close placement/touch area, return/reopen identity and toolbar-height visibility
assertions. Reuse inspected `verifyCompletedSummary` manual/partial setups and
existing continuation retry coverage after checking their launch arguments. No
new timing or persistence test seam is required by this presentation change.

## Authority and implementation gate

Published as [#287](https://github.com/johnbenz13/NavigationFlight/issues/287).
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
