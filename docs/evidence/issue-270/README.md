# Issue #270 — acceptance matrix and verification ledger

Base: `53b7977501d63faac02688920f218b8e46a3509f`. Branch:
`feature/unanswered-completion-reminder-recovery`. #269 closed by merged #276;
merge verified in synchronized main. No competing implementation PR.

Authority: approved product/technical/design documents at `8975c183`, linked in
[#270](https://github.com/johnbenz13/NavigationFlight/issues/270). They live on the
published planning branch, not main. FC-005/006/016/018/028 and existing bounded
recovery invariants 61–71 apply. Candidate-driven production release remains #273;
summary and continuation are #271/#272. No chart/editor preservation, modal
acknowledgement, unlimited recovery, detector activation, private recordings,
Larger Text, iPhone landscape or new screen-reader gate.

Owner clarification, 2026-12-02: a restored reminder with stale physical evidence
opens the existing manual landing/stopping confirmation from Complete Navigation.
Confirm records a pilot-confirmed ending; Cancel preserves recording and reminder.
Historical physical estimates remain separate from the actual confirmation time.

## Acceptance/state matrix

| Criterion | Observable state/next interaction | Spec/design authority | Fixture and verification |
| --- | --- | --- | --- |
| Synthetic checkpoints | Pending, suppressed, interrupted completion write, expired window | FC-018/028; DC-13/14 | Fixed-date domain/store fixtures; disposable app launch and cold relaunch |
| Recover pending/suppressed | Gate first; Continue restores original candidate and suppression, never current stop authority; Recording opens manual confirmation | FC-005/006/018; D02 15:582, 20:634, 15:426, 15:506 | Recovery engine/coordinator tests and rendered pending/suppressed paths |
| No freshness extension | Gate reads/relaunch/Recording do not write recovery evidence; exact expiry durably Incomplete, no navigation consent | FC-005/018; D02 15:592; existing 42:67 | Inject dates/window; expired simulator fixture |
| Interrupted write and errors | One committed ending or unchanged pending reminder; unsupported/corrupt/missing stay unavailable | FC-028; existing recovery errors | Disk barrier/crash snapshots and existing package-error coverage |
| Existing confirmation | End as Incomplete requires confirmation; cancel then Continue works; stale completion confirm/cancel keeps cockpit usable | FC-006/016/028; existing 38:275, 42:38; D02 15:506 | iPad portrait/landscape and phone portrait interaction tests |

## Pre-edit visual contract

Retrieved current Figma context/screenshots during this session: file
`Jom8coZgiTyf3Wq2uyp6dq`, 15:582 (retained reminder gate rule), 15:592 (expiry rule),
20:634 (suppression), 14:296 (reminder), 15:426 (Recording disclosure), 15:506
(manual both-condition confirmation). Existing recovery file
`ZrGA7ZuOACWtXA4mR7cwdc`, 38:275, 42:38, 42:67 also retrieved and inspected.

D02 recovery cards are state-board rules, not replacement fixed 516 pt dialogs.
Existing gate/countdown/incomplete confirmation stay authoritative. Reminder uses
existing body/footnote text, 16 pt horizontal/12 pt vertical padding, 8 pt spacing,
semantic secondary background, native capsule actions >=44 pt; compact actions
stack. Suppressed state has no reminder/acknowledgement. Disclosure retains 16 pt
side/top, 22 pt bottom, 8 pt gaps and native compact adaptation. Stale phase is
Unknown with independent availability, never fabricated Stopped. Manual confirmation
uses existing native geometry and approved wording/actions; Cancel returns unchanged.
No map/header/console redesign or new image asset. Existing chart/route drawings in
D02 cockpit context are explicitly contextual and are not copied as assets.

Validate default system text size, iPad 834 pt portrait + landscape, iPhone 402 pt
portrait, then 390/440 pt adaptation; relevant 44 pt targets, legibility/contrast and
Reduce Motion. Existing tiny 375×486 iPad window exclusion from #269 is preserved.

## Verification ledger

| Revision/input | Check | Result/artifact |
| --- | --- | --- |
| Unmodified base; iPad reference | Existing single-recovery UI test | Failed before edits: expected Recording · No GPS, actual Prepared · Sensing. Original result `Test-NavigationFlight-2026.12.02_14-48-26-+0200.xcresult` in ActionArtifacts `E72AFC92-66C7-4442-ACFF-9C88DF48054A/RunSomeTests`. Investigating handoff before changes. |
| Unmodified base; iPad; full V7 synthetic fixture | Device interaction gate → Continue | Reproduced same status mismatch. Gate/cockpit full-screen captures at ActionArtifacts `E72AFC92-66C7-4442-ACFF-9C88DF48054A/DeviceInteractionSynthesize/issue270-fresh-baseline-14_51_17_784-screenshot.png` and `14_51_28_965-screenshot.png`. Gate inspected directly. Existing gate is narrower than 38:275; preserve established gate for this slice and record baseline visual difference. |

Human product/visual acceptance remains pending. No visual match or full verification
is claimed by this working ledger. Results below will be updated from retained runs.

### Stable results so far

- BuildProject(buildForTesting: true) passed; no build errors. Log:
  ActionArtifacts `E72AFC92-66C7-4442-ACFF-9C88DF48054A/BuildProject/BuildProject-Log-20261202-145631.txt`.
- `14-56-49` focused run: pending UI passed; 5/8 new parameter cases passed.
  Three crash cases failed due to concrete-actor overload resolution selecting
  the default async protocol implementation. Corrected test dispatch through the
  store protocol and added an assertion that the requested barrier was reached.
  No application change was needed for those failures.
- `14-58-39` stable focused run: 21/22 passed (all new recovery and existing
  completion tests, suppressed and expiry UI). Existing single recovery differed
  only in legitimate live GPS Gap vs static No GPS. Its assertion now requires an
  active recording and accepts either unavailable-GPS label, never Prepared.
- `15-00-46` broad run: **194/194 passed**, no skips. FlightRecoveryCoordinatorTests,
  FlightRecordingCoordinatorTests, FlightRecordingEngineTests,
  DiskFlightRecordingStoreTests; UI single recovery, landscape reminder recovery
  and stale-completion manual fallback. No application source changes since the
  first successful build; passing unit/storage results remain valid.
- All original results remain in
  `/Users/john/Library/Developer/Xcode/DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Logs/Test/`
  as `Test-NavigationFlight-2026.12.02_<timestamp>-+0200.xcresult`.
- Screenshot export initially needed TestReport cache access. Two later exports
  found the ActionArtifacts copy unavailable; recovered both from the existing
  DerivedData originals, without rerunning tests. Prefer these original paths.
- Compiler diagnostics: RootView, recovery coordinator, cockpit and synthetic
  fixture clean. Engine diagnostics report two pre-existing actor-isolation
  warnings in unchanged legIDs code; full build passed. New-test live diagnostics
  were unavailable once (SourceEditor error 5); build and executed tests validated it.
- iPhone 16 Pro 402 pt (`15-02-48`): **4/4 passed**, pending/suppressed cold
  recovery, expired durable Incomplete and existing End as Incomplete confirmation.
- iPhone 17e 390 pt (`15-05-52`): **1/1 passed**, pending cold recovery and native
  manual Cancel/reopen/Confirm. Captures at [phone-390](phone-390/).
- Final unreadable-package runtime guard: BuildProject at `15:08:48` passed,
  [build result](validation/finalbuild.json); final affected unit/recovery/coordinator
  and iPhone 18 Pro Max 440 pt pending flow: **152/152 passed**, no skips,
  [result](validation/phone440final.json). Earlier successful-path 402/390/iPad
  results remain valid: this final change only propagates failed readSnapshot
  instead of swallowing it; no successful data or visual logic changed. The new
  missing/read-failure cases exercise the changed path.
- The first guard-change build failed because three additional inline test callers
  lacked `try`; fixed all reported callers, then rebuilt successfully. One test
  invocation attempted after that failed build could not execute. This was an
  avoidable build rerun, not an application failure.
- Final 440 pt explicit unsupported/corrupt recovery gates and multiple-candidate
  selection (`15-13-23`): **2/2 passed**, no skips.
- [Verified source hashes](verified-source.json) identify the final source/test
  candidate. No source changed after the final build. Screenshot provenance records
  source at export time, not retrospectively at test time; earlier exports and run
  times above identify the earlier candidate. Original XCResults retain all tests.

## Rendered comparison and remaining acceptance

The implementing agent directly retrieved/inspected the Figma references and every
linked screenshot below. These are bounded region/rule comparisons, not a whole
cockpit pixel match or human approval. Native dialog geometry is platform-owned.

| State / approved target | Simulator evidence | Comparison / disposition |
| --- | --- | --- |
| Pending reminder; D02 [14:296](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-296) and recovery rule [15:582](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-582) | [iPad pending](ipad-early/E0922268-CAB8-476C-988F-7C084519A688.png), [final live](device-handoff/final-live.png) | Reminder region matches existing hierarchy/text/material and measured 16 pt left inset, 8 pt action gap, native 50.5 pt actions (Figma 50 pt; native tolerance 1 pt). Gate required before reminder. Human judgment pending. |
| Suppressed reminder; [20:634](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=20-634) | [iPad suppressed](ipad-suppressed/923FE324-AA73-4081-9B97-9C9AC1B5549B.png), [phone suppressed](phone-402-suppressed/A94C8573-6E2E-4DD8-9AAE-E544D0735C0A.png) | Matches no-banner/no-acknowledgement rule; Recording remains actionable. Cockpit context drawings are not full-screen authority. |
| Retained evidence with current Unknown/GPS gap; [15:426 component](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-426), [15:315 availability rules](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-315), owner option 2 | [iPad disclosure](ipad-suppressed/365DD5B9-B475-40E7-8145-B52112BC65E0.png), [phone disclosure](phone-402-suppressed/868B0429-D5C6-4295-B11E-EA3CD8376278.png), [measured hierarchy](device-handoff/disclosure.txt) | Component/rules matched: title2/body/footnote, explicit neutral Unknown separate from availability, retained pending action. 350 pt native popover, 16 pt side/top, 22 pt bottom, 8 pt gaps; action 318×50.5 pt. Not the Stopped phase variant. Human judgment of the clarified combination remains pending. |
| Explicit manual ending; [15:506](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-506) | [iPad alert](ipad-early/C497CD36-0E23-4E4E-A9E7-2049FA5BF62E.png), [phone alert](phone-402/E7A53AB6-B0F5-449C-8013-8C7D170E435C.png), [native action bounds](device-handoff/manual-alert.txt) | Wording/actions and confirm/cancel behavior matched; native alert replaces review card as required. Both measured actions 288×48 pt. No new acknowledgement. Human visual approval pending. |
| iPad landscape; [14:588 adaptive rule](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-588) | [wide reminder](ipad-landscape/C98E810A-C161-4CD2-B9A2-99C233A77CF7.png), [wide alert](ipad-landscape/1773E20A-E944-43F3-AE46-299BA13568BD.png) | Shared reminder horizontal actions/geometry conform; existing map/console preserved. Existing #269 wording retained. Not a full-screen match to contextual cockpit drawing. |
| Compact portrait; [14:539](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-539) and [17:676 adaptive disclosure rule](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-676) | [390 reminder](phone-390/890B5CCC-B3BF-4158-A861-DFBAE3C90DD2.png), [402 reminder](phone-402/C43DB10C-FA94-43DF-BD1B-29F70F6AFB88.png), [440 reminder](phone-440/4F5970D8-22F9-4D09-93A7-AC99ED37AE44.png) | Reminder region matches stacked full-width native actions, 16 pt sides/8 pt gap and legible copy; tested actions >=44 pt and in bounds. Native alert copy wraps without clipping at all three widths. Synthetic map-label rendering is not claimed as exact design match. |
| Existing recovery gate; [38:275](https://www.figma.com/design/ZrGA7ZuOACWtXA4mR7cwdc?node-id=38-275), [42:38 confirmation](https://www.figma.com/design/ZrGA7ZuOACWtXA4mR7cwdc?node-id=42-38) | [gate](ipad-early/7A2C7D4D-5BE3-43AE-AB42-2A7D0E23528B.png), [incomplete confirmation](ipad-landscape/9C064827-E929-4891-9437-933954CA51C1.png) | **Existing baseline discrepancy:** app uses established 342 pt content column and native confirmation, not old 600 pt outer card/504 pt content or old copy. Preserved existing gate as ticket requires; no full visual match claimed. Functional countdown and confirm/cancel pass. |
| Expiry; D02 [15:592](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-592), existing [42:67](https://www.figma.com/design/ZrGA7ZuOACWtXA4mR7cwdc?node-id=42-67) | [expiry](ipad-expired/C9388732-5A13-48AC-B727-B7C93153C810.png), [durable library result](ipad-expired/27CFF982-2208-4050-A439-B552858C22B7.png) | Incomplete/no fabricated confirmation behavior passes. Existing gate says Old Flights were saved/Review Flights, not the older design copy. Existing visual discrepancy retained and not marked matched. |
| Reduce Motion / touch / legibility | [Settings enabled](device-handoff/reduce-on.png), [manual alert](device-handoff/manual-alert.png), [Settings restored off](device-handoff/reduce-off.png), [device notes](device-handoff/verification-notes.md) | Real setting ON: Continue→Keep→Recording→manual Cancel→reopen→Confirm passed. Actions 50.5/48 pt. Changed regions have explicit text and native semantic treatments; no new animation/flyover. Prior success-path motion check remains valid after failure-only guard. Default text size only. Human visual judgment pending. |
| Live window resizing | [resize diagnostic](device-handoff/resize-second-attempt.txt) | **Unverified tooling limitation:** two system-grabber attempts did not resize; activating required SpringBoard owner sends app Home and hides handle. Current window remains 834×1194. No pass or deferral inferred. Tiny 375×486 case remains owner-excluded, not a substitute for useful resizing. |

The representative synthetic route is near 0,0 with no base-map coverage. Compact
pending captures may show closely placed/overlapping waypoint labels during map
presentation; no map-rendering fix or full-map visual conformance is claimed. Map
source is unchanged. Earlier #269 captures also retain synthetic-label clipping;
this slice's reminder/disclosure/confirmation evidence does not validate real
chart coverage, map-label collision policy or physical sensor accuracy.

No second supported resize control is exposed by the available interaction tool.
Keep resize and human visual acceptance open in the PR; issue #270 is **not declared
complete**, and no acceptance, merge, release or closure is inferred.

## Live handoff

### Review remediation R1 (2026-12-02)

Follow-up [review](https://github.com/johnbenz13/NavigationFlight/pull/277#issuecomment-7350180641)
found that the first fix below covered nil closures but missed fractional completed
timestamps. It is superseded by comparing encoded closure representations with the
existing manifest encoder, whose ISO8601 precision is whole seconds. Exact journal
confirmation dates and the on-disk format remain unchanged; DTO equality removed.
Extended no-directory-write cases at +0.25 and +0.999 seconds both reproduced the
permission failure before the fix (`17:22:33`, 12 passed/2 failed). After the fix,
BuildProject including test targets passed (`BuildProject-Log-20261202-172314.txt`)
and [35/35 focused tests passed](r1-fractional-tests.txt), zero failures/skips,
including both fractional completed cases and all four interrupted-write barriers.
The completed cases additionally assert exact journal-derived closure timestamps.
Result: `Test-NavigationFlight-2026.12.02_17-23-14-+0200.xcresult`.
No presentation change; prior visual/resize acceptance limitations remain open.
`git diff --check` passed. Follow-up effort approximately 5 minutes: diagnosis/test
reproduction 2, implementation 1, verification 1, delivery 1. One avoidable narrow
test invocation selected only one parameter; suite-level runs covered all cases.

[Review finding](https://github.com/johnbenz13/NavigationFlight/pull/277#issuecomment-7349894277):
fixed unnecessary manifest replacement on reconciled completion reads. The helper
compares closure, navigation state and next sequence before writing; actual repair
still propagates write errors. No UI, schema encoding or recovery authority changes.

Verification ledger addition: BuildProject including test targets passed at
17:16:18; [focused results](r1-tests.txt), 33/33 passed, zero failures/skips, at
17:16:22 (`Test-NavigationFlight-2026.12.02_17-16-22-+0200.xcresult`). Includes
pending/suppressed packages with POSIX 0555 directories, a proven failed attempted
write, successful reopened reads/available classification and unchanged manifest
bytes; all four interrupted completion barriers also passed. `git diff --check`
passed. Existing rendered checks remain applicable to unchanged presentation code;
no fresh visual match or installed-binary claim is made by this storage-only fix.
Human visual acceptance and useful live resizing remain open in the matrix above.

Approximate remediation effort: diagnosis 2 min, implementation 2 min,
build/tests 1 min, evidence/delivery 2 min. No avoidable reruns.

[Final binary provenance](device-handoff/final-build-provenance.json): Debug simulator
build from `15:08:48`, executable SHA256
`5b656ebed0bb740610a93d4a60b547bd3e1a9df3e87d7a3c7b518d04484d65b7`.
AP01-iPad-11-Reference (07C2B017-8241-45BD-B859-E82C930C634F), 834×1194 portrait,
default text. App remains running with a fresh restored reminder. Device Hub is
open; select that device and View Screen if needed. Tap Complete Navigation →
Cancel, or Keep Recording → Recording → Complete Navigation. Confirm is explicit.

## Approximate effort and reruns

Approximately 35–40 minutes of active elapsed work across exploration/authority
(~8 min), implementation (~8 min), fixture/tool repair (~6 min), verification and
direct comparison (~12 min), delivery (~4 min). Device work overlapped main-agent
work; owner decision wait is excluded. Avoidable reruns: crash-test overload dispatch,
then the old exact GPS-label expectation, plus one failed build for missing `try`
at inline test callers. Failed screenshot exports were recovered from originals;
**no screenshot-only test reruns**. Two unsuccessful resize attempts remain tooling
evidence, not application failures or passing validation.

Final staged diff check initially flagged the literal single-space context lines
inside exported source.patch artifacts. Added the same issue-scoped `.gitattributes`
whitespace rule already used by #268/#269, preserving the original evidence bytes.
No application source or test input changed. Local documentation links and final
working-tree/staged diff checks pass.

Final staged diff check initially flagged the literal single-space context lines
inside exported source.patch artifacts. Added the same issue-scoped `.gitattributes`
whitespace rule already used by #268/#269, preserving the original evidence bytes.
No application source or test input changed. Local documentation links and final
working-tree/staged diff checks pass.
