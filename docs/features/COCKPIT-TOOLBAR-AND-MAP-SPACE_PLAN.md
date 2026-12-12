# Cockpit toolbar and map space

Status: product and reviewed Figma design set approved by John, 2026-12-11.
Technical approach and four-story breakdown approved; published as #320–#323. Earlier rejected phone adaptations remain superseded.
Planning only. John authorized committing/pushing the planning documents and
publishing the approved four issues on 2026-12-12. Application implementation
and PR creation remain unauthorized. Earlier restrictive statements are historical.

## Outcome

Give pilots more usable map area and clearer cockpit controls on iPad and iPhone
Pro portrait. Remove the full-width map header, consolidate map display controls,
keep current-flight charts directly accessible, and allow the iPhone console to
collapse without hiding its timer or primary action.

## Decisions and stage

John approved the following directions in the planning conversation on 2026-12-11:

- Remove the full-width header and compare two placements for leg identity before
  choosing: a small top-center map capsule, or the existing console header.
- Add no console row on iPhone. Include an iPhone collapsed console retaining the
  timer, current primary action and an expand control.
- Combine map selection and overlay options under a single layers button.
- Keep a dedicated cockpit chart button and the existing pencil appearance.
- With no explicit chart selection, show departure procedures and departure
  circuit charts before the first Start leg; after navigation starts, show arrival
  procedures and arrival circuit charts. Explicit selections replace these
  defaults; the cockpit window shows only selected charts.
- Permit chart selection in Flight Plan review before loading and during a Flight.
  Remember selections per Flight Plan, carry them into a Flight, and remember
  changes during a Flight for future loads of that plan.
- iPhone starts expanded and remembers the pilot's explicit collapse/expand
  choice across visits and relaunches (subsequent owner approval in this session).
- Quick-access selection can include any catalog chart, offering departure and
  arrival charts first (subsequent owner approval in this session).
- Add a Settings choice for cockpit toolbar visibility: visible by default, or
  displayed only upon a map tap (subsequent owner instruction in this session).
  The approved reveal/dismissal lifecycle is recorded below.
- Removing the last explicit chart selection restores the current phase's defaults
  (subsequent owner approval in this session).
- Existing catalog roles supply the required chart classification. Investigation
  below found sufficient metadata; no cross-repository producer change is needed.
- Retain unavailable selected charts with an explanation and retry/replacement
  access; do not silently substitute another chart (subsequent owner approval).
- In tap-only mode, an empty-map tap reveals the toolbar; hide it after four
  seconds without interaction and keep it visible while a toolbar panel is open.
  Waypoint taps retain their existing behavior (subsequent owner approval).
- If the default chart is unavailable, show an explanatory state and a way to
  choose charts.
- Default-chart phase changes once per Flight, on its first explicit Start leg;
  later ready legs do not restore departure defaults. Matching charts are
  deduplicated by chart identity. Keep an already-open chart viewer undisturbed;
  use the new defaults when the cockpit chart window is next opened. John
  approved this complete phase-based proposal in the latest planning exchange.
- Remove Inspect Flight Plan from cockpit tools. Preserve the existing app-section
  route to the current Flight Plan if baseline inspection confirms it.
- Geolocated charts and new reporting-point/CVFR overlays are future work.
- Collapsed iPhone console retains timer, primary action and expand control;
  secondary actions (including Position Check and destination identification)
  require expansion. Existing alerts and confirmation prompts remain visible
  regardless of collapse state (latest owner approval).
- On iPad Cockpit, extend the map behind the native floating tab bar and remove
  the full-width white strip currently occupying that area. Keep the native
  sidebar-adaptable navigation and accept map occlusion beneath the bar itself
  (latest owner request). Apply to iPad portrait and landscape; do not change
  backgrounds in unrelated app sections.

John explicitly approved the product draft in this conversation on 2026-12-11
(“I approve”), after CT-13 and collapsed-console behavior were recorded.
John subsequently selected version B (leg identity in the existing console header),
with requested restoration of red Recording icon/text/chevron and blue, correctly
aligned Frequency Plan. These are corrections to surrounding baseline treatment,
not a new product behavior or a request to change recording semantics.
John also approved B06 original iPhone console restoration in the latest
“I approve” exchange. Next: review the remaining design candidates linked in
[the design review inventory](cockpit-toolbar-and-map-space/DESIGN-REVIEW.md).

## Representative scenarios

### Regain map space during a leg

Starting point: a loaded Flight with an active leg, iPhone Pro portrait.

1. The pilot collapses the lower console.
2. The map uses the released space; the timer and current primary action remain
   usable with a direct expand control.
3. The pilot expands the console to inspect its remaining instruments.

Result: presentation changes without affecting timing, reporting or progression.

### Prepare cockpit charts

Starting point: Flight Plan review before loading, with charts available.

1. The pilot selects charts for cockpit quick access.
2. The pilot loads the Flight Plan and opens the cockpit chart button.
3. The window contains only the selected charts.
4. During the Flight, the pilot changes the selection in Flight Plan review.
5. The cockpit window reflects the new selection; a future load remembers it.

Result: relevant charts stay close at hand without browsing the full chart library.

### Use phase-based default charts

Starting point: a loaded Flight Plan without an explicit quick-access selection.

1. The pilot opens the cockpit chart button.
2. Before the first Start leg, the window offers departure procedures and circuit
   charts for the departure aerodrome.
3. After the first Start leg, the next opening offers arrival procedures and
   circuit charts for the arrival aerodrome. Later ready legs keep these defaults.
4. If no matches exist, the pilot sees an explanation and can choose charts.

