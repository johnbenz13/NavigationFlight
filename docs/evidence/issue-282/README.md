# Issue #282 — routine and deferred execution

## Validation scope record

- Task/revision: #282, baseline `ac328fff52c1b86f1afd70eb507a4909d5a0d89a`; record here.
- Authority: issue #282 and its complete discussion (no comments at preflight), AGENTS.md owner decisions dated 2026-11-26 and 2026-11-30, docs/agents/validation-scope.md, IMP-01. Prerequisite #281 closed by #284, merged into main; merge ancestry checked, main synchronized (0/0), clean tree before branch creation.
- Exceptions: none. Explicit deferred plan selection permits discovery only; live deferred execution requires later owner authorization.
- Required: inventory all four UI suites and transitive helpers; protect operational assertions; explicit plans and launch guards; consistency positive/negative fixtures; test discovery including parameterized domain tests; app/UI build; representative cockpit/chart/download and mixed recovery tests at default size on iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait. Inspect retained runtime screenshots early; no visual design-match claim.
- Excluded: live Larger Text/speech/description audits (current owner decisions and #282). Preserve existing support and checks for opt-in. No production changes, global simulator text settings, orientation policy changes (#283), redesign/Figma nodes or pixel comparisons (explicit #282 exclusion), broad test reorganization (IMP-09).
- Mixed historical requirements: retain default-size operational assertions and ordinary hierarchy queries, fixtures, failure injection, identifiers, orientation behavior, and touch bootstrap disabling inherited VoiceOver. Preserve deferred variants with truthful descriptions and state restoration.
- Skills: navigation-flight-implement; swift-testing for test boundaries (XCUITest remains XCTest); diagnosing-bugs for failed checks; device-interaction for bounded simulator baseline repair; PR skill at delivery. Exact tests selected after body/helper inventory below.
- Unresolved owner decisions: none at preflight. Human acceptance and merge remain owner decisions.
- Later changes: no scope changes. Restored simulator Full Screen Apps baseline after retained artifacts proved inherited windowing mode; no text-size/VoiceOver change. Added explicit plan variable-expansion target after build-only probe; runtime selection/default inputs unchanged.

## Acceptance matrix

| Criterion | Observable result / verification | Status |
| --- | --- | --- |
| Complete classification | Inventory of all discovered methods plus helper/override purpose and protected routine requirements | Passed |
| Explicit routine/deferred partition | Plans, scheme, focused invocation guard, positive/negative consistency fixtures | Passed |
| Default launches across four suites | Central launch policy and static consistency validation | Passed |
| Preserve mixed operations | Default-size cancellation/offline and chart endpoint regression coverage | Passed |
| Consistency failures detected | Positive fixture; unclassified/plan/override deliberate failures | Passed |
| Discovery intact | Xcode discovered identifiers/configurations including parameterized domain tests | Passed |
| Build/runtime coverage | App/UI build; baseline device interactions and screenshots | Passed |
| Guidance/evidence | Exact focused/opt-in commands, retained logs, diff check | Passed |

## Verification ledger

All Xcode paths below share the retained root
`/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/028DCFB4-DE2A-4363-9459-3A8FBBFBE91E/`.
Original result bundles remain under `RunSomeTests/`; successful console/build
logs are retained in `logs/` (large originals gzip-compressed losslessly; use `gzcat logs/<name>.txt.gz`). Test-time source was baseline plus the working
changes captured by each export's `source.patch`; generated/untracked inputs are
supplied by this implementation and listed in provenance. Final source review
hashes are in the inventory.

| Revision / fixture / settings | Check | Result / artifact |
| --- | --- | --- |
| Working policy; host only, no app or accessibility services | Consistency/guard fixtures | 11 passed, including real Swift launch-policy executable, unknown test, inconsistent plan, unauthorized size, raw launch, stale helper/shared-policy review and incomplete helper inventory |
| Working plans; no live deferred checks | Xcode discovery | Routine: 959 enabled (694 domain + 265 UI), 51 disabled. Deferred: 51 enabled, 265 disabled; domain target absent. All identifiers and source discovery paths in `selection.json` |
| Initial UI-test build | Xcode BuildProject | Failed once because Xcode had not yet synchronized new generated source; second attempt found unnecessary launch-helper actor annotation. Diagnosed from compiler inputs; removed annotation. No application defect |
| Phone, iOS 27.2; final launch policy | App + UI-test build | Passed, `logs/BuildProject-Log-20261205-144907.txt.gz` |
| AP01-iPhone-16-Pro, default, portrait; available→background→offline, UUID library preserved | Mixed download cancellation/offline recovery | 1 passed; `14-49-11` original result and console log. Export `phone-download-recovery/`; directly inspected default-size unavailable status, last-seen edition and Check again |
| Deferred plan, no owner authorization; iPhone | Direct/focused guard probe | 1 skipped in setup, 0 application-under-test launches/audits (the test runner itself launched). `14-50-43` original result and console log. This verifies denial, not an accessibility pass |
| AP01-iPhone-16-Pro, default portrait; cockpit/chart/download/overlap fixtures | Seven focused UI regressions | 7 passed: active-leg chart return, known empty arrival, original chart, confirmation/cancel, native occurrence, multiple overlap, Edit/Rejoin/Cancel/Outside. `14-51-09` original result and console log. Directly inspected `phone-cockpit-charts/` panel and returned map |
| Final shared capture implementation; iPad target | App + UI-test build | Passed, `logs/BuildProject-Log-20261205-145700.txt.gz` |
| UIEvidence-iPad, iOS 27.2, default, portrait/landscape; inherited windowed app mode | Initial iPad UI + domain/parameterized batch | 15 passed / 3 failed; `14-57-11` original result; `logs/ipad-initial.txt.gz`. Domain/persistence assertions and 7 parameter invocations passed. Chart app-bounds rotations timed out twice; background test observed Update installed rather than canceled |
| Same retained failed result, no test rerun | Failure diagnosis | Chart recording confirms narrow window after rotation; download hierarchy reports 455 × 837 window and Update installed. Device interaction reproduces narrow window in Flight Plans independently. This is simulator/window baseline evidence; no production fix made. Extraction: `/private/tmp/issue282-rotation`, `/private/tmp/issue282-background` |
| UIEvidence-iPad, same source and fixtures; Full Screen Apps mode, default portrait/landscape | Final baseline UI batch | 8 passed / 0 failed; `15-36-28` original result; `logs/ipad-final.txt.gz`. Covers all four suites, active-leg chart return, empty arrival, both chart rotations, background/offline recovery, download install/offline PDF and confirmation/cancel |
| Same final result, no reruns | Exported full-screen screenshots | `ipad-cockpit/` (portrait + landscape), `ipad-chart-library/` (portrait list + landscape PDF), `ipad-downloads/` (landscape installed + offline PDF), `ipad-cockpit-charts/` (landscape viewer). All 7 directly inspected; correct pixel orientations validated by exporter |

| Final Routine plan, final source | Xcode BuildProject(buildForTesting: true) | Passed; `logs/build-final.txt.gz` |
| Final plans; configuration only, no test execution | Explicit opt-in environment | Build passed. First probe exposed missing variable-expansion target; fixed from Apple documentation and verified expanded authorization. Reset to empty afterward. `opt-in-configuration.json`, `logs/opt-in-build.txt.gz`, `logs/opt-in-reset.txt.gz` |

The first iPad run inherited Settings → Multitasking & Gestures → **Windowed
Apps**. A bounded device-interaction check reproduced a narrow 455 × 834 window
in Flight Plans, independently of these fixtures. Changing only that simulator's
mode to **Full Screen Apps** restored 834 × 1210 portrait / 1210 × 834 landscape.
The same eight UI tests then passed without source changes, resolving all three
failures. No global text-size/VoiceOver settings changed. This baseline correction
is required when reusing a simulator previously used for live-resize evidence.

Passing phone behavior remains valid after capture-only extraction and iPad-only
orientation restrictions. The 10 passing domain invocations (including 7 expanded
parameter cases) were reused. Deferred live checks remain unexecuted.

## Screenshots and limits

Each export contains its original manifest, source patch and SHA-256/device/test
provenance. Phone screenshots were inspected before broad iPad verification;
final iPad screenshots were directly inspected after baseline correction. They
establish rendered states and supported interactions, with no Figma conformance
claim. Synthetic cockpit labels retain existing ellipses; no product typography
or layout was changed in this task.

No full application suite or live deferred audit was run. Explicit plan selection,
negative guard invocation and host fixtures establish partitioning. Additional
window sizes and Reduce Motion remain relevant separately selected coverage
branches, not a new exhaustive matrix. Existing historical skips remain visible.
Human acceptance, PR approval, merge and issue closure remain owner decisions.
Local documentation validation checked 80 relative references (0 missing);
`git diff --check` passed after correcting the evidence index EOF whitespace.

## Approximate effort and reruns

Approximate active effort, excluding owner/tool approval waits: exploration and
scope 5 min; implementation/inventory 12 min; fixture/tool diagnosis 8 min;
verification/evidence 16 min including test/build waiting; delivery 5 min.
The phases overlap in wall time.

Avoidable reruns: two early compiler retries (file synchronization and unnecessary
actor annotation, under 1 min); one eight-test iPad UI batch (about 4 min) because
window mode was not checked before launch. Diagnosis used original attachments
and a bounded device check before rerunning. Export permission/cache recovery did
not cause any test rerun. Video inspection needed a native decoder after ffmpeg
was unavailable, and filesystem access for decoding; no source changes resulted.
Passing phone/domain checks were not rerun. Configuration-only opt-in builds establish positive expansion and reset without deferred execution. One focused rebuild corrected the missing expansion target (about 4 sec). Runtime inputs and selected methods were unchanged, so passing UI/domain checks were reused.
