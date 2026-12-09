# Issue 148 — original map restoration

## Validation scope record

- Task/revision: issue #148 only; base `6c3ef54fad8f0921c11e1444e9c86545b7dc5e8b`; record in this file.
- Authority: owner implementation/delivery request, 2026-12-09; issue #148 and published PCMC product/design/technical baseline at `2160d397ea14dc4f61556fed7b04173fe1c3c4db`.
- Current owner decisions: AGENTS.md, 2026-11-26 cockpit/screen-reader scope and 2026-11-30 default text size. No exceptions.
- Required: focused state/coordinator/camera-session and renderer tests, Xcode build, affected Routine UI methods; iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait, default text size, real chart, automatic/manual contexts, four exits, lifecycle cleanup, annotations/padding/ownership, stale callbacks, relevant Reduce Motion and cockpit legibility/touch/contrast.
- Excluded: Larger Text, new screen-reader audits, iPhone landscape; framing policy, hold timing and marker redesign belong to separate tickets.
- Historical mixed accessibility requirements retain default-size usability and existing labels/scaling; superseded portions above are deferred, never counted as passes.
- Skills: navigation-flight-implement, Figma design-to-code/SwiftUI, SwiftUI Pro, device-interaction; Swift Testing/concurrency guidance when implementing those seams.
- Tests: inspect exact methods/helpers before execution; record final selection and artifacts below.
- Unresolved owner decisions: none. Human product/visual acceptance remains pending.
- Readiness: #310 closed by PR #315, merged into main at base above; ancestor check and synchronized main `0 0` passed; clean branch `feature/position-check-map-restoration` created.
- Later scope changes: none.

## Acceptance and visual trace

| Criterion/state | Observable result | Authority | Reproduction/verification |
| --- | --- | --- | --- |
| Original A, automatic/manual | Capture live renderer once, including padding/ownership/callout | PCMC-01; Figma 76:19 | Shared real-chart fixture; settled automatic camera, then manual pan/select |
| Four exits/restored A | In-place exact A; no GPS layers; navigation unchanged | PCMC-01/02; Figma 76:85 | Tap, expiry, injected signal and permission loss; camera and annotation observations |
| Failure controls | No countdown/redisclosure | PCMC-08; Figma 77:115/77:124, 78:134 | Loss during active disclosure; return source without new hold |
| Acquisition/cancel/reject | Discard tentative capture, preserve intervening camera | PCMC-11 | Deterministic session/state tests and acquisition fixture |
| Lifecycle/reattachment/restart | Original retained, matching ack only after application | Restoration portion PCMC-06/11 | State/coordinator/renderer tests and background/tab/completion regressions |

Exact Figma nodes above retrieved with design context and screenshots on 2026-12-09. Camera diagrams are behavioral schematics: their 400×260 map boxes and route drawings do not prescribe cockpit geometry or replace numeric camera evidence. Existing cockpit dimensions remain authoritative. Loss excerpts specify 174-point control, 14/11-point title/detail, 14/12-point horizontal/vertical insets, 2-point spacing, 14-point radius and 1.5-point red border; only restoration behavior is owned by this ticket. No asset/layout replacement is authorized here.

## Verification ledger

Implementation uses `PositionCheckMapCameraSession` in the owning Cockpit view, with a weak renderer attachment. It captures the live center/zoom/bearing/pitch/altitude, content inset and camera padding synchronously before awaiting recording. Callout selection, focus and ownership remain Cockpit values; native rendered callout offsets are captured alongside the camera, including any offsets not yet published to SwiftUI. Restoration clears GPS shapes, applies A in place, consumes the old focus request, and acknowledges the matching command only after application. Transaction/context revisions reject stale publications and recording acknowledgements. Acquisition cancellation/rejection discards tentative capture without moving the camera.

No framing-policy, hold-threshold, marker-asset, surrounding-layout, navigation-domain or storage change is included. Original hold timing/copy and marker remain for #312/#313; minimum-zoom framing remains #311.

### Inputs and retained failures

