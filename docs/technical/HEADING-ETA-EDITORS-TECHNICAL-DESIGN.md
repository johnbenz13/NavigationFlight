# IMP-04 · Shared Heading/ETA editors

Status: technical design and single-ticket scope approved by John, 2026-12-08.
Approval source: “I approve the tech design and the single-ticket scope”.
Implementation authorization remains separate. Product/design approval is recorded in the
[local ticket](../evidence/imp-04/TICKET-DRAFT.md#owner-design-approval-and-authority-boundary--2026-12-08).
Inspected source revision: `0a026437b3a46d9827e236a663253077c7e104ef`.
This document proposes additions; it does not describe shipped implementation.

## Scope and validation record

Reuse the [ticket scope record](../evidence/imp-04/TICKET-DRAFT.md#validation-scope-record).
The owner requested the next phase after approving only Heading/ETA editor
components. This authorizes technical planning and local ticket enrichment.
Checks now: documentation accuracy, local links, JSON integrity and diff whitespace.
No app changes, builds, tests, simulator runs, publication, commit or push.
Implementation verification will use default text size on iPad Pro 11-inch
portrait/landscape and iPhone 16 Pro portrait, with relevant Reduce Motion,
legibility, contrast and touch checks. Larger Text, new screen-reader audits and
iPhone landscape remain excluded. Preserve existing scaling and support.

Only editor regions are design targets. The lower console in Figma is an
incorrect contextual reconstruction; retain the existing approved console.
Map, tab/navigation bars, unrelated callouts/actions and amendment list are also
outside this change. Exact region/state references and reproduction paths remain
in the ticket; no whole-screen replacement is authorized.

## Technical decision

Extract shared input modules beneath feature-owned adapters. Keep three editor
compositions: combined amendment, operational heading and elapsed ETA. Avoid one
universal editor with boolean switches for all workflow policies.

| Proposed module | Interface and responsibility | Does not own |
| --- | --- | --- |
| `MagneticHeadingControl` | Optional normalized heading, selection callback, caller-supplied automation identity; dial rendering, touch/coast and interruption | Flight, amendment intents, commits, Clear availability |
| `TimeWheelControl` | Numeric selection/optional unset, cyclic or linear presentation, physical step callback, caller labels/identity | Duration carry, minimum, validation, persistence |
| `HeadingInputSection` | Dial and optional labeled Clear action, configured by composition | Baseline/history or operational reset policy |
| `TimeInputSection` | Minutes/seconds, readout, optional per-field Clear, externally supplied wheel models | Deciding whether a duration or ETA is legal |
| Feature adapters | Translate selections/steps into existing feature actions and expose updated state | Duplicating gesture or wheel rendering |

Place reusable presentation under proposed `Features/Shared/NavigationInputs/`.
These are internal app types, not a package or new dependency. Reuse current
SwiftUI and UIKit picker integration rather than introducing a new framework.
Use existing shared `FlightActionButton` for primary/secondary/plain editor
content actions where its contract matches approved Figma; no new global button
style. Retain native alert geometry and existing error dispatch.

Keep workflow headers, baseline/minimum context and footer handlers in their
owning compositions. Extract repeated editor body/footer layout only where the
three actual consumers share it. Do not add a generic navigation coordinator,
new observable store, protocol hierarchy or persistence representation.

## Input contracts

### Heading

Start from `RouteAmendmentCompass` and `RouteAmendmentHeadingMotion`; move/rename
their presentation implementation without changing magnetic normalization or
motion behavior. Selection is absolute `Int` in 1...360. Only amendment may pass
nil and expose Clear. Operational heading always passes a value.

The control owns transient contact/coast state only. Stop motion on new contact,
external session replacement, dismissal and disappearance. Reduce Motion retains
existing no-coast behavior. Programmatic synchronization emits no selection.
North crossing is continuous (359 → 360 → 001), and slow movement permits exact
one-degree selection. Preserve current scaling behavior without adding layouts.

Amendment maps selection to `.editLegField(.heading, formattedValue)` and Clear
to the existing empty-field intent. Operational heading maps absolute selection
onto the current feature adjustment action using the current draft, not baseline.
If a direct selection action is clearer, add it at the feature seam and delegate
to existing domain normalization; do not create a second commit path. Capture
leg/session identity so a late gesture from a previous leg cannot edit a new one.

### Time wheel mechanics

Preserve the physical row delta before recentering. Recenter/reload/external sync
must never emit input. Update coordinator configuration before accepting events.
A wheel event carries component (minutes/seconds) and signed steps; feature
adapters interpret the steps. Do not infer direction by subtracting modulo-60
visible labels. Detach callbacks when the representable is dismantled.

Two presentation modes share row rendering and event mechanics:

- Cyclic amendment: retain current repeated 00...59 rows and the special unset
  anchor. An unchanged accepted value above 59 displays its actual value until
  deliberate editing; preserve the current first-edit semantics.
- Linear ETA minutes: render actual elapsed minutes, including 60, 61, 62, etc.
  Use a bounded physical window around the current logical minute and recenter
  without callbacks; the window size is not a business duration cap. Clamp only
  to nonnegative representable values. Seconds retain 00...59 presentation and
  signed deltas, allowing carry/borrow through total elapsed seconds.

Do not allocate rows proportional to the total ETA. Use checked arithmetic for
step-to-seconds conversion and window offsets; reject unrepresentable events
without changing state. No silent saturation to an invented product maximum.
Opening, synchronization or recentering is not a deliberate edit.

### Amendment adapter

Keep `RouteAmendmentHeadingSection` and `RouteAmendmentTimeSection` as thin
feature adapters (or equivalently named replacements) around shared inputs.
Continue using `RouteAmendmentLegEntry` and `RouteAmendmentDraft.Intent`.
`selectTime`/`advanceTime` remain the authority for unset initialization,
independent Clear, partial entries, seconds carry/borrow, full-duration cyclic
wrap, positive new-entry validation up to 59:59 and unchanged accepted longer
values. No rewrite of those policies is needed for visual reuse.

The existing chart panel retains body scrolling, pinned Check/Done, optional cues
and original-leg inspection. Done keeps partial values; Check retains its
existing role. Do not route these actions through operational commit handlers.

### ETA adapter

Every existing entry resolves its `NavigationTimingTargetKey` and opens the same
elapsed-ETA composition in the existing map presentation path. Preserve direct
map entry, IP callout → Revise/Edit ETA and lower-console Next ETA routing.

`Flight.PilotETAState.draftSeconds` remains authoritative. Wheel seconds emit a
one-second delta per row; minutes emit 60 seconds per row. This replaces ±5-second
input mechanics, not the existing nearest-five initialization or moving-floor
calculation. Current domain adjustment accepts arbitrary integer deltas; no new
rounding rule is introduced. Readouts remain elapsed MM:SS with unbounded minute
digits; do not turn them into hours or wall-clock time.

Send deltas through the existing target-scoped adjustment handler, which clamps
intentional adjustment to the latest floor. A clock tick alone must not mutate an
untouched draft: show stale state and disable commit when below the floor. Keep
commit-time revalidation to close the race between display and commit. Equality
with the floor is valid. No unset, Clear, amendment cap or full-duration wrap.

Remove or narrowly replace the old repeating-button optimistic draft cache;
external feature state must not be overwritten by a stale UI cache. If transient
wheel feedback is necessary, key it by target and edit-session identity and reset
it on authoritative updates, cancellation and target changes.

Keep existing cancel/backdrop/target-change handlers: cancel restores the last
committed revision or removes an uncommitted draft. Discard callbacks from old
targets/sessions. Re-evaluate existing availability on progression; do not enable
editing reached/completed/unavailable targets through the shared controls.

## Persistence and failure behavior

No schema, journal event, imported Flight Plan, recovery format or recording
lifecycle changes. Operational commits still use current feature/recording
commands. Failure retains the established “Couldn’t Revise ETA” alert and
“Navigation remains unchanged” behavior, with OK dismissal and retry through the
existing commit action. Do not add auto-save, auto-commit, a new Retry button or
new confirmation semantics. Preserve heading revision history/confirmation.

## Migration and delivery

Recommend one vertical implementation ticket: shared controls plus all listed
consumers and verification. No dependency on IMP-05 or an unused library-only
release. Existing IMP-02/03 actions are already present in inspected source.

Within that ticket, keep compiling checkpoints: (1) extract and migrate amendment
without behavior change; (2) migrate operational heading; (3) migrate all ETA
entries and add linear-minute handling; (4) remove obsolete editor steppers only
after reference search and regression verification. Keep `RepeatingActionButton`
if other consumers use it. Preserve unrelated working-tree changes.

Implementation starts on `feature/heading-eta-editors` after separate approval.
Technical approval, ticket publication, implementation, commit/push and PR
creation remain separate authorizations under repository policy.

## Verification contract

Source-inspected existing tests (not executed during planning):

- `NavigationFlightTests.swift`: `cyclicDurationMatchesAllSecondsAndBothDirections`,
  `cyclicDurationPreservesPartialAndLegacyUntilEdited`,
  `unsetTimeIsOutsideTheNumericCycle`, `acceptedLegTimeIsLosslessUntilDeliberatelyEdited`,
  `compassMotionNeverJumpsOnContactAndCrossesNorthContinuously`,
  `pilotETARoundsAndAdjustsWithoutMutatingPlan`,
  `pilotETAMinimumUsesExactAndRoundedRunningTimerFloors`,
  `pilotETADecrementStopsAtCurrentRunningTimerFloor`,
  `stalePilotETADraftReturnsTypedErrorAndRemainsOpenWithoutCommit`,
  `repeatedPilotETACommitsRetainOrderedHistoryAndCancelPreservesIt`,
  `destinationAndIdentificationTargetsUseTheSameCanonicalETAStateMachine`.
- `FlightRecordingEngineTests.swift`: `etaRevisionRecordsBeforeAndAfterValues`,
  `headingRevisionRecordsBeforeAndAfterValues`; preserve journal compatibility.
- UI methods inspected: `testPilotCanCommitAndReopenMagneticHeading` needs its
  retired stepper interaction replaced with dial input;
  `testManualAmendmentTimeWheelsEnforceRange` and `testLegTimeWheelsInLandscape`
  call `verifyTimeWheels`, whose default arguments keep default text size.
  The Larger Text wrapper remains excluded.

Add Swift Testing coverage through the new wheel/adapter seam: no callbacks on
sync/recenter; signed multi-row deltas; session replacement; ETA 59:59 ↔ 60:00,
61:15 against 60:30 minimum, downward clamping, advancing minimum without input,
stale commit race, overflow rejection and exact one-second input. Preserve
amendment partial/unset/legacy behavior through the same shared rendering path.
Do not duplicate existing domain policy tests merely because files move.

Add/update XCUIAutomation coverage for all three ETA routes, heading and combined
amendment: edit/cancel/reopen/commit, target/leg replacement, unavailable targets,
interrupted gestures, scrolling/pinned footers and save failure. Use current
fixtures/helpers; inspect setup/relaunch and Routine selection before running.
For visual fixtures use the exact values and actions in the ticket's state trace;
add a disposable fixture extension only if existing hooks cannot reproduce them.

During implementation run focused tests, build through Xcode, then baseline
simulator interactions and exact editor-region Figma comparisons. Retain exact
node IDs, screenshots, fixture, device/orientation, revision and observed actions.
Check the actual existing surrounding UI remains intact rather than matching the
illustrative console. Owner visual acceptance is separate and remains pending.

## Technical agreement · approved 2026-12-08

John approved the shared-input/feature-adapter design, distinct cyclic duration
versus linear elapsed-ETA policies, and one end-to-end implementation ticket.
This approval does not expand the Heading/ETA editor-only visual scope or approve
the illustrative lower console and surrounding UI. There is
no known product/design conflict from the inspected contracts. Implementation
feasibility and rendered fidelity remain unverified until implementation.
Immutable publication of the approved spec/design pair is still outstanding;
local files and mutable Figma nodes are not an immutable published baseline.

## Publication authorization · 2026-12-08

John: “proceed with the publication”. This authorizes the scoped documentation
and evidence commit/push, GitHub ticket and Figma back-reference updates. It
supersedes earlier no-publication restrictions for this checkpoint only. See the
[baseline manifest](../evidence/imp-04/PUBLISHED-BASELINE.md); its publication
receipt records the immutable SHA and resolves the missing-reference gate.
Implementation authorization and runtime verification remain separate.
