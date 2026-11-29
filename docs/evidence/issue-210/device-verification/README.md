# Issue 210 independent device verification

Verified 2026-11-29 on UIEvidence-iPad, UUID `0F915431-D1D4-4A72-A07C-19BF5914ABD6`, iPad Pro 11-inch (M5), iOS 27.2. Actual portrait screen: **834 × 1210 points / 1668 × 2420 pixels**. This is a secondary device; the primary 834 × 1194 reference is validated separately.

## Actual system Reduce Motion

Opened Settings → Accessibility → Motion and tapped the nested Reduce Motion switch. `reduce-motion-on-hierarchy.txt` records `REDUCE_MOTION`, value **1**; `reduce-motion-on.png` shows the actual Settings screen. Prefer Cross-Fade Transitions remained off (value 0). No app-only environment override was used.

Then ran the existing boundary Undo Automatic test with parallel testing disabled on that same dedicated simulator. **1 test passed, 0 failures**, 59.529 seconds. The test covers departure and rejoin notices, actual Undo taps, restored report controls and camera, cold recovery and the next allowed report. Both automatic checklists were closed through normal UI before tapping Undo. The four exported full-screen screenshots were inspected: both notices and their Undo controls are visible, and the departure/rejoin restored states are visible.

Original result: `/private/tmp/issue-210-device-motion-rerun.xcresult`. Retained console log: `/private/tmp/issue-210-device-motion-rerun.log`. Command:

```sh
xcodebuild -project NavigationFlight.xcodeproj -scheme NavigationFlight -destination 'platform=iOS Simulator,id=0F915431-D1D4-4A72-A07C-19BF5914ABD6' -derivedDataPath /private/tmp/issue-210-device-dd -resultBundlePath /private/tmp/issue-210-device-motion-rerun.xcresult -parallel-testing-enabled NO '-only-testing:NavigationFlightUITests/NavigationFlightUITests/testBoundaryUndoAutomatic' test
```

`reduce-motion-test/provenance.json` maps the exact exported departure/rejoin notice/restored attachment names to files and device metadata, records source HEAD `9113d1646bbc1d19de4c238170e65af07daba5e9` and working-tree changes. `source.patch` records the tracked source state at export. Export used the original result, not ActionArtifacts. Source was the shared working tree with the issue 210 changes; this subagent made no Swift changes.

Limitation: this verifies usable interactions with system Reduce Motion enabled. It does not measure animation duration or claim Figma visual acceptance. The existing Position Check permission-warning text visibly extends slightly below its outlined control in the retained images; it is separate from the changed Undo control.

## Live window resize: unverified due to interaction tooling

Launched the same disposable synthetic operational fixture through `simctl launch` using the existing UI-test environment switches; `live-fixture.json` preserves the synthetic plan derived from `operationalAmendmentPlanData()` (first five named A–E points, four legs, ancillary annotations cleared). This was independent of the successful test run and was intended only to bootstrap live resize checks.

`resize-before-hierarchy.txt` exposes the native `resize-grabber`, label “Resize NavigationFlight”, Bottom Right, hitPoint **824,1200**, owned by `com.apple.springboard`. The device-interaction skill requires activating the owning application before interacting with annotated elements. Passing that required owner to the tool brought Home to the foreground; the subsequent drag from **824,1200** toward **630,950** did not resize the application. The same bounded attempt was repeated once and again brought Home. `resize-owner-activation-home-hierarchy.txt` and its screenshot preserve the result. An app-top-edge swipe did not expose an alternate window menu.

No changed app window dimensions or resized Undo interactions were observed; **live resizing remains unverified**. This is a tooling limitation, not a reported app failure. A direct on-device owner check or an interaction route capable of dragging the native resize handle without activating Home is still required.

## Tooling/setup failures

The first unprivileged simctl request could not connect to CoreSimulator due to the sandbox; retrying with elevated filesystem access succeeded. The initial device session became unavailable once and was reopened. An initial test run overlapped Settings navigation and failed the checklist helper assertion (`NavigationFlightUITests.swift:6678`); its result `/private/tmp/issue-210-device-motion.xcresult` is retained and is not counted as a verification pass. The clean rerun above started only after Reduce Motion was enabled, with no concurrent manual interactions.

`git diff --check` passed after evidence capture. The independent device session was closed. No source edits or commits were made by this subagent.
