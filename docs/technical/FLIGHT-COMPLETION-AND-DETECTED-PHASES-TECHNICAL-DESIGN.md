# Flight completion and detected phases — technical design

Status: technical direction approved by John, 2026-12-01, explicit “I approve the
technical direction, move to tickets”. Product and Direction 02 revision 02 are
also approved. Initial thresholds remain experimental and release remains evidence-
gated. Ticket breakdown, publication and implementation are separate approvals.
Planning only: no source changes, experiments, tests, builds or simulator runs.

## Authority and inspected baseline

- [Product requirements FC-001–FC-028](../features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md).
- [Approved design coverage](../features/FLIGHT-COMPLETION-DESIGN-COVERAGE.md),
  [Figma index](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=22-700).
- [Detector research and primary sources](FLIGHT-PHASE-DETECTION-RESEARCH.md).
- [Existing recording technical design](AUTOMATIC-FLIGHT-RECORDING-AND-RECOVERY-TECHNICAL-DESIGN.md)
  is historical architecture context; current source governs inspected interfaces.
- Source revision: `ada05ca4c302362136fd1c84aa887e9dc5bae7aa`.

Inspected source and tests:

| Existing module | Observed contract and required change |
| --- | --- |
| `PhysicalFlightDetector` | Pure value state machine, injected policy and monotonic time. Landing uses departure ground reference; stopped is terminal. Replace arrival logic and permit contradictory movement to invalidate stop before closure. |
| `FlightRecordingEngine` | Actor owns detector, recording, evidence ordering and serialized mutations. Supplemental observations are retained separately. Stop with active/unreported navigation remains open; navigation-first stop can close. `completeNavigation` persists navigation but does not itself close an already stopped recording. |
| `FlightRecording` | Separate physical/navigation state; closure currently rejects later mutations. Manual outcome depends on existing evidence. Extend explicitly rather than treating navigation completion as physical confirmation. |
| `FlightRecordingCoordinator` | Main-actor observable orchestration consumes location and supplemental tasks; durable closure stops recording location capture. Keep it as the UI adapter. |
| `FlightRecordingStore` / disk adapter | Existing append, route transaction, snapshot and close operations. Disk close rejects an existing closure. Ordinary appends must not become a way to mutate closed evidence. |
| `FlightRecordingSummaryProjector` | Distance within retained segments; existing duration uses recording start/end. Add a separate completion projection with physical endpoint estimates; do not relabel recording duration as airborne duration. |
| Existing tests | Detector tests explicitly encode departure-elevation landing; engine tests cover durability, sensor association and gaps. Replace obsolete expectations, retain unrelated regression contracts. |

## Responsibilities and interfaces

Preserve the current architecture, without adding TCA, Combine or a second recording
owner. The engine remains the deep module: callers express pilot intents and receive
committed snapshots. Detection and summary calculations remain framework-independent
values tested through the same interfaces used by callers.

Proposed additions (names are proposals, not existing symbols):

| Owner | Small interface and responsibility |
| --- | --- |
| Detector | `process(observation, monotonicTime)` and `advanceTime(monotonicTime)` return advisory phase, evidence quality, candidate identity and physical transitions. Input combines GPS and fresh optional vertical observations. No disk, navigation commands or SwiftUI. |
| Engine | Completion intents: confirm navigation, keep recording, confirm manual ending, continue mistaken ending. Each includes Flight identity, expected generation and stable operation ID. Reject stale confirmations and unresolved writes. |
| Engine snapshot | Separately expose advisory phase/availability, reminder eligibility/suppression, durable completion, continuation eligibility and persistence failure. UI must not infer completion from a colored phase or a disabled button. |
| Store | Add a completion transaction and explicit mistaken-ending continuation transaction, with expected journal sequence, idempotent operation ID and committed-outcome reconciliation. Disk and in-memory adapters share the contract. |
| Completion projector | Derive immutable summary values from the retained snapshot and effective completion history, including missing/partial flags and physical event estimates. |
| Cockpit feature | Own summary versus existing cockpit presentation and native confirmations. Child views receive values and action closures. Return to Flight does not rearm capture. Debrief uses its existing entry contract. |

