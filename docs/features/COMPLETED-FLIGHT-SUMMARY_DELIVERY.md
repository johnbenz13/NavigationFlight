# Completed Flight summary and Debrief — #271 delivery notes

Implementation prepared for human product/visual acceptance; see the verification ledger.
On 2026-12-03 John requested a new layout direction: anchor the four indicators
and Open Debrief at the bottom and expand the map into the remaining space.
The [product/design amendment](COMPLETED-FLIGHT-SUMMARY-LAYOUT_SPEC.md) has primary
direction approval for task handoff; responsive/state coverage revision 02 is
proposed in Figma index `45:192`, with explicit paired-baseline approval pending.
R3 corrects the proposed chart artwork and removes an unsupported coverage rule.
The app remains at `959081b`; this amendment has not been implemented.
This delivery record describes the existing implementation,
not approval or delivery of the new layout.
The governing approved product/technical/design pair remains at
[planning commit 8975c18](https://github.com/johnbenz13/NavigationFlight/tree/8975c1832f916c3b0a68ff84d22104eb1f48f351).
This implements FC-001/003/006/007/013–016/020/025/027/028 for the completed-summary
slice; it does not declare the whole future specification delivered.

## Product boundary

A durable Complete closure and its retained completion operation admit Flight
Completed. Navigation completion, advisory Stopped, a candidate, or a failed save
alone cannot admit it. Existing pilot-controlled checklist, chart and editor
presentations keep priority for automatic entry. An explicit View Flight Summary request
opens review while preserving the underlying panel. Return to Flight keeps the existing cockpit ended
and read-only; View Flight Summary reopens review. Charts stays in the existing
menu. Opening or cancelling review never rearms recording or changes the Flight.
Continue This Flight belongs to #272; its absence is the dependency-scoped
intermediate state explicitly allowed by #271. Candidate-driven production
activation and held-out evidence remain gated by #273.

Summary endpoints are planned departure/destination; no actual airport is inferred
from the plan, GPS endpoint or nearest airport. The historical map uses the app's
chart provider with dashed planned route and solid recorded segments. Distance
sums retained consecutive samples within each segment, never across a gap.
No-track and partial coverage remain explicit; a single retained position cannot
form a recorded track or distance. Physical landing estimates remain distinct
from the later detection and pilot-confirmation times retained in the journal.
Manual ending supplies confirmation, not an invented touchdown.

Current recording events do not contain a separate physical takeoff estimate.
Consequently takeoff and airborne duration remain Unavailable, rather than
relabelling recording start or takeoff-detection confirmation. Landing is shown
as estimated only when the committed detected-completion operation retains an
estimate. Missing endpoints, including partial starts and manual/no-GPS endings,
stay unavailable. Illustrative Figma times/distance are not app defaults.

Debrief opens the same recording through the existing library reader, model and
rendered destination. Loading can be cancelled; failure offers Retry and Return
to Summary. Successful Debrief returns to Summary. Every route is read-only.

## Technical boundary

`FlightCompletionSummaryProjector` projects an immutable recording snapshot.
The existing engine/store remain completion and durability authority; no second
recording owner, detector policy or storage schema is introduced. Cockpit feature
presentation loads by recording identity and effective journal revision, rejects
stale reads, and defers automatic replacement while a pilot-controlled presentation
is open. Explicit entry is keyed separately to Flight/recording/revision, so a
same-recording read retry preserves intent while a replacement discards it.
A failed summary read keeps cockpit access and uses the existing error presentation
with View Flight Summary available to retry.

Map rendering reuses the bundled chart provider and MapLibre, with immediate fitting
and no live location or celebratory motion. Endpoint tags are centered above
their geographic markers, and fitting reserves their measured bounds in every
route direction and after resizing. Debrief reuses existing cancellation
checks and view-scoped tasks. The synthetic fixture is DEBUG-only, requires a
disposable UI-test library, and contains no private recordings. It is presentation
and projection evidence, not a physically realistic detector trace or release
validation. No source history is modified by review.

## Verification

The single [acceptance matrix and verification ledger](../evidence/issue-271/README.md)
owns results, source/result provenance, design/screenshot pairs, effort and limits.
Required coverage: iPad portrait/landscape; iPhone Pro portrait; 390/440 pt compact
adaptation and relevant summary resizing; default text size, contrast, legibility,
44 pt actions and Reduce Motion. No iPhone landscape, Larger Text or new screen-reader
gates. Human product/visual acceptance, PR approval, merge and closure remain separate.
