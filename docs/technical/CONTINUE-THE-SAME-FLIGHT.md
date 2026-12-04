# Continue the same Flight — technical delivery notes

This implements #272 against the [approved technical direction](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md).
The [product delivery note](../features/CONTINUE-THE-SAME-FLIGHT_DELIVERY.md) records
the approved presentation amendment; the [verification ledger](../evidence/issue-272/README.md)
owns validation and remaining acceptance.

The existing serialized completion transaction now accepts `continueFlight`.
Intent authority includes Flight, recording, generation and original ending ID;
commit checks the retained window and current closure. New local schema **8**
retains a correction referencing that ending and a reserved new capture-segment
ID. Older endings are not rewritten. Ordinary closed-package appends remain
invalid, and continuation cannot append into a prior segment or backfill the gap.

The synchronized journal remains commit authority; manifest closure is a
repairable effective projection. The existing journal/manifest barriers and
idempotent operation equality are reused. Cold readers replay ending/correction
history before recovery discovery, deletion, summary, Debrief or exports. A later
recovery closure is also replayed. Retained policy and recovery checkpoints remain
authoritative. New capture starts only after committed continuation, with fresh
physical detection and a new segment while preserving navigation. Completed
navigation does not regain waypoint reports or amendment actions.

Portable bundles containing continuation use schema **3** with ending-reference
and capture-segment fields. Readers retain schema 1/2 support and reject unknown
versions. Legacy closure outcomes remain unchanged. Derived summaries use journal
revision invalidation; active continuation has no Completed summary. Debrief
retains correction history, and projected gaps terminate at explicit continuation.
GPX exports use separate temporary directories for each snapshot so a later export
cannot overwrite an earlier file with the same human-readable filename.

Synthetic fixtures inject eligibility time and transaction failure through DEBUG
seams, use disposable libraries and retain no private owner recordings. The
continuation flow reuses the production intent/store/capture path.
