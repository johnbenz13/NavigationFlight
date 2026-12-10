# Issue 313 — disclosed aircraft recognition

## Validation scope record

- Task: #313 only; base `76bd98f3aa189e5533329e4bd99446f624bd9f6f`; branch `feature/disclosed-aircraft-recognition`; record here.
- Authority: owner implementation, verification, commit/push/PR request, 2026-12-10; complete issue #313 (no comments), approved product/design/technical baseline `2160d397ea14dc4f61556fed7b04173fe1c3c4db`.
- Decisions: AGENTS.md 2026-11-26 cockpit/screen-reader scope and 2026-11-30 default text size. No exceptions.
- Required: focused marker/resource/projection/recovery tests, Xcode BuildProject, affected Routine UI tests, actual-chart screenshots on iPad Pro 11 portrait/landscape and iPhone 16 Pro portrait; usable true course and unknown course, guidance outcomes, end/cleanup, contrast/shape/legibility and relevant Reduce Motion.
- Excluded: Larger Text, new screen-reader audits and iPhone landscape. Preserve scaling/labels, guidance algorithms, camera policy, hold control and surrounding cockpit design.
- Old mixed requirements: retain default-size operational checks; defer superseded text-size/spoken checks, never count them as passes.
- Skills: navigation-flight-implement; Figma design-to-code/SwiftUI; SwiftUI Pro; Swift Testing; device-interaction for bounded simulator verification; PR writing at delivery.
- Exact test selection: inspect methods/helpers before execution, record final selections below. Routine only.
- Readiness: clean tree; fetched origin; #310 closed by merged PR #315 (`6c3ef54`), ancestor of origin/main; priority #148 closed by merged PR #316 (`34b6391`), ancestor of origin/main. Main synchronized `0 0`; feature branch created before source edits. No open implementation PR for #313.
- Unresolved owner decisions: none; human visual/product acceptance remains pending.
- Later changes: none.

## Pre-edit visual contract and acceptance trace

Figma design context and screenshots retrieved and directly inspected on 2026-12-10, file `hllTgfGTAG4cEXyqiDesSu`. Only feature subregions govern implementation; chart and neighboring console controls are context.

| Criterion/state | Observable result | Exact authority | Reproduction/verification |
| --- | --- | --- | --- |
| Directional marker | Approved nose-up vector, 40-point canvas, pink fill and contrasting edges; true GPS course map-aligned | PCMC-12; 76:9 (source 67:6), 78:52 | Native vector resource test; actual chart repeatable off-track fixture; course/bearing rendering checks |
| Unknown/unusable course | Outlined pink neutral dot, no directional plane or invented course/time | PCMC-12; 78:92 / 78:95 | Position-only fixture, quality/overlay tests, chart screenshot |
| Recovery available | 284×122-point card where space permits; 16 radius, 1.5 orange border; dark orange heading 12 bold; labels 10 bold; values 27 bold; note 11 medium | PCMC-11; 78:52 / 78:60–67 | Recovery fixture and baseline device screenshots; existing guidance values remain dynamic |
| On track | 284-point explanation, 12 inset, 4 spacing, 14 radius, 1.5 orange border; title 11 bold, detail 13 | 78:77 / 78:85 | On-track fixture; no course/time/vector/intercept |
| Position only/no intercept/extreme displacement | Same explanation geometry and reason-specific existing copy; no invented values | 78:92, 78:104, 78:119 | Existing outcome fixtures and presentation tests |
| End/unusable position | Every disclosure shape disappears, no stale marker/accuracy/vector/intercept | PCMC-02/11; 78:134 | End and signal/permission/expiry regressions, SDK source observations |
| Device adaptations | Existing regular leading/top 20/80, compact 12/58; 284 card and 40 plane | 79:83, 79:108, 79:133 | iPad portrait/landscape and phone portrait, default size |

Measured Figma halo: 64-point circle, #FF2D55 at opacity 0.12, no stroke (79:96 / SVG export). It is decorative separation, not the geographic uncertainty area. Native map projection remains responsible for actual marker visibility. The plane vector occupies the approved 40-point canvas (ink inset 4/3 points); neutral source bounds are 18 points plus its exported contrasting outline. Native text rendering may vary; compare geometry and bounded visual treatment separately. Preserve existing accessibility-size fallback without adding validation scope.

## Verification ledger

See the executed checks and retained results below.

### Implementation and ownership

The renderer loads two unchanged PDF vector exports through the existing asset catalog and existing source/layer/image identities. A 40-point nose-up aircraft rotates through the existing `course` feature attribute with map alignment; the existing quality projection chooses neutral when movement/course quality is unusable. No magnetic suggested course is used for orientation. The halo matches the approved pink/opacity without conflating it with GPS accuracy. Its measured envelope is shared with the existing projection adapter so clipping checks stay consistent; the framing algorithm is unchanged.

