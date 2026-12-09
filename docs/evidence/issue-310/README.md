# Issue #310 — repeatable Position Check flights

## Validation scope record

- Task/revision/location: #310, branch `feature/position-check-navigation-fixtures`, synchronized main `9d58acc1837e80d4ec6a5df846bbba7dc1e1af1a`; this evidence index.
- Authority: owner implementation/delivery request, 2026-12-09; complete issue body/comments (none), native blockers (none); current AGENTS.md; approved PCMC-09–10 and fixture isolation of PCMC-11 in [product](../../features/POSITION-CHECK-MAP-CONTEXT_PLAN.md) and [technical contract](../../technical/POSITION-CHECK-MAP-CONTEXT_TECHNICAL.md#simulator-fixture-contract).
- Exceptions: none. Planning-only authorization statements are superseded for this ticket by the owner's explicit implementation request.
- Required: configuration/payload consistency, debug/simulator gating, repeating freshness/cancellation/bounded buffering, isolation/reset, normal launch preservation; Xcode build, focused unit tests, affected Routine regression; real-chart scheme launches on iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait, default system text size. Inspect legibility, control reachability, full-marker pre-check geometry, relevant Reduce Motion.
- Excluded: Larger Text (owner 2026-11-30), new screen-reader audits (owner 2026-11-26), iPhone landscape (validation matrix). Preserve current support. No new product UI or camera restoration/framing/hold/marker behavior fixes.
- Mixed historical requirements: retain default-size operational checks, defer larger-text/spoken audits; retain known legacy behavior as limitations, not fixture failures.
- Skills: navigation-flight-implement; Swift concurrency, Swift Testing, SwiftUI guidance; Figma design-to-code/SwiftUI for relationship inspection only; device-interaction for baseline capture; simulator-handoff and PR writing at delivery.
- Exact tests: `PositionCheckNavigationFixtureTests`, `PositionCheckFixtureSourceTests`, `PositionCheckStateTests`, `PositionCheckCoordinatorTests`, `AircraftLocationServiceTests`, `AviationMapPositionDisclosureTests`; Routine `testPositionCheckNavigationSchemesPortrait` and iPad-only `testPositionCheckNavigationSchemesLandscape`. Affected Routine regression: completed hold/end, signal loss, permission revocation, background/tab exit, active flight completion and disclosure/acquisition expiry. Bodies, finite-source setup, disposable launch helper, checklist helper and default-size launch policy inspected. Do not run Deferred plan.
- Unresolved owner decisions: none. Geometry constants are routine implementation choices subject to measured predicates.
- Later changes: none.

## Acceptance matrix and visual contract

| Criterion | Observable result / fixture | Verification |
| --- | --- | --- |
| Three shared schemes | Named Run configurations, no GPX, no inherited Test/Profile fixture | XML/payload checker; actual scheme launches |
| Same plan and active first leg | Original payload; Shefayim→Reading active; disclosure hidden | Decode/bootstrap tests; simulator before/active captures |
| Moving fresh GPS | 1 Hz bounded midleg shuttle indefinitely during monitoring | Injected clock/stream tests; several disclosure windows |
| Common camera / geometry | Same midpoint, zoom, track orientation, automatic ownership | Actual SDK camera and projected marker bounds before disclosure, every baseline target |
| Isolation/reset | One fresh identity across all disposable storage hooks; malformed request fails closed | Parser/storage configuration tests; relaunch |
| Runbook and sequencing | Schemes can exercise current behavior without later stories | Runbook with current defects; owner walkthrough |

Approved relationship references inspected directly with Figma MCP on 2026-12-09:
[on track 76:28](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-28),
[visible off leg 76:42](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-42),
[offscreen 76:57](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-57).
These are schematic relationship rules, not chart geometry. Native existing map bounds,
console layout, marker and hold control remain unchanged. The future 40-point aircraft
asset is not introduced by this ticket. Pre-check visibility will be measured using a
conservative 40-point marker envelope and edge margin; no geometry is inferred from
the 400×260 diagrams. Runtime measurements below validate the selected initial camera and offsets.

## Implementation and verification ledger

Candidate: synchronized main `9d58acc1837e80d4ec6a5df846bbba7dc1e1af1a` plus this branch's focused changes.
The final executable changes were in place for `/private/tmp/issue310-seed-once.xcresult`.
Later changes are evidence/runbook updates only. Gzip-compressed source patches and provenance accompany each export; decompression preserves the original patch bytes.

- Reuse: one `NavigationFlightLaunch.environment` identity feeds existing disposable stores;
  no migration, new production dependency or navigation-domain change. Debug bootstrap validates
  the canonical payload hash before storage/source creation, imports through the existing hook,
  awaits recording arm, starts through the normal recording command and collapses the checklist.
- New repeating source: 1 Hz, newest-one buffering, injected monotonic elapsed/sleep, fresh
  wall-origin timestamps, cancellation-owned producer and a bounded midleg path. Existing finite
  `PositionCheckFixtureSource` is unchanged.
- Initial camera seed is applied once on the first map attachment. Subsequent focus and map
  recreation retain their real behavior, exposing the existing restoration defect for #148.
- Xcode BuildProject passed on the final app: retained log
  `/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/F8CB605C-2A95-4C76-96DC-22097B448291/BuildProject/BuildProject-Log-20261209-233108.txt`.
- Focused domain/service selection passed **36 tests** in 6 suites in
  `/private/tmp/issue310-ipad-final.xcresult`, log `/private/tmp/issue310-ipad-final.log`.
  The fixture suite's final strengthened cross-track/hash assertions also passed in the final result below.
- Final fixture result: `/private/tmp/issue310-seed-once.xcresult`, log
  `/private/tmp/issue310-seed-once.log`. **8 fixture test cases pass on each device**;
  both iPad UI methods pass; phone portrait passes and its landscape wrapper skips before rotation,
  as required by scope. Per-device counts: iPad 10 passed; phone 9 passed, 1 intentional skip.
  The xcresult aggregate summary's top-level count differs from its per-device counts; report
  per-device results rather than treating the aggregate as a combined execution count.
- Affected Routine UI regression selection passed **6 existing methods** (plus the then-current
  fixture portrait method) in `/private/tmp/issue310-phone-final.xcresult`, log
  `/private/tmp/issue310-phone-final.log`. The later seed-once change only affects requested navigation
  fixtures; these ordinary/finite-source paths are unchanged and their passing evidence is retained.
- Release generic-simulator build passed: `/private/tmp/issue310-release.log`. `nm` type-symbol
  and executable-string checks confirm the new fixture types and scenario selector are absent.
  The general launch-environment wrapper still exists, forwarding the original environment.
- Configuration/payload checker passed for all three schemes and their exact canonical plan
  SHA-256 `87eded11437736e5efbe434b56e66e441174df29946be621f72ded8ae1069e89`.
  UI inventory/plan consistency and 14 scope-tool regression tests passed. Local paths and
  staged/unstaged `git diff --check` passed at delivery.
- All three actual Xcode shared Run schemes were installed/launched on the primary iPad and
  interacted with through the real hold/end control. Cross-device Routine tests launch the same
  selector/payload pair and verify the camera, outcomes and cold-reset behavior.

### Test/tool corrections

The first new phone test queried `On track`; the existing label is `ON TRACK`. Corrected the
query and retained the failed result `/private/tmp/issue310-phone.xcresult`; subsequent checks pass.
Xcode integration cached the old test-plan selection, so newly added methods appeared disabled;
CLI execution reads the current Routine allowlist. A repeatable Swift batch diagnostic pointed
at the unchanged `ControlledFlightRecordingStore` actor; a non-batch build passed without source
or project-setting changes. Focused CLI test invocations use `SWIFT_ENABLE_BATCH_MODE=NO`.
No application assertion or coverage was removed. The initial recording-arm race was corrected
before final evidence. Narrow fixture reruns then validated the initial-only camera seed.
Screenshot exports were recovered from original result bundles after selection/manifest corrections;
no tests were rerun to recover an export.

## Measured pre-check relationships

Actual SDK camera on every baseline: center **32.1604186363, 34.7848488063**,
zoom **10.5**, bearing **200.6960432387°**, pitch **0°**, automatic ownership.
Camera comparisons use 0.00001 numeric tolerance across scenario launches. All three use the
identical plan and active first leg. Source tests independently require cross-track distance
**greater than 1,000 m** at every second across three minutes; the visible offset is 1,500 m.

| Device / orientation | Actual map bounds, points | On Track | Off Track Visible | Offscreen |
| --- | --- | --- | --- | --- |
| iPad Pro 11-inch portrait | 834 × 790 | 60/60 full envelopes visible | 60/60 full envelopes visible | 60/60 centers outside map |
| iPad Pro 11-inch landscape | 824 × 718 | 60/60 full envelopes visible | 60/60 full envelopes visible | 60/60 centers outside map |
| iPhone 16 Pro portrait | 402 × 451 | 60/60 full envelopes visible | 60/60 full envelopes visible | 60/60 centers outside map |

The marker envelope is 40 points plus an 8-point margin on every side. Header/lower-control
occlusions are excluded. Measurements are captured once before disclosure; screenshot timestamps,
source JSON paths and result provenance are correlated in [measurement provenance](measurements/provenance.json).
Landscape classification comes from the test and screenshot orientation, not the map's aspect ratio.
The landscape cockpit's side console leaves a map narrower than the overall scene.

## Rendered comparison and owner walkthrough

Starting state for each row: select its shared scheme, Run, wait for GPS Ready. The active
Shefayim→Reading leg and collapsed checklist are already installed. Hold **1.1 seconds** under
current behavior, release, then tap to end. Stop/Run resets to a fresh flight. The UI tests also
identify a waypoint, cold relaunch, and verify the initial unidentified/undisclosed active flight.

The implementing agent retrieved the exact three Figma node renders and directly inspected all
27 final app screenshots. Fixture spatial relationships are verified by numeric projection and
actual ON TRACK / recovery / outside-range outcomes. Full proposed behavior/style is **not
claimed matched**: the existing camera still fits during disclosure and refits on exit, the hold
still uses one second, and the existing black marker remains. Those changes belong to later stories.
Default-size control text is legible, controls remain reachable, endpoint labels fit the initial
chart, and no new clipping/overlap was observed. Human visual/product acceptance remains pending.

| Layout / scenario and exact relationship authority | Before | Active | Ended |
| --- | --- | --- | --- |
| iPad portrait, [on-track](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-28) | [Before](final-ipad-portrait/06F3B89A-B76B-404A-BBFD-348A68E349B5.png) | [Active](final-ipad-portrait/DFBEECD1-FC3C-475D-BEAF-6897BA0F9BB4.png) | [Ended](final-ipad-portrait/63DAC990-E943-455A-80EB-220FCD0D8D99.png) |
| iPad portrait, [off-track-visible](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-42) | [Before](final-ipad-portrait/C41711C6-A325-40E7-A950-B401B162DD54.png) | [Active](final-ipad-portrait/EE421DE7-F22C-44C5-8C67-FA60A26E9B67.png) | [Ended](final-ipad-portrait/A5B61F86-6353-46B0-82E3-BB39AF46FB40.png) |
| iPad portrait, [offscreen](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-57) | [Before](final-ipad-portrait/7320F3E5-7E76-4BB2-9AB1-2B510980DC89.png) | [Active](final-ipad-portrait/3627FB4E-0FF0-472A-8405-66F3D9EB4C9A.png) | [Ended](final-ipad-portrait/741FE5DD-5557-47AD-9F88-DCC8AE2C02A5.png) |
| iPad landscape, [on-track](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-28) | [Before](final-ipad-landscape/659503EC-7FDC-48A4-A9A9-161C4AB8D49C.png) | [Active](final-ipad-landscape/2DA2FEBC-4689-45A6-B070-B67B50ED6BF7.png) | [Ended](final-ipad-landscape/3C1C9B20-E1BF-4D93-B5B1-077D75698365.png) |
| iPad landscape, [off-track-visible](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-42) | [Before](final-ipad-landscape/0135AD66-5A8F-4C44-8730-DD165893E63B.png) | [Active](final-ipad-landscape/3706C2AE-1414-4190-8399-2956F91099BD.png) | [Ended](final-ipad-landscape/134C70A1-F1E7-43F9-A755-DADFA6D6BA9D.png) |
| iPad landscape, [offscreen](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-57) | [Before](final-ipad-landscape/531C40D4-54E1-4EBB-88BB-C9865B8680B2.png) | [Active](final-ipad-landscape/EFC6914F-EF75-44D0-A63A-9BC9684F1251.png) | [Ended](final-ipad-landscape/9B5E00DB-1797-413B-BC6F-76C9240D4ACF.png) |
| iPhone portrait, [on-track](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-28) | [Before](final-phone/39B6B090-3AB9-4E7C-B7D3-4C9691134E0C.png) | [Active](final-phone/76208946-9362-43AC-8A8D-68D9DA2D598B.png) | [Ended](final-phone/AA1BB53A-1036-4254-852B-FBD793192C6B.png) |
| iPhone portrait, [off-track-visible](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-42) | [Before](final-phone/B8D596F5-25CD-4F82-9BF4-4E914E2C085F.png) | [Active](final-phone/EDABA4FE-15D1-44E0-812C-3B5AD5AFCFBE.png) | [Ended](final-phone/2B76EC2B-0491-45F4-AD25-2AC5BDC61933.png) |
| iPhone portrait, [offscreen](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-57) | [Before](final-phone/E85A1D8C-210D-43E3-BEA0-2163B68B510E.png) | [Active](final-phone/734F1100-7D2C-480A-9E21-2DE58A63FF01.png) | [Ended](final-phone/B4FA493C-7122-4AED-834D-40C8940A2B7F.png) |

## Acceptance disposition

| Issue criterion | Evidence and result | Human gate |
| --- | --- | --- |
| Three named shared schemes | XML/payload checker; actual Run launches; no GPX; Test/Profile isolation — passed | Owner can select each scheme |
| Unchanged plan, active first leg, no walkthrough, initially hidden | Exact payload hash/decode; all baseline before screenshots and UI assertions — passed | Product acceptance pending |
| Fresh repeatable 1 Hz moving GPS | 181-second geometry/freshness assertions, 75-event stream/cancellation test, 100-event bounded-buffer test, runtime repeated holds — passed | None for deterministic assertions |
| Same initial camera, >1 km and full-marker predicates, On track | SDK telemetry plus all layout projections; independent cross-track assertions; actual ON TRACK — passed | Visual/usability acceptance pending |
| Fresh isolated reset, ordinary/Release unchanged, malformed fail-closed | Identity/hash/conflict parser tests; real cold-reset identified-state test; existing storage hooks; ordinary UI regression; Release build/exclusion checks — passed | Product acceptance pending |
| Runbook and fixture-first sequencing, known defects recorded | [Runbook](../../technical/POSITION-CHECK-FIXTURE-RUNBOOK.md), README link, focused scope above — passed | Documentation/product acceptance pending |

No issue checkbox or human approval is inferred from these agent-produced passes. #310 remains
open for owner acceptance; #148 and later behavior stories remain separate.

## Handoff

Primary preview: AP01-iPad-11-Reference (iPad Pro 11-inch, iOS 27.2), portrait,
**NavigationFlight — Position Check On Track**, Debug. Worktree is this repository and branch.
The live candidate is left in Cockpit for owner interaction. Select Off Track Visible or
Offscreen and Run to compare; each new launch resets its isolated state. Current one-second
hold and legacy fitting/restoration are expected until their behavior tickets land.

### Reduce Motion and live preview

The final actual On Track scheme passed a system Reduce Motion check on the primary iPad:
[initial OFF](handoff/motion-before.png), [system ON](handoff/motion-on.png),
[active ON TRACK/countdown](handoff/motion-active.png), [tap-end Ready](handoff/motion-ended.png).
Recording, heading 196°, ETA 04:17, active leg 1/25 and collapsed checklist were retained;
the leg timer advanced normally. Reduce Motion was restored OFF, its initial state.
The app and simulator were left running in the [owner-ready cockpit](handoff/owner-ready.png).
[Capture provenance](handoff/provenance.json) retains exact source paths and hashes.

Approximate active effort: exploration/authority 6 minutes; implementation 8 minutes;
test/tool repair 5 minutes; verification/direct comparison 12 minutes; delivery 4 minutes.
The label-query error and cached test-plan/toolchain issues caused avoidable iteration;
fixture reruns after the startup/initial-seed corrections were required by changed behavior.
Original result bundles were reused for every screenshot export correction.
