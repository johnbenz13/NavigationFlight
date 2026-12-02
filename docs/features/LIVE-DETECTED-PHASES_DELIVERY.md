# Live detected phases — #268 delivery notes

Implementation is ready for review; human visual acceptance is pending. Governing
approved behavior remains the [published product specification](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md)
(FC-001/006/009/010/012/016/019/022/026) and the
[approved technical direction](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md).
These approved planning artifacts live on their published planning branch, not
current main. This note records the delivered slice rather than importing the
other six planned slices into main.

Prepared sensing and recording details disclose Preparing, Taxiing, Takeoff,
Climbing, Cruising, Descending, Landing, Stopped or Unknown. Phase is advisory and is independent
of GPS availability, recording/storage health, navigation completion and durable
physical facts. While armed before Start Leg, the disclosure remains Prepared ·
Sensing, explains that samples are buffered and recording has not started, and
exposes no End Flight action. Preparing/Taxiing/Unknown are projected from the
same engine and freshness lifecycle without creating a recording package.
Descending never implies touchdown. Optional barometer/terrain
absence does not by itself prevent a GPS-supported phase. Invalid or expired
support displays Unknown. Navigation Complete alone preserves capture/cockpit.

The engine owns `FlightPhaseDetector`, using the delivered sequence-3 arrival
candidate for qualified ground/arrival context and a shared bounded robust
altitude fit for airborne trends. Climb/descent require signed trend at least
0.75 m/s for 10 seconds; Cruising requires magnitude at most 0.3 m/s for 20
seconds. Trend support needs 30 one-second bins spanning 45 seconds within 60
seconds, with GPS residual at most 5 m. Supported barometer disagreement above
0.75 m/s suppresses the phase. Fresh supported deadband retains the last phase;
invalid/insufficient support clears it. Monotonic expiry after five seconds also
runs when location callbacks cease. The coordinator publishes snapshots and
owns cancellable capture/expiry tasks; Flight generation checks reject old work.
No new recording owner or walking classifier is added.

The phase observer cannot close a recording or change captured production policy.
Legacy closure remains independent; replacement policy/automatic ending activation
requires #273's held-out evidence and explicit owner release acceptance. This is
not a claim of calibrated classifier accuracy or physical-device background
validation. No live position, raw sensor values, terrain downloads, new permissions
or pilot-facing tuning controls are introduced.

Owner clarification in the #268 implementation conversation: Stopped keeps
**End Flight…** until #269 supplies Complete Navigation. The existing native ending
confirmation and cancellation semantics remain. The approved disclosure component
is [15:315](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-315),
with [expanded iPad context](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-455)
and [390 pt adaptation](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-676).

See the single [acceptance matrix and verification ledger](../evidence/issue-268/README.md)
for actual checks, screenshots and remaining acceptance. Test fixtures are opt-in,
DEBUG-only, require a disposable library and contain synthetic values only.
