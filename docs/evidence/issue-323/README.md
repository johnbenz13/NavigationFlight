# Issue #323 implementation working record

Task: phase-aware cockpit charts and remembered selections, issue #323.
Baseline: synchronized main; dependency #320 closed by PR #325, merged into main
at 0766701ef6bba16f7bcd1536ef2faba49aba319f (ancestry verified).

## Validation scope

Authority: AGENTS.md owner decisions 2026-11-26 and 2026-11-30,
issue #323 and CT-07/08/09/10/11/12/14, technical T-03/04/05/06.
No explicit exceptions. Required: resolver, persistence, controller, lifecycle and
recovery checks; Xcode build; default-size chart/review interactions on iPad Pro
11-inch portrait and landscape and iPhone 16 Pro portrait; legibility, contrast,
44 pt controls and relevant cancellation/rotation. Preserve existing motion support.
Excluded by those owner decisions: Larger Text, new screen-reader audits and
phone landscape. Preserve existing scaling and labels. Older broad accessibility
wording does not authorize excluded checks.

Selected workflow: navigation-flight-implement; Figma design-to-code and SwiftUI
translation. Exact tests pending source/helper inspection. No unresolved product
scope decisions identified. Human visual acceptance, merge and closure belong to
John. Commit, push, PR and issue evidence authorized by the current request.

## Verification ledger

Preflight: clean tree, fetch, dependency merged/ancestry, main synchronization
(0 0), no existing implementation PR, feature branch created: passed.
Application tests/build/runtime/design comparisons: pending; no success claimed.

## Pre-edit visual contract and acceptance trace

Approved file: yvLXb8bUFBiZHqsag4hq6I. Inspected design-context renders:
phone departure 337:234, arrival 337:348, empty 337:576, partial 337:777,
selected 337:469, unavailable 337:664; chooser 338:1025/1148/1271,
browse 338:1398, catalog failure 338:1658; review insertions 338:1755/1760;
iPad arrival 341:1943, selected 341:2117, chooser 345:1972.

| Criteria/state | Authority | Reproduction and next interaction |
| --- | --- | --- |
| Phase defaults | CT-08, T-04; 337:234/348, 341:1943 | Official LLHZ/LLIB plan, open before/after Start; Close returns to cockpit |
| Empty/partial defaults | CT-10; 337:576/777 | Missing endpoint/role/circuit fixtures; Choose opens real chooser |
| Explicit/unavailable list | CT-08/09/10; 337:469/664, 341:2117 | Save IDs, remove catalog row; Retry or Choose replacement |
| Draft/default/failed Save | CT-09, T-05/06; 338:1025/1148/1271, 345:1972 | Toggle/clear, Save/Cancel, failing/stale adapter; Retry reloads revision before explicit Save |
| Browse/catalog failure | CT-09/10; 338:1398/1658 | Browse all aerodromes retains draft; failed catalog disables Save, Retry/Cancel remain |
| Review entry | CT-09/11/14; 338:1755/1760 | Review before load and during Flight; chooser returns to same review |
| Stable viewer/canceled transition | CT-07/08, T-03 | Open PDF, phase/catalog/selection change; Back recomputes; Close returns to cockpit; Position Check/exit invalidates openings |
| Isolation/evidence | CT-07/09, T-05 | Two UUIDs/same UUID revision, relaunch; source/journal unchanged |

Measured panel content contract: 22 pt inset, 12 pt vertical stack gaps; header
48 pt tall, list title title2 bold (22 pt), Close 60×48; rows 10 pt horizontal
gap, 12 pt horizontal/8 pt vertical inset, 15 pt medium wrapping title and 13 pt
secondary context separated by 2 pt; 44 pt minimum touch regions. Plain system
background, no rounded row cards. Section headings 12 pt semibold secondary.
Chooser header Cancel/Save 64×48, centered 15 pt semibold title; checkmark.circle.fill
or circle selection glyph; actions 44 pt minimum. iPad panel 402 pt wide, rounded14,
over map with console retained; phone native large sheet. Native panel placement
and landscape adaptation intentional; iPad list content is the same. Review
insertion only: 16 pt inset, 12 pt gaps, 14 pt corners, headline/subheadline and
44 pt chooser link, after information card and before unchanged load actions.
Use existing dynamic map/PDF resources and symbols; design map raster and route
vectors are contextual baseline, not new implementation assets. Toolbar order and
console extent follow subsequent #320/#322 owner revisions, not historical renders.

## Runtime baseline and progressive verification

