# In-flight route amendment · Technical design

Current validation scope: apply the [required preflight](../agents/validation-scope.md#required-preflight)
and dated AGENTS.md owner decisions before using the requirements below.
Historical Larger Text and new screen-reader audit requirements are superseded/
deferred unless explicitly authorized under that policy. Preserve approvals and
evidence, existing scaling/labels, and all in-scope parts of mixed criteria:
default-size behavior, legibility, contrast, touch targets and relevant Reduce Motion.

Approved baseline · John · 2026-11-22. Shared operational Cockpit direction approved · John · 2026-11-23.

- Product and detailed visual design approved by John on 2026-11-22. [Product spec](../features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md) · [Figma coverage](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=17-254)
- Inspected NavigationFlight revision `258a42cd060195a24086908fecee9bb44312ff30`. Navigation Editor comparison revision `7abb0d1c5551af401ef5d403252bc864e3679040`.
- Scope is a local Flight amendment, including confirmed-route recovery and export/debrief context. No implementation, build, simulator, or test run was performed.

## RA-T07 boundary Undo · implementation candidate · 2026-11-29

The [approved technical agreement](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md)
governs [#210](https://github.com/johnbenz13/NavigationFlight/issues/210).
`RouteBoundaryJournalProjection` validates transaction groups, linked Undo eligibility,
suppression, historical context identities and the greatest amendment sequence for
both commit validation and recovery. A boundary `reachUndone` targets the pilot
activation/rejoin root and suppresses its complete companion group during replay;
original journal facts remain intact. Ordinary append rejects boundary targets.
The engine captures authoritative pre-report Flight/context and retains admitted
operation IDs through uncertain outcomes. Reconciliation precedes the deadline check;
a confirmed-absent retry cannot create an expired Undo. Coordinator publication is
fenced to the current engine/Flight; Cockpit restores its transient camera/focus and
checklist only after committed publication. The original report clock bounds the
visible offer, including delayed acknowledgement. Staged disarm recovery also checks
the monotonic sequence fence when Undo restores an earlier Armed identity.

Schema 5 is required only for boundary Undo. Disk storage promotes the manifest
before journal installation, retains readers 1–4, and never downgrades subsequent
route writes. In-memory storage enforces the same Undo schema gate. Existing schema-4
activation/rejoin groups remain unchanged. A cold launch does not recreate engine
Undo authority, transient camera/focus or the offer. See [verification ledger](../evidence/issue-210/README.md).

## RA-T08 successor and map roles · implementation candidate · 2026-11-29

This slice follows the [approved flying-amendment technical agreement](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md)
and [#211](https://github.com/johnbenz13/NavigationFlight/issues/211).
`Flight` retains progression, timing and accepted-value ownership.
`OperationalLegSuccessor.project` is a pure Domain/Flight projection of a stable
source/replacement occurrence reference and operational index. It selects the
first accepted replacement when the pending departure leg is current, otherwise
the next original prefix, replacement or retained source occurrence. Completion
and final destination have no successor. No persisted composed route, preview
setting, actor, event or schema is added.

`CockpitPresentationAdapter` and `AviationMapPresentationFactory` consume that
reference. The existing `NextLegPreparationCard` receives accepted values and
operational endpoints; map focus receives the same ID/index/endpoints. A pending
first replacement carries accepted heading/duration even before its ID joins the
activated `Flight.legIDs`. Optional altitude follows the existing cue projection;
no projection reports departure or changes a timer.

`AviationMapLeg.routeRole` distinguishes original from replacement independently
of active index and preview. `AviationMapRouteStyle` holds solid teal replacement,
grey dashed bypass and contextual retained styling. The pending overlay draws
accepted segments solid; after activation the MapLibre replacement layer draws
inactive replacement legs and the active layer draws the current leg in teal.
Layer predicates exclude active legs from contextual strokes, and replacement
previews never enter the generic orange dashed accent source. Shape/style reloads
reapply roles and predicates. Installation checks the current style’s route
source rather than a coordinator-wide readiness flag, so a hot style reload
rebuilds layers without discarding user camera ownership. Existing minute/drift source visibility remains
separate; Manual creates neither aid and Assisted uses captured accepted duration.
Boundary names resolve by stop identity, avoiding duplicate labels at the active
departure; overlay labels respect the measured header and disclosure clearance.

Existing scheduled transaction, retained-suffix, checklist and replay machinery
is reused. Disk tests cover committed pending, Manual Ready, active/identified
replacement, retained and final states with captured modes, values and provenance.
Position Check consumes the same operational endpoints; synthetic GPS ingestion
cannot Identify, Reach, activate or rejoin. John assigned boundary Undo-dependent
FT-09 checks to #210; that separate slice owns schema 5.

See the [single acceptance matrix and verification ledger](../evidence/issue-211/README.md)
for exact tests, design nodes, screenshots and unresolved acceptance. Candidate
delivery is separate from human visual approval and merge.

Owner clarification for RA-T08 (2026-11-29): cold Continue retains the established
current-leg camera framing. Live-session user camera ownership is preserved;
durable restoration of the pre-restart camera is separate scope. This approval
does not constitute visual acceptance.

## D04 direct drawing · approved technical scope · 2026-11-24

John explicitly approved D04 on 2026-11-24, including anchor recovery and accessible
actions. Earlier dated approvals and delivery remain historical. Approved
[documentation baseline](https://github.com/johnbenz13/NavigationFlight/blob/5b934ef47c70366d5078995657af2373c675e015/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md) is committed at `5b934ef`; merge is pending.

[Approved product behavior and Figma review](../reconciliations/2026-11-23-route-amendment-preparation/proposed/design-revision-d04.md)
intentionally revise the preparation input contract; this section records future
scope, not implementation or delivery. Earlier approved/delivered sections remain
historical. John approved the D04 design; implementation authorization remains separate.

- Replace the user-controlled plotting toggle with geometry-derived interaction:
  missing departure selects departure; open replacement appends points; eligible
  deliberate return closes drawing. Ordinary taps after rejoin never extend it.
- Proposed-leg and row short taps share the value-editor intent before and after
  rejoin. An eligible original/proposed overlap presents **Edit / Rejoin** and
  revalidates the chosen intent against current progress before applying it. Offer
  Rejoin only while drawing with a departure. After closure, proposed-leg taps
  only edit and original/free-map taps preserve geometry; deleting rejoin is an
  explicit correction that reopens drawing.
- All points include departure/rejoin. Long-press drag moves; long-press release
  without drag offers Delete. Anchor placement resolves eligible original-route
  occurrences and strict forward order, including same-leg fractions. Reject an
  invalid drop atomically with feedback; movement/crossing alone never rejoins.
  Preserve map pan/pinch and require long press before moving a point.
- **Approved recovery:** deletion of departure retains vias,
  rejoin and unaffected values, awaiting eligible replacement departure; deletion
  of rejoin explicitly restores open drawing from the last surviving point.
  Preserve unaffected edge values/cues and complete Undo snapshots. Incomplete
  anchors prevent readiness. These agent-origin recovery details were approved with D04; no new APIs are
  claimed as implemented.
- Keep state ownership/domain boundaries and Flight isolation. Nondestructive
  pencil leave/resume restores geometry and entries; Map tools exposes accessible
  typed equivalents without requiring precision or removed mode controls.
  **Approved accessible presentation:** retain waypoint/map-center inputs and a
  native Departure / Point N / Rejoin action list with Move / Delete; accessible
  Move selects the next eligible-location tap under the same domain constraints.
  No operational-route/event mutation or regular Cockpit redesign is introduced.

Approved scoped issue-text updates were published to #227/#228/#231/#233. Relevant domain/UI tests, build and simulator checks belong to a
later authorized implementation; none ran for this documentation/design revision.

### AP-03 implementation checkpoint · D04 · 2026-11-24

`RouteAmendmentDraft` owns typed overlap resolution and validates original-route
occurrences on selection. Map input carries both hit-tested proposed legs and
original anchors; the feature forwards the same intent without a plotting-mode
gate. After rejoin, proposed hits edit while other short taps preserve geometry.
The console renders Drawing/Rejoined status; rows reuse the existing value editor
and map panel. At compact accessibility sizes, new Edit / Rejoin and proposed-leg
choice use a persistent native confirmation dialog followed, when needed, by a
scrollable native sheet/list so the protected operational header cannot
leave their actions in a sub-44pt chart viewport. This is an adaptive native
presentation under the approved reachability rule, not revised approved geometry.
Presentation dismissal changes visibility; typed Edit/Rejoin/Cancel intents own
the draft transition, preventing native dismissal from cancelling a successor.
Existing AP-01/AP-02 shell, stable geometry identities, atomic plot
history and Flight isolation remain. Disposable DEBUG fixtures exercise completed
first-leg progress and coincident-route input through the existing preparation helper.
No AP-07 gesture/anchor-correction, AP-04 wheel/partial-save or AP-11 arming behavior
is claimed. [Verification ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-03-implementation.md)
contains scoped acceptance and remaining human approval.

## Preparation revision planning · 2026-11-24

The [approved future preparation revision](../features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md#approved-future-preparation-revision--2026-11-24)
supersedes conflicting preparation behavior only. Its [approved published task contracts](../reconciliations/2026-11-23-route-amendment-preparation/proposed/tasks/README.md)
and [approved shared preparation interfaces](../reconciliations/2026-11-23-route-amendment-preparation/proposed/tasks/contract.md)
were approved by John on 2026-11-24 and published under #224. They apply to
preparation only; the remaining operational decisions below are retained. Reuse existing operational transactions and preserve
flying/rejoin/recovery evidence contracts. Each implementing task updates only
its delivered technical section after the approved planning baseline lands.

## AP-12 accepted inspection and disarm handoff · 2026-11-28

`RouteAmendmentDraft.isAcceptedInspection` projects accepted immutable legs through
the shared row/chart-panel presentation. Its command guard accepts only visibility,
leg selection and dismissal; geometry/entry commands have no effect. Feature state
owns visibility and uses the original source route for activated inspection.
`CockpitView` reuses its resting layout and leaves normal operational regions
unchanged. Accepted inspection does not request the old draft rejoin autofocus.
The map coordinator refreshes its camera-ownership binding on each representable
update, preserving a user-controlled camera when inspection opens or closes.

`AmendmentDisarmRequest` is local draft-store metadata, containing the source
amendment, stable cancellation operation ID, explicit edit/discard disposition and
original command time. `AmendmentDraftPersistence.stageDisarm` drains older writes
and stages that request plus accepted geometry/entries before the existing recording
management command runs. `CockpitFeatureView` keeps a guarded operation through
staging, cancellation and final save/deletion; no editable state is exposed between
these boundaries. Failed/uncertain cancellation retries the same event ID. After
cancellation, failed finalization retries only the remaining draft-store boundary.

The optional request field preserves compatibility with schema-1 local records;
there is no operational journal, evidence/export or navigation-engine format change.
Recovery projects cancellation event IDs/sequences from existing journal entries.
An Armed staged request remains noneditable and offers Retry. A cancelled staged
request is eligible only when its exact operation is the latest amendment event;
Retry completes the edit-save or discard deletion. Later amendments/activation win.
An ordinary finalized edit record uses a sequence fence newer than cancellation.
A discard request remains a tombstone until deletion succeeds, including restart.

Owner clarification for #236: after reported departure (including Manual Ready),
inspection only. The existing pending cancellation command is never extended to
reverse activation. Legacy engine replacement/replay behavior remains intact;
the pending UI's old replacement-draft entry is superseded by explicit disarm.
See the [AP-12 matrix/ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-12-implementation.md).

## AP-11 preparation admission and durable Arm · 2026-11-28

`RouteAmendmentReadiness` projects the shared geometric/entry eligibility and
missing reason independently of editor steps and mode. Lifecycle badges and
the preparation footer consume that projection; `CockpitFeatureView` also checks
Flight's existing scheduled-departure admission. `PendingRouteAmendment` adapts
complete valid partial entries without requiring the obsolete Review step,
rejects an unresolved departure correction, and retains final Flight validation.

The native Arm action invokes the existing `confirmAmendment(startNow: false)`
path. Its `RouteAmendmentSave` retains amendment/operation ID, timing, event IDs
and checklist context across Retry. Confirmed-absent scheduled failures may
recapture command timing; uncertain writes retain original timing and remain
noneditable until reconciliation. The recording actor still owns expected
sequence, route validation and idempotent durable publication. No new engine,
journal event, DTO or schema is introduced.

`installPendingAmendment` publishes the durable transition and clears preparation
before draft retirement. AP-09's serialized writer, operational recovery
precedence and greatest-amendment-sequence fence remain the cleanup/restart
mechanism. AP-01's placeholder is superseded in this slice; AP-12 management and
all flying/rejoin semantics retain their existing boundaries. Evidence is in the
[AP-11 matrix/ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-11-implementation.md).

## AP-10 unarmed departure invalidation · 2026-11-28

`CockpitFeatureState` rechecks its matching unarmed draft when Flight changes,
using `Flight.routeForAmendment` and `RouteAmendmentRoute.contains`. The latter
compares leg occurrence and reported along-leg progress, including canonical
shared boundaries. No clock, GPS or map estimate participates. Pending/activated
amendments retain their existing authority.

`RouteAmendmentDraft.DepartureInvalidation` carries a stable identity, affected
anchor and acknowledgment. The optional field is part of the existing local
snapshot; older snapshots decode without it and acquire an identity when stale.
Owner-approved acknowledgment durability suppresses the same alert after recovery.
The console and pencil retain unavailable status independently of acknowledgment.
`CockpitFeatureView` presents the pending contextual alert only in Cockpit.
An expanded available checklist defers presentation. `CockpitView` reports regular
checklist collapse or compact sheet `onDismiss`, allowing the alert only after the
checklist dismissal transition, as chosen by the owner. Checklist behavior is retained.

Departure replacement keeps the old geometry until an eligible candidate is
accepted through the existing plot transaction. Selection is transient; cancelling
or leaving retains the previous anchor and values. The existing directed-edge /
geometry-signature mapping clears only changed required values, preserving cues,
unaffected entries and Undo. Replacing with an eligible anchor ends that
invalidation; later invalidation creates a new identity. No operational schema,
journal event, route commit or new timing heuristic is introduced. Arm remains
the AP-11 placeholder; its existing readiness projection rejects unavailable
anchors. [AP-10 evidence](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-10-implementation.md).

## AP-09 local preparation storage · 2026-11-26

`RouteAmendmentDraft.Persistence` captures geometry, stable plotted/anchor IDs,
partial entries and accepted legacy values, mode/provenance, editor/inspection
context and full Undo history. It excludes workspace visibility, plotting,
transient gesture/delete offers and map choices. Recovery validates Flight and
route-anchor identities before projection, preserves stale-departure work and
normalizes interaction from geometry. `CockpitFeatureState.restoreAmendmentDraft`
installs it hidden and cannot replace pending/activated operational amendments.

`AmendmentDraftStore` accepts a schema-versioned Flight-keyed envelope with revision,
recording sequence and snapshot payload. `DiskAmendmentDraftStore` owns atomic local
JSON replacement in a sibling `FlightPlans-amendment-drafts` directory, outside
recording packages. It rejects older revisions and preserves unsupported,
mismatched or corrupt envelopes. `InMemoryAmendmentDraftStore` supplies injected
failure/retry tests. Codable additions to immutable navigation/value types support
this local snapshot only; operational DTOs and schemas are unchanged.

`AmendmentDraftPersistence` owns a single serialized, coalescing writer independent
of view-task cancellation. Status publication checks revision identity; failures
retain the latest memory snapshot. Delete waits for in-flight writes, prevents
competing edits and reports success only after removal. An unreadable recovered
snapshot quarantines that Flight's draft writes for the process lifetime. It does
not block ordinary navigation or remove the saved bytes.

`RootView` owns/injects the store/coordinator, observes durable draft state and
attempts a final save on scene departure. Flight recovery completes through its
existing coordinator before a matching unarmed draft is attached. The recovered
Flight exposes the greatest existing amendment-event sequence as a read-only
fence: a draft saved before a later operational amendment is obsolete, including
when cleanup failed and pending cancellation subsequently committed. No new
operational event is generated by draft persistence. Arm cleanup runs only after
the existing durable transaction succeeds. AP-11/AP-12's future operational
redesign remains outside this checkpoint.

`RouteAmendmentConsole` places native F10 retry content within its existing scroll
extent; `CockpitView` reuses the independent F07 unsaved badge and native discard
confirmation. DEBUG C extends the shared disposable bootstrap with a selected
heading-only leg, nil duration and cues. Failure switches affect only injected
draft operations. See the [AP-09 matrix/ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-09-implementation.md)
for evidence, remaining checks and separate owner acceptance.

## AP-04 partial values and heading editor · 2026-11-25

`RouteAmendmentDraft` stores `RouteAmendmentLegEntry` by the existing leg geometry
signature, independently of the complete-value adapter. Typed field/adjustment
intents retain raw partial strings immediately; closing the modal and pencil
preserve them. `ReviewLeg.entry` projects independently missing heading/time;
`ReviewLeg.values` adapts only valid complete entries for unchanged pending-route
validation. Recovered complete pending values retain original cue precision and
note spacing until those fields change. Geometry identity/invalidation stays
within the existing domain seam; complete geometry/value Undo remains AP-07.

`RouteAmendmentHeadingSection` binds an optional integer selection to typed field
intents, with nil represented as an explicit Not set wheel item. Presentation
alone cannot accept a heading. The chart panel supplies separate heading/time
sections, native Clear, Check/Back to values and Done. The native wheel supplies
adjustability; system geometry/text adapt to Dynamic Type. Check results remain
editor-only references, with no write into leg entries or operational Flight.
The existing AP-01 layout/camera helpers validate preservation. DEBUG
`A-progress-heading` extends fixture A with heading-only and duration-only legs.
See the [AP-04 ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-04-implementation.md).

## AP-06 optional cue wheels · 2026-11-25

`RouteAmendmentLegEntry` owns typed cue choices and bounds. Radio channels use
integer kHz identities with an exact check at the existing `FrequencyMHz`
boundary; custom values never round into a channel on presentation. Classification
and custom labels consult an unchanged accepted Double rather than the legacy
adapter's potentially rounded display string. DEBUG custom-cue fixtures reuse
the existing accepted-archive restoration helper. Typed
`selectLegCue` intents reuse the draft's existing leg-entry retention seam,
without indexing cues by display row. Deliberately selecting one radio wheel
preserves the other component of a valid channel; an unset/custom radio begins
at 118 MHz or zero fractional kHz for the unselected component. Clear removes
the entire optional radio value. No view computes eligibility or operational
navigation effects.

`RouteAmendmentCueSection` supplies native optional wheel controls, explicit
spoken units, separate custom-value text and 44 pt clear actions, stacking at
accessibility text sizes. The existing chart panel retains native note entry,
keyboard Done and its pinned editor footer. Accepted complete values retain
their original cue precision/spacing through the existing lossless adapter.
Explicit cue-choice tracking distinguishes a deliberate replacement from an
untouched accepted value even when legacy display strings are identical.
While a field is focused, a small `UIViewRepresentable` observes native
keyboard-frame notifications and converts the posting screen’s coordinates into
the chart panel’s local bounds. The parent keeps its existing
workspace/map sizing; the panel neither guesses keyboard height nor subtracts
a safe-area inset twice. Its deferred, deduplicated callback stays on the main
actor. Focused scrolling keeps the keyboard open so note and Done remain reachable
at normal and maximum Larger Text.
The operational cue projector, recording schema, map geometry and Flight engine
are unchanged. This supersedes preparation altitude/frequency text inputs from
the earlier checkpoints; source observations and historical approvals remain.
See the [AP-06 ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-06-implementation.md).

## AP-05 leg duration wheels · 2026-11-25

`RouteAmendmentTimeSection` renders native optional-integer wheel selections,
labelled with duration units and independent Clear actions. It sends typed
`selectLegTime` intents to the draft; `RouteAmendmentLegEntry.selectTime` owns
first-edit/clear semantics and the 60-minute seconds limit. Existing partial
strings remain lossless draft state, while `durationSeconds` supplies validated
integer seconds to rows, complete-value adaptation and readiness. New entries
must be 1…3600 seconds. Unchanged complete accepted duration values retain their
compatibility boundary; a deliberate duration edit ends that exception without
altering heading or original cue precision. Custom existing wheel values have
explicit tags and remain visible without opening-time normalization.

The section reuses AP-04's scrollable map editor and pinned footer. Dynamic Type
can stack the time columns within their section; native pickers supply adjustable
accessibility with explicit minute/second labels. No operational clock, estimator,
recording schema or draft store changes. The old time controls described in the
AP-04 checkpoint are superseded within preparation only. See the
[AP-05 ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-05-implementation.md).

## D05.2 implementation boundary · 2026-11-25

The product D05.2 checkpoint supersedes the preparation-only heading wheel and
60:00 entry limit. `RouteAmendmentLegEntry` owns cyclic duration deltas, carry,
borrowing, partial/legacy preservation and the1…3599-second validation boundary.
Draft intents retain entry by logical directed leg, with no operational events.
The heading presentation owns only transient unwrapped angle, touch/coast and
cancellation state. It sends magnetic integer values through existing edit intents.
Its touch shape is the upper44pt arc band; the upright value and surrounding
space permit parent scrolling. Accessibility exposes one adjustable magnetic value.
Time uses native cyclic picker presentation and sends physical row deltas through
one typed intent, shared by touch and accessibility. Recentring is presentation
only and sends no edit. Closing/replacing a control cancels its transient motion.

Figma67:146 supplies390pt editor/16pt insets/18pt radius,176pt compass,
44pt heading/Clear row, paired152pt time groups/14pt gap/110×108pt native wheels.
The normal-text target is643pt high; accessibility layouts grow/scroll. The
accessibility compass reserves360pt, places the scaled readout above its arc
and limits arc labels to cardinals. This is an owner-authorized adaptation of
the approved main direction, not a separately approved Figma frame. Retain
Inspect original even though omitted from the illustrative D05.2 context. F05
cues, Check comparison and the existing native keyboard bridge remain unchanged.
The owner’s latest implementation authorization supersedes the handoff’s additional
paired-design approval gate; actual gesture feel and adapted states still require
runtime evidence and owner visual acceptance. The AP-06 ledger records the revision.

## AP-01 workspace ownership · 2026-11-24

`CockpitFeatureState` owns `isAmendmentWorkspaceVisible` and
`isAmendmentPlotting`, separately from its Flight-keyed `routeAmendmentDraft`.
The toggle commands only change presentation/draft state. The existing draft pause
flag is a compatibility adapter for the retained route/value commands. Empty exit
clears the draft; edited exit keeps selection and the current unfinished editor.
Opening/resuming always resets plotting. Failed-save presentation can be reopened
without resubmitting a navigation command.

`AmendmentLifecycleStatus` projects None/Incomplete/Ready/Armed/Awaiting Start leg/
Flying from existing facts. A first replacement leg timing record is required for
Flying; merely activating the route into a Manual Ready leg does not turn it green.
Workspace highlight and failed-save indication remain independent of lifecycle.

`CockpitView` reuses `CockpitRestingLayoutPolicy` and the same compact direct-Reach
adjustment in both modes; amendment-specific console extents are removed. The map
keeps its identity and camera bindings. Automatic replacement-review focus respects
manual camera ownership even when visibility or editor presentation restores the
focus projection from nil; those transitions are not explicit camera commands.
Keyboard avoidance is scoped to the editor
instead of resizing the underlying viewport. `RouteAmendmentConsole` fixes the light
timing strip, title/plot control and actions around an internally scrolling region.
The map overlay gates placement using the independent plotting flag. Existing
route/value operations remain behind that shell until their dedicated AP tasks.

Arm is disabled by explicit owner direction until AP-11; no callback or recording
operation is wired to it. Existing engine/storage transactions are unchanged. The
DEBUG workspace fixture seeds a hidden three-leg draft and injects a display date
(07:22) without changing operational timestamps. The fixture uses disposable Flight
data; it is not a second navigation clock.

## AP-02 partial projection and input routing · 2026-11-24

`RouteAmendmentDraft.reviewLegs` zips the departure, plotted points and optional
rejoin; projection no longer requires a completed route. Directed leg identity
uses anchor occurrence or plotted UUID only. `LegGeometry` separately keys saved
complete values by identity and endpoint coordinates, preserving the existing
geometry-invalidates-values behavior and geometry Undo without identity churn.
Full value/selection/cue Undo remains AP-07.

`CockpitFeatureState` owns plotting intent: on placement it strips leg-hit choices;
off placement accepts only explicit leg hits. Row/editor commands are unavailable
while plotting. `stopPlotting` cancels transient anchor/placement choices into
an editable partial workspace without asserting a rejoin or Flight transition.
The legacy review step remains a compatibility state; `PendingRouteAmendment`
still independently validates rejoin, ordering, geometry and complete values.

`RouteAmendmentConsole` always renders `RouteAmendmentReview`, within the AP-01
fixed shell. New formed legs scroll into view without animation; selected editors
reuse the same IDs. During plotting rows remain readable but disabled. Map tools
provides the retained waypoint/map-center picker only while plotting; regular
Cockpit tools are unchanged. Native editor and complete-value saving remain until
AP-04/05. DEBUG `A-partial` extends fixture A with departure+Point 1, no rejoin or
values, and the existing display-only 07:22 clock. It produces no operational
route mutation. See the [AP-02 ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-02-implementation.md).

## Code at the planning baseline

| Area | Inspected interface and constraint |
| --- | --- |
| Flight and import | [FlightPlan](../../NavigationFlight/Domain/Flight/FlightPlan.swift) stores the ordered, resolved imported route. [Flight](../../NavigationFlight/Domain/Flight/Flight.swift) retains immutable source leg IDs and times the active index. Ordinary waypoint reach marks arrival, closes outstanding targets, and applies progression. That transition cannot represent leaving partway without asserting an arrival. |
| Cockpit and map | [CockpitFeatureView](../../NavigationFlight/Features/Cockpit/CockpitFeatureView.swift) gets the ordered identification-point keys from the map before committing reach. [CockpitFeatureState](../../NavigationFlight/Features/Cockpit/CockpitFeatureState.swift) and [CockpitPresentationAdapter](../../NavigationFlight/Features/Cockpit/CockpitPresentationAdapter.swift) assume the Flight index maps to the imported plan. [AviationMapPresentation](../../NavigationFlight/Map/AviationMapPresentation.swift) and [CockpitOperationalCueProjector](../../NavigationFlight/Features/Cockpit/CockpitOperationalCueProjector.swift) independently resolve original geometry, targets, and cues. |
| Settings and navigation mode | [AppPreferences](../../NavigationFlight/Domain/Settings/AppPreferences.swift) carries the local setting defaults. The domain supports no-wind and planned-wind execution, but current Cockpit accept, ready selection and restore paths use no-wind. [Flying a Leg](../features/FLYING-A-LEG_SPEC.md) describes a preflight mode choice. Its approved behavior is broader than this checkout's executable path. |
| Recording and recovery | The [main-actor coordinator](../../NavigationFlight/Features/Recording/FlightRecordingCoordinator.swift) and [recording actor](../../NavigationFlight/Domain/Recording/FlightRecordingEngine.swift) guard mutations and publish after storage succeeds. The current multi-event commit writes each record separately. The [disk store](../../NavigationFlight/Data/Recording/DiskFlightRecordingStore.swift) checks next sequence and appends NDJSON. [Recovery](../../NavigationFlight/Features/Recording/FlightRecoveryCoordinator.swift) replays against imported leg IDs, creates a no-wind Flight, and validates contexts against the resulting leg ID list. |
| History | [Flight Debrief](../../NavigationFlight/Features/Flights/FlightDebrief.swift) consumes the captured plan, recorded events, and track segments. Event-to-track correlation has distinct evidence semantics. |

## Decision 1 · One operational route owned by Flight

**Approved.** Keep the imported Flight Plan immutable. Let Flight own a single committed route revision and its pending amendment. Make that route available through a read module that delegates to the original resolved plan for an untouched Flight. Cockpit, the map, cues, and recording share its ordered legs and target facts. Recording replay applies the same domain transitions to the same captured imported plan.

| Alternative | Tradeoff |
| --- | --- |
| Route state in Flight with one read module | Requires migrating index-dependent callers once. Keeps route order, target eligibility, and source provenance local to the same module. |
| Amend the Flight Plan copy in memory | Reuses some index-based adapters at first. Split and new legs would have to satisfy imported-plan invariants, and recovery and history would need a second identity scheme to distinguish that copy from the original plan. |
| Store overlays and project a route independently in each caller | Adds little to Flight initially. The map, progression, and replay each have to interpret the same amendment and can disagree on which destination or cue is next. |

Proposed domain interface. Existing Flight commands can delegate into this seam during migration.

```swift
// Illustrative interface, approved design.
Flight.operationalRoute(in: FlightPlan) -> OperationalRouteView
Flight.reviewAmendment(_ draft: AmendmentDraft, in: FlightPlan) -> AmendmentReview
Flight.applying(_ action: RouteAction, in: FlightPlan, at: FlightActionTime)
    throws -> RouteTransition
```

- The read value resolves the active or ready leg, successor, identified and reportable targets, valid route anchors, pending departure, and the bypassed intervals. It exposes planned data and stable IDs. Presentation adapters own formatting, display roles, and view geometry.
- An operational leg has a stable ID and an immutable source interval, which is either an imported leg or a previously confirmed amendment leg. Original unsplit legs preserve their UUIDs for existing history. Each replacement leg and each resumed remainder with a fresh timer has its own ID. An already-timed leg keeps its identity and start at a partway exit, while its history records the actual departure boundary.
- Anchor order uses route occurrence and along-leg position. Equivalent endpoint/startpoint occurrences on the same boundary are canonicalized. Intersections, reused waypoints, and equal coordinates on different occurrences stay distinct. Map proximity proposes candidates. Route order validates the selection.
- Scope timings, pilot revisions, checklist context, and target identity by operational leg ID. Keep source IDs for provenance and immutable imported references. Historical and undone leg IDs remain resolvable in the journal at the revision where they existed.
- A review returns an ordered replacement and field-specific issues. Confirmation revalidates the current Flight, the anchor order and known progress, geometry, and leg values. A missing, inactive, or stale occurrence fails with a typed error and preserves the rest of the draft. Revision checks account for progression even if geometry itself has stayed the same.

### Progression and timing

1. **Pending departure.** Accepting a scheduled partway departure projects the retained prefix as the operational leg when it is current. Reuse the existing leg ID, original timing origin, and current operational heading. Bind normal Identify and Reach, current target callouts and planned ETA to the new destination occurrence at the departure anchor. Compute its planned elapsed ETA from the original start and selected-mode leg timing. Exclude the original destination and downstream targets from normal Cockpit actions and due cues. Store destination identification by leg and destination occurrence so earlier identification of the original arrival remains historical and never identifies the new boundary. At a waypoint departure, the existing arrival waypoint and actions continue. Reporting it records waypoint arrival and activation together. Reporting a partway destination ends the timed leg at the anchor without recording original destination arrival. Use pilot-reported progress only. Cancel restores the original leg extent and target state without restarting the timer.
2. **Start Now and handoff.** Resolve one departure occurrence as the preceding operational leg’s endpoint and the first replacement leg’s start. Resolve one rejoin occurrence as the last replacement leg’s endpoint and, where a retained leg follows, the start of that leg. Canonicalize the shared boundaries by route occurrence, including a split within an imported leg. Start Now is the pilot's immediate departure assertion and starts the first amendment leg at the selected anchor. Scheduled departures use the captured progression policy. An automatic successor starts at the report timestamp. A manual successor is ready and untimed until Start Leg. Apply the same distinction at rejoin and capture the checklist at the actual start. If rejoin coincides with the final waypoint, preserve the existing final reach and explicit Navigation Complete sequence.
3. **Retained portions.** Compute remaining duration from the saved selected-mode duration and source interval. Rebase retained annotation times from the same origin and round once. Use the source attachment and ordered position to determine membership, including annotations displaced laterally on the chart. Bypassed targets gain no reached or passed-without-report outcome. Restore original planned cue values effective at the rejoin, then expose only its retained upcoming cues. Optional amendment cues use the last displayed value as a reference when omitted. Prior revisions remain available in history and the new timed segment starts with its own planned values.
4. **Later changes.** Replace or cancel a pending amendment explicitly. A subsequent amendment selects from the remaining operational route, including prior amendment legs. Re-slice from each confirmed source interval and preserve earlier events. If a later splice bypasses a previous amendment's unreported rejoin, drop that boundary from operational progression and preserve the prior amendment facts.
5. **Undo.** Reuse the 20-second reach window and its next-action invalidation. Associate it with the last effective operation and a snapshot of route, timing, checklists, and map restoration. Scheduled departure Undo restores the pending amendment. Start Now Undo restores the old Flight and the draft in review. Rejoin Undo restores the prior timing and route. Replay applies the linked Undo event without reissuing a transient Undo offer.

### Shared operational Cockpit

The [approved Cockpit revision](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-2) governs the replacement leg in Ready, Active and Destination Identified. Reach on the final replacement leg resolves through RA-T05. Keep draft review, pending management and replay presentation at their existing boundaries.

- Feed the existing Cockpit shell and its Ready and Active presentation from the operational-route read value. Reuse the route strip and next-leg disclosure, the heading and ETA editors, timer, altitude and frequency projection, Frequency Plan, existing checklist and Position Check, and normal destination controls. Resolve target identities, eligible actions and successor from the operational read value. Imported plan indices alone cannot resolve replacement and retained legs.
- Bind heading and ETA revisions, cue provenance, and the actual checklist start to the operational leg ID. Render Manual Ready untimed. A scheduled Automatic start uses the reach timestamp, and Start Now uses the assertion timestamp. Recovery provides the same shared state and saved values.
- Keep the bypassed interval as a grey dashed map-only role. Exclude it from target hit testing, due cues, Next ETA and progression. Manual replacement legs omit minute marks and drift lines. Assisted legs use their confirmed duration and the existing drift toggle. Timed amendment identification points stay deferred.
- Reuse the regular portrait layout in [Ready](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-3) · [Active](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-6) · [Destination Identified](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-9), adapting through the [regular iPad landscape](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-2) and [regular iPhone portrait](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-176). Keep standard action ordering, Dynamic Type, VoiceOver labels and target sizes. At rejoin, bind the active control to the shared boundary and reuse the regular shell for the retained Ready or Active leg with rebased time, targets and original cue values. The historic rejoin frame supplies geometry and cue examples.

## Draft, map, and estimates

### AP-08 preparation ownership · 2026-11-26

`RouteAmendmentDraft.update` compares stable directed-leg IDs and geometry
signatures across each command. Newly formed/changed Assisted geometries receive
the existing estimator result once. Unchanged geometry, Check, editor reopening
and Undo do not re-estimate. The common `RouteAmendmentLegEntry` stores estimate
source, independent heading/time override flags and geometry-update provenance.
Deleting a via marks the resulting merged edge updated even though it has a new
logical ID; unaffected edges retain their entries.
Existing complete-value adapters and `PendingRouteAmendment.Leg` carry this
optional metadata losslessly; older archives without it still decode.

The existing complete-entry/geometry Undo snapshot restores provenance together
with fields and cues. Preparation aids use `AviationMapSymbology.preparationAids`
and the existing minute/drift geometry functions. `RouteAmendmentMapOverlay`
draws them only for Assisted drafts, using working duration, the plan drift angle
and the existing drift visibility control. Operational projections are unchanged.
New estimates outside the preparation time range leave duration missing; legacy
accepted durations retain their existing compatibility boundary. Durable unarmed
draft storage remains AP-09, and arming/flying behavior is outside AP-08.

See the [AP-08 ledger](../reconciliations/2026-11-23-route-amendment-preparation/evidence/ap-08-implementation.md)
for verification and the owner's approved recalculation-label treatment.

AP-07 / D04 point corrections (2026-11-26): `RouteAmendmentDraft` owns validation,
named correction points and atomic geometry/entry snapshots. Directed review-edge
identity uses departure/rejoin roles or via UUIDs; coordinates remain a separate
geometry signature. Corrections remap surviving entries by identity, clear changed
heading/time fields, retain lossless cue entries and prune removed edges. Removing
an anchor retains formed edges between surviving points. Undo restores the prior
entry dictionary with the sketch, so returning to old coordinates cannot resurrect
superseded values accidentally. Operational Flight and recording events are untouched.

`OfflineAviationMapView` recognizes long press only at editable point targets;
MapLibre retains ordinary pan/pinch. `RouteAmendmentMapOverlay` renders a disposable
validated drag preview. Only release commits a typed correction; cancellation
discards preview. The map coordinator presents a native Delete action sheet with its popover source rectangle
projected from the selected map point; the console presents named Map tools Move/Delete choices.
The overlay enlarges the held marker immediately (15 pt radius), clearing pickup feedback
on release/cancellation without motion. Named corrections use native alerts at all sizes;
native context-menu actions remained open without activating on both maximum-text
and narrower regular-size iPhone layouts. At accessibility text sizes the direct
Delete offer also uses a native alert because the system iPad popover clips Delete.
Both accessible placement and direct drag use the
same draft validator. D04 replaces the F02 persistent point card by explicit owner
choice; D03 shell geometry remains authoritative.

- Store the draft in the existing `CockpitFeatureState` owner, scoped by Flight ID and outside recording. Preserve sketch points, local undo, selected step, working values, and the Manual or Assisted mode captured at entry. Pause hides plotting and restores operational map and console input. Resume reopens the same step and revalidates the anchors against current progression. Leaving Cockpit preserves the draft for the same running Flight. Load, restart, or process loss clears it. Amend Route remains available in an underway Flight between manually progressed legs.
- Add the preference through [PreferenceChange](../../NavigationFlight/Domain/Settings/PreferenceChange.swift), the [Settings controller](../../NavigationFlight/Features/Settings/SettingsController.swift), and [disk preferences](../../NavigationFlight/Data/Settings/DiskSettingsStore.swift). A missing key defaults to Manual. A failed settings save leaves the last saved preference in use. The preference is separate from Flight execution mode.
- Use one tap-intent dispatcher in [OfflineAviationMapView](../../NavigationFlight/Map/OfflineAviationMapView.swift). While editing, route and waypoint hit testing uses screen-space proximity, and free taps use the map conversion to WGS84. Select the intended occurrence for crossings. Gestures for panning, zoom, and rotation remain MapLibre-owned. Coordinate choice, move, and accessible map-center placement all feed the same typed edit intent. Pausing restores normal target taps without simultaneously plotting or reporting a reach. SwiftUI keeps field focus, numeric input, and orientation layout local to presentation.
- Introduce a pure estimate module for new legs. Match the Navigation Editor's stored route conventions for projected track course, geodesic distance, east-positive magnetic variation, and planned-wind solution. Use the imported plan-wide speed and default wind. Reject unusable inputs or impossible solutions, represent each display result as available or unavailable, and keep positive whole-second durations and typed direction provenance. No-wind estimates are magnetic course. Planned-wind estimates are magnetic heading. Use shared conventions and verified fixtures from the owner-controlled editor, with an offline Swift implementation. [Editor geometry](https://github.com/johnbenz13/ppl-navigation-editor/blob/7abb0d1c5551af401ef5d403252bc864e3679040/src/features/navigation/navigation-calculations.ts) · [Editor wind model](https://github.com/johnbenz13/ppl-navigation-editor/blob/7abb0d1c5551af401ef5d403252bc864e3679040/src/features/navigation/wind-calculations.ts)
- Manual Check computes the explicit reference without changing the working entry. Assisted prefill is editable. Confirmation stores the working values and their provenance. Reopening or replaying a confirmed route uses those saved values. Assisted minute marks follow the working or committed duration. Its drift lines respect the existing visibility toggle. Manual amendment legs omit both. A deliberately requested existing Position Check remains separate and resolves the current operational geometry. The amendment path never requests location or uses a Position Check result to activate, place, or estimate a leg.

The existing pencil position projects the pending state with a clock badge. Give the button the accessible name **Manage pending amendment** and a 44-point target. Open a transient presentation aligned to the pencil in regular width, adapting to the existing compact sheet pattern. Follow the Cockpit’s disclosure behavior and dismiss without changing Flight state. Expose the explicit original-destination report only when the active pending departure has shortened the current leg. [iPad pencil popover](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-266) · [iPhone management sheet](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-461)

## Decision 2 · Commit each route action as a single journal transaction

**Approved.** Extend the existing recording store interface with an idempotent route transaction. Keep logical confirmation, departure, automatic progression, rejoin, replacement, cancellation, and Undo events individually identifiable. Commit their effects, normalized route geometry and inputs, and required checklist context together with an operation ID and expected sequence.

The rejoin transaction starts with the pilot's distinct rejoin event identifying the saved amendment, last replacement leg, shared occurrence and optional retained successor. Its companions record ordinary arrival and, where applicable, automatic successor start or final arrival. All facts share the saved checklist context. Replay checks the companion sequence and reconstructs the source interval and timings from the saved confirmation and imported execution snapshot.

| Alternative | Tradeoff |
| --- | --- |
| Atomic replacement of the event journal with a complete transaction | Proposed concrete disk adapter. Existing recordings and track data retain their layout. Copies the small events journal on a route transaction. It gives recovery either the old or complete new sequence. |
| Single framed append record containing all logical events | Avoids the journal copy. Requires a new self-validating append frame, durable sequence proof, and explicit handling of an incomplete tail without losing previously committed evidence. |
| Multiple ordinary appends or a sidecar route snapshot | Reuses more of the existing writer. Separate writes leave a crash window where route data, timing, and checklists describe different Flights. |

- The existing recording actor owns command serialization. At command admission it captures current Flight and route, explicit wall time and monotonic time, durable sequence, and a stable operation/event ID set. It prepares a candidate with the domain transition. After the durable transaction, it publishes the Flight, pending state, and cockpit context together. Map pan and other presentation actions can continue. Route changes and reach reports must resolve through the same ordering. The same-recording writer fence also covers context saves, checkpoint expiry, and closure, including the coordinator path that currently writes directly to the store. A cancelled view task cannot discard a transaction with a possible durable outcome.
- Reuse the store's disk and in-memory adapters. Stage the next complete event journal in the same package directory, synchronize it, atomically replace the prior journal, and confirm the durability outcome before publishing. Capture affected event IDs, timestamps, and route IDs once per command. If a write reports error after a possible commit, resolve the operation ID against durable data. An exact durable match publishes once. A confirmed absent action can retry with the same IDs. An unresolved result blocks incompatible writes to that recording until reconciled and keeps the last published route visible.
- Version new persisted semantics. Recommend recording schema 4 for the first amendment transaction, with schema 1–3 events still readable in continued packages. Read schema support before attempting to decode new event kinds. An older installed reader can classify a newer package as unsupported or unreadable, depending on its existing validation order. Upgrade ordering must tolerate a crash before any new event has committed. Unknown or malformed amendment data must follow the existing unavailable recovery path without silently reconstructing the imported route as active. For structurally readable packages whose amended route cannot be replayed, reuse End Flight as Incomplete and preserve readable evidence. Structurally corrupt packages follow existing evidence-preservation policy without claiming a successful close.
- Persist route facts sufficient to replay the exact confirmed geometry and values without consulting Figma, current settings, or the estimator. Include execution mode where needed for rebased original times and cues. Validate event identities and checklist and target IDs against route history at each sequence, rather than only against final visible legs. Unamended legacy packages retain their current recovery behavior. Track samples and GPX export keep their existing meaning. Debrief and the diagnostic export use the same durable route events to distinguish the original, bypassed, amended, and recorded aircraft tracks.

## Implementation verification contract

Use synthetic fixtures and injected clocks. Retain the existing Swift Testing domain/store tests and XCUITest coverage of platform input. Run the approved implementation entry points in the NavigationFlight Xcode scheme during ticket work. No test command is authorized by this planning step.

| ID | Observable checks and test seam | Requirements |
| --- | --- | --- |
| T01 | Shared draft interface with an in-memory Flight. Place, move, remove, undo a plot, pause and reopen drawing or review, and navigate away and back. Confirm that draft identity and inputs survive without committing, and that process recovery and a different Flight do not inherit the draft. Check map tap routing and accessibility actions against the same commands. | RA-01, RA-02, RA-13, RA-19 |
| T02 | Pure route review with same-leg shortcut, endpoint canonicalization, crossing, repeat waypoint, a reversed pair, coincident consecutive points, and a further amendment on previously amended legs. Verify the exact bypass interval and no change on invalid selection. Exercise revalidation after intervening progression. | RA-02, RA-04, RA-12, RA-13, RA-20 |
| T03 | Parameterized estimate fixtures from the Navigation Editor baseline for no wind, calm wind, directional wind, invalid or absent default wind, and no positive ground speed. Assert direction kind, duration and provenance. Verify initial Manual, capture and save failure, Manual Check isolation, Assisted editable fallback, and both modes' confirmation gating. Assert map minute marks and drift behavior by mode, duration and visibility. | RA-03, RA-06, RA-09, RA-10, RA-14 |
| T04 | Flight domain progression with scheduled, immediate, waypoint and partway departures. Verify the timer origin, end reason, next effective ID, automatic versus ready successor, and exact checklist start. Confirm Identify and Reach target the active shortened destination, including an earlier identification of the original arrival. Compare its planned elapsed ETA, timer continuity, original target restoration on cancel, both progression policies and no synthetic original arrival. Verify shared departure occurrence and the ordinary controls on a replacement leg. | RA-04, RA-05, RA-08, RA-21, RA-24 |
| T05 | Fixture with a retained interval and annotations before, at, and after rejoin. Check planned duration, ordered target time origins, optional altitude/frequency reference, correct planned cues at rejoin, and new revisions scoped to the new leg. Confirm bypassed targets stay inactive without fabricated outcomes. Verify the last normal Reach targets the retained leg’s shared start. | RA-11, RA-15, RA-16, RA-21, RA-24 |
| T06 | Coordinator, engine, and store tests with suspension gates and explicit clocks. Inject failure before replacement, after durable commit before acknowledgement, and in acknowledgement reconciliation. Check prior Cockpit continuity, same-ID retry, duplicate suppression, and that concurrent reach, contextual writes, or checkpoint activity cannot publish conflicting route revisions. | RA-05, RA-12, RA-22 |
| T07 | Disk reopen through Flight recovery. Replay pending, activated, replaced, cancelled, and undone states. Verify original and active route identities, history, selected mode, saved values, and checklist context. Exercise schema-1–3 compatibility, interrupted upgrade, malformed geometry, an unreadable package, and a readable but unreplayable amendment. | RA-12, RA-13, RA-17, RA-18, RA-22 |
| T08 | Exercise Undo just before and at expiry and after a later action. Assert the appropriate pending or draft state, continuous prior timer, historical original and Undo events, and map-focus restoration. Assert no stale token after process restart. | RA-17, RA-18 |
| T09 | Debrief and export projections for the original route, effective amendment route, bypassed spans, and amendment events with or without track evidence. Verify stable event selection, linked Undo, and unchanged GPX evidence behavior. | RA-18 |
| T10 | Existing untouched Flight regressions for automatic and manual progression, cues, checklist capture, existing Position Check, and legacy restore. Map and UI evidence at the approved Figma nodes for iPad portrait and landscape, iPhone portrait and Larger Text, numeric input, sufficient touch areas, VoiceOver order, Reduce Motion and resizing. Confirm timed amendment identification points, flight ruler, and iPhone landscape are excluded. Compare an ordinary leg and replacement leg in the same Ready, Active and Destination Identified states. Exercise the same instruments, editors, cue/checklist and destination flows; verify the inactive bypass and mode-specific aids separately. | RA-01–RA-24 |
| T11 | Pending departure fixture with an explicit original-destination report from Manage Amendment. Verify the normal map and Identify/Reach never offer the bypassed original target, and passive elapsed time and map activity never prompt a missed-departure dialog. Keeping pending leaves both pending and reach state unchanged. Cancelling and recording the reach commits both effects once and applies normal progression. Exercise stale intent, storage failure, retry, recovery, and reporting the actual departure. Verify the pending pencil and menu on iPad, the iPhone compact sheet, and the original-destination dialog against the approved Figma state. | RA-12, RA-22–RA-23 |

## Owner decisions

- John approved the Flight-owned operational route and a single durable transaction for each route-changing action.
- Defer the pilot-facing planned-wind selector. Implement and verify both estimate paths against the captured Flight mode. User-facing acceptance for this release uses the current no-wind Cockpit path, and planned-wind validation uses domain fixtures.
- The pilot explicitly chooses Report original destination reached from Manage Amendment when the shortened leg is current. Compare the selected original destination and departure by route order, and ask whether to keep pending or cancel and record the declared reach. There is no GPS input or time-based missed-departure inference. The first option saves neither action. The second records both facts atomically and applies existing progression. Reaching the actual departure uses the normal amendment handoff. Limit Start Now to a valid point on the current leg or its ready departure boundary, with scheduled confirmation available for later legs. [Shortened active leg](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-1236) · [Departure point identified](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=23-296) · [Explicit original-destination report](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=23-384)

The [approved implementation ticket plan](../features/IN-FLIGHT-ROUTE-AMENDMENT_DELIVERY-PLAN.md) records the approved breakdown and GitHub publication.
