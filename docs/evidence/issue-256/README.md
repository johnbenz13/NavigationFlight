# Issue 256 · Debrief route history

Implementation ready for human visual approval. AC5 remains unchecked; merge and issue closure belong to the owner.

## Authority and scope

Branch `feature/debrief-route-history` starts from synchronized main `3fc8b0f759d691b917e868f003e4fdfa4716194c`. Owner-identified PR #260 is merged to main and its merge is an ancestor. #210 is closed with explicit closure/acceptance comments; its automated closing-PR relationship is empty because the PR used `Refs #210`.

Authority: [issue #256](https://github.com/johnbenz13/NavigationFlight/issues/256), [approved product](https://github.com/johnbenz13/NavigationFlight/blob/46de2ac82d85a04efababed1f82253546667eac5/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md), [approved technical FT-13/17](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md). Immutable Git objects were read; their planning directory is absent from current main.

Scope is accepted route history in the existing Debrief, including cancellation, linked Undo/re-report, and GPS-independent planned geometry. Reuse the shared validated journal interpreter; no estimator/Settings reconstruction or second Undo parser. Excluded: independent successive amendments (#255), diagnostic codec/export sibling, GPX schema, detector/playback redesign and Cockpit/preparation redesign. Supported: iPad portrait/landscape, iPhone Pro portrait, iPad text through Accessibility XXXL, long content, direct touch, resizing and Reduce Motion. Small-phone maximum accessibility sizes, iPhone landscape and new screen-reader gates remain excluded by the issue/owner contract.

## Acceptance matrix

| Criterion | Observable result / next interaction | Fixture / evidence | Status |
| --- | --- | --- | --- |
| AC1 · sequence/identity | Select original/departure/rejoin/Undo/re-report; stable IDs and interval partitions survive disk reopen | 16 disk-backed cases: four GPS variants × waypoint/interior/final/same-leg; history links | Objective checks pass |
| AC2 · accepted facts | Replace/cancel/rearm remain distinct; Undo suppresses whole atomic effects and permits re-report; no local drawing becomes journal geometry | Real recording engine; replacement/departure Undo and bundled original-destination cancellation tests | Objective checks pass |
| AC3 · GPS independence | Known planned roles remain with zero/poor GPS; measured values/aircraft absent; real gaps and correlation preserved | Projection/UI checks; R1 adds fresh-entry before-Fit assertions below | Original post-Fit evidence insufficient for entry; R1 remediation below |
| AC4 · preserved controls | Replay/rate/selection/fit/orientation/free-look/analysis/export entry work; unavailable/invalid/empty evidence stays preserved | 16 ordinary Debrief tests; ordinary UI/retained states/share-cancel tests | Objective checks pass |
| AC5 · rendered usability | Exact role rules and ordinary adaptive shell; wrapping, text, touch, motion and resize | Direct comparisons below, retained simulator runs | Agent evidence collected; John’s visual/mixed acceptance pending |
| AC6 · documentation | Canonical Debrief/amendment docs explain roles, sequence and no-track meaning; evidence posted on issue | Local-link and diff checks; delivery comment | Documentation prepared; delivery comment follows PR |

## Visual contract and direct comparisons

Directly retrieved/inspected Figma nodes in session `de4c1da4-ddf2-4b3c-ac78-969271e6a249`: amendment file `xWhkbk6rNMsqXG8oSLUoLQ` C06 `21:24`, C07 `21:155`, reuse `23:24`; ordinary file `OSPuLyy5Qtde2iajUNeWDL` standard `73:321`, landscape `95:1088`, phone `95:1288`.

[C06](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=21-24) / [C07](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=21-155) / [reuse rule](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24): original/retained ordinary blue, bypass grey dashed, amendment solid teal, measured track cyan. Legend uses measured 13pt text, 26pt samples, 6pt sample gap, 14pt item gap, 14×12pt padding, 12pt corner. Boundary labels use scaled 13pt semibold, 8×5pt padding and 8pt corners. Native/adaptive sizing prevails; chart/route values are illustrative. Existing camera targets measure at least 50×48pt; camera symbols are bounded while text retains scaling. Label text uses semantic foreground/background; dashes and words distinguish roles redundantly. Contrast is a bounded direct visual judgment, not an automated chart-wide ratio audit.

All screenshots linked below were directly inspected by the implementing agent. Bounded route-role treatment matches these rules; full visual/mixed acceptance remains John’s decision.

| State / authority | Retained screenshots | Comparison / limits |
| --- | --- | --- |
| iPad full · C06 / ordinary 73:321 | [full-analysis](ipad-verified-full/49C3DB03-02DD-4F1B-9905-A89FB49F9F5D.png), [full-selected-rejoin](ipad-verified-full/DE04955D-621C-4179-AE08-8C0EF1F32B42.png) | Blue/grey-dashed/teal/cyan and shared C/D/Point 1 labels; compact/expanded consoles retain controls. |
| iPad zero · C07 | [zero-analysis](ipad-verified-zero/DA43F190-B849-4CEB-BF19-3086CC74D6F5.png), [zero-selected-rejoin](ipad-verified-zero/1BD57534-6274-485D-BC0E-BFE99A42AF8B.png) | Planned geometry remains; no aircraft/track or invented measured values. Recenter disabled; fit/free-look available. |
| Landscape full/zero · C06/C07, 95:1088 | [zero-analysis](ipad-verified-landscape/937DDCE4-9CE3-4877-AB09-4DD0D7B72086.png), [zero-selected-rejoin](ipad-verified-landscape/BA97C9F8-4530-4F0B-878C-3EDD1F3A7BA0.png), [full-analysis](ipad-verified-landscape/18AA34BB-7759-4788-B0DB-A65B4391FCB2.png), [full-selected-rejoin](ipad-verified-landscape/70465C28-2061-44C8-94E0-E1D3877E92C2.png) | Existing side console and analysis preserved; distinct Undo/re-report chips scroll. |
| iPad Accessibility M + long names · C07, 23:24 | [zero-analysis](ipad-verified-text/5B19D817-E557-4E91-B391-11D7D5ECFF66.png), [long-boundaries-panned](ipad-verified-text/26E10955-E3D3-45B2-B011-207AF4547F8F.png), [zero-selected-rejoin](ipad-verified-text/52F59776-3C0B-4130-9E13-001E91E2802A.png) | Complete boundary names in separate columns; prose below map and full-width analysis; direct pan exercised. |
| iPad Accessibility XXXL + long names · C07, 23:24 | [zero-analysis](ipad-verified-maximum/EEC3429F-A78B-4191-817F-EB61705DDCC6.png), [long-boundaries-panned](ipad-verified-maximum/225DE327-756F-4309-AD93-168E6453E618.png), [zero-selected-rejoin](ipad-verified-maximum/F57AE0D7-5424-4FB3-AB95-780191DDDEFE.png) | Complete boundary names, bounded controls and stacked telemetry/analysis. [Final transport/actions](ipad-transport-verified/0AF05296-FE40-421A-94D4-ADAF75B38A7C.png) directly inspected: complete times, Fit title, and separate heading/count. |
| iPhone Pro full · C06, 95:1288 | [issue256-full-analysis](phone-verified-full/806A42DE-6D8B-44DF-9F7C-88A0E21AA915.png), [issue256-full-selected-rejoin](phone-verified-full/1F0250B3-DF42-4C16-9565-83C9BAED7C28.png) | Native phone scrolling, full route roles and measured track. Final full/zero device rerun passed at 10:18:50; both captures directly inspected. |
| iPhone Pro zero · C07, 95:1288 | [issue256-zero-analysis](phone-verified-zero/3BB186BB-C8E8-4FDA-B108-FBBE9E0E9A9B.png), [issue256-zero-selected-rejoin](phone-verified-zero/4E2EAD09-DBCC-42EE-9378-894F590A21FC.png) | Planned roles without track or measured values. Final full/zero device rerun passed at 10:18:50; both captures directly inspected. |
| System Reduce Motion · C06, 23:24 | [issue256-full-analysis](ipad-motion-verified/DB27668D-941B-4F76-9B34-599AC30ED703.png), [issue256-full-selected-rejoin](ipad-motion-verified/DA155571-8A29-43BD-BD76-526B9BB916F2.png) | Real Settings ON plus runner assertion; replay/camera/analysis/export interactions pass. No duration measurement claimed. |
| Native resize · 23:24 | [zero-analysis](ipad-resize/4A8A30C7-BA05-40D6-A22B-BB306D0F8243.png), [zero-selected-rejoin](ipad-resize/8FFA1FDF-FAD5-4A8E-A163-5646E170EBFE.png), [resize-after](ipad-resize/DA005CE4-ED65-4835-8B6D-9325E53611DA.png), [resize-before](ipad-resize/D0D3933F-4CB8-4B03-BB02-4718318BC679.png) | Measured 394→834pt window transition and subsequent settled route/analysis interactions pass. |
| Native shrink · 23:24 | [zero-analysis](ipad-resize-narrow/0BD81F98-E111-40C1-A2B6-AB552ED6F8D0.png), [zero-selected-rejoin](ipad-resize-narrow/F3C1A028-ADA3-4858-A752-5519BAFCF3D6.png), [resize-after](ipad-resize-narrow/44675AC1-DE16-483E-A098-5F78325F9847.png), [resize-before](ipad-resize-narrow/6C27DCE1-AAC7-4E7A-81B0-3B9450F4DA82.png) | Full→floating window captured. Later interaction screenshots are full-window; no claim the whole sequence stayed narrow. |

The fixture completes navigation then manually closes with stored complete outcome. Existing Debrief displays “Incomplete · Manually ended” and its preservation banner; detector/closure behavior was not changed to imitate the illustrative header. OS chrome is 834×1210 rather than design 834×1194. Existing tab chrome can overlay scrolled content; controls remain reachable by scrolling. These are disclosed shell/fixture differences, not full-frame parity claims. At extreme text, labels occupy much of the map; complete names can be inspected by pan. No exhaustive cross-product of all text sizes/window widths is claimed.

## Verification ledger

All counts below exclude duplicate iterations; passing checks are reused only while their covered inputs remain valid. No full application-wide suite is claimed.

| Source / device / time (2026-11-30 +02:00) | Check | Result / retained artifact |
| --- | --- | --- |
| Final domain, 09:19:54 | 20 route-history executions + 16 ordinary Debrief + 111 recovery | 147 passed, no skips; original result `09-19-54` |
| Stable standard UI, 09:05:06 | Zero/gapped/poor GPS | 3 passed; original result `09-05-06` |
| Stable ordinary behavior, 09:26:10 | Ordinary controls/exit, playback-end/no-position/unreliable-course, six retained/unavailable evidence states, intermediate text | 4 passed; original result `09-26-10` |
| Stable export behavior, 09:33:42 | Includes ordinary export/share cancellation | Batch 5 passed; original result `09-33-42` |
| System Reduce Motion ON, exact iPad 5D24EA92, 09:43 | [issue256-full-analysis](ipad-motion-verified/DB27668D-941B-4F76-9B34-599AC30ED703.png), [issue256-full-selected-rejoin](ipad-motion-verified/DA155571-8A29-43BD-BD76-526B9BB916F2.png) | 3 passed; `/private/tmp/issue256-system-verification-final.xcresult`; Settings proof in `system-setting` |
| UIEvidence-iPad, 09:58:10 | Largest text + live shrink | 2 passed; original result `09-58-10`; native resize captures above |
| UIEvidence-iPad, 10:10:48 | Full/zero portrait, full/zero landscape, Accessibility M/long content, ordinary controls | 5 passed; `ipad-verified-*` exports |
| iPhone 16 Pro, 10:18:50 | Full/zero track, preserved transport/camera/analysis/export | 2 passed, no skips; `phone-verified-*` |
| Exact iPad 5D24EA92, 10:21–10:24 | Real Reduce Motion ON + maximum text/action capture | 2 passed; `/private/tmp/issue256-release-verification.xcresult`, `.log`; final motion captures above |
| Final accessibility-only transport, 10:25:17 | Largest text/long content and complete transport | 1 passed; final transport capture above; normal-size and motion inputs unchanged |
| Final source, 10:27:38 | Xcode BuildProject with tests | Passed, no errors; `BuildProject-Log-20261130-102738.txt` |
| UIEvidence-iPad, 10:17:07 | Accessibility XXXL/long content after final heading correction | 1 passed; `ipad-verified-maximum` |

Original Xcode bundles: `/Users/john/Library/Developer/Xcode/DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Logs/Test/Test-NavigationFlight-2026.11.30_<time>-+0200.xcresult`. Console logs: ActionArtifacts `511C696A-1D6C-438C-A11E-ED2C01C39B46/RunSomeTests/test-console-log-2026-11-30T<time>+02-00.txt`. Each export retains original path/hash, device, attachment metadata, full-resolution screenshots and source patch. Source state is export-time, not inferred test-time; later test-only capture changes do not invalidate application inputs.

## Diagnosis and effort

Application findings from direct rendering: offline symbol labels absent (use native annotations); lazy chip heights clipped long actions (measure all titles); largest iPad text overlapped labels/prose and squeezed analysis (native vertical layout and separate boundary columns). These justified focused reruns. Largest text was inspected too late, causing an avoidable additional layout/capture cycle.

Avoidable fixture/tool reruns: omitted initializer arguments/types and one literal-newline edit; incorrect two-versus-three event-ID count; duplicated fixture root; invented scroll identifier; sidebar scrim misdiagnosed across repeated runs before manual inspection; page gestures landing in MapLibre; absolute-origin math after native resize; guessed `XCUIScreen.bounds`. Assertions were preserved. The export helper rejected incomplete ActionArtifacts copies and a guessed attachment name; recovering from original bundles/names required no test rerun. Git metadata/cache access required escalation. Superseded captures and the detailed iteration log remain at `/private/tmp/issue256-iteration-evidence`; original results remain intact.

Approximate elapsed effort: exploration/authority 15m, implementation 35m, fixture/tool repair 30m, verification/direct comparison 40m, delivery 10m (about 130m total, rounded; some activity overlaps). The late action capture also exposed truncated transport labels; an accessibility-only vertical transport correction passed its focused maximum-text rerun. Final system Reduce Motion was restored OFF after verification. Human acceptance has not been inferred from passing automation.

Final evidence export initially included staged screenshot binaries recursively in `source.patch`; diagnosed from staged size, then recovered the same original results with evidence unstaged. No test rerun or application change. Original large exports remain locally archived.

## PR review R1 · initial no-GPS viewport

[Originating review](https://github.com/johnbenz13/NavigationFlight/pull/261#issuecomment-7276439615), reviewed head `9bb3ba1`. **R1/P2 reproduced:** fresh zero-GPS entry remained white after a second capture; first rejoin at 09:30 produced overlapping central labels. Earlier checks tapped Fit before their selected-map assertion, so they did not establish entry correctness. That overclaim is corrected here.

| Finding / requirement | Change / observable acceptance | Evidence / disposition |
| --- | --- | --- |
| R1 · AC3/AC5, C07 `21:155` | Consume the initial camera request only after a rendered, attached viewport has room for fit padding; retry after viewport changes. Uses Cockpit's existing rendered-frame pattern. No delayed guessed timer, new geometry or telemetry. Preserve free-look ownership. | Before-Fit zero entry and first rejoin, compact/analysis and rotation pass; final regression results follow. Human visual acceptance remains pending. |
| Missing regression gate | Inspect actual rendered route-blue pixels, route extent and nonblank chart away from legend/controls; a valid view frame or submitted Fit request is insufficient. Zero/poor entry flows deliberately never invoke Fit/pan. | Original camera failed at 13:21:47 (zero blue samples, chart fraction 0.0019); corrected camera passed 13:22:56. Full zero compact/analysis/rotation passed 13:27:48. |
| Runtime-warning verification note | The retained 10:10:48 console locates “Modifying state during view update” at 3.41s of `testAmendmentDebriefSupportedText`, while waiting for Flights list, before Debrief navigation. This does not identify its call site or establish baseline provenance. | Not claimed fixed or warning-free; final supported-text rerun is recorded below. No speculative unrelated application change. |

Fresh direct comparison: [C07](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=21-155) retrieved/viewed again in Figma session `21a26821-5e51-45db-95ee-dc3e8a264fcf`. R1 changes camera readiness only; the approved native shell/reuse and role treatment remain the contract. [Before entry](r1-before/fresh-zero-before-fit.png), [before rejoin/analysis](r1-before/rejoin-analysis-before-fit.png); [after fresh entry](r1-zero/486F2969-51C9-4D77-ADD2-5DFA6CEF34EA.png), [after analysis](r1-zero/0DF8CF3E-C397-4155-BA2E-8E2449578291.png), [after compact](r1-zero/E7F9BF80-2688-4FA9-8EA3-EB3458BDB6F6.png), [landscape compact](r1-zero/88BB246C-B092-4CF2-9282-F7EC0B500166.png), [landscape analysis](r1-zero/658F51DD-4716-4D12-AA55-5AC6656D7A45.png). All after captures were taken before any Fit/pan and directly inspected: chart/role geometry visible, C/Point 1/D separated, measured telemetry unavailable, no aircraft. Bounded C07 behavior/role match; no full-frame parity or human approval inferred.

Device verification also repeated the reviewer’s exact iPad `5D24EA92` and LLHZ–LLMZ source template: fresh entry, first rejoin at 09:30, analysis/compact and landscape/portrait worked without Fit or pan. Device check process `6291` and session `PR 261 R1 Corrected` produced the directly inspected portrait capture `13_30_22_692`; later tests may relaunch the app, so the delivery report records the final preview. The test-suite exports use the original representative-v7 template; both produce the same shared synthetic A→B→C→D→E recording.

Iteration costs: one attempted test-only accessibility probe was not exposed through MapLibre's accessibility container; removed in favor of rendered-pixel assertions. One new analysis selector used nonexistent identifiers; corrected to the existing label-based query. Those were test/tool failures, separate from the intentionally failing before-Fit regression. Assertions and scope were preserved.

R1 final regression ledger (same application diff unless noted):

| Device / run | Result | Covered inputs / limitation |
| --- | --- | --- |
| UIEvidence-iPad, 13:27:48 | 1 passed | Zero-GPS fresh entry → rejoin/analysis → compact → landscape compact/analysis, no Fit/pan |
| UIEvidence-iPad, 13:29:28 | 5 passed, 1 failed | Poor-GPS before-Fit flow, full track, ordinary controls, Accessibility M and live resize passed. Largest text failed after inheriting resize's 394pt window; retained video ended on Cockpit, outside the expected test flow. Original result retained; no application fix inferred from that failure. |
| Full-width iPad 5D24EA92, 13:37:28 | 1 passed | Same largest-text test and application code; correct agreed viewport. Added resize-test cleanup to restore full width on exit, avoiding cross-test window-state pollution. Cleanup verification follows. |

The 13:29:28 original result summary contains `runtimeWarnings: []`, including the passing SupportedText rerun. The old warning was not reproduced here; its original call site and introduction remain unverified. This narrows the evidence, not a claim that a warning was fixed.

Poor-GPS before-Fit captures (C07, directly inspected): [issue261-poor-landscape-analysis-before-fit](r1-poor/115AD463-372C-4F1D-9F1E-F0A5A390898D.png), [issue261-poor-rejoin-analysis-before-fit](r1-poor/326A1B0F-7DB6-402E-A220-D07F5710F5EC.png), [issue261-poor-fresh-before-fit](r1-poor/9D9F3DB1-B4FF-4D56-9D43-835749F0181E.png).

Full-width 5D24EA92 live resize + cleanup passed at 13:40:09 (1/1): the test verifies its native resize and interactions, then restores the disposable device to full width before app termination. This prevents the inherited-window failure above. [Maximum-text camera capture](r1-maximum/90BB62EF-CC0B-4830-94C8-2D72E790ACD4.png) was directly inspected; complete long C/D names, chart/geometry and bounded controls remain readable under the existing accepted native adaptation (human suitability judgment pending).

| Final additional run | Result | Evidence |
| --- | --- | --- |
| iPhone 16 Pro, 13:41:46 | 3 passed, no skips | Fresh zero/poor entry and first rejoin/compact/analysis without Fit/pan; gapped-track transport/camera/analysis/export entry |
| UIEvidence-iPad, 13:45:18 | 1 passed, no skips | Live resize rerun restores the worker's original full-width state; no application changes or further broad reruns |

Fresh phone C07 behavior/roles were directly inspected: [entry](r1-phone/DF959775-0B64-4DEA-BA01-C838C7B8F546.png), [zero rejoin/analysis](r1-phone/DDDACD83-5220-4CEA-A98D-5C546EF4536F.png), [poor rejoin/analysis](r1-phone-poor/E8BE9EB7-803A-4E3B-A742-502EDAFC4251.png). Known geometry/labels visible before Fit; no aircraft and selected numerical telemetry unavailable. Existing native tab overlay/scroll behavior remains disclosed.

Final verification covers 10 distinct device/test combinations (zero entry on both devices, poor entry on both, full track, gapped track, ordinary controls, intermediate and largest text, live resize). Duplicate resize passes validate cleanup/restore device state, not additional coverage. The earlier 147 domain/recovery checks remain valid and are reused because journal/projection/recording/correlation code did not change. Actual Reduce Motion's earlier assertion remains retained; no new actual-system motion run is claimed for this camera readiness change. Explicit Xcode BuildProject and final link/whitespace checks are recorded in the PR report.

R1 effort approximately 40–45m: recovery/diagnosis 5m, camera/test implementation 8m, fixture/tool repair 7m, verification/direct comparison 20m, delivery 5m (rounded/overlapping). Avoidable reruns: inaccessible accessibility probe, invented analysis identifiers, and native window-size pollution. The intentional red regression was necessary; successful checks were reused after those causes were isolated.
