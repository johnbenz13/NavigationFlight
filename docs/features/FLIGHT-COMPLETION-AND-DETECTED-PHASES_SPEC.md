# Flight Completion and Detected Phases

Status: product and Direction 02 revision 02 full design approved by John, 2026-12-01. Technical direction and ticket breakdown approved; seven GitHub issues published; not approved for implementation.

## Summary

Help pilots finish a Flight after landing even when navigation completion was
forgotten, disclose advisory detected phases, and provide a completed-Flight
summary with entry to Debrief. Reliable physical-flight detection is a blocking
part of this work; navigation completion must never remove useful landing or taxi
maps and charts while the physical ending remains uncertain.

## Planning checkpoint

- Owner: John. Decisions Q1–Q17 approved in conversation on 2026-12-01, with
  Q4 explicitly qualified by sensor reliability and cockpit availability.
- John subsequently approved terrain as optional supporting evidence: it improves
  confidence where available and is not a prerequisite for automatic detection.
- Stage: ticket set published; immutable source linkage pending. John approved the complete product draft, Direction 01,
  and then Direction 02 revision 02 full design on 2026-12-01 (explicit message:
  “I approve the design”). This includes the owner-requested cockpit-context,
  phase-color and Return to Flight revisions. John subsequently approved the
  technical direction (“I approve the technical direction, move to tickets”).
  Ticket breakdown and GitHub publication were subsequently approved;
  implementation remains a separate gate.
- Inspected source baseline: `ada05ca4c302362136fd1c84aa887e9dc5bae7aa`.
- Planning branch: `feature/flight-completion-and-detected-phases`.
- No implementation, tests, builds, simulator runs, Git commits or pushes
  have been performed for this plan.
- Next: review the [seven enriched ticket drafts](flight-completion-tickets/README.md)
  and their blocking edges before publication. The
  [technical direction](../technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md) is approved. All 19 active coverage frames/state
  sets have been rendered and inspected; this is not sensor/runtime verification.
- Research: [flight-phase detection findings](../technical/FLIGHT-PHASE-DETECTION-RESEARCH.md)
  compare established detectors, Apple sensor semantics, terrain options, and a
  proposed evaluation approach. The replacement direction and experimental evaluation policy are approved for
  planning; no production threshold validation or automatic-ending release is claimed.

## Existing contracts and proposed changes

This proposal extends [Automatic Flight Recording and Recovery](AUTOMATIC-FLIGHT-RECORDING-AND-RECOVERY_SPEC.md)
and [Flight Evidence Export and Debrief](FLIGHT-EVIDENCE-EXPORT-AND-DEBRIEF_SPEC.md).
Their existing privacy, pilot navigation authority, immutable evidence, recovery,
and Debrief contracts remain applicable unless explicitly superseded here.

This approved future specification supersedes recording behaviors 26–30 for
post-landing completion without all route reports, behaviors 32–33 for the
pilot-confirmed ending fallback, and extend behavior 20 with advisory phases.
FC-017/023 explicitly extend FE-005 only for a mistaken ending of the still-loaded
Flight within its continuation window: the ending remains in history and a later
correction continues the same Flight. Historical closed Flights are not reopened.
This differs from retrospective analysis, which still cannot change an outcome.
These changes are approved future behavior, not claims of current delivery. It does not
retroactively reclassify previously closed recordings.

Inspected implementation differs from recording behavior 30: the recording engine
retains an open recording after detected stop when navigation is active or has
reached the final waypoint. Existing completion requires the final leg to be
completed. Current physical observations are preparing, ground movement, airborne,
landed awaiting stop, stopped, and unavailable; detailed airborne phases are new.

The inspected landing policy requires altitude plus vertical uncertainty to be
below departure ground altitude plus 45 m. This one-sided comparison can reject a
higher destination and does not establish proximity to local ground at a lower
destination. The current stopped detector state also has no resumed
movement transition. These are constraints to correct and validate, not behavior
to preserve as an approved policy.

## Behavior

### Navigation and physical ending

1. **FC-001 — Separate completion conditions.** Navigation completion and physical
   flight ending remain distinct. Navigation completion alone does not end physical
   recording or replace the operational cockpit with a summary.
