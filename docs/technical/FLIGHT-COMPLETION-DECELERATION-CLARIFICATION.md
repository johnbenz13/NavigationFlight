# FC-T01 — experimental deceleration policy clarification

Date: 2026-12-01. Applies to [issue #267](https://github.com/johnbenz13/NavigationFlight/issues/267)
and the [approved technical direction](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md).

## Latest owner decision — realistic acceptance and shadow evaluation

Delivery update: following the local verification report, John explicitly
authorized commit, push and an external-agent review handoff on draft PR #274.
The uncommitted/unpushed status below describes the preceding checkpoint.
Production activation, merge, closure and acceptance remain separate decisions.

The owner-approved handoff in [arrival review](FLIGHT-COMPLETION-ARRIVAL-REVIEW.md#latest-owner-approved-handoff--supersedes-the-earlier-pause-below) supersedes the earlier blocking status **only** for the perfectly level 45 m/s airspeed / eventual 45 m/s headwind synthetic case. Retain its input and original failure as a diagnostic limitation, with an explicit characterization test. It is no longer a blocking acceptance negative. All realistic adverse-sequence checks, strict stop continuity and independent production activation gates remain. The six originals are authorized for local replay and repository storage, not independent publication. Current work is uncommitted and unpushed.

## Decision

Yes: the #267 implementer may define, document and evaluate an explicit experimental
deceleration rule within the approved detector/replay scope. The original contract
left “sustained deceleration” underspecified; it is not a complete numerical rule.
Do not present this clarification as approval of production thresholds or measured
landing accuracy. No further permission is needed merely to choose the initial
experimental values and run the implementation ticket's authorized checks.

Before implementation, specify the duration/support requirement, minimum speed
reduction, how speed uncertainty and noise are treated, which high/low observation
windows are compared, temporal ordering, maximum elapsed interval, gap/reset rules,
and whether any displacement condition is used. If none is used for deceleration,
state that explicitly; retain the separately specified stationary-position gate.
Use named versioned policy fields rather than hidden constants. Preserve the
original candidate policy in replay comparison; identify the completed experimental
policy with a distinct revision and retain all added parameters for reproducibility.

Deceleration is supporting arrival-sequence evidence, not proof of ground contact.
It must not independently emit Landing or authorize completion. Preserve the
separate landing/stop evidence, strictly-more-than-120-second continuous qualified
stop, freshness/quality gates, go-around vetoes, departure-elevation independence,
optional terrain/barometer policy and uncertain-evidence cockpit retention.

## Evidence and required evaluation

The reviewed recordings support plausible deceleration/rollout/taxi sequences,
separate short Masada pauses, probable parking and a confirmed 23 November
go-around. They do not establish exact touchdown times, a calibrated deceleration
threshold, or a strong-headwind negative reference. Do not tune solely to make the
six known recordings pass or invent missing samples beyond their closure.

Test the proposed rule at its duration/reduction/uncertainty boundaries and against
slow/level flight, increasing-headwind deceleration to low/near-zero groundspeed,
low pass, go-around, touch-and-go, speed jitter, invalid/stale/gapped evidence and
post-landing short stops. Include sustained adverse sequences, not only single
spikes. Preserve the confirmed real go-around as development regression evidence.

Report results and counterexamples in #267. If any required negative scenario
qualifies as landing/ending, or rejecting it requires changing approved state
semantics, weakening acceptance, introducing mandatory terrain/new sensors, or
claiming walking-versus-taxi certainty, stop that policy's promotion and return
for technical review. GPS-only observational ambiguity must remain explicit; do
not claim every airborne case is distinguishable. Passing synthetic cases permits
continued development, not automatic production activation; FC-T07's independent
evidence and owner release acceptance remain mandatory.

This is bounded experimental-policy discretion under the approved technical
process. It does not authorize unrelated scope, production policy activation,
merging or closing the issue. No source changes or tests were made for this
clarification.
