# Cockpit UI test setup

Before selecting skills, tests, simulator variants, or review criteria, complete
the [required scope preflight](../docs/agents/validation-scope.md#required-preflight). Planning,
implementation, review, and evidence/handoff work reuse the same scope record.
Include it and its superseding owner decisions in every delegated handoff;
reconcile later authorized changes in that record before proceeding.

The helpers live in `NavigationFlightUITests/NavigationFlightUITests.swift`.
Keep UI automation in XCUITest; these helpers do not change production behavior.

Chart-panel reveal uses the measured keyboard and native accessory boundary
while typing: native AX can report clipped scroll bounds behind the keyboard.
Keep scroll gestures inside the uncovered viewport and assert the resulting
action (including actual keyboard dismissal), rather than relying only on
`isHittable` for native scroll-content buttons.

- `launchCockpit` installs a supplied plan in a new UUID-scoped disposable library.
  Pass content size and existing fixture switches through its named options and
  `fixtureEnvironment`; configure them before launch, not by relaunching into a
  partially initialized state. Additional switches should not override the library
  ID or plan. The helper waits for the ready cockpit's Start control.
- `startAmendmentFixture` explicitly disables inherited VoiceOver on the XCTest
  worker before ordinary touch setup. Worker clones can retain accessibility
  settings independently of the visible simulator; speech tests enable VoiceOver
  after bootstrap. It starts the leg and waits for Start to disappear, then
  dismisses the checklist when present. Progress fixtures can advance beyond the
  first checklist; readiness accepts the operational amendment control too.
  It explicitly closes an identified system sidebar overlay before Start: after
  rotation, that overlay can intercept a tap even when AX reports Start hittable.
  `dismissCockpitSidebar` exposes that same step for cold-recovery Continue paths.
  `launchPartialAmendment` uses this path for existing empty, partial, progress,
  heading and overlap fixtures, including accessibility text sizes.
- `launchPendingAmendmentForManagement` uses the existing `armed` workspace fixture.
  It starts and saves through the app's normal recording path and waits for the
  pending pencil. It injects the management failure required by its callers, but
  does not inject an unrelated confirmation-save failure. AP-11 reactivates the
  dedicated scheduled future-amendment retry/recovery checks through Arm. Immediate
  departure tests retain their separate historical deferral/exclusion.
- `verifyPendingAmendmentManagement` covers AP-12's accepted inspection, static
  leg values, failed cancellation/Retry, preserved preparation/rearm, explicit
  discard cancellation and cold discard recovery. Landscape, supported iPad
  Larger Text and actual VoiceOver wrappers reuse the same flow.
  `verifyAcceptedAmendmentLifecycle` uses ordinary Manual departure and Start leg
  to inspect Awaiting/Flying without entering editing. Draft-store failure tests
  cold-recover with the existing disposable library before injecting save/delete
  failures; they never re-import or seed another Flight during recovery.
- `verifyPreparationArm` reuses `launchCockpit`, `startAmendmentFixture`, native
  wheel input and the full-screen evidence helper. Fixture A explicitly Arms
  under Manual progression; fixture C completes its partial editor and injects
  a pre-write failure under Automatic progression. Both retain timer continuity
  and cold pending recovery. Device/orientation/Larger Text and speech wrappers
  exercise the same flow, with unique attachment names per policy.
- `chooseAmendmentWaypoint` opens the existing map input sheet and scrolls its lazy
  collection until the named waypoint is hittable and fully inside the viewport.
  It scopes the list by its map-center action so regular-width sidebar collections
  cannot receive the sheet scroll.
  It checks sheet dismissal after selection. Use this semantic route input for
  list/setup work; keep real chart taps in tests of direct drawing.
- `selectDestinationReporting` saves the requested reporting mode through Settings
  and returns to Cockpit. It accepts an already-open Settings chooser after a tab
  roundtrip. `tab(named:in:)` falls back to the system Cockpit label on compact
  tab bars that omit the custom identifier.
- `reportDestinationReached` completes the currently allowed report flow: it
  identifies first when that action is present, then taps the primary reached
  action. Tests of direct reach must explicitly select `reachedOnly` and assert
  identification is absent. The removed `reached-now` shortcut is never a setup
  dependency; the primary action identifier remains `waypoint-reached`.
- Reuse `tapAmendmentControl` for the adaptive console and `tapChartPanelControl`
  for the editor's scroll viewport and pinned footer. After cancellation, assert
  the next allowed interaction's result, not just that a panel exists.
  `tapAmendmentControl(requireFullyVisible: true)` requires the full action frame
  inside the console before tapping/capturing; use it for draft Retry controls.
  `performTap: false` reveals the control for an evidence capture without activation.
  The accepted-values Done control uses the same measured pinned-footer path as
  editor Done/Check. Editor scrolling uses measured, bounded slow drags beside the wheels to avoid
  overshooting controls in the compact accessibility viewport. Fully visible,
  enabled buttons may use their measured center when native AX incorrectly reports
  them unhittable; callers must still assert the resulting action. A failed reveal
  retains the panel hierarchy and a full-screen screenshot for diagnosis.

Fixtures establish a starting state; they do not replace interaction coverage.
`verifyArmedOperationalRoute` reuses the same launch/checklist/adaptive controls
for RA-T08. Its opt-in `NAVIGATION_FLIGHT_UI_TEST_OPERATIONAL_AMENDMENT=1`
fixture schedules departure after the original prefix and accepts two replacement
legs (087°/03:20 and 104°/04:10), retaining captured Assisted override provenance.
An opt-in `NAVIGATION_FLIGHT_UI_TEST_STYLE_RELOAD=1` fixture invokes the public
MapLibre reload action and reports real completion/layer presence; it keeps the
normal camera telemetry and a separate SwiftUI test control.
The flow uses normal reports and Manual Start, then cold Continue, rejoin and
completion. Long ordinary Next labels can require revealing the existing
`cockpit-disclosure-strip` horizontally before tapping.
Use observable UI outcomes and bounded predicate/existence waits rather than
sleeps. Keep disposable library IDs for every new test launch.

For retained screenshots and result-bundle export, see [UI-EVIDENCE.md](UI-EVIDENCE.md).

## Validation (2026-11-25)

Xcode `BuildProject(buildForTesting: true)` passed. Existing UI tests were run
with `RunSomeTests` on dedicated `UIEvidence-iPad` and `AP01-iPhone-16-Pro`,
iOS 27.2. Production source, camera tolerances and existing deferred tests are
unchanged. No complete-suite or visual-design conformance claim is made.

Retained results are under:
`/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/686D1221-2AF5-4D4E-A0CE-3CA381D7969E/RunSomeTests/`.

- `13-35-53`: initial regular-width pending management, partial list and empty
  semantic-input tests passed (3/3).
- `13-39-06`: heading editor landscape and cancellation followed by actual next
  map interactions passed. Partial-list landscape exposed the wrong-sidebar
  scroll and was fixed by scoping the collection; `13-43-29` passed its rerun.
  Future amendment retry/recovery was explicitly skipped by its existing AP-11
  owner deferral.
- `13-45-17`: compact accessibility heading editor and pending confirmation
  passed. Partial-list accessibility failed its unchanged camera assertion.
  `13-48-59` reproduced the identical failure with the complete test file from
  unmodified main `bce95a7`: latitude 32.14736930121979 versus 32.1615532232374.
  This baseline limitation is tracked in [#244](https://github.com/johnbenz13/NavigationFlight/issues/244).
- `13-50-52`: compact empty semantic-input test passed after the list-scoping fix.
- `13-51-59`: final stable regular-width run passed partial-list portrait,
  empty semantic input and pending-management landscape (3/3). These recheck
  the portrait sheet paths after the list-scoping correction.

Each timestamp identifies `Test-NavigationFlight-2026.11.25_<timestamp>-+0200.xcresult`
and the corresponding timestamped console log. These are local retained artifacts;
the issue/PR records the findings and limits. The known camera failure is not
masked or counted as a passing test.

- `NAVIGATION_FLIGHT_UI_TEST_REACH_SAVE_FAILURE_ONCE` uses the existing disk-store
  append hook to delay waypoint reports by three seconds and fail the first one.
  `testCompactUndoReportSaveFailureAndDelayedAcknowledgement` selects no checklist
  through Settings so the successor sheet cannot obscure the five-second offer.
  It verifies no pre-save/failed-save offer, then a full post-acknowledgement window.
