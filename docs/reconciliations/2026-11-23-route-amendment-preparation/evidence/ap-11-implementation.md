# AP-11 · Arm a ready amendment

Issue [#235](https://github.com/johnbenz13/NavigationFlight/issues/235), branch
`feature/arm-ready-amendment`, base `a6f8f72`. Human acceptance and merge remain
separate owner decisions.

## Acceptance matrix and visual contract

G04/G01 and the shared preparation contract govern behavior. D03-A
[29:883](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=29-883),
D03-D [29:1167](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=29-1167)
and D03-E [29:1238](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=29-1238)
govern geometry; F10 [13:806](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=13-806)
governs arming/failure content; F07
[13:639](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=13-639)
governs Ready/Armed pencil status. These references were retrieved with design
context and directly inspected before source edits.

Retain shared 288 pt portrait console, 370 pt landscape rail, 278 pt compact
console and their existing safe-area/text-size adjustments. Insets: 20 pt regular,
16 pt compact/rail. Timing and actions stay fixed; content scrolls. Ready uses a
trailing native prominent capsule Arm action, explanatory semantic caption text,
44 pt minimum touch targets; native control geometry and system text styles adapt.
Arming uses native progress and disables competing changes; failure uses a bold
heading, preserved-route explanation and native bordered Retry arming. Armed uses
the existing grey play badge and regular Cockpit. No illustrative map assets are
introduced; existing dynamic map/SF Symbols remain authoritative per shared contract.

| Criterion / state | Observable result / next interaction | Fixture and verification | Authority / status |
| --- | --- | --- | --- |
| 1 · Incomplete / Ready | Forward eligible route and every usable heading/time required; explain missing reason; Arm after correction | Manual/Assisted readiness matrix, stale/partial/capped duration; fixture A UI | G04, D03-A/D/E; objective checks passed; human visual acceptance pending |
| 2 · Open / save / close / Armed inspection | No operational effect before explicit Arm; no Validate or Start now | Workspace regression and pending inspection UI | G01/G04, F07; objective checks passed; human visual acceptance pending |
| 3 · Scheduled mid-leg | Shortened destination, unchanged timer origin; both progression policies | Domain/recording tests and UI timer continuity | G04, existing operational contract; objective checks passed; human visual acceptance pending |
| 4 · Arming / success | Guard changes, preserve original until durable success; Cockpit + Armed afterward | A success and C delayed failure/retry UI | F10 13:930 + F07 13:712; objective checks passed; human visual acceptance pending |
| 5 · Pre-write / uncertain outcome | Draft and last committed route preserved; Retry uses same operation, one event | Injected store failures, recovery; C UI | G04/F10; objective checks passed; human visual acceptance pending |
| 6 · Cleanup / cold recovery | Accepted draft cannot return unarmed; durable pending recovery wins | Failed cleanup and journal fence tests; cold UI | G05/F10 13:941; objective checks passed; human visual acceptance pending |

Primary comparison: iPad 834×1194 portrait, then 1194×834 landscape and iPhone
402×874 portrait plus another supported compact width. Supported iPad Larger Text,
VoiceOver for changed controls, Reduce Motion, legibility and touch targets remain
required. Small-phone maximum accessibility layout and iPhone landscape remain
owner-excluded. D05.2's later approved 59:59 new-entry cap and preserved accepted
durations supersede the historical 60:00 wording. Flying controls, immediate
departure, Reach/Start semantics, regular Cockpit beyond pencil/status and journal
format changes are excluded.

## Verification ledger

| Revision / inputs | Check | Result / retained artifact |
| --- | --- | --- |
| Base a6f8f72 | Clean tree, blockers #227/#233/#234 closed via PRs #240/#251/#252 merged to main; merge ancestry; main synchronized | Passed; dedicated branch created |
| Base a6f8f72 / disposable A / UIEvidence-iPad | Before-edit rendered comparison | Directly inspected; timing 794×60 at x20, shared console; disabled Arm reported 138×32. [Baseline screenshot](../assets/ap-11/baseline/screenshot.png), base a6f8f72, disposable A, M5 834×1210, before source edits |
| WIP / UIEvidence-iPad / 20:56:16 result | First focused run: 24 executions | 21 passed, 3 failed: missing-return fixture command was inapplicable (2 modes); Arm target 42 pt. Scheduled progression, pre-write and uncertain retry, recovery precedence passed |
| WIP / UIEvidence-iPad / 20:58:33 result | Corrected Arm/retry UI and selected readiness test | UI passed both policies, saving/failure, explicit Arm, timer 07:22, pending inspection and cold recovery. Tool reran only one parameter case; not counted as a full matrix pass. Seven original-result screenshots exported to `/private/tmp/ap11-ipad-m5` and Ready/Arming/failure/Armed directly inspected |
| Stable domain / reference iPad / `/private/tmp/ap11-domain.xcresult` | `xcodebuild test-without-building` with only NavigationFlightTests, FlightRecoveryCoordinatorTests, AmendmentDraftPersistenceTests, RouteAmendmentEstimateTests | **236 tests / 385 executions passed**, zero failures/skips. Console confirms all 16 new readiness cases. Log `/private/tmp/ap11-domain.log`; original result retained |
| Final F10 view treatment / reference iPad | Xcode BuildProject(buildForTesting: true) | Passed; `BuildProject-Log-20261128-210442.txt`. Changed console diagnostics zero |

The 20:58 UI screenshots exposed the old red failure card/duplicate summary;
these were removed to follow F10 before broad visual verification. That run's
Ready/Armed, timing and recovery assertions remain valid; its failure appearance
is superseded. The M5 screen is 834×1210 and is supplemental coverage; exact
834×1194 reference comparison uses `AP01-iPad-11-Reference`.

## Effort and reruns

Approximate active wall time: authority/baseline 10 min; implementation and focused fixes 12 min; verification/evidence 25 min; delivery 5 min. Phases overlap; owner wait is excluded. Avoidable reruns/tool repairs account for about 6–8 min within those estimates.
Initial dirty-tree preflight stopped as required; owner cleaned it. No tests rerun
for that gate. Figma tools appeared after resource discovery; no installation needed.

Avoidable iterations so far: truncated base64 fixture launch (recovered before
source edits); test-only compile mistakes (screenshot signature, switch-expression
placement and optional route unwrap); inapplicable missing-return fixture intent;
42 pt Arm target; delayed removal of legacy failure styling after early render.
One diagnostics request timed out on the large unit-test file; full build passed.
Simulator shell access required escalation. Evidence export hit the known report
cache permission error, then a mistaken orientation selector; both recovered from
the original result with **no test rerun**. The Xcode test tool retained a single
parameter case on repeat; the full relevant-suite CLI run verified the matrix.


## Final verification and comparison

| Candidate / coverage | Result | Evidence |
| --- | --- | --- |
| Final application + test host | BuildProject for testing passed (21:26:58); final `xcodebuild test` NavigationFlightTests **161 tests passed**, including all **18 readiness cases** | `/private/tmp/ap11-readiness-host-final.xcresult`, matching `.log`; Xcode BuildProject log `BuildProject-Log-20261128-212658.txt` |
| iPad 834×1194, 1194×834, maximum supported Larger Text, actual VoiceOver | **4 UI tests passed**: Arm/retry, landscape, Larger Text, VoiceOver | Original `Test-NavigationFlight-2026.11.28_21-11-56-+0200.xcresult`; exported PNGs/provenance below and actual speech transcripts in [voiceover](../assets/ap-11/voiceover/) |
| Stable regression checks | Future shortened-leg/cold recovery, workspace toggle and Manual Armed lifecycle passed; reused after save-panel leading-alignment-only fix | Original 21:05:17 Xcode result; no affected operational code changed afterward |
| iPhone Pro 402×874 | **2 UI tests passed**: Arm/retry and compact Larger Text future/recovery | `/private/tmp/ap11-iphone-pro.xcresult` |
| Additional compact 390×844 | **1 UI test passed**: Arm/retry | `/private/tmp/ap11-compact.xcresult` |
| Final source, live iPad, Reduce Motion ON | Ready → Arming → injected failure → Retry → Armed passed; original OFF restored; timer 07:22 throughout | [Ready](../assets/ap-11/reduce-motion/ready-screenshot.png), [Arming](../assets/ap-11/reduce-motion/arming-screenshot.png), [failure](../assets/ap-11/reduce-motion/failure-screenshot.png), [Armed](../assets/ap-11/reduce-motion/armed-screenshot.png), [restored](../assets/ap-11/reduce-motion/restored-screenshot.png) and retained hierarchies |

All four changed rendered states in each row below were directly inspected against the exact authorities named above. Ready layout/action follows D03-A/D/E respectively, saving/failure follows F10 13:930/13:940, Armed pencil follows F07 13:712. This is an agent comparison; owner visual judgment remains unchecked.

| Device / authority | Ready | Arming | Failure | Armed |
| --- | --- | --- | --- | --- |
| iPad portrait / D03-A | [PNG](../assets/ap-11/ipad-portrait/5C1F937F-8C10-4D26-BE82-2A27471FD861.png) | [PNG](../assets/ap-11/ipad-portrait/D46AE2A4-D818-47B9-93A4-B3F23BA82B45.png) | [PNG](../assets/ap-11/ipad-portrait/5D12BAB8-1108-40E8-B82B-C121704C4E0A.png) | [PNG](../assets/ap-11/ipad-portrait/BC9C7D6B-B6D5-47D5-A9A2-329055145C19.png) |
| iPad landscape / D03-D | [PNG](../assets/ap-11/ipad-landscape/568FEEB0-83B0-47F2-91F6-224EFA90F8D2.png) | [PNG](../assets/ap-11/ipad-landscape/C89616EA-F7C4-4B75-88C4-CEA12E874556.png) | [PNG](../assets/ap-11/ipad-landscape/4772AB69-7F75-46F6-A5D4-FCB17BB0FD85.png) | [PNG](../assets/ap-11/ipad-landscape/245955FA-A681-46B8-84FD-2FA3AA37C816.png) |
| iPad Larger Text / adaptive D03-A | [PNG](../assets/ap-11/ipad-larger-text/5C8D40CE-A949-4FD4-B93F-1885AFB8D70D.png) | [PNG](../assets/ap-11/ipad-larger-text/F92BD1AD-5550-4506-A1C6-B506D4D34190.png) | [PNG](../assets/ap-11/ipad-larger-text/15F62C9C-ACE3-42E0-B2D1-45D561833686.png) | [PNG](../assets/ap-11/ipad-larger-text/6CC0751B-92CD-4D73-AF91-F9359F37BA4F.png) |
| iPhone Pro / D03-E | [PNG](../assets/ap-11/iphone-pro/C3AB825C-EC3A-47F1-AFF5-19420D2106F3.png) | [PNG](../assets/ap-11/iphone-pro/F13DF05B-774B-481C-AA71-7E9B838FC592.png) | [PNG](../assets/ap-11/iphone-pro/FB13DE5B-7245-49F6-AC59-0B8221C99A1B.png) | [PNG](../assets/ap-11/iphone-pro/7C6BF393-6277-4FDC-A05B-A647B3325BFD.png) |
| 390pt compact / adaptive D03-E | [PNG](../assets/ap-11/compact/489CE0C3-FD4B-4048-9A97-A6C47C15BF9B.png) | [PNG](../assets/ap-11/compact/07A5C2A6-53AE-4741-9EC7-65E9C3D01AB3.png) | [PNG](../assets/ap-11/compact/13D975BA-FA30-422D-93E9-CBB77EC7F2F0.png) | [PNG](../assets/ap-11/compact/B7C55B59-11AC-4670-A989-222D6E4EB083.png) |

Native measured targets: Arm 146×44 pt; Retry 121.5×44 pt; Keep editing 113.5×44 pt. Fixed timing strip 794×60 at x20; elapsed 07:22, planned 04:17. Shared fixture A/C uses actual route leg 1, departure 46%, replacement values 087°/03:20, 176°/02:15, 024°/04:10. Figma's illustrative leg names/times are not fixture assertions. The scrolling third row is partially clipped at the footer boundary as established by the console design.

The final UI result binary preceded the final optional-cue missing-reason refinement; valid-route and saving/Armed paths are unchanged. Final build, all 18 readiness cases and live motion flow cover final application source. Each export retains original-result provenance and an export-time source patch archive, which is not a claim that export-time source equals the earlier test binary. No new UI run was required for that pure readiness-message branch.

Remaining limitations: owner product/visual acceptance is pending for the mixed criteria above. Existing map-label overlap and maximum-text regular Cockpit header/legend/over-planned-strip clipping are visible in captures and outside this ticket's regular-Cockpit exclusion; changed Arm/retry controls remain readable and reachable. Immediate departure, flying controls and AP-12 management redesign remain excluded. No full unrelated test-suite run is claimed.

Additional tooling iterations: final CLI method selector matched zero tests (not counted); preview's normal app build removed the embedded unit bundle, so the affected suite was rebuilt with `xcodebuild test` and passed. Save-panel alignment was corrected after rendered inspection, then the required four iPad UI checks were rerun. Phone and compact checks ran once on the stable view. Successful domain/recovery checks were reused.

Live handoff: Device Hub is open. Select `AP01-iPad-11-Reference` (View Screen if offered); the final candidate from `00594bf` is running **Ready**, with enabled Arm. Tap **Arm amendment** to try the durable transition. Disposable library `AP11-owner-ready-20261128`; Reduce Motion is OFF. [Current handoff capture](../assets/ap-11/owner-handoff/screenshot.png), hierarchy and candidate/app-path provenance retained. Process PID 48229 verified after releasing the nonworkspace interaction session. The earlier debug session ended its tracked app; relaunch without fixture inputs showed the default empty library, so the owner preview was relaunched with the complete shared A fixture. No source change or test rerun resulted. Human acceptance, merge and issue closure remain outstanding.
