# Issue #269 — finish a landed Flight

Implementation ready for human product/visual review; **375×486 pt resized iPad finding excluded by owner decision**, not accepted or merged.
Base `e8cb149ef4f5ecaaf7fd0db6ed8327bee0d15c3d`; branch `feature/finish-a-landed-flight`.
Approved product/technical/design authority: immutable planning commit
`8975c1832f916c3b0a68ff84d22104eb1f48f351`, linked by [#269](https://github.com/johnbenz13/NavigationFlight/issues/269).
[Delivery boundary and technical contract](../../features/LANDED-FLIGHT-COMPLETION_DELIVERY.md).

Owner decision in the implementation conversation, 2026-12-02: disable legacy
automatic closure now; manual completion is enabled in production. Candidate-driven
reminders/closure remain behind synthetic DEBUG test entry until #273 supplies
held-out validation and explicit release acceptance. Advisory phase never authorizes
closure. Suppression recovery projection (#270), summary (#271), continuation (#272)
and detector calibration/release (#273) remain separate. #149 remains open; this
slice fixes truthful new-completion projections without claiming its historical scope.

## Acceptance matrix and visual contract

| Criterion / observable result | Fixture and next interaction | Authority | Verification |
| --- | --- | --- | --- |
| Both completion orderings; final waypoint unreported; physical estimates retained separately from actual later confirmation; no invented route reports/touchdown | stopped → Complete; navigation-first → qualified synthetic candidate; manual physical-only | FC-001–004/013; 14:296, 14:384, 15:426, 15:515 | Domain `manualEnding`, `landingFirst`, `navigationFirst` pass; iPad/402 interactions pass. Human product approval pending. |
| Persistent nonmodal reminder; durable per-candidate suppression; capture remains open; Recording exposes later confirmation | stopped → Keep Recording → map → Recording → Complete | FC-002/005/016; 20:634, 15:426 | `suppressionAndStaleCandidates` and reminder UI pass; no timeout completion. Human visual approval pending. |
| Missing/conflicting/stale evidence preserves cockpit; native manual confirmation explicitly covers outstanding conditions; Cancel changes nothing | failure fixture has unavailable GPS; stale fixture expires; End Flight → Cancel → reopen → confirm | FC-006/007/024; 15:315 rows 3–4, 15:506/515 | `suppressionAndStaleCandidates`, `staleCompletionCanReopen`, stale UI and both native cancellation flows pass. |
| Serialized/idempotent completion; reject changed identity/generation; reconcile uncertain writes before retry; no undurable success | before/after journal and manifest barriers, uncertain reconciliation, changed candidate ID | Technical completion transaction; 15:525/533 | `diskBarriers` all four cases, `uncertainOutcome`, `uncertainCandidateIdentity`, `staleIdentity` pass. |
| Walking never rearms; truthful cockpit/library/detail; legacy outcomes preserved; export/privacy preserved | ended → late callbacks → Flights/detail → diagnostic round trip | FC-016/026/028; existing surfaces; 17:523 read-only rule | `manualEnding`, `closedStatusSurvivesLateCallbacks`, library/detail UI, schema-2 round trip pass; existing storage/recovery regressions pass. Human presentation approval pending. |
| Default-size iPad portrait/landscape; phone 402/390/440 pt; resizing; native 44 pt actions; legibility/contrast and Reduce Motion | deterministic flows with full-screen capture; direct device checks | FC-016; 14:296/539/588, 17:676 adaptive rule, DC-19/20, 22:700 | iPad portrait/landscape and all three compact widths pass. Device resizing/motion result below. Human visual approval pending. |
| Review R1: durable manual ending terminates optional diagnostics; ended Flight cannot restart capture | Active recording + location hub + shadow → manual completion → restart attempt | Existing manual-ending diagnostics contract; review 7340061365 | `manualCompletionStopsShadow` passes with recording/shadow scope stop counters; production closure is notified for both manual/candidate paths. Existing bounded post-closure and stale-identity shadow tests pass. |
| Review R2: fullscreen landscape checklist/title/Close and destination remain operable with reminder | Rotate before Start → expanded checklist → Close → reopen → Noted → reveal frequencies → identify destination | FC-016; Figma 14:588 / 22:700 | New UI regression passes; [expanded](review-r2-final/51BED7C1-C29D-4F93-81C5-AC2F36329022.png), [destination](review-r2-final/6E0178CD-7A31-4080-8B14-58B3355C7D5E.png), [frequencies](review-r2-final/B699666E-69B6-4A5A-B396-88500E999BBD.png). Human acceptance of rendered adaptation pending. |

Pre-edit: current Figma contexts/screenshots were retrieved and directly compared
with [baseline](baseline/) prepared/active/disclosure/legacy ending/cancel/reopen
captures before source edits. [Early rendering](early/) then exercised reminder →
suppress → disclosure → ended, before broad testing.

Geometry contract: notice uses 16 pt horizontal / 12 pt vertical insets, 8 pt gaps,
Body title and Footnote explanation, semantic secondary background. Native large
capsule controls are horizontal at regular width and stacked/full width at compact.
UI assertions verify action height ≥44 pt, hittability and full containment.
Observed native reminder action height is about 50.5 pt; disclosure uses the existing
350 pt ideal-width popover with 16 pt top/horizontal and 22 pt bottom inset, 8 pt
spacing, Title2 bold / Body phase / Footnote availability. Native alert geometry
wraps and stacks actions without the Figma state-board's 516 pt review-card size.
Measured source insets/gaps have no custom tolerance; native geometry is adaptive.

The implementing agent directly inspected the following Figma/simulator pairs.
These are bounded component/wording/layout judgments, not pixel-perfect full-screen
claims. All remain pending human visual acceptance:

- Figma [14:296](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-296) → [FC reminder portrait](ipad-final-portrait/86CFD265-1C9E-4B69-AD6E-6CC3D3DD3F7F.png).
- Figma [14:588](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-588) → [FC reminder landscape](ipad-final-landscape/DA1500E3-6A5A-4015-85B8-B36F87812D86.png).
- Figma [14:539](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-539) → [FC reminder portrait](phone-402/61C705EC-90AD-4CB6-83C7-E88D5CDE20F9.png).
- Figma [20:634](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=20-634) → [FC suppressed portrait](ipad-final-portrait/2BA28A85-AAD2-4B45-97A7-1E705051ACC1.png).
- Figma [15:426 + 15:315 optional-sensor rule](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-426) → [FC stopped disclosure portrait](ipad-final-portrait/06B7D5AB-EDBC-4B35-B99E-9FA2FD897388.png).
- Figma [15:506](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-506) → [FC manual both confirmation portrait](ipad-final-manual/DC4BB1E4-85D5-4716-9FDF-BC3E90D507CA.png).
- Figma [15:515](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-515) → [FC physical only confirmation](phone-402-navigation-first/5DFA23B2-FE5C-426F-A973-776FBF376D15.png).
- Figma [15:525](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-525) → [FC saving portrait](ipad-final-manual/D9D0FC67-9CF1-4FB1-89E2-4BA695A77B1D.png).
- Figma [15:533](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-533) → [FC failure portrait](ipad-final-manual/453E5A8C-815E-4A6B-96B9-881408CAD447.png).
- Figma [15:315 stale row](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-315) → [FC stale candidate manual fallback](ipad-stale/5A9056A4-BAD7-447F-8B9E-867E1D177A5D.png).
- Figma [17:523 read-only/ended rule, existing cockpit authority](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-523) → [FC ended portrait](ipad-final-portrait/8280846C-51CC-4D16-9745-8E8E97555F73.png).

390/440 pt reminder and disclosure captures are in [phone-390](phone-390/) and
[phone-440](phone-440/), directly inspected against compact 14:539 and narrow
adaptive rule 17:676. New copy/actions fit without clipping; existing long synthetic
map/frequency labels retain existing layout behavior. Native white/blue prominent,
black/gray secondary and primary/secondary semantic text were inspected against
Figma's native component references. This is a light/default-size legibility and
contrast review, not a new app-wide WCAG certification.

Explicit adaptations: the notice occupies an independent safe-area region above
the established overlay header; the operational header/map/console/frequencies and
menu Charts retain existing authority per 22:700. Saving/failure use that nonmodal
region, with approved panel copy/actions and no blue annotations or transition notes.
The synthetic fixture has no chart region or operational GPS track; the white map
is synthetic content, not a removed production chart. Optional-sensor availability
is explicit rather than claiming sensors are active. Ended cockpit uses existing
surfaces; View Summary/Continue belong to #271/#272. Human judgment on these rendered
adaptations remains pending; no full-frame match is claimed.

## Verification ledger

All XCTest runs use disposable shared `launchCockpit` / amendment readiness helpers,
`captureEvidence`, and `scripts/export-ui-evidence.py` against original DerivedData
XCResults. Each capture folder retains result/device/orientation provenance, PNG
hashes and export-time source patch. Untracked new sources are covered by the final
committed files and `verified-source.json`. Export-time patches are not claims that
every later source edit was compiled into an earlier run.

| Inputs / check | Result / retained evidence |
| --- | --- |
| Review remediation build-for-testing, 11:11:36 | Passed, no errors; Xcode log `BuildProject-Log-20261202-111136.txt` in ActionArtifacts run `4E9E9052-CEDC-42AE-82DE-E1586A9AA98E`. |
| Review completion/coordinator/shadow/location scopes + three iPad UI flows | 49/49 passed; [summary](validation/reviewregression.json). Both rotate-before-start with expanded children and start-before-rotate covered. |
| Review phone 402 pt reminder and manual cancel/save/failure/return/retry/end/library/detail | 2/2 passed; [summary](validation/reviewphone402.json), [reminder](review-phone-402/), [manual captures](review-phone-402-manual/). |
| Review phone 390 / 440 pt reminder/suppression/disclosure/ending | 1/1 each passed; [390 summary](validation/reviewphone390.json), [440 summary](validation/reviewphone440.json), [390 capture](review-phone-390/), [440 capture](review-phone-440/). |
| Review source identity | [Review source hashes](review-source.json); source unchanged after passing runs. Earlier unaffected core/storage/recovery/Debrief checks reused. No full-suite claim; prior unrelated corrupt-package label failure remains as recorded below. |

| Clean base; blocker #268 / PR #275 merged into main; fetch/pull/ancestry, divergence | Passed: e8cb149, main/origin 0/0; dedicated feature branch before edits. |
| Stable domain/storage/recovery/Debrief regression run, 09:20 | 211/211 pass; [summary](validation/targetedFinal269.json). |
| Final completion/coordinator changes, 09:42 | 29/29 pass, including changed-candidate uncertain retry and stale retry release; [summary](validation/lastDomain269.json). Earlier unaffected regression passes reused. |
| Broad affected suites, 09:17 | 164/166 passed initially: obsolete automatic-closure expectation updated to approved behavior and now passes; corruptPackageDetail remains an unrelated expected “Unavailable recording” vs actual “Unreadable recording” mismatch. Exact source/test strings unchanged at base e8cb149 (static base comparison; no separate baseline binary rerun). [Original summary](validation/broad269.json). |
| FlightEvidenceCore `swift test --package-path FlightEvidenceCore` | 12 tests / 2 suites pass; schema 1/2 reader and unknown-version rejection. [Log](validation/core-tests.log). |
| Xcode build-for-testing, final source 09:42:20 | Passed; [summary](validation/finalBuild269.json). |
| Changed app-file diagnostics | No errors; two pre-existing actor-isolation warnings on engine `current.legIDs`/`restored.legIDs` (same lines at base 1022/1064). Other checked app files clean. Build succeeds. |
| iPad 834×1194 portrait / 1194×834 landscape, default text, iOS27.2 | Final reminder/suppression/disclosure/ended, manual cancel/save/failure/return/retry/library/detail, stale fallback: 4/4 pass at 09:39; physical-only cancel/reopen pass in earlier unchanged presentation run. [Summary](validation/ipadColorsFinal269.json); `ipad-final-*`, `ipad-stale`, `ipad-navigation-first`. |
| iPhone 16 Pro 402 pt, default text, iOS27.2 | Reminder and manual flows 2/2 at 09:32; physical-only 1/1 after native-alert synchronization; final corrected saving + stale fallback 2/2 at 09:42. [Final summary](validation/phone402SavingFinal269.json); `phone-402*`. |
| iPhone 17e 390 pt / iPhone 18 Pro Max 440 pt, default text, iOS27.2 | Reminder + manual cancel/failure/retry/ended/library/detail: 2/2 each. [390](validation/phone390Final269.json), [440](validation/phone440Final269.json). Saving captures from the old short fixture delay are excluded as evidence. |
| Resizing / Reduce Motion / live handoff | Native title overlap and forced-arrow popover clipping fixed and directly inspected at375×486; 50.5pt actions. **Owner reviewed the capture on 2026-12-02 and excluded this very small resized iPad use case; the finding is irrelevant to acceptance and no longer blocks delivery.** Actual Reduce Motion enabled reminder/Keep/completion and manual Cancel/reopen pass; restored off. Fresh full834×1194 iPad reminder running PID72764 in DeviceHub; [provenance](final-device/provenance.json). |
| Documentation links, source hash audit, staged/unstaged `git diff --check` | Passed at the pre-decision checkpoint. `verified-source.json` identifies current Swift inputs. |

The earlier `ipad-*` and `phone-402-manual` captures are retained for provenance,
not the final color/saving-state acceptance. In particular, their attachment named
“Saving” may show failure: it is explicitly invalid saving evidence. Use
`ipad-final-manual` / `phone-402-final-manual` instead.

## Diagnosis and effort

Failures were classified before changes: initial snapshot access before arm caused
an app precondition crash; inherited accessibility identifiers hid child controls;
a >128-character exact AX query was a test-tool limit; late GPS callbacks replaced
ended presentation; schema-7 manual outcomes exposed an actual legacy library
projection; a second phone alert needed native presentation synchronization.
The short injected save delay let screenshot capture advance into failure; only
that evidence was recaptured after extending the fixture and asserting saving
still exists after capture. Missing new test discovery was repaired with build-for-
testing/GetTestList, without treating it as an application failure.

One avoidable same-iPad overlap between device inspection and XCTest terminated the
inspection app; no new crash report established a separate application crash.
Subsequent runs used exclusive destinations. Original result-copy/export/cache
failures were repaired by locating the original XCResult/elevated export, without
rerunning tests for export. SwiftPM's first sandbox cache failure ran no tests.
Final review tightened pending retry candidate identity and stale retry recovery,
then reran only affected domain/coordinator and relevant UI checks.

Approximate effort so far: exploration/authority15min, implementation30min,
test/tool diagnosis20min, verification30min, delivery preparation5min (about100min;
owner-wait time excluded). Avoidable reruns came from early snapshot access, AX
identifier/query setup, late-callback/library projection defects, short saving
fixture timing, one same-device overlap, and the compact alert presentation race.
Resizing rechecks diagnosed native window-control/arrow placement separately; the
remaining short-height layout was subsequently excluded by the owner after capture review.
Human product/visual approval, PR approval, merge and issue closure remain separate.
No raw owner bundles, detector accuracy claims, physical-device/background-capture
validation, larger-text or new screen-reader acceptance gates are included.


Resizing diagnosis: the native popover was forced above its compact anchor despite
space below; allowing native arrow placement resolves clipping. `safeAreaBar` alone
did not clear iPad window controls. A local UIView reads
`.safeArea(cornerAdaptation: .vertical)` every layout and reports only additional
corner clearance beyond rectangular safe area. No global window/screen state or
hardcoded control height is used. See [Apple guidance](https://developer.apple.com/videos/play/wwdc2025/282/?time=754).
[Notice](final-device/minimum-window-notice-fixed-screenshot.png) and
[disclosure](final-device/minimum-window-disclosure-fixed-screenshot.png) confirm
those fixes; the notice image also exposes remaining map/console space loss.
The owner was asked to resolve the short-height console layout. After reviewing
the capture, John decided on 2026-12-02 that this very small resized iPad window is
not a supported cockpit use case and marked the finding irrelevant. This is now an
explicit owner-approved scope exclusion. No scrolling-console redesign or larger
minimum-window constraint is required. Supported iPad portrait/landscape and iPhone
390/402/440 pt coverage remain unchanged; this does not exclude compact phones.

The test helper actor's compiler error recurred during incremental test compilation;
explicit completion protocol witnesses remove reliance on the synthesized/default
witness path. Test build passed, final402 UI3/3 passed. Focused engine regressions
will be rerun after the helper adjustment. No application source changed for this
compiler/tooling repair.


Final precision diagnosis: fractional-time fault injection exposed a real replay
mismatch masked by integral fixtures: the legacy ISO8601 encoder truncates dates,
and replay recomputed elapsed from a truncated recording start. New completion
facts now encode numerical reference seconds (including candidate estimates and
confirmation times), while the event retains its precise occurrence and replay
uses its already precise elapsed duration. Existing/legacy encodings are unchanged.
Subsecond barrier/reconciliation cases and candidate encode/decode pass in the
latest138/138 selected regression run. Source changed after the9:53 device preview;
that live preview is explicitly an earlier UI candidate, not final acceptance.
The precision correction's canonical manual UI rerun is recorded separately.
Final390/440 native-corner/arrow reminder/disclosure UI rechecks each pass1/1.


Precision-corrected manual flow: final402 UI1/1 passed (10:12:37), including
Cancel/reopen, saving, failed save, cockpit return, Retry, ended cockpit and
Complete library/detail with pilot-confirmed provenance. [Summary](validation/precisionUI269.json)
and [captures](phone-402-precision-manual/). Build-for-testing passed10:11:35;
[latest138-check regression summary](validation/precisionRegression269.json).
Owner requested checkpoint publication on 2026-12-02; draft PR #276 carries the
capture and results. After reviewing that capture, the owner marked the very small
resized iPad use case irrelevant. The short-window blocker is removed; broader
human product/visual acceptance, merge and issue closure are not claimed.

Documentation-only scope disposition: reviewed local links and ran staged/unstaged
`git diff --check`; existing source/build/test evidence remains valid. No application
source, runtime resources, simulator size constraints or tests changed.


## PR #276 review remediation — 2026-12-02

Both findings reproduced before fixing: the coordinator integration test left
`productionHasClosed` false with diagnostics active, and the landscape Close frame
began at y=152.5 while Keep Recording extended to y=211.0. The [before capture](review-r2-before/)
was opened and inspected. This is supported fullscreen iPad, not the owner's excluded
375×486 window.

R1 now notifies shadow production closure after durable completion. Explicit manual
ending also stops diagnostics with the Flight identity guard; the coordinator checks
its engine/generation again after awaiting that stop. Candidate closure keeps its
existing bounded post-closure capture policy.

R2 uses an actual vertical notice/cockpit layout instead of only adjusting the safe
area. The checklist is bounded by its available height (up to its existing 760 pt),
with its existing inner scroll area. When the landscape console does not fit, its
instruments/frequencies scroll while Position Check and destination actions remain
pinned. The normal arrangement remains the first ViewThatFits option. Shared
bootstrap gained an opt-in to retain the automatically expanded checklist; default
callers retain their previous behavior.

Viewed all retained changed-state screenshots. Direct Figma comparison used current
14:588 / 22:700 for landscape, 14:296 for portrait, and 14:539 for compact widths.
Notice typography, spacing, native action hierarchy and semantics are preserved;
checklist title/Close and complete destination action are visible. Frequency plan
is reachable by a bounded console scroll. The existing contextual/native
adaptations above still apply; no whole-cockpit pixel-match claim. White map content
and long synthetic waypoint/frequency labels are fixture content. No assets changed.
Default-size touch/legibility coverage is retained. No new animation was introduced;
prior Reduce Motion checks remain valid. Human visual/product acceptance is pending.

Effort for this review pass: approximately 5 minutes diagnosis/contract recovery,
4 minutes implementation, 10 minutes tests/device runs, and 5 minutes evidence and
delivery. Avoidable work: one intermediate two-test rerun after an unmatched scripted
R1 replacement and an incomplete first layout fix (the fixed checklist height still
overflowed); diagnosed from source/diff and rendered geometry, then corrected.
One 440 pt export used a mistyped timestamp; corrected against the original result
without rerunning tests. Required red reproductions and final broadened regressions
are separate from these avoidable retries.
