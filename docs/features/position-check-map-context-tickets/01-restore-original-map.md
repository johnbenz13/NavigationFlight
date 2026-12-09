# Story 1: Restore the original map after every Position Check exit

Status: breakdown approved by John, 2026-12-09. Published as [#148](https://github.com/johnbenz13/NavigationFlight/issues/148). Implementation remains unauthorized.

As a pilot checking my position during an active leg, I return to the same usable map when the check ends.

Starting condition: real-chart active leg, settled camera A and identifying annotations, with automatic framing or a manually selected camera/callout.

1. Hold Position Check; disclose a usable GPS fix.
2. Optionally pan/zoom, then end by tap, signal loss, permission loss or ten-second expiry.
3. Observe immediate GPS cleanup and settled original A, including framing, padding, ownership and identifying annotations.

Actual bug: ending can recreate/refit the map and lose its original usable framing. Expected: restore the captured original, never an intermediate check camera.

![Target: original A and restored A; schematic, not runtime evidence](../assets/position-check-map-context/camera-05.png)

## Scope and acceptance

Reuse/enrich existing [#148](https://github.com/johnbenz13/NavigationFlight/issues/148), preserving its reconciliation trace and all four exits; do not create a duplicate. Requirements PCMC-01, 02, 08 and restoration portion of 06/11.

- [ ] Capture the actual settled renderer camera once before asynchronous work; retain original context through restart/manual changes and renderer attachment.
- [ ] All four exits restore A and identifying annotations, remove plane/accuracy/recovery overlays and preserve unrelated active navigation state.
- [ ] GPS/permission loss ends immediately without remaining countdown or automatic redisclosure. Cover background/tab/flight-completion terminal paths too.
- [ ] Cancellation/rejection before disclosure discards tentative capture without undoing normal acquisition-time camera changes.
- [ ] Real-chart before/after evidence covers automatic and manual contexts on all baseline devices/orientations.

Design: [A 76:19](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-19), [restored A 76:85](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-85), loss controls 77:115/77:124 and empty overlay 78:134 (exact links in design inventory). No new surrounding layout.

Technical ownership: retain PositionCheckState/Coordinator eligibility and timers. Add scene-owned PositionCheckMapCameraSession in CockpitView; capture via renderer attachment, preserve semantic callout/focus and SDK padding/insets. Apply in-place restoration in OfflineAviationMapView rather than identity recreation; generation tokens reject stale camera/focus/animation callbacks. Acknowledge restoration only after application, matching request identity. No Undo/recovery-entry redesign.

Tests: extend PositionCheckStateTests, PositionCheckCoordinatorTests and AviationMapPositionDisclosureTests for four exits, restart/original identity, loss/no redisclosure and stale completions. Extend actual-camera UI observation to padding/annotations/overlay cleanup, with real plan and injected geographically aligned GPS. Preserve current lifecycle UI tests listed in technical proposal. Existing UI fixture helpers may be extended minimally for these checks; use Story 5 shared launch schemes for owner testing and real-chart evidence after this story.

Blocker: Story 5 merged and its three shared schemes available. Deliver as the first behavior fix per owner request. Related #163 and #164 remain separate; retry is not expanded. Update issue #148 evidence and relevant restoration documentation.

## Authority, scope and delivery

Follow the [approved product requirements](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#approved-product-decisions), [design contract and state inventory](../POSITION-CHECK-MAP-CONTEXT_DESIGN.md) and [approved technical approach](../../technical/POSITION-CHECK-MAP-CONTEXT_TECHNICAL.md). These contain the full interfaces, failure rules and inspected test/helper inventory; this ticket narrows the implementation slice.

Baseline inspected: `f71186d0660fda7761e5a236d48e587382419559`. Named existing seams are inspected; new modules, constants and tests below are proposed additions, not implemented results. Preserve domain/data contracts, heading/ETA controls, timer, route progression, acquisition/readiness semantics and unrelated map restoration. No storage migration or dependencies.

Reuse the [validation scope record](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#validation-scope-record): iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait, default text size; relevant contrast, legibility, touch and Reduce Motion. Larger Text, new screen-reader audits and iPhone landscape excluded. Preserve existing scaling and labels. Build with Xcode BuildProject, run relevant focused tests, then the affected Routine selection after stable implementation; inspect exact methods/helpers before execution.

Only Position Check, its plane/neutral marker and Rejoin Active Leg presentation are design authority. Other console controls, chart styling and map toolbar are context only. Preserve them. Device feature targets: Figma [portrait 79:83](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-83), [landscape 79:108](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-108), [phone 79:133](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-133). Use measured existing cockpit layout; illustrations do not mandate new map geometry.

Before editing UI, satisfy the repository visual-contract gate. Retain exact-node versus simulator screenshots for affected states, actual SDK camera observations where relevant, test/build logs and `git diff --check`. Map every acceptance criterion to evidence in an issue comment. Human visual/product acceptance remains distinct and unchecked until explicitly received; planning design approval is not acceptance of an implementation. Close only after PR merge unless owner directs otherwise.

Implementation approval: **not granted by this draft**. Product, design and technical planning are approved; ticket breakdown/publication and implementation remain separate. Published portable spec/asset links must replace local draft links before marking ready for implementation. No source changes, app tests, builds or simulator verification have occurred during planning.