Result: missing chart data does not silently substitute an unrelated chart.

## Draft behavior requirements

1. **CT-01 — Header removal.** The normal cockpit does not show the full-width
   status/leg/route/actions header over the map. Status remains available in the
   expanded console. Leg identity remains available in the chosen design.
2. **CT-02 — Identity comparison.** Design review compares top-center From → To
   and existing-console-header From → To using the same Flight and map context.
   Include iPhone expanded and collapsed variants, long Hebrew names, iPad
   portrait and its landscape side-rail adaptation. No new iPhone console row.
3. **CT-03 — Direct actions.** Provide distinct icon-only controls for fitting
   the current leg, focusing the arrival waypoint, map display, cockpit charts
   and route amendment. Preserve focus behavior and amendment eligibility.
   Final icons and grouping await design. Settings offers Always visible
   (default) or Show on map tap. The latter reveals the toolbar on an empty-map
   tap, hides it after four seconds without interaction, and retains it while a
   toolbar panel is open. Preserve waypoint-tap behavior and map gestures.
4. **CT-04 — Map display.** One layers control provides map selection and overlay
   controls in clearly separated groups. Drift lines remain available. Do not add
   future overlays merely to populate the panel.
5. **CT-05 — Amendment.** Preserve the pencil appearance and existing amendment
   workflows, including access to route-waypoint/map-center input currently
   reached through Map tools. Opening a tool never commits an amendment.
6. **CT-06 — iPhone console.** Collapsed presentation retains the leg timer,
   current primary action and expand control. Expanding restores access to the
   existing instruments and secondary actions. No extra row is added to the
   expanded console. Initially expanded; remember the pilot's explicit choice
   across visits and relaunches. iPad retains its existing console presentation.
   Secondary controls require expansion; existing alerts/confirmation prompts
   remain visible regardless of collapsed state. Collapsing does not dismiss,
   suppress or automatically approve a prompt.
7. **CT-07 — Presentation invariants.** Collapse/expand, chart browsing, map
   selection and focus controls never start/stop timing, report a waypoint,
   advance progression or change pilot-authored navigation values.
8. **CT-08 — Chart default and selection.** Without an explicit selection, before
   the Flight's first Start leg show its departure aerodrome's charts tagged
   departure or circuit; afterward show its arrival aerodrome's charts tagged
   arrival or circuit. Include all matches, deduplicated by chart identity.
   Later ready legs never restore departure defaults. Do not interrupt a chart
   already open when the phase changes; adopt new defaults on the next opening
   of the cockpit chart window. An explicit nonempty selection replaces these
   defaults in both phases. Clearing the last selection restores phase defaults.
9. **CT-09 — Chart selection lifetime.** Selection is associated with its Flight
   Plan, available before loading and during a Flight, retained for later loads,
   and isolated from other plans. Changing it does not reload/restart a Flight
   or change the imported route. Allow any catalog chart, offering endpoint charts
   first. General chart-library favorites are distinct.
10. **CT-10 — Missing charts.** An unavailable default produces an explanation
    and chart selection access. Retain an unavailable explicit selection with an
    explanation and retry/replacement access; never silently substitute a default.
11. **CT-11 — Flight Plan access.** Remove cockpit plan inspection access only
    while retaining access through the Flight Plans app section. Do not change
    unrelated library or plan-loading behavior.
12. **CT-12 — Pilot usability.** Use readable default-size text, sufficient
    contrast, distinct non-color cues, and touch regions of at least 44×44 pt.
    Preserve existing scaling, labels, map gestures and Reduce Motion support.
13. **CT-13 — iPad tab-bar underlap.** In Cockpit, render the map behind the native
    floating top tab bar, reclaiming the full-width white region outside the bar.
    Preserve sidebar adaptation, section selection and navigation state. Keep
    route identity, map toolbar and other interactive overlays clear of native
    tabs/status content even though chart content may extend beneath them. Cover
    iPad portrait/landscape, sidebar open/closed and rotation; do not change other
    app sections or introduce a custom replacement tab bar.
14. **CT-14 — Preserve unchanged presentation.** Owner instruction, 2026-12-11:
    changes to an existing design must leave unaffected elements looking exactly
    like the original. Use observed current UI and matching source as the baseline
    for padding, margins, gaps, column alignment, typography, colors, icons and
    control proportions. Change only the agreed feature regions; do not rebuild
    surrounding content from a stale design or substitute an approximate style.

## Approval frontier

The interviewed product behavior is approved. Detailed Save/Cancel, recovery and
entry placement proposals are identified in the remaining design review. Product and B
leg-identity placement direction are approved. Full-state visual acceptance is
separate; icons, grouping and adaptations remain subject to full design review.
The first design slice is iPad portrait Active leg, comparing both From → To
placements with map underlap beneath native tabs; compact console and secondary
device coverage follow the main-screen direction gate.

## Existing contracts and inspected baseline

Baseline revision: `2bbeefcf7d100282f87de14534a541e7a3bc9c53`.
Owner-provided screenshots dated 2026-12-11 show iPad Ready and Active states;
they are contextual evidence, not approved design targets. No new mock supplied.

- [Flying a Leg](FLYING-A-LEG_SPEC.md), requirements 100, 102, 126 and 137:
  current header/tools and fixed-console expectations. This proposal replaces
  Map tools organization and introduces an iPhone-only collapsed presentation.
  Mandatory always-visible instruments in the old iPhone resting contract would
  be superseded only by the approved new compact contract. iPad instruments and
  progression/report semantics remain intact.
