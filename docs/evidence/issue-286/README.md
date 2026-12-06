# Issue #286 — shared actions in Flight Plan review

## Validation scope record

Task: #286; branch `feature/shared-actions-flight-plan-review`, base `67f1842`.
Authority: issue #286, approved shared visual foundations spec and technical design,
AGENTS.md, and owner implementation/delivery request on 2026-12-06.
No native blockers or competing implementation PR. Git readiness passed after
fetch: clean tree, main synchronized (`0 0`), branch created from updated main.
The first sandboxed fetch failed writing FETCH_HEAD; elevated fetch succeeded.

Required: Routine focused UI behavior tests and Xcode build; iPad Pro 11-inch
portrait/landscape and iPhone 16 Pro portrait, default text size; legibility,
contrast, non-color meaning, 44-point touch regions and reachable scrolling.
Reduce Motion applies if new motion is introduced. Preserve scaling and metadata.
Excluded by AGENTS.md decisions (2026-11-26/30): Larger Text and new screen-reader
audits; iPhone landscape excluded by current validation baseline. No exceptions.
Heading/amendment editors, summary/empty-state consumers (#287/#288), IMP-05,
map gestures and persistence excluded by the issue and governing design.
Planning-only authorization in historical documents is superseded by the owner's
current implementation, commit, push and PR request. Human visual acceptance,
merge and closure remain separate.

Skills: navigation-flight-implement; Figma design-to-code and SwiftUI translation.
Exact tests and reviewed default-size helper paths are recorded below; Routine inventory and guarded launches are retained.
Unresolved owner decisions: none identified at preflight.

## Acceptance matrix

| Criterion | Observable result / fixture | Verification | Status |
| --- | --- | --- | --- |
| Shared components plus review | Native roles/styles, fill/intrinsic, local preview variants | Source, build, rendered gallery | Passed; native pressed feedback preserved |
| Load / Continue / Update / Restart | Existing deterministic library fixtures retain workflow outcomes | Four issue-named UI regressions | Passed on iPad and iPhone |
| Protected cancellation / confirmation / removal | Cancellation preserves inspection and next action; removal remains library-only | Existing protected/recovery tests plus focused coverage | Protected/cancel/removal separation passed; pre-existing error-alert failure retained below |
| Disabled / long mixed text / scrolling / touch | No disabled activation, readable helper and reachable destructive groups | Deterministic fixture; baseline captures and assertions | Objective checks passed on all three baseline variants; visual judgment pending |
| Identifiers and native semantics | Same identifiers, enabled propagation and native feedback | Source and UI regressions | Passed |
| Inventory | Mapping, remaining consumers and IMP-04/05 exclusions | Documentation review | Passed |
| Visual baseline | Exact-node comparison for every affected state on baseline devices | Figma + simulator evidence; separate owner approval | Scoped objective comparisons recorded; human approval unchecked |

## Design trace and verification ledger

Pre-edit Figma session: `1eca1f82-0c0d-4368-a8cb-d89c6a3e660d`.
Retrieved and inspected loaded iPad portrait `BjpTMuX6RmEE7Ifs59Al7M / 160:313`.
Action region uses fill primary native Large capsule; 12-point action/helper
gaps; footnote helper, distinct Flight Actions heading and native destructive
borderless control. Surrounding map, cards and library removal are preserved.
Remaining exact nodes: loaded 160:421/160:504; update 160:581/160:691;
saved 160:770; disabled 160:841; scrolled 163:34/163:105/163:177;
action gallery FDSRcz1yl7bkSoziKvGzQ1 77:47, component 77:46, footer 79:98.
Runtime comparisons remain unverified until captured and inspected.

Pre-edit comparison: personally inspected baseline-ipad-portrait.png against
160:313 before source changes. UIEvidence-iPad is full-screen 834×1210 points.
Existing primary 794×48 rounded rectangle; Restart 115×20.5 left aligned;
Flight Actions bold. These are ticket-owned differences. Map/chart/navigation,
metadata cards and native library removal differ from the illustrative study but
are explicitly preserved by the issue. No static map SVGs are imported.
All issue-listed integration nodes and gallery 77:47 were retrieved with design
context and screenshots and inspected. Native library ButtonContentArea is a
platform design mapping, not an existing application Swift type.

Iteration checks:
- Native button diagnostics: zero issues. Xcode app build passed (15:00:18), log
  `ActionArtifacts/363B36B8-4DCF-4C11-997A-CC971D17497F/BuildProject/BuildProject-Log-20261206-150018.txt`.
- Build-for-testing failed in unchanged `FlightRecordingEngineTests.swift:742`
  (`nonisolated` cannot apply to actor). File SHA-256 is identical to base
  67f1842: b596f767b2a2bf9ce26012677f041b28815291a8ea3cf1dd236264b78c007be4.
  Explicit xcodebuild Routine selection reproduced the same compile failure,
  original `/private/tmp/issue286-early-ipad.xcresult`, log with same stem.
  No unrelated test code changed; baseline runtime reproduction not claimed.
- New methods were rejected twice by Xcode's cached Routine plan. Discovery
  reports disabled while on-disk Routine includes both, even after switching
  plans. No test executed in those calls. CLI reads the current plan.
- First scope-inventory check failed due incomplete new helper metadata; corrected
  after reviewing graph/body/launch paths. Consistency and all 14 guard fixtures
  passed. This was a tooling record error, not application failure.
- To run focused UI checks without the unrelated domain-test compilation blocker,
  `/private/tmp/issue286-ui-workspace` mirrors the project, symlinks unchanged
  current source/fixtures/resources, and copies Routine with only the UI target.
  The exact selected UI tests, default-size launch policy and inventory remain
  unchanged. This does not establish domain-suite success. No production project
  or test-target setting is altered by the workaround.


## Final verification ledger

Tested implementation files and their SHA-256 values are retained in
[implementation-source-sha256.json](implementation-source-sha256.json). Only
handoff/evidence documentation changed after these runs. No domain commands,
persistence, map behavior or production request state was changed.

| Check | Inputs / retained artifact | Result |
| --- | --- | --- |
| App build | Xcode BuildProject, original workspace; log above | Passed. |
| Diagnostics | Review, feature view and shared action/preview files | Zero issues. |
| Routine selection | check-ui-test-scope.py and 14 guard fixtures | Passed: 318 classified tests; no deferred execution. |
| iPad stable selection | `/private/tmp/issue286-final-ipad.xcresult`, same-stem log; iPad Pro 11-inch M5 / iOS 27.2 / full screen / default size | 9 passed, 1 failed (existing removal-error alert). Portrait and landscape state scenarios passed. |
| iPhone stable selection | `/private/tmp/issue286-final-phone.xcresult`, same-stem log; AP01-iPhone-16-Pro / iOS 27.2 / default size / portrait | 5 passed, 0 failed. |
| Baseline removal diagnosis | Immutable git archive 67f1842; `/private/tmp/issue286-baseline-removal.xcresult` | Initial isolated run passed. |
| Baseline removal repetitions | Same immutable main; `/private/tmp/issue286-baseline-removal-repeat.xcresult`, same-stem log | Same assertion failed in all 3 iterations. Summary counts one repeated test, not three distinct tests. |
| Baseline all-test compilation | Immutable main; `/private/tmp/issue286-baseline-all-test-build.log` | Same `FlightRecordingEngineTests.swift:742` nonisolated actor compiler error. No full domain-suite success claimed. |
| Preview / long mixed labels | [iPhone component preview](actions-preview-phone.png), native default size | Primary/secondary/plain, destructive/cancel, fill/intrinsic, enabled/disabled; mixed Hebrew/English label wraps to two lines without clipping. Supplementary mini-iPad gallery also rendered. |
| Live device verification | Phone workspace-backed install/run and real Restart tap | Passed: ready Leg 1 of 19, timer 00:00, Start enabled. Both helpers wrap cleanly, all groups reachable. |
| Visual comparison | [Exact-node index](COMPARISONS.md), original-result exports and geometry manifests | Inspected. Scoped action rules verified; no whole-screen pixel-match claim. Human acceptance pending. |
| Final hygiene | Local links / referenced paths; git diff --check | Passed at delivery. |

Stable iPad exact methods (`NavigationFlightUITests/` prefix):
`testListInspectionLoadCreatesReadyFlightInCockpit`,
`testReturnToCockpitAndBackRetainsInspection`,
`testRestartKeepsLoadedSnapshotAndLoadUpdatedPlanAdoptsSavedRevision`,
`testProtectedRestartRequiresConfirmationAndCancellationPreservesInspection`,
`testProtectedLoadCancellationAndConfirmationPreserveThenReplaceFlight`,
`testFailedLoadPreservesOriginalFlightAndInspection`,
`testLoadedPlanRemovalPreservesCockpitInspectionAndRestart`,
`testRemovalFailurePreservesRecordAndInspection`,
`testSharedReviewActionsPortraitStatesAndTouchAreas`, and
`testSharedReviewActionsInLandscape`.
Phone ran the four issue-named regressions plus the portrait shared-state method.
All bodies, transitive helpers, launch/relaunch arguments and orientation branches
were inspected. New landscape method skips phone before rotation or launch.

Each CLI run uses `-scheme NavigationFlight -testPlan Routine`, exact
`-only-testing:NavigationFlightUITests/NavigationFlightUITests/<method>` selections,
`-parallel-testing-enabled NO`, its retained `-resultBundlePath` above, and
`-clonedSourcePackagesDirPath` pointing to the original workspace SourcePackages.
Current UI runs use the documented `/private/tmp/issue286-ui-workspace` mirror;
baseline diagnosis uses `/private/tmp/issue286-baseline` from git archive 67f1842.
No deferred methods or larger-text launch overrides were executed.
[Compact original summaries](test-summaries.json) retain device/configuration details.

### Remaining limitations and acceptance

- Removal error presentation is intermittent on updated main and this branch:
  the saved record remains, but the expected native error alert can disappear.
  Source investigation identifies a single alert used for confirmation and failure,
  whose dismissal binding can clear the new failure during native dismissal.
  This is a diagnosis hypothesis, not a fixed or newly accepted behavior. The
  unchanged assertion and original failures are retained; it is not counted as pass.
- Full test-target compilation fails on the same unchanged actor declaration in
  main. The temporary UI-target plan is an explicit verification workaround.
- Existing library removal appearance/touch bounds remain outside this migration.
  Cards, map, tab/sidebar and initial scroll position remain existing behavior.
- Human rendered visual acceptance remains **unchecked**. No merge, closure,
  implementation acceptance or baseline-failure deferral is inferred. This is a
  reviewable implementation PR with documented limitations, not a completed issue.

### Owner preview

UIEvidence-iPad (`0F915431-D1D4-4A72-A07C-19BF5914ABD6`) is running the verified
Debug simulator candidate from the original workspace, bundle
`com.bensaidj.NavigationFlight`, with a fresh disposable llhz-llmz loaded/library
fixture and default text. Device Hub opened from
`/Applications/Xcode.app/Contents/Applications/DeviceHub.app`.
The review is scrolled to show Continue, Restart, removal and helpers together.
Select UIEvidence-iPad in Device Hub and View Screen if its canvas is not visible.
The interaction session ended without terminating the app. No further testing
will reinstall or rotate the owner preview.

### Approximate effort and reruns

Active effort estimate (rounded; excludes owner wait): exploration/design contract
20–30 min; implementation and focused test additions 15–20 min; test/tool diagnosis
20–30 min; rendered verification/evidence 15–20 min; delivery 10–15 min.
Build/test machine waiting is additional; original result timing is retained.
Avoidable work: incomplete helper inventory caused one failed consistency pass;
two Xcode test invocations hit cached selection before switching to CLI; the
initial scaled image viewer obscured the update screenshot bottom, causing extra
portrait evidence work before original-size inspection resolved it. Baseline
reproductions were deliberate failure diagnosis; original screenshot exports were
reused without rerunning tests. No full suite was repeatedly executed.
