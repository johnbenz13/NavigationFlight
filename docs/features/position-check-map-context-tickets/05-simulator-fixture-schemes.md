# Story 5: Launch repeatable on-track, visible off-track and offscreen flights

Status: breakdown approved by John, 2026-12-09. Published as [#310](https://github.com/johnbenz13/NavigationFlight/issues/310). Implementation remains unauthorized.

As the owner testing on a simulator, I select a shared scheme and immediately get the active leg and moving simulated GPS needed to check Position Check.

Select each scheme, run, then hold Position Check manually. The same real-chart flight plan/first leg and initial camera produce respectively On track, over 1 km lateral displacement still fully visible, and off-leg position outside the displayed map. Repeat/relaunch without editing files or enabling GPX playback.

![Target outcome relationships; fixture geometry must be measured in simulator](../assets/position-check-map-context/camera-05.png)

## Scope and acceptance

Requirements PCMC-09–10 and fixture isolation portion of PCMC-11.

- [ ] Shared schemes: NavigationFlight — Position Check On Track; NavigationFlight — Position Check Off Track Visible; NavigationFlight — Position Check Offscreen.
- [ ] Each supplies the unchanged llhz-llib-via-jerusalem flight plan, starts first leg Shefayim→Reading, enters cockpit without startup walkthrough and leaves Position Check initially hidden.
- [ ] Fresh repeatable moving GPS at 1 Hz continues while monitoring; no stale finite-stream ending and no dependence on Xcode GPX playback.
- [ ] Same initial camera and plan across scenarios; verify complete-marker visibility and >1 km predicate on all baseline devices/orientations, before automatic adjustment. On-track samples actually yield On track.
- [ ] Fresh launch resets all isolated plan/settings/recording/recovery/chart/map storage; normal app data and ordinary/Release scheme behavior are unaffected. Invalid requested fixture fails visibly rather than falling back to live GPS.
- [ ] Document scheme selection, reset, scenario expectations and source of truth. Schemes are delivered before Stories 1–4 and usable to test each increment. Fixture acceptance does not depend on the new behavior fixes; record current known defects without requiring their resolution here.

No new product UI. Approved outcome nodes 76:28, 76:42 and 76:57 govern disclosure relationship only; diagrams do not validate geometry. Existing launch/configuration patterns are reused, not a new fixture picker.

Technical ownership: new debug/simulator PositionCheckNavigationFixture parsed before store creation, separate repeating AircraftLocationSource adapter with bounded buffering/cancellation and injected clock. Reuse base64 Root plan-import hook with payload generated/checked against `fixtures/FlightRecords/llhz-llib-via-jerusalem/flight-plan.fplnav`; no absolute host path. Scenario environment NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE values on-track/off-track-visible/offscreen. One launch identity feeds all storage hooks. No inherited GPX on these schemes. Keep existing finite source fixtures unchanged. Common automatic initial camera midpoint/zoom 10.5, offsets 1.5/40 km are provisional: tune using measured full-marker predicates without changing camera per scenario. Keep bounded midleg replay away from automatic leg completion and derive consistent course/speed/fresh receipt timestamps.

Tests: fixture plan-payload consistency, scheme/resource checks, scenario geometry, repeating freshness, cancellation, bounded stream, isolation/reset and nonfixture/Release behavior; simulator launch each shared scheme across baseline devices and capture pre-check values plus outcome. Run configuration checks and Xcode build; retain final integrated restoration/framing/hold/marker evidence after prerequisite stories merge.

Blockers: none. Deliver first, before #148 and Stories 2–4. Use existing launch/import/map seams and keep fixture bootstrap independent of future camera-session changes. Validate plan, active leg, fresh replay, initial visibility relationships and isolation against current behavior. Offscreen/visible classification is measured before activation, so current automatic reframing does not block fixture acceptance. Each subsequent story supplies its own behavior acceptance using these schemes; final integration is recorded with the last behavior story, not a prerequisite for this one. Update fixture runbook and scheme documentation.

## Authority, scope and delivery

Follow the [approved product requirements](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#approved-product-decisions), [design contract and state inventory](../POSITION-CHECK-MAP-CONTEXT_DESIGN.md) and [approved technical approach](../../technical/POSITION-CHECK-MAP-CONTEXT_TECHNICAL.md). These contain the full interfaces, failure rules and inspected test/helper inventory; this ticket narrows the implementation slice.

Baseline inspected: `f71186d0660fda7761e5a236d48e587382419559`. Named existing seams are inspected; new modules, constants and tests below are proposed additions, not implemented results. Preserve domain/data contracts, heading/ETA controls, timer, route progression, acquisition/readiness semantics and unrelated map restoration. No storage migration or dependencies.

Reuse the [validation scope record](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#validation-scope-record): iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait, default text size; relevant contrast, legibility, touch and Reduce Motion. Larger Text, new screen-reader audits and iPhone landscape excluded. Preserve existing scaling and labels. Build with Xcode BuildProject, run relevant focused tests, then the affected Routine selection after stable implementation; inspect exact methods/helpers before execution.

Only Position Check, its plane/neutral marker and Rejoin Active Leg presentation are design authority. Other console controls, chart styling and map toolbar are context only. Preserve them. Device feature targets: Figma [portrait 79:83](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-83), [landscape 79:108](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-108), [phone 79:133](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-133). Use measured existing cockpit layout; illustrations do not mandate new map geometry.

Before editing UI, satisfy the repository visual-contract gate. Retain exact-node versus simulator screenshots for affected states, actual SDK camera observations where relevant, test/build logs and `git diff --check`. Map every acceptance criterion to evidence in an issue comment. Human visual/product acceptance remains distinct and unchecked until explicitly received; planning design approval is not acceptance of an implementation. Close only after PR merge unless owner directs otherwise.

Implementation approval: **not granted by this draft**. Product, design and technical planning are approved; ticket breakdown/publication and implementation remain separate. Published portable spec/asset links must replace local draft links before marking ready for implementation. No source changes, app tests, builds or simulator verification have occurred during planning.