2. **FC-002 — Forgotten-action reminder.** When reliable landing and sustained-stop
   evidence exists but navigation has not been completed, show a persistent,
   nonblocking cockpit reminder offering Complete Navigation and Keep Recording.
   It must not cover maps or charts with a modal and has no response timeout.
3. **FC-003 — Normal completion after confirmation.** Confirming the reminder
   produces a normally Complete Flight, retaining physical landing/stop times and
   separately recording the later pilot confirmation and forgotten-action origin.
   It never backdates the pilot action.
4. **FC-004 — Preserve route evidence.** The post-landing completion path works
   even when the final waypoint was not reported or the planned route was not
   finished. It does not invent target reaches or mark unflown legs completed.
5. **FC-005 — No response is not consent.** Ignoring the reminder leaves
   completion unresolved. Keep Recording suppresses the reminder until a new
   landing/stop event or the pilot opens recording details. Recovery and eventual
   expiry follow FC-018; this does not authorize unlimited recovery freshness.
6. **FC-006 — Uncertain evidence preserves the cockpit.** Missing, stale, invalid,
   or conflicting evidence prevents automatic transition to the completion screen.
   The map and charts remain available after Navigation Complete, and recording
   continues under the existing availability and recovery contracts.
7. **FC-007 — Pilot-confirmed fallback.** When automatic physical ending cannot
   be established, an explicit End Flight action lets the pilot confirm landing
   and stopping. The summary distinguishes a pilot-confirmed physical ending from
   an automatically detected ending. Cancellation leaves recording unchanged.

### Physical-flight detection

8. **FC-008 — Correctness blocks delivery.** Correcting and validating landing
   detection is a prerequisite for delivery of automatic completion transitions.
   Merely enlarging departure-altitude tolerance is not an accepted solution.
9. **FC-009 — Different elevations and partial starts.** Detection must support
   landing above or below departure elevation and recordings begun airborne.
   Herzliya-to-Rosh-Pina is a motivating elevation-difference scenario, not a
   detector threshold or an approved private fixture.
10. **FC-010 — Conservative ending.** Slow flight, holding, signal loss, noisy
    stationary samples, touch-and-goes, go-arounds, temporary stops, and resumed
    taxi movement must not falsely finish a Flight. A single sample is insufficient.
    Uncertainty preserves recording and operational cockpit access.
11. **FC-011 — Evidence-based acceptance.** Detection review must compare known
    failed and successful Flights and adverse scenarios, retaining recorded versus
    replayed distinctions under FE-021–FE-026. Private recordings require separate
    authorization and sanitization before becoming repository fixtures.

### Recording disclosure and completion screen

12. **FC-012 — Advisory phases.** The disclosure opened through Recording shows
    an advisory detected phase without exposing live position or raw sensor values.
    Candidate labels include taxiing, takeoff, climbing, cruising, descending,
    landing, and stopped. A phase appears only when supported; Unknown / GPS
    unavailable is available when evidence is insufficient. Operational labels
    must remain distinguishable from directly recorded observations.
13. **FC-013 — Flight Completed entry.** After explicit navigation completion and
    reliable landing plus sustained stop, automatically present Flight Completed.
    The pilot-confirmed physical-ending fallback may also enter this screen, with
    its manual origin disclosed. Physical stop alone never confirms navigation.
14. **FC-014 — Summary and Debrief.** Flight Completed shows a compact high-level
    summary, planned route and recorded-track map, and Open Debrief for this Flight.
    Track gaps and unavailable values remain explicit. This is a historical view,
    not live position guidance.
15. **FC-015 — Cockpit remains accessible.** Flight Completed always provides
    Return to Flight. Opening the summary or Debrief never makes those
    operational resources inaccessible. Return to Flight opens the existing cockpit;
    Charts stays in its existing menu. No map-only or separate chart-viewing mode
    is introduced.
16. **FC-016 — Preserve existing scope.** Preserve cockpit map interaction,
    chart access, Position Check disclosure, local-only recording, and historical
    evidence. Primary design target is iPad Pro 11-inch portrait; adaptations are
    iPad landscape and iPhone 16 Pro portrait. Default system text size only;
    iPhone landscape and new screen-reader gates are excluded by owner policy.
    Legibility, contrast, touch targets, and Reduce Motion remain applicable.
