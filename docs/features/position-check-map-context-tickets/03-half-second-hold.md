# Story 3: Reveal and restart Position Check with a half-second hold

Status: breakdown approved by John, 2026-12-09. Published as [#312](https://github.com/johnbenz13/NavigationFlight/issues/312). Implementation remains unauthorized.

As a pilot, I reveal my position promptly while accidental taps remain harmless.

Start ready with Position Check hidden. (1) Tap or hold below 0.5 seconds: no disclosure. (2) Hold through 0.5 seconds without releasing: activation occurs at threshold with progress/haptic. (3) Keep holding: only one activation. (4) During disclosure hold again: one restart resets the single ten-second window while preserving original A and any manual camera override. A normal active tap still ends the check.

![Target: ready, hold, active, restart and failure controls](../assets/position-check-map-context/controls-05.png)

## Scope and acceptance

Requirements PCMC-07 and control portion of PCMC-11. Existing one-second activation/restart and progress become a shared 0.5-second policy.

- [ ] Initial/restart threshold and copy consistently use 0.5 seconds; activation happens before release.
- [ ] Short contacts disclose nothing; continuous hold accepts once; restart does not also trigger tap-to-end or create parallel deadlines.
- [ ] Preserve acquisition/cancel/timeout/retry and permission remedies, including initial Allow Location versus denied Open Settings.
- [ ] Progress/haptic remains usable with Reduce Motion; animation is not the timing source.

Exact targets: control set 77:144; ready 77:28, holding 77:37, active 77:67, restart 77:76. Acquisition/cancel/failure variants 77:48/57/87/96/106/115/124/133 are inventoried in approved design. Reuse existing SwiftUI control structure, 20-point movement tolerance and platform permission flow; apply approved title/detail styling (14 bold/11 medium) and scoped colors from design contract without restyling adjacent controls.

Technical ownership: PositionCheckControl gesture arbitration/shared duration; existing coordinator monotonic deadline and generation handling. No new timer service. Restart uses existing session, never captures B or clears manual override.

Tests: deterministic policy/deadline and coordinator restart coverage; UI 0.25-second rejection, 0.65-second activation before release, two-second contact only once, active tap/end and hold/restart arbitration. Retain existing readiness/cancellation lifecycle tests and check touch targets/progress on all baseline layouts.

Blockers: Story 5 schemes available for incremental testing and Story 1 merged to verify restart retains original context. Story 2 is not a prerequisite. Update activation copy/timing documentation and control-state evidence.

## Authority, scope and delivery

Follow the [approved product requirements](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#approved-product-decisions), [design contract and state inventory](../POSITION-CHECK-MAP-CONTEXT_DESIGN.md) and [approved technical approach](../../technical/POSITION-CHECK-MAP-CONTEXT_TECHNICAL.md). These contain the full interfaces, failure rules and inspected test/helper inventory; this ticket narrows the implementation slice.

Baseline inspected: `f71186d0660fda7761e5a236d48e587382419559`. Named existing seams are inspected; new modules, constants and tests below are proposed additions, not implemented results. Preserve domain/data contracts, heading/ETA controls, timer, route progression, acquisition/readiness semantics and unrelated map restoration. No storage migration or dependencies.

Reuse the [validation scope record](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#validation-scope-record): iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait, default text size; relevant contrast, legibility, touch and Reduce Motion. Larger Text, new screen-reader audits and iPhone landscape excluded. Preserve existing scaling and labels. Build with Xcode BuildProject, run relevant focused tests, then the affected Routine selection after stable implementation; inspect exact methods/helpers before execution.

Only Position Check, its plane/neutral marker and Rejoin Active Leg presentation are design authority. Other console controls, chart styling and map toolbar are context only. Preserve them. Device feature targets: Figma [portrait 79:83](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-83), [landscape 79:108](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-108), [phone 79:133](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-133). Use measured existing cockpit layout; illustrations do not mandate new map geometry.

Before editing UI, satisfy the repository visual-contract gate. Retain exact-node versus simulator screenshots for affected states, actual SDK camera observations where relevant, test/build logs and `git diff --check`. Map every acceptance criterion to evidence in an issue comment. Human visual/product acceptance remains distinct and unchecked until explicitly received; planning design approval is not acceptance of an implementation. Close only after PR merge unless owner directs otherwise.

Implementation approval: **not granted by this draft**. Product, design and technical planning are approved; ticket breakdown/publication and implementation remain separate. Published portable spec/asset links must replace local draft links before marking ready for implementation. No source changes, app tests, builds or simulator verification have occurred during planning.