A displayed confirmation binds to a candidate/generation. New motion or GPS loss
before the pilot taps invalidates its automatic-completion authority. Explicit
manual ending remains a distinct confirmation, never an automatic fallback.

## Detector policy proposal

Recommend a transparent temporal state machine first. XCSoar and ArduPlane motivate
quality gating, sustained evidence and hysteresis; neither supplies phone-GA constants
we can adopt as validated. Compare against the current detector on identical traces.
An HMM or learned classifier would add training/calibration requirements without an
established corpus, so is not the first implementation candidate.

### Observations and time

1. Preserve raw measurements and validity separately from derived estimates. Reject
   nonfinite values, invalid accuracy, stale fixes, duplicates and out-of-order
   timestamps from detector evidence. Retaining diagnostic raw evidence follows the
   existing recording contract; rejection from detection need not delete evidence.
2. Use elapsed observation time for windows; receipt-time monotonic values detect
   delivery gaps and prevent a batch of old fixes from appearing current. Clock
   regression, app suspension or an excessive gap resets candidate durations. No
   stale interval contributes evidence. A short tolerated interruption may preserve
   candidate identity but adds zero supporting duration.
3. Schedule freshness expiry even when callbacks stop. Missing GPS changes current
   phase to Unknown and blocks automatic closure. Retain historical physical facts;
   a historical stopped observation is not a current stop authorization.
4. Fit a robust vertical trend over a bounded window, with minimum usable count and
   actual time span. Measure residual spread separately. GPS altitude and relative
   barometer trends remain distinct; disagreement blocks landing confirmation.
   Barometer absence alone does not. Do not use its GPS-anchored absolute value as
   an independent local-ground measurement.
5. Use bounded history and rate-limited derived output. Record meaningful transitions
   and confidence reasons, not a new durable event on every UI update. Retain the
   exact policy/algorithm version and observation context needed for replay.

### Landing and stop

- Require previously established airborne evidence, or an explicitly partial start.
  Taxi-only motion must not create a landed flight. Departure altitude is never an
  arrival ground reference; neither planned destination nor nearest airport proves
  arrival. Higher and lower destinations must follow identical inference rules.
- Evaluate a sequence of flight-like movement, plausible arrival deceleration,
  sustained low ground movement and settled vertical trend. Position dwell and
  displacement consistency complement reported speed. Stable altitude, small
  altitude spread, or low groundspeed alone cannot establish ground contact.
- Landing/rollout is a confirmed physical transition; an unconfirmed airborne descent
  remains Descending or Unknown. Save an estimated physical event time separately
  from the later detection-confirmation time, and leave it unavailable when the
  evidence cannot locate it defensibly. Do not call the start of a timer touchdown.
- Require a separate sustained stationary interval after landing evidence, with
  position dwell, low-speed evidence and no credible vertical motion. Continued
  taxi delays completion. A pre-closure stop is reversible: movement clears stop
  eligibility; flight-like movement/climb cancels landing and stop candidates.
- Go-around/touch-and-go/stop-and-go sequences must not automatically split a Flight
  before the qualified stop condition is met. Once a true durable ending exists,
  new recording requires the explicit eligible Continue This Flight action.
- If the available phone observations cannot distinguish a slow airborne case from
  a landing, retain uncertainty and offer manual confirmation. Do not convert an
  absence of contradictions into positive ground-contact evidence.

### Phase disclosure

Keep advisory phase separate from closure authority and GPS/storage health.
Preparing/Taxiing/Takeoff and Landing/Stopped follow qualified transition context;
Climbing/Descending use trend with deadband and hysteresis; Cruising requires
sustained supported near-level airborne evidence. Ambiguous evidence is Unknown.
A missing optional sensor does not force Unknown if GPS evidence remains sufficient.
Phase text uses the approved palette; colors are presentation values only.

### Numerical policy and release evidence