- [App navigation and library](APP-NAVIGATION-AND-FLIGHT-PLANS-LIBRARY_SPEC.md):
  preserve current-plan review and independent app-section navigation. Inspected
  `AppFeatureState.selectAppSection` only switches sections; the separate
  `chooseFlightPlanFromCockpit` selects the loaded plan. Ordinary Flight Plans
  tab entry preserves library/review position. In the normal load-from-review
  workflow this returns to the flown plan, as the owner observes; its loaded-plan
  review provides Continue to cockpit. The earlier proposal to always redirect
  tab entry to the loaded plan is withdrawn: it would additionally change what
  happens after the pilot browses another plan. Preserve current tab behavior;
  verify ordinary return-to-review access before removing the cockpit shortcut.
- `CockpitChartList` currently lists all endpoint-aerodrome charts. Circuit roles
  exist in the catalog, but saved quick-access selections and chart selection
  inside Flight Plan review are new behavior. Existing chart presentation is a
  list followed by a full-screen viewer, with Back to the list and Close to
  cockpit. Preserve unavailable/error handling and deduplication.
- [Position Check](POSITION-CHECK_SPEC.md) and
  [route amendment](IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md): adjacent workflows to
  preserve in the collapsed and reorganized presentations.

## Figma

Design status: reviewed Figma set `approved` by John, 2026-12-11.
Authority: “Ok, so I approve all the figma I've reviewed”.
Technical agreement and a published paired specification revision remain pending.
Approved by John, 2026-12-11: “Let's go with version B”, with console corrections.
Iteration: **01 · Cockpit toolbar and map space · Main-screen comparison**.
Reused the existing [Flying a Leg file](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I)
and added page `305:190`, preserving historical approved pages.

- [Comparison board](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=306-45)
- [A · Route on the map](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=306-52)
- [B · Route in the console](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=306-190)
- [B02 · Selected direction with console corrections](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=309-135)

Iteration **02 · B selected · Original console styling restored** preserves both
reviewed alternatives and places the corrected B in a new named review board
(`309:132`). Recording uses `record.circle.fill`, “Recording” and `chevron.down`,
all bound to Apple's system-red variable. Frequency Plan is bound to system blue,
and its trailing edge aligns with the trailing edge of the second frequency card.
Destination label aligns with the primary report button. Inspected the corrected
render, checked all three recording color bindings, exact frequency-link trailing
alignment and SF Pro text. No application changes or runtime checks performed.
John explicitly approved this corrected B02 render in the subsequent exchange
(“I approve”). Continue from B02 without reopening its placement/styling decisions;
full device/state design and final paired acceptance remain separate.

![Selected B with red Recording disclosure and blue aligned Frequency Plan](cockpit-toolbar-and-map-space/assets/option-b02-ipad-portrait.png)

Both frames are 834×1194 iPad portrait Active-leg studies. They use the same
KADIMA → RAMAT sample, chart framing, console and five direct toolbar controls.
The map extends beneath native floating tabs. Only leg-identity placement differs.
Their contextual map and editable instrument instances come from inspected frame
`190:96`; the current console arrangement is reconstructed from owner screenshots
and source, not asserted as a pixel-identical current runtime capture. Native
tabs and toolbar button instances use Apple's iOS/iPadOS 27 library; surrounding
text uses SF Pro. The chart base is the only raster inside either screen.

### A · Route on the map

![Option A: From → To capsule below the floating tabs, above the map](cockpit-toolbar-and-map-space/assets/option-a-ipad-portrait.png)

Active leg: a small route capsule preserves proximity to the map while covering
some chart content. Status and leg number remain in the console header.

### B · Route in the console

![Option B: From → To beside status and leg count in the existing console header](cockpit-toolbar-and-map-space/assets/option-b-ipad-portrait.png)

Active leg: the route joins the existing console header and leaves the map's
upper center clear. No extra console row is added.

### Direction-stage evidence and remaining coverage

Inspected both final rendered previews after correcting console layout and
refreshing cloned instrument text properties. Structural checks found 29 instances
per screen and only the chart-base image as raster content. SF Pro family checks
passed. These are design checks, not simulator or runtime verification.

| Coverage | Current disposition |
| --- | --- |
| CT-01/02/03/13, iPad portrait Active | B placement selected by John; B02 contains the requested console corrections |
| Corrected B02 iPad portrait Active | Explicitly approved by John in the subsequent “I approve” exchange |
| iPhone portrait Active expanded/collapsed, Ready collapsed, long Hebrew names | Proposed in the adaptive frames below; owner visual acceptance pending |
| Ready amendment eligibility | Pencil and its separator omitted in Ready phone specimen; preserve existing runtime eligibility rules |
| iPad landscape Active, fixed side rail | Proposed below; owner visual acceptance pending |
| Native sidebar open/closed, rotation and amendment panels | Remaining design coverage pending |
| Map/overlays panel, chart defaults/selections/errors and review selector | Pending full design coverage |
| Settings visibility choice and toolbar hidden/revealed states | Pending full design coverage |
| Technical agreement, tests, tickets, application changes | Not started; separate later planning gates |

Follow the [paired product/design workflow](../workflows/PRODUCT-SPEC-FIGMA-WORKFLOW.md).
The product document is a local uncommitted draft; a shareable repository permalink
for Figma's reverse reference remains pending an authorized publication checkpoint.
Do not mark final paired approval until both shared references and reviewed
revisions are recorded. No full-state coverage or visual approval is implied.

## Adaptive main screens · Iterations 03–05

