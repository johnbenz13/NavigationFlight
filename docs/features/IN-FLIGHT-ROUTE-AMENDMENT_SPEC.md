# In-flight route amendment

Product approved by John · 2026-11-22. Shared operational Cockpit revision approved by John · 2026-11-23.

Planning baseline: NavigationFlight `258a42cd060195a24086908fecee9bb44312ff30` (local `origin/main` at checkout creation).

## Flying amendments · product approved · 2026-11-29

John explicitly approved the complete flying-amendment product agreement on
2026-11-29 after discovery Q1–Q5. This continues the earlier RA contracts and
supersedes only the conflicts listed below. It records approved behavior, not
completed implementation or visual acceptance.

[Approval record and reviewed draft digest](../reconciliations/2026-11-29-flying-amendments/proposed/flying-amendments.md)
· [Planning continuation](../reconciliations/2026-11-29-flying-amendments/README.md).
Design status for this continuation: **approved** by John, 2026-11-29;
full state coverage C01–C09 and the explicit reuse/device rules are approved.
Stable file: [Flying amendments](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ).
Current iteration: [D02 · Armed route map · iPad portrait](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=8-24).
Product/index document: [3:4](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=3-4).
Coverage contract: [23:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24)
· [state inventory and inspected renders](../reconciliations/2026-11-29-flying-amendments/proposed/design-coverage.md).
Product approver: John, 2026-11-29. Main-screen direction approver: John,
2026-11-29. Full visual baseline approver: John, 2026-11-29. John explicitly
approved the coverage and authorized its planning-only commit/push; the immutable
specification permalink is recorded in the linked Figma index after publication.
This approval does not authorize application implementation. See the
[direction proposal and inspected preview](../reconciliations/2026-11-29-flying-amendments/proposed/design-direction-d02.md).

**Owner design-boundary clarification · 2026-11-29:** preserve the existing
Cockpit design, #224/AP-12 toolbar pencil/lifecycle behavior, and current Next leg
panel layout, wording, spacing and controls. Armed successor selection changes
the displayed route/values automatically, not the panel design. Visual amendment
work belongs on the map: bypassed original dashes, Departure point/Rejoin point
labels and amended-leg styling using the existing palette. Do not add D01's Armed
status card, extra panel explanation or a new operational design. A small amended
indicator is optional and is not introduced by D02. This clarification narrows
presentation only; the approved flight behavior and deferred #255 remain intact.

**Owner map/disclosure correction · 2026-11-29:** Checklist · Noted and Next leg
remain aligned in a shared horizontal disclosure row. Dashed route lines identify
only the bypassed previous planned route. Accepted amended legs use solid lines
in their distinct amendment color, including while Armed; retained operational
route lines remain solid. This supersedes conflicting pending-amendment dash
treatments without changing flight progression or the existing panel design.

**Owner active-leg clarification · 2026-11-29:** an active amended leg stays
solid teal and uses the existing active-leg emphasis. John explicitly confirmed
this choice. Retained original legs keep their ordinary route styling.

### Outcome and delivery boundary

An unarmed draft has no operational effect. An armed route amendment determines
the route the pilot will fly after reporting its departure, using the regular
Cockpit and the Flight's captured progression policy. The delivery includes
first-replacement-leg preview, departure/rejoin Undo, Assisted flying aids, and
Debrief/diagnostic evidence, including durable failure/recovery behavior.