All windows, maximum fix ages, quality limits, displacement envelopes, speed bands,
vertical-trend bands, support counts and interruption limits must be explicit in a
versioned policy before implementation tickets claim a complete algorithm. Existing
30-second landing / 60-second stop windows are a comparison baseline, not approved
replacement settings. John proposed more than two minutes of continuous qualified
stop after landing on 2026-12-01. Use 120 seconds as the proposed minimum-duration
policy value, with confirmation only once the qualified span exceeds it; exact
quality thresholds remain unvalidated. Ground movement restarts the stationary
window; missing/stale evidence cannot count toward it. Pre-takeoff holding must
never qualify, regardless of duration. A stop becomes eligible only after the
established airborne/takeoff and landing sequence (preserve the approved partial-
start path when capture begins airborne). Post-landing holding can still exceed
this duration: a timer is not a parking detector. John accepts occasional
completion at such a post-landing hold. Keep Recording/manual confirmation remain
necessary. Recommend internal policy tuning initially, with no new pilot-facing
setting in this delivery; this recommendation is included in technical approval.
No numerical false-completion guarantee is established by this draft.

Define a labelled replay corpus before tuning. Separate development and held-out
flights by complete flight/device/airport; use independent touchdown/stop annotations,
not GPS-derived labels. Report false completions per airborne hour and per flight,
missed/delayed completion, timing error, Unknown duration and sensor-mode coverage.
Agree corpus composition and quantitative release targets with John before freezing
policy. Zero false completion in finite fixtures is necessary, not proof of a zero
real-world failure rate. If evidence is insufficient, automatic-ending delivery stays
blocked; phase UI/manual completion cannot be described as a validated detector.

### Optional terrain

Recommend a narrow optional evidence seam now, with an unavailable adapter as the
baseline. No provider, download UI or pack-management project is implied. A future
local terrain adapter supplies coverage, datum, resolution/quality and uncertainty;
its absence cannot be a blanket prerequisite for GPS-only completion. Test synthetic
available/unavailable/incompatible terrain evidence now. Dataset selection and
shipping regional packs should be a separately agreed slice.

When real terrain support is added, combine compatible vertical references and
horizontal-position terrain variation; missing cells never mean zero elevation.
High credible clearance vetoes landing; low clearance only supports other evidence.
A datum mismatch or implausible negative clearance makes terrain unusable, rather
than increasing certainty. Retain provenance when it influences a decision.

## Completion state and persistence

Maintain three independent facts: navigation confirmation, current physical ending
evidence, and durable recording closure. Reminder state also includes candidate ID,
suppression and its linked physical estimates.

| Input | Required committed result |
| --- | --- |
| Navigation Complete while physical evidence is uncertain | Navigation completes; capture and existing cockpit remain. |
| Qualified stop after navigation confirmation | Commit normal Complete closure, then present summary. |
| Qualified stop with navigation outstanding | Persist reminder eligibility; remain open and recording. No fabricated waypoint reaches. |
| Complete Navigation from reminder | Validate current candidate, commit navigation plus normal Complete closure with late-confirmation provenance. Physical estimates retain original times. |
| Keep Recording | Suppress the current candidate reminder durably. Reopen Recording may expose confirmation; a new qualified landing/stop candidate may remind again. No timeout consent. |
| Explicit End Flight confirmation | Commit pilot-confirmed normal Complete; confirm navigation if outstanding without inventing route reports. Missing touchdown remains unavailable. |
| Save failure / uncertain write result | Keep cockpit accessible; reconcile by operation ID before retry. Never publish a successful completion while durability is uncertain. |
| Recovery / expiry | Restore pending reminder and suppression within captured recovery rules; expired unresolved recording closes Incomplete. Opening a summary does not extend freshness. |

Transactions include navigation/confirmation events, reminder state changes, physical
references and closure metadata as one replayable logical operation. Write-ahead
intent plus commit marker/atomic manifest projection must distinguish no commit,
committed, and reconciliation required after process death. The implementer should
reuse the existing journal transaction machinery where compatible, without placing
completion semantics in route-specific event validation. Reserve operation IDs
before I/O; retry uses identical payload. Serialize against location transitions,
route writes, checkpoints, manual ending and continuation using the existing engine
mutation discipline. Recheck identity/generation after awaited dependencies.

