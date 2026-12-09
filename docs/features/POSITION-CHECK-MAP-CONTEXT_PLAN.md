# Position Check map context — planning

Status: product approved by John in conversation on 2026-12-09, including PCMC-12.
Expanded feature design is approved by John, 2026-12-09. Technical approach approved by John, 2026-12-09 ("Approved").
Planning uses `plan-new-feature`. Implementation, builds and simulator execution
are outside this planning phase. Existing approved contracts remain historical
authority until the owner approves their proposed replacements.

## Baseline and request

- Inspected baseline: `f71186d0660fda7761e5a236d48e587382419559`.
- Branch: `feature/position-check-map-context`.
- [Issue #148](https://github.com/johnbenz13/NavigationFlight/issues/148)
  is open, with no comments at inspection on 2026-12-09. It requires restoration
  after manual end, signal loss, permission loss and expiry, overlay cleanup,
  identifying annotations and preservation of unrelated navigation state.
- Existing contracts: [product](POSITION-CHECK_SPEC.md),
  [technical](../technical/POSITION-CHECK-TECHNICAL-DESIGN.md),
  [planning configuration](../architecture/planning-configuration.md) and
  [product/Figma workflow](../workflows/PRODUCT-SPEC-FIGMA-WORKFLOW.md).
- Existing Figma home and approved nodes remain linked from the product spec.
  Iteration 04's feature-specific direction is approved with the boundary below;
  complete design coverage was subsequently approved in Iteration 05; shared revision linkage is finalized at publication.

Owner request, 2026-12-09:

- Address #148 first: restore the original map context after Position Check.
- If the aircraft is already visible, reveal it without changing the camera.
- If offscreen, zoom out minimally, preserving the pilot's leg reference;
  avoid panning and rotation.
- Explore a shorter hold, approximately half a second.
- Provide simulator fixtures for on/near-leg, over 1 km lateral displacement
  while visible, and displacement outside the displayed map. Dedicated schemes
  should supply both the flight plan/active leg and simulated GPS.
- Additional owner request, 2026-12-09: improve the disclosed aircraft marker
  with a clear aircraft icon and an eye-catching color. This expands the design
  work to include marker treatment; final shape/color need visual review.

## Validation scope record

- Task/revision/location: this plan, baseline above, 2026-12-09.
- Authority: current AGENTS.md, owner request above, complete #148 body and
  comments, existing Position Check specifications; apply
  [required preflight](../agents/validation-scope.md#required-preflight).
- Exceptions: none.
- Planning checks: documentation accuracy, local links/referenced paths and
  `git diff --check`; no application tests, builds or simulator runs.
- Future implementation coverage: relevant deterministic camera/lifecycle,
  hold and fixture tests, build, actual-chart before/after interaction evidence;
  iPad Pro 11-inch portrait and landscape, iPhone 16 Pro portrait, default text
  size. Include relevant legibility, contrast, touch and Reduce Motion checks.
- Exclusions: Larger Text per 2026-11-30 owner decision; new screen-reader audits
  per 2026-11-26 decision; iPhone landscape outside baseline. Preserve existing
  scaling and labels. Historical accessibility wording does not expand scope.
- Mixed old requirements: retain operational behavior and usability checks;
  supersede/defer nondefault-text and new screen-reader requirements as above.
- Selected skills: plan-new-feature and grilling for discovery; product-spec
  guidance for the subsequent draft. Exact implementation test selection waits
  for technical planning and inspection of test bodies/helpers/launch arguments.
- Technical stage: codebase-design, Swift architecture, SwiftUI, concurrency and
  testing guidance applied after design approval. The
  [technical proposal](../technical/POSITION-CHECK-MAP-CONTEXT_TECHNICAL.md) records
  inspected existing tests/helpers and tests to implement. No execution scope
  has changed: planning still performs documentation checks only.
- Unresolved decisions: below. Product approval precedes detailed design;
  design and technical approvals precede ticket preparation/implementation.
- Later scope changes: record their explicit authorization here and identify
  affected evidence to rerun.
- Design-stage authorization: John approved the feature-specific direction and
  excluded surrounding UI, then requested "so proceed" on 2026-12-09. Prepared
  Iteration 05 using the existing Figma authoring/SwiftUI guidance and a scoped
  component-family helper. This authorizes design coverage, not application
  changes, tests, builds or simulator execution. Scope exclusions are unchanged.

## Approved product decisions

John approved decisions 1, 2 and 4 in conversation on 2026-12-09, then approved
option A for decision 3 after clarification. These approvals cover the decisions
below; the complete product draft was subsequently approved as recorded below.
Later workflow gates remain separate.

1. Use 0.5-second activation followed by the existing ten-second window,
   continuing after release. Activate when the threshold is reached; taps and
   shorter holds reveal nothing. Retain hold progress and accepted haptic feedback.
   Apple documents 0.5 seconds as the default long-press threshold:
   [UIKit](https://developer.apple.com/documentation/uikit/uilongpressgesturerecognizer/minimumpressduration).
   This is a platform default, not cockpit usability validation.
2. Require full aircraft-marker visibility inside unobscured chart bounds
   with a small margin, without requiring the recovery intercept or entire
   uncertainty circle to fit. Preserve camera center, bearing and pitch.
3. Loss of usable GPS during disclosure ends the check immediately, hides position
   and guidance, and restores the original map. A new deliberate hold is required
   to reveal position again. This follows #148 and supersedes existing product
   requirements 33–34's continued countdown/reacquisition behavior for this change.
   Permission loss also terminates and restores under #148.
4. Provide three shared, repeatable moving-GPS schemes launching directly on
   the same active leg, isolated from normal flight data, with Position Check
   initially hidden and ready for manual activation.

John also approved the clarified temporary-map behavior on 2026-12-09:
save view A before activation; automatic zoom-out may produce B; manual gestures
may produce C; every exit restores A. Manual gestures stop automatic camera
adjustment for that check. These decisions are incorporated in the draft below.

## Approved product specification

The pilot can briefly reveal aircraft position while retaining the active leg as
the visual reference, then resume the exact chart context used before the check.
This draft extends the existing Position Check contract; it introduces no new
cockpit layout, guidance algorithm, flight-progression behavior or user setting.

### Representative scenarios

**Aircraft already visible**

Starting point: active leg on a real chart; usable GPS places the aircraft inside
the unobscured map.

1. Pilot holds Position Check for 0.5 seconds.
2. Aircraft position appears without any camera change.
3. Pilot releases; disclosure continues until its ten-second deadline or an exit.
4. Check ends; all disclosed information disappears and the pre-check context is
   restored.

**Aircraft outside the visible map**

Starting point: the same active leg, with usable GPS outside the displayed chart.

1. Pilot completes the hold.
2. Map zooms out just enough to show the aircraft, keeping center and rotation.
3. Pilot optionally pans and zooms to inspect position; automatic framing stops.
4. Pilot closes the check or waits for expiry; the original view returns,
   discarding both the automatic zoom and the temporary manual changes.

**Simulator fixture**

Starting point: developer selects one of the three shared fixture schemes.

1. Run on a supported simulator.
2. Cockpit opens with the supplied plan, active leg, chart and moving GPS ready.
3. Hold Position Check to inspect the selected on-track, off-track-visible or
   offscreen scenario; close or let it expire to compare restored framing.

### Observable requirements

- **PCMC-01 — Restoration:** Capture the complete map context before any
  disclosure-driven camera or callout change. Every terminal exit restores that
  context: center, zoom, bearing, pitch, focus, camera-control mode and selected
  callout, with identifying annotations intact. Cover manual close, signal loss,
  permission loss, expiry and existing lifecycle/active-leg termination paths.
- **PCMC-02 — Cleanup:** Remove every Position Check position, uncertainty and
  recovery element at exit. Do not reset timers, headings, ETA, reached status,
  flight progression or other unrelated active navigation state.
- **PCMC-03 — Visible aircraft:** When the complete aircraft marker fits within
  the unobscured chart with a small edge margin, reveal it without changing any
  camera property. Recovery intercept and the whole accuracy circle need not fit.
- **PCMC-04 — Offscreen aircraft:** Otherwise zoom out only as much as required
  for marker visibility. Preserve center, bearing and pitch. Do not zoom in or
  reframe to fit recovery guidance. This replaces existing requirement 24's
  aircraft-plus-intercept automatic framing for this change.
- **PCMC-05 — Fresh fixes:** Before a manual camera gesture, apply the same rule
  to fresh fixes: further zoom-out only when needed, without automatic zoom-in.
  Preserve the original restoration context throughout.
- **PCMC-06 — Manual control:** Allow pan/zoom during disclosure. After a manual
  camera gesture, stop automatic camera adjustment for that check, even if the
  aircraft moves offscreen. Do not extend the disclosure deadline. Discard these
  temporary camera changes on exit.
- **PCMC-07 — Activation/restart:** Initial and restart holds use 0.5 seconds,
  with visible progress and accepted haptic feedback. Activate at the threshold,
  without requiring release. A single continuous hold accepts one request; taps
  and incomplete holds do not disclose position. A new completed hold restarts
  one ten-second window without stacking timers or replacing the original
  restoration snapshot. It does not cancel the pilot's manual camera control.
- **PCMC-08 — GPS loss:** Loss of usable GPS or permission during disclosure ends
  the check and restores the map immediately. Returning GPS does not redisclose
  information without a new hold. This supersedes old requirements 33–34.
- **PCMC-09 — Fixtures:** Supply three shared schemes, each bundling the same
  flight plan/active leg with repeatable moving GPS and a usable chart, launching
  directly into active navigation with Position Check initially hidden. Isolate
  fixture data from normal flight data. Document launch and repeat/reset steps.
- **PCMC-10 — Fixture cases:** Provide (a) on/near-leg samples yielding On track;
  (b) samples more than 1 km laterally off-leg but fully visible in the initial
  map; (c) off-leg samples outside that map requiring automatic zoom-out. Establish
  these relationships on each baseline device/orientation, rather than assuming
  one coordinate offset proves visibility on every screen.
- **PCMC-11 — Compatibility:** Retain readiness, acquisition/cancellation/timeouts,
  ten-second disclosure, existing guidance semantics and cockpit controls except
  for the explicit changes above. Maintain scoped legibility, contrast, touch
  usability and Reduce Motion behavior.
- **PCMC-12 — Aircraft marker:** Use a clearly recognizable aircraft silhouette
  with a distinctive, attention-catching color that remains legible against real
  chart detail. Keep it compact enough to avoid obscuring operational information;
  use an outline or halo where needed for separation. Do not rely on color alone
  to identify the aircraft. Review the exact symbol, size and color in Figma
  against representative charts before approval. Preserve the existing distinction
  between trustworthy GPS course and unavailable course: a directional aircraft
  must not imply measured heading when course is unknown.

### Design coverage to review after product approval

Use the existing Position Check Figma file linked from the original spec. Review
pre-check, visible aircraft with unchanged camera, offscreen aircraft with minimal
zoom-out, manual pan/zoom, restart, each restoration exit and GPS failure.
Retain existing control treatment; show the changed framing, 0.5-second hold
interaction and proposed aircraft symbol/color. Compare marker options on actual
chart backgrounds, including dense chart detail and directional versus unknown
course states. Cover iPad portrait/landscape and iPhone Pro portrait within the
recorded validation scope. New direction nodes and scoped direction approval are
recorded below; see the subsequent approved Iteration 05 coverage.

No unresolved product questions identified; John approved this complete draft,
including the aircraft-marker addition, on 2026-12-09 ("Now I approve").
Detailed technical edge cases and fixture coordinates belong to the next stages.

## Figma

- Stable file: [NavigationFlight — Position Check](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu).
- Design status: `approved` for Iteration 05's feature-specific visual coverage
  by John in conversation, 2026-12-09 ("I approve");
  Iteration 04 remains `direction approved` for the feature-specific regions below.
- Expanded design: [Iteration 05 review and coverage inventory](POSITION-CHECK-MAP-CONTEXT_DESIGN.md).
- Candidate: [Iteration 04 · Map Context & Aircraft](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=68-8).
- Main slice: iPad Pro 11-inch portrait, default text size, before and during
  disclosure with aircraft already visible and unchanged chart framing.
- Before: [68:15](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=68-15).
- Active: [68:88](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=68-88).
- Proposed marker: generated editable aircraft vector, vivid pink, dark/white
  edges and translucent halo. Pink uses Apple's iOS/iPadOS 26 Accents/Pink token.
  Figma AI credits were used. John approved the new plane icon as part of the
  scoped main-screen direction on 2026-12-09.
- Existing approved before/active frames were cloned without changing originals.
  Iteration 04 text uses available SF Pro, matching the native system-font family;
  historical source frames use Inter. This proposal is not a runtime screenshot
  or proof of present-day whole-cockpit layout fidelity.
- Inspected export on 2026-12-09: 166 editable descendants; only the two chart
  backgrounds use raster content, with editable UI and aircraft overlays.
  Corrected halo opacity after inspecting the first export, then inspected the
  corrected export. No application build or simulator verification performed.
- Proposed requirements represented: PCMC-03, PCMC-07's shorter hold label,
  PCMC-12, with written restoration behavior for PCMC-01/06/08.
- Expanded coverage prepared in Iteration 05: offscreen zoom-out, manual gestures,
  restart, restoration/failure transitions, unknown-course marker and secondary
  layouts. Exact nodes and the requirement mapping appear in the linked review.
  Owner visual approval is recorded; static diagrams do not establish runtime timing,
  metric fixture displacement or camera correctness.
- Direction approver/date: John, 2026-12-09, in conversation. Approval applies
  only to Position Check's button, aircraft icon, Rejoin Active Leg guidance card
  and feature-specific presentation/behavior. The owner explicitly excludes all
  other lower-console controls and the surrounding map design from this approval:
  they are contextual illustrations and are not representative design targets.
  The unchanged camera framing illustrates the separately approved behavior;
  it does not approve the chart, map toolbar or whole cockpit layout.
- Preserve the current application's unrelated console controls, layout and map
  presentation. Do not implement the surrounding mockup or treat its historical
  source frames as a new approval through this task. Subsequent design coverage,
  tickets and rendered comparisons must carry this exact approval boundary.
- Complete paired-baseline approval: pending after remaining feature states and
  secondary layouts are reviewed. Main-screen direction approval alone does not
  approve those unreviewed states or authorize implementation.
- Shared product permalink: pending publication of this local planning document;
  no commit/push authorization has been supplied. Existing product-spec links
  above remain historical references, not approval of the new iteration.

![Iteration 04 before and active — unchanged map framing and proposed pink aircraft](assets/position-check-map-context/direction-04.png)

The preview shows the primary visible-aircraft case; every automatic and manual
camera change remains temporary under the approved product requirements.

## Inspected implementation evidence

Read-only source inspection at the baseline above, not runtime verification:

- `OfflineAviationMapView.focusPositionCheck` always fits aircraft and optional
  intercept, with no visibility guard. Cockpit initiates this on initial
  disclosure, not each subsequent sample update.
- Cockpit retains the first restoration snapshot across restart holds. Map
  recreation honors the saved camera directly only for user-controlled cameras;
  automatic cameras instead run normal leg framing. Exact restoration is therefore
  not guaranteed by the inspected path.
- Existing state transitions already request restoration on signal loss,
  permission loss, expiry and manual end. This does not prove rendered restoration.
- Initial and restart holds are independently configured as one second.
- Existing debug fixtures use finite events; the recovery fixture is approximately
  667 m off its equatorial leg, insufficient for the requested over-1-km scenario.
- The shared scheme supplies a GPX, but no dedicated Position Check scenarios.
  Existing launch helpers import a plan then require Start Leg; direct active-leg
  fixture launch remains proposed work.

## Figma

Design status: approved. Iteration 05 approved by John, 2026-12-09, following
the Iteration 04 feature-only direction. Stable file:
[Position Check](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu).
Exact approved state/component/device nodes and retained previews are listed in
the [design contract](POSITION-CHECK-MAP-CONTEXT_DESIGN.md#review-entry-points).
This committed planning package is the approved product/design/technical baseline.
The immutable revision URL will be recorded on the Figma index and published
issues after push; surrounding chart/console design remains excluded.

## Approval and handoff state

Product: approved by John, 2026-12-09. Design: Iteration 04 feature-specific
main-screen direction and Iteration 05 expanded feature coverage approved by John,
2026-12-09, with surrounding chart/console design excluded.
Technical: [approved by John, 2026-12-09](../technical/POSITION-CHECK-MAP-CONTEXT_TECHNICAL.md).
Tickets: [breakdown approved and published](position-check-map-context-tickets/README.md), 2026-12-09: fixtures #310 first, restoration #148, then #311–313. Implementation remains a separate authorization. No application changes, commits or pushes authorized by this plan.

### Delivery sequencing correction — 2026-12-09

John requested the shared simulator schemes before the behavior stories so each
increment can be tested. Story 5 therefore has no dependency on Stories 1–4 and
blocks their implementation acceptance. #148 remains the first behavior fix
after the schemes are available. This changes delivery order, not approved
product behavior or validation scope.

### Publication authorization — 2026-12-09

John explicitly authorized committing and pushing the approved planning package
("I approve continue with commit and push"). This authorizes publishing these
documents/assets and linking their immutable revision in Figma and the tickets;
implementation, PR creation and merge remain separate. Historical pending notes
in earlier design-stage sections describe those stages, not the current approval.
