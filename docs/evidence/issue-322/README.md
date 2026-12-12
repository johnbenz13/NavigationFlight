# Issue 322 · iPad cockpit map under native tabs

## Scope and readiness

See [scope record](scope.txt). Implementation, commit, push, PR and issue evidence
are authorized by John's 2026-12-12 request. Native dependencies and fallback
blockers are empty; no existing PR implements #322. Fetch passed after Git write
permission, clean main fast-forwarded and divergence was `0 0`. Branch starts at
synchronized main. Human acceptance, merge and closure remain with John.

## Pre-edit visual contract and state trace

Directly retrieved and inspected Figma design context and renders on 2026-12-12:
[portrait 309:135](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=309-135)
and [landscape 314:297](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=314-297).
Session `2855c3be-0d02-4c46-938f-244819310764`.

- CT-13/T-08: real map starts at y0, x0 and fills the map column beneath native
  status/floating tabs. Portrait reference 834×1194, map 834×906; landscape
  reference 1194×834, map 824×834, unchanged 370pt side rail. Native chrome adapts
  to actual runtime safe areas, not fixed design tab dimensions. No raster/SVG
  asset is introduced: chart and navigation overlays use existing dynamic renderer.
- CT-12/13/14: interactive toolbar, callouts and disclosures stay in safe content.
  Keep current toolbar order/44pt+ hit regions, materials, spacing, typography,
  console and frequency treatment. The current merged pencil-first correction
  supersedes its order in older approved screenshots. No surrounding redesign.
- CT-07/13: Ready, Active, manually panned, open/closed native sidebar, rotation,
  and Cockpit → Flight Plans → Cockpit share this map-region rule. Sidebar uses
  approved existing native adaptation rather than a new design. Preserve renderer,
  manual ownership, Flight, timing, review position and next allowed action.
- Focus/Position Check: use measured rendered viewport and transform safe-content
  occlusions to map coordinates. Exclude the extended system-chrome region from
  operational framing; no fake geographic continuation or bottom spacer.
- Unchanged sections/iPhone: preserve existing backgrounds/native tabs and layout.

Reproduction: existing real `llhz-llmz` plan fixture, disposable library and camera
telemetry; Ready → Start → checklist close → Active → pan → sidebar/rotate →
section roundtrip. Position Check uses existing deterministic navigation fixtures.

Current portrait inspected before editing: map `(0,96,834,785)`, bottom881;
white top region y0–96; tabs y32–76; pencil y104, first focus y176. Screenshot:
`ActionArtifacts/D3B3B243-7CE7-45CD-B26C-20232EED5440/DeviceInteractionSynthesize/issue-322-12_35_24_921-screenshot.png`.
The safe-content/console boundary is unchanged by this ticket; only the real map
surface grows above it. Figma's different sample route and bottom safe-area
representation do not authorize replacing current console geometry.

## Verification ledger

Final verification and acceptance dispositions are recorded below. Human acceptance remains pending.

Pre-edit landscape directly inspected: closed map `(0,96,824,713)`, console x824;
open sidebar map `(280,32,544,777)`. Portrait open map `(0,32,834,849)` behind
native sidebar scrim. Thus system adaptation changes the measured top inset
96→32; a tab-height constant would be wrong. Baseline landscape capture is
`issue-322-12_35_33_198-screenshot.png` in the same artifact directory.

### Implementation decisions

Only the renderer is extended using the measured inset; the safe-content
coordinate space remains the origin for SwiftUI controls. The clip expands at
the top only, maintaining the prior map/console and bottom safe-area boundaries.
Position Check exclusions shift by that inset, and the reserved top region is
excluded. Existing fit margins and callout constraints are relative to safe
content and receive the same translation. Resizing does not trigger a focus
request or set camera ownership. `AnyLayout` preserves the renderer across the
lower-console/side-rail transition. No Flight, timer or persistence contract changes.

### Verification progress

- First Xcode build-for-testing passed (12:40:13, 25.5s); final source build passed
  at 12:42:32 (25.3s), logs in the task ActionArtifacts BuildProject directory.
- First focused CLI result `/private/tmp/issue-322-ipad-first.xcresult`:
  10/10 Swift Testing checks passed. UI scenario stopped on a test assertion
  comparing the entire heading label across portrait/landscape, whose baseline
  labels intentionally differ. Corrected to assert the navigation heading value;
  renderer and manual-camera rotation assertions had already passed.
- Initial Xcode RunSomeTests calls omitted the required method parentheses and
  reported not found. GetTestList confirmed the exact `method()` identifiers;
  subsequent Xcode calls use them. The first final iPad checks used explicit
  xcodebuild Routine selection, retaining original bundles. No plan-cache defect
  was established.
- Scope consistency: 363 classified UI methods; 14/14 deliberate-failure tooling
  fixtures pass after adding the routine iPad-guarded test. Initial inventory
  listed two unused helper dependencies; corrected before execution.

### Final automated results

