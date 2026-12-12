# PR329 Finding1 catalog remediation

[Original independent Finding1](https://github.com/johnbenz13/NavigationFlight/pull/329#issuecomment-7656034733)
reviewed `d4ea6859760dcefed393470ec46186624137cc94`. This scoped fix restores
[approved catalog338:1398](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1398).
The earlier Back-row/native-section variation was unapproved and is superseded.
Human visual acceptance A7/B8 and Figma closeout remain pending John.

## Scope and implementation

Reuse [the issue scope](../README.md#validation-scope): default Large, iPhone16Pro
portrait and iPadPro11 portrait/landscape; relevant Reduce Motion, legibility,
semantic contrast and44pt controls. No Larger Text, new screen-reader audit or
phone-landscape exception was authorized. Existing support is preserved.

Only the chooser's catalog root changes. It uses the existing chooser ScrollView
composition to express12pt gaps and caption section headings consistently, rather
than the native List's larger headers/spacing and disclosure accessories. It
retains native NavigationLinks, the existing draft/controller/path, Save/Cancel,
and child Back to aerodromes. Root Save commits and Cancel discards; no separate
catalog-root return to the selected-only chooser is required by the approved
contract. No substitute header/footer navigation control was added. Selection
storage, imported plans, recording journals and Flight timing owners are unchanged.

Fresh design-context screenshots and metadata inspected:338:1398, panel340:2010,
and exact tall Row340:2020. Contract:22pt outer inset,12pt stack gaps,12pt semibold
uppercase secondary headings; tall68pt row with16pt internal horizontal inset,
body17pt title/subheadline15pt count, top separator and no trailing accessory;
13pt guidance footer. Cancel/Save remain64×48pt. Existing component rows in the
selected chooser remain unchanged.

## Captures and bounded comparison

All captures below use official LLHZ–LLIB fixture data in disposable libraries,
iOS27.2, the same Swift contents as this fix. Source baseline is d4ea685 plus the
committed remediation diff. [Runtime provenance and fixture identities](RUNTIME.md). Full-resolution PNGs and matching device hierarchies
are retained beside this file. Installed names/counts and catalog length are
dynamic; the full catalog requires scrolling beyond the four illustrative rows.

| State | Capture and hierarchy | Authority / result |
| --- | --- | --- |
| Phone catalog top | [PNG](phone-catalog-top.png), [hierarchy](phone-catalog-top.txt) |338:1398/340:2010/340:2020: compact heading and row treatment restored; no Back row or chevrons |
| Phone catalog bottom | [PNG](phone-catalog-bottom.png), [hierarchy](phone-catalog-bottom.txt) |338:1398 guidance footer restored and reachable at100% |
| Phone child after Back/reopen | [PNG](phone-child-retained.png), [hierarchy](phone-child-retained.txt) |CT-09 same draft retains selected Haifa chart |
| Phone root Save result | [PNG](phone-saved.png), [hierarchy](phone-saved.txt) |Two committed charts after child Back then Save at catalog root |
| Phone root Cancel result | [PNG](phone-cancel-preserved.png), [hierarchy](phone-cancel-preserved.txt) |Committed pair retained after deselect, browse and Cancel |
| iPad catalog portrait | [PNG](ipad-catalog-portrait.png), [hierarchy](ipad-catalog-portrait.txt) |Same catalog contents in existing402×560 panel; approved iPad panel rule345:1972 |
| iPad catalog landscape | [PNG](ipad-catalog-landscape.png), [hierarchy](ipad-catalog-landscape.txt) |Same content; native placement against approved314:297 map/side-rail composition |
| iPad catalog bottom landscape | [PNG](ipad-catalog-bottom-landscape.png), [hierarchy](ipad-catalog-bottom-landscape.txt) |Guidance footer remains reachable during landscape browsing |
| iPad root Save landscape | [PNG](ipad-saved-landscape.png), [hierarchy](ipad-saved-landscape.txt) |Same draft saved from catalog root after rotation |
| iPad child landscape | [PNG](ipad-child-retained-landscape.png), [hierarchy](ipad-child-retained-landscape.txt) |Selected child retained after Back/reopen with reachable header actions |
| Phone Reduce Motion | [catalog](phone-motion-catalog.png), [hierarchy](phone-motion-catalog.txt) |Child Back, root Save/Cancel remain usable with Reduce Motion enabled |

The implementing agent directly inspected the phone and both iPad orientation
captures, comparing changed catalog contents with live338:1398/340:2010/340:2020.
The existing iPad panel placement and surrounding console were preserved; no
new full-screen pixel-match claim is made for those unchanged regions. Header hierarchy, compact
section typography, tall-row treatment and guidance footer are restored. Runtime
rows measured358×68.3pt on phone and358×68.5pt on iPad and header actions64×48pt; the separator contributes a
fractional point to native rendering. Font metrics, installed Hebrew names and
native placement receive a bounded visual comparison rather than a pixel-identity
claim. Semantic colors are retained; inspected text is legible without obvious
clipping/overlap. No exhaustive contrast measurement is claimed. Owner judgment
is separate and remains pending.

## Verification

- Xcode BuildProject passed,4.471s, log `BuildProject-Log-20261212-190656.txt`.
- Final chooser live diagnostics:0 issues; final source compiled in the
  successful app build and test run.
- Focused Routine:13 `CockpitChartSelectionTests` plus
  `CockpitChartsUITests/testPhaseSelectionCancelClearReviewAndRelaunch` passed.
  The enhanced UI regression asserts44pt catalog rows, selected child retained
  through Back/reopen, catalog Cancel preserving committed choices, then existing
  phase/default, relaunch and review-entry behavior. No assertion was weakened.
- Result: `/private/tmp/issue-323-review-loop/remediation-focused-retry.xcresult`;
  matching log retained. Test invocation only: `SWIFT_ENABLE_BATCH_MODE=NO`.
  Original sandbox attempt exited74 before compilation due SwiftPM cache access;
  elevated retry passed without a source/project workaround.
- Four attachments were exported from the passing original result without rerun
  to `/private/tmp/issue-323-review-loop/remediation-test-export`, including
  original manifest, source.patch and provenance.json. Initial TestReport cache
  denial was recovered by permission retry against that same bundle.
- UI scope checker passed:366 classified tests, unchanged Routine/Deferred guards.
  All14 scope-tool regression fixtures passed; only reviewed source hash changed.
- Direct phone root Save/Cancel, child Back/reopen and Reduce Motion passed.
  Original Reduce Motion0 restored, with [before/enabled](phone-motion-enabled.png)
  and [restored](phone-motion-restored.png) captures/hierarchies retained.
- `git diff --check` passed before delivery.

Independent re-review, final owner-preview handoff and publication links are
recorded on PR329. This remediation does not approve or merge the PR or close323.
