# Issue 312 — half-second Position Check hold

## Validation scope record

- Task/base: #312 only, `3c4533a983b003dde3646e2bd3f39a5c1a4a6591`; this file is the scope and verification ledger.
- Authority: owner implementation/verification/commit/push/PR request, 2026-12-10; issue #312; approved PCMC-07 and control portion of PCMC-11, paired baseline `2160d397ea14dc4f61556fed7b04173fe1c3c4db`.
- Owner decisions: AGENTS.md 2026-11-26 cockpit/screen-reader scope and 2026-11-30 default system text size. No exceptions.
- Required: deterministic hold policy, presentation, deadline/coordinator restart tests; Xcode BuildProject; affected Routine UI selection; iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait, default text size; legibility, contrast, touch targets, progress and Reduce Motion. Preserve readiness, cancellation, timeout, retry, permission remedies, original camera A and manual override.
- Excluded: Larger Text, new screen-reader audits, iPhone landscape; map/marker work and adjacent controls. Preserve existing scaling and labels.
- Old mixed requirements: retain default-size cockpit usability; larger-text/new spoken audits superseded by the dated owner decisions.
- Skills: navigation-flight-implement, Figma design-to-code/SwiftUI, SwiftUI Pro, device-interaction; test skill selected when adding tests.
- Tests: exact selection recorded below after inspecting bodies and helpers; Routine only.
- Readiness: clean synchronized main (`0 0`); #310/PR315 and #148/PR316 closed/merged into main, both merge commits ancestors of origin/main; feature branch created; no competing implementation PR.
- Unresolved owner decisions: none.
- Later changes: none.

## Acceptance trace and visual contract

Figma control set [77:144](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-144) retrieved with code and screenshot 2026-12-10, session `9afe94de-7f66-44aa-be0d-a333f4768825`.

| Criterion/state | Authority | Reproduction and observable result |
| --- | --- | --- |
| Ready, holding | PCMC-07; 77:28/37, component 77:30/39 | Shared fixture starts hidden; tap/0.25s no disclosure; 0.5s recognition before release |
| Active, restart | PCMC-07; 77:67/76, component 77:69/78 | Hold 0.65s; continuous 2s accepts once; new hold resets one deadline, release does not end; ordinary tap ends |
| Readiness/request/cancel | PCMC-11; 77:48/57, component 77:50/59 | Acquiring fixture; hold requests acquisition, tap cancels; retry remains available |
| Timeout/unavailable | PCMC-11; 77:87/96, component 77:89/98 | Finite failure fixtures; no position disclosed; reason-specific Try again |
| Permission/loss/closed | PCMC-11; 77:106/115/124/133, component 77:108/117/126/135 | Preserve Allow Location before first decision and Open Settings when denied; loss clears disclosure; next request requires new hold |
| Motion/layout | PCMC-07/11; 79:83/108/133 and control motion rule | All baseline layouts; Reduce Motion keeps progress/acceptance without using animation as a clock |

Measured Figma control: 14-point bold title, 11-point medium detail, 2-point gap, 14-point horizontal insets, 14-point radius, 1.5-point border; illustrative width 174/height 58, adaptive width governed by CockpitView. White background. Ready green #12773A, acquiring blue #0A66E8, failure red #C44B42, active dark orange #9A4A00, border/progress #FF8A00. Progress 4 points at bottom; halfway at 0.25s. No static asset belongs to this control. Preserve existing accessibility-size branch/scaling; default-size styling is ticket scope.

## Verification ledger

Baseline simulator comparison completed before UI edits: parent directly inspected [ready](baseline/ready.png) and [active](baseline/active.png) against Figma 77:144. Ready control is 174×58 points at (420,1064.5), 14-point horizontal insets; old 15-point active title wraps the countdown. Baseline tap ends disclosure. Matching hierarchy files retained.

Preliminary Xcode `BuildProject` passed (23.718s): `/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/41B1B2EF-2C64-4340-B11E-985B764914E6/BuildProject/BuildProject-Log-20261210-092655.txt`. Changed control live diagnostics: zero issues.