The existing SwiftUI recovery view now uses the approved card/explanation geometry, typography and orange treatment. Existing values, messages, scalability fallback, labels and identifiers remain. No guidance calculation, eligibility, timer, progression, storage or surrounding cockpit change is included.

Opt-in debug/simulator evidence samples extend the already disposable navigation fixture: unknown course, a stationary fix beyond the active leg, and cycling cardinal true courses. They exercise the normal quality/guidance/renderer path. Turning deliberately overrides measured course for synthetic visual inspection; it is not a real-flight recording. The ordinary three shared schemes retain their original replay. The selectors are `NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_SAMPLE=unknown-course|no-intercept|turning`; omit the variable for ordinary fixtures.

### Executed checks and retained results

All commands use the Routine plan, default text and serial UI execution. Final source was frozen before `stable-*` and `integration-*` runs; exact source patches are retained as lossless `source.patch.gz` files in screenshot exports (compressed to preserve patch context without whitespace-check noise).

| Check | Result | Original evidence |
| --- | --- | --- |
| Xcode BuildProject, normal application | PASS | ActionArtifacts session `8D212B72-349C-47CF-9E9D-D67BFBA3092F`, `BuildProject/BuildProject-Log-20261210-104047.txt` |
| Marker, native projection, fixture, recovery, quality and guidance suites + 5 affected UI regressions | 37 PASS | `/private/tmp/issue313-final-ipad.xcresult`, `.log`; [summary](regression-ipad-summary.json) |
| Native packaged color/edge/size and 0/90/180/270° at bearing 37°; fixture tests | 15 PASS; UI failure separately retained | `/private/tmp/issue313-final-phone.xcresult`, `.log`; [summary](native-phone-and-failed-ui-summary.json), [native attachments](native/provenance.json) |
| Final iPad five-state matrix in portrait and landscape; final fixture source tests | 9 PASS | `/private/tmp/issue313-stable-ipad.xcresult`, `.log`; [summary](stable-ipad-summary.json) |
| Final iPhone five-state matrix | 1 PASS (5 scenarios, each with End/next action) | `/private/tmp/issue313-stable-phone.xcresult`, `.log`; [summary](stable-phone-summary.json) |
| UI inventory consistency | PASS: 357 classified methods | `python3 scripts/check-ui-test-scope.py` |
| Scope policy regression fixtures | 14 PASS | `python3 scripts/test-ui-test-scope.py` |
| Swift diagnostics | No source errors | Xcode refresh for renderer/recovery view/native projection tests; three existing SDK camera async-alternative warnings retained |

The five affected existing UI regressions above are recovery outcomes, signal loss, permission revocation, and disclosure/acquisition expiry, plus the new landscape matrix. Six focused suites are `AviationMapPositionDisclosureTests`, `PositionCheckCandidateProjectionTests`, `PositionCheckNavigationFixtureTests`, `PositionCheckRecoveryPresentationTests`, `ActiveLegRecoveryCalculatorTests`, and `PositionCheckQualityPolicyTests`. No deferred suite, Larger Text, spoken audit or full-app suite was run. The historical recording test-build failure from #148 did not reproduce in these current builds; no exclusion flags were used.

### Diagnosed failures and reruns

- The initial asset test incorrectly expected a square neutral PDF export. Native loading showed 21×24 effect bounds; retained the unchanged approved export, corrected the assertion and verified actual pink/white/dark pixels. Final resource/native tests pass.
- A device capture overlapped the first unit launch and lost the app connection. This was a test-process termination, not an established application crash. Exclusive relaunch/capture succeeded; no product workaround was introduced.
- Xcode RunSomeTests cached the newly added UI methods as disabled even after Routine was regenerated. `xcodebuild test -testPlan Routine` executes the reviewed selection correctly and retains complete original bundles. A first attempt to export an Xcode ActionArtifacts bundle found no Info.plist; all retained screenshot exports instead use intact original command-line results, without rerunning for export.
- First phone matrix: the beyond-leg moving sample triggered legitimate further minimum-zoom adjustments and timed out waiting for a stable camera. Changed only that explicit screenshot fixture to a stationary fresh fix with usable course; retained the original failed bundle/summary and reran the affected matrices and fixture tests. Assertions and production camera policy were preserved.
- Late preservation of semantic dark-mode text colors and the fixture refinement warranted the `stable-*` matrices. Ordinary light/default presentation and unrelated regression evidence remain applicable. No further source changes followed those runs.

## Human acceptance

Implementation and objective checks are ready for human visual/product approval. All four issue criteria include visual judgment and remain unchecked until the owner approves; no merge or issue closure is performed. [Exact-node screenshot comparison](SCREENSHOTS.md) covers all five active outcomes and no-overlay End on every baseline layout. No outstanding feature-region discrepancy was found by the implementing agent; that is not human acceptance.