- `/private/tmp/issue-322-ipad-final.xcresult` and matching `.log`: **13/13 pass**,
  no skips/failures: 4 CockpitRestingLayoutPolicyTests, 6
  PositionCheckViewportPolicyTests, and the new native-navigation test plus
  testPositionCheckViewportPortrait/ Landscape. iPad Pro 11-inch (4th generation),
  AP01-iPad-11-Reference `07C2B017-8241-45BD-B859-E82C930C634F`, iOS27.2 24B8117,
  full-screen app in both orientations, default text size.
- Xcode Routine `testOfflineMapChooserRotatesOnIPad()`: **1/1 pass**, original
  `ActionArtifacts/D3B3B243-7CE7-45CD-B26C-20232EED5440/RunSomeTests/Test-NavigationFlight-2026.12.12_12-47-14-+0200.xcresult`.
- Xcode Routine on AP01-iPhone-16-Pro `9F90CD21-A508-4DE1-9A64-E719176F17D7`,
  iOS27.2/default size, portrait: **3/3 pass** —
  testCompactRestingCockpitKeepsMapAndOperationalScanVisibleWithoutScrolling,
  testTabRoundTripAndRotationPreserveActiveFlight (no phone rotation branch),
  testFrequencyPlanDisclosureOpensAndClosesWithoutReplacingRestingReferences.
  Original result in the same RunSomeTests directory:
  `Test-NavigationFlight-2026.12.12_12-48-32-+0200.xcresult`.
- Final live compiler diagnostics: no issues in either changed implementation file.
  No full-suite run, deferred text/speech checks or phone landscape run.

[Retained original-result screenshot provenance](ipad/provenance.json),
[Position Check portrait provenance](position-portrait/provenance.json),
[landscape provenance](position-landscape/provenance.json), and
[SDK telemetry provenance](sdk/provenance.json) identify exact attachments,
source patch, original bundle and device. Source stayed unchanged during final
runs; later edits were documentation/evidence only. Original bundles are retained
locally; exported screenshots and selected SDK JSON are committed here.

### Direct rendered comparison

Implementing agent retrieved and inspected both exact Figma frames and the final
screenshots below. This is a scoped map/tab-region comparison, not approval of the
whole feature or a claim that the example routes/cameras are identical. Current
merged console treatment and pencil-first order are preserved from runtime.
Native tab placement is system-owned (CT-13/T-08); its landscape capsule can cross
the map/console column boundary as it did before this change.

| State / authority | Retained simulator evidence | Result / measurements |
| --- | --- | --- |
| Ready portrait, CT-13/T-08, 309:135 map-region rule | [Ready](ipad/DCE30366-2C3F-4EC6-BB14-ACACAA4137C7.png) | Matched scoped top-edge rule: real map y0; toolbar stays below tabs. |
| Active portrait, [309:135](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=309-135) | [Portrait after explicit fit](ipad/67C3A6B4-40A0-4ED1-9A90-93ABD4DEB509.png) | Matched map/tab region; viewport834×881, top inset96. Console begins y881 as baseline. Pencil y104; 50pt toolbar controls. |
| Active landscape, [314:297](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=314-297) | [Landscape](ipad/CFEF63F1-7B0E-49FE-B49E-B87DFAD29876.png) | Matched map/tab region; viewport824×809 at y0, side rail370pt at x824. Bottom safe area remains25pt, unchanged. |
| Open native sidebar, CT-13 approved existing system pattern | [Landscape](ipad/167E4833-3140-4DEB-964D-F5D6751DA838.png), [portrait](ipad/CE06A044-46C1-447F-8AF4-677457DAF710.png) | Native adaptation retained; chart reaches top in available map column; controls remain in safe content. Camera/renderer continuity asserted through open/close and rotation. |
| Position Check, T-08 + existing unchanged pattern | [Portrait](position-portrait/D28D6DB5-9EB0-4B02-8BDC-E88633A6751B.png), [landscape](position-landscape/D822CBD4-80AE-4468-A5C1-C3E081DCCDD3.png) | Guidance/marker clear of chrome and controls; offscreen case uses one viewport setter then settles. Manual override and exact restoration pass in both orientations. |
| Other sections, CT-14 unchanged system pattern | [Flight Plans](ipad/B4C33282-CD26-42F0-8393-BE36555CA941.png) | Existing white background/native tabs remain; active Flight survives roundtrip. RootView/AppTabEnvironment untouched. |

Geometry tolerance: 1pt for tested map edges/boundaries; actual SDK viewport values
are exact in [measured viewport JSON](sdk/919FE9A2-80D7-4AC0-8311-69CC90EEFB06.json).
Portrait exclusions are toolbar `(764,104,50,296)`, lower disclosures
`(0,821,834,48)`, and system top region `(0,0,834,96)`. Landscape Position Check
adds recovery `(20,176,284,73)` alongside toolbar `(754,104,50,296)`, disclosures
`(0,749,824,48)` and top region `(0,0,824,96)`. These match safe-content positions
translated to the rendered map. Materials/legibility judged by direct side-by-side
inspection, not pixel equality. Human visual acceptance remains pending.

Expected portrait (map/tab region only), followed by the running candidate:

![Approved portrait target](../../features/cockpit-toolbar-and-map-space/assets/option-b02-ipad-portrait.png)
![Candidate portrait](ipad/67C3A6B4-40A0-4ED1-9A90-93ABD4DEB509.png)

