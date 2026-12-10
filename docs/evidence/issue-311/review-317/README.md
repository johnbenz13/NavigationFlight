# PR #317 — Finding 1 SDK footprint proof

Disposition: **fixed and verified**. Origin: [review comment 7576422462](https://github.com/johnbenz13/NavigationFlight/pull/317#issuecomment-7576422462), reviewed head 228bc7e75da4183bb63d22b955514198e593bf3f. Scope/preflight in [parent ledger](../README.md#address-review--finding-1-2026-12-10).

No production geometry or UI changed. Preserve the separately modified Off Track Visible shared scheme. Default-size iPad SDK fixture only; no new text-size/screen-reader or production-layout acceptance claims. Human visual/product acceptance remains pending.

## Cause and red-to-green signal

The first unchanged CLI run happened to pass all pitches. The original Xcode RunSomeTests call selected only the 45° argument, so it was not treated as an all-pitch proof. The authoritative repeated command selects the entire suite via xcodebuild.

Requiring the icon to be present reproduced the review failure deterministically at all three pitches (12 envelope issues), including the reported approximately 5-point disagreement at 0°. Three independent fixture/oracle defects were established:

1. The test supplied horizontal accuracy 500m, outside the 100m usable threshold. PositionCheckProjection therefore produced a neutral marker, while the renderer drew a directional square. The adapter had no neutral image and reported markerSize.zero; the old proof compared only the halo. The corrected 50m sample requires an eligible directional marker and exact 40×40 icon size before continuing.
2. The test waited only for the halo query. It could pass before the icon entered the query results. The corrected proof waits for SDK idle, including symbol fades, and requires both blue icon and red halo pixels in the capture.
3. Feature queries measure collision boxes rather than visible ink. The pinned [CollisionIndex::queryRenderedSymbols](https://github.com/maplibre/maplibre-native/blob/ios-v6.31.0/src/mln/text/collision_index.cpp#L382) queries grid bounding boxes; [symbol layout](https://github.com/maplibre/maplibre-native/blob/ios-v6.31.0/src/mln/layout/symbol_layout.cpp#L793) applies icon padding. A zero-padding diagnostic changed the measured envelope without changing the rendered icon; pitched collision envelopes still differed. Zero padding was diagnostic only and is not in the final fixture.

The corrected oracle captures the actual native MLNMapView after idle using drawHierarchy, against a white background with isolated blue icon/red halo. It reads native pixels around the independently projected SDK anchor, excluding native chrome. It requires successful capture and both components, then compares all four edges using the original **less-than-one-screen-point** tolerance. Original no-live-camera-mutation/fixed-center/bearing/pitch/insets and projected minimality assertions remain. Added independent pixel checks require the **full 12-point margin** outside viewport edges and the guidance exclusion, then apply 0.01 tighter zoom and require the native pixels to fail that margin. No tolerance was widened.

## Final measurements and captures

All values are screen points. Native full map captures are 1668×1580 pixels (834×790 points at 2×), not production cockpit screenshots. These synthetic square/halo fixtures are not aircraft artwork or Figma fidelity evidence. Implementing agent directly inspected all six selected originals.

| Pitch | Predicted rectangle (x,y,w,h) | Native pixels (x,y,w,h) | Maximum edge difference | Fitting original | 0.01 tighter original |
| --- | --- | --- | --- | --- | --- |
| 0° | 765.4313,378.8980,56.5685,56.5685 | 765.5,379,56,56 | 0.500pt | [Native](fitting-pitch-0.0.png) | [Tighter](tighter-pitch-0.0.png) |
| 24° | 765.0610,381.1298,56.9388,52.5912 | 765.5,381.5,56,52 | 0.500pt | [Native](fitting-pitch-24.0.png) | [Tighter](tighter-pitch-24.0.png) |
| 45° | 764.6017,381.1471,57.3982,52.0085 | 765,381.5,56.5,51.5 | 0.500pt | [Native](fitting-pitch-45.0.png) | [Tighter](tighter-pitch-45.0.png) |

Every fitting image retains at least 12pt edge margin; every tighter image violates it. [Exact metrics for all three repetitions](native-metrics.txt), [original attachment manifest](manifest.json), [selected capture/source provenance](provenance.json), [test input hashes](test-inputs.json).

## Validation

- Normal Xcode BuildProject passes, no exclusions. Log: `/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/5AAEBDA2-192A-4C3B-8A67-FA8EFB90D3DB/BuildProject/BuildProject-Log-20261210-081959.txt`.
- Final **57 passed executions, zero failures/skips**, across 3 iterations: projection SDK, viewport policy, camera session and map disclosure tests. All 9 SDK pitch executions pass; asymmetric content/camera insets retained. [Summary](final-summary.json).
- Original final result: `/private/tmp/NavigationFlight-317-verified.xcresult`; console `/private/tmp/NavigationFlight-317-verified.log`. No test/source/project exclusions used for this remediation. This is not a claim that the recording suites were selected or passed.
- Command: `xcodebuild test -project NavigationFlight.xcodeproj -scheme 'NavigationFlight — Position Check Offscreen' -testPlan Routine -destination 'platform=iOS Simulator,name=AP01-iPad-11-Reference' -only-testing:NavigationFlightTests/PositionCheckCandidateProjectionTests -only-testing:NavigationFlightTests/PositionCheckViewportPolicyTests -only-testing:NavigationFlightTests/PositionCheckMapCameraSessionTests -only-testing:NavigationFlightTests/AviationMapPositionDisclosureTests -test-iterations 3 -parallel-testing-enabled NO -resultBundlePath /private/tmp/NavigationFlight-317-verified.xcresult`.
- Diagnostic original results retained: `/private/tmp/NavigationFlight-317-repro.xcresult` (unchanged pass before icon readiness), `…317-symbol-ready.xcresult` (reproduced 12 issues), `…317-valid-marker.xcresult` (eligible marker, query mismatch remains), `…317-query-padding.xcresult` (oracle padding probe), `…317-native-pixels.xcresult` (initial pixel proof), `…317-review-final.xcresult` and `…317-sdk-repeat.xcresult` (intermediate passing proofs before final buffer-lifetime cleanup). Their corresponding logs are retained. These are not substituted for the exact final result above.
- Test changes and documentation only. Existing live cockpit/Figma evidence remains supporting evidence for unchanged production behavior; it was not rerun or reapproved here.

To reproduce: select Offscreen scheme, AP01-iPad-11-Reference, Routine, run the entire PositionCheckCandidateProjectionTests suite, inspect the three pitch cases and native image attachments. Use the command above to repeat all cases. Finding 1's test-proof defect is addressed; independent re-review of the changed fixture/oracle is requested. No approval, merge, review-thread resolution or issue closure is performed.
