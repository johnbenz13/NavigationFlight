# Arrival experiment technical review and implementation handoff

## Follow-up review disposition — aircraft performance and diagnostic fixes

John challenged review finding R1's classification as a realistic light-aircraft
negative and requested fixes for R2/R3. R1 is withdrawn as a qualified blocking
finding: the probe specified 7 m/s groundspeed but no aircraft model/configuration,
mass, airspeed, density altitude or wind. It proves an observation-level ambiguity,
not representative Cessna/Piper performance or measured risk. Keep it as an
unqualified diagnostic; establish a documented aircraft/operating envelope before
using it as acceptance evidence. Existing approved realistic negatives remain.

Future airborne fixtures must state model/variant and source POH/performance data,
configuration/mass, airspeed type (IAS/CAS/TAS), altitude and wind vector separately
from the derived ground track. Stall performance cannot be compared directly with
GPS groundspeed. For example, the manufacturer publishes Skyhawk stall performance
in KCAS, not groundspeed ([Cessna performance](https://cessna.txtav.com/en/piston/cessna-skyhawk));
Piper's Archer LX brochure explicitly labels its published performance assumptions
([manufacturer brochure](https://www.piper.com/wp-content/uploads/2026/01/2026_Archer_LX_Brochure.pdf)).
These summaries do not replace the applicable aircraft's POH and do not establish
a universal detector threshold or a weather-frequency claim. No detector policy
was changed in response to R1.

R2 correction: shadow and legacy replay now retain expiry/interruption transition
events, including stop revocation and subsequent reacquisition. Shadow interruption
markers retain their actual correction events. Boundary transitions use the marker
wall date; legacy callback-free expiry uses an explicitly reconstructed expiry date.

R3 correction: Core Motion measurement uptime is captured alongside callback receipt
wall time/uptime before the additional actor hop. Measurement wall date is an estimate
mapped from those anchors, not the callback date relabelled as observation time.
The sidecar stores all three clocks in schema 2. Schema 1 remains readable and replay
explicitly discloses unavailable original barometer clocks. Delayed observations
remain stale under the existing association gate. Production landing policy and
recording-closure selection remain unchanged; no physical-device timing claim follows
from injected-clock tests.

## Latest owner-approved handoff — supersedes the earlier pause below

Target coding session: `01a2318a-785a-7883-bdc2-a9594caaaddc`.
After discussing this review, John agreed to proceed on two tracks and requested
a direct handoff to that original session. Treat the following as the latest scope:

1. Update the issue/clarification acceptance record: the synthetic constant-level
   45 m/s headwind case is no longer a blocking acceptance test. Retain its input,
   observed failure and observational ambiguity as a documented limitation/diagnostic;
   make the changed acceptance status explicit rather than silently hiding a failure.
   Replace blocking coverage with realistic, explicitly parameterized approaches,
   slow/headwind flight with altitude variation, prolonged low passes, go-arounds,
   touch-and-goes, short/resumed taxi stops and GPS faults. Realistic does not mean
   selecting only cases that pass; document why each case represents intended use.
   Other FC-010 requirements and independent production release gates remain in force.
2. Continue #267 on its existing branch/PR. Investigate conflicting equal timestamps,
   complete replay, improve the candidate and run the original remaining verification
   matrix. Use the six authorized originals and measured diagnostic evidence linked
   below. Distinct-time replay is a sensitivity probe, not a safe deduplication fix.
3. Prepare next-flight **shadow diagnostics**: evaluate the candidate without granting
   it recording-closure authority. Retain original fix timestamp, receipt wall clock,
   monotonic receipt time, observation sequence, state/transition/reset reason,
   support-window durations, sensor accuracy/association timestamps, capture gaps,
   segment identity and complete policy version/parameters. Keep storage bounded and
   avoid a durable event per sample when raw data and meaningful transitions suffice.
   Inspect existing capture/export paths first; reuse retained fields and version any
   added portable schema explicitly, preserving old-bundle compatibility.
4. Provide a way to gather several minutes of evidence after final parking without
   the shadow candidate ending its own capture. Diagnose current production closure
   truncation separately. Specify any opt-in capture extension, stop control, battery,
   privacy/recovery bounds and export behavior before changing capture lifetime;
   preserve pilot authority and avoid indefinite capture. The owner approved preparing
   this next-flight capability, not production activation of the replacement detector.
5. Provide a short post-flight annotation procedure: approximate landing/parking
   times, go-arounds/extended holds and device removal from aircraft, with uncertainty.
   Existing navigation actions remain distinct from physical-event ground truth.
   No extra in-flight interaction is required. Reserve future whole flights for
   independent evaluation rather than describing these six exposed inputs as held-out.

First deliverable: a reproducible candidate/replay comparison plus usable shadow
diagnostics and next-flight instructions. Preserve historical recordings and closure
outcomes. Update issue evidence/technical contracts with the explicit owner decision;
do not infer authority to merge, close, push or commit from this handoff request.

The remainder records earlier findings and suggested implementation order. Its
requirement to keep the extreme headwind assertions as blocking failures and its
statement that the owner acceptance decision is outstanding are superseded only
for that specific case by the approval above. Application code has not been changed
in this review session. The handoff/corpus/evidence changes are uncommitted in the
shared checkout; preserve them when resuming and do not reset the working tree.

Date: 2026-12-01. Issue [#267](https://github.com/johnbenz13/NavigationFlight/issues/267),
draft PR [#274](https://github.com/johnbenz13/NavigationFlight/pull/274), candidate
source `6205ff8`. This review adds owner-authorized development inputs and a path
for further investigation. It does not activate a policy, waive negative tests,
claim completed acceptance, or replace the approved product/technical contracts.

## Owner request and disposition

John questioned the practical relevance of the synthetic zero-groundspeed headwind
case for his Cessna operations, asked for the work necessary to give the implementing
agent a usable path forward, and supplied the six research bundles with an explicit
request to store and reference them. Their local use and repository storage are now
authorized. See the [corpus README](../evidence/issue-267/owner-bundles/README.md).

The failing synthetic case stipulates 45 m/s true airspeed and an eventual 45 m/s
headwind (about 87.5 kt). It is an extreme constructed observability case, not a
measured false landing, weather-frequency estimate or representative Cessna flight.
The research and six bundles establish no probability for it. The owner's concern
about operational relevance is valid input to evaluation; it is not evidence that
all airborne low-groundspeed cases can be discarded.

The clarification requires stopping **policy promotion** and returning to technical
review. It does not require abandoning diagnostic replay or further research. The
owner has now requested that work. Continue diagnosis, replay infrastructure and
explicitly versioned experiments. Keep production selection/closure unchanged.
Retain the failed case and its original expectations. A change to which airborne
failures are acceptable, or an operational-envelope exclusion used for release,
requires an explicit owner decision recorded against FC-010 and the clarification.
This document proposes no such exclusion.

## Reproduced headwind failure

The actual current candidate emits partial start at t=15 s, Landing at t=124 s,
and sustained stop at t=246 s. The focused Xcode test was rerun: one failed test,
two failed expectations. A separate RunCodeSnippet traced those exact transitions.
The positive arrival and negative headwind test share the same speed, position and
time generator, differing only in constant altitude (270 versus 500 m). There is
no approach/descent in either. The candidate intentionally has no absolute arrival
ground-elevation reference, so opposite expected decisions cannot be obtained from
these inputs using the implemented features.

Deceleration plus level altitude plus position dwell is supporting arrival evidence,
not independent contact evidence. More time alone cannot resolve identical observed
streams. This finding is narrower than saying useful GPS-only detection is impossible.
Representative performance requires realistic sequences and independent labels.

## Evidence to read first

- [Original experiment and historical verification ledger](FLIGHT-COMPLETION-ARRIVAL-EXPERIMENT.md).
- [Owner's deceleration clarification](FLIGHT-COMPLETION-DECELERATION-CLARIFICATION.md).
- [Original bundle manifest and authorization](../evidence/issue-267/owner-bundles/manifest.json).
- [Measured timestamp/segment inventory](../evidence/issue-267/owner-bundle-inventory.json).
- [New replay results](../evidence/issue-267/owner-bundle-replay.json) and
  [reproducible Xcode snippet](../evidence/issue-267/owner-bundle-replay-snippet.txt).
- [Approved research](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-PHASE-DETECTION-RESEARCH.md)
  and [technical contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md).

To reproduce the temporary diagnostic, pass the snippet text to Xcode's
`RunCodeSnippet`, using source-file context
`NavigationFlight/NavigationFlight/Domain/Recording/ArrivalDetectionExperiment.swift`
and a purpose describing the raw/distinct-time comparison. Update the two absolute
workspace paths at its top if the checkout moves. It compiles against the actual
app candidate and FlightEvidenceCore codec; it does not copy the algorithm into
another implementation. Its output JSON overwrites only the derived report.
The permanent command-line replay entry point remains implementation work.

## Real-data findings and replay interpretation

The six originals match all prior research hashes. All contain equal-timestamp
observations, usually with different GPS fields. Counts of extra equal-time samples
are 44, 41, 21, 31, 28 and 967 in catalog order. They are not generally identical
duplicates. Their origin is unresolved; do not attribute them to codec rounding,
sensor callbacks or capture bugs without tracing the export/capture path.

The current candidate's chronology rejection clears high-speed/deceleration history,
trend support and landing/stop timers. Thus a conflicting equal-time pair can erase
arrival context even when the next observation is fresh. A strictly positive stop
timer alone does not repair lost landing evidence. Investigate this as a separate
problem from the headwind ambiguity.

The retained replay compares raw observations with a **diagnostic counterfactual**
that keeps the first sample of an equal-timestamp group. That counterfactual may
discard conflicting measurements and is not a production fix. Original samples
remain untouched. Results report transitions, segment identities, terminal state
and reason counts. Read all reconstruction limits in the JSON before interpreting
them: actual receipt clocks are absent, barometer association time is assumed,
and this temporary harness restarts the detector at segment changes, losing prior
airborne context. In particular, a missing detection in the 934-segment recording
is not a validated classifier miss. No samples are invented beyond capture end.

The schema-validating replay ran all six files in three modes (18 combinations).
The following summary uses Israel local time, UTC+02:00. Times are detector
confirmation times, not estimated touchdown or independently validated labels.

| Flight | Raw GPS replay | Distinct-time GPS sensitivity replay |
| --- | --- | --- |
| Rosh Pina arrival, 16 Nov | No Landing/stop | Landing 15:04:58; stop 15:12:03. |
| Rosh Pina arrival, 23 Nov | No Landing/stop | Landing 15:10:47; stop 15:15:47, revoked 15:17:59. |
| Masada arrival, 17 Nov | Landing 13:19:41; no stop | Same Landing; no stop. |
| Herzliya arrival, 16 Nov | No Landing/stop | Landing 16:13:21; no stop despite the previously described 191 s low-speed tail. |
| Herzliya arrival, 23 Nov | No Landing/stop | Landing 16:27:09; no stop before truncation. |
| Masada return, 17 Nov | No Landing/stop; segment limitations apply | Landing 16:21:45; stops 16:25:29 and 16:27:59, revoked at 16:25:35 and 16:32:32; segment limitations apply. |

Distinct-time replay with the recorded barometer where present produced the same
arrival/stop transitions except the Masada-return Landing was two seconds later.
The two GPS-only return files have no barometer, so their two distinct-time modes
are identical inputs. This is sensitivity evidence that chronology resets matter,
not permission to drop conflicting observations. The missing 16 November return
stop and later stop revocations require explanation against speed uncertainty,
fixed-anchor dwell, vertical trend and actual position changes. The descriptive
low-speed-tail query is not sufficient to predict qualification under this policy.

The confirmed 23 November go-around is directly visible in the originals: local
minute medians are 409 ft/65.7 kt at 16:22, 802 ft/71.7 kt at 16:23 and
834 ft/82.9 kt at 16:24, then 174 ft/62.4 kt at 16:25. Minute summaries locate
the manoeuvre broadly; they do not supply exact touchdown or go-around boundaries.
Passing this regression requires preserving the approach, renewed climb and later
arrival in one Flight. Detecting no arrivals anywhere is not sufficient evidence
of successful go-around handling.

## Ordered implementation work

1. **Deliver a trustworthy replay seam first.** Decode with DiagnosticBundleCodec,
   retain segment and source-order identities, distinguish stored historical events,
   retained production baseline and each named candidate. Report unavailable stored
   policy rather than claiming current production defaults were historical fact.
   Explicitly flag reconstructed observation/receipt clocks, absent sensor association
   timestamps, time conflicts, Unknown intervals and truncated tails. Boundary handling
   must invalidate candidate duration without inventing observations or erasing known
   airborne history. Completion: one repeatable command over the manifest, with
   deterministic per-flight/per-mode transitions and rejection explanations.
2. **Resolve the equal-time evidence contract.** Trace capture, storage, mapping and
   export. Test identical retransmission separately from conflicting equal-time fixes,
   reordering, stale delivery and a real gap. Under the current contract rejected data
   never advances a timer. If a revised policy can ignore a harmless retransmission
   without losing earlier valid history, document the exact equivalence/clock rule and
   reconcile it with the approved reset clarification before promotion. A conflicting
   pair must remain explicit; choosing its convenient sample is not validation.
   Completion: tests at the real observation seam and raw replay explain each case.
3. **Build realistic positive arrival fixtures from this corpus.** Preserve descent,
   speed reduction, rollout/taxi, short pauses and final dwell; keep original readings
   immutable and uncertain labels explicit. Pair the same relative arrival sequence
   with higher/lower departure contexts. Include capture beginning airborne and a
   capture beginning too late to establish an arrival. Completion: useful positives
   and known negatives run through the same observation/time seam; no constant-level
   deceleration fixture is treated as proof of touchdown.
4. **Evaluate a new named sequence policy.** A bounded recent descent/approach history
   followed by deceleration, settled vertical trend and low motion is a candidate
   worth testing against these arrivals. Define support, uncertainty, temporal order,
   lookback, cancellation and partial-start behavior before coding. This is a research
   direction, not a selected threshold set or proof of ground contact. Inspect whether
   continuously re-demanding the high-speed window during the 30 s confirmation loses
   a valid sequence; any retained arrival episode needs bounded age and explicit vetoes.
   Keep original policies available for comparison. Completion: measured replay and
   boundary tests explain the effect of each added rule, not just aggregate passes.
5. **Try to falsify the revised policy.** Keep the level headwind counterexample; add
   descending headwind to low groundspeed, prolonged low pass, slow level flight,
   confirmed real go-around, touch-and-go, stop-and-go, short pauses, renewed taxi,
   noise and sustained sensor faults. A preceding descent is not contact proof either.
   Compare GPS-only and optional barometer modes, with unavailable/conflicting optional
   evidence. Completion: failed negatives remain visible and unpromoted; ambiguity
   retains uncertainty/manual confirmation. Do not introduce mandatory terrain or
   silently weaken the confirmed Landing state to make a test green.
6. **Evaluate stop separately and finish the original ticket matrix.** Strictly more
   than 120 s of continuous qualified stop; exact boundary rejected; separate pauses
   never sum; movement/gaps/expiry revoke current authority. Two truncated tails cannot
   establish this result. Complete remaining replay/codec checks, relevant Swift Testing
   and application build. Report development recall, false transitions, delays and
   Unknown time separately; preserve the six flights as exposed development data and
   obtain independent held-out evidence for release. Production promotion stays gated
   by #273, owner acceptance and the original acceptance criteria.

## Decisions and delivery still outstanding

No revised algorithm has been accepted or production code changed by this review.
The operational-envelope/risk decision remains open: specify supported operations
and measurable false-ending/delay targets if proposing to exclude an extreme case.
Aircraft type or planned speed alone is not a measured wind/airspeed input.
An implementing agent may continue useful experimental work without asserting a
zero-error guarantee or demanding universal distinguishability from phone sensors.

The owner requested repository storage, not a push or public issue comment. These
files and the handoff are local changes pending normal delivery instructions.

Validation for this review: all six bundles decoded and validated with the actual
DiagnosticBundleCodec; all 18 replay combinations completed; SHA-256 and byte counts
match the manifest; replay reason counts plus explicitly skipped equal-time samples
account for every input observation. Local Markdown links and Git whitespace checks
passed. Application source, policy defaults and test files were unchanged, so no
additional application build or broad test run was performed for the documentation
and evidence additions. The snippet's contextual compilation succeeded.