**Superseded phone proposals.** John rejected the expanded console's fidelity to
the original on 2026-12-11, supplying the 20:33 screenshot. The phone links and
measurements in this historical section are not current design targets. See
iteration 06 below. Product/B02 iPad direction approvals remain intact; the
landscape adaptation remains unapproved and needs the same baseline-fidelity
check before final acceptance.

Page `311:358`, **18 · Cockpit toolbar · Adaptive layouts**, continues from
approved B02. These are source-informed design proposals rather than runtime
captures. Sample values illustrate layout; they do not introduce flight defaults.

| Proposed state | Exact Figma frame | Extents |
| --- | --- | --- |
| iPhone Active expanded | [318:365](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=318-365) | 402×874; 248pt console; 469pt map viewport |
| iPhone Active collapsed | [318:497](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=318-497) | 402×874; 68pt console; 649pt map viewport |
| iPhone Ready collapsed | [318:598](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=318-598) | Same collapsed extents; Start leg and 00:00 |
| iPhone long Hebrew route expanded | [318:694](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=318-694) | Same 248pt console and 44pt header footprint |
| iPad landscape Active | [314:297](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=314-297) | 1194×834; fixed 370pt rail; 824pt-wide map |

### iPhone expanded and collapsed

![iPhone expanded console with unused bottom space removed](cockpit-toolbar-and-map-space/assets/spacing-phone-expanded.png)

![iPhone collapsed console with compact clearance above native tabs](cockpit-toolbar-and-map-space/assets/spacing-phone-collapsed.png)

The expanded phone retains its existing two instrument rows, immediate frequency
cards and action row. Route identity shares the existing 44pt console header
with status, recording and collapse. The long-name specimen uses two lines inside
that same header footprint rather than adding a console row. Recording icon,
label and chevron remain red. Existing compact frequency cards open Frequency
Plan directly; a new dedicated link row is not added.

The proposed collapsed strip reduces the console by 180pt and retains the timer,
current primary action and a 44pt expand control. Secondary controls remain
reachable by expanding. Existing prompts must continue to overlay a collapsed
console as approved in CT-06; a dedicated prompt-state design is still pending.

The Ready specimen has Start leg, a 00:00 timer and no amendment pencil. Returning
from a secondary app section does not change the selected console state or Flight.
The initial expanded state and persistence behavior remain governed by CT-06.

### Iteration 05 · Remove unused console height

John flagged excessive whitespace between the last console action row and the
native bottom tabs in the 2026-12-11 review. The preceding phone frames
`312:80`, `312:213`, `312:314` and `312:415` remain in iteration 03 for history;
the current table above points to their spacing-corrected iteration 05 successors.
The iPad landscape frame is unaffected.

The expanded console's content ends at 240pt. Replace its 278pt reserved height
with a 248pt content-fit footprint: 240pt content plus 8pt bottom padding. Return
30pt to the map. The collapsed content ends at 60pt; use a 68pt footprint instead
of 80pt, returning 12pt to the map. These are proposed default-size design extents,
not a requirement to hardcode the same height independently of rendered content.
Native tab placement and system safe-area treatment are preserved. All action,
frequency-card and expand/collapse target dimensions remain unchanged.

Inspected the four corrected full-screen renders and measured 8pt bottom content
padding in each console. SF Pro checks passed; only the chart base is raster.
The correction awaits owner visual acceptance and does not imply runtime testing.

## Iteration 06 · Restore the original iPhone console

Status: `changes requested` on iterations 03/05; corrected source/body comparison
`approved` by John in the subsequent “I approve” exchange on 2026-12-11. This
approval covers the restored B06 console and its scoped proposed header, not
yet-undesigned states. This corrects presentation drift rather than changing approved
navigation behavior or reopening the B placement decision.

Authoritative context: [owner-provided original screenshot](cockpit-toolbar-and-map-space/assets/owner-iphone-console-2026-12-11.png),
20:33 on 2026-12-11, retained without image changes. Inspected matching source:
`compactControlPanel`, `compactInstrument`, `compactImmediateFrequencies`,
`compactPositionCheckAndDestinationAction`, `destinationReportButton` and
`PositionCheckControl`, plus app-tab labels in `RootView`.

Restored contracts:

- 12pt horizontal console insets; two equal 185pt columns at 402pt width with
  8pt gutters, shared by instruments, frequency cards and actions.
- Instrument labels/details use Caption2 (11pt/13pt line height); values use
  Headline (17pt semibold/22pt line height), rather than the proposed 19pt bold.
  Restore the source's zero internal metric gaps and the original row spacing.
- Frequency cards retain their 40pt visual height, 8pt horizontal padding,
  10pt radii, Caption2 labels and emphasized Caption1 values. Current/next
  cards retain the source-defined green/amber backgrounds; these colors are
  state-dependent and are not forced on every frequency-card state.
- Position Check and report retain equal 185×52pt footprints and 14pt radii.
  Position Check retains 10pt insets, 14pt bold title and 11pt medium readiness;
  report retains its `checkmark.circle`, 8pt icon gap, 15pt emphasized text,
  white foreground and source-defined action blue.
- Recording retains its original red icon/text/chevron treatment. Native tab
  symbols are restored to the original folder, history clock and document
  appearances; code keeps its existing native tab semantics.
- Keep the existing 44pt header footprint. Only leg identity and collapse are
  added there; Hebrew endpoints use separate layers for reliable Figma rendering.
  No extra outer console row is added.

