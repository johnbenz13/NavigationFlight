# Flying amendments · approved technical agreement

Status: **approved by John** · 2026-11-29. John explicitly answered “I approve,
let's proceed” to this design, including recording schema 5 and diagnostic
version 2. It records approved future work, not implemented behavior.
Product and C01–C09 design/reuse rules are approved in
[the published paired baseline](https://github.com/johnbenz13/NavigationFlight/blob/46de2ac82d85a04efababed1f82253546667eac5/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md).
[Figma approval/index](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=3-4)
and [coverage contract](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24)
record that commit and John’s approval. No product or visual decision is reopened.

Inspected source: `064f3bc1816467d2106aafda7681c2d0c236db2d`, unchanged by
documentation-only commit `46de2ac82d85a04efababed1f82253546667eac5`.
Source references below are repository-relative to the current identical source.
Existing [technical design](../../../technical/IN-FLIGHT-ROUTE-AMENDMENT-TECHNICAL-DESIGN.md)
remains authoritative except for scoped supersessions explicitly proposed here.
No architecture migration, new dependency, deployment-target or language-mode
change is proposed. The project currently targets iOS 27, uses Swift 5 language
mode and MainActor default isolation for the app target; do not infer different
isolation from a skill’s defaults.

## Inspected behavior and concrete gaps

| ID | Evidence at inspected source | Disposition |
| --- | --- | --- |
| G01 | [Flight](../../../../NavigationFlight/Domain/Flight/Flight.swift) owns pending/activated amendment and composes source prefix → replacement IDs → retained suffix. `activateAmendment` preserves source timing and applies captured progression. [RetainedRouteSegment](../../../../NavigationFlight/Domain/Flight/RetainedRouteSegment.swift) rebases partial-leg timing, targets and cues. | Preserve these mechanisms; verify scheduled paths rather than replace them. |
| G02 | `makeNextLegPreparation` in [CockpitPresentationAdapter](../../../../NavigationFlight/Features/Cockpit/CockpitPresentationAdapter.swift) returns nil when pending departure blocks arrival. [AviationMapPresentation](../../../../NavigationFlight/Map/AviationMapPresentation.swift) does the same for map preview. Activated replacement successors are already handled. | Add the missing pending first-replacement successor consistently to panel, map and focus. |
| G03 | `commitRouteBoundaryReport` in [CockpitFeatureView](../../../../NavigationFlight/Features/Cockpit/CockpitFeatureView.swift) installs committed departure/rejoin without creating ordinary reach Undo and clears the notice. Engine `.undoReach` requires equal activated amendments. Recovery `replayUndoLinks` clears candidates at activation/rejoin. | Implement boundary Undo through feature, engine, store validation and replay together; a visible button alone is insufficient. |
| G04 | [AviationMapPresentation](../../../../NavigationFlight/Map/AviationMapPresentation.swift) already generates active Assisted minute/drift aids from accepted duration/mode. [RouteAmendmentMapOverlay](../../../../NavigationFlight/Map/RouteAmendmentMapOverlay.swift) draws pending replacements dashed and returns early in its activated branch. [OfflineAviationMapView](../../../../NavigationFlight/Map/OfflineAviationMapView.swift) uses generic active color and dashed Next preview. | Preserve aid calculations; add approved route-role styling and test actual Armed/active/rejoined/recovered rendering. Do not rewrite preparation estimates. |
| G05 | [FlightDebriefProjector](../../../../NavigationFlight/Features/Flights/FlightDebrief.swift) projects one imported `plannedRoute`. [FlightDebriefMapSection](../../../../NavigationFlight/Features/Flights/FlightDebriefView.swift) hides the map without trustworthy position. | Project route history separately from observed track; show known route evidence without manufacturing a position. |
| G06 | [FlightEvidenceMapper](../../../../NavigationFlight/Data/Recording/FlightEvidenceMapper.swift) maps amendment confirmation/replacement to IDs, omitting accepted route geometry/values. [DiagnosticBundleCodec](../../../../FlightEvidenceCore/Sources/FlightEvidenceCore/DiagnosticBundleCodec.swift) rejects every amendment event kind and mapped `cockpitPresentationChanged` through `default: false`. | Diagnostic export is incomplete and its codec rejects mapped evidence. Implement a versioned portable contract including known presentation events and round-trip it through the real exporter. |

These are source observations, not newly executed failure reproductions. Existing
`scheduledDepartureRespectsProgression`, `rejoinRetainedRoute`, pending-write and
disk-recovery tests in `FlightRecoveryCoordinatorTests` are useful regression
anchors. Some rejoin fixtures enter through legacy Start Now; retain them for
compatibility and add scheduled-entry cases rather than claiming those fixtures
prove the current UI path. Existing `NavigationFlightTests` cover ordinary preview,
checklist, revisions and Undo. No new tests ran in this planning phase.

## Responsibilities and proposed interfaces

Names below describe proposed additions, not existing interfaces. Keep them
internal to the app/package unless a public versioned export entry point needs them.

| Owner / module | Interface and invariants |
| --- | --- |
| `Flight` | Sole operational state owner: leg IDs/order, pending/activated facts, current target and timing. Unarmed draft never participates. Keep one effective activation; departure Undo followed by reporting that same Armed departure again is allowed. A second independent amendment remains deferred even after rejoin. |
| Proposed `OperationalLegSuccessor` in Domain/Flight | Pure projection from `Flight` to an optional stable source/replacement leg reference and operational index. Pending departure on current leg → first accepted replacement; before that boundary → next original prefix leg; activated replacement → next replacement or retained suffix; completed/final → nil. Use IDs/route occurrences, never coordinate equality. Both presentation adapters consume it. No persisted duplicate route or preview mode. |
| `CockpitPresentationAdapter` / `AviationMapPresentationFactory` | Resolve that same reference against the immutable plan and accepted amendment. Preview uses accepted heading/duration and current optional-cue inheritance rules. Existing `NextLegPreparationCard`, disclosure eligibility and map focus consume data only. No copied Flight transition or timing command in a view. |
| Proposed `RouteBoundaryJournalProjection` in Domain/Recording | Pure interpretation of ordered journal events into validated boundary transaction groups, linked Undo/suppressed companion IDs and amendment history/identity fences. Use one interpretation in engine validation, store identity validation, recovery and Debrief/export projection. Existing Flight replay remains the source of operational transitions; do not persist a second runtime Flight snapshot. |
| `CockpitFeatureState` | Extend existing `PendingReachUndo` with boundary kind/committed transaction identity. Retain pre-report Flight, checklist states, selected leg and `CockpitRestoration`. Create token only after durable success. No persistent UI token. |
| `FlightRecordingCoordinator` / `FlightRecordingEngine` | Keep MainActor publication plus existing actor mutation fence and store transaction seam. Validate original operation and reconstructed prior state; a caller-supplied `restoredFlight` alone is not authority to reverse a route. Publish Flight, recording and context together after durable outcome is known. |
| Disk/in-memory stores | Same atomic `FlightRouteTransaction` semantics, expected sequence and stable operation IDs. Extend validation to boundary compensation, including linked transaction groups. Reject partial, duplicate-conflicting and stale groups. Preserve schema monotonically. |
| Map presentation/rendering | Carry route role independently from active/preview state. Replacement remains solid teal, active receives ordinary emphasis; retained original uses ordinary styling; only bypassed route geometry is grey dashed. Existing thin drift reference dashes retain their different meaning. Draw each segment once; no generic preview layer overpainting it orange/dashed. Preserve camera ownership and labels. |
| Debrief/evidence adapters | Project original/bypassed/replacement/retained geometry by journal sequence, preserving source interval and shared occurrences. Observed GPS/correlation stays independent. Current replay, action selection, layout and export UI stay in place. |

`RouteBoundaryJournalProjection` should hide transaction companion and Undo-link
complexity from callers. It is not a general route-history editing framework.
Derive it from existing transaction/replay code and keep its output immutable.
Do not add separate engine, recovery and Debrief algorithms that disagree about
which companion facts were reversed.

## Boundary commit, Undo and recovery contract

1. Capture the pilot command once: wall/elapsed time, operation/event IDs,
   expected leg/target IDs, navigation generation, checklist selection and prior
   Cockpit restoration. Existing boundary retry captures these fields already;
   extend it to preserve restoration across retry.
2. Under existing command serialization, derive and validate the candidate Flight.
   Persist activation/rejoin and ordinary companions as one route transaction.
   Automatic progression captures the successor checklist at start; Manual Ready
   has no start timing/checklist until Start leg. Publish only after durable success.
3. Offer ordinary 20-second Undo for the committed boundary, linked to its pilot
   boundary event, not its ordinary arrival companion. Deadline follows original
   report time and strict `now < expiry`; slow acknowledgement never grants a new
   window. A delayed success after expiry publishes normally without a fresh offer.
4. Passive map/inspection does not invalidate the token. Later successful
   flight-state actions invalidate it under existing policy; rejected actions
   preserve it. An automatically started successor simply running is not another
   pilot action. Manual Start leg or a committed successor revision invalidates it.
5. Reuse `.reachUndone(originalEventID:)` as the compensating event, extending its
   admissible target to a validated scheduled activation or rejoin group. Keep all
   original facts; suppression affects replayed effects, not history. Persist the
   compensation with restored context atomically through the existing route-write
   seam. Engine admission also validates expiry and intervening successful
   flight actions, rather than trusting the visible token. Capture the Undo
   command/ID once and retain it through failed/uncertain retries, extending the
   existing boundary-operation retry state. No generic arbitrary-snapshot
   restoration command is introduced.
6. Departure Undo restores Armed/pending, the shortened preceding target and its
   original start time, prior target outcomes/revisions/checklists and map context.
   Rejoin Undo restores the final replacement in its pre-report state, continuous
   timer and prior context. Undo at final rejoin also reverses its final-arrival
   companion/navigation state; it never reopens an already closed recording.
7. Validate and suppress the complete original boundary group on replay, including
   automatic transition/final-arrival companions. Retrying the same Undo returns
   the same durable result once. Re-reporting after Undo is a new pilot report with
   new event IDs, while retaining the accepted amendment/leg IDs.
8. Recovery validates each historical context against leg identities valid at its
   journal sequence, not only the final composed route. A departure later undone
   legitimately leaves earlier replacement-checklist facts in history even though
   the recovered current route is pending. Restore the final valid context; never
   regenerate the ephemeral offer or recalculate accepted values.
9. Include boundary Undo in the greatest-amendment-sequence fence used by local
   draft recovery/AP-12 disarm reconciliation. An old unarmed draft or staged
   cancellation must not overwrite the restored authoritative route. After Undo,
   the pencil projects Flight facts and opens existing accepted inspection.

Failure behavior remains last-confirmed-state plus existing native feedback.
Confirmed-absent failure permits a fresh eligible attempt. A possibly committed
write keeps its original IDs/timestamps and reconciles even if the UI offer has
since expired; do not mistake resolution of an admitted action for a new late
Undo. While outcome is uncertain, fence incompatible mutations. View dismissal or
task cancellation cannot discard a possible durable result. Check navigation and
Flight identity after every suspension before publishing into the current view.

## Persistence and compatibility choices for approval

| Choice | Recommendation and consequence | Alternative |
| --- | --- | --- |
| TD-01 · Operational route ownership | Preserve `Flight` plus existing retained projection; add one pure successor selector. | A separate mutable preview/route model duplicates authority and risks timer/target disagreement. |
| TD-02 · Boundary reversal | Reuse linked `reachUndone`, extend validated group semantics through the existing atomic route transaction. | A dedicated new boundary-Undo payload is explicit but adds another compensation kind without changing the required group/replay work. |
| TD-03 · Recording compatibility | Introduce recording schema **5** on first boundary Undo; ordinary amendment transactions can remain schema 4. Continue reading schemas 1–4 and explicitly reject boundary-Undo targets below schema 5. Upgrade the manifest durably before first schema-5 event; an interrupted upgrade with old journal must remain readable. Old readers reject version 5 rather than attempt unsupported replay. Later route writes must never downgrade 5 to 4 (the in-memory adapter currently assigns 4). | Reuse schema 4 without a version change; older readers can decode the payload but reject/misinterpret its newly allowed link target. Not recommended. |
| TD-04 · Diagnostic compatibility | Introduce portable diagnostic **version 2** for normalized amendment facts. Preserve strict v1 encode/decode entry points and fixtures; add a supported-version decode entry point returning a versioned result. Write new diagnostic exports as v2, including ordinary recordings, with an explicit empty-payload rule for known `cockpitPresentationChanged` events. Old readers must report unsupported v2, not silently discard facts. | Widen the v1 event whitelist/keys in place; old strict v1 decoders still reject the new payloads, with no clear schema capability signal. Not recommended. |

Recording schema and portable bundle version are separate contracts. No imported
`.fplnav`, track-sample or GPX schema change is proposed. Stable event IDs and
`RecordedFlightEventEnvelopeDTO` serialization remain where sufficient; the
recording version change covers new journal semantics, not a claim that all event
envelopes need changing. Preserve legacy Start Now replay/tests while omitting it
from current UI/scheduled-delivery acceptance.

Portable v2 must retain existing evidence/context, original source plan and ordered
events. Add normalized, validated facts for confirmation and predeparture
replacement: amendment/Flight/leg/stop IDs, departure/rejoin occurrence including
source leg/fraction, replacement geometry and accepted heading/duration, captured
mode/navigation mode, optional cues/notes and provenance. Departure/rejoin/Undo
retain actual event/group references. Validate finite coordinates, route order,
positive duration, values, uniqueness and links. Export no unconfirmed local draft
or unsaved editor state. Empty legacy facts must not be fabricated.

The codec in the local `FlightEvidenceCore` package must implement the new
allowlist and version dispatch; mapper-only changes cannot pass real export.
Round-trip through `DiagnosticBundleExporter` and codec, not only an in-memory
mapper assertion. Keep portable data separate from app DTOs. A reusable common
representation may reduce v1/v2 duplication without changing the v1 public contract.
This also resolves known presentation-event rejection in new exports without
quietly changing what the explicit v1 validator accepts.

## Debrief and map integration

Use the journal projection to retain the historical original route, exact bypassed
interval and each accepted replacement. Event selection resolves geometry at that
sequence and exposes linked Undo without deleting the original event. Pending
predeparture edits/cancellations remain distinguishable from activated routes.
There is still at most one effective activated amendment; re-report after Undo is
not successive-amendment scope.

Render planned route geometry when available independently of trustworthy GPS.
No-GPS state keeps the existing lack-of-track message and replay controls but does
not obscure known route evidence. A planned boundary location may label route
geometry; it must never become a GPS-correlated event position or measured aircraft
value. Use existing correlation thresholds unchanged. GPX continues to serialize
only observed track segments, preserving gaps and zero-track behavior.

Keep the regular Cockpit instruments, pencil lifecycle, cards, popovers/sheets,
keyboard behavior and horizontal disclosure row. Current module contracts may
need data-only additions for route role, not amendment-specific duplicate views.
Position Check receives current operational endpoints, including shortened prefix,
replacement and retained split; location events never identify/reach/activate it.

## Test and acceptance contract · to implement later

Tests below describe future verification, not authorized commands in this planning
turn. Use Swift Testing for domain/integration, existing injected wall/elapsed
clocks and stores, and deterministic suspension/failure gates; no real-time sleeps.
Use XCUIAutomation for direct-touch interactions and retained screenshot evidence.

| ID | Observable contract / fixture | Seam and evidence | Product/design |
| --- | --- | --- | --- |
| FT-01 | Unarmed empty/incomplete/ready/hidden/stale draft leaves route, preview, progression, timer and journal unchanged, including restart. | Flight/feature tests; AP-09/AP-10 regressions. | FA-01; ordinary patterns |
| FT-02 | A→B→C→D with armed C→X→D previews B→C while A→B, then C→X while B→C. Test waypoint, partway, same-leg shortcut, one/multiple replacements and no successor. Disarm restores original successor immediately. | Both adapters resolve equal stable IDs/endpoints/accepted values; preview/focus is read-only. | FA-02/03; D02/C01 |
| FT-03 | Report scheduled departure under automatic/manual progression; Identify alone and Arm never start it. Prefix timing is continuous; no synthetic original arrival for partway. Checklist captures selected template only at actual replacement start. | Engine+feature tests, disk reopen; add scheduled fixtures alongside legacy Start Now fixtures. | FA-02/04/10; C02/C03 |
| FT-04 | Replacement legs support ordinary Identify/Reach, accepted heading/ETA revisions, optional cues, checklist, previous/next and notes inspection. Missing optional data and cancel use existing behavior. | Presentation/cue/feature tests plus UI interactions; no imported or bypassed actionable targets leak in. | FA-04/11; C01/C03/C04 and reused panels |
| FT-05 | Rejoin at interior/waypoint/final destination, same-leg or later-leg, automatic/manual. Rebase duration, target IDs and cue offsets; values before/at/after rejoin; no replay of bypassed cues. | `RetainedRouteSegment`, engine/cue adapters and disk recovery. | FA-05; C04/C05 |
| FT-06 | Undo scheduled departure and rejoin at 19.999s vs 20s, including Manual Ready, automatic running successor and final rejoin. Restore full prior state and original start time. | Feature token + engine + disk replay, exact IDs/checklist/restoration assertions. | FA-06; D02/C04/C05 |
| FT-07 | Passive pan/focus/inspection preserves offer; later successful flight action invalidates; rejected/stale action does not. Background time counts, restart creates no offer; slow acknowledgement creates no extra time. | Inject clocks and gates; do not sleep or assert screenshots alone prove timing. | FA-06/10; ordinary notice |
| FT-08 | Fail before journal replacement, after durable commit before acknowledgement, and during reconciliation; retry same IDs once; partial groups/duplicate conflicts/stale generations rejected; later incompatible command fenced. Repeat for Undo and final rejoin. | Disk/in-memory stores, engine mutation gate, coordinator publication tests; retain reopened snapshots. | FA-06/10; native error rules |
| FT-09 | Undo departure → recover pending → disarm/edit/rearm or report same departure again; undo/re-report rejoin. Historical checklist contexts remain valid, old drafts/staged disarm cannot win, accepted values unchanged. | Journal projection, recovery/context validation, AP-09/AP-12 integration; exact post-reopen Flight comparison. | FA-06/08/10/11 |
| FT-10 | Assisted accepted/overridden durations drive marks; drift off removes only drift. Manual after Check has neither. Recovered mode/values unchanged after Settings changes; original leg behavior retained. | Map presentation/symbology tests and active/recovered UI captures. | FA-07; C03/C08/C09 |
| FT-11 | Route styling Armed/active/identified/rejoined/preview/recovered: solid teal replacements, ordinary retained, grey dashed bypass, active emphasis; boundary labels legible; no duplicate overpaint. | Pure role/style assertions plus rendered map comparison and pan/zoom/focus checks. | FA-02–07; D02/C01–C05/C08/C09 |
| FT-12 | Synthetic Position Check uses shortened, replacement and retained endpoints; GPS events alone do not report/advance anything. | Existing Position Check injected-source seam and operational geometry tests. | FA-04/05/07/10; relevant #220 scope |
| FT-13 | Debrief original/bypassed/operational/observed roles, predeparture replacement/cancel, departure/rejoin/Undo event selection and re-report history, with full/gapped/no usable GPS. | Journal/Debrief projection and UI selected-event captures. No invented track/correlation/measured values. | FA-09; C06/C07 |
| FT-14 | Portable v2 round-trip complete accepted geometry/values/modes/provenance and links through real exporter/codec. V1 remains readable; malformed/unknown payload, invalid geometry/link/version fails explicitly; interrupted export cleans partial file. | `DiagnosticBundleExporterTests`, `FlightEvidenceCore` codec tests, export/reimport fixture. | FA-09/10; #212 |
| FT-15 | Recording schemas 1–4 unchanged; schema5 supports old journal after interrupted upgrade and committed boundary Undo. Ordinary route transactions after schema5 do not downgrade; corrupt/unreplayable packages fail closed preserving evidence. | Disk/recovery fixtures; in-memory/disk behavior parity. | FA-06/10 |
| FT-16 | GPX coordinates/sample times/segment gaps are unchanged by amendment actions; action-only recording never adds route coordinates as track. | `GPXExporterTests`, parsed output comparison. | FA-09 |
| FT-17 | iPad portrait first, iPad landscape and iPhone Pro portrait; disclosed panels and Identify/Reach remain usable, aligned chips scroll, text/long labels/keyboard and Reduce Motion follow preserved rules. | Exact approved Figma node/rule + simulator screenshot/action transcript, revision/device/settings. New runtime evidence required during implementation. | All changed UI; approved coverage contract |

Run smallest affected suites while implementing, build with Xcode `BuildProject`
after source changes, then relevant integration/package/UI suites once stable.
Retain counts, failures and log paths. `git diff --check` is required at each
checkpoint. This proposal does not silently close #220’s unrelated package-title
assertion or import its superseded screen-reader/max-small-iPhone-text gates.

## Delivery reconciliation after technical approval

Reuse #210 for boundary Undo, #211 for remaining operational Assisted/map work,
and #212 for Debrief/diagnostic evidence. Their old Start Now presentation and
historical evidence links need explicit scoped supersession by this approved pair.
Preparation already delivered under #224/#232 is not reimplemented. Add or fold
the automatic-successor gap and relevant #220 geometry/verification work into
approved vertical slices using `plan-feature-tickets`; do not publish a speculative
new backlog list here. #255 remains the explicit repeated-amendment deferral.

An independent read-only factual review confirmed the schema gates, boundary
Undo rejection, whole-group replay constraint, historical checklist identity
problem, in-memory schema downgrade risk and codec mismatch. It ran no code or
tests and does not substitute for later implementation validation.

John approved these ownership/interface, transaction/replay, compatibility and
test contracts, including TD-02–TD-04. This approval does not approve a PR,
merge, issue closure or application implementation. No source, build, simulator or
test execution was performed for this agreement.
