# Flight Summary — bottom panel and expanding map

Status: `direction approved` for the primary iPad screen, 2026-12-03.
Owner: John. Primary direction accepted for task publication and coding-agent
handoff. Responsive/state coverage revision 02 is proposed for review; explicit
paired-baseline approval remains pending. Application baseline: PR #278,
`959081b5e9fa7bb3089b727b9a1e5a199495e592` (resolved R1/R2).

## Summary

Use the available Flight Summary screen height for the historical map. Keep the
four summary indicators and Open Debrief action anchored above the bottom safe
area, so a taller window gives the pilot a larger map rather than unused space
below the action.

John requested this revision after reviewing the current summary on iPad.
This document amends the presentation of FC-014/016/027 in the
[approved completion specification](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md).
The [delivered summary](COMPLETED-FLIGHT-SUMMARY_DELIVERY.md) remains the
implementation baseline until the new paired direction is approved and built.

## Behavior

1. The Flight Completed summary occupies the available app content viewport,
   respecting system bars and safe areas. The app does not resize its window or
   switch into a separate map-only mode.
2. Return to Flight, completion identity, planned route endpoints, and date remain
   at the top. Return to Flight stays available without scrolling the map.
3. A bottom panel contains the four existing indicators in their established
   order: estimated takeoff, estimated landing, airborne duration, and recorded
   distance. The completion-method explanation and Open Debrief action remain
   grouped with these values. Open Debrief is the last action in this panel and
   stays above the bottom safe area.
4. The bottom panel remains anchored to the bottom as the window grows. It does
   not float halfway up a tall screen. There is no large spacer below Open
   Debrief; normal content insets and system safe-area clearance remain.
5. The historical map fills the space between the header and bottom panel,
   including its title and planned/recorded/coverage legend. Its height follows
   available space rather than a fixed width-to-height ratio. Increasing the
   window height increases the map area while retaining readable indicators and
   reachable actions.
6. The chart fills the map viewport without stretching its geography. Fit the
   available planned route and retained track to this viewport; chart coverage
   limitations stay honest. An unavailable chart does not fabricate map content.
7. Endpoint tags, route, track and legend remain distinguishable and readable.
   Complete planned departure/destination labels stay inside the initial fitted
   map bounds for north/south and east/west routes, including after resizing.
   Panning and zooming the map do not move the bottom panel.
8. The same layout rule applies to normal, late, manual, missing-endpoint and
   partial-track completions. Missing physical estimates remain Unavailable;
   partial distance and track gaps remain explicit. Values do not change because
   the map becomes larger. Long names, including Hebrew names, wrap without
   obscuring controls or reversing departure/destination meaning.
9. At supported default-size reference viewports, the four indicators and Open
   Debrief remain visible without scrolling. Compact widths may use two rows of
   indicators. At constrained window heights, retain legible content and at least
   44 pt actions: the map yields space first; if everything cannot fit, summary
   details may scroll within their region while Return and Open Debrief remain
   reachable. The proposed constrained reference is 495×600 pt: retain a 120 pt chart,
   scroll only the indicators/method region, and keep Return and Open Debrief
   outside that region. This proposal awaits paired-baseline approval.
10. iPad Pro 11-inch portrait is the main-screen direction target. After explicit
    direction approval, expand coverage to iPad landscape, iPhone 16 Pro portrait,
    390/440 pt compact adaptations and relevant iPad window resizing. iPhone
    landscape, Larger Text variants and new screen-reader gates remain outside
    the current owner scope. Existing scaling behavior is preserved.
11. Navigation and evidence contracts remain unchanged: durable completion only;
    historical rather than live guidance; no inferred arrival airport; Return
    leaves recording ended; explicit review preserves pilot panels; Debrief
    loading/cancel/failure/return does not mutate the Flight. Map fitting remains
    immediate under Reduce Motion, without celebratory motion or camera flyovers.
12. Continue This Flight remains the separate #272 slice. Its absence from this
    #271 summary direction does not withdraw its approved future behavior. Adding
    it later must reconcile the bottom panel rather than silently displacing the
    pinned Debrief action.

## Figma

- Stable file: [Flight Completion and Detected Phases](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq).
- Existing approved baseline: Direction 02 revision 02, John, 2026-12-01;
  [index22:700](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=22-700).
- Layout pair status: `changes requested`; replacement Direction 03 primary
  direction: `direction approved` by John, 2026-12-03, following review and his
  request to update the task and hand it to the coding agent. Full responsive/state
  design and final implemented visual acceptance are not implied.
- Candidate: Direction 03 — expanding map and bottom panel, iPad portrait.
  [Main screen35:27](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=35-27)
  and [review index36:47](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=36-47).
  The primary reference has a 786×657 pt map, compared with 786×430 pt previously,
  and a 216 pt bottom panel with 24 pt clearance to the screen edge. These are
  reference-frame measurements; runtime content and safe areas govern adaptation.