Manual provenance and late-confirmation provenance differ. The latter remains
normal sensor-supported Complete with a forgotten navigation action, not a manual
landing estimate. Persist estimated event time, confirmation time, policy version,
evidence references and method separately.

## Mistaken ending and compatibility

Recommend retaining one recording/package identity for the same loaded Flight.
Append an explicit correction referencing the prior closure, then a continuation
transaction and a new track segment; never delete the old closure or bridge the
capture gap. The current effective closure is a projection of that history. New
observations use the recording's retained policy, not whichever defaults are installed
later. Navigation already confirmed complete stays complete.

This requires a new recording storage schema and corresponding portable diagnostic
schema handling. Allocate actual version numbers against the implementation branch;
do not reinterpret existing event encodings. Closed legacy recordings remain closed
and retain original outcomes. The continuation operation alone permits an eligible
new-schema package to append after its prior closure. It checks the same loaded
Flight identity and captured closure-time continuation window. Return to Flight,
Debrief and export never refresh the window or trigger capture. Another loaded
Flight/expiry removes the action; historical library recordings cannot reopen.

Read-only export snapshots taken before correction remain valid historical snapshots.
Invalidate derived caches after a committed correction and include full history in
later exports. Update disk/in-memory stores, DTO validation, diagnostic codecs,
recovery discovery, library summaries and Debrief readers together. Unknown new
versions must fail as unsupported rather than silently omit correction events.
If a crash occurs during continuation, recovery must resolve the transaction before
allowing a new write or export snapshot; no package is simultaneously closed and
actively writable. Preserve existing archive privacy and local-only data handling.

## Presentation and lifecycle

Use the approved reminder and Recording disclosure within the real cockpit; simplified
Figma headers/consoles are context only. A durable completed snapshot permits the
summary, and uncertainty never hides operational resources. Keep existing menu Charts
access; no new map-only mode or chart viewer. Avoid dismissing pilot-controlled
presentations; detailed chart/editor flows are outside this design.

Completion summary reads retained evidence, not live GPS. Planned endpoints remain
planned; distance never spans segment gaps. Airborne duration uses valid physical
endpoints, not recording/confirmation times. Return to Flight keeps capture ended;
Continue This Flight explicitly rearms existing recording/location lifecycle after
its transaction succeeds. Debrief loading/cancellation/failure does not mutate Flight
state. Cancel owned async tasks on teardown and ignore results for replaced Flight
identity/generation; optional sensor failure remains separate from GPS failure.

## Test and verification contract

Tests below are to implement, not authorization to execute during planning.

| Scope | Observable requirements and evidence |
| --- | --- |
| Detector Swift Testing | Deterministic timestamped observation fixtures and injected clock/policy. High/low arrival elevation including Herzliya 100 ft → Rosh Pina 884 ft and reverse; level/slow/headwind flight; low pass; noisy climb/descent; taxi, stop, resumed taxi, touch-and-go, go-around, stop-and-go, rejected takeoff, partial start. No early completion in negative fixtures. |
| Sensor degradation | GPS-only, optional barometer absent/stale/conflicting, missing terrain, bad datum, jitter, invalid accuracy, fix gaps, delayed batches, clock regression, suspended app. Missing evidence advances no timer and expires displayed phase/closure eligibility without another callback. |
| Engine/domain | Both completion orderings, route incomplete/unreported final point, reminder suppression/recovery/new candidate, stale confirmation, manual confirm/cancel, exact provenance/time separation, idempotent duplicate intents and race ordering. |
| Store/compatibility | Inject failure/crash before/after each journal/manifest durability barrier; retry/reconcile without duplicate events or false summary. Legacy readable unchanged; new unsupported version handled; closed append rejected except explicit eligible continuation; corrected same-identity history and gaps round-trip. |
| Summary/export/Debrief | Missing/partial data honest; physical versus recording duration; no cross-gap distance; pre-correction exports unchanged; later snapshot contains corrections; caches refreshed, loaded Flight identity stable. |
| UI and device | Build and relevant tests during implementation; simulator iPad portrait/landscape and iPhone Pro portrait/default text size. Compare exact approved nodes with screenshots. Exercise reminder, disclosure, GPS-loss retention, completion-save failure, summary, Return to Flight, eligible/expired continuation and Debrief failures. Preserve header/console, touch targets, contrast and Reduce Motion. |
| Real trace evaluation | Predeclared held-out corpus, independent annotations, policy/version and dataset hashes, per-mode results and owner-approved quantitative thresholds before automatic-ending release. Physical on-device/background capture cannot be validated by simulator screenshots. |

