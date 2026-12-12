# Issue 321 · Phone console collapse

## Validation scope and readiness

- Task: #321 only; baseline `0766701` on `feature/collapse-iphone-console`.
- Authority: issue #321 and approved CT-06/07/12/14, technical T-01/T-07;
  owner implementation, test, commit, push and PR authorization in this conversation
  (2026-12-12). This supersedes the plan's planning-only phase restriction.
- Current owner scope: AGENTS.md decisions dated 2026-11-26 and 2026-11-30.
  Default text size; iPad Pro 11 portrait/landscape, iPhone Pro portrait.
  Also check narrow iPad, Hebrew, 44pt controls, Reduce Motion and operational prompts.
- Excluded: Larger Text, new screen-reader audits, iPhone landscape. Preserve
  existing scaling and accessibility support. No new exceptions.
- Native blocker set empty; no textual story blockers or existing implementation PR.
  Remote fetched, main synchronized (`0 0`), branch created from synchronized main.
- Owner authorized stashing the two pre-existing Xcode user-scheme changes;
  stash `Preserve owner Xcode scheme changes before issue 321` remains intact.
- Skills: navigation-flight-implement, figma-design-to-code, figma-swiftui,
  device-interaction; SwiftUI guidance as needed. Exact tests selected after
  inspection of their bodies/helpers and routine scope inventory.
- Required verification: Settings persistence/controller tests, layout policy tests,
  app build, affected default-size UI flows and direct approved-design comparisons.
  Final diff check. Human visual acceptance, merge and closure remain with John.
- Unresolved owner decisions: none at preflight; record design/verification gaps below.

## Acceptance and verification ledger

Pending implementation. No acceptance criterion is yet verified.

## Pre-edit visual contract

Retrieved and directly inspected Figma design-context screenshots for file
`yvLXb8bUFBiZHqsag4hq6I`, nodes `331:886` Active collapsed, `331:1148` Ready
collapsed, `331:978` Ready expanded, `322:859` Active expanded (body component
`322:675`), and `331:1264` long Hebrew expanded on 2026-12-12.

- Collapsed: 402pt reference width; 72pt console, 12pt side/top and 8pt bottom
  insets, 8pt gaps, 90pt timer column, flexible 228pt primary action at 52pt high,
  44pt expand hit region with `chevron.up`. Timer caption2/headline, semantic
  secondary/primary colors; existing primary-action blue/14pt radius.
- Expanded: 268pt reference extent; existing 44pt header gains a 44pt
  `chevron.down` at trailing edge. Keep 12pt side inset, two equal columns with
  8pt gutter, existing instrument/frequency/action builders, typography and colors.
  Body data and operational state remain dynamic. No new image asset: map/chart,
  overlay, status, tabs and SF Symbols reuse existing native/project rendering.
- Current Ready runtime inspected before UI edits: 402×874, map y62 height451,
  heading/timer columns x12/205 y561, ETA row y617, frequencies y671 h40,
  primary y719 h52. Source screenshot captured by device session at 09:29:45.822.
  Source body builders remain authoritative for unaffected metrics/gaps. Difference
  from design reference: 278pt allocated console with excess bottom space; reduce
  phone normal allocation to268, without adding tab/home-indicator padding.
- Active/Ready/completed transitions reuse `compactDestinationAction`. Completed
  secondary continuation requires expansion; keep summary/navigation-complete
  primary available. T-07 governs these conditional states. Amendment ignores the
  collapse preference and restores it on exit. iPad ignores it regardless of width.
- Deterministic reproduction: existing UI plan fixture/disposable library identity;
  Ready → toggle → Start → checklist → Active → identify/reach → completion;
  expansion restores Position Check/frequencies/recording and checklist access.
  Save failure banner is outside conditional console and does not own modal alerts.

