# #272 — Continue the same Flight

Acceptance matrix and verification ledger. Implementation awaits human
product/visual acceptance; design approval is recorded separately below.

## Authority and approved amendment

Product and technical contracts: [approved planning revision](https://github.com/johnbenz13/NavigationFlight/tree/8975c1832f916c3b0a68ff84d22104eb1f48f351),
FC-004/016/017/023/025/027/028 and “Mistaken ending and compatibility”.
Prerequisites #270/#271 closed via merged PRs #277/#278; their merge commits are
ancestors of synchronized main `3373c369a7d4b362ce9c00f38d3ba6c0a30d7d76`.
Branch: `feature/continue-the-same-flight`. No existing PR implements #272.

John approved the [primary proposal 63:215](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=63-215)
and then the [compact scrolling amendment 66:309](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=66-309)
in this implementation conversation on 2026-12-03. The [approval index 70:390](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=70-390)
records these decisions. Return to Flight becomes **Return to Cockpit** and moves
beside the title on wide layouts, below the title on compact layouts. It remains
read-only. Continue This Flight sits above the bottom summary panel. Open Debrief
remains its final pinned action. Compact details may scroll to preserve the map
and reachable Return/Continue/Debrief actions; constrained windows also put planned
endpoints/date in the scroll region. This supersedes #271's all-four-indicators
visible without scrolling requirement for eligible continuation layouts.

Exact retrieved references are retained in [design-reference](design-reference/README.md).

Figma values: primary 834×1210, 24 pt content inset, 16 pt section spacing,
216 pt bottom panel, 50 pt native actions. Map fills remaining height; native safe
areas and available content govern runtime sizing. SF Pro text styles, semantic
system colors, existing Apple buttons, shared metrics and geographic map rendering
are reused. No screenshot is an implementation asset.

## Acceptance matrix

| Criterion | Observable result and next interaction | Fixture | Verification / design |
| --- | --- | --- | --- |
| Synthetic mistaken ending | Same Flight/recording, captured window, prior ending IDs and pre-gap track | eligible, expired, replaced, navigation complete, failure | Engine/store tests and simulator flows; deterministic injected time |
| Append-only continuation | Original ending retained; correction references it; new segment; gap never bridged | eligible | Store/replay/codec tests; summary/debrief projection |
| Explicit bounded action | Viewing/Return/Debrief/export don't extend eligibility or capture; commit goes directly to cockpit with navigation retained | summary and returned cockpit | Primary 63:215; cockpit 17:523; resumed 20:713; rules 15:567/575 |
| Expiry/replacement | Continue absent; summary and cockpit remain accessible; another Flight cannot continue old recording | expired/replaced | Engine/coordinator tests; cockpit 17:607 |
| Failure/relaunch | Each durability barrier yields exactly one committed operation or retryable absence; ordinary closed append fails | write barriers/reconcile failure | Disk tests, recovery discovery and UI Retry |
| Export/readers/cache | Earlier snapshot unchanged; later export retains ending/correction/gap; legacy unchanged, unknown version rejected; derived views refresh | pre/post continuation | Codec/library/Debrief/recovery tests |
| Adaptive presentation | Reachable 44 pt+ actions, legibility/contrast, Reduce Motion, default text | iPad portrait/landscape, phone 402/390/440, iPad resize | 63:215; 66:238/309/378/447/516/588/661 + exact simulator screenshots |

Default system text size only. No iPhone landscape, Larger Text or new
screen-reader gates. No historical reopening, synthetic navigation reports,
new map-only/Charts mode, detector-policy release or private recordings.
Human product/visual acceptance of the built app remains pending separately from
design approval, implementation approval, PR review, merge and issue closure.

## Verification ledger

| Revision / inputs | Check | Result / artifact |
| --- | --- | --- |
| main 3373c36 | Git readiness and dependency ancestry | Passed; clean dedicated branch |
| Figma 63:215 and 66:309 | Owner direction / compact amendment | Approved; conversation and index 70:390 |
| main 3373c36, disposable synthetic summary | Pre-edit rendered comparison | Passed; [summary](baseline/ipad-completed-summary.png), [returned cockpit](baseline/ipad-returned-cockpit.png), directly inspected |
| Initial implementation;13:40/13:43 | Build + existing completion/summary tests | Build passed;27 tests passed |
|13:43/13:44 | New continuation tests |8 passed,1 failed: stopping capture erased continuation authority; preserve ending/hub across stop, focused regression passed |
|13:45–13:53;iPad | Early render/interaction loop | Diagnosed custom Layout root hiding child identifiers, duplicate underlying cockpit AX action, and amendment action after confirmed navigation. Scoped query and application fixes; final primary passed. [Early render](early-render/ipad-summary.png) retained as diagnosis |
|13:56 | Continuation + GPX tests |14 passed; earlier exports unchanged, later export separate, second ending/cache revision verified |
|13:59/14:00 | Storage/recovery broadening |143/148 then30/31 passed. New replay incorrectly rejected legacy closed packages; deletion read also created a cache. Both diagnosed and fixed |
|14:01;iPad | Disk store regression |21 passed; legacy/corrupt/deletion contracts retained |
|14:01;iPad portrait/landscape | Eligible summary/cockpit, expiry, failure/Retry |4 passed. [Primary](ipad-final-primary/provenance.json), [Retry](ipad-final-retry/provenance.json), [expired](ipad-final-expired/provenance.json), [landscape](ipad-final-landscape/provenance.json). Later direct inspection caught portrait cockpit bottom clipping; superseded by final cockpit below |
|14:03;phone402 | Same flows + six summary evidence states |4 passed. [Retry](phone-402-retry/provenance.json), [expired](phone-402-expired/provenance.json), [six states](phone-402-summary-states/provenance.json). Eligible cockpit subsequently corrected |
|14:09;stable domain | Engine/coordinator/library/projection/completion/recovery/Debrief/GPX suites |165/166 passed. Only failure: unchanged library title expectation; reproduced on main below. [Recorded results](validation/automated-runs.json) |
|14:10–14:21;390/440 | Compact continuation |440 passed and all3 PNGs inspected: [440](phone-440/provenance.json). First390 interaction passed but map image was blank; stronger pixel assertion failed. Device pinch diagnosis established chart zoom floor, then adaptive map minimum corrected. Corrected390 passed: [390 final](phone-390-final/provenance.json) |
|14:17;phone402;final cockpit allocation | Primary returned-cockpit + eligible no-track summary |2 passed, rendered chart assertion included; [402 final](phone-402-final/provenance.json), [no track](phone-402-no-track/provenance.json) |
|14:18;final storage | Disk/continuation/recording domain |39 passed. Includes pending-commit deletion guard and recovery-expiry replay; no new broad rerun needed for the subsequent UI-only changes |
|Device sessions;default text | Live resize, system Reduce Motion, real replacement | Passed; [device provenance](device-final/README.md). All relevant PNGs directly inspected. System Motion OFF restored |
|Main3373c36;isolated baseline | Library title failure reproduction |15 tests,14 passed, same1 failure; [retained excerpt](validation/main-library-baseline.txt). Main CLI initially lacked ignored pinned chart inputs, then hit unrelated actor-isolation compiler error. Reused chart bootstrap, excluded only Engine/Coordinator test files, and ran Library suite. One method filter selected0 tests before corrected suite run |
|Portable package | Swift Testing codec suite |12 tests passed after sandbox permission correction; `/tmp/issue272-evidence-core-tests.log` |
|14:24;iPad final | Primary+unavailable geography |2 passed; [final iPad](ipad-delivery/provenance.json), [fallback](ipad-unavailable/provenance.json), [test result](validation/final-ipad.json). All PNGs directly inspected against63:215/66:661 |
|14:23;final UI | Build for testing | Passed8.307s; `BuildProject-Log-20261203-142354.txt` |

Unique retained coverage:311/312 app-domain tests passed (one reproduced baseline failure),12/12 portable tests passed,12 device/test combinations passed, plus live resize/Motion/replacement checks.

Tests use `RunSomeTests` with suite or exact XCTest identifiers, the shared
`launchCockpit`/`startAmendmentFixture` bootstrap, disposable library UUIDs and
`captureEvidence`. Synthetic completion modes are normal/expired/failure/manual;
`NAVIGATION_FLIGHT_UI_TEST_CONTINUATION` injects bounded time and failure.
`NAVIGATION_FLIGHT_UI_TEST_SUMMARY_GEOGRAPHY=unavailable` omits retained plan
geometry only in DEBUG. Source patches and raw device text logs are losslessly gzipped; original hashes
and export-time source status remain in each provenance file. Exports can include
later source edits; this ledger identifies which inputs each run actually covered.
Passing domain checks were reused after unrelated UI-only changes.

## Rendered comparison and measurements

The implementer retrieved and directly inspected Figma and simulator artifacts.
These are bounded implementation comparisons, **not human visual acceptance**.
Synthetic normal data truthfully shows partial GPS and unavailable takeoff;
values, date, route shape and native chart fit differ from illustrative Figma
data. Existing compact endpoint labels retain their approved role-only fallback.

| State / authority | Simulator artifact | Comparison |
| --- | --- | --- |
| Primary63:215 | [iPad summary](ipad-delivery/C66AFD7D-E140-41E4-8AD3-4B893DCDCDF2.png) | Hierarchy/treatment matched:24pt inset,220×50.5pt Return,152×50pt Continue above metrics,786×50.5pt final Debrief; native heights within1pt of50pt design. Actual834×1194 safe areas produce adaptive map height618pt versus illustrative834×1210 |
| Landscape66:238 | [landscape](ipad-final-landscape/242E548B-A1BA-4EC3-A711-82B05B251314.png) | Matched wide title/Return, continuation row, four metrics and pinned Debrief; geographic rendering remains native |
| Compact66:309/378/447 | [402](phone-402-final/5ACF555D-374A-4F39-89EA-A4C4FA40F9FE.png), [390](phone-390-final/18AF87CD-2F33-4794-AE55-4AF054117AA0.png), [440](phone-440/9B142443-6410-486C-8BF1-B3E3B7346222.png) | Matched compact hierarchy and scroll rule.390 uses the265pt overview minimum of402 to keep the north/south route above bundled chart minimum zoom; details scroll instead of sacrificing endpoints/chart. This is geographic adaptation under the approved useful-map/scroll rule |
| No-track compact rule66:378; unavailable66:661 | [no track](phone-402-no-track/F7D6254D-760D-4220-B5E2-5CEA87CD2CDF.png) | No invented track/times; chart/route retained when available; [unavailable geography](ipad-unavailable/33D045AA-F218-4555-8C35-57869DF5D8BF.png) matched66:661: explicit missing chart/route/track and unavailable values |
| Window rule66:588; compact66:309 | [495×604](device-final/ipad-summary-495x604.png), [scroll](device-final/ipad-summary-495x604-details-scroll.png), [494×946](device-final/ipad-summary-494x946.png) | Matched pinned Return50.5/Continue50/Debrief50.5pt; constrained endpoint/date enter58pt scroll viewport. Tall cards require scrolling through portions, as approved |
| Cockpit17:523; resumed20:713; unavailable17:607; rules15:567/575 | [final eligible](device-final/ipad-final-eligible-cockpit.png), [resumed](phone-440/2FBC0C27-0D9B-4D8D-A4CE-44ACB14B8614.png), [expired](ipad-final-expired/8A6C7740-F619-41E5-8788-066F23C6A4FC.png), [replacement](device-final/ipad-replaced-ready-flight.png) | Changed regions matched: Continue + read-only summary, then explicit committed continuation removes both and retains completed navigation/timer. Expiry/replacement remove Continue. Established cockpit header, console, frequencies, Map tools and menu Charts preserved |
| Native failure; rule15:567 transaction semantics | [iPad failure](ipad-final-retry/DC43BFE4-AEA3-42C1-836C-DA6EAA581576.png), [phone failure](phone-402-retry/10B5FDFA-ECC5-4C40-9BB2-BF2827070FAB.png) | Native Retry/Return, explicit stopped-capture/history message; direct Retry succeeds |

Relevant controls are reachable and44pt+. Default-size text and semantic
foregrounds remain legible on the inspected light surfaces; phase and ending
meaning are also expressed in words. No new animation is introduced. Actual
[Reduce Motion ON](device-final/reduce-motion-on.png) continuation passed and
[OFF was restored](device-final/reduce-motion-restored-off.png).

## Remaining acceptance and limitations

Human product/visual acceptance, PR approval, merge and issue closure remain open.
The single unrelated library test still expects “Unavailable recording” where
unchanged main returns “Unreadable recording”; this branch does not change that
copy. Baseline execution excluded two unrelated test files blocked by an existing
CLI compiler error; candidate Xcode suites/builds ran normally. Existing engine
diagnostics also report two actor-isolation warnings in unchanged route-amendment
lines1036/1078. No claim is made for real sensor accuracy, physical-device or
background endurance, production detector release, private recordings, larger
text or screen-reader audits.

## Effort and reruns

Approximate effort, excluding owner wait: exploration/design25min,
implementation25min, fixture/tool diagnosis15min, verification/comparison25min,
delivery10min. Phases overlap with test execution and bounded device assistance.
Avoidable reruns: child identifier propagation, duplicate AX action selection,
incomplete screenshot-only hit-target assertions, and assuming the map-ready
signal established chart rendering. The stronger pixel assertion exposed the
actual390 zoom/geometry defect. Baseline comparison also needed pinned bootstrap
inputs, unrelated compiler-file exclusion and a corrected Swift Testing filter.
Application regressions (legacy closure replay, deletion cache side effect,
continuation authority reset, timer/amendment state, cockpit clipping) were
diagnosed before fixes. Passing coverage was retained across unrelated edits;
screenshots were exported from original results rather than rerunning for export.