## Consequential choices and remaining decisions

1. Recommend temporal rules over a learned classifier; numeric policy awaits corpus
   and release targets. Six owner recordings have now been inspected; see the
   [bundle inventory](FLIGHT-COMPLETION-OWNER-BUNDLE-INSPECTION.md). Independent
   annotations, additional negative-case coverage and held-out flights remain open.
2. Recommend optional terrain seam with no real terrain dataset in the first slice;
   terrain ingestion/packaging remains separately scoped. This preserves its optional
   product role and avoids delaying GPS-only work for a new download subsystem.
3. Recommend append-only correction and same-package identity over a second recording
   joined only in UI. The former costs explicit schema/reader migration but preserves
   a single evidence history and makes transaction/recovery rules testable.
4. Recommend conservative confirmation latency over a fast but weak low-speed/altitude
   shortcut. John proposed more than two minutes of qualified post-landing stop.
   Duration configurability and measurable false/missed-completion targets still
   require agreement before the technical contract and ticket breakdown are approved.

No ADR is created for these unapproved choices. After technical agreement, update
resolved domain decisions under repository conventions and prepare vertical slices
with acceptance evidence for every FC requirement. Implementation remains a later
explicit authorization.

## Owner input — 2026-12-01

Six real diagnostic bundles were supplied and inspected read-only. No GPX is
needed for duplicate data. Some existing automatically closed traces truncate
before a two-minute final stop; future validation must capture beyond the proposed
window. Do not extend evidence synthetically. See the linked inventory for counts,
input hashes, limitations and annotation requirements. This resolves availability
of initial recordings, not algorithm validation or independent ground truth.

### Arrival-checklist and device-handling cases

Owner review identified a possible 30–60 second checklist stop after runway exit,
followed by taxi to a stand, and possible iPad carriage after aircraft shutdown.
Add deterministic short-stop/resumed-taxi cases and replay annotation uncertainty
for device movement after parking. GPS observes the device, not aircraft attachment;
walking cannot automatically count as resumed aircraft flight. Stand/terminal
geofencing and a walking classifier are not introduced. Return recording start
may omit earlier taxi; do not use the first retained fix as ground truth for the
stand or physical departure. See the owner-bundle review for the measured offset
and retained recording-start timing.

### Owner priority clarification — landing versus parking

John accepts occasional completion at a sustained post-landing hold before the
stand. The detector must establish landing reliably and reject pre-takeoff holding,
airborne slow/level flight and transient touch-and-go evidence; it does not need to
prove final stand parking or engine shutdown. Use more than two minutes of qualified
post-landing stop as the proposed practical completion trigger. A give-way hold
longer than that may qualify, and is an accepted limitation rather than a reason to
add geofencing, shutdown sensing or a parking classifier. Retain Continue This Flight
for correction and preserve cockpit access when landing evidence is insufficient.

Evaluation must report premature airborne/pre-landing endings separately from
post-landing hold-versus-parking classification. The latter is not an automatic
release blocker under this owner clarification. Earlier references to proving
parking and eliminating every post-landing hold classification are superseded by
this narrower objective; numerical quality/landing thresholds still need validation.

## First owner trace-review checkpoint — 2026-12-01

All six recordings now have approximate owner-reviewed interpretations in the
[bundle review](FLIGHT-COMPLETION-OWNER-BUNDLE-INSPECTION.md). They are development
annotations, not precise independently timed touchdown labels. The Masada return
provides a possible interrupted approach, probable ten-minute parking interval and
possible carried-device movement afterward. Later movement must not retroactively
turn a correctly ended aircraft flight into renewed aircraft flight. Completion
remains durable until explicit eligible Continue This Flight; ordinary walking
with the iPad must not automatically reopen capture or create another Flight.