- Coverage revision 02: [review index45:192](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=45-192).
  Editable responsive/state references extend the accepted primary; they are
  proposed, not approved. The shared draft is on
  `feature/flight-summary-bottom-anchored-layout`. The full product amendment is
  [published in issue #271](https://github.com/johnbenz13/NavigationFlight/issues/271)
  for coding-agent handoff. The Figma index links to the shared immutable
  repository amendment revision; final paired-baseline approval remains pending.

## Coverage revision 02 — proposed pair

All references use default system text size and retain shared metric instances,
Apple controls and SF Pro. Only chart artwork is raster. Reference frame sizes
include illustrative system bars; runtime safe areas determine content geometry.

- Accepted primary: `35:27`, iPad portrait 834×1210, map 786×657.
- [Landscape `40:499`](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=40-499):
  1210×834, four metrics in one row, detected ending; map 1162×281.
- [Phone `40:565`](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=40-565):
  402×874, two metric rows, late confirmation; map 370×185.
- [Narrow/manual `40:644`](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=40-644):
  390×844, all estimates/distance Unavailable, no recorded track; map 358×137.
  The mockup uses explicitly synthetic West → East planned points.
- [Wide/partial `40:723`](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=40-723):
  440×956, partial distance, true separated track path; map 408×267.
- [Resize/Hebrew `40:803`](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=40-803):
  495×948, role-labelled long Hebrew endpoints in header and map; map 463×277.
- [Constrained `40:872`](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=40-872):
  495×600, 463×120 map showing synthetic West → East planned points and a
  clipped vertical details scroll viewport. Return and
  50 pt Open Debrief remain outside it. Scrolling reveals remaining indicators
  and method; it never scrolls the whole screen or moves the map/actions.
- [Missing/unavailable `40:942`](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=40-942):
  834×1210, unavailable endpoints/chart/values with no fabricated geography.

R3 correction: the six responsive maps now use chart-only viewports composed from
real `navigation-north.pmtiles` tiles in Web Mercator, at one uniform geographic
scale per viewport. Editable planned route, recorded track, markers and tags use
the same coordinate transform. Each raster exactly matches its viewport at 2×
resolution; no cropped reference bitmap is stretched or repeated. Source hashes,
tile coordinates and viewport transforms are retained in the
[chart provenance](../evidence/issue-271/layout-proposal/chart-source/provenance.json).

The earlier cropped artwork was insufficient for these camera extents. Its edges
are an off-screen mockup limitation, not evidence of actual bundled-map coverage.
The earlier gray-margin rule and added “Outside bundled chart shown in gray”
legend are withdrawn. No new outside-coverage product state or label is proposed;
any such state would need separate evidence from the chart source's real bounds
and reconciliation with behavior 6. The narrow manual and constrained mockups use
clearly labelled synthetic West → East planned points; north/south route coverage
remains represented in the other references. This fixture choice establishes no
runtime camera limit or restriction on user routes. A north/south route in the
120 pt map is not demonstrated by this mockup: the attempted camera extent
exceeded suitable source content. This remains an off-screen artwork/coverage
limitation, not an approved fallback. All north/south and east/west runtime cases,
including constrained resizing, remain required and unverified. Map labels
must fit their measured bounds at initial display and after resizing; both
north/south and east/west R1 regression cases remain runtime requirements.
Illustrative physical values are not defaults: the current journal still supplies
no takeoff estimate, so takeoff and airborne duration remain Unavailable.

Unchanged state authorities remain Direction 02: completion-method variations
`17:766` (detected, late, pilot-confirmed) and ending/recovery/failure board
`15:502`. These references do not introduce continuation (#272) or detector
activation (#273). Debrief loading/cancel/failure/retry/return retains the existing
read-only destination. Summary read failure/pending retry intent must preserve
Map tools, ended Return and Charts as fixed in R2; no replacement error flow is
proposed. Human approval must cover this inherited behavior as well as new frames.

The single [acceptance matrix and verification ledger](../evidence/issue-271/README.md)
records design inspection separately from application verification. Static Figma
inspection does not establish camera fitting, scroll/resize interaction, touch
behavior, contrast in the app or Reduce Motion. Those checks remain pending for
this amendment; earlier passing domain/R2 checks may be reused only while their
inputs and behavior remain unchanged.

## Approval gate

Primary direction approval is retained. Coverage revision 02 and this specification
are **in review**, awaiting John's explicit approval as one pair under the
[product/Figma workflow §§7–8](../workflows/PRODUCT-SPEC-FIGMA-WORKFLOW.md).
No application source changes, new runtime verification or implemented visual acceptance are
claimed. Implementation approval, final human acceptance, PR approval, merge and
issue closure remain separate decisions.
