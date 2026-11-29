# AP-12 · Inspect and disarm accepted amendments

Issue [#236](https://github.com/johnbenz13/NavigationFlight/issues/236), branch
`feature/inspect-and-disarm-accepted-amendments`, base `1a784f1`.
Owner clarification in the implementation conversation: after reported departure,
including Manual Awaiting Start leg, inspection only; disarm is available only
before departure. No activated-route reversal is introduced.

## Acceptance matrix and visual contract

G01/G04/G05/G07 and the shared task contract govern behavior. F09
[11:959](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=11-959)
owns read-only inspection/actions; F10
[13:806](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=13-806)
owns explicit discard and failure/recovery. F07
[13:639](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=13-639)
owns grey Armed/Awaiting and green Flying. Retrieved and inspected before editing.
D03-A 29:883, D03-D 29:1167 and D03-E 29:1238 own adaptive geometry:
shared 288 pt portrait console, 370 pt landscape rail, 278 pt compact console;
20 pt regular/16 pt compact insets; fixed timing/actions, scrolling rows.
Use accepted immutable entries in the existing row/editor presentation; semantic
surfaces/system text/native controls, minimum 44 pt targets. Armed actions use
bordered Disarm and edit and destructive Disarm and discard. Awaiting/Flying omit
editing and disarm actions. F10 native discard alert: Keep armed / Discard.
Existing dynamic chart and SF Symbols are retained as required by the contract.
Protected ordinary Cockpit uses actual approved Ready/Active/Identified nodes
2:3/2:6/2:9 in file o6gfoVEgyzJ0UA51d9Vi9M, retrieved and inspected; 29:989 is
contextual only. No regular instrument redesign.

| Criterion / state | Observable result / next interaction | Fixture / verification | Disposition |
| --- | --- | --- | --- |
| 1 · Armed inspection → edit | Immutable geometry/entries; stage preparation, durably cancel, then edit preserved values; rearm | A; persistence/recording tests, primary UI, [Armed and preserved preparation](../assets/ap-12/README.md#final-portrait) | Objective checks pass; human visual approval pending |
| 2 · Discard / failures / restart | Keep armed permits further inspection; discard returns Cockpit after cancellation/deletion; failed stage/cancel/delete retains Retry identity and never exposes unresolved editable work | C; uncertain-store and cancellation cases, [stage retry](../assets/ap-12/README.md#stage-retry), [deletion recovery](../assets/ap-12/README.md#delete-recovery), primary UI | Objective checks pass; human visual approval pending |
| 3 · Awaiting → Flying | Grey plus Awaiting Start leg until actual first replacement leg start; green afterward; both inspect only | Manual departure; [portrait](../assets/ap-12/README.md#lifecycle), [landscape](../assets/ap-12/README.md#lifecycle-landscape), [Larger Text](../assets/ap-12/README.md#final-lifecycle-larger), [phone](../assets/ap-12/README.md#phone-lifecycle) | Objective checks pass; human visual approval pending |
| 4 · Flying pencil / row / map | Static accepted route/values; close and perform next ordinary flight action; no replacement | Activated fixture, command guards, lifecycle UI; live map input check below | Objective checks pass; human visual approval pending |
| 5 · Protected flight behavior | No Start now/pause/resume; ordinary timer/target/checklist/revisions/missed-departure behavior retained | Both policies; 399 domain executions, AP11 timer/recovery regression, original destination report/Undo UI, [ordinary Cockpit](../assets/ap-12/README.md#final-portrait), camera checks | Objective checks pass; human visual approval pending |

Reported departure is the owner-confirmed cutoff, including Manual Awaiting Start
leg. No activated-route reversal, new flown amendment, Flight Undo feature,
flying/rejoin redesign or History/Debrief work. #235 merged as PR #253 before this
branch was created from synchronized main.

## Verification ledger

Candidate source is base `1a784f1` plus this PR's Swift diff. Final production
change was the accepted Map tools input gate, built at 22:48:19 on 2026-11-28.
Later changes are documentation/evidence only. All times below are local +02:00.
Original results remain under DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Logs/Test.
Shared exports retain original-bundle paths, hashes, device/settings, manifests and
export-time source patches. Export-time source is not claimed as an earlier
binary's revision. Earlier passing checks are reused only for unchanged behavior;
final build/phone runs and live handoff cover the last input gate.

| Revision / fixture / device/settings | Check | Result / retained evidence |
| --- | --- | --- |
| Base 1a784f1 / A / reference iPad 834×1194 | Pre-edit visual gate | Retrieved F09/F10/F07/D03 and actual ordinary Cockpit authority. [Baseline](../assets/ap-12/baseline/AP12%20Implementation-22_10_25_002-screenshot.png), hierarchy alongside it. Old 344×219.5 popover, three 344×49 actions; pencil 48×48 |
| First candidate / A / reference iPad | Early render before broad checks | Inspected Armed, values, discard/Keep armed. Found and removed legacy rejoin autofocus before broad verification. Initial actions 144×58 and 147×44, native confirmation 140×48; Done 358×58 |
| Stable domain candidate / both policies / final CLI result | Four relevant suites: NavigationFlightTests, FlightRecoveryCoordinatorTests, AmendmentDraftPersistenceTests, RouteAmendmentEstimateTests | **399 executions passed**, zero failures/skips: 241 methods, 52 parameterized methods expanded to 210 cases. `/private/tmp/ap12-domain-final.xcresult`, log and parsed tree. Covers pre-write/uncertain cancellation × both policies, staging/finalization/delete uncertainty, stable Retry IDs, cold recovery, stale-stage suppression, immutable commands and overlap selection |
| Stable candidate / Xcode BuildProject | Compiler/build | Passed, latest `BuildProject-Log-20261128-224819.txt`; final InstallAndRun build also passed. Changed Swift files refreshed: no errors; UI file has two pre-existing unused-local warnings at unrelated tests |
| Stable candidate / reference iPad portrait / 22:22:41 | Primary UI, Manual lifecycle, four policy/cancellation cases | 6/6 passed. Lifecycle captures retained in [portrait set](../assets/ap-12/README.md#lifecycle) |
| Stable candidate / failure fixture C / reference iPad / 22:26:14 | Stage save failure/Retry; delete failure/cold recovery; original destination report cancel/failure/Retry/Undo | 3/3 UI passed; [stage](../assets/ap-12/README.md#stage-retry), [deletion recovery](../assets/ap-12/README.md#delete-recovery). Original-report attachments remain in the original result |
| Stable candidate / reference iPad landscape and maximum Larger Text; actual VoiceOver / 22:29:49 | Manual lifecycle landscape/Larger Text and changed control speech | 3 passing UI checks reused. [Landscape lifecycle](../assets/ap-12/README.md#lifecycle-landscape); [Armed speech](../assets/ap-12/voiceover/15A39F98-439E-4A8A-A5D9-C5CB39519A31.txt), [static values speech](../assets/ap-12/voiceover/425DD0AD-5E64-4AED-8B36-410AA5BE5AAF.txt). Five other initial failures diagnosed below and superseded |
| Camera binding fix / user-panned A / reference iPad both orientations / 22:41:22 | Hide/reopen accepted inspection and static editor camera ownership | 2/2 UI passed, original telemetry tolerances unchanged. [Portrait](../assets/ap-12/README.md#camera-portrait), [landscape](../assets/ap-12/README.md#camera-landscape) |
| Final rendered candidate / reference iPad 834×1194,1194×834; AccessibilityXXXL / 22:43:22 | Primary flow portrait/landscape/Larger Text, lifecycle Larger Text, corrupt draft editing gate | 5/5 UI passed; [portrait](../assets/ap-12/README.md#final-portrait), [landscape](../assets/ap-12/README.md#final-landscape), [Larger Text](../assets/ap-12/README.md#final-larger), [lifecycle Larger Text](../assets/ap-12/README.md#final-lifecycle-larger) |
| Final production / iPhone Pro 402×874 / 22:48:35 | Primary flow, Manual lifecycle, moderate Larger Text confirmation, AP11 both-policy timer/Retry/cold recovery regression | 4/4 UI passed; [phone states](../assets/ap-12/README.md#phone-pro), [lifecycle](../assets/ap-12/README.md#phone-lifecycle). Moderate Larger Text is AccessibilityM; no small-phone maximum text claim |
| Final production / iPhone 17e 390×844 / 22:53:27 | Additional compact-width primary full flow | 1/1 UI passed; [Armed, static values and discard](../assets/ap-12/README.md#extra-compact) |
| Final production / reference iPad / actual Reduce Motion ON | Real map leg input, accepted Map tools gate, inspect → Done → discard → Keep armed → disarm/edit → rearm | Passed; [live trace/measurements](../assets/ap-12/live/README.md). System setting value 1 verified; restored original OFF. Timer advanced 01:23→01:56, entries 087°/03:20 retained |
| Final documentation/evidence | Local links, paths, git diff --check | Passed; 151 local referenced paths resolved; git diff --check passed |

The domain count is a complete relevant-suite execution, not an entire repository
suite claim. UI rows report their own runs and are not summed as unique tests.
The Xcode selective parameterized runner did not consistently expand repeated
selections; a complete CLI run supplies the definitive 399-execution result.

## Rendered comparison

Implementer directly retrieved/inspected the authoritative Figma artifacts before
editing, then directly inspected retained simulator screenshots. F09 `11:959`
under D03-A `29:883`, D03-D `29:1167`, D03-E `29:1238` is bounded visually matched
for Armed contents, static heading/time/cues and fixed action access in the
portrait, landscape, Pro and extra-compact sets above. F10 `13:806` is matched for
explicit native Keep armed/Discard and retained Retry states. F07 `13:639` is
matched for grey Awaiting with explanation and green Flying, both read-only.
These are agent comparisons, not human acceptance or a pixel-equality claim.

The shared geometry remains 288 pt portrait, 370 pt rail, 278 pt compact, with
20/16 pt insets; rows scroll while timing/actions stay fixed. Final live hierarchy confirms console scroll viewport x20/y998, 794×95.5;
20 pt horizontal insets; fixed current-leg strip x20/y886, 794×60. Disarm/edit
144×58, discard 147×44, Done 358×58, confirmation actions 140×48 and pencil 48×48.
Rows are 50 pt high and scroll independently. [Full trace](../assets/ap-12/live/README.md). Native
semantic surfaces/system text/SF Symbols are retained; no raster design assets
replace the dynamic chart. Direct review found changed normal-text controls
legible, distinct destructive action, separated static fields and reachable Done.
Maximum iPad Larger Text adapts changed controls and allows scrolling static values;
ordinary excluded header/legend regions show existing clipping at that size,
visible in evidence. This is a recorded limitation, not a claim of a redesigned
ordinary Cockpit. iPhone landscape and maximum small-phone accessibility layouts
are excluded by the supported cockpit contract. No physical-device run is claimed.

Protected ordinary Cockpit uses approved Ready `2:3`, Active `2:6`, Identified `2:9`
in file `o6gfoVEgyzJ0UA51d9Vi9M` (owner authority #207), not contextual `29:989`.
Before/after captures preserve the ordinary instrument/navigation regions; live
timers, synthetic chart positions and operational targets vary intentionally.
No quantitative whole-screen pixel equality is claimed. Visual/product criteria
remain unchecked for explicit owner acceptance. Merge and issue closure remain
with the owner.

## Diagnosis, reruns and effort

Failures were classified before code changes. Two camera diagnostic runs traced
fresh SwiftUI camera ownership versus a stale coordinator Binding; refreshing that
binding fixed the actual reset. Assertions/tolerances were preserved. Diagnostic
stdout was recovered from original result bundles rather than rerunning for logs.

Avoidable iterations: one conditional SwiftUI modifier compile fix; the shared
pinned Done helper omitted the new identifier and an activated-pencil AX wrapper
exposed Other, causing the first two UI failures; two case-sensitive adaptive
heading expectations and one corrupt-draft test queried a normal control before
closing inspection; a late canonical caption/Larger Text title correction required
final renders. These were fixed with focused reruns. Simulator bootstrap needed
the full shared fixture environment. Incomplete ActionArtifacts result copies,
export-cache permissions and one mistaken orientation selector were recovered
from original bundles with **zero screenshot-only test reruns**. The final CLI
suite avoided relying on incomplete repeated parameter selection.

Approximate active phase effort (owner-decision waiting excluded; overlapping
build/test waits are not counted twice): exploration/authority 15–20 min;
implementation 20–25 min; fixture/test/tool repair 10–15 min; verification and
direct rendered comparison 25–30 min; evidence/delivery 10–15 min. Roughly 5–8 min
of repair/verification was avoidable rerun work for the helper/assertion/compiler
issues above. Camera diagnosis was necessary application investigation.

## Owner preview

Scheme NavigationFlight, Debug, primary simulator AP01-iPad-11-Reference
`07C2B017-8241-45BD-B859-E82C930C634F`; app
`/Users/john/Library/Developer/Xcode/DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Build/Products/Debug-iphonesimulator/NavigationFlight.app`,
bundle `com.bensaidj.NavigationFlight`. Installed matching verified production
source; source hashes retained in [candidate manifest](../assets/ap-12/validation/candidate-source-sha256.json).
Validation library `ap12-owner-final-20261128`, shared crossing amendment A, Manual.
The environment clock advanced to November 29 during delivery. The prior flight
correctly expired its continuation window; a fresh full fixture was launched in
`ap12-owner-preview-20261129` with the same build. This handoff refresh did not
rerun acceptance flows or change source. Overnight waiting is excluded from effort.
Final preview is Armed inspection; tap a row for static values or Disarm and edit.
The app was explicitly installed/launched with simctl after the interaction session
expired, using the full shared fixture environment.

Host limitation: `open /Applications/Xcode.app/Contents/Applications/DeviceHub.app`
failed `kLSNoExecutableErr (-10827)`, executable missing; the older Developer/Applications
path is absent and Spotlight returned no alternative. Device screenshots and touch
tools remained responsive, but foreground host Device Hub visibility is unverified.
Select AP01-iPad-11-Reference in the owner's available Xcode device canvas.
No human acceptance is inferred from this handoff.

Fresh preview verified November 29 at 07:56:34, PID 69315: [screenshot](../assets/ap-12/live/AP12%20Owner%20Preview%20November%2029-07_56_34_039-screenshot.png), hierarchy alongside it. Lightweight interaction session released without terminating the externally launched app.
