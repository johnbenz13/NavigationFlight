# Unanswered completion reminder recovery — #270

Implementation candidate; human product/visual acceptance and merge remain separate.
Authority is the [approved product](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md),
[technical direction](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md)
and [design coverage](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-DESIGN-COVERAGE.md),
with the owner clarification below. Planning documents remain on their published
branch; this delivery note does not claim unrelated feature slices are delivered.

The completion journal projects the unanswered candidate and Keep Recording
suppression through Continue Flight. Physical estimates, policy/candidate identity
and original action provenance stay in history. Recovery establishes no fresh
sensor evidence. Current phase starts Unknown, independently of GPS/recording
availability. Expiring or moving evidence revokes automatic closure eligibility
without deleting an unanswered reminder or its suppression. A new qualified
candidate may remind again; automatic production activation remains gated by #273.

Owner clarification, 2026-12-02: Complete Navigation on a restored/stale reminder
opens the existing manual confirmation of landing, stopping and outstanding
navigation. Cancel preserves the unresolved recording; Confirm & End Flight
records the actual pilot time and pilot-confirmed origin. Retained historical
estimates do not become a current automatic stop authorization. Reopening Recording
can expose this confirmation even when the banner was suppressed.

The existing captured recovery duration, last valid evidence, checkpoint policy,
countdown, errors and Incomplete expiry remain. Reading the gate or Recording does
not write a freshness checkpoint or imply navigation consent. A healthy continued
session keeps its existing periodic checkpoint behavior. Unsupported/corrupt packages
remain unavailable. Disk readers reconcile the committed completion journal into
the manifest under the writer lock before exposing it through recovery, library or
export. A pre-commit crash leaves the pending reminder; a committed closure never
returns as an open reminder. Retry retains one operation and does not duplicate it.
No schema bump or new event encoding is introduced.

The recovery gate stays present until the runtime engine and cockpit both adopt
the recovered Flight. This fixes a reproduced main-baseline race that let the
empty-cockpit task replace restored recording state with Prepared · Sensing.

Synthetic fixed-date checkpoints reuse disposable disk libraries and the shared
UI launch/capture/export paths. The [acceptance matrix and verification ledger](../evidence/issue-270/README.md)
records commands, revisions, results, original result bundles, screenshots and
exact design references. No real detector accuracy or physical-device/background
capture is inferred from simulator verification.

Summary, mistaken-ending continuation, detailed chart/editor preservation and
production detector release remain #271/#272/#273 or excluded scope. Default text
size only; no new screen-reader gate, Larger Text or iPhone landscape. Existing
very small resized iPad exclusion from #269 remains. No map/header/console layout
redesign is included.