Xcode focused test compilation reproduces the existing `FlightRecordingEngineTests.swift:742` error (`nonisolated` cannot be applied). Build log retained in that ActionArtifacts session, `GetBuildLog/1E389EC6-4FCC-4836-99F1-AEA15E4230DD.txt`. As documented by #148/#311, command-line verification temporarily excludes `FlightRecordingEngineTests.swift FlightRecordingCoordinatorTests.swift`; these suites remain unverified, not removed from Routine. Initial sandboxed command was blocked by SwiftPM cache access (`/private/tmp/NavigationFlight-312-focused.log`); elevated invocation recovered.

Focused deterministic selection: `PositionCheckReadinessPresentationTests`, `PositionCheckCoordinatorTests`, `PositionCheckStateTests`, `PositionCheckMapCameraSessionTests`, `PositionCheckPermissionStateTests`, `PositionCheckFeedbackPolicyTests`, `PositionCheckRecoveryPresentationTests`: 41 tests in seven suites passed, `/private/tmp/NavigationFlight-312-focused-v2.xcresult` and matching `.log`. This covers policy/copy, restart generation/deadline, original A/manual ownership, acquisition/lifecycle, permission remedies and existing feedback without a spoken audit.

Gesture iteration retained failures: focused-v2, gesture-v3/v4 show short tap swallowed by nested/high-priority gesture callbacks. Direct device logging confirmed correct hitpoints but no Button callback. Native modifier plus tap (gesture-v5) instead blocked hold recognition. The final native long-press plus simultaneous tap composition resolved the callback conflict; assertions were retained. A missing bounded wait for asynchronous end was restored to the original two-second contract during diagnosis, but did not fix the swallowed callback. Temporary instrumentation was removed. Failed-result screenshots exported from the original focused-v2 bundle to `/private/tmp/NavigationFlight-312-first-ui-export` after recovering TestReport cache permissions, with no test rerun for export.

Selected UI methods, inspected with launch/setup helpers at default size: `testPositionCheckRequiresCompletedHoldAndCanEndEarly`, `testPositionCheckHalfSecondHoldLandscape`; affected readiness, acquisition cancellation, expiry, signal loss, permission loss, background/tab and flight-completion methods; viewport portrait/landscape protect original A and sticky manual ownership through restart. Shared launch policy, full-screen capture, one-leg fixture, real-chart fixture and adaptive action alignment inspected. Only the new landscape wrapper requests landscape, with an entry iPad guard.

Human visual/product acceptance remains unchecked.

## Final verification and acceptance mapping

Final architecture: one `PositionCheckHoldPolicy` supplies the half-second policy and consumes each physical contact once. Native `onLongPressGesture` recognizes the threshold; simultaneous native tap recognition allows ordinary active taps to end. Presentation transitions retain the recognizer. No new timer service or coordinator/camera-session implementation change. Existing monotonic disclosure generation/deadline and original camera/manual-override ownership remain authoritative.

The final app Xcode `BuildProject` passed, 32.223s, no errors: same ActionArtifacts session, `BuildProject/BuildProject-Log-20261210-094147.txt`. Final adapter/policy live diagnostics found zero issues. `final-inputs.json` records final source hashes. The later UI-test-only change adds a timeout screenshot after unchanged assertions; the focused timeout run covers that addition. It does not invalidate the other passing behavior results.

| Check | Result | Retained evidence |
| --- | --- | --- |
| iPad Routine selection, portrait and landscape | Passed: 54 logical tests, 65 executions including parameters, zero failures/skips | `/private/tmp/NavigationFlight-312-final-v2-ipad.xcresult`, matching `.log`; exact command in `test-invocations.json` |
| iPhone 16 Pro Routine selection, portrait | Passed: 10 tests, zero failures/skips | `/private/tmp/NavigationFlight-312-final-v2-iphone.xcresult`, matching `.log`; exact command in `test-invocations.json` |
| Timeout full-screen capture | Passed: one focused UI method | `/private/tmp/NavigationFlight-312-timeout-capture.xcresult`, matching `.log`; `timeout/provenance.json` |
| Scope selection and deliberate-failure fixtures | Passed: 355 classified methods, 14 tooling regressions | `python3 scripts/check-ui-test-scope.py`; `python3 scripts/test-ui-test-scope.py` |
| Before-release activation/restart and one acceptance/contact | Passed on dedicated iPad simulator | `timing/README.md`, full-resolution video frames, filtered recording journal |
| Reduce Motion | Passed: short rejection, accepted hold, restart, tap/end; setting restored | `timing/rmOn.png`, `rmShort.png`, `rmActive.png`, `rmEnded.png`, `rmOff.png` and matching hierarchies |
| Physical haptic sensation | Unverified on hardware; accepted-state haptic request path preserved | Existing accepted feedback tests and `UIImpactFeedbackGenerator` after coordinator acceptance; simulator cannot prove tactile strength |
| Full recording suites | Unverified, existing compiler failure | Temporary exclusions above; neither suite removed or modified |

