# Position Check map context — technical proposal

Status: technical approach approved by John, 2026-12-09 ("Approved").
Story #148 restoration is implemented for human acceptance; see the
[implementation and verification record](../evidence/issue-148/README.md).
The remaining visibility, hold-control and marker proposals below remain separate tickets.
Inputs: [approved product](../features/POSITION-CHECK-MAP-CONTEXT_PLAN.md),
[approved feature design](../features/POSITION-CHECK-MAP-CONTEXT_DESIGN.md),
and [#148](https://github.com/johnbenz13/NavigationFlight/issues/148).
Reuse the product plan's validation scope and its exclusion of surrounding
cockpit/map design from the visual approval.

Owner update, 2026-12-10 (#311): Position Check cancels all open cockpit
presentations before activation/capture. Heading/ETA drafts are canceled through
their existing commands, committed values remain, and canceled presentations do
not reopen on End. This supersedes selected-callout preservation below and in the
immutable approved baseline; camera A/ownership restoration remains required.
The same update requires animated zoom-out and return (Reduce Motion immediate).

## Inspected baseline

Repository revision: `f71186d0660fda7761e5a236d48e587382419559`.
The app targets iOS 27, uses Swift language mode 5 and MainActor default isolation.
Do not change these settings. MapLibre is pinned to 6.31.0, distribution revision
`13e41ab3d77ff5113e7e5d4ee87803b1f81f5683`. Existing architecture documentation is
useful for dependency direction, but its placeholder-feature inventory is
historical; current source establishes the inspected implementation below.

| Existing module | Inspected behavior and implication |
| --- | --- |
| `CockpitView` (649–670, 3531–3547) | Saves a binding-based restoration value at the first hold, fits on initial disclosure, then recreates the map on restoration. Subsequent GPS updates do not trigger visibility checks |
| `OfflineAviationMapView` (573–590, 703–720) | Initial camera restore is conditional on user ownership; automatic cameras refit the leg. Camera binding publication is asynchronous, so it is not an authoritative synchronous capture interface |
| `OfflineAviationMapView` (1376–1419) | Always fits aircraft plus intercept with fixed padding; no current-visibility test; fitting may move the center |
| `PositionCheckState` / `PositionCheckCoordinator` | Already fail closed on unusable availability and issue generation-bound restoration commands. Timers already use an injectable elapsed-time clock; retain these mechanisms |
| `CockpitRestoration` | Contains optional camera, ownership, selected callout and focus request; current camera value contains center, zoom, direction and pitch, but not SDK camera padding |
| `AircraftLocationService` / `AircraftLocationSource` | Actor-managed monitoring and an injectable asynchronous event stream; usable existing seam for a repeating simulator adapter |
| `PositionCheckFixtureSource` | Existing finite readiness/failure fixtures; do not replace their canonical scenario names or make their streams unexpectedly infinite |
| `RootView` / `NavigationFlightApp` | Existing base64 plan bootstrap and disposable library/settings/chart/map/recording paths; normal launch must keep its real source and storage |

The MapLibre 6.31.0 [projection interface](https://raw.githubusercontent.com/maplibre/maplibre-native/ios-v6.31.0/platform/ios/src/MLNMapProjection.h)
supports testing candidate cameras without mutating the visible map. Its frame
must stay unchanged while a projection is in use. The pinned
[map-view interface](https://raw.githubusercontent.com/maplibre/maplibre-native/ios-v6.31.0/platform/ios/src/MLNMapView.h)
also exposes camera edge insets: they affect the effective viewport center.
Capturing only latitude/longitude/zoom is insufficient for exact restoration.
The installed simulator headers were inspected as well; no SDK upgrade is needed.

## Architecture and ownership

Keep the existing SwiftUI feature, value-state machine, MainActor coordinator,
location actor and MapLibre renderer. No architecture migration, new dependency,
Combine publisher, persistence schema, FPLNav format or navigation-domain change.

Add one small scene-owned map module, provisionally
`PositionCheckMapCameraSession`, retained by `CockpitView` with private `@State`.
It owns the temporary camera transaction, not disclosure eligibility or deadlines.
Keep its implementation in `Map/`, with SDK-specific projection/rendering in the
existing map coordinator and a deterministic geometry policy in a separate file.

Its interface must support three operations: begin/capture once, consider a
fresh disclosure projection, and restore/finish by command ID. A renderer
attachment supplies synchronous camera capture and application on MainActor;
its reference must be weak or explicitly detached. Tests inject a renderer
adapter at this seam rather than inspect private MapLibre internals.

| State | Owner and invariant |
| --- | --- |
| Eligibility, acquisition, disclosure deadline and terminal reason | Existing PositionCheck state/coordinator; unchanged ten-second production timing |
| Original semantic context | Existing Cockpit restoration values: focus, callout, ownership and related callout offsets; capture before temporary changes |
| Exact live camera and viewport padding | Scene-owned camera session, captured from the renderer before the first accepted request changes the map; retained through acquisition, restart and renderer reattachment |
| Manual override during a check | Sticky camera-session flag, set synchronously on camera gestures or pilot-issued focus commands; restart does not clear it |
| Aircraft/recovery content | Existing value projections and style sources; never stored in a persistent camera snapshot |
| Debug replay | Debug/simulator-only source adapter and launch configuration; never production singleton location or normal flight storage |

Choose this small map module over (a) retaining the current cached-binding plus
map-recreation path, which cannot guarantee exact capture/restore, or (b) moving
all lifecycle state into MapLibre's coordinator, which loses context on view
recreation and captures too late after an acquisition wait. The existing feature
coordinator remains responsible for when disclosure starts and ends.

## Camera transaction

1. At accepted hold, synchronously capture the current renderer camera before
   awaiting asynchronous action handling. Preserve center, zoom, bearing, pitch,
   camera padding/content-inset distinction and the existing semantic context.
   Freeze any in-flight transition without jumping to its destination. Retain one
   transaction identity across acquisition and repeated holds; disclosure timer
   generations can change independently.
   If the request is rejected, discard the tentative transaction. Cancellation
   or timeout before any disclosure also discards it without resetting normal
   manual camera changes made while waiting. The next request captures afresh.
2. If the map has no drawable viewport yet, retain the logical pre-check focus
   and defer camera work until layout/style readiness. Never fit a zero-sized map
   or fabricate a camera. If the check ends before readiness, clear the pending
   work without ever displaying GPS layers.
3. On every usable disclosure update, evaluate the actual aircraft footprint
   against map bounds and measured occlusion. Under the 2026-12-10 owner update,
   cancel open callouts/presentations before capturing original semantic context;
   do not change camera ownership merely to initiate a visible-aircraft check.
   Canceled presentations stay closed through acquisition, restart and End.
4. Before any pilot camera input, apply only the least necessary zoom-out. On
   manual camera input, set the sticky override before asynchronous SwiftUI
   binding publication. Position updates continue but camera adjustment stops.
5. On every terminal effect, remove GPS sources/layers first, then restore the
   captured camera and semantic context in the existing map instance. Restore
   automatic cameras as explicitly as manual cameras. Consume the old focus
   request without replaying an automatic leg fit over the restored camera.
6. Acknowledge the matching restoration command only after application, not
   after merely assigning SwiftUI bindings. Suppress stale queued camera
   publications and focus/animation completions with transaction/revision tokens.
   An old completion cannot overwrite a newer check or restored context.
7. Do not recreate the map merely to end Position Check. If an independent
   lifecycle recreates it, the retained transaction can restore on reattachment.
   Leave Undo, route-amendment and other map-restoration behavior unchanged.

Update the existing restoration command plumbing only as necessary to route the
explicit transaction. Preserve command acknowledgement and all structured exit
reasons. Exercise real endpoint/callout rendering after restoration; an equality
check on stored values alone does not satisfy #148.

## Visibility and minimum zoom policy

The proposed `PositionCheckViewportPolicy` accepts camera/viewport values,
aircraft footprint, exclusion rectangles and a candidate-projection adapter. It
returns unchanged, a zoom-out candidate, deferred-layout or cannot-fit; it does
not mutate a live map. Keep geographic recovery calculations out of this module.

- Use actual layout geometry for the recovery card, map chrome, cockpit overlap
  and selected callouts. Convert them to the map's coordinate space; do not reuse
  the old 150/90/130/110 fit padding or treat the whole screen as unobscured.
- Use the same directional/neutral asset dimensions and rotation footprint as
  the renderer. Propose a 12-point edge/occlusion margin. Fit the marker, not the
  full accuracy circle, recovery vector or intercept point.
- Check the current projection first. A fully visible marker produces no camera
  setter call. Avoid automatic zoom-in, panning, rotation, pitch changes and
  changes to logical camera padding that would implicitly shift the center.
- Search candidate cameras with the same center/bearing/pitch/insets using
  `MLNMapProjection`; do not repeatedly mutate the live map while searching.
  Candidate altitude can vary while other camera fields stay fixed. Rebuild the
  projection if layout changes. Choose the largest fitting zoom, refining to
  within 0.01 zoom units/one screen point; test that a materially tighter camera
  cannot fit. Occlusion can make visibility nonmonotonic, so a simple binary
  search across all candidate zooms is insufficient: isolate the first feasible
  interval before refinement.
- Apply at most one candidate per update. Repeated stationary fixes produce no
  camera churn; later offscreen fixes can zoom out further until manual override.
- Respect SDK/style limits. A cannot-fit result must never silently pan, rotate
  or loop. The implementation must establish feasibility on the supported
  cockpit layouts and fixtures. If valid supported inputs cannot satisfy both
  visibility and fixed-center requirements, return to the owner with that
  concrete conflict before accepting a fallback or marking PCMC-04 complete.
- Owner follow-up (2026-12-10): animate disclosure zoom-out and restoration
  over 0.45 seconds with ease-in/ease-out so the pilot can follow the change.
  Reduce Motion applies immediately. Keep cleanup independent of completion.

## Hold, copy and marker resources

Centralize the 0.5-second hold duration for initial activation, restart and
progress feedback. Retain native SwiftUI gesture recognition and the existing
20-point movement tolerance unless verification identifies a conflict. Apple's
[long-press modifier](https://developer.apple.com/documentation/swiftui/view/onlongpressgesture(minimumduration:maximumdistance:perform:onpressingchanged:))
uses a recognition callback; do not add a second wall-clock disclosure timer.
Arbitrate hold versus tap so a recognized hold cannot also execute end on release,
and a status change under one held finger cannot restart the check repeatedly.
Preserve existing accessibility actions/identifiers without adding a new audit.

Update ready copy to Hold 0.5s, accepted progress/haptics and the approved explicit
cancel/retry/remedy copy. Retain source-specific unavailable explanations and
native authorization behavior. Apply only the approved feature colors and
guidance treatment; do not implement the surrounding historical cockpit mockup.

Export the approved editable aircraft from Figma node `76:9` (source `67:6`) into
a vector image asset preserving its pink fill and dark/white edges. Package it
through the existing asset catalog as a 40-point, nose-up sprite. Rotate only by
trustworthy true GPS course through the existing map-aligned marker layer; do
not use suggested magnetic rejoin course as aircraft orientation. The neutral
marker remains nondirectional. Preserve existing stable layer/source IDs and
strict disclosure-only visibility. Retain source/export provenance and verify
that the packaged asset matches the approved vector at device scale.

## Simulator fixture contract

Create these shared Run schemes under `xcshareddata/xcschemes`:

| Scheme | Replay behavior |
| --- | --- |
| NavigationFlight — Position Check On Track | Fresh moving samples on/near the active leg, eligible for On track |
| NavigationFlight — Position Check Off Track Visible | Matching movement, approximately 1.5 km laterally off-leg and fully visible before activation |
| NavigationFlight — Position Check Offscreen | Matching movement, sufficiently displaced to be outside every baseline viewport before activation |

All use the same native `.fplnav` source: the existing
`fixtures/FlightRecords/llhz-llib-via-jerusalem/flight-plan.fplnav`, with its first
leg active (Shefayim to Reading). Preserve that source file unchanged. Generate
each scheme's base64 plan payload from it using the existing RootView import
interface; add a consistency check so the three payloads cannot drift. No
host-filesystem path is assumed readable from the simulator and no extra copy
of the real plan needs to ship in Release resources.

Add a focused `PositionCheckNavigationFixture` bootstrap in `App/` and a separate
repeating `AircraftLocationSource` adapter in `Data/Location/`, gated by DEBUG and
simulator. Proposed scenario selector: `NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE`
with `on-track`, `off-track-visible`, `offscreen`. Each scheme supplies the selector
and matching plan. Omit the inherited GPX LocationScenarioReference from these
three schemes: the injected source is authoritative and does not depend on
Xcode's global simulated-location playback. Keep the normal shared scheme intact.

- Parse the recognized fixture configuration before creating app storage or the
  location source. Use one fresh launch ID consistently for disposable plan,
  settings, recording, recovery, chart and navigation-map paths. Reuse existing
  isolation hooks; never mix fixture locations with normal flight data.
- Accept the supplied plan and start its first leg through the existing start
  command path after dependencies are ready. Dismiss/collapse the initial
  checklist only in this debug bootstrap. Launch into active cockpit navigation,
  not a plan-import/start-leg walkthrough; disclosure remains hidden.
- Seed a reproducible automatic-owned leg-reference camera, initially proposing
  midpoint center and zoom 10.5 with the normal leg orientation. All scenarios
  share that baseline. Validate full leg/endpoint usability and the visibility
  predicates on all three targets before fixing the final fixture constants.
- Replay bounded movement around the middle of the leg at 1 Hz, keeping samples
  away from endpoints and recording/arrival completion thresholds. Derive
  coordinates, course and speed consistently from the path. A repeating
  out-and-back sequence is synthetic test navigation, not a recorded real flight.
- Use approximately 1.5 km cross-track offset for the visible case and initially
  40 km for the offscreen case. These are proposed constants, not verified
  coverage claims: establish >1 km using domain geometry and actual screen
  visibility with the renderer. Tune constants/camera together if needed while
  preserving the three approved scenarios and common initial view.
- Timestamp each emitted observation/receipt freshly from the launch wall-time
  origin plus elapsed monotonic time. Repeat indefinitely while monitoring;
  do not finish after one event or let a static old timestamp become stale.
- Inject clock/sleep for deterministic source tests, use bounded stream buffering
  and cancel the producer on stream termination. Finish cleanly on cancellation;
  no detached task, unbounded backlog or swallowed-cancellation replay loop.
- Preserve all existing finite PositionCheckFixtureSource scenarios. For new
  camera-exit tests, inject signal/permission loss relative to accepted disclosure,
  not a launch-relative delay that might fire after natural expiry.
- A malformed explicit fixture configuration fails visibly in debug rather than
  falling back to live GPS or normal storage. Normal launches and Release paths
  remain unchanged. Fixture Run environments must not leak into unrelated tests
  or Release profiling/archiving.
- Document scheme selection, launch/reset, active leg, replay speed/course,
  chart source and the three observable cases. Relaunch resets the disposable
  fixture without requiring plan import, permission setup or GPS playback clicks.

## Test and acceptance contract

These are tests to implement/run after implementation approval, not planning
execution authorization. Use Swift Testing for unit/integration values and
XCUIAutomation for the real map and gesture paths. No new speculative full suite.

| Seam | Required behavior coverage |
| --- | --- |
| Camera session | First capture from live renderer, acquisition wait/cancel/timeout/rejection, next request captures afresh, repeated holds retain A, automatic/manual ownership restore, selected callout/offset restore, matching acknowledgement, stale completion rejection and independent scene instances |
| Viewport policy | Visible is a no-op; offscreen yields minimum zoom-out; center/bearing/pitch/insets unchanged; rotated sprite and occlusion bounds; stationary fixes; fresh fix after manual override; layout/zero-size deferral; bounded cannot-fit result |
| MapLibre integration | Actual automatic and manual pre-check cameras restore in place after all four #148 exits; no delayed leg-fit overwrite or route/annotation collapse; style reload/reattachment; nonzero bearing/pitch and asymmetric padding |
| Gesture | Tap and 0.25s hold reveal nothing; 0.65s hold activates; activation occurs before finger release; a two-second continuous hold accepts once; restart replaces one deadline and release does not close |
| Replay/bootstrap | Plan payload equality and decode; same active leg; >1 km visible-case displacement; offscreen precondition on each target; fresh timestamps/movement after several windows; cancellation; isolated paths; no live source fallback |
| Marker/resources | Packaged vector fidelity, nose-up rotation at representative courses/bearings, neutral fallback, uncertainty retained, all GPS layers removed on exit |
| Cross-feature invariants | No changes to heading, ETA, reach/identification, progression, unrelated console controls, map focus commands, recording/storage contracts or other restoration paths |

Reuse inspected existing tests: `PositionCheckStateTests`,
`PositionCheckCoordinatorTests`, `PositionCheckFixtureSourceTests`, and
`AviationMapPositionDisclosureTests`. Replace the latter's old
`recoveryCameraRequest` fit-assumption check with tests of the new policy; retain
its marker/source/accuracy checks. Extend tests with behavior assertions, not
assertions that merely repeat the new constant values.

Existing default-size UI methods inspected for relevant regression selection:
`testPositionCheckRequiresCompletedHoldAndCanEndEarly`,
`testPositionCheckSignalLossClearsDisclosureAndPreservesManualControls`,
`testPositionCheckPermissionRevocationFailsClosed`,
`testPositionCheckBackgroundAndTabExitRequireANewHold`,
`testPositionCheckEndsWhenActiveFlightCompletes`, and
`testPositionCheckDisclosureAndAcquisitionExpireWithoutRetainingGPS`.
Their launchCockpit helper uses a disposable library, supplied plan and
launchForTesting default-size policy. Update stale 1.1s gestures as appropriate;
the existing methods do not establish camera equality or threshold boundaries.
Add focused camera/gesture cases to the Routine plan and reviewed UI inventory;
do not select the separate accessibility-text test or Deferred plan.

Reuse `settledCameraValues`/`assertCamera` behavior for before/after camera
observations, and ensure observations reflect the actual SDK camera rather than
only a requested SwiftUI value. Include padding, selected annotation and layer
cleanup evidence beyond the existing six-value camera observation. Preserve
unrelated navigation values while allowing the normal elapsed timer to advance.

After stable implementation, build through Xcode BuildProject, run focused tests,
then the affected Routine regression selection once. Verify real-chart fixtures
on iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait at default size.
Map camera, hold and marker evidence must cite the exact approved Figma regions
from the design review, excluding contextual surroundings. Include relevant
Reduce Motion behavior, legibility, contrast and touch targets. Retain before,
active and settled-restored screenshots plus numeric camera observations/logs.

Validate shared-scheme XML and payload consistency, debug-only configuration and
resource packaging. Finish checkpoints with staged/unstaged git diff --check.
Do not close #148 or claim acceptance from this proposal: implementation must map
every issue criterion to actual evidence and obtain separate human judgments.

## Approval and delivery boundary

Owner sequencing correction, 2026-12-09: deliver reusable fixture schemes first
so each behavior story can be tested immediately. Then deliver #148 restoration
as the first behavior fix, followed by framing/hold/marker changes with incremental
proof using those schemes. Fixture acceptance must not depend on future fixes. Vertical slices and dependencies are now drafted in the
[ticket breakdown](../features/position-check-map-context-tickets/README.md).
John approved the breakdown; issues #310, #148 and #311–313 are published.
John subsequently authorized committing and pushing this planning package.

Exact fixture constants, SDK projection behavior under pitch/insets and in-place
annotation restoration require implementation-time checks. These are identified
risks, not verified results. No app build, application test, simulator session,
resource/project change, commit or push has occurred in this planning stage.

## Story 2 implementation — #311

`PositionCheckViewportPolicy` is a pure geometry search. It checks the current
full marker first and returns `unchanged` without searching or setting a camera.
Its candidate adapter, `PositionCheckCandidateProjection`, snapshots the live
MapLibre camera, effective edge insets and map frame for one synchronous
calculation. It changes only candidate altitude on `MLNMapProjection`; the visible
map remains untouched until one chosen camera is applied (animated unless Reduce
Motion is enabled). An in-flight token prevents repeated retargeting; completion
rechecks the latest fix/layout unless manual override intervened. Altitude
scales by `2^(currentZoom - candidateZoom)` at the fixed latitude/pitch/frame.
SDK integration tests verify actual projected positions and zoom at 0°, 24° and
45° pitch with asymmetric content/camera insets.

The marker footprint projects the current packaged icon corners with GPS-course
rotation, map pitch and the SDK symbol perspective compensation. The existing
24-point halo plus 1.5-point stroke scales with apparent distance under pitch.
The adapter derives screen camera distance from public SDK altitude,
meters-per-point and pitch, preserving asymmetric insets. Native rendered-pixel envelope integration checks constrain the result to one
screen point. The proof uses an eligible directional sample and asserts its
40-point icon is the same type/size as the rendered fixture. It waits for SDK
idle (including symbol fade), then measures both icon and halo pixels on an
isolated native map. Feature-query/collision boxes are not a pixel oracle: they
include symbol padding and use collision geometry. The full 12-point margin and
rejection of a 0.01 tighter camera are also checked against native pixels.
A 12-point margin surrounds this footprint; geographic uncertainty and the
recovery intercept are absent from the search. The UI reports actual recovery,
header, quick-focus, chooser, disclosure-strip and map-panel bounds through a
named map-coordinate preference. The adapter adds visible native map chrome and
projects native callout rectangles at each candidate camera. The map bounds
already exclude the adjacent cockpit console.

The search scans from the tightest camera toward the SDK minimum zoom in 0.005
zoom increments, isolating the first feasible interval before twelve refinement
steps. This avoids assuming visibility is monotonic across occlusions. Feasible
intervals narrower than the sampling resolution remain a precision limit; tests
require both a fitting candidate and rejection of a 0.01 tighter candidate.
`deferredLayout` never fits a zero-sized viewport; `cannotFit` never pans,
rotates or changes padding. Supported-layout conflicts must be recorded for the
owner before accepting a fallback.

The existing scene-owned camera session now holds a synchronous sticky manual
override. Actual map gestures set it before queued ownership publication; explicit
pilot focus commands also set it. Restart retains it and original A; restoration
clears it for the next check. The viewport policy does not clear callouts or
camera ownership. Instead, the owner-approved action boundary cancels open
presentations and uncommitted heading/ETA editors before capture, including
selected callouts. `CockpitPresentationState.dismissForPositionCheck()` clears
chart transitions and Next-leg preview without generating a refocus request;
late sheet/viewer callbacks cannot reopen canceled presentations. Scene-local
control geometry gives modal dismissal backdrops a hit-test exclusion for the
existing Position Check control, allowing the same hold to cancel an ETA editor
and activate without exposing other controls. Saved routes,
amendments and committed values remain intact. Settled capture avoids reapplying the camera;
in-flight transitions still freeze at their live viewpoint. Other focus modes
retain their established implementation.

Runtime verification and acceptance status: [issue 311 evidence](../evidence/issue-311/README.md).

The pinned SDK's [circle shader](https://github.com/maplibre/maplibre-native/blob/ios-v6.31.0/shaders/circle.vertex.glsl)
and [symbol shader](https://github.com/maplibre/maplibre-native/blob/ios-v6.31.0/shaders/symbol_icon.vertex.glsl)
(and matching Metal implementations) define the perspective rules used here.
Do not replace these with a constant-size screen rectangle for pitched maps.
The [transform](https://github.com/maplibre/maplibre-native/blob/ios-v6.31.0/src/mln/map/transform_state.cpp)
defines camera-to-center distance; the adapter uses public camera values rather
than hard-coding its field of view.
