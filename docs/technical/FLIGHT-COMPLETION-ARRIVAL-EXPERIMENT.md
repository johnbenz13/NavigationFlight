# FC-T01 — arrival experiment

Current validation scope: apply the [required preflight](../agents/validation-scope.md#required-preflight)
and dated AGENTS.md owner decisions before using the requirements below.
Historical Larger Text and new screen-reader audit requirements are superseded/
deferred unless explicitly authorized under that policy. Preserve approvals and
evidence, existing scaling/labels, and all in-scope parts of mixed criteria:
default-size behavior, legibility, contrast, touch targets and relevant Reduce Motion.

Review follow-up: see the [latest review disposition](FLIGHT-COMPLETION-ARRIVAL-REVIEW.md#follow-up-review-disposition--aircraft-performance-and-diagnostic-fixes).
R1's operating realism is unestablished; no new landing-policy requirement is
introduced from that probe. R2/R3 fixes preserve replayed stop revocations and
original barometer/receipt clocks. New shadow files use schema 2; schema 1 remains
readable with explicit missing-clock provenance. Earlier committed source hashes,
test counts and schema-1 reports below describe their original revisions, not these
follow-up source changes.

Follow-up verification: [R2/R3 evidence ledger](../evidence/issue-267/review-r2-r3-verification.json)
identifies the changed source hashes and retained logs. The expiry/interruption
regression first failed both parameter cases; after correction, 69 distinct focused
application checks and 12 portable codec checks passed. The final replay subset
was rerun (11 overlapping checks, not additional unique coverage) after adding
legacy boundary-segment fallback. Final application build passed. The CLI expiry
reproducer now includes the missing correction, and all 48 owner-bundle combinations
were replayed from the follow-up source. These checks do not establish physical-device
background timing or independent flight accuracy. John subsequently authorized
committing and pushing these verified follow-up fixes to the existing PR branch.

Follow-up (2026-12-01): the owner supplied and authorized repository storage of
all six original research bundles and requested a concrete path for the coding
agent. Read the [technical review and implementation handoff](FLIGHT-COMPLETION-ARRIVAL-REVIEW.md)
and its new replay evidence before resuming work. The ledger below describes the
original checkpoint; its statements that owner inputs were unavailable and replay
work was paused are historical. Policy promotion and production activation remain
blocked; diagnostic replay and further investigation have now resumed.

Issue: [#267](https://github.com/johnbenz13/NavigationFlight/issues/267).
Authority: [approved technical contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md),
[product](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md),
and [owner clarification](FLIGHT-COMPLETION-DECELERATION-CLARIFICATION.md).

## Delivery authorization update

After the local continuation report, John explicitly authorized committing,
pushing and posting a handoff so an external agent can review the commit and
evidence on draft PR #274. Earlier uncommitted/unpushed descriptions below record
the verification checkpoint and its permissions at that time. This authorization
does not grant production activation, merge, issue closure or human acceptance.
All source and original-bundle hashes were rechecked before committing; no source
changed semantically after the retained validation. Final staging removed extra
EOF blank lines in the two extracted value types and reused the existing
`.gitattributes` convention for exact patch evidence. Existing passing checks
remain applicable; final replay was regenerated with the whitespace-only edits.

## Current implementation contract — sequence-3 and bounded shadow

Owner authority: the latest handoff in [arrival review](FLIGHT-COMPLETION-ARRIVAL-REVIEW.md).
Earlier pause/results below are historical. The extreme constant-altitude wind case
is a retained diagnostic limitation, not blocking acceptance. Realistic negatives
remain blocking. Production candidate activation is not authorized; commit/push
authorization is recorded separately above.

Before implementation, the new named `arrival-v2-sequence-2` policy is specified:

- Preserve legacy policies for comparison. Require an established airborne context,
  a supported recent GPS descent (trend at most -0.75 m/s for at least 10 s,
  including at least 20 m of observed altitude decrease), then deceleration and
  settled low-speed evidence. Descent evidence expires after 180 s. Credible climb
  at least 0.75 m/s for 5 s cancels it; flight-like renewed speed cancels pending
  landing/stop. Renewed flight speed after any accepted low-motion observation
  also invalidates old descent context, before waiting for trend support to rebuild.
  Descent is supporting evidence, never a contact assertion.
- Retain a completed high-speed episode (at least 10 s, speed lower bounds at least
  20 m/s) as bounded historical evidence. Compare its conservative median lower
  speed with a new 10 s low-speed window; minimum drop 12 m/s, maximum midpoint
  interval 120 s. Once deceleration qualifies, its episode is valid for 120 s;
  low-speed/settled confirmation still requires a separate continuous 30 s.
- Invalid/conflicting/reordered/stale observations and boundaries reset *all pending
  durations*, trend/deceleration windows and current stop authority. They add no
  support. Historical airborne, completed high-speed and descent episodes remain
  facts, with their original expiry deadlines; a new low-speed/trend window must
  be independently re-established. Explicit climb/motion vetoes can invalidate
  them. This versioned distinction reconciles the old broad reset rule with the
  owner-requested preservation of historical airborne context. No first/last fix
  is selected from a conflicting group. Identical retransmission is also rejected
  and resets pending support under the conservative contract.
- Exact >120 s stationary stop remains: fixed 15 m anchor, speed upper bound at
  most 1.5 m/s, settled GPS and supported optional barometer. Movement, quality
  failure, gaps and freshness expiry revoke current eligibility. Separate pauses
  never accumulate. No callback-free tick can confirm stop.
- Optional terrain remains unavailable in all live/legacy input adapters. In the
  pure synthetic seam, a finite compatible lower clearance bound of at least
  **150 m** vetoes current landing/stop support. This named experimental field is
  not calibrated. Incompatible/negative/nonfinite bounds are unusable, never zero
  elevation; low clearance cannot establish contact. No provider is introduced.
  Older experimental sidecars without this optional policy field retain its
  absence explicitly; replay does not invent an available terrain observation.

Prospective precise-clock regression: sequence-2's closed 10 s window combined
`age <= 10` with `span >= 10`, requiring exact endpoint alignment. Retain it as a
comparison, not live shadow selection. Before implementing **arrival-v2-sequence-3**,
specify `windowBoundaryAllowanceSeconds = 3`: include the nearest accepted point
at or before the ten-second boundary, only if at most 3 s older, plus all newer
points. Actual span must still be at least 10 s and both speed windows need at
least 10 observations. Actual high/low midpoint ordering, reduction and 120 s
maximum interval remain. Barometer support in version 3 uses actual sensor dates
and one point per sensor-time bin, never repeated GPS associations to inflate
support count; unsupported sparse sensors remain unavailable, not agreement.
No sample is invented or shifted. New sidecars capture
this optional field; absent means the older exact-window rule. Version 3 is the
next-flight shadow candidate; version 2 remains in every legacy comparison.

Next-flight capture contract (specified before changing capture lifetime):

- Development-only native diagnostics, explicit opt-in per loaded Flight, off by
  default. Shadow has its own read-only subscription and candidate; it cannot
  issue engine commands, write historical events, close or reopen recordings.
- Production recording/closure is unchanged. Its automatic closure may end its
  own capture; the opted-in sidecar continues for up to **10 minutes after that
  closure**, allowing several minutes after parking. Absolute session maximum
  **4 hours**, at most **30,000 observations / 32 MiB per file**. Stop when any
  bound is reached. Never stop from a shadow Landing/stop transition.
- Native **Stop shadow capture** control works even after production closure.
  Manual End Recording, Flight replacement/disarm, consent withdrawal or process
  teardown stops shadow immediately. No extra in-flight action is required.
- Precise track is private local evidence. Sidecar in app Documents, excluded from
  backup; no network/upload. Explicit file sharing only. Flush at most every 5 s
  and on meaningful transitions/stop; limit to 3 recent sessions. Interrupted
  sessions retain complete NDJSON rows and are not resumed/rearmed at relaunch.
  Loss of callbacks is recorded by freshness ticks; no invented observations.
- Portable sidecar schema **1**, independently versioned from `.nflightbundle` v1.
  Header stores full policy. Each raw observation stores original observed date
  as numeric seconds, receipt wall/monotonic clocks, sequence, segment, accuracy,
  sensor value/association timestamps. Meaningful transition/reset/availability
  rows carry state/reason/window durations; repeat per-sample durable state events
  are avoided. Replay explicitly supports legacy reconstructed clocks and exact
  live-shadow clocks. Export includes the sidecar separately from historical
  production bundle; no reinterpretation of closed outcomes.

## Policy specified before implementation

`arrival-v2-candidate-1-deceleration-1` preserves the original experimental arrival
parameters and adds the following reproducible deceleration test. Keep
`arrival-v2-candidate-1` available as the original comparison, without silently
assigning it the new rule. Neither is the production policy.

Use one accepted observation per one-second bin. Compare two nonoverlapping,
ordered windows, each spanning at least 10 s with at least 10 observations.
Every high-window speed lower bound (`speed - accuracy`) must be at least
20 m/s. Every low-window upper bound (`speed + accuracy`) must be at most
8 m/s. The high window must finish before the low window starts. Between their
midpoints require at least 10 s and at most 120 s. Require a conservative median
speed reduction of at least 12 m/s: median high lower bound minus median low
upper bound. These accuracy intervals are engineering gates, not confidence bounds.
The windows suppress individual spikes and jitter; this rule does not require
each intermediate speed to decrease monotonically. No displacement gate is used
for deceleration; the separate fixed-anchor 15 m stationary-position gate remains.

Gaps greater than 3 s, invalid/duplicate/reordered observations, clock regressions,
stale evidence and freshness expiry clear the deceleration windows and pending
landing/stop durations. Sustained credible climb invalidates the arrival sequence.
The high-speed episode remains subject to the original maximum age of 5 minutes.
The deceleration history is bounded to 120 s plus both windows. The full named
policy is Codable for reproducible evaluation, including the derived-feature rules.

Deceleration supports the original 30 s low-speed/settled-trend landing sequence;
it cannot independently emit Landing. Stop requires a separate strictly greater
than 120 s stationary interval after landing. No departure elevation participates.
GPS-only remains allowed and optional supported barometer disagreement vetoes.
No terrain provider, walking classifier or production activation is introduced.

## Acceptance matrix

| Criterion | Observable result / fixture | Result / verification |
| --- | --- | --- |
| Required scenarios | Departure elevations 30/270/-350 m, partial/late start, realistic approaches, slow/headwind with altitude variation, low passes, go-arounds/touch-and-goes, later arrival | **Objective checks passed:** `ArrivalSequenceTests`, including sustained realistic negatives and both 5/25 s touch-and-go holds. No required negative emitted landing/stop. The sole excluded extreme case remains an explicit original-policy failure characterization, not a passing discrimination claim. |
| Clocks and stop continuity | Exact 120 s rejected; >120 s required; separate pauses, movement, fixed-anchor departure, gaps, stale/invalid/reordered/conflicting/identical retransmissions | **Passed:** sequence/boundary, replay and shadow suites. Rejected input adds no support; historical episodes retain their original expiry. Future-dated rejection cannot poison the accepted clock. No arbitrary first-per-time repair. |
| Evidence modes | GPS-only, actual-time optional barometer, unavailable/incompatible/compatible terrain seam, departure independence | **Passed synthetic checks:** supported barometer disagreement vetoes; sparse barometer remains unavailable. Terrain adapters remain unavailable; pure seam high-clearance veto tested, uncalibrated. No terrain provider or mandatory sensor added. |
| Replay explanations | Historical facts, retained baseline/default labeling, four named candidates, source/segment identity, resets, Unknown, truncation | **Delivered:** shared-source CLI, real codec and deterministic tests; 48 raw combinations across six originals. Reconstructed legacy clocks and assumed sensor association are explicit. No segment restart or invented tail. Results are development diagnostics, not accuracy. |
| Owner recordings | Hash-preserved authorized originals, confirmed real go-around, short tails and degraded capture | **Replayed:** 31,974 observations per candidate/mode across the six files. Sequence-3 raw GPS: six Landing outputs, two sustained-stop outputs; no Landing on the confirmed first approach. Two short tails cannot prove >120 s. See explained results below. |
| Next-flight shadow and procedure | Explicit opt-in, stop, bounds, portable export, raw clocks/identity, post-parking tail and annotations | **Implemented/tested:** independent read-only subscription, off by default; 4 h / 30,000 observations / 32 MiB, three files, ten-minute post-production-close extension. Stop/replacement/stale callback ownership tests pass. [Procedure](FLIGHT-COMPLETION-NEXT-FLIGHT.md). Physical-device background, battery and recovery under real suspension remain unmeasured. |
| Native diagnostics usability | Default text size; iPhone Pro portrait and iPad portrait/landscape; start/stop/share | **Three UI tests passed; nine rendered images inspected.** Native development utility, no Figma-match claim; no cockpit interaction changed. See retained evidence manifests below. Human usability/acceptance remains pending. |
| Delivery/release | Code/tests/build, domain notes, issue evidence, owner review; separate production activation | **Ready for technical review**, not issue completion. The owner subsequently authorized commit/push to draft PR #274 and an external-agent review handoff. Held-out whole flights, calibrated release targets and owner acceptance/#273 remain unresolved. |

## Verification ledger

### Current continuation — 2026-12-01

Reviewed baseline `6205ff88dbfcf41897823da88010ce3174fae501`, existing feature branch;
owner-staged review evidence preserved. [Machine-readable verification summaries](../evidence/issue-267/continuation-verification.json)
retain exact logs/result paths. [Source hashes](../evidence/issue-267/continuation-source-sha256.json)
identify the uncommitted implementation and tests; the replay also embeds its own
compiled-source hashes. Passing checks are reused for unchanged behavior.
The [aggregate acceptance/evidence update](https://github.com/johnbenz13/NavigationFlight/issues/267#issuecomment-7325698017)
is posted on #267; its issue body now records the explicit owner decision and
storage authorization. No raw bundles were attached or independently published.

| Check | Result / evidence |
| --- | --- |
| Stable relevant application suites | **144 passed**, no failures/skips; twelve detector, sequence, replay, shadow, engine/coordinator, location, disk, diagnostic export, GPX and summary suites, 22:12 +02:00. |
| Final asynchronous ownership guards | **21 passed**, shadow/coordinator suites, 22:16 +02:00. Stale old-Flight stop/closure cannot truncate a replacement capture. |
| Portable schema/codec tests | **11 passed**, including original timestamps, malformed rows, unknown versions, missing clocks and unrepresentable monotonic values; `/tmp/flight-evidence-core-267-complete-tests.log`. |
| Final application build | **Passed**, 23:01 +02:00, no errors. Latest finite-trend/clock guards compiled; corpus replay exercises the exact detector source. |
| Native utility UI | **3 passed**, no reruns: iPhone Pro portrait, iPad portrait and landscape. Start, stop and native share verified. [Phone](../evidence/issue-267/shadow-phone/manifest.json), [iPad portrait](../evidence/issue-267/shadow-ipad-portrait/manifest.json), [iPad landscape](../evidence/issue-267/shadow-ipad-landscape/manifest.json). All nine screenshots inspected at default text size. |
| Owner replay | [Final sequence-3 comparison](../evidence/issue-267/candidate-sequence3-replay.json): six originals, four policies, two evidence modes, 48 runs. SHA-256/size verified before decode; all source rows retained. No tails padded. Earlier sequence-2 and owner sensitivity reports retained separately. |
| Prospective sidecar replay | [Synthetic sidecar](../evidence/issue-267/shadow-synthetic.arrivalshadow) / [result](../evidence/issue-267/shadow-synthetic-replay.json): three complete rows, no torn tail; old optional policy fields remain absent. This is codec/CLI evidence, not a real flight. |
| Documentation/whitespace | Local file links/referenced paths reviewed; `git diff --check` and cached check passed. |

Timestamp diagnosis: CoreLocation's original fix date is preserved through capture.
The existing recording encoder's `.iso8601` date strategy serializes subsecond dates
at whole-second precision: an executed Swift reproduction encoded 100.1 and 100.9 s
as the same date and decoded both as 100.0 s. The diagnostic bundle codec can retain
fractions, so it cannot restore precision already lost on disk. This proves a
coalescing mechanism, **not** that every historical conflict originated there.
New track payload 3 retains an additional exact numeric fix date; the date strategy
and old checksum rules stay unchanged. Version-2 disk compatibility and exact-date
round-trip tests pass. New payloads require the current reader; older readers are
not promised forward compatibility. The portable normal-bundle schema remains 1.

Realistic fixtures use smooth, explicitly parameterized motion: a 300 m approach
descent at 2.5 m/s, late approach speed 35→25 m/s, ground rollout 25→5 m/s over
20 s, taxi and final parking; departure context varies independently. Negatives
include 7 m/s headwind groundspeed with altitude variation, a descending headwind
case, a 15 m/s prolonged low pass and noisy level flight. Acceleration/climb revoke
the first approach before later landing is allowed. Boundary tests cover exact
speed uncertainty, window support, midpoint interval and reduction inequalities.
They constrain this experimental rule; they do not establish physical contact.

Final sequence-3 raw-GPS outputs (UTC; owner annotations are approximate):

| Development flight | Landing output | Sustained-stop result / explanation |
| --- | --- | --- |
| Herzliya → Rosh Pina, 16 Nov | 13:04:58 | 13:12:03; maximum qualified stop 237 s. Confirmation is late relative to approximate parking. |
| Herzliya → Rosh Pina, 23 Nov | 13:11:22 | 13:15:45; later revoked at 13:17:39. Maximum qualified stop 235 s. |
| Herzliya → Masada, 17 Nov | 11:19:41 | None; only 57 s maximum qualified tail. Separate pauses never sum. |
| Rosh Pina → Herzliya, 16 Nov | 14:13:30 | None; maximum continuous support 51 s, terminal 28 s. See speed/reset diagnosis below. |
| Rosh Pina → Herzliya, 23 Nov | 14:27:59 | None; maximum/terminal support 10 s. No Landing on the owner-confirmed first go-around approach. |
| Masada → Herzliya, 17 Nov | 14:21:38 | None; maximum support 80 s, terminal zero. Heavily segmented/degraded later capture and possible device carriage cannot be interpreted as aircraft ground truth. |

The 16 Nov return's descriptive ~191 s tail contains 25 observations whose
speed-plus-accuracy exceeds 1.5 m/s (range 1.05–2.23). These failures and the
16:16:27 local conflicting timestamp reset support; the latter also requires
rebuilding the 45 s vertical trend. Position offsets remain about 6.3 m or less,
GPS residuals about 1 m or less: position dwell is not the cause of that miss.
Longest qualified interval is 51 s, not the descriptive tail length.

Raw-GPS Unknown durations are respectively 2358, 2109, 1470, 1517, 1442 and
141912 s. They include gaps, unsupported windows and later/nonflight intervals;
the last is dominated by degraded segmented capture, not measured airborne time.
Legacy barometer association is assumed, not measured (Masada return Landing is
about three seconds later in that mode). Neither 6/6 Landing outputs nor 2/6 stops
is an accuracy estimate. Stop delay/release targets are **not proven** by these
data; the Rosh Pina confirmations appear late. Exposed flights cannot be reused as
independent evaluation. Future whole flights and technical/owner review remain.

Avoidable work: one gap fixture initially asserted that a fresh post-gap raw fix
was unavailable; corrected it to require available raw GPS but unavailable trend
and zero pending support. Realism corrections replaced abrupt synthetic motion
before final sequence verification. An earlier 136-test broad pass preceded final
refinements; the final 144-test run repeated some unchanged coverage. UI tests were
not rerun: incomplete copied xcresults/cache-permission export failures were
diagnosed and original result bundles reused. CLI compilation uses an isolated
writable module cache after the initial default-cache permission failure.

Approximate continuation effort: investigation/contracts 20 min; implementation
and focused iteration 60 min; builds/tests/replay/UI inspection 30 min; retained
evidence/documentation/issue handoff 20 min. These are estimates, including the
avoidable reruns above, excluding owner waiting time. No commit/push is included.

### Original checkpoint — retained historical evidence

Baseline: synchronized `main` at `e5baf3d`; branch
`feature/departure-independent-landing-detector`. Approved planning documents are
published on a separate branch at `8975c183`; they are read as immutable authority,
not claimed to be present on main. This document records this slice's delivery
status without importing unrelated planning assets. No UI, Figma, simulator
interaction, Dynamic Type or screen-reader gate applies to this nonvisual slice.

All Swift results below cover only the initial source/test contents in that checkpoint;
subsequent edits only add evidence and documentation. There were no algorithm or
test edits after the failed gate. Original Xcode artifacts are retained locally
under `/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/8AE5800D-9CD3-4659-9B6E-4E551E840372/`.

| Check | Fixture / device | Result / retained artifact |
| --- | --- | --- |
| Live source diagnostics | New experiment file | No issues. New test-file live lookup returned SourceEditor error 5; compilation was subsequently verified by tests/build. |
| Initial test launch, 14:34:18 +02:00 | Generic Any iOS Device | Tooling/setup failure: all 7 not run. Incorrect destination-switch argument was corrected to `displayTitle`; selected AP01-iPhone-16-Pro before retry. No assertions ran. |
| Policy tests, 14:34:28 +02:00 | AP01-iPhone-16-Pro, iOS 27.2; injected clocks; no private data | **6 passed, 1 failed**, 2 failed expectations, no skips/expected failures. [Retained summary](../evidence/issue-267/initial-policy-test-results.json). Original bundle: `RunSomeTests/Test-NavigationFlight-2026.12.01_14-34-28-+0200.xcresult`; console: `RunSomeTests/test-console-log-2026-12-01T14-34-28+02-00.txt`. |
| Application build, 14:35:26 +02:00 | NavigationFlight / AP01-iPhone-16-Pro | Passed, 1.744 s; `BuildProject/BuildProject-Log-20261201-143526.txt`. |
| Production detector regressions, 14:36:01 +02:00 | Same simulator, unchanged production policy | **11 passed**, no failures/skips. [Retained summary](../evidence/issue-267/production-detector-regression-results.json). Original bundle: `RunSomeTests/Test-NavigationFlight-2026.12.01_14-36-01-+0200.xcresult`. |
| Documentation links and whitespace | This checkpoint | Local links checked; `git diff --check` and `git diff --cached --check` passed. |

Approximate active effort, including the preceding readiness turn: requirements
and exploration 7 min; experimental implementation 7 min; verification/tool
setup 4 min; evidence and delivery 3 min. Owner-wait time excluded. One avoidable
test launch ran zero tests because the destination was generic; the subsequent
run used the simulator. No completed test was rerun, and no broad suite or private
replay was run after the failed gate. A live test-file diagnostic lookup failed;
test compilation and the app build supplied compiler validation instead.

### Counterexample and technical review gate

`increasingHeadwindMustNotLand()` uses one GPS observation per second for
400 s after t=0. True airspeed is stipulated as 45 m/s; headwind starts at
10 m/s, then increases to 45 m/s over t=61...90. GPS speed therefore decreases
from 35 m/s to zero. Position integrates that speed (including the deceleration),
then remains stationary. GPS altitude stays 500 m, horizontal accuracy 3 m,
vertical accuracy 5 m and speed accuracy 0.2 m/s. Receipt and observation dates
agree; no evidence is stale, invalid or gapped. Barometer and terrain are absent,
as permitted for GPS-only operation.

The original policy emitted both `.landingDetected` and `.sustainedStopDetected` in this
airborne negative. Both original assertions failed in the retained initial result.
The current explicit characterization test asserts that original failure, under
the owner's sole nonblocking exclusion above. The positive arrival used the same speed,
position and timing generator at a different constant altitude. This isolates a
policy ambiguity rather than a launch or fixture failure: a level airborne
deceleration into a sufficiently strong headwind can supply the same observations
as a rollout and stop. The experiment has no independent ground-contact signal.
This is a constructed adverse case, not a claim about wind frequency, recorded
flight performance or a measured real-world false-completion rate.

**Historical pause, superseded only for this extreme case by the owner handoff.** The owner clarification requires technical review when any
required negative qualifies as Landing/ending. Further threshold tuning, full
replay implementation, remaining boundary/manoeuvre coverage and owner-bundle
evaluation were paused at that gate; they were not accepted deferrals or completed
criteria. The source is an opt-in incomplete experiment with no engine call site,
no recording mutation and no production-default change. It is not an approved
replacement detector or a completed #267 implementation. There is no source or
domain contract claiming delivery of reliable landing detection. Production
activation remains gated by #273 and owner release acceptance.

Technical review must determine how to proceed with the demonstrated GPS-only
ambiguity under FC-010. Choosing a different numerical deceleration threshold does
not by itself establish discrimination when the observation streams coincide.
No mandatory sensor, terrain dependency, parking/walking claim, invented touchdown
time or semantic weakening has been introduced to hide the counterexample.