Priorities carried into detector evaluation:

- Arrival elevation independent of departure elevation, including both Rosh Pina
  arrivals and Masada return, without merely widening a departure-relative band.
- Credible renewed climb/speed cancels the landing candidate before physical-ending
  confirmation; preserve possible go-around labels as uncertain, not true negatives.
- Separate short ground stops do not accumulate duration. A continuous qualified
  stop longer than two minutes follows established landing; exact stand occupancy
  is unnecessary under the owner's accepted post-landing hold tradeoff.
- GPS observes the iPad. Later movement after probable shutdown can be walking or
  driving; it must not be labelled aircraft activity without adequate evidence.
- Closed/truncated recordings cannot demonstrate an additional unobserved minute.
  Future validation must retain observations beyond the proposed confirmation time.

Next technical work: specify the versioned numerical candidate policy, observation
quality/freshness rules and replay metrics, then present the complete technical
contract for approval. These retrospective examples alone cannot determine all
thresholds or justify claiming that landing detection is validated. Pilot-facing
stop-duration settings remain a separate unresolved scope choice.

### Confirmed go-around regression case

John subsequently confirmed a go-around on Rosh Pina → Herzliya, 23 November,
caused by another aircraft taking too long to depart. GPS minute medians show a
renewed climb around 16:22–16:24 local before the later arrival. Use this as an
owner-confirmed manoeuvre regression case, with exact timing uncertainty retained;
do not conflate it with the possible 17 November go-around. Replay must preserve
one Flight, prevent first-approach closure, cancel contradicted landing candidates,
and permit the later qualified landing/stop. This is development evidence, not an
untouched held-out test or a measured classifier performance result.

## Proposed technical contract for approval

This section consolidates the preceding discussion. It supersedes earlier open
recommendations where explicitly resolved below. Approval accepts the architecture,
implementation/evaluation plan and initial experimental policy, not a claim of
validated landing accuracy or authorization to release an unvalidated detector.

### Device movement, before and after ending

GPS and the retained phone sensors cannot reliably distinguish every walking case
from slow aircraft taxi. No mandatory walking classifier is proposed.

- Before closure, observations incompatible with stationary evidence invalidate
  the stop candidate without asserting “taxiing” solely from movement. Walking
  away with the iPad before sufficient stop evidence may delay automatic completion.
  The existing explicit End Flight fallback remains available.
- Renewed flight-like motion/climb can invalidate a landing candidate. Slow device
  motion alone does not establish a new takeoff or erase an established historical
  landing observation. Expose Unknown when its current phase cannot be supported.
- After durable closure, ignore later movement for automatic recording lifecycle.
  Do not reopen, rearm or create a new recording from device motion. Continue This
  Flight is the explicit, eligibility-checked correction operation.
- If physical ending is established but navigation confirmation is outstanding,
  keep the durable pending reminder/evidence. Later motion invalidates current
  automatic stop eligibility; it does not delete the original landing/stop facts.
  A pilot who has already walked away can use explicit manual ending. Never use
  a stale historical stop to authorize automatic closure under current uncertainty.

### Initial experimental policy: arrival-v2-candidate-1

The following numbers are engineering starting values for implementation and replay,
not measured results, source-derived GA standards or production-approved constants.
Capture the full policy, including derived-feature definitions, with each new
recording. Preserve legacy policy and evidence. Compare GPS-only and optional-
barometer modes separately; a missing barometer does not require terrain.

