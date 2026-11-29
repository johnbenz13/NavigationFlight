# Flying amendments · planning continuation

## Status and authority

[Product agreement](proposed/flying-amendments.md) approved explicitly by John on
2026-11-29; [D02 design direction](proposed/design-direction-d02.md) was explicitly
approved by John after the disclosure/line-style corrections. John requested this continuation on 2026-11-29
after reviewing amendment preparation and flight execution, explicitly authorized
closing #224, and invoked `plan-new-feature` to address remaining gaps.

This effort continues the existing [product specification](../../features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md),
[delivery plan](../../features/IN-FLIGHT-ROUTE-AMENDMENT_DELIVERY-PLAN.md), and
[technical design](../../technical/IN-FLIGHT-ROUTE-AMENDMENT-TECHNICAL-DESIGN.md).
It does not replace their approval history or introduce a second canonical spec.
New proposals below are unapproved until explicitly agreed. Preserve the
[preparation effort](../2026-11-23-route-amendment-preparation/README.md)
and its recorded owner decisions.

Inspected baseline: `064f3bc1816467d2106aafda7681c2d0c236db2d` (local main).
Planning branch: `reconcile/2026-11-29-flying-amendments`.
Configuration: [planning destinations and review setup](../../architecture/planning-configuration.md).

Figma: [Flying amendments](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ),
created in Navigation Flight project `676737789`. Current direction:
[D02 · iPad portrait](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=8-24).
Status: **direction approved** by John, 2026-11-29. C01–C09 coverage and explicit
reuse rules were explicitly approved by John on 2026-11-29. Native product/index
document: [3:4](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=3-4).
Figma session: `bb9d3e70-5bac-45a4-8bac-a470358c263e`.

Owner correction · 2026-11-29: preserve the existing Cockpit, AP-12 pencil
lifecycle design and Next leg panel unchanged. Visual changes belong on the map:
bypassed original geometry, departure/rejoin labels and amended-leg styling.
An optional small amended indicator is not yet a requirement and is not added.
D01's extra Armed card and amendment-specific panel design are superseded;
D02 leaves Next leg closed and binds its expanded state to the current component.
Further owner corrections: Checklist · Noted and Next leg share one aligned
horizontal disclosure row; only bypassed previous planned route geometry is
dashed. Amended legs are solid teal and retained route lines are solid. These
corrections are reflected in D02's current frame and retained preview.
John subsequently confirmed that active amended legs remain solid teal with
existing active-leg emphasis; retained original legs use ordinary route styling.

## Tracking disposition