Baseline revision: `3c9ef19ed49c9f0ba92fa5e389ef707f686b13bc`.
Primary device: AP01-iPad-11-Reference, UDID
`07C2B017-8241-45BD-B859-E82C930C634F`, iOS27.2, full-screen portrait,
default system Large. Disposable storage identity `issue-323-baseline`; official
LLHZ–LLIB via Jerusalem fixture. Pre-edit chart and review screenshots were
retrieved and directly inspected against the approved designs. They showed the
legacy combined endpoint groups and no review chooser insertion. Original captures
are in the Xcode ActionArtifacts DeviceInteractionSynthesize directory, prefix
`issue-323-baseline-capture`, timestamps `15_14_51_666` and `15_15_18_321`.
The original user's recovery package was left untouched.

Early primary runtime: Save a single circuit → selected-only list; edit/Cancel →
old selection; Flight Plans review → same selected chart. Direct inspection found
no overlaps. Follow-up corrections moved minimum hit sizes into button labels,
removed empty role separators, fixed singular copy, and bounded iPad panel height
to measured content. The final ledger below supersedes these early captures.

| Check | Result | Retained artifact |
| --- | --- | --- |
| Xcode app build, initial implementation | Passed | `BuildProject-Log-20261212-151907.txt` |
| Focused resolver/store/controller/presentation | 36 tests passed | `/private/tmp/issue-323-no-batch-domain.xcresult`, matching `.log` |
| Updated domain plus recording/recovery regressions | 107 tests, 5 suites passed | Domain portion of `/private/tmp/issue-323-ipad.xcresult`, matching `.log` |
| Xcode app build after primary corrections | Passed | `BuildProject-Log-20261212-153020.txt` |
| UI scope inventory/generator and regression fixtures | Passed; 14 tool tests | `python3 scripts/check-ui-test-scope.py --write`; `python3 scripts/test-ui-test-scope.py` |

### Test compiler limitation

Xcode RunSomeTests and ordinary CLI compilation report an invalid inferred
`nonisolated` modifier on the unchanged `ControlledFlightRecordingStore` actor in
FlightRecordingEngineTests.swift. A fresh DerivedData build reproduced it. An
untouched `git archive` of the baseline built for testing successfully (after
reusing the same required generated chart resources). Disabling Swift batch mode
for the **test invocation only** allowed the candidate's unchanged test target to
compile and run. No source workaround or project build-setting change was made.
The exact retained failed logs are `/private/tmp/issue-323-domain-cli.log` and
`/private/tmp/issue-323-clean-domain.log`; baseline result is
`/private/tmp/issue-323-baseline-build-retry.xcresult`.

The successful command uses `SWIFT_ENABLE_BATCH_MODE=NO`, Routine,
`-parallel-testing-enabled NO`, and `/private/tmp/issue-323-clean-derived`.
Focused suites: CockpitChartSelectionTests, CockpitChartListTests,
CockpitPresentationStateTests, FlightRecoveryCoordinatorTests,
FlightRecordingEngineTests and CockpitChartsUITests. The phone UI run reuses the
same binaries with `test-without-building`. No deferred test variant is authorized.

## Final candidate verification and comparison

Application Swift sources stabilized before Xcode build
`BuildProject-Log-20261212-154826.txt` (passed, 32.867 s). Compiler diagnostics on
resolver/controller/chooser/panel/cockpit/review reported no issues. All tests below
use Routine and default system Large; no deferred body was executed.

| Final coverage | Result | Original retained result / log |
| --- | --- | --- |
| Domain + existing recording/recovery suites |107 tests across 5 suites passed | `/private/tmp/issue-323-ipad.xcresult`, `.log` |
| Focused selection tests, including corrupt/future controller recovery assertions |13 tests passed | `/private/tmp/issue-323-final-ipad-layout.xcresult`, `.log` |
| Complete affected iPad chart class |9 routine passed; 1 Larger Text case skipped | `/private/tmp/issue-323-final-ipad-layout.xcresult`, `.log` |
| Follow-up for final panel extents and failed-save content |4 UI tests passed | `/private/tmp/issue-323-final-candidate.xcresult`, `.log` |
| iPhone chart coverage, combined passing selections |8 routine scenarios passed; iPad-only rotation and Larger Text excluded/skipped | `/private/tmp/issue-323-phone.xcresult`, `issue-323-phone-final.xcresult`, `issue-323-phone-recovery.xcresult` |
| Final iPhone failed-save/retained-choice check |1 UI test passed | `/private/tmp/issue-323-phone-final-error.xcresult`, `.log` |
| Before-load review→Save→Load→selected list; catalog Back/Cancel |Direct touch passed | [Direct phone provenance](direct-phone/provenance.json) |
| Reduce Motion |Enabled, chart/chooser/browse/Back/Cancel/Save usable; original Off restored | [On hierarchy](direct-phone/motion-enabled-hierarchy.txt), [restored hierarchy](direct-phone/motion-restored-hierarchy.txt) |
| Scope consistency + deliberate-failure fixtures |Passed; 14 tooling tests | `check-ui-test-scope.py`; `test-ui-test-scope.py` |
| Whitespace + documentation local paths |Passed before checkpoint | `git diff --check`; local-link scan |

