# AP-10 · Unarmed departure progression warning

Issue [#234](https://github.com/johnbenz13/NavigationFlight/issues/234).
Base `5aae3b2`; branch `feature/unarmed-departure-progression-warning`.
Human visual/product acceptance and merge remain separate decisions.

## Contract and decisions

G05 and G02 in the approved preparation spec govern behavior. D02-F10
[13:806](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=13-806)
owns alert/warning content; D02-F03
[13:595](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=13-595)
owns eligible occurrence/order correction. D03-A
[29:883](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=29-883)
owns the fixed console and separated grouping; [D03-D landscape 29:1167](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=29-1167) and [D03-E compact 29:1238](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=29-1238) govern adaptation. [F07 13:639](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=13-639) retains the orange incomplete pencil dot. D04 direct input is retained.
Native alerts/buttons and system semantic typography/surfaces adapt to device
and text settings. Minimum action target is 44 pt. Regular Cockpit is protected
except amendment pencil/status. Arm delivery remains AP-11; armed missed-departure,
GPS, execution/rejoin and recording schemas are excluded.

Owner decision in this implementation conversation: choosing Later suppresses
the same alert after cold restart, while warning and unavailable Arm persist.
Acknowledgment therefore belongs to the local per-Flight draft snapshot.
Owner resolved compact presentation priority: retain the successor checklist and
show the departure alert after checklist dismissal. This supersedes the temporary
alert-first experiment; no checklist presentation is suppressed in the candidate.

## Acceptance matrix and state trace

| Criterion/state | Observable result and next interaction | Fixture / verification | Authority / result |
| --- | --- | --- | --- |
| Report passes departure, workspace open or hidden | Preserve points, rejoin and entries; alert once in Cockpit or on return, after an expanded checklist is dismissed | `reportedProgressInvalidatesOpenAndHiddenDrafts` + real same-leg fix tests; C UI | G05; F10 13:811; automated pass, human visual approval pending |
| Later / cold restart | Same alert suppressed; persistent warning; Arm unavailable; pencil remains usable | `laterAcknowledgmentSurvivesColdRoundTripAndRenewedInvalidation`; iPad/402/390 cold UI | G05; F10 13:921; automated pass, human visual approval pending |
| Update / cancellation | Explicit eligible-anchor choice; cancel preserves entire draft; next Update works | `cancellingDepartureUpdatePreservesWorkAndReplacementClearsOnlyChangedGeometry`, `overtakenRejoinCorrectionCanCancelPauseRecoverCommitAndUndo`; C UI | G02/G05; F03; automated pass, human visual approval pending |
| Replacement / renewed invalidation | Only changed geometry loses required values; unaffected entries/cues retained; never arms; later invalidation alerts anew | Same domain tests, C replacement UI, acknowledgment/new identity roundtrip | G02/G05; F10 13:928; automated pass, human visual approval pending |
| Passive activity / armed regression | Time/GPS/map never invalidates; existing armed flow unchanged | `equalOccurrenceIsEligibleAndPassivePresentationDoesNotInvalidate`; `testPendingAmendmentManagementAndOriginalDestinationReport`; C UI pencil exit | G05; F10 13:929; checks pass; human visual approval pending |

Primary comparison: iPad portrait 834×1194, followed by iPad landscape 1194×834,
iPhone 16 Pro portrait 402×874 and another supported compact width. Changed
controls also require supported Larger Text, VoiceOver and Reduce Motion evidence.
Maximum accessibility text sizes on small iPhone remain owner-excluded.

## Verification ledger

| Revision / check | Device, fixture and settings | Result / retained evidence |
| --- | --- | --- |
| Base `5aae3b2` / readiness | Remote fetched; native and textual blocker union is #231; closed by merged PR #249 (`b093fc9`), ancestor of origin/main | Clean isolated branch created from current main; original unrelated pbxproj modification preserved. Branch then moved into Xcode checkout for tool validation. |
| Base / pre-edit rendering | Reference iPad `07C2B017-8241-45BD-B859-E82C930C634F`, portrait, disposable A crossing plan | Directly inspected full screen against retrieved F10/F03/D03-A. Rejoined draft, exact three row values, disabled AP-11 Arm; no warning/Update action. Source baseline screenshot: `ActionArtifacts/6FE41A1D-AFC7-48A5-A13C-6608F6DD1F9B/DeviceInteractionSynthesize/AP10 Baseline-17_23_17_339-screenshot.png`. Third row scrolls behind fixed footer; no unrelated redesign. |
| First implementation / focused domain | Reference iPad, injected Flight progression and existing store fixtures | BuildProject with tests passes (22.768 s, `BuildProject-Log-20261128-173011.txt`); 21/21 persistence checks pass, including five new cases. Original `17-30-34` result in DerivedData/Logs/Test. Domain inputs remain reusable across subsequent UI-only fixes. |
| UI iteration 1 / diagnosis | C, reference iPad portrait, normal text; original `17-31-23` result | Alert, Later and cold-recovery suppression pass; pencil reopening fails because successor checklist intercepts touch. Retained screenshot/hierarchy proves the setup error. Reuse `closeStartChecklist` after report/recovery. Export hit known TestReport cache permissions; recovered original with elevated access, no test rerun for export. |
| UI iteration 2 / diagnosis | Same C flow, original `17-33-54` result | Reopening now passes; Update locator cannot be revealed. Warning container identifier masks descendant identifiers. Move identifier to title, retain independent button ID and put 44 pt target inside its label. Make Update native default action per F10. Tool result copy lacks Info.plist; recovered attachments from original DerivedData bundle without rerunning. |
| Stable domain / broad checks | Flight recovery, draft persistence, estimates, draft/amendment and partial-value tests | 143/143 pass (`17-50-05`); added real same-leg reported-fix boundary cases pass 2/2 (`17-54-15`). Total 145 distinct domain checks. Original results retained in DerivedData/Logs/Test. |
| Stable iPad / primary and supported Larger Text | C, reference iPad portrait, normal text and Accessibility XXXL | 2/2 pass (`17-50-22`); originals retained. Final refreshed evidence is linked below. Warning, cancellation and replacement inspected; content remains scrollable at Larger Text. |
| Reused iPad / other UI coverage | C landscape, native alert Update/cancel, actual VoiceOver; existing armed pending-management flow | These four checks pass in `17-40-01`; fifth Larger Text check failed because the existing reach-Undo banner covered the pencil, then passed after waiting for its normal expiry. Alert-related cases were refreshed after the checklist-priority decision. The armed flow has no unarmed invalidation, so its passing regression remains valid. |
| Stable build | BuildProject with test targets | Pass, 2.872 s (`BuildProject-Log-20261128-175415.txt`). After compact presentation experiment: pass, 20.526 s (`BuildProject-Log-20261128-185033.txt`). Final checklist-first candidate BuildProject passes, 20.368 s (`BuildProject-Log-20261128-192132.txt`). |
| iPhone diagnosis | C, 402×874, normal text, `17-54-18` | Reported progress invalidates the draft, but simultaneous successor-checklist sheet prevents the alert. Application presentation conflict, not fixture progression failure. |
| iPhone bounded experiment | Same fixture/device, `18-50-37` | Deferring automatic compact checklist presentation while alert is unacknowledged makes alert text and Later pass. Test then fails because it still expects the deferred checklist sheet to open automatically. Owner decision requested because regular Cockpit regions are otherwise excluded by #234. Superseded by the owner-selected checklist-first candidate below. |
| Final compact / checklist-first | C; iPhone 16 Pro 402×874 and iPhone 17e 390×844; normal text | Full Later/cold recovery/cancel/replacement flows pass 1/1 on each (`19-21-36`, `19-23-29`). Direct native alert Update/cancel path also passes 1/1 on iPhone Pro (`19-26-20`). Test asserts no alert before checklist closure, then alert after dismissal. [402 provenance](../assets/ap-10/iphone-16-pro/provenance.json), [390 provenance](../assets/ap-10/iphone-17e/provenance.json), [alternate entry / warning top](../assets/ap-10/iphone-16-pro-update/provenance.json). |
| Final iPad / checklist-first | C; portrait 834×1194, landscape 1194×834, Accessibility XXXL, direct alert Update/cancel and actual VoiceOver | **5/5 pass** (`19-28-18`), zero skips/failures. [Portrait](../assets/ap-10/ipad-portrait/provenance.json), [landscape](../assets/ap-10/ipad-landscape/provenance.json), [Larger Text](../assets/ap-10/ipad-larger-text/provenance.json), [final actual VoiceOver speech](../assets/ap-10/voiceover/warning-and-update-speech.txt). Together with phones: eight final device/test checks pass. Existing armed regression remains valid. |
| Actual Reduce Motion | System setting enabled on original reference iPad, normal text; disposable A | [Settings On](../assets/ap-10/reduce-motion/setting-on-screenshot.png), [portrait warning](../assets/ap-10/reduce-motion/warning-screenshot.png), [landscape warning](../assets/ap-10/reduce-motion/landscape-warning-screenshot.png), [selection](../assets/ap-10/reduce-motion/landscape-selection-screenshot.png), with retained hierarchies. Update/cancel and orientation verified under actual setting; no route animation added. These unchanged controls reuse coverage from before the checklist callback; final alert timing verified separately. |
| Simulator restoration / live handoff | Original reference iPad; latest verified binary, separate disposable A library | Reduce Motion restored through the confirmed Accessibility preference: [read-back proof](../assets/ap-10/handoff/setting-restoration.txt), value 0 after relaunch. [Live portrait preview](../assets/ap-10/handoff/reference-ipad.png), [candidate/source/binary provenance](../assets/ap-10/handoff/provenance.json). Active Xcode DeviceHub opened; select AP01-iPad-11-Reference → View Screen. Entry is Start leg. Owner path: Start → close checklist → Identify → Reach → close successor checklist → Later → pencil. Previous disposable data retained; original preview aged outside continuation window during tooling stalls, so a fresh isolated fixture is used. Interaction session closed; app left running. |
| Final diagnostics / hygiene | All eight changed Swift files | Implementation files: zero diagnostics. UI test file: two unchanged unused-variable warnings in existing tests. Local links and diff check reviewed again before commit. |

## Rendered comparison

All screenshots below are full-resolution original captures, inspected directly. Native alert layout, semantic typography and scroll positions are intentionally adaptive; no full-screen pixel identity is claimed. The C helper uses Kadima–Ramat / return West, retaining its prescribed 087°/03:20, 176°/Not set and 024°/04:10 values rather than hardcoding illustrative map content.

| State / authority | Simulator evidence | Bounded result |
| --- | --- | --- |
| F10 alert 13:806 | [402 alert](../assets/ap-10/iphone-16-pro/CEC3EA5B-F168-4172-A8A1-3421FC13E7A6.png), [390 alert](../assets/ap-10/iphone-17e/40CF1806-E17F-4892-A397-1F3B7363D6E5.png) | Matched exact title/body/actions and prominent default Update; native system stacking replaces illustrative horizontal buttons. Checklist dismissed first per owner decision. |
| F10 persistent warning + D03-E | [402 warning text](../assets/ap-10/iphone-16-pro-update/F1DBD8BE-D026-44E7-8B75-197811AD7516.png), [402 Update action](../assets/ap-10/iphone-16-pro/81018764-47C6-4095-AEA1-D07DD96571A4.png), [390 action](../assets/ap-10/iphone-17e/975705CB-8FFF-4B83-8420-BB4691BECE43.png) | Matched text, semantic hierarchy, bordered Update and disabled Arm. Warning text and Update are reached by scrolling in the fixed console; they need not fit simultaneously. Action height ≥44 pt asserted. |
| F03 correction + D03-E | [402 selection](../assets/ap-10/iphone-16-pro/B35AF7F5-0520-4A9F-B440-1B97D21E5695.png), [390 selection](../assets/ap-10/iphone-17e/46DEF2A1-4754-4F57-B161-B6AECAF55C87.png) | Matched explicit remaining-route instruction and usable Cancel update. Previous departure retained on map. |
| F03/F10 replacement | [402 replacement](../assets/ap-10/iphone-16-pro/75BDBDCB-DFA4-4B6A-9397-4BBD235D885B.png), [390 replacement](../assets/ap-10/iphone-17e/9E7E5B4D-EE0E-496A-81D5-9E3BED9C9994.png) | Matched retained unaffected rows and cleared warning; first changed row asserted Not set. Arm remains unavailable and no pending amendment is created. |
| F10 alert / D03-A portrait | [iPad alert](../assets/ap-10/ipad-portrait/1A9A8DE6-3D04-4BCE-A9D9-F97C190036BA.png) | Matched F10 content and native actions after checklist dismissal. |
| F10 warning / D03-A | [iPad warning](../assets/ap-10/ipad-portrait/1DAE34B0-86C6-4285-B361-A4BB6771D1FE.png) | Matched hierarchy, body, Update, disabled Arm and standard F07 incomplete dot. |
| F03 correction / D03-A | [iPad selection](../assets/ap-10/ipad-portrait/2704A6D4-3DFA-4187-BACD-D725467E33F7.png), [replacement](../assets/ap-10/ipad-portrait/030E836D-6DD0-4D1A-887B-33953830A493.png) | Matched explicit choice/Cancel/different-rejoin action and retained rows; scrolled replacement first row is partly outside viewport, with its values checked in tests. |
| F10 / D03-D landscape | [alert](../assets/ap-10/ipad-landscape/42203154-B6D3-485C-9D47-B86B282C5384.png), [warning](../assets/ap-10/ipad-landscape/E3469B58-2B8F-40FA-B7BA-B92E1123764F.png), [selection](../assets/ap-10/ipad-landscape/7D4875E9-5FB9-4864-BF34-82C5E90036C0.png), [replacement](../assets/ap-10/ipad-landscape/01195678-23A0-4EBD-B083-C27F91BD4F35.png) | Matched native content in 370 pt rail. Replacement shows changed first leg Not set / Not set and untouched subsequent values. |
| F10/F03 / adaptive Larger Text rule | [alert](../assets/ap-10/ipad-larger-text/62C8BB58-4D70-4299-BD43-7BECDD7252C9.png), [warning text](../assets/ap-10/ipad-larger-text/0838718B-0E66-4DC1-BFEB-0AE5335F8B54.png), [Update](../assets/ap-10/ipad-larger-text/B991CFC1-5558-4DF6-948D-913DD8C36F49.png), [Cancel](../assets/ap-10/ipad-larger-text/F4F2F9BA-C4E8-49CE-ADCC-F6123239E5CA.png), [replacement](../assets/ap-10/ipad-larger-text/4F034D66-063E-45EB-AC52-1B4A8A1BBB58.png) | Matched scaling and scroll access to changed content/actions. Sequential viewports show warning, then Update or Cancel; header/legend clipping and existing banner remain excluded. Native alert supplies its large-text sizing. |
| F07 status / owner durable Later decision | [iPad cold cockpit](../assets/ap-10/ipad-portrait/1E8A424A-5A7D-4095-8B91-C652359C6293.png), [402 cold cockpit](../assets/ap-10/iphone-16-pro/99E7033C-0EE9-4DC2-8A5A-92FFA3B56C70.png), [390 cold cockpit](../assets/ap-10/iphone-17e/FC7F327C-3ABB-4906-9F6A-20FECC271922.png) | Matched retained incomplete dot and no repeated alert; warning remains on opening workspace. |

Measurements: regular console horizontal inset 20 pt; compact 16 pt, as D03. The existing shell uses 288 pt portrait / 370 pt landscape rail / 278 pt compact with safe-area and text-size adjustments. Normal reference iPad warning Update measured 159×58 pt; scrolling viewport {20,998,794,128}. Landscape hierarchy gives viewport {840,244,338,507.5}, corresponding to the 370 pt rail starting x824 with 16 pt inset; Update 159×58 pt and Cancel 110.5×44 pt. These match their design rules with ≤1 pt rounding tolerance. Compact screenshots show 16 pt inset (370 pt inner width at 402 pt; 358 pt at 390 pt). Native controls supply their own radius/material. Typography/contrast judgment is limited to the changed native alert and semantic primary text/button on system background. Existing map-label overlaps, Cockpit header/legend and maximum-size reach-Undo banner are outside this slice.

## Effort and reruns

Approximate effort (including test waits; owner-wait time excluded):

| Phase | Effort |
| --- | --- |
| Repository, authority and Figma exploration | ~20 min |
| Domain, persistence and UI implementation | ~30 min |
| Fixture/tool diagnosis and repair | ~25 min |
| Build, tests and direct rendered verification | ~35 min |
| Evidence, documentation and delivery | ~20 min |

These are phase estimates, not stopwatch measurements.

Avoidable reruns so far: successor-checklist setup interception; masked Update
identifier/target; existing maximum-text reach-Undo banner interception. The
compact presentation failure was an application defect discovered by required
phone coverage. Its bounded alert-first experiment confirmed the conflict but
then hit the old automatic-checklist expectation (an avoidable setup mismatch).
The owner selected checklist-first; all three final phone checks pass. Refreshing
iPad alert timing and adding the alternate phone entry are justified coverage,
rather than repeating already-valid domain checks.
Exporter/cache recovery reused original results without rerunning tests. One
rejected domain patch made no partial edits. A duplicate device-session startup
was resolved with its existing key, without another session/build.

## Evidence provenance and limitations

Original xcresults remain under `DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Logs/Test`; table timestamps identify each bundle. Exports use the shared script, manifest, image hashes and export-time source patch. Source patches are stored as byte-identical `source.patch.gz` archives with uncompressed SHA-256 recorded in provenance. Valid patch context whitespace triggered the staged text whitespace check; lossless archival preserves it without changing the source evidence or adding tooling exceptions. Export-time source records include the preserved unrelated project metadata change and evolving documentation. The 390-width invocation preceded the added warning-top screenshot attachment; application behavior is identical. Domain checks remain valid across the later view-only checklist callback and evidence capture changes. Source/test identity is distinguished from export-time HEAD rather than claiming all runs used the eventual commit SHA.

Human visual/product acceptance is pending. Arm delivery remains AP-11, so its preparation placeholder remains disabled even after eligibility is restored. Maximum accessibility text on small iPhone is owner-excluded; supported maximum text is verified on iPad. The existing maximum-text reach-Undo banner can cover the pencil until its normal 20-second expiry. No excluded header/legend/banner redesign is included. Existing two unused-variable UI-test warnings are unchanged from main; changed implementation files have zero diagnostics.

Simulator tooling follow-up: a Reduce Motion restoration touch call stalled for 539 seconds and was interrupted; an elevated plist-read attempt also stalled (~96 seconds). No application code changed for these failures. Direct `simctl spawn defaults` read/write/read recovered the confirmed setting promptly. A post-install container path changed; resolving it through `get_app_container` recovered the retained fixture source without deleting data. These delays and the fresh preview launch are tooling/fixture overhead, separate from the four avoidable failed test iterations above. Handoff evidence is a documentation-only follow-up to implementation `ec0db2d`; passing app checks remain valid.

## R1 review correction · 2026-11-28

[Review R1](https://github.com/johnbenz13/NavigationFlight/pull/252#issuecomment-7243553348)
was reproduced at `b683108`: after provisional rejoin removal, departure
cancellation restored its snapshot and then Assisted geometry prefill overwrote
the restored last-leg pilot values. Cancellation now reports snapshot restoration
to the update's deferred prefill, which skips re-estimation for restored entries.
No view, control, navigation, persistence schema, or estimator algorithm changed.
G02/G05 and AP10 cancellation preservation govern this correction. Existing
F10/F03/D03 authority and accessibility coverage above remain applicable; this
follow-up does not make a fresh Figma conformance or human acceptance claim.

| R1 acceptance | Verification | Result |
| --- | --- | --- |
| Cancel preserves complete Assisted entries and provenance | New eight-case `assistedDepartureCancellationPreservesOverrides`: Cancel/pause × progress before/beyond rejoin × estimates available/unavailable; 123° / 03:20 overrides, full persistence and entry equality | Passed |
| Pencil exit/reopen and persistence preserve entries | Same deterministic cases, encoded/decoded recovery; UI pencil exit/reopen and cold restart | Passed |
| Replacement still recalculates; Undo restores snapshot | Same test asserts new departure, removed rejoin, new estimate provenance, restored entries/rejoin on Undo; existing Manual cancellation/replacement tests retained | Passed |
| Rendered data survives all supported normal-size devices | Shared disposable launch/bootstrap, actual wheel edits and reported progress, Cancel + pencil exit + cold restart; captures below directly inspected | Passed for values; human product/design acceptance pending |

| Device | Fresh screenshots | Result |
| --- | --- | --- |
| ipad-portrait | [cancel](../assets/ap-10/r1/ipad-portrait/F34C834F-2F6C-4C44-A490-91E7F677EC15.png), [pause](../assets/ap-10/r1/ipad-portrait/DDFAC0DF-01AF-47BF-BD82-37A261EED6E8.png), [cold](../assets/ap-10/r1/ipad-portrait/2769F94E-4302-4F5A-AA55-D16702177B5B.png) | Passed; 123° / 03:20 retained |
| ipad-landscape | [cancel](../assets/ap-10/r1/ipad-landscape/71B77BD9-E3FF-45D0-9359-71077E2C349D.png), [pause](../assets/ap-10/r1/ipad-landscape/4528E396-3E5A-4D28-AE60-10DABE23472A.png), [cold](../assets/ap-10/r1/ipad-landscape/C8062DEA-7B9E-43ED-926B-61F7BD91D117.png) | Passed; 123° / 03:20 retained |
| iphone-pro | [cancel](../assets/ap-10/r1/iphone-pro/3EDB84B7-7D0D-4D78-80D1-F214A3A14CF4.png), [pause](../assets/ap-10/r1/iphone-pro/35E6225D-3668-4C2E-9BFC-0516201487F3.png), [cold](../assets/ap-10/r1/iphone-pro/FAF382BD-302F-4CD1-AFD1-B24C90356455.png) | Passed; 123° / 03:20 retained |
| compact | [cancel](../assets/ap-10/r1/compact/E4AD583E-9D4B-4F28-AE08-2291ADC65372.png), [pause](../assets/ap-10/r1/compact/9345D007-EB37-4B8E-BD46-9F203E01C958.png), [cold](../assets/ap-10/r1/compact/4DD404B6-77A4-4E2B-99F2-70A1867880A6.png) | Passed; 123° / 03:20 retained |

Verification ledger: 77/77 focused persistence and estimate tests passed;
application and test-target build passed. Four UI runs passed, one per device/
orientation above. iPad runs used the original stricter full-row screenshot
visibility check; final phone tests use the shared helper's midpoint visibility
without tapping the stale, intentionally noneditable row. Application source and
behavior assertions are identical. Phone screenshots visibly retain heading/time;
the fixed footer partly clips the provenance subtitle. Full provenance is asserted
by domain equality. Existing Larger Text, VoiceOver and Reduce Motion coverage
above is reused because this correction changes no presentation or animation.

Export manifests/provenance and compressed source patches are retained beside
captures. Provenance is export-time source state, not a test-time binary hash.
The landscape export occurred during an intermediate test-only evidence change;
its actual invocation source equals the portrait run's archived patch. All runs
used the same application fix. The unrelated pre-existing project-file WIP appears
in export patches but is excluded from this review-fix commit.

Avoidable iterations: one unavailable test identifier before discovery; one
compile retry for unsupported three-collection parameterization; one fixture retry
for missing explicit rejoin selection. The corrected regression then reproduced
R1 before the fix. Two iPhone evidence retries: requiring a tall row fully visible
in the compact console, then trying to open its intentionally disabled stale
editor. Both had passed value-preservation assertions before the evidence step.
Export permission/cache failures were recovered from original results without
rerunning tests. Approximate effort: diagnosis/authority 5 min, implementation and
deterministic tests 4 min, UI/evidence 15 min (about 4 min avoidable UI retries),
delivery/ledger 4 min. Merge and human acceptance remain with the owner.