Final matrix total: **64 logical tests / 75 executions**, all passed; the later focused timeout capture repeats one existing method successfully. Final contact-policy test was added after the preliminary 41-test run and passes in the final 42-test deterministic selection. One broad invocation initially hit a new mutating-method `#expect` expansion error; evaluating mutations into locals fixed the test. Original failed bundle `/private/tmp/NavigationFlight-312-final-ipad.xcresult` retained. The final passing results supersede gesture iterations through v7; v8 first passed the focused interaction. No failures remain in the selected final matrix.

| Issue acceptance criterion | Objective evidence/status | Human decision |
| --- | --- | --- |
| Initial/restart timing and copy use 0.5 seconds; activation before release | Passed: shared policy/copy test; 0.65s UI recognition on all baselines; initial and restart video frames while each 2s contact remains down | Visual/product acceptance pending |
| Short contacts disclose nothing; continuous hold accepts once; restart neither ends nor stacks deadlines | Passed: tap/0.25s UI rejection, sustained/restart/tap flow; journal exactly one request per 2s contact; contact guard and coordinator stale-generation/deadline tests; viewport tests retain A/manual override | Acceptance pending |
| Acquisition, cancel, timeout, retry and permission remedies preserved | Passed selected lifecycle/readiness/acquisition/expiry/education tests; reason-specific explanations retained; unit tests distinguish initial Allow Location from denied/restricted Open Settings; existing remedy dispatch retained | Acceptance pending; native observations below |
| Progress/haptic with Reduce Motion, independent of animation timing | Progress and interaction passed with Reduce Motion on; restored setting. Native gesture owns recognition; coordinator owns deadline; haptic remains after accepted effect | Visual/tactile usability acceptance pending |

## Rendered comparison

Parent directly retrieved and inspected Figma **77:144**, including all twelve variants, and device excerpts **79:83/108/133**, in session `9afe94de-7f66-44aa-be0d-a333f4768825`; then directly inspected each cited final image. Controls contain no static image assets. Marker/card/chart assets in device excerpts remain outside this ticket. Synthetic one-leg test captures deliberately isolate the control; the real-chart timing and viewport runs separately protect chart interactions.

| State | Exact approved reference | Inspected simulator evidence | Agent comparison |
| --- | --- | --- | --- |
| Ready | 77:28 / component77:30 | `ipad-portrait/9B14A28A-FDE2-4E3E-B933-7B2ACB978866.png` | Matched scoped typography/color/shape/copy |
| Holding | 77:37 / component77:39 | `timing/frame-1.30.png` | Matched bounded visual progress treatment; not a precision latency measurement |
| Active | 77:67 / component77:69 | `ipad-portrait/854B8014-47CA-416B-ACE8-DF1776D4F6EC.png` | Matched, single-line countdown |
| Restart | 77:76 / component77:78 | `timing/frame-3.60.png`, `timing/frame-4.10.png`; `ipad-portrait/E7416350-9A8F-4DC0-9C57-4AFA42A7AE93.png` | Matched progress and retained active presentation |
| Acquiring readiness | 77:48 / component77:50 | `ipad-readiness/BA588F1F-9ED9-4D31-B892-6331FA49870D.png` | Matched |
| Requested/cancel | 77:57 / component77:59 | `ipad-requesting/9B405F88-1929-4348-A38F-F424AD0B39D1.png` | Matched explicit Tap to cancel |
| Timeout | 77:87 / component77:89 | `timeout/725882BF-DC4E-442F-8FC6-BDFBA2979C4E.png` | Matched explicit Try again |
| Unavailable/retry | 77:96 / component77:98 | `ipad-readiness/274FF2F9-55BC-4089-8109-EA76DDEF8908.png` | Matched; structured source explanations retained |
| Denied permission / permission lost | 77:106/124 / components77:108/126 | `ipad-readiness/F94DA0BC-47EF-4AE8-80E7-06A3E918E540.png`; permission-loss UI test | Same projected permission control matched; native route observations below |
| Signal lost | 77:115 / component77:117 | `ipad-signal-lost/3A2F7804-78A9-49D3-BE36-9425C443ADD7.png` | Matched Dismiss and no countdown |
| Closed | 77:133 / component77:135 | `ipad-portrait/5016CD27-68CD-4CBD-9C32-0F268FED031E.png` | Matched ready state after cleanup |
| iPad landscape | 79:108, control77:69 | `ipad-landscape/D6CA9E70-24F9-4276-8E1F-527E3311E8F5.png` plus ready/restarted/ended in that folder | Matched control; existing side console layout intentionally retained |
| iPhone portrait | 79:133, control77:69 | `iphone-portrait/E4DBEBB6-58F6-42C8-B1FA-3EEA2683B9B2.png` plus ready/restarted/ended in that folder | Matched adaptive control; existing compact layout retained |