The focused follow-up rechecks only tests whose presentation changed after the
complete affected class. Earlier passing recording/domain checks remain valid:
subsequent changes were chart presentation and test targeting. Counts overlap;
they are not added into an invented aggregate total.

The final UI follow-up selects exactly:
`testIPadRotationAndTabRoundTripKeepTheMapUsable`,
`testPartialDefaultsAndCatalogFailureKeepChooserRecoveryAvailable`,
`testPhaseSelectionCancelClearReviewAndRelaunch`, and
`testSelectionFailureRetryAndUnavailableRecovery` in CockpitChartsUITests.

Primary live device: AP01-iPad-11-Reference (834×1194 pt), ID
`07C2B017-8241-45BD-B859-E82C930C634F`. Isolated final automation: iPad Pro 11 (M5),
`5D24EA92-83E2-4BE0-9A50-54AA1599984A` (834×1210 pt), iOS27.2. This additional
compatible iPad preserves the live owner preview while repeating affected checks.
Phone: AP01-iPhone-16-Pro, `9F90CD21-A508-4DE1-9A64-E719176F17D7` (402×874 pt),
iOS27.2. iPad portrait and landscape were verified; phone portrait only. Full-screen
app composition is visible in retained captures, including the complete native
status/tab regions and landscape console.

### Direct design comparison

[All captures, original-test provenance and exact design links](SCREENSHOTS.md)
are retained. The implementer retrieved and inspected the approved design renders
and the corresponding runtime captures. Comparisons concern changed chart/review
regions; the real map, plan data, current Flight status and existing console are
fixture-driven. Later #320 pencil-first and #322 console-extent decisions remain
authoritative for those unchanged regions.

| Region | Authority / observed geometry | Comparison disposition |
| --- | --- | --- |
| iPad selected list |341:2117; x344,y104,w402,h490 portrait, x334,y104,w402,h490 landscape |Matched component geometry and treatment; human judgment pending |
| iPad available defaults |341:1943 contents,337:234 departure rule;402×706 minimum, beside toolbar |Matched panel/content rule; current departure/arrival rows follow actual roles |
| iPad chooser |345:1972;402×560, same panel contents during rotation |Matched component treatment; landscape uses314:297 composition |
| Header/actions |Close60×48; Cancel/Save64×48; chooser links358×44;22 pt panel inset |Matched measured hierarchy bounds; text styles and native colors inspected |
| Phone defaults, selected, partial/empty/unavailable |337:234/348/469/576/664/777; native large sheet and row336:229 |Matched component hierarchy/treatment; counts and endpoint copy depend on fixture |
| Draft/default/failure/catalog error |338:1025/1148/1271/1658; retained draft visible, Retry reloads before Save |Matched state treatment; Retry copy explicitly explains the technical resubmission contract |
| Review before/during load |338:1755/1760;16 pt insertion inset,12 pt gaps, white background,44 pt action; Load/Continue unchanged |Matched changed section; native review sheet placement is adaptive |
| Catalog root, initial candidate |338:1398; initial native List |Historical discrepancy, superseded by [PR329 Finding1 remediation](review-fix-1/README.md): approved compact hierarchy/footer restored and extra Back row removed. Full catalog contents/names remain dynamic. |

Fixed panel geometry uses a0.5 pt measurement tolerance; semantic colors,
font rendering, Hebrew line breaks and native sheet/list chrome receive a bounded
visual judgment rather than a fabricated pixel/contrast-score pass. Current
captured regions remain readable with clear non-color selection/unavailability
symbols. No new screen-reader audit or larger-text acceptance was performed.

### Acceptance audit

Objective checks below have concrete tests or captures. Both human comparison
criteria remain unchecked; the issue is an implementation candidate awaiting
human visual acceptance, not closed or accepted.

