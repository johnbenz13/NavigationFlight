# Story 2: Reveal the aircraft while preserving the leg reference

Status: breakdown approved by John, 2026-12-09. Published as [#311](https://github.com/johnbenz13/NavigationFlight/issues/311). Implementation remains unauthorized.

As a pilot, I see the aircraft without losing my current leg reference.

Start with original camera A and a usable fix. (1) Activate with a fully visible marker: camera remains byte-for-byte unchanged. (2) Repeat with an offscreen fix: zoom out only enough for the complete marker plus edge margin. (3) Receive fresh fixes, then manually pan/zoom: manual input stops all further automatic camera adjustment for this check. (4) End: restore A through Story 1.

![Target: visible, minimum zoom-out and temporary manual cameras](../assets/position-check-map-context/camera-05.png)

## Scope and acceptance

Requirements PCMC-03–06 and relevant PCMC-11. Current behavior fits aircraft and recovery intercept, moving/resizing the map even when the aircraft is already visible.

- [ ] Fully visible marker causes no camera setter or ownership/callout clearing.
- [ ] Offscreen marker causes minimum zoom-out with unchanged center, bearing and pitch; fit neither full uncertainty circle nor recovery endpoint.
- [ ] Fresh fixes permit further zoom-out only, never automatic zoom-in; manual gestures synchronously disable automatic adjustment until the check ends, including restart.
- [ ] Restore A after temporary B/C. Account for occluding guidance/chrome/callouts and rotated full marker footprint on each baseline device.
- [ ] Demonstrate minimality, not merely visibility, under supported pitch and asymmetric insets. If no zoom-only fit exists, report concrete conflict for owner decision; do not silently pan or accept an invented fallback.

Exact targets: visible 76:28/76:42, zoom-out 76:57, manual 76:71 and restore 76:85, all linked from design inventory. Existing map/card layouts are preserved.

Technical ownership: add pure PositionCheckViewportPolicy and candidate projection adapter using pinned MapLibre MLNMapProjection. Live camera must remain untouched during evaluation. Measure unobscured regions in map coordinates; proposed 12-point margin and 0.01 zoom/one-screen-point precision require implementation checks. Isolate feasible intervals before refinement because occlusions can be nonmonotonic. Replace focusPositionCheck fit-bounds path; leave other focus modes intact. Story 1 session owns sticky manual override and original snapshot.

Tests: deterministic visible/no-op, minimum zoom-out, subsequent fixes, occlusion, pitch/insets, manual override and cannot-fit policy cases; SDK integration against actual projected marker; real-chart screenshots plus measured camera values before/during/after. Verify ordinary map gestures and active-leg framing outside disclosure.

Blockers: Story 5 shared schemes available and Story 1 merged, for stable capture/restore and camera ownership interface. Exercise all three Story 5 schemes after this story; update viewport-policy documentation and map acceptance evidence.

## Authority, scope and delivery

Follow the [approved product requirements](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#approved-product-decisions), [design contract and state inventory](../POSITION-CHECK-MAP-CONTEXT_DESIGN.md) and [approved technical approach](../../technical/POSITION-CHECK-MAP-CONTEXT_TECHNICAL.md). These contain the full interfaces, failure rules and inspected test/helper inventory; this ticket narrows the implementation slice.

Baseline inspected: `f71186d0660fda7761e5a236d48e587382419559`. Named existing seams are inspected; new modules, constants and tests below are proposed additions, not implemented results. Preserve domain/data contracts, heading/ETA controls, timer, route progression, acquisition/readiness semantics and unrelated map restoration. No storage migration or dependencies.

Reuse the [validation scope record](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#validation-scope-record): iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait, default text size; relevant contrast, legibility, touch and Reduce Motion. Larger Text, new screen-reader audits and iPhone landscape excluded. Preserve existing scaling and labels. Build with Xcode BuildProject, run relevant focused tests, then the affected Routine selection after stable implementation; inspect exact methods/helpers before execution.

Only Position Check, its plane/neutral marker and Rejoin Active Leg presentation are design authority. Other console controls, chart styling and map toolbar are context only. Preserve them. Device feature targets: Figma [portrait 79:83](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-83), [landscape 79:108](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-108), [phone 79:133](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-133). Use measured existing cockpit layout; illustrations do not mandate new map geometry.

Before editing UI, satisfy the repository visual-contract gate. Retain exact-node versus simulator screenshots for affected states, actual SDK camera observations where relevant, test/build logs and `git diff --check`. Map every acceptance criterion to evidence in an issue comment. Human visual/product acceptance remains distinct and unchecked until explicitly received; planning design approval is not acceptance of an implementation. Close only after PR merge unless owner directs otherwise.

Implementation approval: **not granted by this draft**. Product, design and technical planning are approved; ticket breakdown/publication and implementation remain separate. Published portable spec/asset links must replace local draft links before marking ready for implementation. No source changes, app tests, builds or simulator verification have occurred during planning.
