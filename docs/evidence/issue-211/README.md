# Issue #211 · Fly an Armed amendment

Working acceptance matrix and verification ledger. Human visual acceptance and
merge remain John's decisions. Branch: `feature/fly-an-armed-amendment`, base
`064f3bc` (synchronized with origin/main).

## Authority and scope

- [Issue #211](https://github.com/johnbenz13/NavigationFlight/issues/211).
- [Approved product, FA-01–05/07/10–11](https://github.com/johnbenz13/NavigationFlight/blob/46de2ac82d85a04efababed1f82253546667eac5/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md).
- [Approved technical agreement](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md).
- [Approved design/reuse contract](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24).

John clarified during implementation: AC3 verifies committed-state recovery here;
FT-09's boundary Undo/restart/re-report cases belong to #210. No boundary Undo,
schema 5, successive amendments, preparation redesign or Debrief/export changes.
Prerequisites #207/PR #219 and #232/PR #250 are merged into main; ancestry checked.

## Acceptance matrix

| Criterion | Observable result / fixture | Verification | Status |
| --- | --- | --- | --- |
| AC1 | Shared successor through prefix, scheduled departure, replacements, retained suffix, final completion; stable occurrence IDs and accepted values | Both adapter projections, 16 deterministic successor/recovery cases | Objective checks passed |
| AC2 | Unarmed/preview/focus/disarm preserve Flight, timer and journal; disarm restores original successor | Unit target + normal disclosure UI interactions | Objective checks passed |
| AC3 | Automatic/manual scheduled handoff; normal controls, start checklist, revisions/cues, rejoin and disk recovery | 16 disk/route cases + Manual/Assisted portrait and final landscape UI | Objective checks passed; human usability acceptance pending; Undo excluded by owner |
| AC4 | Captured Manual has no aids after Check; recovered Assisted accepted duration drives marks, drift off hides only drift | Unit target + inspected Assisted drift on/off/recovery and Manual captures | Objective checks passed; human visual acceptance pending |
| AC5 | Solid teal replacements, ordinary retained, grey dashed bypass, active emphasis, legible boundaries; no duplicate preview overpaint/camera takeover | Pure role/style checks and exact-node screenshots | Pending human visual approval |
| AC6 | Position Check uses shortened/replacement/retained geometry; GPS never reports boundaries; supported resizing/Reduce Motion | 16 operational geometry/GPS cases + actual Reduce Motion, rotation, live resize and touch checks | Objective checks passed; human usability acceptance pending |
| AC7 | Ordinary flight/preparation regressions and canonical delivery contracts | Scoped regressions, final build/diagnostics, links and diff check | Scoped checks pass; known unrelated unit failure and interrupted keyboard automation remain; software-keyboard overlap unverified |

## Visual state trace and pre-edit contract

All nodes below are in `xWhkbk6rNMsqXG8oSLUoLQ`, retrieved during this implementation.
The 23:24 explicit reuse contract governs unchanged controls; chart artwork and
route coordinates are illustrative, not assets to replace the runtime chart.

| State / criteria | Authority | Reproduction | Visual contract |
| --- | --- | --- | --- |
| Armed closed / AC1–2/5 | FA-02/03, D02 8:24 | Scheduled accepted route, before departure report | Solid teal accepted segments, grey dashed bypass; existing grey pencil, no status card; shared horizontal disclosures |
| Next open / AC1–2/5 | FA-03, C01 14:25 | Open Next at departure; focus then close | Existing NextLegPreparationCard geometry/copy/controls; accepted 087°/03:20, no added explanation |
| Manual Ready / AC3/5 | FA-02/04, C02 14:115 | Reach departure under Manual | Untimed regular Ready, Start leg, no premature checklist capture |
| Active / AC3–5 | FA-04/07, C03 17:24 | Start replacement | Solid teal with existing 6-point active emphasis; Manual has no aids; existing instruments/actions |
| Identified / AC3/5 | FA-04/05, C04 17:114 | Identify last replacement | Normal Reach, Next resolves retained suffix, teal stays solid |
| Rejoined / AC3/5 | FA-05, C05 19:24 map only | Reach rejoin | Retained route uses ordinary styling; Undo notice excluded (#210) |
| Assisted drift on/off / AC4–5 | FA-07, C08 22:24 / C09 22:137 | Captured Assisted with edited duration, toggle drift | Existing minute-mark geometry uses accepted duration; only thin reference arms disappear |
| Recovery / AC3–5 | FA-10, 23:24 reuse | Cold Continue at saved pending/Ready/active/retained states | Same regular shell, captured values/provenance; no recomputation from Settings |
| Adaptive / AC5–6 | FA-04, 23:24; phone 207:876 / landscape 207:961 in yvLXb8bUFBiZHqsag4hq6I | iPad portrait/landscape and iPhone Pro portrait | Preserve native fonts, touch controls, horizontal disclosure scrolling, long-content wrapping, keyboard avoidance and Reduce Motion |

Palette and geometry come from existing map style/overlay components: replacement
teal RGB (0, .42, .41), bypass grey (.39, .41, .43), ordinary retained blue;
3.5-point contextual lines, existing 6-point active emphasis, white casing.
Boundary label text uses the existing scaled 13-point caption badge. Camera and
map coordinates remain adaptive; there is no screen-coordinate route layout.

## Verification ledger

| Revision | Check / settings | Result | Retained evidence |
| --- | --- | --- | --- |
| 064f3bc | Baseline `testAmendmentLifecycleBadgeStaysArmedUntilManualStart`, AP01-iPad-11-Reference, portrait, default text | 1 passed; Armed/Manual Ready/Flying captures inspected. Discrepant: pending teal dashed; active replacement blue; generic preview overpaint | Original `Test-NavigationFlight-2026.11.29_20-09-05-+0200.xcresult` under ActionArtifacts/0FD27E2C-F9D0-43C2-91A1-EB4D51179497/RunSomeTests; [retained export](baseline/provenance.json) |
| 064f3bc | `git diff --check` | Passed | Clean branch |
| Candidate working tree | Xcode BuildProject, including build for testing | Passed; latest app-source build 20:37:42 | ActionArtifacts/0FD27E2C-F9D0-43C2-91A1-EB4D51179497/BuildProject/BuildProject-Log-20261129-203742.txt |
| Candidate before hot-reload fix | Full app unit target, `xcodebuild -only-testing:NavigationFlightTests`, primary iPad | 593 passed, 1 failed, 0 skipped. All 16 Armed successor/recovery cases passed, including both modes/policies, same-leg/interior/final rejoin, accepted overrides/provenance and synthetic Position Check/GPS | `/private/tmp/issue211-unit.xcresult`, `/private/tmp/issue211-unit.log`, [retained summary](unit-summary.json) |
| Candidate working tree | New map-style tests, Xcode RunSomeTests | 3 passed | Test-NavigationFlight-2026.11.29_20-37-42-+0200.xcresult under the same ActionArtifacts RunSomeTests directory |
| Candidate working tree | Manual portrait end-to-end through completion | 1 passed | Test-NavigationFlight-2026.11.29_20-29-41-+0200.xcresult; `manual-portrait/` export. Armed image has the subsequently corrected duplicate boundary label; other images retain inspected early-state evidence |
| Candidate working tree | Assisted portrait initial run | 1 passed; full map drift comparison initially obstructed by tools panel | Test-NavigationFlight-2026.11.29_20-32-30-+0200.xcresult; `assisted-portrait/` |
| Candidate working tree | Assisted portrait corrected map captures + supported iPad Accessibility Medium + landscape normal controls/recovery | 2 passed, 1 failed. Assisted and supported text passed. Landscape passed checklist, heading commit/cancel, ETA cancel, accepted notes and ordinary controls before failing cold camera restoration | Test-NavigationFlight-2026.11.29_20-38-48-+0200.xcresult; log `test-console-log-2026-11-29T20-38-48+02-00.txt`; corrected captures in `assisted-map/` |
| Candidate | Landscape final flow with approved recovery contract | 1 passed; ordinary controls, live camera preservation, Continue, rejoin, completion | `Test-NavigationFlight-2026.11.29_21-36-40-+0200.xcresult`; `manual-landscape/` |
| Candidate | iPhone 16 Pro portrait, default text: new Manual and Assisted flows + ordinary Next preview | 2 passed; ordinary preview failed because legacy direct tap targeted offscreen horizontally scrolling button | `Test-NavigationFlight-2026.11.29_21-38-27-+0200.xcresult`; `iphone-manual-final/`, `iphone-assisted/` |
| Candidate | iPhone ordinary Next preview after test-only disclosure-strip reveal | 1 passed | `Test-NavigationFlight-2026.11.29_21-41-54-+0200.xcresult` |
| Candidate | Independent device pass, primary iPad, actual Settings Reduce Motion ON, long source names; portrait→landscape and native window resize | Passed normal departure/active controls, accepted inspection, pan/pinch and adaptive layout. Window 431×866 at (202,107); full portrait 834×1194, landscape 1194×834 | [Device manifest](device-verification/manifest.json), screenshots and hierarchies in `device-verification/` |
| Candidate | Existing Assisted preparation + maximum-iPad-text optional-note keyboard regression | Preparation passed (114.852 s). Keyboard automation interrupted after over 13 minutes of repeated shared-helper reveal queries; no keyboard assertion was reached. Not a pass. Direct maximum-text long-note entry/Done/save succeeded with required values unchanged; software-keyboard overlap remains unverified | Original `Test-NavigationFlight-2026.11.29_21-45-45-+0200.xcresult` worker stdout; interrupted run and device diagnosis retained in `device-verification/` |
| Candidate final app source | Xcode BuildProject + focused reload/ordinary preview/map styles | Build passed (4.283 s); 5/5 tests passed: real hot reload + exact camera, ordinary Next preview, three map-style cases | `BuildProject-Log-20261129-222040.txt`; `Test-NavigationFlight-2026.11.29_22-20-40-+0200.xcresult`; [reload image](reload-passing/24B2B08B-BEA5-48C3-9FFB-308355B8B099.png) |
| Candidate final app source | Xcode live diagnostics: successor, Cockpit adapter/view, native map | 0 issues in all four files | XcodeRefreshCodeIssuesInFile responses during final validation |


| e2914c1 follow-up baseline | Existing Manual end-to-end, 22:35:42 | 1 passed; demonstrated original coverage omitted map bearing | Original `Test-NavigationFlight-2026.11.29_22-35-42-+0200.xcresult` |
| e2914c1 + regression assertion | First replacement track-up, 22:36:58 | Failed: actual bearing 22.9439425°, expected geometric track 81.59069° ±0.01 | Original `Test-NavigationFlight-2026.11.29_22-36-58-+0200.xcresult` |
| Follow-up camera fix | BuildProject + focused first replacement test, 22:37:56 | Build passed (4.335 s), 1/1 test passed; actual native camera track asserted | Original `Test-NavigationFlight-2026.11.29_22-37-56-+0200.xcresult`; [track-up screenshot](track-up-fix/5C1D8D84-8157-4CEC-AAF9-31883E43475E.png), [provenance](track-up-fix/provenance.json) |
| Follow-up camera fix | Independent Automatic progression, primary iPad portrait/default text, actual Settings Reduce Motion OFF/ON | OFF intermediate video frames visibly rotate; settled active leg vertical. ON reaches same vertical framing immediately. Root directly inspected selected frames. | [OFF clip](follow-up-camera/reduce-motion-off.mp4), [ON clip](follow-up-camera/reduce-motion-on.mp4), [manifest](follow-up-camera/manifest.json) |

## Approved camera recovery scope

The landscape test deliberately pans the active replacement, terminates, and
Continues. Its map-center latitude changes from 32.1724660768396 to
32.15414876354454 (assertion tolerance 0.000001 degrees). This diagnosed an existing cold-recovery behavior. No production camera-persistence change has been applied.

Diagnosis: `CockpitView` keeps `preservedMapCamera` and camera ownership in
view-owned `@State`; `RecordingCockpitContext` durably stores checklist captures
and drift visibility, but no camera. MapLibre's initial render restores a camera
only when a live `initialCamera` and user-controlled flag exist; otherwise it
focuses the current leg. This is also the base revision's storage model.

Owner approval (2026-11-29, implementation conversation): retain the existing
current-leg framing after cold recovery. Verify user-controlled camera ownership
and framing within the live session; durable pre-restart camera restoration is
separate scope. The landscape test now checks live preservation across Map tools
and verifies default ownership after Continue. Its final landscape rerun and iPhone flows passed.
Actual Reduce Motion and resizing passed; delivery and human acceptance remain pending. No human visual approval
is implied by this scope decision.

The unrelated unit failure is `FlightRecordingLibraryTests/corruptPackageDetail`:
expected “Unavailable recording”, actual “Unreadable recording”. The test and
implementation match `main` exactly (`git diff main --` both files is empty), and
the same mismatch is recorded in #220/PR #221. It is outside this ticket.

Avoidable verification work so far: malformed synthetic frequency-phase keys,
incorrect ordinary/boundary event-ID counts and a final-state loop caused three
focused test reruns; assuming recovery reopened a collapsed checklist caused one
UI rerun; failing to close Map tools before drift captures caused one capture
rerun. The first focused Xcode call did not discover the new test until refreshing
the test list; later calls selected one cached parameter case, so the broad
xcodebuild run explicitly verified all 16. The camera failure exposed a scope/authority question resolved by explicit owner
approval; the revised live/cold assertions passed.

The first screenshot export hit the documented TestReport cache permission error;
the authorized retry recovered both images from the original bundle. No test
rerun. A guessed image filename failed to open; manifest filenames were then used.
Owner-wait time is excluded from active effort.

## Rendered comparisons

The agent directly inspected the referenced Figma frames and screenshots below.
“Matched” records the stated map/reuse rule supported by those artifacts;
John's product/design acceptance remains pending. Runtime chart artwork and route
positions are illustrative per 23:24, so no screenshot-wide pixel equivalence is
claimed. Layout adaptations follow the existing app components.

| Authoritative node / rule | Simulator screenshot | Agent result |
| --- | --- | --- |
| D02 8:24: solid Armed segments, grey dashed bypass, unchanged pencil/disclosures | [Armed](assisted-portrait/760F4618-1BDE-4CEF-AF8B-D3ECB170250E.png) | Matched (agent; human acceptance pending); early duplicate label corrected |
| C01 14:25 and 23:24: existing Next card, accepted values and focus action | [Next](manual-portrait/9A1E726A-0851-4EA3-BAF8-C5574324BD25.png) | Matched (agent; human acceptance pending); no second status card |
| C02 14:115: untimed Manual Ready | [Ready](manual-portrait/92AE5393-0219-44AE-9F77-8CB7FF30028F.png) | Matched (agent; human acceptance pending) |
| C03 17:24: active teal, no Manual aids | [Active](manual-portrait/EA502EE4-EAC3-4D78-A319-624395A02059.png) | Matched (agent; human acceptance pending) |
| C04 17:114: ordinary identified/reached controls | [Identified](manual-portrait/85306821-F451-4ECD-918A-60287F20685E.png) | Matched (agent; human acceptance pending) |
| C05 19:24: ordinary retained styling; Undo notice excluded | [Retained](manual-portrait/6B699EDD-2DEB-441C-849C-4CFD0A632C1A.png) | Matched (agent; human acceptance pending) map rule |
| C08 22:24 / C09 22:137: accepted-duration marks, drift visibility | [On](assisted-map/99717096-26A2-441E-8E8E-2C703C530CD6.png), [Off](assisted-map/498D3C75-39B4-4A18-AFBA-7E183A7E75B8.png), [Recovered](assisted-map/D604991D-D347-4ABC-9EFE-B05918311F07.png) | Matched (agent; human acceptance pending); minute marks remain when drift is off |
| 23:24 and reuse 207:961: landscape map/instrument split | [Landscape](manual-landscape/BD784ACD-F4D9-4600-AD02-14D97CD335D9.png), [Continue](manual-landscape/07E40E42-707E-4EFD-8349-8B48B1B29156.png) | Matched native component reuse (agent); human acceptance pending |
| 23:24: supported scaled native controls | [Scaled active](ipad-supported-text/28D231B6-CA91-444B-B1A9-DB8265C41E6D.png), [Scaled Next](ipad-supported-text/9E7F9358-705A-4F91-ABF9-23047094E721.png) | Matched native scaling/reuse (agent); human acceptance pending |

Quantitative cross-check: existing 6-point active width and 3.5-point contextual
width are asserted by map-style tests. On the retained 2× Assisted recovered
image, the vertical teal core spans 11 pixels plus antialiasing (6 points within
one pixel); contextual oblique cores span 7–8 horizontal pixels. Color was checked
against the existing semantic palette, allowing screenshot color-profile
conversion. Boundary badges remain clear in the cited iPad default framing; phone focused
framing limits are recorded below. This is bounded evidence, not a universal contrast audit.

| Authoritative node / rule | Simulator screenshot | Agent result |
| --- | --- | --- |
| Reuse 207:876 + 23:24; C01 14:25 | [Phone Next](iphone-manual-final/939529CC-7A13-4B6C-887A-4E78AEA3335B.png), [Ready](iphone-manual-final/EA7030F7-FA2F-4AAE-A921-F20779F9A090.png), [Active](iphone-manual-final/B653F96F-D1FD-4336-BA70-E6E073B282F9.png), [Retained](iphone-manual-final/33BD2FAD-850E-487E-A67D-C56BC92B7569.png) | Matched native reuse (agent); focused-frame endpoint visibility discrepant as noted below |
| C08 22:24 / C09 22:137 + phone reuse | [On](iphone-assisted/EA4B2EE7-3F6D-4575-B00A-E1040F1F3FD0.png), [Off](iphone-assisted/68099B85-7737-4A10-A881-9A44E329DA13.png), [Recovered](iphone-assisted/38150281-71E0-4618-835F-E583A82720BC.png) | Matched aid rules (agent); focused-frame endpoint visibility discrepant; recovered labels readable |

Framing limitation: after explicit Next map focus, preserved iPhone framing can
place an endpoint label at the viewport edge or behind the horizontal disclosure
strip. The recovered default current-leg framing shows both boundary labels.
These captures support route-role treatment and control reuse; they do not prove
all labels are always simultaneously visible at every user-selected camera.
Human visual acceptance of the complete phone states remains pending.

Additional avoidable work: the ordinary Next regression used a legacy direct tap
on an offscreen long disclosure. Revealing the existing horizontal strip fixed
the test; one focused rerun passed. Evidence export also required selecting the
exact original DerivedData bundle after an incomplete ActionArtifacts copy, and
two attachment-name corrections. These retries reused original results and did
not rerun application tests.

| Authoritative reuse rule | Device evidence | Agent inspection |
| --- | --- | --- |
| 23:24 / 207:961: existing containers with long content and Reduce Motion | [Motion ON](device-verification/motionOn.png), [Long Next](device-verification/longNext.png), [Active](device-verification/active.png), [Landscape](device-verification/landscape.png), [Accepted notes](device-verification/acceptedValues.png) | Directly inspected: long names wrap in card/header; accepted notes visible in existing read-only panel; ordinary values and controls retained |
| 23:24 / 207:876 adaptive reuse; FA-04 and relevant #220 resizing/geometry | [Resized](device-verification/resized.png), [Pan/zoom](device-verification/panZoom.png) | Directly inspected; both boundary labels visible after pan/pinch. Initial resized capture includes transient native traffic-light chrome, not an app overlay |

Measured resized hierarchy: heading button 106×47.5 points, Identify 251×58,
Reach 407×44, Position Check 146×59.5. System Reduce Motion hierarchy records
`REDUCE_MOTION` switch value `1`; this was a real Settings change, not a launch
flag. Existing instrument provenance, white label casing and route color/pattern
redundancy remain visible. These checks cover changed cockpit usability without
claiming unrelated #220 completion or new screen-reader acceptance.

## Effort estimate

Approximate active effort, excluding owner response time: exploration/authority
and baseline 15 minutes; implementation 25 minutes; fixture/test/tool diagnosis
and repair 15 minutes; verification and direct visual comparison 40 minutes;
delivery/documentation 10 minutes. These are estimates, not task timers.
Avoidable reruns are included, mainly fixture key/event-count assumptions,
collapsed-checklist/scrolling assumptions and obstructed drift captures. Export
permission/path/name retries recovered original results rather than rerunning
passing tests. New camera-scope clarification and early rendered-label correction
were necessary findings, not unexplained retries.

## Keyboard verification limit

The original maximum-iPad-text optional-note automation was stopped after its
shared reveal helper repeatedly queried and scrolled for over 13 minutes. The
original console and in-flight screenshot are retained. The Assisted preparation
case in the same run passed before cancellation; the keyboard case is **interrupted,
not passed**.

Direct maximum-text interaction reached the note with measured side swipes,
entered a 108-character reference, used real note Done (358×64.5 points), dismissed
focus, then saved/closed the editor. Required 035°/01:03 values remained unchanged.
This diagnoses a slow automation reveal path rather than an inaccessible note.

The direct session used hardware input and did not show an onscreen Keyboard
hierarchy. Software-keyboard overlap is **unverified**. Device Hub's host toggle
could not be automated because macOS denied Apple Events (-1743); current simctl
IO help provides no keyboard toggle. No app keyboard workaround or guessed host
preference was introduced. This is a remaining verification limitation, not an
owner-approved deferral or a claim that keyboard coverage passed.

## Hot style reload diagnosis

There is no user-facing style-reload selector. MapLibre's installed public
`MLNMapView.h` documents `reloadStyle(_:)` and automatic reload on connectivity
changes. The opt-in DEBUG fixture invokes this real API through the existing
request channel without changing camera ownership, and exposes completion/layer
presence to UI automation. The control is absent from ordinary product flows.

The first native-map fixture button rendered but was not exposed through
MapLibre's Accessibility container; the original screenshot proved a fixture
failure. Moving the test control into the SwiftUI layer resolved discovery.
The next run reached the real reload and reported **Missing layers 2**. The
coordinator-wide `styleIsReady` flag survived reload, incorrectly skipping layer
installation in the new style. The [before-fix capture](reload-before-fix/214106C6-04C3-4D65-B382-29A62F68C9DF.png)
shows the blank map with surviving bypass overlay. Installation now checks the
current style's route source, rebuilding chart/route/aids while retaining the
coordinator's camera bindings. The focused verification result is recorded below.

The before-fix export's source patch was recorded after the one-line source-guard
fix; its original test bundle and screenshot predate that fix, as identified by
the original run timestamp. This distinction preserves provenance rather than
misattributing a runtime result to the export-time working tree.

| Authoritative rule | Final evidence | Agent result |
| --- | --- | --- |
| 23:24: accepted notes in existing inspection; long service reuse | [Long accepted note](device-verification/longNoteAccepted.png), [Long service](device-verification/longService.png) | Matched native wrapping/reuse (agent); 108-character note and 72-character service; human approval pending |
| 23:24: maximum iPad text, note input and Done | [Note Done](device-verification/maxNoteDone.png), [Saved values](device-verification/maxNoteSaved.png) | Hardware-input entry/Done/save passed, required 035°/01:03 retained; software-keyboard overlap unverified |
| 23:24: inspection and tools preserve live camera | [Before](device-verification/beforeInspection.png), [After inspection](device-verification/afterInspection.png), [After tools](device-verification/afterTools.png) | Directly inspected: framing preserved; bounded visual comparison, hierarchy truncates full camera telemetry |
| C09 22:137 and 23:24: role/aids and camera after real style reload | [Reload restored](reload-passing/24B2B08B-BEA5-48C3-9FFB-308355B8B099.png) | Matched map role/marks rule (agent); exact camera telemetry assertion passed. Extra reload button is opt-in DEBUG fixture only; not product UI |

Final source changes after the broad unit run affect hot-style installation and
its DEBUG fixture only; domain/adapter/recording code and their inputs are
unchanged. The final focused run rechecks native layer recreation, user camera,
ordinary Next behavior and all three role-style tests. Earlier device/mode/text
results remain valid for their unchanged initial-style and operational behavior;
they were not needlessly repeated. Device manifest's “style reload unverified”
entry describes the earlier independent pass, superseded by the final parent
reload run above.

One additional avoidable fixture rerun came from the native-map reload button's
AX discovery failure. The subsequent reproduced missing-layers failure and
passing fix are necessary red/green verification. The interrupted maximum-text
helper incurred over 13 minutes of reveal overhead; direct device interaction
completed the reachable-control checks, while preserving the software-keyboard
gap. No interrupted check is counted as passed.

## Final owner preview

The final verified build is running on the primary iPad in portrait with default text and Reduce Motion OFF. [Settled final screenshot](device-verification/finalVerifiedPreview.png) and its hierarchy show the restored active replacement, accepted 087°/03:20, solid teal route, dashed bypass, marks/drift and both boundary labels. The preview uses the preserved disposable library without fixture controls. Device Hub is open; human visual acceptance remains pending.

The three reload exports retain their exact original source snapshots as lossless `source.patch.gz` archives. Their provenance records the uncompressed SHA-256. Earlier staged screenshot evidence made these snapshots exceed GitHub’s individual file limit; compression changes no captured source or screenshot bytes.

## Owner-reported follow-up: first replacement camera and banner

The existing [Flying a Leg camera contract](../../features/FLYING-A-LEG_SPEC.md)
requirements 109, 117–118 and the amendment 23:24 reuse rule require the
ordinary track-up/turn behavior. The first replacement incorrectly used a special instantaneous whole-amendment
fit which retained the departing bearing. Removing that branch restores the
same animated track-up behavior used for source legs, with the existing Reduce
Motion behavior. The regression test now asserts actual MapLibre geometric
bearing independently of the accepted magnetic heading; prior value/progression
assertions could not catch this defect. The fix screenshot was directly inspected:
active teal leg is vertical with destination above departure. Animation requires
separate runtime observation, not inference from a still image.

The normal-text banner's `ViewThatFits` switches to its multirow fallback when
“Active · Destination identified” increases ideal width. The owner has been
asked whether to preserve one row with bounded route-name truncation at normal
iPad text sizes. No banner layout change or approval is inferred while awaiting
that decision. Accessibility-sized text keeps its existing expanded layout.

Follow-up effort: diagnosis/regression 5m, implementation 1m, verification/evidence 8m, delivery 2m (approximate active time). The unchanged original test rerun passed but lacked the relevant assertion; the added focused red/green runs were necessary. A sandbox video-decoder failure was recovered from the same original recording with authorized decoding, without an app rerun. Earlier checks are retained for unchanged domain, values, rendering roles and persistence; old first-replacement camera evidence is superseded by this follow-up.
