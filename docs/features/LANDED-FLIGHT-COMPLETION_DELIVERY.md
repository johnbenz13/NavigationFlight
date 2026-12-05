# Landed Flight completion — #269 delivery notes

Current validation scope: apply the [required preflight](../agents/validation-scope.md#required-preflight)
and dated AGENTS.md owner decisions before using the requirements below.
Historical Larger Text and new screen-reader audit requirements are superseded/
deferred unless explicitly authorized under that policy. Preserve approvals and
evidence, existing scaling/labels, and all in-scope parts of mixed criteria:
default-size behavior, legibility, contrast, touch targets and relevant Reduce Motion.

Implementation is ready for human product/visual review. The owner excluded the
very small resized iPad window finding after reviewing its capture. Governing authority is
the [approved product specification](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md)
(FC-001–007/013/016/024/026/028), the
[approved technical direction](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md),
and [Direction 02 revision 02 design coverage](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-DESIGN-COVERAGE.md).
Approved planning artifacts remain on their published branch; this note does not
claim the other slices are delivered.

## Delivered boundary

End Flight uses native confirmation for both outstanding conditions, or physical
ending alone when navigation is already confirmed. Cancel changes neither fact.
The later confirmation produces Complete with pilot-confirmed provenance; it
does not invent touchdown, waypoint reports or completed route legs. Existing
physical evidence remains historical evidence. The cockpit freezes the timer at
closure and exposes ended status with navigation revisions/progression disabled;
the operational map and menu Charts remain available. Library/detail/Debrief
project the new Complete outcome separately from manual origin. Closed legacy
manual outcomes keep their existing presentation.

Owner decision during implementation, 2026-12-02: disable the old departure-
reference automatic closure now. Production manual completion is enabled, while
candidate-driven reminder/ending release remains gated by #273. The new candidate
entry seam is DEBUG-only and used by synthetic tests; advisory phase never
authorizes durable closure. This is an integrated, tested completion-action slice,
not validation or release of the replacement detector.

Synthetic candidate flows cover navigation-first and landing-first orderings,
late confirmation with separately retained estimates, persistent nonmodal reminder,
Keep Recording suppression and completion reopened through Recording. Suppression
is retained durably in the journal. Its recovery projection is described in [#270 delivery notes](UNANSWERED-COMPLETION-REMINDER-RECOVERY_DELIVERY.md).
Summary/Return to Flight presentation belongs to #271, continuation to #272,
and held-out calibration/production activation to #273. No private flight bundles,
new sensor permissions, live operational track/position, or terrain downloads
are introduced. The overlapping #149 remains open; this slice addresses truthful
new-completion status without claiming all of that issue's historical scope.

## Technical contract

The engine owns serialized completion intents bound to Flight, recording,
generation, candidate and stable operation identity. Freshness expiry, missing GPS
and motion revoke synthetic candidate authority. Late confirmations preserve
physical estimates and retain their actual later pilot time. UI closures send
intents; they do not infer closure from phase color or calculate eligibility.

Storage schema **7** introduces a checksummed `flightCompletion` event containing
one atomic logical operation: candidate eligibility, suppression, or ending with
navigation confirmation and closure provenance. No existing event encoding is
reinterpreted. The new schema is promoted durably before the journal encoding is
introduced. Completion timestamps use numerical reference seconds to preserve
fractional estimates and actual confirmation time without changing legacy ISO8601
encodings. Replay uses the event's precise elapsed duration rather than recalculating
from a legacy rounded recording start. A synchronized temporary journal is atomically installed; the journal
is commit authority and the manifest is its repairable projection. Reconciliation
synchronizes the directory and repairs the manifest before acknowledging success.
Readers establish directory durability before projecting completion. Stable
operation/payload equality prevents duplicate history; expected sequence rejects
competing writes. New track and ordinary journal appends reject closed recordings.

An unresolved response retains its exact operation for Retry and blocks journal
mutation. Capture can continue after absence is proven; capture pauses while a
possibly committed closure remains unresolved. Neither state publishes an
undurable successful ending. After a committed ending, later walking/GPS callbacks
cannot rearm capture or replace the ended status. Recovery and explicit historical
incomplete endings retain their separate existing APIs/contracts.

Portable diagnostic bundles containing the new event use schema **2**. Readers
accept schemas 1 and 2 and reject unknown versions; old exports stay schema 1.
Completion metadata retains candidate/policy identity, estimates and confirmation
times, action and navigation-confirmation provenance. Existing local-only,
explicit-sharing, immutable snapshot and GPX privacy behavior remains in force.

## Verification and acceptance

The single [acceptance matrix and verification ledger](../evidence/issue-269/README.md)
owns actual results, source/device provenance, exact Figma/simulator pairs and
limitations. Screenshot export reuses original XCResults; screenshots do not
validate real sensor accuracy or physical-device/background capture.
Default system text size only; no iPhone landscape, Larger Text, or new
screen-reader gates. Legibility, contrast, native 44 pt actions, supported iPad/
phone widths and Reduce Motion remain in scope. Human visual/product acceptance,
PR approval, merge and issue closure are separate owner decisions.


Owner scope decision, 2026-12-02: after reviewing the 375×486 pt capture in PR #276,
John marked that very small resized iPad use case irrelevant to cockpit use. Its
map/console crowding is explicitly out of scope and no longer an acceptance blocker.
No scrolling-console redesign or minimum-window constraint is introduced. The
supported iPad portrait/landscape and iPhone 390/402/440 pt validation remains in
force. This disposition does not approve the full implementation, merge or closure.