Final combined Stories 1–4 integration on the new marker/halo passed: **3 iPad methods** (viewport portrait, viewport landscape, completed-hold/end) and **2 iPhone methods** (viewport portrait, completed-hold/end). Originals: `/private/tmp/issue313-integration-ipad.xcresult` / `.log` and `/private/tmp/issue313-integration-phone.xcresult` / `.log`; [iPad summary](integration-ipad-summary.json), [phone summary](integration-phone-summary.json). Each viewport method exercises on-track, visible off-track, and offscreen real-chart fixtures, no camera change for visible fixes, minimum zoom-only framing offscreen, manual override/restart and original camera restoration/GPS cleanup. The hold method retains tap/short-hold rejection and accepted/restart/end behavior. The methods were inspected before selection; no additional accessibility scope is implied.

[Verified source/resource hashes](verified-inputs.json) identify the candidate independent of the later documentation-only commit. Native aircraft PDF SHA-256: `d4075f53d3d9d924479f838b143490608de570b387e482dc89090ae51dcf7b25`; neutral PDF: `22a9259339eb16f294be3a97d733cf5fa8780ed25bdcc99d19484c6a8e1dcc3b`.

## Try the candidate

Starting state: checkout this feature branch, select an existing Position Check shared scheme and the baseline simulator in Xcode. Run uses a new disposable library and an active first leg of the existing real flight plan; no import, live location permission or Xcode GPX playback is needed.

1. Select **NavigationFlight — Position Check Off Track Visible** and run. Hold **Position Check** for at least 0.5 seconds. Inspect the pink plane, true-course direction and Rejoin Active Leg card. Tap to end; the aircraft, halo/accuracy, recovery vector/intercept and card disappear. [Result](ipad-portrait/D4734341-1D89-45B5-A46F-AE9E0739784D.png).
2. Select **NavigationFlight — Position Check On Track** and repeat. The aircraft appears with **ON TRACK**, without a suggested course/time. [Result](ipad-portrait/90A1B05D-C319-473B-8F90-5BECF9085287.png).
3. For the neutral state, add the Run environment variable `NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_SAMPLE=unknown-course` to the Off Track Visible scheme temporarily, then rerun and hold. Inspect the outlined pink dot and **POSITION ONLY**. Remove the variable afterward. [Result](iphone-portrait/0EE10103-7E14-411C-ACAE-E57B397A35D5.png).
4. For changing direction, use `NAVIGATION_FLIGHT_UI_TEST_POSITION_CHECK_SAMPLE=turning` on that same scheme, run, hold and watch four cardinal courses cycle every two seconds. Direction is synthetic and independent of the magnetic suggested course. Remove the variable afterward.
5. To inspect other outcomes, use `no-intercept` on Off Track Visible, or use the ordinary **NavigationFlight — Position Check Offscreen** scheme with no evidence override. No tactical course/time is fabricated. [No intercept](iphone-portrait/13E437D4-AC37-4CFD-8E1F-94AF322E3C96.png), [extreme displacement](iphone-portrait/9B697FDB-1F8D-486E-A656-149217A6A66B.png).

Rerunning resets only the disposable fixture. Production disclosure remains ten seconds. Optional UI-test duration overrides used for manual captures do not change that default. The [screenshot index](SCREENSHOTS.md) covers every baseline layout and exact design target.

### Reduce Motion and live handoff

System Reduce Motion was enabled through Settings on iPhone 16 Pro, verified ON in screenshot and hierarchy, then restored to its original OFF state. Directly inspected [ON](motion/Issue313Motion-10_47_01_928-screenshot.png), [active aircraft/card](motion/Issue313Motion-10_47_18_376-screenshot.png), [End/restored chart](motion/Issue313Motion-10_47_29_840-screenshot.png), and [original setting restored](motion/Issue313Motion-10_47_38_965-screenshot.png), with matching hierarchy files. Hold activation, static vector/halo presentation and End/cleanup work under that system setting. The initial early capture lacked a clearly visible sprite and was inconclusive; a fresh launch with immediate and settled captures showed the complete aircraft without clipping. No source workaround was made and no cause for that transient absence is asserted.

Owner preview: installed candidate from this checkout on **AP01-iPad-11-Reference**, UDID `07C2B017-8241-45BD-B859-E82C930C634F`, iOS 27.2; bundle `com.bensaidj.NavigationFlight`, off-track-visible shared-scheme fixture, portrait/default size, ordinary ten-second disclosure. PID `46965` and the [current Ready screenshot](handoff.png) verify a live active flight with no modal; Device Hub was opened. Select that named simulator and View Screen if Device Hub shows another device. Hold Position Check for 0.5 seconds, inspect, then tap End. The device session lacks debugger attachment and reported NotRun even though the hierarchy/image show the foreground process; this is not a claim of a debugger-connected launch. No further testing/reinstallation will interrupt this preview.

Final local link/path review, UI scope consistency and `git diff --check` passed. Approximate active effort: exploration/authority 8 minutes; implementation 6 minutes; test/tool repair 4 minutes; verification/direct comparison 12 minutes; delivery 3 minutes. Avoidable reruns came from the overlapping device capture/unit launch and an initially moving screenshot fixture; result-export recovery did not rerun tests.
