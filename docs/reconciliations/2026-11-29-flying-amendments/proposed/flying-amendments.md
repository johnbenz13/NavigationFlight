# Flying amendments · approved product agreement

Status: **product approved by John · 2026-11-29**. John explicitly answered
“I approve” to the complete product agreement. Design direction, paired visual
baseline, technical design and implementation remain separate approvals.
The reviewed pre-approval draft SHA-256 is `c80e23a9fab95140398acc4f1cbd44cfda81b1f8a856fb30373bf47bf4db1e10`.

This document retains the reviewed agreement and its scoped supersessions as
approval history. The canonical
[route-amendment specification](../../../features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md#flying-amendments--product-approved--2026-11-29)
now carries the approved continuation; this is not a second canonical spec. Regular
flight behavior remains governed by [Flying a Leg](../../../features/FLYING-A-LEG_SPEC.md)
and [Position Check](../../../features/POSITION-CHECK_SPEC.md).

## Outcome and delivery boundary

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

## Behavior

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

## Scoped supersessions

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

## Figma

Design status: **direction approved by John · 2026-11-29**. [D02 · iPad portrait](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=8-24)
shows the armed route on the map with the existing pencil and Next leg disclosure
closed. John's subsequent correction preserves the exact existing Cockpit and
Next leg panel; map roles/labels are the visual amendment scope. D01's new status
card and altered panel are superseded. [Direction review and inspected references](design-direction-d02.md)
record this boundary. John approved the corrected direction; Undo, recovery,
Assisted, Debrief and secondary-layout coverage now proceed under that direction.
Full-state and paired-baseline approval remain separate.

John further specified that Checklist · Noted and Next leg stay aligned in one
horizontal row, and dashed route lines apply only to the bypassed previous planned
route. Amended legs use solid lines in the distinct amendment color; retained
route lines remain solid. The canonical specification and current D02 preview
record these presentation corrections.