The unchanged body is one shared editable component, `322:675`, **Cockpit/Existing
iPhone Console Body**. The reference, proposed detail and full phone use instances
of that same component with no body overrides. The body is 224pt high, including
8pt bottom clearance; the 44pt header produces a 268pt expanded console. This
supersedes the previous 248pt shortcut, which compressed the original presentation.
Actual implementation must fit real content using the existing SwiftUI styles;
268pt is the inspected static design footprint, not a blanket runtime constant.

| Current artifact | Exact Figma frame |
| --- | --- |
| Existing console reference reconstruction | [322:714](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=322-714) |
| Proposed console detail, same body | [322:786](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=322-786) |
| Corrected expanded iPhone in context | [322:859](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=322-859) |
| Before/after review board | [322:708](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=322-708) |

![Existing console reference reconstructed from screenshot and source](cockpit-toolbar-and-map-space/assets/restored-existing-console-reference.png)

![Proposed header with the original console body preserved](cockpit-toolbar-and-map-space/assets/restored-proposed-console-detail.png)

The reference reconstruction is editable, not a pasted screenshot. Inspected both
detail renders against the supplied image and the full-context render. Verified
the shared body component identity, all equal-column widths/positions, row bounds,
SF Pro styles, state colors and report icon. Exact runtime pixel equivalence has
not been established from the cropped screenshot; final owner visual acceptance
and later simulator evidence remain separate. The new route's origin/leg count
are illustrative, since that information is absent from the supplied crop; the
body uses its supplied values. The contextual map remains illustrative.

Do not propagate the old phone geometry. Ready/collapsed/long-content adaptations
must now reuse this verified body treatment where applicable, retaining their
approved behavior. They remain pending visual review. No app source was modified.

### iPad landscape

![iPad landscape map under floating tabs with fixed operational side rail](cockpit-toolbar-and-map-space/assets/adaptive-ipad-landscape.png)

The side rail retains its existing two-column instrument grouping, frequencies,
Position Check and report action. Route identity joins status within its header.
Recording stays red; Frequency Plan is blue and aligned to the frequency column.
The map extends behind native top tabs without a reserved white strip. Sidebar
transition and rotation behavior remain system-owned and require later runtime
verification; their remaining static states are not represented by this frame.

### Adaptive checks and approval status

- Inspected the five exported state renders; fixed metric line spacing so
  provenance/detail text remains visible, and checked SF Pro font families.
- All compact toolbar buttons and expand/collapse controls use 44pt regions;
  compact frequency cards and recording disclosure have 44pt regions, with
  48pt primary actions. No claim of runtime hit testing is made.
- Long Hebrew endpoints are separate editable text layers with an intervening
  arrow, preserving endpoint order. Unicode directional isolates failed to render
  in this Figma environment; separate layers fixed the design preview. This is
  not an instruction to replace the app's bidirectional-text handling.
- The only raster content is the discrete chart base. Native status/tabs and
  toolbar buttons remain library instances; other labels and controls are editable.
- Preview paths, node IDs and SHA-256 hashes are retained in
  [direction-evidence.json](cockpit-toolbar-and-map-space/direction-evidence.json).
- Adaptive visual approval is pending. Chart selection/default/error states,
  combined map panel, visibility setting/reveal states, amendment access, native
  sidebar and preserved prompt states remain to be completed before final paired
  approval. No application build, test or simulator run has been performed.

## Circuit metadata investigation · 2026-12-11

The app receives classification directly in the published chart catalog; it does
not infer circuit status from titles. `ChartCatalog.Chart.roles` decodes the
`departure`, `arrival` and `circuit` roles. `CockpitChartList` already uses these
roles for grouping, though endpoint procedure grouping takes precedence over
circuit grouping for charts carrying both roles. Default selection must therefore
filter chart roles directly rather than rely on the existing displayed group.