| Parameter | Initial candidate value / exact rule |
| --- | --- |
| Current observation | Fix age at receipt at most 5 s, allowing at most 1 s future-clock tolerance; invalid chronology resets candidates. Wall time is for observed dates; monotonic time governs runtime expiry. |
| Position quality | Finite horizontal accuracy in 0…25 m for detection. |
| Speed quality | Finite speed at least zero; finite speed accuracy in 0…3 m/s. These intervals are gates, not statistical guarantees. |
| Altitude quality | Finite GPS altitude and finite vertical accuracy greater than zero and at most 15 m. |
| Candidate continuity | At most 3 s between qualifying observations. Any invalid evidence, contradictory observation or larger gap resets the stop window; no tolerated missing span contributes duration. |
| Vertical feature window | Most recent 60 s; at least 30 usable observations spanning at least 45 s. Use one observation per one-second bin to prevent dense batches satisfying support counts. |
| Robust trend | Median of pair slopes separated by at least 10 s within the window; residuals about the median-intercept fitted line. Use median absolute residual as spread. Bounded bins keep work bounded. |
| Settled vertical evidence | Absolute GPS trend at most 0.5 m/s and median absolute residual at most 5 m. Neither feature independently proves ground contact. |
| Optional barometer | Use only observations no more than 5 s from the corresponding GPS time; same trend support window. If available with sufficient support, absolute trend must be at most 0.5 m/s for landing/stop; GPS/barometer trend disagreement greater than 0.75 m/s blocks confirmation. Unsupported barometer window counts as unavailable, not agreement. |
| Arrival sequence | Previously established airborne state, followed by at least 10 s of credible flight-like speed (speed minus reported accuracy at least 20 m/s), then a sustained deceleration into at least 30 s with speed plus reported accuracy at most 8 m/s and settled vertical evidence. The flight-like episode must precede the candidate by no more than 5 min; reset the approach candidate on contradictory climb. |
| Climb veto | Robust GPS or supported barometer trend at least 0.75 m/s sustained for 5 s cancels an arrival candidate. Either credible signal may veto; disagreement cannot count as ground evidence. |
| Stationary speed | Speed plus reported accuracy at most 1.5 m/s throughout the stop window, with supported settled vertical evidence. |
| Stationary position | Every accepted stop-window fix within 15 m of the first fix. Exceeding that radius restarts the window at a newly qualifying fix; do not slide the anchor to follow slow movement. |
| Ending duration | Strictly more than 120 s of continuous qualified stop following qualified landing evidence; confirm on a fresh qualifying sample, never solely on a timer tick. No accumulation across pauses. |
| Phase trend | Within established airborne context: climb/descent at signed trend magnitude at least 0.75 m/s for 10 s; Cruising at magnitude at most 0.3 m/s for 20 s. Retain the last phase through the deadband only while supporting observations remain fresh; insufficient support is Unknown. |
| Terrain | No actual terrain provider in the first implementation. An unavailable optional-evidence input cannot block otherwise qualified GPS-only evaluation. Real terrain integration requires a separately reviewed policy and dataset slice. |

Preserve existing preparation/takeoff and partial-start entry contracts initially,
and test them against pre-takeoff holding. Do not broaden GPS-only initial takeoff
recognition into a generic walking/driving detector. The arrival policy does not
read departure elevation, planned destination elevation or nearest-airport identity.

The sequence above is a candidate classifier, not proof of wheel contact. Slow
flight under extreme wind may overlap with apparently stationary device evidence.
Keep uncertain cases open, evaluate explicit headwind/slow-flight negatives, and
reject or tighten the candidate if it ends those flights. Optional terrain may
later improve discrimination but is not the remedy required for this delivery.
If the GPS-only candidate cannot meet the release gates, redesign it and return
for technical review rather than silently shipping weaker completion logic.

An arrival candidate is internal and does not display Landing until the qualified
physical transition. The 30 s sequence is evaluated causally using only observations
available at the decision time. Save the confirmation time and supporting interval;
leave estimated touchdown unavailable unless a separate tested estimator supports
it. Manual ending supplies confirmation time only. This avoids presenting timer
start or first slow fix as a precise touchdown estimate.

### Replay and release gates

Implement a deterministic replay harness using explicit observation and receipt
clocks, optional-sensor availability and the retained versioned policy. Produce an
aggregate report locally; private owner bundles are opt-in external inputs and
must not become committed fixtures. Commit synthetic fixtures and aggregate findings
only. Snapshot hashes and annotations identify the reviewed input versions.