17. **FC-017 — Continue after a mistaken ending.** A pilot returning to the
    cockpit after a mistaken ending can choose Continue This Flight. Preserve the
    original ending in history and add a correction; continue recording within
    the same Flight rather than silently replacing evidence or creating another
    Flight. Data not collected during the interruption remains a visible gap.
18. **FC-018 — Interrupted reminder.** An unanswered reminder survives app
    interruption within the existing captured recovery window. Expiry retains
    the existing Incomplete outcome; silence never completes navigation.
19. **FC-019 — Landing vocabulary.** Landing denotes detected touchdown/rollout,
    not inferred intent during an airborne approach. Airborne descent is Descending.
20. **FC-020 — Summary fields.** Show departure/destination, takeoff/landing
    times, airborne duration, recorded distance, and completion method. Missing
    values are unavailable rather than zero or invented. Actual landing location
    must not be silently presented as the planned route destination.
21. **FC-021 — Research before policy selection.** Investigate established
    multi-signal flight detectors and terrain-elevation options before selecting
    the policy. Evaluate speed, vertical trend, altitude variability, optional
    barometric evidence, and local-ground proximity with their uncertainty and
    availability. Research does not itself validate thresholds or approve a policy.
22. **FC-022 — Optional terrain evidence.** Terrain elevation is an optional
    confidence source, not a prerequisite for detecting landing or ending a Flight.
    Missing terrain alone does not disable automatic detection when other evidence
    is sufficient. Otherwise keep the cockpit available and offer pilot-confirmed
    ending. Available terrain may support or contradict a candidate but never proves
    landing alone. Terrain-assisted operation must work from locally available data
    without depending on an in-flight network request. No dataset, download flow,
    storage budget, or delivery slice is selected by this decision.
23. **FC-023 — Bounded continuation.** Continue This Flight is available only while
    the same Flight remains loaded and within its captured recovery-duration window
    measured from closure. Merely viewing the summary or charts does not refresh
    that window. Loading another Flight or expiry ends this opportunity; existing
    historical Flights remain unchanged. Continuing adds a correction to the
    mistaken physical ending and resumes recording, without undoing pilot-reported
    route history or silently reporting navigation targets reached.
24. **FC-024 — Confirm both outstanding conditions.** When neither navigation nor
    physical ending is confirmed, End Flight asks the pilot to confirm both:
    “I have landed and stopped, and navigation is finished.” Confirmation records a
    manual physical ending and explicit navigation completion, leaving unreported
    waypoints unreported. When navigation is already complete, the confirmation
    concerns landing and stopping only. Cancellation preserves the current state.
25. **FC-025 — Returning to Flight does not resume recording.** Return to Flight
    leaves the Flight completed. The cockpit offers View Flight Summary and, while
    eligible under FC-023, Continue This Flight. No route progression or navigation
    revisions become available merely by returning to the cockpit. After a mistaken
    ending, continuing restores the operational cockpit appropriate to the retained
    navigation state; navigation already confirmed complete remains complete.
26. **FC-026 — Phase and availability are separate.**
    Recording details show recording/GPS availability alongside the advisory phase.
    Insufficient or stale evidence shows phase Unknown, not the last phase as if it
    were current. Missing optional barometer or terrain does not alone make the
    phase unknown when other evidence is sufficient. Recording failure or a GPS gap
    remains visible even if a separate phase observation is available. Phase text
    uses blue ground/takeoff colors, green climb/cruise/descent variations, amber
    landing/rollout, and neutral gray Unknown. Text labels remain explicit; phase
    color conveys neither GPS health nor completion certainty.
27. **FC-027 — Honest summary times and destinations.**
    Label route endpoints as planned departure/destination. Do not infer an actual
    arrival airport solely from the plan or nearest airport. Show detected takeoff
    and landing times as estimates, separate from the later detection-confirmation
    and pilot-completion times retained in history. Manual End Flight supplies a
    confirmation time, not an invented touchdown time. Airborne duration is unavailable
    when either physical endpoint lacks adequate evidence. Recorded distance covers
    only retained valid track segments and is labelled partial when coverage is partial.