- Base before/active/ended screenshots: `DeviceInteractionSynthesize/issue148-23_59_04_644`, `issue148-23_59_14_951`, `issue148-23_59_23_307` under Xcode ActionArtifacts session `DDAAF564-F318-475A-BE82-30AA1520CD48`. Direct inspection reproduced automatic A changing its route framing after tap exit. Retained [before](baseline/issue148-23_59_04_644-screenshot.png), [active](baseline/issue148-23_59_14_951-screenshot.png), [ended](baseline/issue148-23_59_23_307-screenshot.png).
- Standard Xcode test build fails in unchanged `FlightRecordingEngineTests.swift:742`: **'nonisolated' modifier cannot be applied to this declaration** (the source declares an actor without that modifier). Reproduced independently on clean base `6c3ef54` in `/private/tmp/NavigationFlight-148-baseline`; log `/private/tmp/NavigationFlight-148-baseline-build.log`. No unrelated source fix is included.
- Focused test builds use temporary command-line `EXCLUDED_SOURCE_FILE_NAMES=FlightRecordingEngineTests.swift FlightRecordingCoordinatorTests.swift`; the second file depends on the broken actor. The app's normal Xcode build has no exclusion. These recording suites are unverified, not passing or removed from Routine.
- First focused unit run: 25 tests passed; final added lifecycle guard: 26 tests passed in four suites. Originals `/private/tmp/NavigationFlight-148-real-chart-v2.xcresult` and `/private/tmp/NavigationFlight-148-callout.xcresult` retain those results.
- Test/tool repairs: first UI telemetry used a pipe inside annotation values, conflicting with the existing six-number parser; fixed the delimiter. Selected-callout setup initially left the ETA editor open; Cancel intentionally dismisses the callout, so the final setup commits a selected target before capture. Failed original bundles retain each diagnosis; assertions were not weakened.
- Passing preliminary real-chart portrait run: eight automatic/manual × four-exit scenarios, `/private/tmp/NavigationFlight-148-real-chart-v3.xcresult`. Passing selected-callout run: four exits, `/private/tmp/NavigationFlight-148-callout-v3.xcresult`. These informed direct visual inspection; final candidate results below supersede them.
- A manual device check was interrupted by the parent's test launch. Its unsettled-pan observation is inconclusive and is not accepted as evidence. Final automation waits for settled SDK camera values.

### Final candidate

Final source/test/config input hashes: [renderer-offset-source.json](renderer-offset-source.json); exact source diff: [renderer-offset-source.patch](renderer-offset-source.patch.gz). Source is frozen during final verification. Default text size, full-screen iPad layouts; Routine only, no screen-reader audit/nondefault-size run. Exact UI selections are the three new restoration methods and the seven existing hold/end, signal loss, permission revocation, background/tab, completion, disclosure/acquisition expiry, and acquisition-cancel methods documented in the test helper inventory.

The selected-callout assertion exposed annotation views being constructed against temporary camera B, yielding large native offsets. An initial cached-binding fix passed iPad but missed an unpublished phone offset. The final correction captures actual UIKit offsets and applies A before rebuilding annotations. All four selected-callout exits now pass on both devices at the original one-point tolerance. Earlier failures remain in [test-results.json](test-results.json), superseded by the `renderer-offset` results.

| Check | Result | Retained evidence |
| --- | --- | --- |
| Normal app build, Xcode BuildProject | PASS | `DDAAF564-F318-475A-BE82-30AA1520CD48/BuildProject/BuildProject-Log-20261210-003819.txt` under Xcode ActionArtifacts |
| Focused tests, four suites | 27 PASS | `/private/tmp/NavigationFlight-148-renderer-offset-ipad.xcresult` (30 total: 27 unit + 3 UI) |
| Selected-callout, completed hold/end, background/tab UI | 3 PASS on each device | `renderer-offset-ipad` and `renderer-offset-iphone` original result bundles |
| Automatic/manual × tap/expiry/signal/permission | 3 UI methods PASS: 24 scenarios | `final-matrix-ipad-v2.xcresult` (2 PASS) + `final-matrix-iphone-v2.xcresult` (1 PASS), under `/private/tmp/NavigationFlight-148-` |
| Existing terminal/acquisition regressions | 7 PASS on each device | Earlier `final-ipad`/`final-iphone` bundles; unrelated to subsequent callout construction fix. Hold/end and background/tab repeated on final source |
| Inventory policy tests | 14 PASS; 352 classified | `python3 scripts/test-ui-test-scope.py`; scope checker and exact launch-scheme fixture checks PASS |
| Style reload during disclosure | Visually PASS, iPad portrait | [Original](smoke/Issue148Final-00_42_51_681-screenshot.png), [reloaded active](smoke/Issue148Final-00_43_07_615-screenshot.png), [restored](smoke/Issue148Final-00_43_13_780-screenshot.png) |
| System Reduce Motion enabled | Visually PASS, iPad portrait | [Setting ON](smoke/Issue148Final-00_44_08_240-screenshot.png), [original](smoke/Issue148Final-00_44_16_637-screenshot.png), [active](smoke/Issue148Final-00_44_27_727-screenshot.png), [restored](smoke/Issue148Final-00_44_35_596-screenshot.png); [original OFF restored](smoke/Issue148Final-00_44_49_366-screenshot.png) |