| Issue criterion | Evidence / status |
| --- | --- |
| A1: departure/arrival-or-circuit exactly once per identity |Passed: actual-role/order, explicit duplicate and strict endpoint resolver tests |
| A2: first successful start; failed start, later Ready, Undo, recovery |Passed: firstStartLaterReadyAndRecoveredJournalKeepArrivalPhase plus recording/recovery suite, recovered UI flow |
| A3: missing endpoint/circuit/default explanation and real recovery |Passed: missing/partial resolver checks; no-endpoint, partial and no-default UI captures; real chooser opens |
| A4: stable open PDF; Back/Close and canceled transitions |Passed: pinnedViewerKeepsOldSelectionAndResourcesWhenListChanges, pendingPresentationsAreInvalidatedWithoutReopeningChooser, active viewer/rotation UI regressions |
| A5: route/timing/recording evidence unchanged |Passed: byte/journal assertions and existing recording/recovery regressions; no preference writes enter navigation stores |
| A6: resolver/lifecycle/recovery tests and UI checks |Passed with the documented non-batch test invocation; Xcode app build passes |
| A7: human chart list/default/error comparison |Pending John; corrected catalog evidence is linked in the remediation record |
| B1: override both phases; persist/future loads; matching active plan |Passed: explicit phase override, disk reload/isolation and shared-controller tests; active phase/relaunch UI; direct pre-load Save→Load |
| B2: Cancel, clear, duplicates and endpoint/full-catalog draft |Passed: Cancel/empty/unique tests and phase-selection UI; saves LLHZ circuit plus nonendpoint Haifa chart through same draft |
| B3: unavailable explicit choices retained/removable, no fallback |Passed: retained metadata resolver and UI remove→defaults; Retry and replacement chooser remain available |
| B4: failed save/load, corrupt/future bytes, stale revision and late completion |Passed: disk/controller fault tests, exact byte preservation, stale resubmission and suspended-write identity test; failed-save UI Retry |
| B5: old PDF stable as choices change; recomputed Back |Passed: pinned input test plus existing viewer/list presentation transitions and Back/Close UI |
| B6: imported bytes/recording evidence unchanged |Passed: source/journal invariants; persistence has no dependency on imported-plan or recording stores |
| B7: store/controller/resolver and review/cockpit/relaunch UI |Passed: listed suites and captures; phone/iPad direct before-load and orientation checks |
| B8: human review/chooser/list/recovery comparison on all baseline variants |Pending John; no agent acceptance substituted |

### Try the running candidate

Device Hub was opened. Select **AP01-iPad-11-Reference → View Screen**. The final
workspace build is running, portrait Ready with departure Flight charts open,
using disposable library `issue-323-owner-preview` and the official LLHZ–LLIB plan.
The owner preview process was verified Running (pid14067 at handoff).

1. Choose cockpit charts, select rows or Browse all aerodromes, then Save: only
   those charts appear.
2. Edit, change a choice, then Cancel: committed choices remain.
3. Use phase defaults, Save, Close, Start leg, dismiss the checklist, and reopen
   Flight charts: arrival procedures/circuit replace departure defaults.
4. Go to Flight Plans and review the loaded plan. Its new Cockpit charts section
   uses the same chooser and changes the active plan's choices without reloading.

[Owner preview](direct-ipad/owner-defaults-screenshot.png),
[selected portrait](direct-ipad/selected-portrait-screenshot.png),
[selected landscape](direct-ipad/selected-landscape-screenshot.png),
[chooser](direct-ipad/chooser-portrait-screenshot.png), and
[before-load review](direct-phone/before-load-screenshot.png).
The original user's recovery package and existing plan/recording data were not reset.
The installable workspace app is
`/Users/john/Library/Developer/Xcode/DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Build/Products/Debug-iphonesimulator/NavigationFlight.app`,
bundle ID `com.bensaidj.NavigationFlight`.

### Delivery and remaining owner actions

The user explicitly authorized implementation, commit, push, PR and issue evidence.
John retains human visual/acceptance approval, merge and issue closure. After
acceptance/merge, the **Figma closeout owner is John**: record the accepted merged
revision and screenshot set in the feature's named delivered iteration, preserving
approved history. The earlier catalog variation was corrected during PR review;
see the remediation record for the current captures. No Figma
write, merge or issue closure is claimed here.

Approximate active effort: exploration/design10 min, implementation15 min,
test/tool repair10 min, verification/direct comparison20 min, delivery5 min.
Avoidable reruns came from the chooser's inherited automation identifier, an
obsolete phone detent assertion, one-direction scroll targeting, and expecting a
fresh Ready launch instead of the real recovery prompt. Geometry follow-ups were
required direct comparisons. Original result bundles were reused for exports;
no screenshot-export failure caused a test rerun. Normal batch test compilation
remains a documented toolchain limitation; no unrelated test source or project
setting was changed to hide it.

## PR329 Finding1 remediation

[Scoped fix, current catalog captures and verification](review-fix-1/README.md)
supersede the initial catalog variation above. Original implementation evidence
remains historical. Human A7/B8 acceptance and Figma closeout remain pending.
