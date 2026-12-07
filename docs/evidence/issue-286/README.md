# Issue #286 — shared actions in Flight Plan review

## PR #290 remediation scope — 2026-12-07

Authority: John's request to address the [review and Apple HIG addendum](https://github.com/johnbenz13/NavigationFlight/pull/290#issuecomment-7460679684),
his supplied Back-alignment references, and his decision to retain scrolling
actions while deferring reachability redesign to [#292](https://github.com/johnbenz13/NavigationFlight/issues/292).
Starting revision: `158878cb611ac6e50e4f55dad03a59eea90f99f9`; existing PR branch,
clean and synchronized with its remote. Standing address-review authorization
includes scoped fixes, verification, commit, push and mapped PR response.

Required: R1 heading contrast correction; R2 native navigation diagnosis and
paired contract reconciliation; explicit screen-level safe-area, touch,
hierarchy/contrast and material standards. Verify changed UI at default system
text size on iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait.
Reuse passing workflow evidence unless affected; rerun changed rendered states,
relevant focused UI assertions, compiler diagnostics and app build. No new motion
is planned. Use existing bootstrap, capture and evidence export helpers.
Exclude Larger Text, new screen-reader audits, iPhone landscape, pinned actions
(#292), Heading/amendment and #287/#288 consumers. Preserve navigation semantics,
map gestures, action eligibility, confirmations and persistence.

Skills: address-review, SwiftUI Pro, Figma translation/editing as required, and
device-interaction (delegated runtime checks). Unresolved: R2 cause is not yet
established; any revised visual contract needs the repository's paired-artifact
review gate before dependent implementation. R1 restores existing contrast
requirements and proceeds independently. Status/evidence will be recorded in
the existing acceptance matrix and ledger below.

## Figma completion scope — 2026-12-07

John approved the proposed native-navigation/Apple UI contract and requested
“complete the figma design”. This authorizes completing the design direction
across iPad portrait/landscape and iPhone portrait at default text size, preserving
scrolling primary actions and #292 deferral. Required: editable native controls,
initial/scrolled saved/loaded/update/disabled review states, navigation lifecycle
trace, contrast/touch/safe-area rules, rendered inspection and paired spec links.
Preserve prior approved frames. No app/source changes, builds or simulator runs
in this design-only phase; Larger Text, new screen-reader audits, iPhone landscape,
Heading/amendment and #287/#288 consumers remain excluded. The direction/contract
is approved; the completed, previously unseen state set will be presented for
final paired review. Use Figma use/generate-design and SwiftUI code-to-design.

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
| R1 review remediation | Semantic primary heading; loaded/update/disabled rendered states on all three variants | New 2 iPad + 1 phone tests; nine retained captures; pixel sample | Fixed and objectively verified; human visual acceptance pending |
| R2 navigation alignment | First push must agree with tab-return/rotation alignment | Same-binary native hierarchy and captures; final design geometry | App defect reproduced, not fixed; direction approved; completed design awaits final owner approval |
| Apple standards addendum | Navigation, touch, safe-area, hierarchy/contrast and material contract; keep #292 deferred | Four paired spec/technical updates, 24-frame set and index 183:2079 | Design QA complete; final paired approval unchecked; runtime certification unverified |

## Design trace and verification ledger

### Figma completion ledger — 2026-12-07

- Current status: **design complete / in review for final paired owner approval**.
  John's “ok so proceed” authorized finishing the already approved direction.
  [Review index and contract](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=183-2079)
  link all 24 editable frames and both specifications. The index records source
  revision, review status, device/text-size scope, exclusions, native navigation,
  touch/contrast/material rules, lifecycle transitions and unchanged flow authorities.
- Corrected all eight landscape frames by removing only the copied obsolete
  four-section tab illustration (56 owned draft nodes). Native five-tab chrome
  remains intact. Historical source frames were not changed. Added the index
  outside all screen bounds, inspected it and fixed its paragraph wrapping.
- [Final manifest](figma-native-final/manifest.json) maps all 24 exact frames to
  SHA-256-addressed original PNGs: eight fresh sequential landscape exports and
  16 reused unchanged portrait renders. The original draft manifest remains
  historical evidence. All changed renders and the final index were opened and
  inspected; prior unaffected state inspections remain valid.
- [Geometry and typography audit](figma-native-final/geometry-and-typography.json):
  24 screens, no obsolete tab illustrations or flattened image fills. Native
  Back targets 44×44; Fit 112×50; Route rows 44 high; Frequency regions 48–68
  high; removal controls 50 high. Native Back/reference centers differ by 0–2
  points (system optical placement), sharing the specified horizontal band.
  Final helpers clear the floating bar by 33 points on phone and content bottom
  by at least 20 points on iPad. Saved iPad views fit without scrolling; their
  initial/end positions intentionally coincide.
- Heading remains SF Pro regular 17 with native primary; consequences SF Pro
  regular 13, existing source RGB approximately #525259 on white (7.75:1).
  Routine/update/destructive/disabled native roles remain distinct. This is
  design evidence, not runtime hit testing or full-app contrast certification.
  Existing native palettes and schematic map context remain preserved.
- **Correction to earlier diagnosis:** the alleged missing header/map export
  defect was not present in the downloaded PNGs. A Swift ImageIO pixel probe
  confirms expected navigation/map pixels; old/new phone scrolled and iPad
  scrolled files are byte-identical. The prior visual inspection was misread.
  Six unnecessary repeat exports were discarded after byte comparison; reuse
  the 16 unaffected original renders. No canvas workaround was added for this.
- The tool-access rejection cleared on retry. It did not identify daily versus
  minute quota; daily exhaustion was never established. Sequential requests
  paced at about six/minute completed without another rejection. There is no
  current tool blocker. Prior “upgrade/restored access required” wording is
  superseded by this record.
- Validation: all manifest paths, hashes, device/state counts and local document
  links reviewed; `git diff --check` passed. No application source, configuration
  or resources changed, so no app build/tests/simulator reruns. R1's passing
  runtime evidence remains valid; R2 implementation and full-screen runtime
  standards checks stay open until the final paired design review and fix.
- Approximate additional effort: 5 min correction/index, 8 min paced rendered
  verification/diagnosis, 5 min specification/evidence synchronization, 5 min
  delivery. About 3 min avoidable: six duplicate exports from the incorrect
  diagnosis and one index wrapping correction. No passing app suite reruns.

### Figma initial checkpoint — superseded, 2026-12-07

Historical checkpoint at `9ec4804`. Current status is the completion ledger
above; its export-defect diagnosis and ongoing access blocker below are withdrawn.

- Authorization: John, “I approve, complete the figma design”. This approves the
  proposed direction/contract, not the previously unseen full state set. Existing
  source revision remains `e588ae278516f123e0df86a43cf96ff0f5d6638e`; no app changes.
- New editable page: [04 · Native review completion](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=173-397).
  Created 12 reusable review-body components and 24 screen frames: loaded,
  update available, saved/not loaded and disabled; initial/scrolled; iPad Pro
  11-inch portrait (834×1210), landscape (1210×834), iPhone 16 Pro portrait
  (402×874), all at default text size. Native Apple toolbar/tab/action instances
  remain editable. Historical frames were preserved. Map vectors are schematic
  context, not a geographic rendering acceptance target.
- [Manifest](figma-native-iteration/manifest.json) records every exact frame,
  local PNG, dimensions, component ID, source revision and status. All 24 exports
  were opened and inspected. They are **draft Figma renders, not simulator
  evidence**. Initial phone actions remain below the cards; scrolled frames
  model the last helper above the floating bar. These are design intentions,
  not verified app behavior.
- **Failed QA / work remaining:** landscape map clones retain the obsolete
  four-section tab illustration beneath the new five-tab toolbar. Remove that
  cloned chrome without touching historical frames. Some initial/scrolled
  exports omit expected header/map regions; inspect exact canvas geometry and
  recapture sequentially to distinguish authoring defects from renderer state.
  Screenshot requests were batched three at a time; shared renderer state is a
  hypothesis, not an established cause. Final typography, contrast, touch and
  safe-area certification remains incomplete. Complete the on-canvas index,
  portable spec backlinks and lifecycle annotations after corrections; preserve
  existing expanded-detail, confirmation and failure flow authorities.
- **External blocker:** Figma rejected the read-only diagnosis with “You've
  reached the Figma MCP tool call limit for your Full seat on the Professional
  plan.” Feedback was submitted successfully. Further canvas inspection,
  correction, index/status updates and screenshots require restored MCP access.
  The new page itself could not be marked blocked after this rejection; this
  ledger is the current status authority. Do not implement from the draft or
  request final visual acceptance before its QA defects are resolved.
- Verification in this phase: documentation/path review and `git diff --check`;
  no app tests, build or simulator runs because this is design/documentation only.
  Prior R1/runtime checks remain historical valid evidence for unchanged source;
  R2 remains open. No human acceptance, PR approval, merge or closure occurred.
- Approximate effort for this design phase: discovery/native asset setup 15 min,
  editable components/screens 20 min, rendered QA/diagnosis 10 min, documentation
  and delivery 10 min. About 8 min of avoidable recovery: remote style/variable
  IDs did not resolve across tool calls, SF Pro's imported `wdth` descriptor was
  rejected, and chart cloning initially scaled labels/retained legacy chrome.
  Recovery used reimported keys, supported font descriptors and inspected
  source vectors. One optional offline pixel probe could not run because Pillow
  is absent; original PNGs were inspected directly. No passing app suite reruns.

### PR #290 remediation ledger — 2026-12-07

- R1 source: only `FlightDestructiveActionSection` changes `.secondary` to
  `.primary`. Native `.body`, spacing, controls, roles, handlers and availability
  remain intact. Current source hashes: [manifest](remediation-source-sha256.json).
  Approved restoration target: [footer 160:409](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=160-409),
  retrieved with high-fidelity context and screenshot during remediation.
  The explicit native semantic-color rule allows adaptive primary text; this
  is contrast restoration, not a numeric Figma color-match claim.
- Xcode app build passed (8.923s), log:
  `/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/363B36B8-4DCF-4C11-997A-CC971D17497F/BuildProject/BuildProject-Log-20261207-094349.txt`.
  Changed-file diagnostics: zero. Final source matches that heading-only build
  after diagnostic probes were reverted; UI runs also rebuilt final source.
- Existing `testSharedReviewActionsPortraitStatesAndTouchAreas` and
  `testSharedReviewActionsInLandscape`: iPad **2 passed / 0 failed**. Phone
  portrait method: **1 passed / 0 failed**. No new/deferred tests or broad suite
  reruns. Original results `/private/tmp/pr290-r1-{ipad,phone}.xcresult`, logs
  with the same stems, [summaries](remediation-test-summaries.json).
  Reused the previously diagnosed UI-only mirror/test-plan workaround; source
  symlinks reference this checkout. Commands retain `-testPlan Routine`, exact
  method selectors and `-parallel-testing-enabled NO` from the original ledger.
  Destinations: iPad `5D24EA92-83E2-4BE0-9A50-54AA1599984A`, phone
  `9F90CD21-A508-4DE1-9A64-E719176F17D7`. Automated results identify M5 iPad
  (1668×2420 portrait / 2420×1668 landscape) and iPhone 16 Pro (1206×2622).
- Nine changed-heading captures were exported once from those original bundles
  with `scripts/export-ui-evidence.py`, then personally inspected. See
  [iPad portrait provenance](review-r1-ipad-portrait/provenance.json),
  [iPad landscape provenance](review-r1-ipad-landscape/provenance.json) and
  [phone provenance](review-r1-phone-portrait/provenance.json) for exact state,
  attachment and image hashes. Loaded/update/disabled preserve action ordering,
  wrapping and reachable scrolling. Figma footer targets remain 160:409/492/569
  (loaded), 160:677/756 (update), 160:906 (disabled), under the native adaptive
  rules in the existing comparison index. These checks do not verify R2.
- Pixel sample in [loaded iPad portrait](review-r1-ipad-portrait/24D37B3E-F159-4999-8E65-AB862FFC6112.png):
  solid heading glyphs `#000000`, background `#FFFFFF`, **21:1** (minimum 4.5:1).
  The same primary heading is visibly retained across all nine captures. Existing
  secondary helpers were not changed or certified by this R1 correction.
- R2 diagnosis at original reviewed binary `3b87cb0cbfd3d51e1c53ee50ab8f1a4f01f1829f8f2b01b881e7eb6db40938df`:
  manual reference iPad session, default-size portrait 834×1194, iPadOS 27.2.
  Manual device UUID `07C2B017-8241-45BD-B859-E82C930C634F` is the fourth-generation
  11-inch iPad, distinct from the automated M5 destination above. Exact device,
  binary and capture hashes: [R2 provenance](review-r2-provenance.json).
  [Cold push](review-r2-initial-screenshot.png) / [hierarchy](review-r2-initial-hierarchy.txt)
  puts Back center y118 versus tab center y54. [Tab return](review-r2-tab-return-screenshot.png)
  / [hierarchy](review-r2-tab-return-hierarchy.txt) aligns both at y54, same binary
  and retained inspection. Rotation also aligns. No stale-binary or image-scale
  explanation; framework versus application root cause is not yet established.
- Three bounded native API probes were built and inspected, failed to correct
  first push, and reverted: modern inline title modifier, synchronized root
  title mode, explicit navigation-stack toolbar role. No forced tab/rotation,
  fixed offsets, custom Back or navigation-identity workaround was retained.
  Back measured 44×44. Route and Remove activated outside their text bounds;
  these probes do not certify an entire 44-point square. Fit remains unverified.
- Apple contract proposal: [Figma 169:492](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=169-492),
  [retained render](review-native-contract.png). Separate editable native Apple
  toolbar instance, SF Pro throughout, no full-screen raster or replacement of
  approved frames. Includes lifecycle, safe-area, full touch, hierarchy/contrast,
  material and #292 rules. Four governing documents link this candidate and
  preserve historical approval records. New paired approval is pending under
  the product-spec/Figma workflow; R2 and new-contract implementation stay open.
- Existing workflow regressions and known main-baseline removal/compilation
  limitations below remain valid; they were not rerun or recast as passing.
  Inventory consistency passes (318 tests); `git diff --check` passes. Local
  document paths and new anchors reviewed.
- Overhead: no test reruns. A premature result read preceded iPad bundle
  finalization; waiting recovered it. TestReport-cache permission required an
  elevated export, not another run. Figma imported-definition IDs and nested
  overrides required recovery reads after stale-node errors; final specimen
  was rendered and inspected. These tooling corrections changed no app behavior.
  Exported raw patches also needed the existing `.gitattributes` evidence
  whitespace convention; the unpublished checkpoint was corrected while keeping
  those patches byte-for-byte. The final checkpoint diff check passed.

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