| Gate | Proposed acceptance |
| --- | --- |
| Synthetic negative cases | Zero automatic completion before landing in pre-takeoff holding, slow/level airborne flight, strong-headwind, approach, go-around, low pass and touch-and-go fixtures. Include stale/invalid fixes and reordered batches. |
| Timing edges | Stop does not qualify at exactly 120 s; it can qualify on the next fresh valid sample beyond 120 s. Movement, quality failure, expiry or a greater-than-3-second gap resets it. Disjoint Masada pauses never sum to completion. |
| Device handling | Walking-like motion before completion can delay it but cannot establish takeoff; after closure no motion automatically reopens a Flight. Test pending-reminder motion and explicit manual confirmation separately. |
| Six owner traces | Replay every readable retained segment without padding gaps; compare current and candidate outputs. No first-approach closure on the owner-confirmed 23 November go-around. Higher-arrival-elevation cases must not be rejected solely because of departure elevation. Truncated stop windows are reported as insufficient evidence, not missed detections. |
| Persistence | Fail each completion/continuation durability step; after recovery observe one logical committed operation or a retryable uncommitted state. No duplicate confirmation, erased closure, fabricated route reaches or published undurable summary. |
| Held-out evaluation | Recommend at least 12 new whole flights, at least 6 airborne hours, at least 3 arrival airports and 2 device configurations, including GPS-only and barometer-supported observations. Keep tuning flights separate. Independently annotate landing and stopped intervals with uncertainty; record missing manoeuvre coverage explicitly. |
| Observed error targets | Zero observed pre-landing automatic completions in the declared evaluation set. At least 90% of adequately observed, independently annotated normal arrivals should qualify by 180 s after the start of the actual sustained stop, or the end of the annotated stop-start uncertainty range. Report counts, exclusions and per-mode results; insufficient samples do not establish a pass. |
| Missing coverage | Confirmed go-around replay is development evidence; add independent go-around/touch-and-go/low-pass and slow-flight negative evidence through safely obtained recordings or documented synthetic cases. Synthetic-only coverage stays explicitly limited. Owner reviews the final evidence and residual limits before automatic-ending release. |

These sample counts and targets are proposed engineering gates, not a claim of a
statistical safety guarantee. Report false endings per flight and airborne hour,
missed endings, latency distribution, evidence-mode coverage and Unknown duration.
Never claim a zero real-world failure rate from zero observed events. No additional
flight manoeuvres are being requested from the owner as part of this planning step.

### Delivery scope and approval boundary

Recommend approving the following together:

1. Existing engine ownership, pure detector/replay seam and quality-gated temporal
   candidate policy; new durable completion/continuation transactions and compatible
   versioned readers/export history.
2. Approved reminder, phase disclosure and completed summary, with existing cockpit
   and Charts preserved. No new settings, terrain downloads, airport geofencing or
   walking classifier. Stop duration remains internally tunable and captured in policy.
3. Mandatory calibration/evaluation gates before automatic-ending release. Experimental
   defaults may change during development with a recorded policy version and rerun
   evidence; a material change to state semantics, accepted risk or product behavior
   returns for owner agreement. Phase/manual-only work does not complete the requested
   feature while reliable automatic detection remains unverified.

Technical approval permits preparation of implementation tickets under the planning
workflow. It does not itself authorize source changes, test execution, publication,
commits, PRs or release. Ticket breakdown and implementation have their own gates.
Shared immutable product-spec publication linkage remains pending authorized Git
publication; the Figma design approval itself remains recorded.

## Technical approval and ticket checkpoint

John approved the technical direction on 2026-12-01 and requested tickets. The
[seven enriched drafts](../features/flight-completion-tickets/README.md) await
approval of slice granularity/dependencies before GitHub publication. Approval
does not declare candidate thresholds validated or authorize implementation.

## Ticket publication checkpoint — 2026-12-01

John approved the enriched seven-ticket breakdown and GitHub publication. The
[published index](../features/flight-completion-tickets/README.md) maps FC-T01–07
to issues #267–#273 and verified native blockers. Issue-hosted contract snapshots
are reachable; immutable source publication remains pending separate Git
authorization. Implementation and automatic-ending release are not approved.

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