- [#224](https://github.com/johnbenz13/NavigationFlight/issues/224) is closed at
  the owner's explicit request; all 12 preparation children are closed.
- [Closure scope and evidence](https://github.com/johnbenz13/NavigationFlight/issues/224#issuecomment-7253122198)
  distinguish preparation delivery from flying follow-ups and pending historical
  acceptance records. Closure does not retroactively approve visual criteria.
- [#210](https://github.com/johnbenz13/NavigationFlight/issues/210): departure/rejoin Undo.
- [#211](https://github.com/johnbenz13/NavigationFlight/issues/211): remaining Assisted flight behavior and map aids.
- [#212](https://github.com/johnbenz13/NavigationFlight/issues/212): Debrief and diagnostic evidence.
- [#255](https://github.com/johnbenz13/NavigationFlight/issues/255): successive
  amendments, explicitly deferred from this delivery at John's direction.
  Published as a backlog planning follow-up, not implementation-ready work.
- Reconcile existing issues before proposing new implementation slices; their
  publication still awaits the delivery-agreement stage. No implementation,
  commits, pushes, tests, builds or simulator launches are authorized by this
  planning invocation.

## Established intent and baseline evidence

The owner's requested invariant is: unarmed preparation leaves the regular Flight
operational; an armed amendment follows the same leg-execution behavior as regular
legs when its scheduled departure is reported. Arming is not a departure report.
Keep automatic/manual progression separate from Manual/Assisted amendment entry.

Prior review inspected Flight, cockpit presentation/actions, map projection,
recording and recovery at the baseline above. Eleven focused test selections
passed, with selected parameter cases; this is historical evidence, not a complete
suite or new visual validation. No checks have been run for this planning effort.

Source inspection found the principal departure/replacement/rejoin machinery in
place, including durable transitions, accepted heading/time values, heading/ETA
revisions, checklist capture and retained-route recovery. These observations do
not independently establish acceptance of every flying state.

## Decision tree · round 1

Settled roots:

- Preserve regular Cockpit patterns, pilot-reported progression, original Flight
  Plan reference and existing preparation behavior.
- Carry forward ordinary bounded Undo semantics and scheduled departure;
  do not silently reintroduce the superseded Start now preparation action.
- Preserve the configured iPad portrait/landscape and iPhone Pro portrait targets,
  supported text sizes, touch usability and Reduce Motion. Screen-reader scope
  follows repository owner decisions.

Settled in John's round-1 response on 2026-11-29:

- Q2: include Debrief/diagnostic evidence (#212) in this effort's completion
  criteria.
- Q3: preserve Arm → report departure reached → captured progression; do not add
  a separate Start now action. Reconcile older flying/Undo wording accordingly.
- Q1 follow-up: after the effort assessment, John answered yes to deferring
  repeated amendments. Keep one activated amendment per Flight, including after
  rejoin; [#255](https://github.com/johnbenz13/NavigationFlight/issues/255) tracks
  the broader RA-12 behavior. This exclusion does not block the scoped delivery.

Existing unchanged approved behaviors do not require renewed interviews.

Factual reconciliation: RA-12 and the older technical design already approve
further amendments, including prior replacement legs and bypassing a previous
unreported rejoin. AP-12 defers that behavior from preparation; it does not reject
it permanently. Ordinary successor disclosure is already required, but its exact
pending-amendment content is not explicit. Propose the first replacement at the
departure boundary and preserve earlier original successors until that boundary.

## Decision tree · round 2

Round-2 responses:

- Q4: John clarified that when the amendment is armed, Next leg should
  automatically become the amended leg instead of the original planned leg.
  Record this as automatic operational-successor selection, not a new manual
  preview switch. John subsequently confirmed yes to retaining intervening
  original legs when departure is farther ahead: A → B previews B → C, and
  B → C previews C → X for an amendment C → X → D on A → B → C → D.
- Q5: yes; keep optional visual-reference notes available through pencil →
  accepted leg inspection during flight, without adding an always-visible
  cockpit field. Existing source already exposes notes there.

Q4 proposal consolidated for product approval: show the actual successor's accepted heading,
duration and optional cues. Inspection does not activate the route or restart
timing. At the departure boundary the successor is the first replacement leg;
the bypassed original successor is never offered as Next leg.

Additional factual input: [#220](https://github.com/johnbenz13/NavigationFlight/issues/220)
retains earlier operational-geometry/Position Check and adaptive-motion
verification gaps. Reconcile relevant cases in this delivery's verification
contract. Preserve later owner exclusions for small-iPhone maximum accessibility
text and screen readers; do not import the old ticket wholesale or silently close
unrelated failures.

## Repeated-amendment effort assessment · provisional

Read-only source assessment at the baseline above; no prototype or implementation
has been performed. John approved deferring repeated amendments as a separately
tracked, explicitly excluded capability for this delivery; #255 records it.

The implementation stores one `activatedRouteAmendment` in Flight, including after
rejoin. `Flight.legIDs` composes the imported prefix, that amendment's replacements
and its retained suffix. `PendingRouteAmendment.canConfirm` rejects confirmation
once an activation exists. Cockpit entry likewise opens accepted inspection.
Those guards express a deeper single-activation model; removing them would not
preserve earlier replacement legs, split identities or route history.

| Work package | Incremental work beyond current single-amendment delivery |
| --- | --- |
| Route composition and identities | Preserve successive operational route revisions, replacement/split leg identities, prior history and superseded rejoin boundaries |
| Recording, recovery and Undo | Replay multiple activations deterministically; maintain transaction/retry identity, restoration and existing package compatibility |
| Cockpit and map integration | Separate previous accepted inspection from new preparation; preserve timer/target, mode, cue and map-role continuity |
| Debrief/export and verification | Represent successive changes and Undo without losing prior facts; cover nested/overlapping splices and cold recovery |

Budgetary estimate for full repeat support: **5–10 focused engineering days**,
including implementation and focused integration/regression verification, with
medium-to-high uncertainty. This is incremental effort, not an estimate for all
remaining flying-amendment work. Product/design iteration and owner review elapsed
time are additional. Detailed interface design could materially change the range.

Restricting entry to after rejoin removes some overlapping-boundary cases, but
does not remove the route-history/recovery work. Clearing the existing activation
would restore imported `sourceLegIDs`, losing the earlier amended composition.
Do not present after-rejoin entry as a quick guard removal.

FA-08 is an explicit delivery exclusion; RA-12's broader repeat-amendment
requirement carries into #255. Keep
one effective activated amendment per Flight, including after rejoin; pre-departure
disarm/edit/rearm remains available. Do not claim the broader feature complete
without naming this approved exclusion.

## Product coverage inventory · approved behavior and design mapping

| ID | Behavior or gap | Baseline / planning disposition |
| --- | --- | --- |
| FA-01 | Unarmed drafts never retarget or alter normal flight progression | Preserve; include draft open/hidden, ready, stale and recovery cases |
| FA-02 | Armed future/partway/waypoint departure uses pilot reports and captured progression | Preserve; include Identify, Reach, Manual waiting and recovery |
| FA-03 | Armed Next leg automatically follows the amended operational route | John approved automatic amended successor and retained prefix for farther-ahead departure |
| FA-04 | Replacement legs use normal flight controls and accepted values | Reconcile checklist, revisions, cues, map focus, previous/next disclosures and mode-specific aids |
| FA-05 | Rejoin restores retained route, rebased targets/cues and final completion | Preserve; include same-leg/interior/waypoint/final destination |
| FA-06 | Undo departure/rejoin restores route, target and continuous timer | Existing #210; inspect exact window, invalidation, failure/retry and recovery contract |
| FA-07 | Assisted active/recovered aids follow accepted values and drift toggle | Existing #211; preparation portion delivered by #232 |
| FA-08 | Further amendment on remaining operational route | Explicitly deferred by John; #255; not a blocker for this delivery |
| FA-09 | Debrief/export retains amendment and Undo facts without inferred track | Existing #212; included by John's round-1 scope decision |
| FA-10 | Transition persistence, retry identity and recovery remain atomic | Cross-cutting requirement for every changed operational transition |
| FA-11 | Optional visual-reference notes during flight | John approved existing accepted-leg inspection access; no new always-visible cockpit field |

## Approval and next stages

[Affected-state coverage and inspected references](proposed/design-coverage.md)
now includes C01–C09: expanded Next leg, Manual Ready, active replacement,
identified/rejoin, retained route with Undo, Debrief with/without usable GPS, and
Assisted drift on/off. [Figma coverage contract](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24)
maps preserved controls, native alert presentation and secondary adaptive layouts.
John approved the new examples and reuse rules on 2026-11-29. Native system geometry
is governed by the written platform rule; secondary amendment-specific renders
and new runtime verification are not claimed.

- Product agreement: explicitly approved by John on 2026-11-29 and incorporated
  into the canonical specification. Reviewed draft digest is retained in the approval record.
- Design direction: D02 explicitly approved by John on 2026-11-29; exact frame
  and reviewed PNG hash retained. C01–C09 full state coverage and reuse/device
  rules were subsequently explicitly approved by John on 2026-11-29.
- Technical agreement: [explicitly approved by John](proposed/technical-agreement.md)
  on 2026-11-29, including schema 5 for boundary Undo and diagnostic v2.
  Preserve existing ownership and stable event/route identities.
- Ticket breakdown: [four user-story slices approved by John](proposed/tasks/README.md)
  on 2026-11-29; published and read back as #211/#210 and native children
  #256/#257 under #212, each blocked by #210.

The [product/Figma workflow](../../workflows/PRODUCT-SPEC-FIGMA-WORKFLOW.md)
requires product agreement, primary-screen direction approval, full coverage and
paired-baseline approval before implementation handoff. This index records
completion of the planning gates; implementation remains separately authorized.

John explicitly approved the coverage and authorized a planning-only commit/push
on 2026-11-29. The resulting commit establishes the immutable current product-spec
permalink recorded in Figma. Older source links remain historical provenance.
This authorization does not include application implementation, a PR or merge.

Published paired checkpoint: `46de2ac82d85a04efababed1f82253546667eac5`, verified
on remote branch `reconcile/2026-11-29-flying-amendments`. Figma index `3:4` and
coverage document `23:24` both record John’s approval and the immutable spec link.
Local upstream/tracking metadata could not be written by the sandbox during
push; remote publication itself succeeded and was independently verified.
John subsequently approved the technical agreement and requested continuation
to ticket preparation. Implementation remains a separate authorization.

Approved technical checkpoint: `e0bd553c9928f11b08722f6eac8af9f46d78087a`, pushed
to the same branch; Figma index links it and records technical approval. Proposed
ticket contracts were subsequently approved in user-story form at
`4fc5a967235f986a0d40ee0482b63c6d34bd27aa`. Publication is complete; exact bodies,
labels and native relationships were read back and verified in the
[publication record](evidence/ticket-publication.json). #224 remains closed and
#255 remains open and deferred. No application changes were made.
