# Issue 311 — aircraft visibility

**Current owner update (2026-12-10):** open presentations/callouts are canceled
before Position Check and stay closed on End. The previously recorded phone
no-fit decision is resolved by this instruction; historical evidence below is
retained with its original limitations. See the final cancellation follow-up.

## Validation scope record

- Task/revision: #311 only, base `34b6391ebef7473fed689890304f33ac287a207a`; this file is the scope/verification ledger.
- Authority: owner implementation, verification, commit/push/PR request 2026-12-10; issue #311 and approved PCMC baseline `2160d397ea14dc4f61556fed7b04173fe1c3c4db`.
- Owner decisions: AGENTS.md 2026-11-26 cockpit/screen-reader scope; 2026-11-30 default text size. No exceptions.
- Required: pure policy/session tests, SDK projection/minimality tests with pitch and asymmetric insets, Xcode build, relevant Routine UI regressions; all three shared fixture schemes on iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait; real-chart before/during/restored camera observations and screenshots; relevant contrast, legibility, touch and Reduce Motion.
- Excluded: Larger Text, new screen-reader audits, iPhone landscape; hold/marker redesign (#312/#313), surrounding cockpit/chart changes. Preserve existing scaling/labels.
- Old mixed requirements: default-size usability retained; deferred portions superseded by dated owner decisions above.
- Skills: navigation-flight-implement, Figma design-to-code/SwiftUI, SwiftUI Pro, Swift Testing, device-interaction.
- Exact tests/results: final policy/session/SDK and viewport selection plus retained broad restoration/lifecycle selection; see verification ledger below.
- Unresolved owner decision: phone selected ETA callout can prevent any zoom-only fit; reported to owner, decision pending, no fallback accepted.
- Readiness: #310/PR315 and #148/PR316 CLOSED/MERGED into main, both merge commits ancestors of origin/main. Clean synchronized main `0 0`; feature/position-check-aircraft-visibility created; no competing PR.
- Later changes: final source hashes in final-inputs.json; no scope expansion.

## Acceptance trace and visual contract

| State/criterion | Authority | Observable result and reproduction |
| --- | --- | --- |
| Visible on/off leg | PCMC-03; Figma 76:28/76:42 | Shared On Track / Off Track Visible schemes; no setter, ownership or callout change |
| Offscreen B | PCMC-04; Figma 76:57 | Offscreen scheme; fixed center/bearing/pitch/insets, maximal feasible zoom; full rotated marker + proposed 12-point margin |
| Fresh fix / manual C / restart | PCMC-05/06; Figma 76:71 and 76:94 rule | Subsequent fix may zoom out only; real pan synchronously disables adjustments through restart |
| Restored A | PCMC-01; Figma 76:85 | End temporary B/C; Story 1 exact original camera and semantic context |
| Occlusion/device layouts | PCMC-11; Figma 79:83/108/133 | Measure runtime card/chrome/callouts in map coordinates; baseline devices/orientations |

Figma 76:14 retrieved with full design context and screenshot 2026-12-10 (session `4d03fa0f-fdad-42ec-a7d4-e6b1dc9330c3`). Camera diagrams explicitly describe relationships, not chart geometry: 400×260 schematic boxes do not mandate map size. Existing card/layout remains unchanged; design contract specifies regular 20/80 and compact 12/58 leading/top, 284-point card. Current marker remains ticket #313 scope; policy must measure its actual current footprint. Native SDK supplies projected positions/pitch/insets. Human visual/product acceptance stays unchecked.

## Verification ledger

Pre-edit inspection: existing disclosure clears callout/ownership and fits aircraft plus intercept with fixed 150/90/130/110 padding. This was the pre-edit source finding; baseline comparison and subsequent verification are recorded below.

Baseline app comparison was completed before changing the renderer/UI path.
The initial pure-policy/session additions did not alter the installed baseline.
[Original A](baseline/before-screenshot.png), [baseline disclosure](baseline/active-screenshot.png),
and [restored A](baseline/restored-screenshot.png) retain full-screen captures and
matching hierarchy files. Parent directly inspected before/active beside Figma
76:14. Baseline map bounds were (0,96,834,790), native zoom observation rounded
12x → 14x, with aircraft centered and leg reference lost. Restored A visually
returned; this baseline comparison is not new acceptance of Story 1.

Preliminary candidate `BuildProject` passed (log `BuildProject-Log-20261210-023322.txt`
in Xcode ActionArtifacts session `F1E0ED54-0420-4CEA-A26E-EF4CEDD47B42`).
Initial import/API spelling build diagnostics were fixed before this passing build.
The first focused Xcode test build reproduced the documented pre-existing
`FlightRecordingEngineTests.swift:742` error: `'nonisolated' modifier cannot be
applied to this declaration`. As in #148, focused command-line tests exclude
`FlightRecordingEngineTests.swift FlightRecordingCoordinatorTests.swift` for the
invocation only; those recording suites remain unverified, not removed from Routine.
The sandbox also blocked SwiftPM/TestReport cache access; repeated invocation with
required cache/simulator access retained the original failure and passed.

Focused policy/session/SDK/source contract run: 16 tests passed (18 parameterized
executions), zero failures/skips, original `/private/tmp/NavigationFlight-311-focused-v2.xcresult`.
SDK camera projection tested 0°,24°,45° pitch and asymmetric insets, actual
post-application marker within one point, tighter 0.01 zoom rejected, live camera
unchanged during evaluation. One later pure fresh-fix test and native-label
occlusion additions require the final matrix below; preliminary results do not
cover those additions.

First real-chart viewport test passed on iPad portrait, all three scenarios with
pan/restart and selected-callout visible scenario, original
`/private/tmp/NavigationFlight-311-viewport-ipad.xcresult`. Final matrix rechecks
this behavior after the last occlusion-measurement additions.

The broad matrix (`/private/tmp/NavigationFlight-311-final-matrix.xcresult`) ran
56 executions: 53 passed, one failed, two iPad-only methods correctly skipped on
phone. All four-exit automatic/manual restoration, selected-callout restoration,
acquisition, hold/end, background/tab and expiry regressions passed. The failed
phone viewport case selected an ETA callout before activation; that callout
covers most of the chart. The policy returned `cannotFit`, preserving the camera
and callout. The test's assumption that this remained an unobscured visible
fixture was invalid. This is also a concrete supported-layout product conflict:
#311 requires an owner decision before accepting any fallback. Owner decision
requested in conversation; pending. No fallback accepted or implemented.
Original failed test attachments exported without rerun to
`/private/tmp/NavigationFlight-311-matrix-viewport`; the 1206×2622 off-track-visible
before image is `29EFF6DF-AEBB-45C3-B7A2-514A9F91E176.png`.

Final SDK footprint refinement follows the pinned MapLibre circle/symbol shader
perspective rules, deriving screen camera distance from public camera altitude,
meters-per-point and pitch. Candidate halo scaling and four icon corners now
include pitch and course. Native rendered-feature envelope queries at 0°/24°/45°
pitch agree within one screen point, including asymmetric insets; 0.01 tighter
zoom fails visibility. `/private/tmp/NavigationFlight-311-pitch-sdk-v2.xcresult`
passes all three cases. The first rendered-query fixture failed because it left
MapLibre automatic inset adjustment enabled; production disables it. Aligning
that test input with production fixed the test without relaxing assertions.
The previous broad matrix predates this footprint refinement and two explicit
Next-leg focus override hooks. Its restoration/lifecycle checks remain useful;
a focused final viewport/SDK run and live focus-command smoke must cover the
changed projection/focus paths before delivery.

## Final verification and acceptance status

Final input hashes are retained in [final-inputs.json](final-inputs.json). Final
focused result `/private/tmp/NavigationFlight-311-final-viewport.xcresult`: 19 named
tests, **41 passed executions, zero failures, one expected phone landscape skip**.
The baseline device matrix includes all three fixtures on iPad portrait/landscape
and iPhone portrait. Unit/SDK coverage includes fresh fixes, nonmonotonic
occlusion, cannot-fit/deferred layout, sticky override, pitch 0°/24°/45° and
asymmetric insets. [Summary](final-viewport-summary.json).
The earlier [broad regression summary](broad-matrix-summary.json) retains the
53 passing restoration/lifecycle executions and known callout failure described
above; it is not represented as a wholly passing suite.

Final normal Xcode `BuildProject` passed at 03:02:29 with no exclusions. Log:
`/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/F1E0ED54-0420-4CEA-A26E-EF4CEDD47B42/BuildProject/BuildProject-Log-20261210-030229.txt`.
UI inventory policy passed (354 classified methods), policy tool tests 14 passed,
and shared-fixture checker passed all three exact scenarios. The recording test
compile blocker above remains an explicit limitation of test execution.

[Original screenshots and exact Figma comparisons](SCREENSHOTS.md) cover all nine
scenario/layout combinations before, active, manually changed/restarted and
restored. Measured SDK camera observations are in `observations/` with original
attachment provenance in each export directory. For visible fixtures zoom stays
10.5 and the viewport policy makes zero setters. Offscreen: iPad portrait
10.5 → 9.293489990234187 → 10.5; landscape 10.5 → 9.274356689452933 → 10.5;
phone 10.5 → 8.078680419921497 → 10.5. Exactly one automatic setter each,
with unchanged center/bearing/pitch/insets. Restore compares all camera fields
within 1e-6. Manual pan and pilot Next-leg focus synchronously establish sticky
override; restart retains it. Prior selected-callout exit regressions passed.

| Issue acceptance criterion | Evidence | Status |
| --- | --- | --- |
| Visible marker: no setter/context clearing | Visible unit policy + both visible fixtures × three layouts, camera/ownership/callout observations | Objective checks pass; human visual acceptance pending |
| Offscreen: minimum zoom-out, fixed center/bearing/pitch | Offscreen fixture × three layouts; native projected/rendered footprint and tighter 0.01 zoom rejection | Objective checks pass; human visual acceptance pending |
| Fresh fixes zoom out only; manual synchronous through restart | Pure fresh-fix tests, session test, actual pan/Next-leg focus and restart UI tests | Pass |
| Restore A and account for chrome/callouts/rotated marker | Final before/after camera checks, real measured exclusions, pitched SDK envelope; broad four-exit/selected-callout restoration | Pass for demonstrated fixtures; phone callout conflict unresolved |
| Demonstrate minimality under pitch/insets; report no-fit | SDK 0°/24°/45°, asymmetric insets, nonmonotonic policy test; concrete phone callout capture | Checks pass; required owner no-fit behavior decision pending |

No acceptance boxes on the issue were checked. Visual/product approval, PR
approval, merge and closure remain the owner's separate decisions. This is a
**draft implementation with an unresolved supported-layout behavior decision**,
not a completed ticket or an accepted fallback. Current cannot-fit behavior
leaves camera and callout untouched. The owner was asked whether to temporarily
hide/restore the selected callout only in no-fit cases or retain the obstruction
until pilot interaction. Neither choice is authorized yet.

## Try the candidate

The primary iPad `AP01-iPad-11-Reference` (07C2B017-8241-45BD-B859-E82C930C634F)
is running the final source with **NavigationFlight — Position Check Offscreen**,
Debug, bundle `com.bensaidj.NavigationFlight`, fullscreen portrait at Ready.
[Current handoff screenshot](handoff-screenshot.png) and matching hierarchy were
directly inspected. Xcode's active scheme/destination are set to this candidate.
Device Hub/Simulator foreground application discovery was unavailable from this
host (`xcode-select` returned an application directory absent in the accessible
filesystem); process install/run and current device screenshot are verified.
Select that device in Xcode's device canvas to interact.

1. Hold **Position Check** for about one second. The chart zooms out just enough
   to expose the aircraft while keeping the active-leg reference.
2. Pan the chart, then restart the active check. Your framing stays until End.
3. Tap **Position Check** to end; original framing returns.
4. Run the shared **On Track** or **Off Track Visible** scheme to verify activation
   leaves the already-visible map unchanged. Return to Offscreen for comparison.

All three actual shared schemes were also launched live on the baseline phone;
`live-phone/` retains before/active/ended screenshots and hierarchies. Reduce
Motion ON was verified in Settings, activation/end inspected, and the original
OFF setting restored. The implementing agent directly inspected the motion-active
capture: full marker/halo and leg reference remain visible, existing controls
legible. No layout/typography redesign was introduced.

Approximate active effort: exploration/contracts 15%, implementation 30%, test
and tool repair 20%, verification/visual evidence 25%, delivery 10%. Avoidable
reruns: initial SDK API spelling/import fixes, selected-callout fixture assumption,
and native rendered-query fixture's automatic inset default. Cache access and
unchanged recording-test compilation failures were environment/baseline costs.
Owner-decision wait time is excluded.

Original exported source patches are losslessly stored as `source.patch.gz`;
per-directory `patch-storage.json` records the original filename and SHA-256.
This preserves diff context whitespace without introducing Markdown/Git whitespace
violations into the checkpoint. `git diff --check` and local link/hash checks pass.

## Owner follow-up: animated camera changes (2026-12-10)

Authorization: owner requested animated zoom-out and return zoom-in so pilots can
follow the camera change. Reuse the same validation scope and branch/PR. Add a
short eased transition for disclosure zoom-out and restoration; Reduce Motion
remains immediate. Capture of an in-flight camera remains immediate. Revalidate
viewport/restore on all baseline layouts, manual interruption/restart, build and
live motion ON/OFF behavior. The phone selected-callout decision remains pending;
this follow-up does not authorize changing callout visibility or panning.

Animation implementation uses 0.45-second ease-in/ease-out with a transition token
to defer retargeting until completion; the latest fix/layout is then rechecked.
Restore invalidates pending disclosure completion before applying original A.
Capture of an in-flight original remains immediate. [Follow-up validation and
six original endpoint screenshots](ANIMATION.md) supersede the original immediate
camera application evidence for the changed transition behavior. Build passes;
38 test executions pass, zero failures, two expected phone landscape skips.

## Owner follow-up: cancel open presentations (2026-12-10)

Authorization: “when clicking on Check Position it should cancel/close every
opened modal on the screen.” This resolves the selected ETA-callout conflict and
supersedes the original requirement to retain selected callouts through a check.
Cancel open cockpit presentations and uncommitted heading/ETA editors before the
Position Check action/capture; canceled presentations remain closed after End.
Preserve original camera A and committed navigation values. Closing a Next-leg
preview must not itself issue an active-leg camera command. Reuse default-size
baseline layout scope; build, presentation unit tests, all three viewport
scenarios with a selected ETA callout on both devices, selected-callout four-exit
regressions, and live cancellation walkthrough. No new modal, hold or marker
redesign. Human visual acceptance remains pending.

Cancellation verification, first run retained at
`/private/tmp/NavigationFlight-311-dismiss.xcresult` (74 passed executions,
three failing device executions, one expected skip). Two failures exposed a real
input obstruction: ETA editing's invisible console backdrop intercepted the
Position Check hold before the cancellation action could run. Fixed with a
scene-local measured control rectangle and an even-odd hit-test shape on modal
backdrops; other console touches remain blocked. No duplicate control or layout
change. Pure hit-region tests and real editor activation cover this seam.
The phone visible-fixture failure was a fixture assumption: selecting ETA first
refocuses the camera, and the recovery card then requires a small 0.0316 zoom-out.
The authored visible phone fixture is retained for no-op proof; the dedicated
selected-callout test covers cancellation and feasible zoom-out at the refocused
camera. Assertions remain on actual no-op and full-marker feasibility for their
respective inputs. A transient Xcode build did not see the new filesystem file;
registering it via XcodeWrite resolved the missing-type errors. Final source
hashes and rerun results are separate from this initial failure.

Final cancellation result: **79 passed executions, zero failures, one expected
phone landscape skip**. Normal Xcode build passed. [Current acceptance mapping,
original screenshots and live evidence](DISMISSAL.md) supersede the prior no-fit
blocker and selected-callout-preservation claims. No behavior decision remains;
human visual acceptance and delivery decisions remain separate.

## Address review — Finding 1 (2026-12-10)

Scope record: review comment 7576422462 on PR #317, reviewed/current head
228bc7e75da4183bb63d22b955514198e593bf3f. One P2 finding: native SDK marker
footprint disagrees by about five screen points at pitch0; retain full-marker,
12-point margin, minimality and less-than-one-point assertions. Determine whether
projection math, render settling or query oracle is responsible, then rerun all
three pitches/asymmetric insets. Same default-size cockpit/Reduce Motion scope;
no Larger Text, screen-reader audits or iPhone landscape. No UI redesign or
behavior decision authorized. Tests-only fix requires focused native SDK tests
and build; production geometry change additionally requires affected viewport
fixtures on baseline layouts and new captures. Preserve the existing modified
Off Track Visible shared scheme. Standing address-review authorization covers
scoped fixes, verification, commit/push and mapped PR response; no merge/closure.
Finding 1 initially open; human visual/product acceptance remains pending.

Finding 1 final disposition: fixed and verified by correcting the directional
sample, waiting for native idle and measuring actual icon+halo pixels rather
than padded collision boxes. Production code unchanged. All four original edge
assertions remain <1 point, with added exact 12-point native-margin and tighter-zoom
rejection checks. Final 57 executions / 3 iterations pass (all 9 pitch cases), no failures
or skips, no exclusions. Normal Xcode build passes. [Mapped remediation evidence](review-317/README.md)
supersedes earlier feature-query-based one-point proof claims; original historical
results remain retained. Existing Off Track Visible scheme edit is preserved.
