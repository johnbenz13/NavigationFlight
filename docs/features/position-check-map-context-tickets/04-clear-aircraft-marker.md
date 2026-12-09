# Story 4: Recognize the disclosed aircraft clearly on the chart

Status: breakdown approved by John, 2026-12-09. Published as [#313](https://github.com/johnbenz13/NavigationFlight/issues/313). Implementation remains unauthorized.

As a pilot, I distinguish the disclosed aircraft and its usable GPS course quickly.

Start a check with usable course on a representative chart. (1) Inspect the vivid pink top-down aircraft with dark/white contrasting edges and restrained halo. (2) Change course: the nose follows true GPS course with map alignment. (3) Make course unusable while position remains usable: show the approved neutral marker, never a misleading directional plane. (4) End: all disclosure layers disappear.

![Target: aircraft, neutral marker and existing guidance outcomes](../assets/position-check-map-context/recovery-05.png)

## Scope and acceptance

Requirements PCMC-12 and marker/guidance presentation portion of PCMC-11.

- [ ] Replace blue SF airplane/location fallback with approved silhouette and neutral presentation, preserving source/layer identities and cleanup.
- [ ] Recognizable 40-point plane matches vector component, pink fill and contrasting edges; restrained halo matches approved opacity, not an enlarged position-fit target.
- [ ] True usable GPS course controls direction, never magnetic suggested heading; nil/unusable course uses neutral dot with outline.
- [ ] Rejoin Active Leg matches approved feature card; preserve on-track, unknown-course, unavailable-intercept/extreme-displacement messages and existing guidance math. No invented course/time.

Exact targets: plane component [76:9](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-9), source 67:6; recovery 78:52, on-track 78:77, neutral 78:92, failure 78:104/119, no overlay 78:134. Card remains 284-point target where space permits, existing adaptive insets (regular 20/80, compact 12/58) and hierarchy; darker approved orange heading, not new surrounding console design. Exact component IDs and device subregions are retained in design inventory/JSON.

Technical ownership: export approved vector to a reusable native asset and update OfflineAviationMapView annotation rendering/GPSDisclosureOverlay mapping. No raster-generated replacement, SF-symbol substitution or guidance algorithm changes. Maintain 40-point footprint contract for viewport policy.

Tests: asset existence/rendering, true-course rotation and neutral selection, stable layer identifiers and cleanup; screenshot comparison to exact approved nodes over actual chart on all baseline layouts. Assess relevant legibility/contrast/non-color shape distinction and Reduce Motion. Human rendered-match approval remains outstanding until delivered.

Blocker: Story 5 schemes available for incremental visual testing. Schedule after #148 per owner priority. Coordinate the documented marker footprint with Story 2. Update asset provenance and visual evidence references.

## Authority, scope and delivery

Follow the [approved product requirements](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#approved-product-decisions), [design contract and state inventory](../POSITION-CHECK-MAP-CONTEXT_DESIGN.md) and [approved technical approach](../../technical/POSITION-CHECK-MAP-CONTEXT_TECHNICAL.md). These contain the full interfaces, failure rules and inspected test/helper inventory; this ticket narrows the implementation slice.

Baseline inspected: `f71186d0660fda7761e5a236d48e587382419559`. Named existing seams are inspected; new modules, constants and tests below are proposed additions, not implemented results. Preserve domain/data contracts, heading/ETA controls, timer, route progression, acquisition/readiness semantics and unrelated map restoration. No storage migration or dependencies.

Reuse the [validation scope record](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#validation-scope-record): iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait, default text size; relevant contrast, legibility, touch and Reduce Motion. Larger Text, new screen-reader audits and iPhone landscape excluded. Preserve existing scaling and labels. Build with Xcode BuildProject, run relevant focused tests, then the affected Routine selection after stable implementation; inspect exact methods/helpers before execution.

Only Position Check, its plane/neutral marker and Rejoin Active Leg presentation are design authority. Other console controls, chart styling and map toolbar are context only. Preserve them. Device feature targets: Figma [portrait 79:83](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-83), [landscape 79:108](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-108), [phone 79:133](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-133). Use measured existing cockpit layout; illustrations do not mandate new map geometry.

Before editing UI, satisfy the repository visual-contract gate. Retain exact-node versus simulator screenshots for affected states, actual SDK camera observations where relevant, test/build logs and `git diff --check`. Map every acceptance criterion to evidence in an issue comment. Human visual/product acceptance remains distinct and unchecked until explicitly received; planning design approval is not acceptance of an implementation. Close only after PR merge unless owner directs otherwise.

Implementation approval: **not granted by this draft**. Product, design and technical planning are approved; ticket breakdown/publication and implementation remain separate. Published portable spec/asset links must replace local draft links before marking ready for implementation. No source changes, app tests, builds or simulator verification have occurred during planning.