| Criterion | Observable result | Fixture / verification |
| --- | --- | --- |
| Default/remembered/failure | Effective choice changes only after durable save; Retry/reload | SettingsTests + same-identity UI relaunch |
| Timer/action/44pt | 72pt row, current state action, tap target | Ready/Active/completed UI captures |
| Expanded fidelity | Existing columns/gaps/styles; header-only toggle | Baseline and exact Figma region comparison |
| Map invariants | +196pt map height; same renderer/camera/timing | Camera/renderer telemetry UI assertions |
| Prompts/Position Check | Existing checklist/recording confirmations preserved | Expand, disclose/cancel, next action; failure/recovery fixtures |
| iPad | Existing portrait/side-rail/narrow layouts | Policy tests and simulator captures |
| Motion/Hebrew | Usable controls and fitted default-size text | Reduce Motion and long Hebrew fixture |
| Human judgment | Owner approval | Pending John; never agent-approved |

## Verification ledger · iteration 1

- Xcode BuildProject(buildForTesting:true) passed at 09:32:00 (25.7s), and
 09:34:22 (4.7s) after UI test additions. Initial compile errors in optional timer
 detail adaptation were corrected before any runtime checks.
- SettingsTests and CockpitRestingLayoutPolicyTests: 58/58 passed via Xcode Routine,
 result `Test-NavigationFlight-2026.12.12_09-32-12-+0200.xcresult` under
 `/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/05471027-75D4-4617-B5FE-554BE3733EFB/RunSomeTests/`.
- UI scope inventory consistency and 14 deliberate-failure fixtures passed. Two
 new tests classified routine after body/helper audit; no nondefault-size, speech
 or phone-landscape execution introduced.
- Existing compact resting-console test passed on AP01-iPhone-16-Pro via Xcode
 at 09:34:30. Both new tests were NOT RUN: Xcode cached the old in-memory plan,
 despite both methods being selected in on-disk Routine. GetTestList confirmed
 disabled status. Switching plans and back did not refresh it. No Deferred test
 ran. New methods run through explicit xcodebuild Routine selection instead.
- CLI simulator access was sandbox-denied; approved elevated xcodebuild is used
 for the focused tests. This is a tooling limitation, not an app failure.
- Early live checks and retained provenance: [early/manifest.json](early/manifest.json).
  Ready/Active toggles, checklist and failure/Retry pass. The first capture
  discovered child identifier inheritance from the collapsed HStack; removed the
  container identifier and reverified existing child identifiers after install.
- Parent directly inspected early Ready/Active expanded/collapsed screenshots
  against retrieved exact Figma states. Geometry: map461→657, console268→72,
  delta196; timer90/action228/expand44 with12pt side inset and 8pt gutters.
  Expanded columns remain x12/205, cards 40pt, actions52pt. Body position follows
  actual safe container (console y523, 12pt below Figma reference y511); no added
  tab/home-indicator spacer. Typography/colors are a bounded visual comparison,
  not a pixel-equality claim. Human visual acceptance remains pending.

- Focused phone run `/private/tmp/issue-321-phone-focused.xcresult`: 2/2 passed,
  no skips. Original log `/private/tmp/issue-321-phone-focused.log` retained.
  Camera values remain equal to 1e-6 across Ready collapse and Active expansion;
  renderer UUID remains equal. Test also asserts 196pt gain, checklist, primary
  progression, saved choice after amendment exit, completion and recording alert
  cancellation followed by a usable collapsed console.
- Exported original results into [progression](progression/provenance.json) and
  [preferences](preferences/provenance.json). Initial sandbox TestReport-cache
  permission error recovered by elevated export without rerunning tests.
  Source export includes the subsequently added summary test, which was not part
  of that two-test run; application source remained identical.
- Summary/continuation first run failed at expanded continuation existence:
  the historical summary fixture closure was outside the recovery window.
  Inspection of `configureCompletionFixture` showed that the existing continuation
  switch enables its deterministic closure-relative clock. Added that switch to
  this test only; no app behavior/assertion changed. Original failed bundle
  `/private/tmp/issue-321-phone-summary.xcresult` and log retained. Corrected run
  recorded below when finished.