Geometry: native title/detail14 bold/11 medium,2pt gap,14pt radius,1.5pt border; regular horizontal inset14pt, existing compact inset10pt intentionally retained. Source and screenshot border envelopes compared in `control-measurements.txt`/`control-measurement-method.txt`: portrait174×58pt from the hierarchy; landscape approximately338×58pt and phone approximately185×52pt inferred from their colored outer stroke envelopes, allowing1pt tolerance for centered stroke/antialiasing. Every baseline exceeds44pt touch height. Restart progress scan is8pixels=4pt tall. Native font rendering, centered border antialiasing and adaptive widths are platform/layout supplied. Default-size colors match the scoped design tokens; approved small-text contrast values are ready5.64:1, acquiring5.15:1, failure4.74:1, active6.26:1 on white. Direct visual comparison found no scoped overlap/truncation. Human visual acceptance is still unchecked.

Original result bundles stay in `/private/tmp`. Export folders retain original attachment filenames, manifests, losslessly gzip-compressed source patches and provenance; export never reran a test. Source state in provenance is export-time state, with final hashes and the single capture-only test change explained above. Device-tool captures are full-screen at point resolution; XCTest exports and within-contact video frames retain native pixel resolution.

## Native permission observations

On the dedicated preview simulator, the live source displayed the native location prompt at session entry over education, before cockpit interaction. After Don't Allow → Not Now → Start leg → close checklist, the denied control correctly showed **Permission required · Open Settings**. Tapping it backgrounded the app and launched Settings; Settings retained its prior Motion page. Therefore external Settings launch is verified, while an app-specific Settings destination and a cockpit-button-triggered initial permission prompt are **unverified**. No authorization implementation was changed for this ticket. Initial Allow Location versus denied/restricted Open Settings copy is deterministically tested, and the existing reason-dependent action dispatch is preserved. The simulator's prior undecided location permission was reset afterward. See `permission/README.md` and retained screenshots/hierarchies.

## Owner walkthrough and handoff

Use **NavigationFlight — Position Check Off Track Visible**, Debug, default system text size. It opens the supplied Flight Plan on its active first leg with real chart and moving fixture GPS, Position Check initially hidden. Source matches `final-inputs.json`; app bundle `com.bensaidj.NavigationFlight`, installed from `/Users/john/Library/Developer/Xcode/DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Build/Products/Debug-iphonesimulator/NavigationFlight.app`.

1. Tap Position Check, then try a short contact: position stays hidden.
2. Hold through0.5s; progress appears and disclosure begins before lifting.
3. While active, hold again to restart one ten-second window. Pan the chart first to check that restart retains manual control.
4. Tap to end, or allow expiry; the original map returns. A new disclosure requires a new completed hold.

A live ready preview is launched on **NF-Issue-296-Preview**, iPad Pro11-inch M5, UDID `8699EAD2-F479-46C0-AFE9-F1C8A701AE53` (existing simulator name reused). Device Hub is open; select that device and View Screen if needed. The process was verified at launch (PID29742), with a final ready screenshot/hierarchy under `handoff/`. Leave the app running for owner interaction. Human acceptance, merge and issue closure remain with John.

Approximate active effort: exploration6min, implementation5min, test/tool repair12min, verification15min, delivery6min; owner wait excluded. Avoidable reruns arose from gesture callback composition and a mutating Swift Testing macro assertion; earlier callback instrumentation would have shortened gesture diagnosis. Permission/cache recovery and retained-result export did not rerun successful tests. The final matrix ran once after stabilization; only the timeout method repeated to add its missing state capture.