Original result bundles and logs are retained under `/private/tmp/NavigationFlight-148-*.xcresult`/`.log`. [Screenshot index](SCREENSHOTS.md) links full-screen exported images and exact Figma authority. [Observations](observations/index.json) retain camera/annotation/overlay assertions and identify their run; historical failures are not passes. Camera equality uses 0.000001 per field; native callout frame tolerance is one point. Same renderer ID verifies in-place restoration. Heading and ETA remain unchanged; timers continue normally.

The final matrix launch initially hit sandbox access errors before tests ran (simulator and SwiftPM caches). It was repeated with the required simulator/cache access; these are tool failures, not test passes. The first export also needed test-report cache access; it was recovered from the same bundle without rerunning tests. Native recording-test build failures above remain unverified. No acceptance gate has been silently removed.

## Acceptance audit

| Issue criterion | Objective evidence | Human acceptance |
| --- | --- | --- |
| Capture actual settled camera once; retain original through restart/attachment | Session tests `restoresOriginalAcrossAttachments`, `delayedRestoration`, `staleCommandCannotRestoreNewSession`, `independentScenes`; real SDK camera/altitude/insets and unchanged renderer ID; tap scenarios pan and restart before ending | Pending visual/product approval |
| Four exits restore annotations, remove GPS and preserve navigation | Real-chart eight-scenario matrix on three baselines; selected native callout four exits on both devices; exact camera, padding, annotation identity, ownership, empty GPS source arrays, unchanged heading/ETA assertions | Pending |
| Loss clears countdown/no redisclosure; lifecycle exits | State/coordinator tests, seven existing regression methods on both devices; repeated final hold/background tests; signal/permission screenshots | Pending |
| Cancellation/rejection discards tentative capture without undo | `tentativeCaptureIsDiscarded`, `deferredCapture`, delayed-recording context guards; acquisition-cancel/expiry UI regressions | Objective checks pass; product acceptance remains owner’s decision |
| Real-chart before/after automatic/manual on all baselines | Screenshot index, original .xcresult/provenance, default-size iPad portrait/landscape + iPhone portrait | Pending |

All original issue checkboxes remain unchanged because the criteria include human visual/product judgment. Implementation is ready for human acceptance; no merge or closure is requested.

## Try the result

1. Select shared scheme **NavigationFlight — Position Check Offscreen**, an iPad Pro 11-inch or iPhone Pro simulator, and default system text size. Run. It supplies a disposable real-chart active flight and aligned repeating GPS; normal app data is isolated.
2. Note the route endpoints and framing. Hold **Position Check** for the current one-second threshold. Optionally pan/zoom or repeat the hold during disclosure. Tap the active control to end, or let its ten-second countdown expire. The original pre-check map returns, with no GPS overlay.
3. Pan before the first hold to try manual ownership. Tap **Next ETA**, commit its current value to leave the destination card selected, then repeat a check to verify the card returns at its original position.
4. The other shared schemes, **NavigationFlight — Position Check On Track** and **NavigationFlight — Position Check Off Track Visible**, provide alternate GPS contexts. Active signal/permission loss is covered by UI tests injecting the exit into the real-chart fixture; the three normal shared schemes do not simulate mid-check loss.

[Final owner preview](smoke/owner-preview-screenshot.png): exact candidate installed and left running with only the shared Offscreen scheme inputs, no test camera seed or style-reload control. The active Xcode scheme is the shared Offscreen scheme. The iPad candidate was exercised directly, but host Device Hub could not open (`kLSNoExecutableErr`, missing executable). This limits the live host-screen handoff; the shared schemes and exported screenshots remain the repeatable owner path. Reduce Motion was restored to its original OFF setting. No larger-text or screen-reader audit was run, per recorded scope.

Approximate active effort: exploration/design/contract 15%, implementation 25%, test/tool repair 20%, verification/direct comparison 30%, evidence/delivery 10%. Avoidable work included the telemetry delimiter and selected-editor setup repairs, an interrupted manual session, and the incomplete cached-offset correction; retained failures explain each. Test/build waiting and owner wait are excluded from active implementation effort.

Final checkpoint: source hashes verified unchanged, all local Markdown links/paths verified, and `git diff --check` passed.