- iPad live checks: [provenance](ipad/manifest.json). Portrait834×1194 uses 288pt
  lower console; landscape1194×834 uses 370pt side rail. Actual375pt narrow iPad
  retains 278pt Ready and 326pt Active (including existing 48pt report area).
  No phone toggles in any iPad state. Full Screen Apps verified before/after;
  temporarily selected Windowed Apps solely for required narrow-window check.
  Restored Full Screen Apps/portrait. Start/checklist/primary and Position Check
  remain available. Parent direct screenshot inspection is recorded below.

- Corrected summary/continuation run: 1/1 passed, no skips, original bundle
  `/private/tmp/issue-321-phone-summary-corrected.xcresult`; log at matching `.log`.
  [Retained screenshots/provenance](summary/provenance.json) show Summary primary
  collapsed, continuation expanded, and summary opened from collapsed. Parent
  directly inspected these plus the failure banner and final progression exports.
  Summary/committed-completion presentation follows T-07's unchanged state builder,
  not an invented report action. Completed secondary continuation expands the
  existing normal console footprint as before.
- Final iPad Xcode build passed at 09:51:09, 6.8s. Focused regression run
  `Test-NavigationFlight-2026.12.12_09-51-28-+0200.xcresult` under the ActionArtifacts
  prefix above: 2 passed/1 failed. Passing: adaptive cockpit portrait/landscape and
  single cold recovery requiring explicit Continue. Failure: existing
  `testManualCompletionCancellationAndRetry` timed out in `startAmendmentFixture`
  before its behavior assertions (neither checklist nor enabled amendment control).
  Baseline investigation recorded below; no assertion weakened.
- Parent inspected iPad portrait/landscape and actual narrow-window Active
  screenshots directly. No phone toggle or changed iPad grouping; existing
  narrow three-line Identify action remains visible. These are preservation
  checks, not a new visual redesign or a claim about #322 tab underlap.

## Direct design comparison