28. **FC-028 — Presentation respects current activity.**
    Preserve existing pilot-controlled presentations; detailed chart/editor
    completion flows are outside this feature design. No new standalone map or
    Charts state is introduced. Failure to save a completion keeps cockpit
    access available and reports that completion was not saved with a retry option;
    do not show a successfully completed result before it is durable. Debrief load
    failure offers retry and return without altering the Flight.

## Approval and deferred technical choices

John approved the complete product draft, including FC-026–FC-028, on 2026-12-01.
John separately approved Direction 01, then explicitly approved Direction 02
revision 02 full design on 2026-12-01. Human design approval is recorded; the
shared immutable specification permalink remains pending authorized publication.
This administrative linkage is not implementation or technical approval.

Detector thresholds, uncertainty gates, correction persistence, held-out evidence
and acceptance targets, terrain dataset/packaging and delivery slice, and exact
phase-estimation policy require technical agreement before tickets are finalized.
No terrain dataset or new download workflow is promised by product approval.
Feasibility that changes the behavior above must reopen product approval rather
than silently weakening the contract.

## Figma

- Stable proposal: [NavigationFlight — Flight Completion and Detected Phases](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq).
- Design status: `approved` for Direction 02 revision 02. Approver: John,
  2026-12-01, explicit “I approve the design”. Direction 01 is retained as history.
- Shared spec permalink: pending authorized commit/publication; do not treat the
  existing working-branch link as an immutable approved-spec permalink.
- Approved iteration: Direction 02 revision 02 — complete flow, phase colors,
  cockpit placement context and Return to Flight; standalone chart state excluded.
- [Direction 02 index](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=22-700)
  and [complete coverage/evidence map](FLIGHT-COMPLETION-DESIGN-COVERAGE.md).
- Approved direction: Direction 01 — Flight Completed, iPad portrait.
- Main-screen node: [Flight Completed · iPad Pro 11 portrait · 834 × 1210](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=3-465).
- Review cover: [Direction 01 notes](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=4-515).
- File creation used project `676737789`, the configured Navigation Flight project,
  and succeeded. The tool returned the file URL but no separate folder-readback metadata.
- John authorized creation of a new proposal on 2026-12-01 after product approval.
- Existing source references: recording and Debrief files linked by their specs.
- Inspected source design: [canonical Debrief iPad portrait](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=73-321).
- Main-screen assets: Apple iOS/iPadOS 26 Content Area buttons and iPad status bar,
  semantic colors and SF Pro text styles; local reusable summary metric component.
  The only raster within the screen is the [existing chart content asset](../assets/figma/flying-a-leg-map-reference.png).
  Text, controls, legend, endpoint labels, and illustrative paths remain editable.
- [Retained Direction 01 preview](../assets/figma/flight-completion-direction-01.png),
  visually inspected 2026-12-01; SHA-256
  `c027e559ebd65fdafdaf7201e9f5c3a8dafb86d8b6e610d499aceb353087ffd5`.
- The example uses a synthetic Herzliya-to-Hadera-CTR route and illustrative times
  and distance; it is not a private recording or a detector validation fixture.
- The Figma cover links to the working branch's portable GitHub spec URL and labels
  it unpublished. These local documents have not been committed or pushed; that
  link and an immutable approval permalink must be verified after authorized publication.
- Direction 01 human approver: John, 2026-12-01, explicit “approved” response to
  the inspected screen. Full coverage was subsequently approved as Direction 02
  revision 02; immutable publication linkage remains pending.

### Main-screen direction scope

Direction 01 tests the normal Complete result following a forgotten navigation
completion confirmed after reliable landing and sustained stop. It tests hierarchy,
historical map prominence, summary density, completion-method disclosure, Debrief
entry, immediate chart access, and the visible mistaken-ending escape route.
It is a static design proposal, not a runnable or simulator-verified interaction.