Expected landscape (same scoped rule), followed by the running candidate:

![Approved landscape target](../../features/cockpit-toolbar-and-map-space/assets/adaptive-ipad-landscape.png)
![Candidate landscape](ipad/CFEF63F1-7B0E-49FE-B49E-B87DFAD29876.png)

## Acceptance disposition

| Issue criterion | Evidence | Disposition |
| --- | --- | --- |
| Real map under native top tabs in portrait/landscape | Paired references/captures and actual viewport above | Objective rendering verified; human visual judgment pending |
| Sidebar/rotation retain selection/navigation/Flight/timing/camera | New UI scenario: heading/Active action/timer, exact camera and renderer UUID, section roundtrip | Passed |
| Toolbar/callouts/Position Check clear of chrome | Safe control coordinates, callout bounds and inspected Position Check captures | Objective geometry verified; human visual judgment pending |
| Fits use effective viewport; no map/console overlap or added bottom gap | Measured inset included in fit padding, actual viewport/exclusions, map-bottom assertion and paired captures | Objective checks passed; human visual judgment pending |
| Other sections and phone tabs retain backgrounds/layout | Unchanged root/tab environment; Flight Plans screenshot; 3 phone regressions and live check | Automated checks passed; visual judgment pending |
| Layout/map checks and Xcode build | 10 unit checks + 7 UI scenarios, Xcode build, scope tooling | Passed |
| Human accepts paired orientations | Exact targets and final captures above | Pending John; unchecked |

No unresolved implementation or design discrepancy is asserted. No human
acceptance, merge or closure is implied by these results.

## Figma closeout

- [ ] After John's visual acceptance and PR merge to main, John/delivery follow-up
  refreshes the editable Current App **Cockpit** page for portrait/landscape,
  sidebar open/closed, and the unchanged phone context, using the accepted merged
  revision and this evidence. Approved targets remain309:135 and314:297 in
  `yvLXb8bUFBiZHqsag4hq6I`; preserve their history. The exact Current App file/page
  and queue entry are not established in this ticket's references: resolve those
  destinations at closeout, then reopen/read back updated links and clear only
  #322's matching queue entry. Pending owner acceptance/merge and destination
  resolution; no Figma write or closeout completion claimed.

### Phone preservation and live handoff

Directly inspected [phone Active](live/phone-active.png) and Flight Plans captures
from the final candidate. Map `(0,62,402,461)`, expanded console y523–791 and
native bottom tabs y791–874 retain the #321 geometry. No top underlap is applied
on phone. Leg1/19 and elapsed timer continued through the section roundtrip.
[Live capture provenance](live/provenance.json) retains paths and hashes.

Owner preview uses the final test-installed Debug app
`com.bensaidj.NavigationFlight` on AP01-iPad-11-Reference, iOS27.2, scheme
NavigationFlight. Source: this branch, base278d401 plus the implementation patch
retained in `ipad/source.patch` (no source edits after final checks).
App path:
`/Users/john/Library/Developer/CoreSimulator/Devices/07C2B017-8241-45BD-B859-E82C930C634F/data/Containers/Bundle/Application/0743912C-7434-4ECE-9CF3-6ACF92FFE83E/NavigationFlight.app`.
Launched with an isolated UUID-scoped library, real `llhz-llmz` plan, camera
telemetry, default system text size. Existing owner app/library data is preserved.
Device Hub opened at `/Applications/Xcode.app/Contents/Applications/DeviceHub.app`.
Select **AP01-iPad-11-Reference → View Screen** if its canvas is not already visible.

Try the Active cockpit:

1. Look around the floating native tabs: actual chart continues to the top edge.
2. Pan the map, open/close the sidebar, rotate landscape and return portrait.
3. Visit Flight Plans and return to Cockpit. The same Flight/timer/camera remain.
4. Tap Fit current leg to deliberately restore framing; controls and console
   stay clear of native chrome. GPS unavailable in the plain live fixture is an
   expected state; deterministic Position Check verification is retained above.

Approximate effort: exploration/contract8min, implementation/test additions7min,
verification/tool repair10min, evidence/delivery8min. The only behavior-test rerun
was the overstrict cross-orientation heading-label assertion; corrected exact
Xcode identifiers and an export orientation-argument error needed no test rerun.

Final handoff directly verified live PID39851; Ready → Start → checklist close →
Active leg1/19 with timer advancing, portrait/sidebar closed.
[Owner preview screenshot](live/ipad-preview.png) and matching hierarchy are
retained. Tool run-state metadata reports NotRun for this externally launched
process; the live hierarchy and successful interaction confirm the running app.

## Latest owner revision · portrait bottom space

John's 13:50:12 screenshot/follow-up requested a modest trim below the last console
row. The [bottom-space revision ledger](bottom-space/README.md) supersedes this
index's earlier288pt normal-portrait measurements and screenshot target for that
region only. New normal extent264pt, map905pt high on the reference iPad; other
approved regions remain unchanged. Revised candidate awaits final owner visual
acceptance, with Figma variation/current-app closeout recorded above.
