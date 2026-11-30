# Issue 262 acceptance and verification ledger

**Implementation ready for human visual approval.** Approved baseline: [6994429](https://github.com/johnbenz13/NavigationFlight/commit/6994429), [issue 262](https://github.com/johnbenz13/NavigationFlight/issues/262). Owner approved draft02 / Iteration02. Only the Cockpit button region and required Settings addition change, plus the owner-approved Revision 03 iPhone-only 48-point map/console boundary correction. Default system text size only; no Larger Text or screen-reader acceptance gate. Existing runtime scaling is preserved.

| Criterion / state | Exact Figma authority | Retained screenshot / fixture | Result |
| --- | --- | --- | --- |
| Ready / Manual handoff | [125:28](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-28) | [after-real-ipad/262 real ready](after-real-ipad/544F670F-1797-41CC-9C8D-E62080641E99.png); [after-real-iphone/262 real ready](revision03-iphone/D0074874-7DF1-464C-AEBC-A0B630FB33B5.png); [ipad-manual/262 manual successor ready](ipad-manual/630C63BD-AFCA-41B9-8C6E-1AF6D4EC216D.png) | Matched button rule; Start only. Plan load/inspection remains untimed. |
| Sequential before identification | [125:44](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-44) | [after-real-ipad/262 real sequential portrait](after-real-ipad/3448E98D-5B3D-4B64-8037-5FF9250DE586.png); [after-real-ipad/262 real sequential landscape](after-real-ipad/87A34BDF-0438-4782-BF01-96923B4AAA1A.png); [after-real-iphone/262 real sequential portrait](revision03-iphone/21F0DAFB-FECE-4266-A544-2A81BFFD12A9.png) | Matched; one Eye action, no direct-reach shortcut. |
| Sequential after identification | [125:66](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-66) | [after-real-ipad/262 real identified](after-real-ipad/F196758D-98EF-4C02-9796-E1C206D9EF0B.png); [after-real-iphone/262 real identified](revision03-iphone/54715E40-F2A5-4E7F-9572-8058C58F162A.png); [ipad-landscape-final/262 real identified landscape](ipad-landscape-final/AEA170E4-289B-4756-AC89-7D47453C9017.png) | Matched native reached treatment; identification leaves active timing intact. |
| Reached only | [125:89](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-89) | [iphone-modes/262 reached only](revision03-iphone/61EE33DC-C829-40A0-8C27-367C151EAA2F.png); [ipad-landscape-final/262 real reached only landscape](ipad-landscape-final/100C70C2-87A2-411F-8F29-3C871B2BA2E6.png) | Matched; direct report, no fabricated identification; Undo/switch-back test proves genuine state. |
| Amendment departure X, both modes | [125:44](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-44), [125:66](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-66), [125:89](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-89) | [ipad-departure/262 departure sequential](ipad-departure/2E69A894-916D-4044-A063-F6879075FC43.png); [ipad-departure-identified/262 departure identified](ipad-departure-identified/7E7E8166-77A0-4217-A9B8-1F93D4EA88AF.png); [iphone-departure/262 departure reached only](revision03-departure-direct/A21FD226-44AE-4508-A69F-B307D7FD8C58.png) | Matched context labels and genuine identification notice. Both flows activate the replacement; original-destination management/Undo regression passes. |
| Settings summary / selector | [126:336](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-336), [126:421](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-421), [126:472](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-472), [129:242](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=129-242) | [ipad-settings-final/262 Settings](ipad-settings-final/FD5B277F-F974-4021-9C72-DCF72E4A7BC1.png); [ipad-settings-final/262 selector default](ipad-settings-final/797A9838-F2C0-4FC9-8344-5C5C86A8616D.png); [ipad-settings-final/262 selector reached only](ipad-settings-final/EF49EC6E-B7DD-4448-923A-8B5A625E32C5.png); [iphone-settings/262 Settings](iphone-settings/95B3D1C8-BDDE-461A-981F-D0088FB3D31B.png); [iphone-settings/262 selector reached only](iphone-settings/C82E5DA0-DEAA-4CBA-A362-3499E54EFB2D.png) | Matched content and native reuse rules. Exclusive saved choice, immediate effect, device relaunch verified. |
| Save failure / Retry / Dismiss / supersession | [126:524](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-524) | [ipad-settings-final/262 save failure](ipad-settings-final/7715813C-EA20-4AD6-B526-E094B8C91B37.png); [iphone-settings/262 save failure](iphone-settings/A3E0069A-9CE8-473A-BAEF-1EF1F3E29D68.png) | Matched old effective checkmark and named attempt. Unit ordering/fallback and UI retry/dismiss pass; subsequent choice succeeds. |
| Busy Start guard | [125:111](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-111) | [ipad-busy/262 start busy](ipad-busy/DA598DA7-AE85-4476-BA05-33891D920D96.png) | Matched native disabled control. Real store install delayed by DEBUG fixture; Start disabled until saved. |
| Completion / Undo / recovery | [125:127](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-127) | [ipad-completed/262 completed preference change](ipad-completed/32A02058-DE1E-4ED1-91B2-60D7A5BC0E7C.png); [iphone-modes/262 completion undo](iphone-modes/BE17B0D6-52B3-40E6-9E38-38107198CCD2.png) | Matched explicit unchanged-surface rule; saved mode and actual observations govern restored action; completed targets remain completed. |
| Surrounding geometry / touch usability | [130:204](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=130-204) | before-real-ipad/geometry.json ↔ after-real-ipad/geometry.json; before-real-iphone/geometry.json ↔ after-real-iphone/geometry.json | iPad: exact equality for every exposed map/instrument frame. iPhone: Revision 03 adds exactly 48pt to active/unidentified map height and console origins; instrument sizes unchanged. Ready/mode/identification map frames are equal. Final landscape mode switch preserves map and Position Check frames; primary target ≥44 points. Native semantic colors/Reduce Motion behavior retained; no added animation. |
| Human product / visual runtime acceptance | [130:204](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=130-204) | All linked screenshots inspected by implementer | **Awaiting John.** Agent comparison does not approve or complete the issue. |

## Revision 03 compact acceptance trace

Owner approved the iPhone-only exception on 2026-11-30 after reviewing PR #263.
Exact authority: **Revision 03 · iPhone reclaimed report space** in
[Figma 130:204](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=130-204),
retrieved and inspected before editing. Existing [125:89](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-89)
was retrieved with its screenshot to confirm unchanged native action-treatment reuse.
The pre-edit active screenshot above was inspected. Old iPhone geometry rows above
are superseded by the Revision 03 results below; iPad evidence
and unaffected Settings/domain results remain valid.

| Criterion / affected state | Fixture and observable result | Verification / evidence |
| --- | --- | --- |
| Reclaimed space: Ready, sequential before/after identification, reached-only | Real llhz-llmz, iPhone16Pro portrait, default text; map 451pt instead of 403pt active/unidentified; heading y542 instead of y494; Ready/identified boundary stable | Updated real-plan UI capture asserts Ready/active, mode switch and identification map equality; inspect full-screen captures and geometry |
| Controls remain usable | Same fixture; current sizes/treatment, primary action and Position Check visible/hittable; no secondary action | UI assertions and rendered comparison |
| Amendment departure X, direct and genuine identification | Shared pending-management fixture; notice and next allowed reach fit compact console; direct reach activates replacement | Reuse both departure UI flows, inspect retained images |
| Map-callout dismiss region | Backdrop uses resulting console extent; map remains interactive | Source comparison and live device interaction |
| iPad unchanged | Final source retains the extension for every non-phone compact window; regular reserved row retained | Reuse passing iPad screenshots and checks; focused layout policy tests |
| Human runtime approval | All current captures available | Pending John; implementation approval is separate |

## Verification ledger

All result names below refer to original bundles under `/Users/john/Library/Developer/Xcode/DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Logs/Test/`, with prefix `Test-NavigationFlight-2026.11.30_` and suffix `-+0200.xcresult`. Export folders retain exact paths, device metadata, hashes and original manifests.

| Check / result time | Result | Coverage / reuse |
| --- | --- | --- |
| Main/readiness preflight | Passed | Synced 8989883; no blockers/implementing PR; dedicated feature branch |
| Initial build 18:08:38 | Passed | App and test targets; no errors |
| Settings 18:10:13 | **29/29 passed** | Persistence, projection, invalid independent fallback, write failure/dismiss/supersession; unrelated preferences preserved |
| Focused iPad 18:12:44 | **2/2 passed** | Live mode switching, identification, recovery, Undo; preference retry and persisted value |
| Clean baseline 18:15:46 / 18:16:46 | **1/1 each passed** | Same real-plan fixture on iPad (both orientations) and iPhone Pro |
| iPhone 18:17:50 | **2 passed, 3 failed** | Layout and sequential amendment retained; tab-helper diagnosis below |
| Repaired iPhone 18:21:20 | **4/4 passed** | Modes/recovery/Undo, save failure/retry/persistence, direct amendment departure, dismiss/later choice |
| Broad iPad 18:25:36 | **393 passed, 2 failed** | 9 UI checks passed; landscape height and transient recovery-status expectation diagnosed below |
| Base recovery diagnosis 18:32:02 / 18:32:59 | **1/1 and 385/385 passed** | Exact base app/test source; isolated and broad domain/recording selection |
| Final candidate 18:33:46 | **388/388 passed** | Same 385 domain/recording checks, corrected landscape geometry, sequential X with genuine notice, existing checklist Settings regression |
| Final iPad Settings 18:36:39 | **1/1 passed** | Fresh renders after primary explanatory text treatment; selector, retry, persistence and Undo |
| Final BuildProject 18:36:15 | **Passed, zero errors** | Including test targets; 0.873 seconds incremental |
| Production diagnostics / local links / diff | Passed | Zero diagnostics in changed production views; 99 local links checked including final evidence links; git diff --check |

Final valid coverage: **414 deterministic checks** (29 Settings + 385 domain/recording), and **20 unique device/UI cases** across iPad Pro 11-inch iOS 27.2 portrait/landscape and iPhone 16 Pro iOS 27.2 portrait. Passing checks are reused where their inputs and rendered branch remain unchanged. No claim that the complete repository test suite ran. One initial transient recovery assertion remains in the retained history; it passed on base and in the final full candidate selection without a recording-code change.

## Reproduction and comparison contract

Normal visual fixture: `fixtures/FlightRecords/llhz-llmz/flight-plan.fplnav`, first leg שפיים → רידינג, heading 196°, ETA 04:17, 800 ft. UUID-scoped library and default system text size. `testDestinationReportingRealPlanLayoutEvidence` uses the shared launch, sidebar, checklist-close and full-screen capture helpers.

Clean before captures reconstruct `CockpitView.swift` from base 8989883, with only an unused defaulted `destinationReporting` initializer property for compatibility with the new injection. The old renderer was used only during the two baseline runs, then the implementation was restored. Each export includes its source patch and original-result provenance. The initial overlay capture is superseded by `before-real-ipad` / `before-real-iphone` for comparison.

Amendment fixture: shared `launchPendingAmendmentForManagement`, crossing plan derived from llhz-llib-via-jerusalem. Captured departure is operational leg index 0, fraction **0.46**; rejoin is leg index 1, fraction **1.0**. The fixture replacement waypoints are Point 1 and Point 2. The shortened leg goes Kadima → Departure point; the replacement begins Departure point → Point 1 (087°, 03:20). Reaching X starts that replacement, rather than reporting the bypassed original arrival. Original-destination management is checked separately through the existing pending-management regression.

Historical Iteration 02 geometry contract (superseded on iPhone by Revision 03): preserve the current renderer, with **0-point tolerance** for matching map/instrument frames. Before iPhone Pro active-unidentified map `(0,62,402,403)` and heading `(12,494,106,47)` equal the implementation exactly; timer, ETA and altitude frames also match exactly in retained `geometry.json`. Text-dependent widths and live timer text are not a pixel-equality claim. Position Check is not exposed under the initially requested generic identifier in those geometry attachments; its actual control identifier and direct screenshots are used for the landscape switch check.

Visual contract: existing native report controls retain their typography, symbols, radii and colors. Identification uses the existing light-blue Eye treatment for ordinary destinations; amendment departure retains its blue context-specific action. Reached reuses the existing blue/checkmark treatment. On iPad the removed secondary control leaves its previous footprint. Revision 03 removes that obsolete footprint on iPhone, giving 48 points to the map. Settings uses semantic grouped backgrounds, existing SettingsActionLabel, 14-point rounded cards, 16-point horizontal card insets, 82-point selector targets, and 16-point inter-option spacing. The compact selector content is 354 points (402 minus two 24-point margins). Native navigation shell and existing orientation layouts remain authoritative; Figma excerpts are not full-screen replacement layouts.

## Diagnosis and reused checks

- Initial focused run: settings 29/29 passed; two UI failures. Settings retry exposed an existing `nil == nil` request-ID handler that popped the chooser. Require a real pending request before popping. The repeated-selection fixture also assumed More always opened at its root; it now reuses the open chooser.
- Focused rerun: both UI tests passed. Reused these passing checks rather than rerunning the settings unit suite.
- First iPhone run: real-plan rendering and sequential amendment passed; three tests stopped at the shared Cockpit-tab helper because the compact system tab omitted its custom identifier. Added a label fallback. Rerun passed four tests, including the additional dismiss check. No product assertion was removed.
- One export requested an attachment after the failed test had already stopped. Corrected the selection and recovered the same original result, without a test rerun.
- Xcode briefly rejected newly added test identifiers before indexing completed. Refreshing diagnostics/test discovery resolved this; those rejections did not execute tests.
- Avoidable extra work: the initial stale checklist-close capture and compact-tab fixture assumption caused clean baseline captures and one compact rerun. Application retry failure required a real fix. All later exports reuse original bundles.

Current source diagnostics: modified production files have zero diagnostics. The UI test file retains two pre-existing unused-local warnings (console/plot); these are unrelated to this change.

Further diagnosis: the broad candidate run (18:25:36) passed 393/395 checks. Its landscape test caught a 21-point shift caused by the side rail centering a shorter report group. The reached-only/unidentified branch now retains the original primary height, 2-point stack spacing and reserved secondary footprint; genuine identified states keep their existing treatment. The same run had one transient `.gpsResumed` expectation in unchanged recovery code. Restoring all tracked app/test Swift files to base 8989883 (new cached Xcode inputs were empty placeholders) passed that test alone and the full 385-check domain/recording selection. No recording code was changed. The baseline diagnostic first encountered Xcode's cached missing-input error; empty source placeholders corrected the build input issue. Candidate source was then fully restored. The final candidate result below determines delivery status; the initial failure remains retained rather than erased.

Evidence exports record source at export time. Some exports occurred after the landscape correction or additional capture-only test edits; those earlier passing screenshots do not exercise the corrected reached-only landscape branch. Its final dedicated result and screenshots cover that change. Production source hashes are retained in `source-hashes.json`.

## Live handoff and limits

Candidate installed from the verified Debug simulator app in this checkout; production source fingerprints are in `source-hashes.json`. Device **UIEvidence-iPad**, UDID `0F915431-D1D4-4A72-A07C-19BF5914ABD6`, iPad Pro 11-inch M5 / iOS 27.2. Bundle `com.bensaidj.NavigationFlight`; launch process 86731. Device Hub opened; select UIEvidence-iPad and View Screen if it is not already selected. A disposable `handoff-262-20261130` library loads the approved real plan. Existing owner data is preserved. The running ready screen was inspected in `handoff.png`; it retains the device's existing constrained window and has a reachable Start leg action. Use More → Settings → Destination reporting to switch modes, then Cockpit → Start leg. Leave this preview available for the owner.

The live handoff screenshot uses `xcrun simctl io <UDID> screenshot`; it verifies the process/window, not a new baseline comparison. Native navigation bars and live recording/GPS status can differ between captures. The full-screen test captures are the comparison evidence. Light appearance was rendered; existing semantic dark colors and Reduce Motion handling were preserved by source review. No new appearance or motion behavior is introduced. Larger Text, screen-reader audit and iPhone landscape are explicitly excluded by the approved scope.

Human runtime visual/product acceptance, merge and issue closure remain pending. No unresolved feature test failure or known new product discrepancy remains. The initial transient recovery-status assertion was not reproduced on base or in the final candidate selection; its precise timing cause was not established.

Approximate active effort through delivery: authority/exploration 5 minutes; implementation 7 minutes; fixture/tool repair and diagnosis 7 minutes; verification/rendered comparison 17 minutes; delivery/evidence 6 minutes. About 3 minutes were avoidable fixture/capture reruns (stale checklist helper, compact tab fallback, late capture additions). Application geometry/retry fixes and baseline diagnosis were necessary verification work. Owner approval waiting is excluded.

Exported `source.patch` files are preserved byte-for-byte as deterministic `source.patch.gz` archives. `source-patch-hashes.json` records SHA-256 of each decompressed original. This packaging avoids treating intentional diff-context spaces as source whitespace errors; screenshots and original export manifests are unchanged.

## Revision 03 results — iPhone reclaimed space

Same branch, production source changed only in CockpitView; default system text size,
iPhone 16 Pro portrait / iOS27.2. Source fingerprints updated in source-hashes.json.

| Check / original result | Result | Evidence / acceptance disposition |
| --- | --- | --- |
| BuildProject 18:56:36 | Passed, zero errors | App + test targets; changed production diagnostics clear; UI file has its same two unrelated unused-local warnings |
| Real-plan UI 18:56:48 | 1/1 passed | [Ready](revision03-iphone/D0074874-7DF1-464C-AEBC-A0B630FB33B5.png), [Identify](revision03-iphone/21F0DAFB-FECE-4266-A544-2A81BFFD12A9.png), [Reached only](revision03-iphone/61EE33DC-C829-40A0-8C27-367C151EAA2F.png), [genuinely identified](revision03-iphone/54715E40-F2A5-4E7F-9572-8058C58F162A.png); map frame stable across Start, both mode switches and identification; actions hittable, target ≥44pt |
| Compact/amendment UI 18:58:10 | 3/3 passed | Existing operational scan visibility, sequential departure with [genuine notice](revision03-departure-identified/25F73B16-46B3-48BF-8682-8D18D0841AE6.png), [before identification](revision03-departure-identified/7F29B78E-4594-46B6-91FC-C74280520D6C.png), [direct departure reach](revision03-departure-direct/A21FD226-44AE-4508-A69F-B307D7FD8C58.png), [next active leg](revision03-departure-direct/96EB29CB-CF03-45D2-9078-2B485AE5F747.png). Actual reach taps activate replacement; sequential test then opens management |
| Resting layout policy 18:59:45 | 3/3 passed | iPad portrait/landscape and iPhone fixed console extents |
| Exact Figma rule / rendered comparison | Matched by implementer; human acceptance pending | Revision 03 in Figma130:204 retrieved before editing; four normal-state and four departure screenshots inspected. Existing native button treatment and notice fit, no overlap/clipping in changed console |

[Geometry](revision03-iphone/geometry.json) confirms map `(0,62,402,451)`
versus previous `(0,62,402,403)`: **+48pt**. Heading origin y542 versus y494,
ETA/altitude y597 versus y549: **+48pt**, with identical widths/heights.
Ready and genuine identified states use the same 451pt map. Position Check’s
existing 146/174pt context-dependent width remains unchanged; the test asserts
its hittability. All new screenshots use the original passing test bundles and
shared export tooling; no screenshot rerun. Prior iPad, Settings and domain checks
are reused because those inputs/branches did not change. No Larger Text or
screen-reader gates were added. There were no failing tests or avoidable test
reruns in this revision. Runtime human acceptance and merge remain pending.

Final scope hardening retains the reservation explicitly for non-phone compact
windows as well as regular iPad layouts. This avoids changing narrow iPad
windows merely because their size class is compact. The previously verified
iPhone path still returns zero retained height; the final build at 19:02:14
passed with zero errors and current Cockpit diagnostics remain clear. The
four UI flows and live check above preceded this guard; their phone branch
is identical. The final real-plan mode/identification rerun at **19:02:33 passed 1/1**, validating that guard (original result `Test-NavigationFlight-2026.11.30_19-02-33-+0200.xcresult`). No further source changes followed.

Live check: [active](revision03-live/active.png),
[ETA editor](revision03-live/callout.png),
[dismissed](revision03-live/dismissed.png),
[identified](revision03-live/identified.png), with hierarchies and manifest.
Start → active keeps map `(0,62,402,451)`. The ETA editor’s dismiss backdrop is
`(0,513,402,278)`; an actual console tap dismisses it and the next Identify tap
changes the primary action to Reached. Console content fits without overlap.
Candidate remains running on **AP01-iPhone-16-Pro**, process3415; the interaction
session was closed and the existing UIEvidence-iPad owner preview was untouched.
The live binary precedes only the non-phone guard and has identical phone logic.

Incidental limitation observed during that live check: after ETA map recentering,
the VOR/DME reference card is partially clipped at the left map edge. Its baseline
status is unverified. The lower console is unaffected; no map-card positioning
code was changed and this separate map-card behavior was not redesigned here.
See dismissed/identified live screenshots; this is reported separately from
the passing console contract.

Follow-up effort estimate: authority/design update 3min; implementation 2min;
verification/evidence 5min; delivery 2min. No failed checks or fixture repairs;
the final build/UI repetition was caused by the necessary narrow-iPad scope
guard, not an avoidable test failure. Local Markdown paths: 46 checked, zero
missing; whitespace check passed. Human runtime acceptance remains pending.