| Visible region | Product contract | Direction 01 node |
| --- | --- | --- |
| Completion identity and planned endpoints | FC-003/013/020/027 | `4:474` |
| Historical overview, planned/recorded distinction and legend | FC-014/020/027 | `4:481` |
| Estimated physical times, airborne duration and recorded distance | FC-020/027 | `4:490` |
| Detection and late navigation-confirmation disclosure | FC-003/013 | `4:506` |
| Open Debrief | FC-014/028 | `4:509` |
| Return to Flight | FC-015/025 | `4:471` |
| Continue This Flight | FC-017/023/025 | `4:511` |

Full-coverage work extending the approved direction: the nonblocking reminder and its
suppression, Recording phase/availability disclosure, GPS uncertainty, manual
ending confirmations, partial/missing evidence, return-to-cockpit and continuation
states, save/Debrief failures, interruptions, expired continuation, iPad landscape,
and iPhone portrait. These remain required full-design coverage, not exclusions.

## Owner-requested design revision — 2026-12-01

Direction 02 revised after owner review: cockpit backgrounds are placement-only,
not header/console design authority; phase labels gain semantic colors; Return to
Flight uses the existing cockpit and menu-based Charts. Standalone chart exploration
`17:739` and its state-board panel are withdrawn and archived, not implementation
targets. Direction 01 remains historical approved direction; its earlier return
label is superseded. John subsequently approved this revised full design on 2026-12-01.

## Post-design technical input — 2026-12-01

John supplied six real diagnostic bundles and proposed requiring more than two
minutes of qualified post-landing stop, with possible longer durations for arrival
waiting. Pre-takeoff holding must never qualify as a completed flight: eligibility
requires established airborne/takeoff and landing evidence, preserving the approved
partial-start contract. Resumed taxi invalidates the stop window. A post-landing
hold can also exceed two minutes; duration alone does not establish parking.
Configurability is a pending technical/product clarification, not approval of a
new Settings screen or a change to the approved Figma baseline. See the
[bundle inspection](../technical/FLIGHT-COMPLETION-OWNER-BUNDLE-INSPECTION.md) and
technical draft for evidence limits and remaining decisions.

## Owner clarification — physical ending precision, 2026-12-01

Reliable landing identification is the priority. John accepts occasional completion
at a sustained post-landing stop before reaching the stand, such as a prolonged
give-way hold. Final stand/parking or engine-shutdown identification is not required.
This clarifies physical ending for this feature; it does not permit closure before
landing, during pre-takeoff holding, or from stale/conflicting evidence. The proposed
more-than-two-minute qualified post-landing stop and existing correction/Return to
Flight options remain. No new design surface is required by this clarification.

## Walking-versus-taxi clarification — 2026-12-01

John accepted proceeding with the stated limitation: device movement cannot always
be distinguished as walking versus slow taxi. Before physical-ending confirmation,
movement may interrupt stationary evidence and delay automatic completion without
being labelled aircraft taxi; explicit manual completion remains available. After
durable closure, later movement never automatically reopens the Flight. The
technical proposal now includes a concrete experimental policy and validation gates
for owner approval; none are represented as validated production thresholds.

## Ticket planning — 2026-12-01

Technical direction approved by John; [ticket breakdown](flight-completion-tickets/README.md)
contains seven enriched slices and the complete FC requirement/design/verification
map. Breakdown approval and GitHub publication are pending. No implementation,
commit, push or tracker mutation has been performed.

## Ticket publication checkpoint — 2026-12-01

John approved the seven-ticket breakdown and publication. Issues
[#267–#273](https://github.com/johnbenz13/NavigationFlight/issues/267) are linked
individually in the [published ticket index](flight-completion-tickets/README.md),
with verified native blockers and readable issue-hosted contract snapshots.
Immutable Git specification/technical permalinks and Figma pairing remain pending
authorized source publication. No implementation, commit or push is authorized.

## Published approved baseline — 2026-12-01

- [Product immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md)
- [Technical immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md)
- [Design immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-DESIGN-COVERAGE.md)
- [Research immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-PHASE-DETECTION-RESEARCH.md)

Planning artifacts are committed and pushed; issue-hosted snapshots are historical.
The approved Figma index links to this specification revision. This resolves the
earlier pending-source-link gate. #267 has no native prerequisite issues and is
ready for implementation; dependent tickets and release gates remain unchanged.
No implementation work has started.
