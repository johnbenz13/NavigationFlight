# RA-T07 · Boundary Undo acceptance and verification

Status: implementation candidate; objective checks recorded below, AC7 pending. Branch: `feature/correct-accidental-departure-or-rejoin-report`.
Base: `9113d16`. Human visual acceptance, merge and closure remain John’s decisions.

Authorities: [issue #210](https://github.com/johnbenz13/NavigationFlight/issues/210),
[approved product](https://github.com/johnbenz13/NavigationFlight/blob/46de2ac82d85a04efababed1f82253546667eac5/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md),
[technical agreement](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md),
[approved reuse rules](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24).

## Acceptance matrix

| Criterion | Observable result and fixture | Verification / status |
| --- | --- | --- |
| AC1 / FT-06–07 | Scheduled departure/rejoin publishes ordinary Undo only after durable acknowledgement, bounded by original report time; stable pilot-root links. | Pass: `boundaryFeatureOffer` (2 policies), `scheduledBoundaryUndo` and timed UI; late ack at 20s has no offer. |
| AC2 / FT-06 | Automatic, Manual Ready, waypoint/interior/final rejoin restore prior target, identification, revisions, checklist and continuous start; remove successor effects. | Pass objective tests: 16 disk/memory/policy/scenario executions; exact Flight/context, restored start/revisions/checklists; rendered primary/secondary flows. Human visual judgment stays in AC7. |
| AC3 / FT-07 | Passive/rejected action preserves offer; successful flight action invalidates; strict 19.999/20 seconds and background expiry; no cold offer. | Pass: strict 19.999/20s clock assertions, passive/rejected preservation and successful-action rejection; cold relaunch and Manual Start exercised in UI. |
| AC4 / FT-08 | Pre-write and uncertain outcomes remain safe; same-ID reconciliation survives expiry/cancellation; no publication into another Flight/generation. | Pass: 8 phase × boundary failure cases and 2 same/different-Flight publication fences; native save failure/retry UI. |
| AC5 / FT-09 | Reopen after Undo, re-report same Armed identity with new report IDs, disarm/draft interleavings and historical checklists remain valid. | Pass: recovery round trips, same-identity re-report with new IDs, restored checklist contexts and staged-disarm sequence test. |
| AC6 / FT-15 | Read schemas 1–4; boundary Undo requires 5; promote before journal install, never downgrade; invalid groups fail closed. | Pass: schema gates, interrupted manifest promotion, monotonic re-report writes, missing companion/duplicate/wrong target/expired link tests; legacy recovery suite passes. |
| AC7 / FT-17 | Ordinary notice and restored controls usable on iPad portrait/landscape and iPhone Pro portrait, supported text, 44pt actions and Reduce Motion; regular Undo/legacy Start Now preserved. | Partial: 7 successful affected UI runs across primary portrait/landscape, phone portrait, supported iPad text, retry and actual system Reduce Motion. Live resizing UNVERIFIED (tooling); owner visual acceptance PENDING. Legacy/regular Undo unit regressions pass. |
| AC8 | Canonical Undo/recovery/format docs and evidence mapping agree with delivered behavior. | Pass: shared projection and canonical product/technical/recovery format continuations updated; this matrix maps evidence. Issue remains open pending AC7 and merge. |

## Visual contract and reproduction

Use shared `launchCockpit`, `startAmendmentFixture`, adaptive control helpers and
`captureEvidence` with disposable libraries. Synthetic A→B→C→D→E and C→X→D,
accepted 087°/03:20 and 04:10; add partway and final boundary variants.

| State / requirement | Authority | Reproduction and comparison region |
| --- | --- | --- |
| Departure committed / FA-06 | C05 [19:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=19-24), ordinary notice 199:442 | Report departure; ordinary bounded notice above independent disclosures. |
| Departure restored / FA-02, FA-06 | D02 [8:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=8-24) | Undo before another flight action; Armed pencil, prior target/timer/checklist/map. |
| Manual Ready / FA-02, FA-06 | C02 [14:115](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=14-115) | Report departure under Manual, Undo before Start; Start invalidates. |
| Rejoin restored / FA-05–06 | C04 [17:114](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=17-114) | Reach rejoin then Undo; prior last replacement identification and continuous timer. |
| Rejoin committed / FA-05–06 | C05 19:24 | Report rejoin; normal retained route, ordinary notice and independent disclosures. |
| Expiry/failure/retry/recovery/secondary layouts | Approved reuse rules 23:24 | Native alerts/recovery, existing adaptive containers and horizontal disclosures. No camera/focus restoration on cold recovery (recovery spec invariant 71). |

C05’s illustrative notice is x20/y606, 794×76 on an 834×1194 canvas,
16pt horizontal content inset, 12pt content spacing, 16pt radius, green status dot,
17pt semibold title and 15pt detail, trailing blue 17pt Undo/countdown. The approved
reuse contract preserves the existing `ProgressionNoticeBanner` and adaptive native
fonts/wrapping rather than imposing the illustrative chart/shell geometry. D02/C02/C04
reuse current cockpit, pencil and aligned horizontal disclosures (44pt actions).
Map palette/preview changes belong to #211. Native alert geometry is system supplied.
Cold recovery excludes transient camera, focus and Undo; in-session Undo restores them.

## Verification ledger

| Revision | Check / fixture / settings | Result | Retained evidence |
| --- | --- | --- | --- |
| 9113d16 | Readiness: #208 CLOSED, PR #222 MERGED into main, merge 7060082 ancestor; main synchronized 0/0; clean tree; no overlapping open PR. | Pass | Git/gh preflight output in implementation session. |
| 9113d16 | `testFirstReplacementUsesTrackUp`, AP01-iPad-11-Reference, iOS 27.2, portrait, standard text, Manual. | 1 passed; baseline only. | Original result `Test-NavigationFlight-2026.11.29_23-12-38-+0200.xcresult` under ActionArtifacts/BDF85E3B-B7D2-4AF3-9DD9-23B010DE76C5/RunSomeTests; exported provenance `/private/tmp/issue-210-baseline`. |
| 9113d16 | Direct baseline Armed/Ready screenshots against retrieved D02/C02. | Inspected; boundary notice absent. No implementation conformance claim. | Exported PNGs E59A70BC-D40C-4E2D-8B49-1B3BCCCDD8AA and 665C67EA-FCB9-4DD5-8B7C-89EE739E8E78; Figma D02/C02/C04/C05 retrieved in session. |

Tooling: initial export lacked TestReport-cache permission; export succeeded with
filesystem access using the same original result. No test rerun. Initial destination
switch used an incorrect argument name; corrected to `displayTitle`, no test rerun.

| Working candidate, final Swift state | Xcode BuildProject, including tests, 23:46:51 | Pass, no errors | BuildProject-Log-20261129-234651.txt in session ActionArtifacts. |
| Working candidate, final Swift state | Full app unit suite, AP01 iPad, original `/private/tmp/issue-210-unit-final.xcresult` | 600/601 named tests pass, 0 skipped; 899/900 executions including parameters. One baseline library-title failure. | `/private/tmp/issue-210-unit-final.log`; original result summary retained below. |
| Earlier candidate + final relevant coverage | Focused recovery suite at 23:34 | 41 named tests pass; subsequently expanded feature/recovery cases all pass in final full run | `/private/tmp/issue-210-recovery-final.xcresult`. |
| Working candidate | Manual iPad portrait, Automatic iPad portrait, Manual landscape, supported iPad AccessibilityMedium text, save retry, Manual iPhone Pro portrait | Six passing UI tests, no skips; departure/rejoin actual Undo, camera restoration, cold recovery and next allowed report | Export directories linked below; original test/device/settings in each provenance file. |
| Working candidate | Actual Settings Reduce Motion ON, separate iPad | One passing Automatic UI test; four inspected screenshots | [Independent verification](device-verification/README.md). |
| Working candidate | Live native window resizing | UNVERIFIED; two native-owner activation attempts opened Home instead of dragging resize handle | [Retained tooling diagnosis](device-verification/README.md#live-window-resize-unverified-due-to-interaction-tooling). No deferral/acceptance assumed. |
| Working candidate | Final whitespace and local doc links | Pass | `git diff --check` and local Markdown path audit. |

### Rendered comparison audit

Directly inspected exported full-screen notice/restored screenshots against C05 19:24,
D02 8:24, C02 14:115 and C04 17:114 and their reuse rules 23:24. All share the
ordinary white notice, green 10pt dot, native headline/subheadline, blue countdown,
16pt radius, 16pt inner inset and 12pt spacing. The existing adaptive container has
18pt outside margins (798pt on 834pt portrait versus illustrative 794pt/20pt C05),
and 76pt minimum height; that existing-container difference is retained under the
explicit reuse rule. Phone wraps into a taller card. No full-map/shell pixel-parity
claim is made. Undo action has a 44pt minimum frame and the UI asserts height >=44.
The restored screenshots show the pre-report identified target/control, Armed pencil
at departure, accepted 104°/04:10 replacement at rejoin, original continuously running
timer and independent horizontal disclosures. UI compares pre/post camera values.
Countdown changes are expected; map/chart contents and #211 palette are outside this
slice’s comparison. Native save alert is system geometry. Standard and supported-text
Undo remain legible without truncation; visual acceptance remains John's decision.

| Evidence set | Original test / settings | Screenshots and provenance |
| --- | --- | --- |
| ipad-manual | `NavigationFlightUITests/testBoundaryUndoManual()`; dimensions 1668×2388 px | [210-manual-portrait-departure-notice](ipad-manual/05C24CF9-6C0F-4EC1-8C15-0552EEB83DB9.png) · [210-manual-portrait-departure-restored](ipad-manual/CA855913-BABB-4CCC-A9E4-473631EB43B9.png) · [210-manual-portrait-rejoin-notice](ipad-manual/B8C28095-996D-4275-9E84-C4C2825AAE96.png) · [210-manual-portrait-rejoin-restored](ipad-manual/34CD58C9-9D4B-46B2-8D22-E0008399894C.png) · [210-manual-portrait-recovered](ipad-manual/5A09CF62-953F-4E8F-BAD2-5586513C5E62.png) · [provenance](ipad-manual/provenance.json) |
| ipad-automatic | `NavigationFlightUITests/testBoundaryUndoAutomatic()`; dimensions 1668×2388 px | [210-automatic-portrait-departure-notice](ipad-automatic/783AA840-0FE8-4CA6-ABCB-DE133CCCD30F.png) · [210-automatic-portrait-departure-restored](ipad-automatic/E5E6C266-E868-4171-90B2-6BF4D49FEE85.png) · [210-automatic-portrait-rejoin-notice](ipad-automatic/C7633142-711C-490B-ACD7-6203884AF477.png) · [210-automatic-portrait-rejoin-restored](ipad-automatic/C8ACB4DA-276B-4A24-A69A-DE89475D95B3.png) · [provenance](ipad-automatic/provenance.json) |
| ipad-landscape | `NavigationFlightUITests/testBoundaryUndoLandscape()`; dimensions 2388×1668 px | [210-manual-landscape-departure-notice](ipad-landscape/2B0301C4-C1AD-49C6-B216-AE69BAA4B836.png) · [210-manual-landscape-departure-restored](ipad-landscape/F75DA951-7657-4CBA-868C-431D463A6297.png) · [210-manual-landscape-rejoin-notice](ipad-landscape/91BA9A20-DFCD-4CB9-B8B1-AF37DBD970E5.png) · [210-manual-landscape-rejoin-restored](ipad-landscape/7E48784A-6C4B-46B0-B92E-94E8CA8316DB.png) · [provenance](ipad-landscape/provenance.json) |
| ipad-text | `NavigationFlightUITests/testBoundaryUndoSupportedText()`; dimensions 1668×2388 px | [210-automatic-text-departure-notice](ipad-text/CB668DC6-C724-4C3C-B000-2A656B17345E.png) · [210-automatic-text-departure-restored](ipad-text/9D38EAA7-4668-4FFD-BEB0-871CAC7E9E7B.png) · [210-automatic-text-rejoin-notice](ipad-text/E5E2038F-59B0-438D-9093-05780E4850AF.png) · [210-automatic-text-rejoin-restored](ipad-text/645A2B40-7141-4796-8206-D91E392323D9.png) · [provenance](ipad-text/provenance.json) |
| ipad-retry | `NavigationFlightUITests/testBoundaryUndoSaveRetry()`; dimensions 1668×2388 px | [210-manual-portrait-undo-save-failure](ipad-retry/184F79DA-D8B8-49D8-985F-48D187F6BC52.png) · [210-manual-portrait-departure-restored](ipad-retry/8D0D53BC-5EEF-44E4-8DE4-3EC4CF183499.png) · [provenance](ipad-retry/provenance.json) |
| iphone-portrait | `NavigationFlightUITests/testBoundaryUndoManual()`; dimensions 1206×2622 px | [210-manual-portrait-departure-notice](iphone-portrait/BAF2CD70-3F15-4FAE-A41B-82740C64CAA1.png) · [210-manual-portrait-departure-restored](iphone-portrait/DE3BE5E2-E394-4BC5-B66D-3C1C56EDE256.png) · [210-manual-portrait-rejoin-notice](iphone-portrait/1619D324-6662-4251-A898-F5ECD9C35971.png) · [210-manual-portrait-rejoin-restored](iphone-portrait/DE82F117-8EC1-424D-9541-80EF3CB41DF9.png) · [provenance](iphone-portrait/provenance.json) |

Export provenance intentionally identifies HEAD plus working changes, not a fictitious
committed test revision. `source.patch` is export-time state; snapshots captured before
the final actor context/fencing refinements are reused for unchanged layout and map
restoration regions only. Final full units cover those refinements; final iPhone UI
runs on the final Swift source. No unrelated passing suite was repeated solely to
refresh screenshot timestamps.

### Baseline failure and reruns

`FlightRecordingLibraryTests/corruptPackageDetail()` expects “Unavailable recording”
and gets “Unreadable recording”. This exact failure is already recorded in
[baseline PR #221](https://github.com/johnbenz13/NavigationFlight/pull/221).
Its library presentation implementation and test are unchanged from `9113d16`.
It was not weakened or skipped. The final full unit run has no other failures.

Avoidable work: initial wrong destination argument and test-discovery refresh (no
executed test rerun); one SwiftUI type-check build failure resolved by splitting the
modifier chain; one misplaced coordinator switch build failure fixed before final
checks; initial unit fixtures expected the wrong expiry error and attempted a Position
Check in Manual Ready (corrected fixtures); broader regression found and restored
truncated original-destination companion validation. Two Automatic UI failures shared
a fixture cause: the ordinary successor checklist covered Undo; closing it through
the shared helper fixed both without changing app behavior/assertions. One independent
Reduce Motion test overlapped Settings navigation and was rerun in isolation. Sandbox
cache/export failures occurred before tests or were recovered from original bundles;
incomplete result copies and incorrect attachment selection needed no UI rerun.

### Handoff and effort

The final Debug app is installed/running on AP01-iPad-11-Reference,
`07C2B017-8241-45BD-B859-E82C930C634F`, bundle `com.bensaidj.NavigationFlight`.
App path: DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Build/Products/Debug-iphonesimulator/NavigationFlight.app.
[Current handoff screenshot](handoff.png) was inspected after launch completed.
The primary simulator uses a new disposable synthetic Armed fixture; existing owner
libraries were preserved. Select that device in Device Hub if its screen is not already
foreground. Start leg → close checklist → report B reached → Start leg → close
checklist → identify C → report C reached → Undo within 20 seconds. Rejoin follows
the two accepted replacement legs. Merge, visual acceptance and issue closure remain
separate owner decisions.

Approximate active wall-clock phases (some device work overlaps): exploration/design
8 min, implementation 18 min, fixture/tool repair 7 min, verification/evidence 17 min,
documentation/delivery 7 min. Avoidable reruns/repairs account for roughly 6–8 min of
those phases, rather than extra product scope. Live resizing is still required and
not silently deferred; this candidate is not declared issue-complete.

[Final unit summary](unit-summary.json) · [retained pre-change baseline](baseline/provenance.json).

## Rejoin camera correction · owner report · 2026-11-30

The owner’s screenshot exposed a missing partway-departure UI case in the initial
verification: rejoin Undo restored the whole amendment overview instead of the
active replacement leg. The waypoint-departure UI fixture passed a strengthened
track-up assertion, so it did not reproduce this case. A minimal real-UI regression
using the existing Armed fixture with a partway departure and three replacement
legs reproduced the reported defect (00:13:06 original result): the center changed
from latitude 32.15526043389521 to 32.134603589470004 and track-up was lost.
[Before report](rejoin-camera-before-fix/95C55A2F-9111-48E6-9071-63EDA97FE204.png) ·
[incorrect Undo overview](rejoin-camera-before-fix/BB8C6F58-E894-4845-A177-886656820402.png) ·
[provenance](rejoin-camera-before-fix/provenance.json).

Cause: the map is recreated to restore Undo context. A partway departure retains
its earlier `.amendment` preparation focus request even after operational leg
transitions have applied track-up. Initial map rendering replayed that stale
request. `OfflineAviationMapView` now permits that initial preparation overview
only before activation; activated routes use ordinary current-leg focus. The
existing manual-camera restoration branch remains first. No journal/domain or
recording schema change is involved.

The same regression passed after the focused change (00:14:22): all six real camera
values match the pre-report state through the subsequent render pass.
[Corrected restored leg](rejoin-camera-fixed/A533C627-8BAB-4F5D-97FE-CF3B183AA3D9.png) ·
[provenance](rejoin-camera-fixed/provenance.json).
The rendered comparison is the C04 17:114 restored-leg rule and the actual pre-report
camera, not whole-map palette/shell parity. This corrects the prior broad statement
that camera restoration was verified for all boundary shapes: initial rendered
coverage verified only waypoint departure. The new fixture locks down partway
rejoin as well. Owner visual acceptance and live resizing remain pending.

| Follow-up check | Result | Retained evidence |
| --- | --- | --- |
| Xcode BuildProject including tests, 00:15:43 | Pass | BuildProject-Log-20261130-001543.txt. |
| Partway Manual rejoin Undo, primary iPad portrait | Red before fix, green after fix (1/1) | Before/fixed screenshots and provenance linked above. |
| Automatic partway rejoin, manual pan ownership, Manual iPad landscape | 3/3 passed, no skips | Original 00:15:43 result; exports below. |
| rejoin-camera-panned | Screenshot directly inspected; camera comparison passes | [Restored state](rejoin-camera-panned/994F5C51-CAA4-44A0-8BDA-F7E98719D1D4.png) · [provenance](rejoin-camera-panned/provenance.json) |
| rejoin-camera-automatic | Screenshot directly inspected; camera comparison passes | [Restored state](rejoin-camera-automatic/88AB032B-F7FA-4297-AE3B-881E4A427528.png) · [provenance](rejoin-camera-automatic/provenance.json) |
| rejoin-camera-landscape | Screenshot directly inspected; camera comparison passes | [Restored state](rejoin-camera-landscape/731B3C26-7D7A-4802-85A9-EC61FBCB26EA.png) · [provenance](rejoin-camera-landscape/provenance.json) |

Earlier full unit results remain applicable to unchanged journal/domain code. The
fix is isolated to initial MapLibre focus selection; the relevant real-rendering
UI tests are the regression seam. No test failure or assertion was bypassed. The
red run is retained deliberately and is not an avoidable rerun. Approximate follow-up
effort: diagnosis/reproduction 5 min, implementation 1 min, verification/evidence 5 min,
delivery 2 min.

The corrected Debug app is running on the separate **UIEvidence-iPad**
(`0F915431-D1D4-4A72-A07C-19BF5914ABD6`) with a fresh disposable partway Armed fixture.
The owner's active primary simulator/data were not replaced. Select UIEvidence-iPad
in Device Hub. Start leg → close checklist → identify/report departure → Start leg;
then identify/reach/start through the first two replacements, identify/report the
third replacement's rejoin, and Undo. Automatic and manually panned variants were
also tested. Existing AC7 acceptance/resizing limits remain unchanged.

Final follow-up iPhone Pro portrait: **1/1 passed**, no skips, original 00:17:48 result. [Inspected restored state](rejoin-camera-iphone/0E01A4B9-7240-4318-AA70-F0CEF457CBF1.png) · [provenance](rejoin-camera-iphone/provenance.json). Total post-fix focused UI runs: **5 passed**. Final `git diff --check` and local link audit passed.
[Corrected live candidate handoff](rejoin-camera-handoff.png) was inspected after launch.

## Review R1 · complete committed Undo presentation · 2026-11-30

[Originating review](https://github.com/johnbenz13/NavigationFlight/pull/260#issuecomment-7263813993),
reviewed/local/remote starting head `4d6aa5b4e080956450e45f08fee3fb24d9324f2e`.
R1 is reproduced and fixed: `installCommittedReachUndo` now calls the existing
`installCockpitContext`, installing the committed checklists, drift visibility and
generation together. Flight, selection and transient map restoration keep their
existing ownership. No schema, actor or navigation contract changes.

| Finding / acceptance | Disposition and verification |
| --- | --- |
| R1 · AC2/AC5 complete committed presentation | Fixed and verified: an intervening passive drift toggle restores the authoritative prior context in live feature and recovery; departure/interior/final rejoin, both policies, disk/memory. Ordinary Undo preserves its current passive drift preference and prior checklists. |
| AC8 evidence | This ledger and original-result screenshots/summary updated. AC7 human visual approval and live resizing remain pending. No issue-completion declaration. |

Red test at 00:40:37 on the unchanged implementation showed live drift `false`
versus committed/recovered `true` at all three new equality assertions. The first
red attempt exposed a fixture calling presentation persistence in Manual Ready,
which the current recording seam rejects; the fixture now writes that passive
presentation only in active recording state. The live toggle/Undo/context assertions
still run for every policy and boundary case. Initial expanded fixtures also used
a fresh Flight identity and three IDs for ordinary Reach; switched to the existing
restore seam and correct 1/2 ordinary companion count. No application behavior or
assertion was weakened to fix these fixture errors. One affected-suite rerun was
avoidable fixture repair; the red/green run was deliberate regression validation.

| Revision / check | Result | Evidence |
| --- | --- | --- |
| Working R1 candidate · Xcode BuildProject including tests, 00:44:24 | Pass, no errors | BuildProject-Log-20261130-004424.txt in session ActionArtifacts. |
| Working R1 candidate · complete FlightRecoveryCoordinatorTests | 43 named tests / 111 executions passed; 0 failed/skipped | [Summary](review-R1/recovery-summary.json), original `/private/tmp/issue-210-R1-recovery-fixed.xcresult`, log sibling `.log`. Includes 16 boundary restoration scenarios, feature offer/recovery equality and two ordinary Undo policy cases. |
| Working R1 candidate · testBoundaryUndoRestoresDriftPresentation | 1 passed, 0 failed/skipped | Original `Test-NavigationFlight-2026.11.30_00-44-24-+0200.xcresult`; [export provenance](review-R1/provenance.json). Primary 834×1194 iPad portrait, iOS 27.2, Automatic, synthetic operational amendment, standard text. |
| Scoped verification | Fresh UI covers passive drift Off → departure Undo On → re-report; passive Off → rejoin Undo On → cold Continue On → next report | Directly inspected full-screen exports below; UI checks actual menu value, offer survival, restored target/camera and next action. |
| Final whitespace/local links | Pass | `git diff --check` and Markdown path audit. |

- [210-R1-departure-passive-drift-off](review-R1/27394CFB-C662-43FD-9F1D-524A776AB1EC.png)
- [210-R1-departure-restored-drift-on](review-R1/77EB34C9-C95B-4FA0-9203-87BF0F531C28.png)
- [210-R1-rejoin-passive-drift-off](review-R1/F9B1130B-2D88-4E18-9FEA-5918E714E750.png)
- [210-R1-rejoin-restored-drift-on](review-R1/D9D290F5-68BD-4B86-90A9-F87B998522B6.png)
- [210-R1-recovered-drift-on](review-R1/C7BA2C38-4CF6-413B-BBD0-02EAC8C8A16D.png)

Fresh D02 8:24, C04 17:114 and C05 19:24 reference images were retrieved and directly
viewed during remediation. Restored target/continuous timer and ordinary notice
reuse remain consistent with those affected-state rules; Map tools uses its existing
native panel under reuse rules 23:24. These captures expose the restored drift setting,
not a new Figma control variant. The overlay intentionally covers part of the map/notice
while open; the test closes it before tapping Undo. Synthetic manual-amendment routing
can suppress replacement drift arms independently of this saved visibility preference,
so the observed On/Off menu value and deterministic committed/recovered contexts are
the R1 evidence. No full-map pixel fidelity, full secondary-layout review or explicit
owner acceptance is claimed. Earlier unaffected checks remain valid; the full app
unit suite was not rerun for this one-line feature installation change.

Approximate R1 effort: review/reproduction 3 min, scoped fix/test additions 3 min,
verification/evidence 5 min, delivery 2 min; about 1 min of avoidable fixture reruns.