The [pinned release configuration](../../Config/aip-charts-pin.json) points to
the [published manifest](https://github.com/johnbenz13/fplnav-downloads/releases/download/domestic-aip-01-2026/manifest.json).
Fetched that manifest read-only and verified its SHA-256 against the pin:
`f147632710deaaffa62039c045d112f0574f657dccabc421a497b5caa04336cf`.
It contains 13 aerodromes: 12 have exactly one circuit-tagged chart and Ein Shemer
(`lles`) has none. No aerodrome has more than one circuit-tagged chart in this
edition. Examples:

| Aerodrome | Circuit chart ID | Roles |
| --- | --- | --- |
| Herzliya (`llhz`) | `aip-llhz-chart-11` | circuit |
| Rosh Pina (`llib`) | `aip-llib-chart-05` | circuit |
| Masada (`llmz`) | `aip-llmz-chart-02` | circuit |
| Kiryat Shmona (`llks`) | `aip-llks-chart-02` | departure, arrival, circuit |
| Ein Shemer (`lles`) | No circuit-tagged chart | — |

This is sufficient to resolve the arrival aerodrome using the existing matching
contract and offer its circuit-tagged charts as defaults in the pinned edition.
Missing circuit metadata uses the agreed unavailable-default state and selection
access. No `fplnav-spec` change is currently justified. This inspection establishes
the consumer contract and published metadata, not how the producer assigns roles
or whether each PDF's aviation content has been independently classified correctly.

## Validation scope record

- Task/revision/location: Cockpit toolbar and map space; baseline revision above;
  this file is the continuing plan and scope record.
- Authority: owner's 2026-12-11 conversation decisions above; AGENTS.md default
  text-size decision (2026-11-30), screen-reader deferral (2026-11-26), and
  [validation preflight](../agents/validation-scope.md).
- Exceptions: none. Current phase is planning/documentation only.
- Design targets: iPad Pro 11-inch portrait first, iPad landscape, iPhone Pro
  portrait (repository reference: iPhone 16 Pro), default system text size.
  Legibility, contrast, non-color distinctions, touch targets, relevant motion,
  Hebrew names and affected interactions belong in the design contract.
- Excluded: Larger Text, new screen-reader audits, iPhone landscape. Preserve
  existing scaling/support. No builds, application tests or simulator launches
  are authorized by the planning skill at this stage.
- Old mixed requirements: retain default-size cockpit usability and operational
  invariants; defer historical Larger Text/new spoken-audit requirements. The
  old always-visible iPhone instrument contract needs explicit supersession in
  the eventual approved product specification, not a silent implementation change.
- Skills: plan-new-feature, grilling, write-product-spec; SwiftUI guidance for
  baseline reading. Documentation checks: accuracy, local paths/links and
  `git diff --check`. Exact implementation tests belong to technical agreement.
- Unresolved decisions: full device/state design review; product behavior and B
  leg-identity placement direction approved. Preserve red recording and blue
  Frequency Plan treatment in every subsequent adaptation.
- Latest owner authorization adds iPad Cockpit map underlap beneath the native
  tab bar. Include top-tab/sidebar states and rotation in later design/technical
  coverage; no runtime evidence has been collected or implementation performed.
- Later changes: update this record against explicit authorization; no later
  changes to validation coverage recorded yet. Owner subsequently added the
  toolbar visibility setting and cross-repository circuit-classification planning;
  Settings behavior and the producer/consumer metadata contract join the eventual
  design and technical coverage. No external repository edits have been made.


## Remaining design candidates · Iterations 07–14 · 2026-12-11

The latest owner approval applies to B06's restored iPhone console, not to the
new states and panels produced afterward. B02 and B06 remain the approved main
screen baselines. Iterations 03–05 phone designs remain superseded.

The [current coverage inventory](cockpit-toolbar-and-map-space/DESIGN-REVIEW.md)
links every proposed state, preserved pattern and remaining verification limit.
Start with the [Figma review index](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=350-1996).
Earlier pending-state tables are historical; this inventory is current.

The compact console is 72pt versus 268pt expanded, reclaiming 196pt of map height.
Both reuse the source primary-action treatment; expanded states reuse the approved
console body. Before-first-start Ready hides amendment access; this does not
change existing amendment eligibility between later ready legs. Long-route sample
values are layout fixtures, not navigation defaults.

Detailed proposals awaiting approval with this design set:

- A chart chooser has a draft with Save and Cancel. Save commits the selection;
  Cancel retains the previous selection. Clearing and saving restores phase
  defaults. Failure keeps the draft for Retry and leaves the cockpit's committed
  selection intact. Catalog failure retains selection and disables Save until
  catalog access recovers.
- Add a Cockpit charts section after the existing Flight Plan review information
  card and before unchanged Load/Continue actions. The cockpit list also opens the
  same chooser. Endpoint charts appear first; Browse all aerodromes permits any
  catalog chart within the same draft.
- Keep available default procedures if a circuit is missing; explain the partial
  result and offer chart selection. Existing explicit unavailable selections stay
  visible with Retry and replacement/removal access.
- Move amendment Route input to its existing action row beside Undo, Discard and
  Arm. It opens the existing Route waypoints/map-center picker and preserves
  eligibility guards. Its workspace and point-picker contents are unchanged.
- Toolbar Settings applies immediately using the established autosave convention;
  a failed save retains the previous choice and offers Retry.

Actual catalog titles illustrate defaults, including helicopter and instrument
procedures carrying the matching roles. Do not narrow these by guessing from
chart titles. Explicit selections let the pilot curate the list.

Inspected rendered phone states, chooser states, Settings regions, map panel and
iPad popovers. Some standalone screenshot exports intermittently omitted valid
text; in-file previews with fonts loaded were used for comparison. Retained small
panel previews come from those in-file renders. Screenshot previews are design
evidence only. Runtime interaction, native rotation/sidebar adaptation, safe-area
behavior and Reduce Motion remain unverified until authorized implementation.

No application changes, tests, builds, simulator runs, commits or pushes occurred.
Final paired design acceptance and a published specification permalink are still
pending; technical planning and ticket preparation follow the design gate.


## Reviewed design approval · 2026-12-11

John explicitly approved the reviewed Figma set: “Ok, so I approve all the figma
I've reviewed”. This follows clarification that Route input appears only in
amendment mode, immediately after Discard and before Arm. Record the row as
Undo · Discard · Route input · Arm, preserving existing eligibility guards.

This approval covers the current review index and linked iterations 07–13,
including chart selection/recovery and Settings details, alongside previously
approved B02/B06. It does not revive rejected phone iterations 03–05 or approve
future changes. Historical review-status descriptions above record their prior
state; this dated approval supersedes them for the reviewed nodes.

Next: technical design and its test contract under the existing validation scope.
Application implementation, tests/build execution, ticket publication, commits,
pushes and PR creation remain separate and are not authorized by design approval.
The shareable specification permalink is still pending authorized publication;
recorded Figma approval is valid but does not claim that paired publication is done.


## Technical proposal · 2026-12-11

[Technical design and test contract](../technical/COCKPIT-TOOLBAR-AND-MAP-SPACE_TECHNICAL.md)
prepared from the unchanged application baseline. It extends existing presentation
and Settings ownership, proposes plan-ID-keyed chart preferences outside imported
plans/recording evidence, and reuses Flight.hasRecordedLegTiming for chart phase.
Native top-area underlap remains a runtime verification risk. No application
changes or runtime checks performed. Technical approval is pending before ticket
preparation. The existing validation scope continues without new exceptions.


## Technical approval and delivery breakdown · 2026-12-11

John approved the technical approach with “I approve” after the technical proposal
was presented. This approval does not authorize implementation or publication.
Historical pending-approval text above is superseded by this dated record.

[Four-story breakdown and coverage map](cockpit-toolbar-and-map-space/tickets/README.md)
prepared locally using plan-feature-tickets and design-ticket. Defaults and saved
chart selection remain one complete story so no incomplete selector/recovery
interaction needs to ship. Story 4 depends on Story 1's direct chart presentation;
console collapse and iPad tab underlap have no artificial code-order dependencies.

Next gate: owner approval of story granularity and blocking edges, then authorized
publication with accessible specification/preview links. No tracker writes,
application changes, tests/builds, commits or pushes performed.


## Breakdown approval · 2026-12-12

John explicitly approved: “I approve the breakdown”. This approves the four
stories and the single blocking edge, Story 4 blocked by Story 1. Story numbers
are now stable. Earlier pending-breakdown statements are historical and superseded.

[Approved story contracts and coverage map](cockpit-toolbar-and-map-space/tickets/README.md).
Publication remains a separate pending authorization, including accessible
specification revisions and previews. No issue publication, application changes,
tests/builds, commits or pushes are claimed or authorized by this record.


## Publication authorization · 2026-12-12

John answered “yes you can” to committing/pushing the planning documents and
publishing the four approved GitHub stories. Branch:
`feature/cockpit-toolbar-and-map-space`. Publish only this feature's documents,
design evidence and ticket contracts; preserve unrelated Xcode user-scheme changes.
Implementation, application tests/builds, PR creation and merge remain separate.
Issue links and immutable specification references will be recorded after readback.


## Published planning handoff · 2026-12-12

Planning revision: [`f85b77fee2952ebeda0c543bd2f22c4a3b817680`](https://github.com/johnbenz13/NavigationFlight/commit/f85b77fee2952ebeda0c543bd2f22c4a3b817680).
Immutable [product plan](https://github.com/johnbenz13/NavigationFlight/blob/f85b77fee2952ebeda0c543bd2f22c4a3b817680/docs/features/COCKPIT-TOOLBAR-AND-MAP-SPACE_PLAN.md)
and [technical contract](https://github.com/johnbenz13/NavigationFlight/blob/f85b77fee2952ebeda0c543bd2f22c4a3b817680/docs/technical/COCKPIT-TOOLBAR-AND-MAP-SPACE_TECHNICAL.md).
The approved [Figma review index](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=350-1996)
now points back to that product revision, replacing the local-only reference.
This records publication of the reviewed contracts; no new design behavior added.

- Story 1: [#320](https://github.com/johnbenz13/NavigationFlight/issues/320).
- Story 2: [#321](https://github.com/johnbenz13/NavigationFlight/issues/321).
- Story 3: [#322](https://github.com/johnbenz13/NavigationFlight/issues/322).
- Story 4: [#323](https://github.com/johnbenz13/NavigationFlight/issues/323), natively blocked by #320.

Titles, complete issue bodies, unchecked acceptance criteria, immutable links and
native dependency verified by readback. Evidence:
[publication-evidence.json](cockpit-toolbar-and-map-space/publication-evidence.json).
Publication supersedes earlier pending-publication notes. These issues are not
implementation authorization or scheduled work. No application changes, tests,
builds, PR or merge performed. Unrelated Xcode user-scheme changes preserved.


## Ticket design-reference acceptance · 2026-12-12

John approved the updated device design coverage in #320 and #323 after their
inline iPhone/iPad previews and explicit landscape references were added. The
absence of a separate landscape chart-panel frame is explicitly documented in
#323; approved landscape composition and native placement/rotation checks remain
its contract. The four implementation stories are published; application work
remains unimplemented. John subsequently authorized committing/pushing remaining
planning changes, creating and merging the planning PR, and updating local main.
This delivery authorization does not authorize implementing the four stories or
closing them as completed.

## Story 1 implementation candidate · 2026-12-12

John's implementation request for [#320](https://github.com/johnbenz13/NavigationFlight/issues/320)
authorizes its scoped implementation, verification, commit, push and PR. This
supersedes the planning-only restriction for Story 1; historical approvals above
remain intact. Human rendered acceptance, merge and issue closure are separate.

The candidate removes the map header, moves identity into the existing console
header, provides direct focus/Map display/Flight charts/pencil controls, and adds
Route input between Discard and Arm. Settings owns the durable Always visible /
Show on map tap preference; CockpitPresentationState owns the cancellable
four-second presentation lifecycle. Charts retain their current endpoint contents
and PDF failures, with viewer input pinned until dismissal. Flight Plans tab
navigation and Continue to cockpit retain their existing semantics.

[Implementation evidence and validation scope](../evidence/issue-320/README.md)
record the candidate's actual checks and pending human acceptance. Console
collapse (#321), native iPad tab underlap (#322), and phase defaults/saved chart
selection (#323) remain future work. Existing instrument, frequency-card and action builders are retained; the
approved iPad Frequency Plan link is aligned with its heading. Operational
commands, imported Flight Plans and recording data formats remain unchanged.

### Owner revision: fixed top pencil · 2026-12-12

John requested the pencil first in both normal and amendment toolbars, with its
slot already present but grey/disabled on the initial Ready leg. Starting enables
the same slot under existing amendment eligibility without moving the other
tools. This supersedes the original bottom-pencil order and initial-Ready omission
only; completed-flight guards and toolbar visibility preference remain unchanged.
Runtime comparisons and verification are in the [#320 evidence](../evidence/issue-320/README.md#owner-revision-pencil-first--2026-12-12).

## Story 2 implementation candidate · 2026-12-12

[#321](https://github.com/johnbenz13/NavigationFlight/issues/321) adds the remembered
normal iPhone console choice through Settings. Expanded keeps the existing body;
collapsed retains its timer, current primary action and 44pt expand control. iPad
and amendment composition ignore the phone preference. Save failures retain the
previous effective choice with nonmodal Retry/Dismiss, separate from operational
prompts. [Implementation evidence](../evidence/issue-321/README.md) records the
reviewed scope, runtime checks and exact design references. Human visual acceptance,
merge and issue closure remain pending. Chart selection/phase defaults (#323) and
iPad tab underlap (#322) remain future work; this candidate does not deliver them.

## Story 3 implementation candidate · 2026-12-12

[#322](https://github.com/johnbenz13/NavigationFlight/issues/322) implements
CT-13's iPad map/tab region only. The real map grows into the measured top
container inset, while controls and console retain safe-content geometry.
Native sidebar-adaptable tabs and other app-section backgrounds remain unchanged;
no mirrored chart extension or fixed tab-height constant is used. A stable
layout arrangement retains the map renderer across portrait/landscape changes.
See [candidate evidence and acceptance status](../evidence/issue-322/README.md).
Human visual acceptance, merge and closure remain pending. Chart selection/default
work in #323 is outside this slice.

### Owner revision: trim portrait console bottom space · 2026-12-12

John reviewed the #322 running candidate (“Looks great”) and requested a small
reduction in the space below the last console row in his 13:50:12 screenshot.
This authorizes a scoped change to CT-14's previously preserved normal iPad
portrait footprint: the candidate uses 264pt instead of 288pt, reclaiming24pt for
the map while preserving existing row gaps, control sizes and bottom padding.
The amendment console remains288pt, landscape side rail370pt and phone unchanged.
The 288pt normal-portrait footprint in Figma309:135 is superseded only by this
requested trim; other approved regions and historical approval remain intact.
[Revision evidence](../evidence/issue-322/bottom-space/README.md) records the
candidate and pending final owner visual acceptance. Reconcile this accepted
variation in the named Figma iteration during the recorded closeout.

## Story 4 implementation candidate · 2026-12-12

[#323](https://github.com/johnbenz13/NavigationFlight/issues/323) supplies phase-aware
Flight charts and durable selections per Flight Plan UUID. Without a selection,
actual departure-or-circuit roles apply before the first successful Start leg;
arrival-or-circuit roles apply afterward, including later Ready legs and recovery.
Unique chart identities retain catalog order. Explicit choices override both
phases; saving an empty selection restores defaults. The shared chooser opens
from the cockpit list and the new review section after the information card.
It offers endpoint charts first and full catalog browsing with the same draft.

Save publishes only after a revision-checked atomic per-plan write. Cancel,
failed writes and revision conflicts preserve committed choices. Retry reloads
the current revision before explicit Save. Unavailable charts retain their
last-known identities and can be removed or replaced; unreadable/future preference
records are preserved with a recovery error. Catalog failure disables Save.
Imported plan bytes, route revisions and recording journals are unchanged.
The existing pinned viewer keeps its original chart/resources until dismissal;
Back recomputes the list and restores row focus only when still present.

[Implementation evidence and current validation scope](../evidence/issue-323/README.md)
contain the acceptance map, screenshots, test/compiler limits and try-it steps.
Human visual acceptance, merge, issue closure and Figma delivery closeout remain
separate owner actions. This section supersedes earlier descriptions of #323 as
future work only for the current implementation candidate.

### CT-01–14 evidence ownership

| Requirement | Evidence owner and limits |
| --- | --- |
| CT-01/02 | #320 header/identity evidence remains historical authority; #323 preserves it and captures surrounding cockpit for comparison. |
| CT-03 | #320 owns toolbar/lifecycle; #323 chart UI tests exercise its direct chart entry and return. |
| CT-04 | #320 owns combined map display; affected chart/viewer regression toggles Drift lines and verifies its retained choice. |
| CT-05 | #320 owns pencil/input UI; #323 recording/recovery regressions exercise amendment/rejoin domain paths, not new visual acceptance. |
| CT-06 | #321 owns phone console choice; #323 preserves its builders and does not claim fresh collapse acceptance. |
| CT-07 | #323 chart/viewer flows, source/journal invariants and recording/recovery tests; no chart action issues navigation commands. |
| CT-08 | #323 actual-role resolver, phase/lifecycle/recovery tests and default/selected lists. |
| CT-09 | #323 per-plan store/controller tests, shared review/cockpit chooser, Save/Cancel/Retry and same-storage relaunch. |
| CT-10 | #323 missing/partial defaults, retained unavailable selections, unreadable PDF and catalog/save/load recovery checks. |
| CT-11 | #320 ordinary plan access preserved; #323 adds only the review chart section and validates review entry. |
| CT-12 | Default-size chart controls and Hebrew text; measured touch regions and native semantic colors. Larger Text/new speech audits remain deferred. |
| CT-13 | #322 owns map underlap; #323 checks affected chart panels/rotation with existing portrait console and landscape side rail. |
| CT-14 | #323 changed-region design comparison and pre-edit review/cockpit captures; prior #320/#322 owner revisions remain authoritative. |

The map identifies where evidence belongs. It does not turn earlier stories'
assertions or design approvals into newly executed runtime checks, and it does
not grant human visual acceptance to this candidate.
