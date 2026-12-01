# FC-T01 — arrival experiment

Issue: [#267](https://github.com/johnbenz13/NavigationFlight/issues/267).
Authority: [approved technical contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md),
[product](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md),
and [owner clarification](FLIGHT-COMPLETION-DECELERATION-CLARIFICATION.md).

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
| Required scenarios | Synthetic high/low arrivals, partial start, holding, slow/headwind, low pass, go-around, touch-and-go, resumed movement | **Failed:** sustained headwind emits Landing and stop. Partial-start arrival, holding and a slow-flight negative pass. Full high/low departure pairing and remaining manoeuvres unverified; stopped at policy gate. |
| Clocks and stop continuity | Invalid/stale/duplicate/reordered input resets; exact 120 s rejected; disjoint pauses never add | Partial: normal-arrival stop-boundary and callback-free expiry tests pass. Chronology, gap, separate-stop and deceleration-boundary matrix unverified. |
| Evidence modes | GPS-only; conflicting supported barometer blocks; no departure-altitude comparison | GPS-only positive and conflicting barometer tests pass. Arrival code does not read departure altitude. Full mode/terrain matrix unverified. |
| Replay explanations | Original candidate retained separately; report transitions, rejection, Unknown, segment/gap identity and truncation | Incomplete: named policy values round-trip. No local replay entry point, segment/gap reporting or codec integration delivered. |
| Owner bundles | Only explicit opt-in external paths, no raw tracks or invented tails | Unverified: no external paths opted in for this implementation. No private bundles read or committed. Confirmed real go-around not replayed. |
| Validation and delivery | Focused tests, app build, domain/delivery notes, diff check, commit/PR, issue evidence | Build passes; focused policy suite has one failed acceptance test. Draft checkpoint for technical review, not issue completion. |

## Verification ledger

Baseline: synchronized `main` at `e5baf3d`; branch
`feature/departure-independent-landing-detector`. Approved planning documents are
published on a separate branch at `8975c183`; they are read as immutable authority,
not claimed to be present on main. This document records this slice's delivery
status without importing unrelated planning assets. No UI, Figma, simulator
interaction, Dynamic Type or screen-reader gate applies to this nonvisual slice.

All Swift results below cover the initial source/test contents in this checkpoint;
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

The policy emits both `.landingDetected` and `.sustainedStopDetected` in this
airborne negative. Both original assertions remain failing, without suppression,
disabled traits or weaker expectations. The positive arrival uses the same speed,
position and timing generator at a different constant altitude. This isolates a
policy ambiguity rather than a launch or fixture failure: a level airborne
deceleration into a sufficiently strong headwind can supply the same observations
as a rollout and stop. The experiment has no independent ground-contact signal.
This is a constructed adverse case, not a claim about wind frequency, recorded
flight performance or a measured real-world false-completion rate.

**Promotion stopped.** The owner clarification requires technical review when any
required negative qualifies as Landing/ending. Further threshold tuning, full
replay implementation, remaining boundary/manoeuvre coverage and owner-bundle
evaluation are paused at that gate; they are not accepted deferrals or completed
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