The implementing agent retrieved and inspected both the exact Figma screenshots
and the corresponding full-screen app captures. Comparison is scoped to the
console region; dynamic plan data, native tabs/status, map geography and the
owner-revised pencil-first toolbar are not replaced by static design assets.
The latter was already delivered in #320. Chart selection (#323) and iPad tab
underlap (#322) remain outside this ticket.

| State / authority | App evidence | Objective comparison and judgment |
| --- | --- | --- |
| Ready expanded · [331:978](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-978) | [Ready](early/ready-expanded.png) | 44pt existing header plus trailing 44pt collapse; original body columns/styles retained. 268pt allocation. Native metrics/safe container explain absolute screen offset. Bounded region match; human approval pending. |
| Ready collapsed · [331:1148](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1148) | [Ready](early/ready-collapsed.png) | 72pt allocation, 90pt timer, 228×52 primary, 44pt expand, 12pt side/top and 8pt bottom/gaps; matches measured component geometry. Human approval pending. |
| Active expanded · [322:859 and body322:675](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=322-859) | [Active](early/active-expanded.png) | Existing two-column instruments, cards 40pt and primary 52pt; Recording red, collapse in header. Identify style is existing state-derived style; Reached remains blue. Bounded region match; human approval pending. |
| Active collapsed · [331:886](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-886) | [Reached](progression/3AE13CFF-4C7D-40E4-84FD-3A7973E747AE.png) | Same 72pt geometry and report style, current timer; tests prove unchanged renderer/camera. Synthetic geographic fixture explains blank raster area. Human approval pending. |
| Completion/summary · [unchanged-state rule](../../features/cockpit-toolbar-and-map-space/DESIGN-REVIEW.md#preserved-patterns-and-explicit-exclusions) and technical T-07 | [Summary primary](summary/C42D82B7-DF49-4661-9CAA-A0117DC07FB0.png), [expanded continuation](summary/79CAB3CB-296C-46BB-9BC0-42E3E919523A.png) | Existing primary-action builder retained. Summary opens from collapsed; secondary continuation remains expanded-only. No independent redesign claimed. |

Existing body geometry was compared with the pre-edit Ready/Active captures in
[baseline](baseline/manifest.json). Relative columns, spacing, card colors and
native fonts are retained. Normal phone console allocation decreases 278→268pt
as approved, and collapse frees 196pt. No second console-to-tab spacer is added.
Exact touch sizes/extent delta use ±1pt test tolerance; other appearance is a
bounded direct visual judgment, never a pixel-equality or human-acceptance claim.

## Final phone preservation and owner preview

[Final phone provenance](final-phone/manifest.json) records default Large text,
real system Reduce Motion enabled during checks and restored to its prior off
setting. The same expanded/collapsed console remains usable without animation.
The implementing agent directly inspected the final Ready/Active long-Hebrew
captures against [331:1264](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1264):
`צומת בית קמה → צומת ערד` fits inside the existing header without moving body
columns. [Expanded](final-phone/active-expanded.png) and
[collapsed](final-phone/active-collapsed.png) preserve the approved region treatment.

- Start from collapsed still opens the normal checklist.
- Expanding exposes Position Check. Hold activates it; collapsing leaves the
  [recovery advisory](final-phone/position-active-collapsed.png) visible. Expanding
  restores the control; a repeated hold and immediate end returns Ready. The
  first 10-second disclosure expired naturally during inspection; it was not
  misreported as an explicit end.
- Recording confirmation Cancel preserves the Flight, then Identify succeeds.
  The live confirmation screenshot lagged behind its captured alert hierarchy;
  use the [automated retained alert image](progression/029A0104-6479-4C15-91B7-0FD3FB55671E.png)
  for visual prompt evidence. Do not count the lagged live PNG as an alert render.
- Relaunching without PLAN, using the same disposable identity, requires explicit
  [Continue or End as Incomplete](final-phone/recovery-choice.png). Continue restores
  the [collapsed Reached primary and continuing timer](final-phone/recovered-collapsed.png).

Owner preview is running independently of the resource session on
**AP01-iPhone-16-Pro**, UUID `9F90CD21-A508-4DE1-9A64-E719176F17D7`, bundle
`com.bensaidj.NavigationFlight`, disposable identity `issue-321-owner-preview`.
Device Hub was opened. [Fresh handoff capture](final-phone/owner-detached.png)
was directly inspected; matching app path/process are in the manifest. Source is
baseline 0766701 plus this issue's final production changes, Debug, NavigationFlight
scheme. Fixtures rename waypoint labels only; they are not operational defaults.

1. Select AP01-iPhone-16-Pro in Device Hub; Cockpit starts Ready and expanded.
2. Tap the down chevron beside Prepared. The timer, Start leg and up chevron stay.
3. Tap Start leg, then Done in the checklist. The current Identify action replaces
   Start and the timer continues. Expand to inspect instruments or Position Check.
4. Collapse again, leave/return to Cockpit, or relaunch with the same disposable
   identity. During an active Flight choose Continue on recovery; the remembered
   choice returns. Expanding restores secondary actions.

## Acceptance audit

| Issue criterion | Evidence | Status |
| --- | --- | --- |
| Default/remembered choice and failed save/Retry | 58 Settings/layout cases; focused preference UI passes failed save, Retry, tab return, two same-identity relaunches | Objective passed |
| Timer, correct primary, 44pt expand | Focused progression UI and measured live captures; 72pt row, 52pt action,44pt expand | Objective passed; appearance awaits John |
| Ready/Active/completed state logic | Ready→Identify→Reached→Navigation complete test and completed-summary test; summary opens and returns | Objective passed |
| Original margins/gaps/columns/colors, no added spacer | Baseline and exact Figma region comparisons above; existing builders retained | Agent comparison passed; human visual approval pending |
| Map space and renderer/camera | 196pt measured/tested gain; renderer identity and camera 1e-6 assertions | Objective passed |
| Position Check/recording/recovery/checklist | Final phone flow, original-result checklist/recording images, explicit recovery Continue; additional iPad regressions below | Scoped behavior passed; initial retry-test setup failure disposition below |
| iPad portrait/landscape/narrow | Policy tests and actual simulator captures; 288/370/278pt grouping retained, no phone toggle | Objective preservation passed |
| Reduce Motion and Hebrew | Actual system motion setting and final long-Hebrew captures; original scaling preserved | Scoped usability passed; appearance awaits John |
| Human accepts region comparisons | Exact references and runtime screenshots above | **Pending John** |

Implementation is ready for human visual review. Human acceptance, PR approval,
merge and issue closure are separate; this record does not authorize any of them.

- [ ] **Figma closeout:** after John accepts and the PR merges to main, delivery
  agent (next owner: John to resume/handoff) updates the affected editable iPhone
  Ready/Active expanded/collapsed frames on **Current App**, preserving feature
  proposals and approvals. Targets:331:978,331:1148,322:859/body322:675,331:886,
  long-name331:1264 in `yvLXb8bUFBiZHqsag4hq6I`; include completed/summary state
  under its unchanged-state rule. Reopen/read back resulting Current App links
  and clear the matching Implementation Queue item. Pending human acceptance
  and merged-main baseline; no Figma write/promotion performed during this PR.

## Final test disposition and delivery

The manual-completion setup timeout did **not** reproduce on isolated unmodified
main 0766701: 1/1 passed in
`/private/tmp/issue-321-ipad-completion-baseline-prepared.xcresult`.
The unchanged candidate test then passed 1/1 in
`/private/tmp/issue-321-ipad-completion-rerun.xcresult`, including confirmation
Cancel, delayed save failure, Retry and summary return. The initial failure is
retained as a transient fixture-readiness timeout with unresolved underlying
cause; it is not described as a reproduced baseline defect. No source/assertion
was changed to make it pass. Baseline preparation first lacked the generated
chart file list; copying the existing pinned cache and running the repository
preparer verified all 65 PDFs before the baseline build. Original setup/build
failure logs remain retained.

Final applicable results: **58 unit cases passed; 7 distinct UI tests passed**
(three new phone tests, adapted compact-console test, iPad adaptive orientation,
cold recovery and manual-completion Retry); 14 scope-tool fixtures passed.
Initial failed/not-run attempts are listed separately above. No complete-suite
claim and no deferred variants executed. Final Xcode build, inventory consistency,
local referenced paths and `git diff --check` passed. Production source did not
change after these passing builds/runs; later edits only add tests/evidence/docs.

Approximate active effort: exploration/contracts/design 20%, implementation 20%,
verification/direct comparison 40%, fixture/tool diagnosis 10%, delivery 10%.
Avoidable repeats: Xcode cached selection fallback, the summary fixture's omitted
continuation clock, and the isolated baseline's missing generated chart list.
Screenshot exports recovered existing results without test reruns. Owner-wait
time is excluded. The two original Xcode scheme modifications remain preserved
in the named stash; they are not included in this branch.

Exported `source.patch` attachments are losslessly stored as `source.patch.gz`,
following the existing evidence convention. This preserves original unified-diff
context bytes without treating patch context spaces as repository whitespace errors.
Decompression was verified byte-for-byte before commit.

## Retained expected previews

Exact Figma screenshot exports were downloaded and inspected again for owner
comparison: [expanded322:859](expected/322-859.png) and
[collapsed331:886](expected/331-886.png), with [node/hash provenance](expected/manifest.json).
These are design references, not app screenshots or runtime assets. Compare only
the ticket-owned console regions; owner-revised toolbar order is already #320.

## Retained expected previews

Exact Figma screenshot exports were downloaded and inspected again for owner
comparison: [expanded322:859](expected/322-859.png) and
[collapsed331:886](expected/331-886.png), with [node/hash provenance](expected/manifest.json).
These are design references, not app screenshots or runtime assets. Compare only
the ticket-owned console regions; owner-revised toolbar order is already #320.