One amendment may be activated per Flight. Successive activated amendments,
including after rejoin, are explicitly deferred to
[#255](https://github.com/johnbenz13/NavigationFlight/issues/255). Pre-departure
disarm/edit/rearm remains supported. This delivery does not introduce Start now,
timed amendment identification points, a flight ruler, a planned-wind selector,
an eraser, new automatic navigation, or an ordinary Cockpit redesign.

### Behavior

1. **FA-01 · Unarmed preparation.** An incomplete, ready, visible, hidden or
   recovered unarmed draft does not alter operational targets, leg timing,
   heading/ETA revisions, cues, checklist capture, map camera or progression.
   The pilot continues the regular Flight. Existing draft persistence,
   stale-departure correction and explicit Arm behavior remain intact.

2. **FA-02 · Armed route and departure.** Successful durable Arm makes the
   accepted route operational for its scheduled departure; it does not report
   departure, start a replacement leg, reset the current timer or skip the
   retained original route before departure. A partway departure becomes the
   current leg's destination when that leg is current, retaining its timing
   origin and earlier eligible identification points. Its normal Identify/Reach
   actions apply to the departure point. At an existing arrival waypoint, use
   that waypoint and its ordinary actions. Time and GPS never activate a route.

3. **FA-03 · Automatic Next leg selection.** Next leg always describes the
   actual successor on the armed operational route. When the departure leg is
   current, it shows the first accepted replacement leg instead of the bypassed
   original successor, without a manual preview switch. If departure is farther
   ahead, it continues to show intervening retained original legs. For original
   A → B → C → D with amendment C → X → D, flying A → B previews B → C; flying
   B → C previews C → X. Use the existing preview-only disclosure and map-focus
   behavior, with accepted heading, duration and applicable advisory cues. A
   preview neither advances the Flight nor changes timing. No successor is
   offered after the final destination. Disarming restores the original successor.

4. **FA-02 · Reported departure and handoff.** Reaching the departure activates
   the accepted replacement route as one durable transition. Automatic progression
   starts its first leg at the report timestamp. Manual progression leaves it
   Ready and untimed until explicit Start leg. In that waiting state, retain grey
   Awaiting Start leg and read-only inspection; the first actual start makes it
   green Flying. Reported departure remains the disarm cutoff. No Start now,
   pause/resume flight action or second handoff policy is introduced.

5. **FA-04 · Ordinary replacement-leg execution.** Ready, Active and Destination
   Identified reuse the regular Cockpit, target actions, timer, current/next cues,
   Frequency Plan, checklist, Previous Leg and Next Leg disclosures. Each leg uses
   its accepted heading, duration and destination. Heading/ETA revisions remain
   scoped to that operational leg and do not rewrite accepted preparation or
   another leg's values. Check/reference results never silently replace pilot
   entries. Intermediate replacement-leg reaches use normal progression and
   bounded reach Undo. Capture the configured checklist at actual leg start.

6. **FA-04 · Operational geometry and references.** Map focus and Position Check
   use the current operational leg, whether shortened original, replacement or
   retained suffix. Preserve Position Check's deliberate disclosure, expiry and
   transition invalidation. Location updates never Identify, Reach, activate or
   rejoin. Bypassed geometry stays a distinguishable grey dashed reference, with
   no actionable navigation targets, due cues or amendment aids. The imported
   Flight Plan remains unchanged and available as the planning reference.

7. **FA-05 · Rejoin and final completion.** Reaching the last replacement leg's
   destination reports rejoin. A retained leg starts automatically at that report
   or waits Ready for Start leg according to the captured progression policy.
   A partway retained suffix has its own timing identity and a new timing origin;
   its planned duration and upcoming target/cue times are rebased from the saved
   original interval. Restore original cue values effective at rejoin and omit
   bypassed changes. Bypassed identification points gain neither reached nor
   passed-without-report outcomes. Same-leg, interior, waypoint and final-waypoint
   rejoins remain supported. Rejoin at the final destination preserves the normal
   final reach and explicit Navigation Complete sequence.

8. **FA-06 · Departure/rejoin Undo.** Offer the existing visible 20-second reach
   Undo after a committed departure or rejoin, subject to normal next-flight-action
   invalidation. Use the ordinary notice without replacing the independent
   disclosures. Scheduled departure Undo restores Armed/pending, the shortened
   prior leg, pre-report target identification and continuous prior timer, plus
   its checklist/map state. Rejoin Undo restores the replacement leg and equivalent
   pre-report state. Remove successor timing/checklist effects atomically. Passive
   inspection and map interaction follow existing Undo policy. Expiry continues
   while backgrounded. Reopening reconstructs committed/undone state but never
   offers a new transient Undo window. Start now Undo is outside this delivery.

9. **FA-07 · Manual/Assisted aids.** Retain the captured amendment entry mode,
   independently of automatic/manual progression. Assisted replacement legs use
   accepted duration for minute marks and the existing drift-line visibility
   control. Hiding drift leaves minute marks. Manual replacement legs have neither
   aid, including after Check. Recovered accepted values, overrides and provenance
   are not recalculated. Original and retained legs retain their existing aid
   rules. Unavailable estimate handling remains the preparation contract.

10. **FA-08 / FA-11 · Accepted inspection and notes.** Armed, Awaiting Start leg
    and Flying preparation remains immutable. Pencil → accepted leg inspection
    exposes geometry, accepted values and optional visual-reference notes; there
    is no new always-visible note field. Inspection does not alter operational
    values, timer or progression. Before reported departure, existing explicit
    disarm/edit/discard and their recovery rules apply. After activation, including
    after rejoin, inspection cannot create another amendment in this delivery.

11. **FA-02 · Continuing to the original destination.** Preserve the existing
    explicit original-destination report when a pending partway departure was
    missed. Keeping Armed records neither cancellation nor reach; choosing cancel
    and record reach commits both together. Use reported route order, with no
    automatic missed-departure inference. The ordinary restoration/Undo contract
    for that bundled action remains intact.

12. **FA-10 · Durable transitions and recovery.** Report success only after the
    route/boundary operation is durably recoverable. Failed or uncertain writes
    preserve the last confirmed presentation and retain a safe retry/reconciliation
    path without duplicate events or premature successor timing. Reopening restores
    Armed, Manual Awaiting Start leg, active replacement and retained states with
    the same accepted route/values, committed revisions and checklist context.
    Preserve legacy package compatibility and existing recovery-window rules.
    Ending or restarting a Flight follows existing explicit lifecycle behavior;
    preparation never transfers to another Flight.

13. **FA-09 · Debrief and export.** Preserve distinct confirmation, pre-departure
    cancellation/replacement, departure, rejoin and linked Undo facts. Distinguish
    imported, bypassed and operational route geometry from available recorded track
    using the existing replay shell and stable event selection. Shared departure
    and rejoin boundaries remain consistent with or without track. Unconfirmed
    drawings produce no amendment events. Diagnostic evidence carries the route
    and action facts required for reconstruction; GPX remains observed track.
    Action-only evidence never implies an aircraft track or GPS-confirmed arrival.

14. **FA-04 · Supported cockpit usability.** Preserve normal iPhone Pro portrait
    and supported iPad text-size use, with iPad portrait as the primary reference
    and landscape as the secondary layout. Changed disclosures and Undo must
    remain legible, reachable, compatible with supported resizing and Reduce
    Motion, and must preserve regular navigation controls and map behavior.
    iPhone landscape, maximum accessibility text on small iPhones and new
    screen-reader acceptance gates remain outside the owner-approved scope.

### Scoped supersessions

- Older immediate-departure/Start Now clauses in RA-05/08/17/24 and RA-T07 do not
  authorize a new action or fixture in this delivery. Retain compatibility with
  historical recordings; the decision removes new entry, not old evidence.
- RA-12's successive-amendment capability remains future scope in #255. The
  delivered preparation and this delivery permit one activated amendment per
  Flight, including after rejoin.
- Preserve AP-09 draft recovery, AP-10 stale warnings, AP-11 Arm, AP-12 accepted
  inspection and reported-departure disarm cutoff. Their newer rules govern
  conflicts with older draft-discard, Replace/Cancel-entry or pause/resume wording.
- Existing broader visual approvals remain historical authorities. This draft
  does not approve a new layout, claim fresh runtime validation, or close #220's
  unrelated outstanding failures.


## D04 direct drawing revision · approved · 2026-11-24

John explicitly approved D04 on 2026-11-24, including anchor recovery and accessible
actions. Earlier dated approvals and delivery remain historical. Approved
[documentation baseline](https://github.com/johnbenz13/NavigationFlight/blob/5b934ef47c70366d5078995657af2373c675e015/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md) is committed at `5b934ef`; merge is pending.

John requested a bounded revision after reviewing AP-03. [D04 behavior, preview
and exact Figma nodes](../reconciliations/2026-11-23-route-amendment-preparation/proposed/design-revision-d04.md)
are **approved by John on 2026-11-24**, without
implementation authorization. Earlier approvals and delivered AP-01/AP-02 sections
below remain historical; the following is the approved scoped supersession.

1. Remove Plot points, Done plotting, Continue plotting and Change return point.
   Opening the editable pencil workspace permits eligible short-route-tap departure
   selection; subsequent short map taps add points/legs. A deliberate eligible
   later-route tap rejoins automatically. Rejoin finishes drawing; further free-map
   taps preserve it without extension or a new amendment.
2. Short proposed-leg or row taps open values even during drawing. If a proposed
   leg overlaps eligible original route, John's decision is an **Edit / Rejoin**
   chooser while drawing with a departure. After rejoin, overlapping proposed-leg
   taps only edit and original/free-map taps leave geometry unchanged; explicit
   rejoin deletion reopens drawing. Closing values preserves geometry and entries.
3. John's correction decision covers **all points including departure and rejoin**:
   long press and drag moves directly; long press/release without dragging offers
   Delete. Anchor drops must land on eligible original-route occurrences, with
   departure strictly before rejoin, including same-leg fractions and current
   progress. Invalid drops roll back atomically with feedback. Crossing alone never
   rejoins. Pan/pinch remain available; movement starts only after long press.
4. **Approved recovery:** deleting departure preserves vias/rejoin and
   unaffected entries, leaving geometry incomplete; next eligible route tap replaces
   departure. Deleting rejoin explicitly reopens drawing from the last surviving
   point until eligible return, preserving the rest. Missing anchors block Arm.
   This recovery originated as an agent proposal and was explicitly approved with D04.
5. Preserve selective value invalidation, cues, Undo, independent geometry/value
   readiness and nondestructive pencil leave/resume. **Approved accessible pattern:** Map tools reuses waypoint/map-center placement plus a native
   named Departure / Point N / Rejoin action list with Move / Delete; accessible
   Move uses the next eligible-location tap instead of dragging, without a toggle.
   Armed/Flying read-only guards and operational Cockpit remain unchanged.

D04 supersedes only plotting/continuation controls, plotting-off
value-editor gating and short-point correction in G01–G03 and affected AP tasks.
The linked D04 proposal records the approval boundary and issue patch drafts.

### AP-08 implementation · Assisted preparation · 2026-11-26

Assisted drafts capture their mode at creation and prefill newly formed replacement
legs using the Flight's existing estimator inputs. Heading and duration remain
independently editable; unavailable or out-of-range duration estimates require
pilot entry rather than clamping or wrapping. Check remains a separate reference.
Moving geometry recalculates only changed segments; unchanged and restored entries
retain their values. Undo restores geometry, partial fields, cues and provenance.
Minute marks follow the working duration and remain visible when drift is off;
Manual replacement legs continue to show neither aid.

John approved **Estimates updated** in F06's secondary row text style on
2026-11-26. This identifies recalculated Assisted legs; Undo restores the previous
labels/provenance. Existing D03 layout, D04 correction rules and D05.2
compass/cyclic-time controls remain authoritative.
The [AP-08 acceptance matrix and verification ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-08-implementation.md)
records verification and pending human acceptance. Unarmed draft persistence,
Arm delivery and flying Assisted remain owned by their subsequent tickets.

### AP-07 implementation · D04 point correction · 2026-11-26

The owner selected D04's direct long-press drag and release-without-drag Delete
offer during implementation (native popover anchored to the map point at regular
sizes, native alert at accessibility text sizes). This replaces the retained F02 persistent Move/Remove
card. Map tools provides a native named Departure / Point N / Rejoin action list
with Move/Delete in a native alert at all text sizes. Holding an editable point
immediately enlarges its marker to show pickup/draggability; release or cancellation
clears that transient effect. Owner decision (2026-11-26): maximum accessibility
text on small iPhone cockpit screens is excluded; iPad and normal iPhone Pro use
remain supported.
Move waits for the next eligible location; invalid anchor drops retain the draft
with feedback. Deleting departure retains vias/rejoin; deleting rejoin reopens
drawing. Geometry edits clear only changed adjacent required values and retain
cues on surviving directed edges. New merged edges start empty. Local Undo
restores geometry, selection and complete partial entries/cues together.

[AP-07 acceptance matrix and verification ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-07-implementation.md)
tracks verification and pending human visual acceptance. Assisted recalculation,
Flight Undo/history and active-route editing remain outside AP-07.

### AP-03 implementation checkpoint · D04 · 2026-11-24

Working-tree implementation for #227 now uses direct pencil drawing and automatic
forward rejoin. Proposed-leg/row values remain available before and after closure;
open proposed/original overlap offers Edit / Rejoin, with occurrence revalidation.
Closed original/free-map taps preserve geometry. Plot/Done/Continue/Change-return
controls are removed. The existing Arm placeholder remains disabled until AP-11.
All-point long-press correction remains AP-07; partial values/wheels remain AP-04.
[Acceptance trace, verification and exact artifacts](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-03-implementation.md)
record the current evidence; human visual acceptance and merge remain separate.

### AP-04 implementation checkpoint · 2026-11-25

Issue #228 stores each leg's partial heading, time and cue entry independently.
Short proposed-map-leg and row taps retain the D04 shared selection/overlap rules.
The map-associated editor separates a native magnetic-heading wheel (Not set,
001°–360°, explicit Clear) from the retained time controls. Done and pencil exit
preserve partial entries; missing required values block final-route validation,
not exit. Legacy complete accepted values remain the compatibility boundary.
Check is confined to the modal and presents separate pilot/reference values;
available and unavailable results never write into entries or change Manual aids.
AP-05 time wheels/cap, AP-06 cue wheels, AP-09 persistence and AP-11 Arm remain
outside this checkpoint. Earlier all-or-nothing editor/save descriptions are
superseded only within editable preparation. Existing flight execution is unchanged.
[AP-04 verification ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-04-implementation.md)
records validation and the separate pending human visual acceptance gate.

### AP-06 implementation checkpoint · 2026-11-25

Issue #230 adds optional native altitude and radio wheel controls within the
existing leg editor. Altitude spans −1,500…20,000 ft MSL in 100 ft steps;
radio uses MHz/fractional wheels that construct only 118.000…136.975 MHz
25 kHz channels. Both have Not set/clear. Existing custom values remain visible
and unchanged until deliberately replaced or cleared. Visual-reference notes
retain native keyboard entry and independent clear. Cues remain advisory;
required heading/time, readiness and operational Flight events are unchanged.
This supersedes earlier preparation cue text inputs only. Radio tuning, 8.33 kHz,
new timed targets and durable draft storage remain excluded. Runtime evidence
and pending human acceptance are recorded in the
[AP-06 ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-06-implementation.md).

### AP-05 implementation checkpoint · 2026-11-25

Issue #229 replaces preparation's time text fields and adjustment buttons with
separate native Minutes and Seconds wheels under Leg time. Opening accepts no
default. The first deliberate selection initializes the other component to 00;
later clearing either component preserves the other, and clearing both restores
Not set. New duration entries must be positive and at most 60:00. Selecting 60
minutes explicitly limits seconds to 00; seconds above 00 cannot be selected at 60.
00:00 remains retainable but invalid for readiness. Done/pencil preserve partial
state independently of heading and optional cues. Existing accepted durations
remain exact until a deliberate duration edit, including values above 60:00.
This supersedes AP-04's retained time controls only; clock ETA, flight timers,
Assisted prefill, cue wheels and durable unarmed-draft recovery remain outside
this checkpoint. [AP-05 evidence](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-05-implementation.md)
records verification and pending owner acceptance separately.

### D05.2 heading and cyclic duration revision · 2026-11-25

John authorized implementing the [D05.2 main-screen direction](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=67-146)
and [gesture rules](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=67-554),
adapting missing devices/states consistently without another design-approval gate.
This supersedes AP-04's heading wheel and AP-05's 60:00 new-entry endpoint;
those checkpoints remain historical. Implemented visual acceptance is separate.

1. Heading is manually entered magnetic heading001°…360°. An upper180° compass
   card rotates beneath a stationary12-o’clock index; selected numeric text stays
   upright. Both time wheels are immediately visible. No heading± buttons,
   field-expansion tap, long press or precision-mode switch is required.
2. A fast drag/flick travels quickly; slow continuous contact permits1° selection.
   Initial contact does not change a value and touching during momentum stops it.
   Slow release adds no coast. Momentum is bounded; Reduce Motion removes coast.
   North crosses continuously359→360→001 in either direction.
3. Minutes and seconds cycle00…59. John explicitly confirmed symmetric carry,
   borrowing and full-duration wrap:03:59→04:00;03:00→02:59 backward;
   59:59→00:00 forward and00:00→59:59 backward. Direct minute adjustment wraps
   59:ss→00:ss. New complete durations are1…3599 seconds;00:00 is retainable
   but invalid for readiness.
4. Opening/touch-down enters no default. Unset remains distinct from zero and
   outside the numeric cycle: one forward step chooses00 and one backward step59.
   The first selection of a missing component does not infer carry. Preserve first-edit initialization of the other time
   component to00, partial component clearing, Done/pencil retention and exact
   accepted legacy values until deliberate editing. A missing minute stays missing
   while seconds cycle; there is no inferred carry into an independently cleared
   component. Deliberately editing a legacy component starts from its value modulo
   60; untouched legacy duration remains exact, including60:00 and longer values.
   An unset heading starts relative motion from north only after deliberate motion;
   accessibility increment/decrement from unset chooses001°/360° respectively.
5. VoiceOver supplies adjustable one-degree and one-unit time actions with explicit
   units and independent44pt Clear controls. Adapt typography, grouping and scroll
   extent for Larger Text, iPad landscape and iPhone portrait. At accessibility
   sizes, keep the upright value above the360pt compass arc and show cardinal
   arc labels to avoid overlap; time groups stack and remain independently available.
   Keep both controls directly editable. Gestures inside a control edit it; outside scrolls
   the editor. Neither action pans the chart through the panel.
6. F05 optional cue contents, native note/keyboard, Check, readiness requirements,
   logical-leg identity, operational events, live compass permissions and map
   camera contracts remain unchanged. These are preparation durations, not ETA or
   operational flight timers. Existing Inspect original remains available.

## AP-09 unfinished draft recovery · 2026-11-26

Issue #233 implements G05's local per-Flight preparation persistence. After work
begins, route/partial fields/cues, captured mode and provenance, selected editor
and complete plotting Undo snapshots are saved separately from operational
recordings and exports. Untouched exit creates no draft. Recovery of the same
unfinished Flight returns to ordinary Cockpit, unarmed; pencil reopening restores
its editor and geometry-derived D04 interaction. Existing armed recovery wins.

Failed writes retain current in-memory work, expose an independent unsaved pencil
badge and F10 Retry warning, and permit nondestructive pencil exit. Confirmed
unarmed discard returns to Cockpit only after deletion succeeds; cancellation and
deletion failure preserve work. Unsupported/corrupt saved bytes remain preserved
with a scoped recovery error; they cannot arm or silently be replaced. Drafts
never transfer to another Flight or resume with closed/deleted Flights. A later
recorded amendment operation fences an obsolete draft even after failed cleanup.

This supersedes only older statements that restart discards unarmed preparation.
Operational recording schemas, recovery policy, Arm/disarm and exports retain their
existing contracts. Arm remains the AP-11 placeholder in preparation. Runtime
verification and human visual acceptance are recorded separately in the
[AP-09 matrix and ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-09-implementation.md).

## AP-10 unarmed departure warning · 2026-11-28

Issue #234 derives departure availability from Flight-reported progression and
route occurrence, including same-leg positions. An overtaken unarmed departure
retains its anchor, intermediate points, rejoin and entries until explicit
correction. Cockpit presents F10's contextual alert once per invalidation;
Later leaves the unavailable warning and incomplete readiness. Pencil exit works.
Update departure chooses an eligible original-route occurrence before rejoin;
cancellation preserves the draft. A valid replacement clears only required values
on changed geometry, retaining surviving cues and unaffected entries. It never arms.

Owner decision in the implementation conversation (2026-11-28): Later's
acknowledgment survives cold restart. The same invalidation does not alert again;
the warning and unavailable Arm remain. A newly invalidated departure has a new
alert identity. Owner decision (same conversation): an expanded successor checklist
retains priority; the alert appears after checklist dismissal. This adds local
preparation acknowledgment to AP-09's snapshot;
operational recordings, armed missed-departure handling, execution/rejoin, GPS
and elapsed-time behavior retain their contracts. Arm delivery remains AP-11.
The [AP-10 matrix and ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-10-implementation.md)
records verification and separate human visual acceptance.

## AP-12 accepted inspection and explicit disarm · 2026-11-28

The pending Armed pencil opens read-only accepted route/leg values in the shared
workspace. Leg rows and map legs open the same static value inspection; plotting,
field entry, Check and replacement confirmation are unavailable. Closing with the
pencil returns to the unchanged regular Cockpit.

Before reported departure, **Disarm and edit** stages a Flight-keyed recoverable
copy of the accepted preparation, commits the existing durable pending cancellation,
and persists the resulting unarmed preparation before enabling editing. Heading,
leg time, mode, optional cues and geometry are preserved. **Disarm and discard**
uses the explicit F10 confirmation (Keep armed / Discard); cancellation preserves
Armed, and completion returns to Cockpit only after reversal and deletion succeed.
Failure retains the last committed operational state and a Retry with the same
operation identity. A failed deletion cannot reopen discarded preparation.

Owner clarification in the #236 implementation conversation: **reported departure
is the disarm cutoff**. Manual Awaiting Start leg remains grey with its explanation
and permits inspection only. Starting the first replacement leg changes the pencil
to green Flying; it also permits inspection only. No activated-route reversal,
further amendment creation/replacement, Start now, or new flying control is added.
This clarifies G04/G07's Armed/Awaiting boundary without changing progression.

This slice supersedes the earlier pending-menu Replace/Cancel preparation entry
and activated-route draft creation. Existing operational cancellation/replacement
commands and journal contracts remain available to their existing recording/replay
boundaries. Ordinary original-destination reporting, timer, target, checklist,
heading/ETA revisions, missed-departure handling and Flight Undo remain unchanged.
See the [AP-12 acceptance matrix and verification ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-12-implementation.md).
Human visual acceptance remains separate.

## AP-11 explicit Arm · 2026-11-28

Preparation now derives readiness from eligible forward anchors, distinct formed
segments and usable entries in the captured Manual/Assisted mode. Missing reasons
appear beside Arm; an open field editor must be closed before arming. The later
D05.2 new-entry duration range remains 1…3599 seconds, with unchanged accepted
legacy durations preserved. No separate Validate or Start now is exposed.

Only explicit Arm invokes the existing scheduled confirmation. Arming keeps the
last published route visible and guards competing preparation changes. Durable
success returns to Cockpit with the Armed pencil; failure retains preparation and
offers Retry arming with the same operation identity. An unresolved write cannot
be edited into another operation. Existing timer origin, scheduled shortened
destination and progression policy remain unchanged. Cleanup follows success;
operational recovery and its journal fence prevent obsolete preparation from
returning unarmed even if cleanup fails.

This checkpoint supersedes the AP-01 disabled-placeholder statements and AP-03/
AP-09/AP-10 future-Arm notes only. Their dated approvals remain historical.
Armed editing/disarming remains AP-12; flying controls and recording format are
unchanged. See the [AP-11 acceptance matrix and verification ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-11-implementation.md)
for actual validation results and pending human acceptance.

## Approved future preparation revision · 2026-11-24

John approved the [preparation behavior](../reconciliations/2026-11-23-route-amendment-preparation/proposed/preparing-an-amendment.md)
and [D03 plus retained D02 states](../reconciliations/2026-11-23-route-amendment-preparation/proposed/design-revision-d03.md),
reviewing checkpoint [46967c5](https://github.com/johnbenz13/NavigationFlight/commit/46967c5d8bb3f15e27e00835572d7300c491364e).
This is approved future behavior, not a claim of delivery. The earlier contract
and completed acceptance remain historical evidence. The scoped preparation
revision takes precedence where it conflicts with the rows below:

| Earlier scope | Approved preparation replacement |
| --- | --- |
| RA-01/RA-19 entry and pause/play | G01/G02: pencil toggles a single workspace; plotting is explicit and off on return. No separate pause/play or staged Finish here/review gate. |
| RA-03/RA-10/RA-11 field presentation | G03: separate heading and leg-time wheel sections, partial independent values and bounded cue wheels; Check never overwrites entries. |
| RA-05 preparation confirmation | G04: readiness is derived; explicit Arm commits via existing scheduled confirmation. Start now is removed from preparation and armed inspection. Existing flying execution contracts remain outside this revision. |
| RA-12 pending indicator/edit entry | G01/G04/G07: status badges, read-only Armed/Flying inspection and explicit disarm before pending edits. Creating another amendment while already flying is deferred from this slice. |
| RA-13 unconfirmed recovery | G05: persist unfinished per-Flight work, recover unarmed into regular Cockpit, preserve partial entries and warn on stale departure. |
| Preparation layout | G06/D03: stable shared Cockpit extent, fixed timing/actions and scrolling leg list. Contextual node 29:989 approves only pencil/status text; all other regular Cockpit UI remains its existing approved design. |

Other flying, rejoin, Flight Undo, recording/history and Debrief requirements
remain unchanged. See the [approved published task breakdown](../reconciliations/2026-11-23-route-amendment-preparation/proposed/tasks/README.md)
for approved implementation boundaries. Publication is complete under #224;
implementation still needs a separate request.

## AP-01 implementation scope · 2026-11-24

The #225 implementation introduces the pencil toggle, separate transient plotting
flag, in-memory draft/editor retention, light current-leg timing strip and fixed
workspace actions under the shared Cockpit layout. Untouched exit removes the empty
draft; edited exit preserves work and reentry turns plotting off. Lifecycle badges
are derived independently from existing draft, pending and activated Flight facts.
The first replacement leg remains grey while awaiting Manual Start leg.

Owner clarification during implementation: **Arm is a disabled placeholder with no
operational effect until AP-11**. The preparation workspace exposes neither Start now
nor separate pause/resume controls. Existing domain confirmation, progression,
recording and recovery operations retain their contracts. The staged route commands
and existing field editor remain until AP-02 and AP-04/05 respectively; disk draft
recovery remains AP-09 and Armed management remains AP-12. Activated amendment
status is projected here; accepted-amendment inspection commands remain AP-12.

Only this scope supersedes the earlier delivered preparation UI. Runtime visual
acceptance remains separate; see [AP-01 evidence](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-01-implementation.md).

## AP-02 implementation scope · 2026-11-24

Issue #226 projects every formed adjacent segment before a rejoin, with stable
plotted-point/route-occurrence identities. Plot points and Done plotting control
placement independently from leg selection. The vertical list remains visible
while plotting; stopping permits the existing leg editor before rejoin. Plotting
map taps cannot open the value editor, and plotting-off taps cannot add points.
The removed horizontal chips and Finish here/Review legs workspace gates are
superseded by the continuous list. Existing accessible waypoint, map-center and
explicit return/occurrence inputs are retained under Map tools while plotting.

Owner scope clarification: heading and leg time have separate Not set displays,
but saving still requires complete valid values until AP-04. Automatic rejoin
completion remains AP-03; point correction, wheels, Assisted defaults, persistence
and arming remain their dedicated tasks. Final-route validation still requires a
valid later rejoin and preserves the original destination. Preparation does not
change Flight timing, route or recording events. Runtime evidence and pending
human acceptance are tracked in the [AP-02 ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-02-implementation.md).

## Pilot outcome

From Cockpit, the pilot can quickly prepare and confirm a different route for the current Flight when weather, a controller instruction, or a shortcut changes the route they intend to fly. They can use existing waypoints and map points, including a departure partway along a leg.

## Existing behavior

- [Flying a Leg](FLYING-A-LEG_SPEC.md) includes heading and ETA revisions within an active leg. Those values are scoped to that leg and retain their existing behavior.
- [Progression policy](PROGRESSION-POLICY_SPEC.md) determines whether the successor starts automatically after a reach report or awaits an explicit start. The amendment changes which leg is the successor where applicable.
- [Cockpit operational cues](COCKPIT-OPERATIONAL-CUES_SPEC.md) define when planned altitude and frequency changes become due. RA-16 defines how those cues extend to amendment legs and rejoin.
- [Automatic recording and recovery](AUTOMATIC-FLIGHT-RECORDING-AND-RECOVERY_SPEC.md) and [Flight evidence export and debrief](FLIGHT-EVIDENCE-EXPORT-AND-DEBRIEF_SPEC.md) are affected by any change to the flown route and its history.
- The [architecture](../architecture.md) describes RouteAmendment as a placeholder. The [glossary](../../GLOSSARY.md) establishes manual-navigation primacy and uses Reference result for an explicit cross-check.

## Agreed scope and behavior

Product decisions from John across rounds 1 through 4 on 2026-11-22 and the Cockpit reconciliation on 2026-11-23.

| ID | Observable behavior |
| --- | --- |
| RA-01 | A one-tap pencil icon with the accessible name Amend Route opens map drawing mode from Cockpit while a Flight is underway, including between legs. Its exact placement is reviewed in Figma with the existing Cockpit layout. |
| RA-02 | The pilot selects a departure on the active or remaining route and a rejoin point farther along that route. Either point can be an existing waypoint or partway along a leg, including two points on the same leg. The pilot taps intermediate map points or existing waypoints in order and the app connects consecutive points with straight legs. Anchors and transitions use the pilot's map selection and actions. The amendment does not use GPS to place anchors, determine arrival, or advance navigation. The original destination remains the destination. |
| RA-03 | In Manual mode, the pilot enters a heading and flight time per new leg. Check reveals the app's estimates for comparison without changing the pilot's entries. In Assisted mode, the app pre-fills editable heading and flight time per new leg. Review shows the working values in either mode. The pilot selects the mode in Settings. |
| RA-04 | The app calculates the continuous original-route interval between the departure and rejoin points and shows it in grey dashes in operational Cockpit. The pilot can correct its extent by editing the anchors or selecting the intended leg when ambiguous. There is no eraser in the first release. |
| RA-05 | The draft does not affect the flight. Confirmation accepts the amendment. For an immediate departure the pilot explicitly chooses to start now. Confirming a future departure partway along a leg makes that point the destination of the shortened leg when it is current. The amended legs wait until the pilot reports reaching that destination and follow the Flight’s progression policy. The bypassed portions are inactive for normal Cockpit navigation. The imported Flight Plan and recorded flight history are preserved. |
| RA-06 | New amendment legs show minute marks and can show drift lines in Assisted mode. Manual amendment legs show neither aid, including after Check. Existing original-leg behavior continues. |
| RA-07 | Timed identification points on amendment legs and the flight ruler are deferred to follow-up releases. |
| RA-08 | The preceding operational leg ends at the departure point of the first replacement leg. The final replacement leg arrives where the first retained leg departs. Partway anchors are pilot-reported navigation boundaries. Before a scheduled mid-leg departure, the normal destination Identify and Reach actions apply to the departure point. The original destination is excluded from normal Identify and Reach while the amendment is pending. A departure at an existing arrival waypoint keeps that waypoint and the normal actions. A scheduled departure and rejoin apply the captured progression policy after a reach report. Start Now asserts departure at the selected anchor and starts timing immediately. A partway departure preserves elapsed time on the leg being left and records departure at the anchor without recording arrival at the original destination. |
| RA-09 | Manual is the initial Settings default for new and existing installs. The app captures the selected mode when the pilot starts a draft. It stays with the draft and the confirmed amendment. Assisted uses the existing Cockpit drift visibility control. |
| RA-10 | Confirmation requires a heading and flight time for every new leg. If the app cannot estimate either, it identifies the missing value and accepts pilot entry in either mode. |
| RA-11 | Each amendment leg supports optional altitude, frequency, and a visual-reference note. The note can describe departure, en-route and arrival references without creating navigation targets or timing events. |
| RA-12 | One amendment can await departure. While pending, the existing Cockpit pencil shows a clock badge. Tapping it opens amendment management without adding a console row. The pilot can replace or cancel the amendment before departure. Once underway, the pilot can create a further amendment from the remaining route, with flown portions preserved in Flight history. |
| RA-13 | An open draft survives leaving and returning to Cockpit while the Flight continues in the app. After app restart, confirmed amendments and pending departures are recovered with the Flight and unconfirmed drafts are discarded. If progression makes the draft departure unavailable, confirmation requires an updated departure. |
| RA-14 | Manual Check and Assisted estimates use the Flight's selected navigation mode, imported magnetic variation, and plan-wide planning airspeed. Planned-wind estimates use the plan-wide wind. New legs do not inherit per-leg wind or speed overrides. The no-wind result is labeled magnetic course and identifies the no-wind assumption. The planned-wind result is labeled magnetic heading. The app supports both estimate contracts. The planned-wind selector is deferred, and the current Cockpit workflow remains no-wind. Unavailable estimates follow RA-10. Assisted minute marks use the working duration in review and the confirmed duration during navigation. |
| RA-15 | At a partway departure, the old leg's timer remains continuous until departure. On a partway rejoin, the retained segment starts a new timer under the Flight's progression policy. Its planned duration is scaled by the remaining fraction of the original leg. Retained targets ahead use times relative to the new start. Bypassed targets do not receive reached or passed-without-report outcomes. |
| RA-16 | Entered altitude and frequency are advisory leg-start cues. An omitted value leaves the last planned value visible as a reference. At rejoin, show the original plan's values for that point and resume upcoming cues on the retained route. Bypassed changes do not replay. |
| RA-17 | The pilot can undo a departure or rejoin report, including Start Now, during the existing 20-second window until another flight-state action occurs. Undo restores the prior active route and continuous timer. Undoing scheduled departure leaves the amendment pending. Undoing Start Now returns the amendment to review. Pending future departures can also be cancelled before departure. |
| RA-18 | Preserve the imported route and record confirmation, cancellation or replacement, departure, rejoin, and undo as distinct events. Flight History and Debrief show the operational route and bypassed portions separately from the recorded aircraft track. Unconfirmed drawings produce no amendment events. |
| RA-19 | Drawing mode is visibly distinct. Taps add or select draft points, and pan, zoom, and rotation remain available. The pilot can edit or remove draft points, undo the last plotting action, or explicitly discard a nonempty draft. Plotting does not report a point reached. With a draft open, a separate pause icon beside the pencil restores the operational Cockpit and hides draft plotting and overlays. A play triangle then identifies the paused draft and reopens the same drawing or review step with its values. |
| RA-20 | Anchor validity follows operational route order. When lines overlap or cross, the pilot selects the intended leg. A new leg can cross the route without rejoining it. Confirmation requires an explicit rejoin strictly ahead of departure, distinct consecutive points, and a replaced section of the operational route. Invalid points are explained in context and the rest of the draft is preserved. |
| RA-21 | New legs and retained portions after a partway rejoin begin with their own confirmed or rebased original values. Prior heading and ETA revisions stay with the leg on which they were made. The configured checklist is captured when each leg starts, according to the current automatic or manual progression rules. |
| RA-22 | A confirmed route or boundary change is recoverable before the app reports success. A failed save leaves the last confirmed route operational. Cockpit preserves the draft or pending amendment as appropriate and offers retry without duplicating a route or timing event. Unrecoverable confirmed route state follows the existing incomplete-Flight flow. |
| RA-23 | While a shortened leg is current, the pilot can explicitly report the original destination reached from the pending pencil’s management menu if they continued along the original route. Ask them to keep the amendment pending or cancel it and record the declared original destination reach. The app uses that explicit report and route order, with no automatic missed-departure detection. Keeping pending records neither action. Cancelling and recording the reach is one durable action. A report for the actual departure uses normal amendment activation. |
| RA-24 | Fly a replacement leg in the regular Cockpit. Ready, Active and Destination Identified use the standard route strip, leg identity, instruments, cue and frequency presentation, checklist, Position Check, and Identify/Reach placement and sequence. Use the current leg’s confirmed heading, destination and elapsed-time baseline, with ordinary heading and ETA revision scoped to that leg. At a scheduled departure, Manual progression leaves the first replacement leg Ready and untimed until Start leg. Automatic progression starts timing at the reach report. Start Now starts timing immediately. The bypassed original interval is a chart reference in grey dashes and remains unavailable as a navigation target. RA-06 and RA-07 govern which aids and targets are available. |

The app-computed heading in RA-03 applies to amendment legs. The existing Flying a Leg heading revision and Position Check contracts continue in their own workflows.

## Product acceptance examples

These scenarios illustrate the agreed behavior. Their values are examples.

- **Scheduled Manual departure** (RA-02–06, RA-08, RA-14). The pilot plots a departure halfway along the active leg, one new waypoint, and a downstream rejoin. After Check, the manual entries remain in force and the new legs show neither minute marks nor drift lines. Confirming the future mid-leg departure shortens the active leg and replaces its destination with the departure point. The timer continues from the original start. Identify and Reach apply to the departure point. Reporting it reached preserves elapsed time without recording arrival at the bypassed waypoint.
- **Assisted shortcut and partway rejoin** (RA-05, RA-08, RA-10, RA-14–16, RA-21). An adjusted duration changes the draft's minute marks. When the pilot reports rejoining exactly halfway through a planned 12-minute leg, the retained portion has a six-minute planned duration and a fresh timing origin when started. Original targets beyond the rejoin use the new origin and bypassed cues do not replay.
- **Correcting an ambiguous route** (RA-04, RA-19–20). At a crossing, the pilot can select the intended existing leg. A crossing by a new leg creates no connection until the pilot sets a rejoin. An invalid departure or rejoin can be corrected while retaining the other points and inputs.
- **Interrupted confirmation and Undo** (RA-12–13, RA-17–18, RA-22). A failed save preserves the current route and allows a retry. After a successful save, normal Flight recovery restores the confirmed amendment. Undoing an immediate departure within the available window restores the prior timer and route and opens the draft in review. The committed action and its undo remain visible in history.

## Figma

Status: approved. John approved the product, detailed design, shortened-leg controls, explicit original-destination reporting, and revised pending-pencil management on 2026-11-22.

On 2026-11-23 John approved the [Cockpit revision](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-2) for iPad Pro 11-inch portrait (834 × 1194) and the shared arrival/departure points. The new Ready, Active and Destination Identified frames supersede the dedicated amendment flight console in [14:484](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-484) and [14:579](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-579), and the console treatment in [14:664](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-664). Earlier frames retain their transition-notice, rejoin-geometry and cue references where those are relevant. Apply the [regular iPad landscape](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-2) and [regular iPhone portrait](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-176) to the same replacement-leg states. Drawing, pending management, and Debrief keep their approved surfaces.

- [Detailed design coverage index](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=17-254) in the [stable design file](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B). The pages group [Drawing and review](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=11-90), [Flight, recovery and history](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=11-91), and [Layouts and accessibility](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=11-92).
- The [approved direction index](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=6-137) refers to the [reconciliation Ready Cockpit](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=1-7) and [Active Cockpit companion](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=25-122). The same reference file provides the [landscape](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-2) and [iPhone](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-176) shells. All reference screenshots were inspected on 2026-11-22. The chart and route data are illustrative.

| Workflow | Requirements | Inspectable design |
| --- | --- | --- |
| Entry, pause, resume and preserve the current editing step | RA-01, RA-13, RA-19 | [Pencil only](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=10-92) · [Editing and pause](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=6-34) · [Operational Cockpit with paused draft](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=7-94) |
| Plot, edit, remove, undo the last plot and explicitly rejoin | RA-02, RA-04, RA-19, RA-20 | [Choose departure](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=12-90) · [Edit selected point](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=12-222) · [Choose rejoin](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=17-296) · [Disambiguate overlap](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-114) |
| Discard or correct an unavailable departure | RA-13, RA-19, RA-20 | [Discard confirmation](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-388) · [Departure validation](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-258) |
| Manual leg values, optional cues and comparison | RA-03, RA-06, RA-10, RA-11, RA-14 | [Review](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=6-34) · [Edit leg values and cues](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-485) · [Required values missing](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-610) · [Check result](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-659) · [Check unavailable](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-794) |
| Assisted values and map aids | RA-03, RA-06, RA-09, RA-10, RA-14 | [Mode preference](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-230) · [Assisted review](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-924) · [Drift lines off](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=16-405) · [Missing estimate](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-1068) |
| Scheduled departure and a pending amendment | RA-04, RA-05, RA-08, RA-12 | [Shortened active leg](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-1236) · [Departure point identified](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=23-296) · [Pending pencil](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-1274) · [iPad pencil popover](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-266) · [iPhone management sheet](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-461) · [Cancel confirmation](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-362) · [Review replacement](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-743) |
| Immediate departure, start policies and rejoin | RA-05, RA-08, RA-15–RA-17, RA-21, RA-24 | [Ready](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-3) · [Active](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-6) · [Destination Identified](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-9). Use the regular handoff and the [retained interval and cue reference](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-664) at rejoin. The former amendment panels are historical. |
| Durable saves and recovery | RA-13, RA-22 | [Saving](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-883) · [Retry with draft preserved](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-751) · [Recovered pending amendment](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-1070) · [Unrecoverable amendment](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-1011) |
| History and route evidence | RA-12, RA-17, RA-18 | [Debrief routes and timeline](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-423) |
| Device, input and accessibility variants | RA-01–RA-06, RA-19, RA-24 | [iPad landscape](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-90) · [iPhone portrait](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-141) · [Numeric keyboard](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-198) · [Compact Larger Text](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-254) · [VoiceOver and responsive contract](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-301) |
| Explicit original destination report | RA-23 | [Manage · report original destination](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-266) · [Explicit original-destination report](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=23-384) |

### Existing patterns and scope

- Reuse the approved [Flight recovery entry](https://www.figma.com/design/ZrGA7ZuOACWtXA4mR7cwdc?node-id=38-275) before showing a recovered amendment. Existing end-as-incomplete confirmation applies. Successful recovery of an active amended leg uses the same operational state as an active amendment; it has no restored Undo action or draft.
- Retain the approved [leg-start checklist](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=41-2), [original-leg ETA and heading interactions](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=201-921), [Settings treatment](https://www.figma.com/design/HludOIJu7Ko46X4pmkGvTx?node-id=3-628), and [Debrief replay shell](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=73-321). A no-GPS Debrief inherits the [action-only layout](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=95-522). The amendment and bypassed route remain meaningful with or without a recorded aircraft track.
- A further amendment on the remaining route uses the same drawing and review states. Undo returns to the pending amendment, pre-departure Cockpit or draft review as specified by RA-17. Rejoin under Manual progression uses the same ready-to-start treatment before timing the retained portion.
- The last replacement leg uses the ordinary Reach action for its shared rejoin point when RA-T05 delivers the transition. Rejoin restores the retained route’s own timing, targets and cues in the regular shell. At the final route destination, use the existing Navigation Complete sequence.
- The flight ruler, timed identification points on amendment legs, and iPhone landscape remain outside this release.

The original detailed design contains 31 visually inspected frames and design notes in addition to the three approved direction frames. The revised shortened-leg controls, pending-pencil management, and explicit original-destination path were rendered and approved. The pending pencil opens a transient popover on iPad and a native sheet on iPhone. Dismissing either returns to the same operational Cockpit. The original-destination reporting action appears only while a shortened leg is current. It includes keyboard, Larger Text, VoiceOver order, reduced motion, and window sizing as design evidence. Runtime behavior and accessibility verification are pending implementation. The Figma coverage index links to the approved product spec.

## Delivery state

Product, main-screen direction, and detailed design are approved. The [technical design](../technical/IN-FLIGHT-ROUTE-AMENDMENT-TECHNICAL-DESIGN.md) is approved, including the planned-wind selector deferral and the cancellation-plus-reach transaction. The shortened-leg and explicit-report details reflect the latest clarification. The [approved delivery plan](IN-FLIGHT-ROUTE-AMENDMENT_DELIVERY-PLAN.md) records the GitHub publication.
