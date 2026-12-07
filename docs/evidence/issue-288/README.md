# Issue #288 — empty Flight Plans Add

Implementation ready for human spacing/visual acceptance. Objective scoped checks passed; merge and acceptance remain owner decisions.

## Scope record

Base `5975792614579349a0806e078ed72be3649c665b`; branch
`feature/empty-flight-plans-add-spacing`. The owner's 2026-12-07 request authorizes
implementation, verification, commit, push and PR. The owner confirmed #286 was
closed by merged PR #290 (`5975792`); merge ancestry verified. Main was fetched,
fast-forward synchronized (0/0 divergence), and the branch created before edits.
GitHub's closing-PR relationship was absent; the owner supplied closing evidence.

Authority: [issue #288](https://github.com/johnbenz13/NavigationFlight/issues/288),
[product Behavior 1–3, 8–9](../../features/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS_SPEC.md),
[technical design](../../technical/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS-TECHNICAL-DESIGN.md),
[approved Figma 91:99 / 91:103](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=91-99).

Required: full-screen iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait,
default system text size, light appearance; importer/cancel, loading/error
preservation, legibility, contrast, non-color meaning and ≥44 pt touch regions.
AGENTS.md owner decisions dated 2026-11-26 and 2026-11-30 exclude Larger Text,
new screen-reader audits and phone landscape. Preserve existing scaling and
metadata. No exceptions. No new motion; native feedback remains system-owned.
Heading/amendment editors, map gestures, persistence and IMP-05 are excluded.
Historical mixed requirements retain ordinary usability checks only.

Skills: navigation-flight-implement, Figma design-to-code/SwiftUI translation,
swiftui-pro, device-interaction, PR writing and simulator handoff. Routine only.
No unresolved product/design decision; human runtime acceptance remains separate.
Later changes: none to product scope. Test readiness waits changed after native
Files-service diagnosis; no assertions or required device checks were removed.

## Implementation and visual contract

Only the center action uses `FlightActionButton(width: .intrinsic)` and native
plus/Add Label with title-and-icon style. `.contain` preserves the empty-state
container identifier while exposing child `empty-add-flight-plan`; toolbar keeps
`add-flight-plan`. Feature state, importer handler, ProgressView and errors retain
existing ownership. Component inventory and technical notes record this consumer.

Directly retrieved and inspected Figma frame 91:99 and action 91:103. The native
Apple Content Area specimen is Large / Bordered-Prominent / Title and Icon,
approximately 140×50 pt. Width is illustrative; no fixed app width is authorized.
Native controls own capsule, material, typography, symbol spacing and feedback;
ContentUnavailableView owns surrounding layout. The frame's annotations are not
app copy. No bitmap/SVG asset is required.

Pre-edit [screenshot](baseline-ipad-portrait.png) and [hierarchy](baseline-ipad-portrait.txt):
full-screen 834×1210 pt, default text, UUID library
`28800000-0000-0000-0000-000000000002`; Add measured 72×28 pt. Folder, heading,
copy and toolbar were intact. Capture session recovery required reattachment and
a fresh UUID relaunch; no source changes were used for that recovery.

Native palette observation on the early render: sampled sRGB white/platter
contrast approximately 2.88:1. The issue prescribes native semantic treatment,
not a numeric button-text ratio. No custom tint is introduced. Readability is a
bounded visual judgment, not blanket WCAG certification. Surrounding copy and
native toolbar are preserved rather than restyled or broadly certified.

## Acceptance matrix

| Criterion/state | Observable result / reproduction | Evidence and status |
| --- | --- | --- |
| Center Add — iPad portrait | Fresh UUID empty library; native intrinsic Large action, ≥44 pt touch bounds, unclipped plus/Add; Figma 91:99/91:103 | [Image](ipad-final/F2637BA0-50B1-4EF5-9D25-BBA8B35B4701.png), [geometry](ipad-final/geometry-portrait.txt): 97×50.5 pt; full screen 834×1210 pt; objective checks passed and native rule directly compared |
| Center Add — iPad landscape | Same native adaptive sizing rule, surrounding layout retained | [Image](ipad-final/B0E2AE2E-672E-4D61-8954-91AC0F7C304E.png), [geometry](ipad-final/geometry-landscape.txt): 97×50.5 pt; full screen 1210×834 pt; objective checks passed and native rule directly compared |
| Center Add — phone portrait | Same rule, 96.7×50.3 pt, full screen 402×874 pt | [Image](phone-final/2BA7ECC0-EA7A-40DB-81B6-0F97F08D5545.png), [geometry](phone-final/geometry-portrait.txt); objective geometry passed; directly inspected native-rule match, human spacing acceptance pending |
| Both Add controls / cancel | Distinct identifiers; each opens native importer, cancel returns to no rows and usable controls; next entry reopens importer | Phone [center importer](phone-final/99CB7A45-EE7C-4EDD-9C96-7A649CB4F68C.png), [toolbar importer](phone-final/FBFCBA3C-18DB-401B-8303-1818FACCC52F.png), [after cancel](phone-final/BC32EE64-A513-4F39-AA71-9F7A53866B0D.png); passed on both devices and both iPad orientations; [iPad provenance](ipad-final/provenance.json) retains all native importer/cancel captures. One portrait toolbar capture caught a gray transition and is not counted as a settled visual match; [settled supplemental toolbar capture](toolbar-importer-portrait.png) and [provenance](toolbar-importer-portrait-provenance.txt) inspected directly |
| Loading / invalid import | Existing held-request fixture replaces center Add with spinner and disables toolbar; same-library cold relaunch restores actions. Invalid bytes and injected store failure show no false success | [iPad loading](ipad-loading/6624796A-6595-4DC9-8DAF-896B4D7C5858.png), [phone loading](phone-loading/C0E0335A-DF91-4967-86C4-D0857E537564.png); focused preservation checks passed on both devices |
| Surrounding folder, copy, navigation, toolbar | Existing ContentUnavailableView and native navigation remain; no new persistence/success semantics | Phone before/after-cancel images directly inspected; iPad [portrait](ipad-final/F2637BA0-50B1-4EF5-9D25-BBA8B35B4701.png) and [landscape](ipad-final/B0E2AE2E-672E-4D61-8954-91AC0F7C304E.png) directly inspected; surrounding UI retained |
| Inventory / human acceptance | Consumer mapped to shared family; exact-node evidence documented | Inventory/technical notes updated; human rendered-spacing acceptance **unchecked** |

## Verification ledger

All UI launches use `launchFlightPlans` → fresh UUID library → `launchForTesting`
with default Large. No seeds for visual empty states. iPad-only orientation array
excludes phone landscape. Inventory/helper paths and mixed-orientation hashes
were reviewed. Loading uses the existing held-request flag, removed before
same-library relaunch. Invalid input uses existing invalid bytes/store failure.

| Inputs / revision | Check | Result / retained artifact |
| --- | --- | --- |
| 5975792 + scoped changes | UI scope generator/consistency; deliberate-failure guard tests | Passed: 326 classified methods, 14 guard tests. Final consistency rechecked; policy code unchanged |
| Same | Live Swift diagnostics; Xcode app build | 0 diagnostics; app build passed. Final Xcode BuildProject passed in 30.003 s, zero errors; retained `.generated/issue288-final-build.log` |
| Same / first build-for-testing | All-target compilation | Failed in unchanged FlightRecordingEngineTests.swift:742 (implicit nonisolated actor diagnostic). Later focused compilation and both domain tests passed without modifying that source; no full-suite pass claimed |
| Same / iPad 17:12 result | Fresh empty state | Failed inherited parent identifier; runtime showed new 97×50.5 pt button. `.contain` fixed child identifier propagation. Assertions retained |
| Same / iPad 17:17, 17:41; phone initial | Native importer readiness | 5/15-second waits failed. Original failure hierarchies showed healthy picker by collection time; manual center/cancel/toolbar reopen passed. Native service readiness, not importer logic, changed |
| Same / phone initial | Loading/relaunch and invalid input/store failure | 2 passed, 1 unrelated picker failure; [loading provenance](phone-loading/provenance.json). Passing checks reused |
| Same / iPad 17:41:53 | `AppFeatureStateTests/staleFlightPlansCompletion()`, `importFailurePreservesRecords()`, UI `testInvalidInputAndPersistenceFailureShowNoFalseSuccess()` | 3 passed; [retained result summary](domain-and-import-results.json). New loading method had no result in Xcode's cached plan; explicit CLI selection used later |
| Same / `.generated` recovered evidence | UI `testFreshLaunchShowsEmptyFlightPlans()` on iPad | Prior 60-second readiness run passed portrait/landscape (98.753 s). Its /private/tmp bundle and unexported screenshots did not survive interruption. Recovery reran only this capture flow using the existing binary and passed; retained result `.generated/issue288-ipad-evidence.xcresult`, log same stem, [export provenance](ipad-final/provenance.json) |
| Same / iPad explicit CLI | UI `testEmptyFlightPlansLoadingPreservesActionsAfterRefresh()` | Passed (47.360 s); [provenance](ipad-loading/provenance.json). Separate fresh-state run failed at 30-second native readiness, so final bound is 60 seconds |
| Same / phone final, 30-second readiness bound | UI `testFreshLaunchShowsEmptyFlightPlans()` | Passed (103.219 s); [provenance](phone-final/provenance.json). Final test's only later change extends readiness to 60 seconds; phone behavior/assertions unchanged, pass remains valid |
| Same | `git diff --check` | Passed; final pre-commit check required |

Exports use shared full-screen capture and original-result exporter. Source patches
record export-time working state rather than inferring test-time source. Original
/private/tmp bundles vanished across interruption; retained manifests/summaries
remain, but no claim is made that those original bundles remain recoverable.
The surviving Xcode domain/import bundle is under DerivedData/Logs/Test at
`Test-NavigationFlight-2026.12.07_17-41-53-+0200.xcresult`.

## Reruns and effort

Avoidable: missed parent-identifier propagation caused one failing run; phone
execution began before picker diagnosis completed and repeated the short-wait
failure; CLI domain filters initially omitted parentheses and selected no domain
methods (later exact identifiers passed). Increasing readiness bounds in stages
caused extra iPad failures before the 60-second run passed. Disabling coverage
collection triggered an avoidable full rebuild; the resulting binary was reused.
Host inspection showed substantial concurrent simulator-service CPU activity.

Necessary recovery: reattach disconnected capture service; recover exports from
original complete Xcode bundles rather than incomplete ActionArtifacts copies;
rerun only iPad capture after the interruption removed its /private/tmp result.
No passing phone, loading, domain or import-error check is rerun for that recovery.

Approximate active effort: exploration/readiness/design 10 min; implementation and documentation 10 min; fixture/tool diagnosis and repair 20 min; verification/evidence 15 min; delivery/handoff 5 min. Build/test waiting and owner wait are excluded. These are estimates, not instrumented billing. Human visual acceptance, merge and closure remain separate decisions.

Direct final comparisons: native capsule height differs from the 50 pt specimen
by ≤0.5 pt (1 pt native-rendering tolerance). Intrinsic widths are 97 pt on iPad
and 96.7 pt on phone; the Figma 140 pt width is explicitly illustrative. System
plus/text spacing, body-sized unclipped label and centered content placement match
the native component rule on each baseline variant. Treatment/readability is a
bounded side-by-side judgment; human rendered-spacing acceptance stays unchecked.
Phone importer and both settled iPad landscape importer images were also inspected
directly. iPad portrait center importer is settled; toolbar portrait gray transition
is retained transparently and supplemented by the settled manual capture above.

## Live simulator handoff

Verified final Debug application on UIEvidence-iPad, iPad Pro 11-inch (M5),
UUID `0F915431-D1D4-4A72-A07C-19BF5914ABD6`, iOS 27.2, default Large, portrait.
Entry: fresh empty library `28800000-0000-0000-0000-000000000099`, Flight Plans.
App: `DerivedData/NavigationFlight-dfguishsfjjxnvfpjmqicxhohumt/Build/Products/Debug-iphonesimulator/NavigationFlight.app`,
bundle `com.bensaidj.NavigationFlight`, checkout `/Users/john/Code/Aviation/NavigationFlight`.
Device Hub opened from active Xcode's `Contents/Applications/DeviceHub.app`.
Select UIEvidence-iPad and View Screen if it is not the visible device. The app is
left running; tap center Add or toolbar Add to review importer/cancel. Current
process launch and screenshot verified; screenshot retained at
`.generated/issue288-owner-preview.png`. Supplemental native-picker session was
closed before relaunching this owner preview. No acceptance inferred from handoff.

Candidate production-view SHA-256: `199533143917f06e131631281317f386e72ec2932ead9883ffc01970676181ac`.

Evidence source patches are stored losslessly as `source.patch.gz`; decompress with `gzip -dc source.patch.gz`. Each adjacent `patch-archive.json` records original and archive SHA-256 hashes. Compression preserves unified-diff context bytes while avoiding false whitespace errors when the patch itself is staged as repository text.

## Review and integration update — 2026-12-07

Owner requested resolving conflicts and merging if nothing remained after the
[no-findings review](https://github.com/johnbenz13/NavigationFlight/pull/306#issuecomment-7490096709).
In this conversation, after inspecting the rendered button, John chose “let's go
with Apple standard instead”; retain native spacing without custom padding.
This records the owner disposition of the spacing concern separately from the
reviewer's objective comparison. The original pending-acceptance entries above
remain historical evidence of the implementation handoff.

Scope remains the existing record: default-size iPad portrait/landscape and phone
portrait; no new motion, Larger Text or screen-reader work. Integration adds no
new product requirement or exception. Main `e24b5ee` adds map functionality;
its Flight Plans changes concern populated-plan inspection, not this empty-state
control. The only textual conflict was inventory metadata. Preserve both the
new main classifications and this branch's orientation-path registration;
reviewed source hashes now describe the combined sources. Shared native action
and empty-state test/assertions are unchanged, so passing device checks above
remain valid and were not rerun.

| Integration revision | Check | Result |
| --- | --- | --- |
| 77a27b6 + main e24b5ee | Inventory generation/consistency | Passed, 340 classified methods |
| Same | UI scope guard regression tests | 14 passed |
| Same | Xcode BuildProject | Passed, zero errors, 30.979 s; BuildProject-Log-20261207-194403.txt |
| Same | PR diff against updated main, conflict-marker and whitespace checks | Passed before integration commit |

No review findings required a code fix. Owner merge authorization is separate
from the review. Additional active integration effort approximately 5 minutes;
no application test reruns or avoidable build reruns in this phase.
