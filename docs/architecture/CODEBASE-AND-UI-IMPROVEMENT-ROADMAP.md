# Codebase and UI improvement roadmap

Created: 2026-12-04. Owner: John.

This is the durable index for improving NavigationFlight's architecture, tests,
agent workflows and visual consistency. Use its stable improvement IDs when
creating GitHub tasks and record delivery links here as work progresses.

The owner requested this improvement program and prefers the amendment editor's
visual language for shared heading/time controls. Individual refactor designs,
visual variants and implementation tickets remain proposals until reviewed.
This document is a backlog and planning reference, not an approved replacement
for existing feature specifications or Figma designs.

## Goals and preservation rules

- Break large UI files into meaningful, reusable views and focused workflow
  modules, with clear state ownership and fewer places to change a behavior.
- Keep business operations, persistence ordering and recovery rules testable
  outside SwiftUI rendering.
- Establish one visual language, represented in both Figma and reusable SwiftUI
  code, including labels, panels, inputs and feedback as well as buttons.
- Retain useful tests, consolidate overlapping coverage, isolate deferred checks
  and fill production-path gaps. Test count alone is not a reason to delete tests.
- Prevent agents from spending time implementing or reviewing excluded device,
  Larger Text or screen-reader variants.

Preserve manual-navigation primacy, imported Flight Plan immutability, operational
route semantics, durable Flight history, recovery, undo and existing map gestures.
Preserve current scaling, accessibility labels and automation identifiers during
unrelated changes. A shared appearance does not imply shared save semantics.
Do not introduce a new architecture framework or a blanket state-management
migration just to reduce file sizes.

## Evidence and limits

The initial audit inspected local revision
`58f21e237be9bf0148492868c3c83aebba5f967f` and the owner's six screenshot crops
from 2026-12-04. It used `improve-codebase-architecture`, `codebase-design`,
`swift-architecture`, `swiftui-pro` and `swift-testing` guidance.

The findings below retain the useful content of the temporary illustrated report;
that report is not required to use this roadmap. Source links identify the
starting locations and must be rechecked against current code when drafting tasks.

No application build, test execution, simulator observation, performance profile
or Figma comparison was performed in the initial audit. Source findings and
owner-reported visual differences are not runtime verification. Some visual
families below are inventory candidates, not confirmed defects in every screen.
No individual test has yet been proven safe to delete.

## Device and agent scope

The current [owner decisions in AGENTS.md](../../AGENTS.md#accessibility-scope)
take precedence over older specifications and generic skill checklists.

| Area | Current baseline | Work still needed |
| --- | --- | --- |
| Primary cockpit | iPad Pro 11-inch portrait | Record reproducible default-size fixtures. |
| Secondary cockpit | iPad landscape and iPhone 16 Pro portrait | Define representative sizes and window coverage consistently. |
| Other phones | Existing workflow lists other supported iPhones in the iPhone 16 generation or later; owner priorities emphasize iPhone Pro | Resolve the exact validation matrix separately from installation eligibility. |
| Text size | Default system text size only, across the entire app including iPad and Settings | Make test selection and reviewer handoffs follow this rule. |
| Screen readers | Deferred; preserve existing support | Prevent historical ticket wording from silently reopening audit work. |
| iPhone landscape | Excluded from the design baseline | Project configuration currently declares landscape orientations; reconcile deliberately. |
| Pilot usability | Legibility, contrast, touch targets and relevant Reduce Motion remain in scope | Preserve these checks when excluding other accessibility work. |
| OS and installation | Project declares iOS 27.0 and iPhone/iPad families | Confirm intended minimum OS and hardware coverage before changing configuration. |

See [planning configuration](planning-configuration.md) and the
[product/Figma workflow](../workflows/PRODUCT-SPEC-FIGMA-WORKFLOW.md).

### Required outcome for agent scope enforcement

IMP-01 should make the following operational in repository instructions and
implementation/review entry points, rather than relying on agents remembering
this conversation:

1. Before selecting skills, tests, simulator variants or review criteria, resolve
   the latest owner scope and record required checks and exclusions once.
2. Default-size-only applies app-wide. Do not create Larger Text layouts, run
   Larger Text variants or raise blocking findings for them without a later
   explicit owner request.
3. Do not start screen-reader audits or new remediation from a generic checklist
   or historical requirement. Identify any active-ticket exception under current
   AGENTS.md explicitly; make later owner authorization the clear source for
   reopening deferred scope.
4. Carry the same scope into every delegated implementation/review handoff.
5. Cite an existing superseding decision instead of repeatedly requesting a
   deferral already granted. Mark excluded historical criteria as superseded or
   deferred, never as verified passes. Preserve in-scope parts of mixed criteria.
6. Preserve scaling, labels and test identifiers. Excluding screen-reader audits
   does not exclude normal XCUITest hierarchy queries or touch-target checks.
7. Make routine test selection match the policy. Keep deferred checks opt-in and
   inspect mixed tests rather than filtering solely by names.

This roadmap specifies the desired enforcement work; it does not claim those
workflow and test-plan changes have already been implemented. Put lasting rules
in repository-owned files, not installed plugin caches that updates may replace.

## Improvement register

Priority indicates suggested order, not defect severity. All entries start as
**Proposed**. An entry may generate several independently verifiable tasks.

| ID | Improvement | Priority | Status | Task / delivery links |
| --- | --- | --- | --- | --- |
| IMP-01 | Enforce device, text-size and review scope | First | Split into #281–#283; #281 merged; #282 implementation ready for owner review | [#281](https://github.com/johnbenz13/NavigationFlight/issues/281), [#282](https://github.com/johnbenz13/NavigationFlight/issues/282), [#283](https://github.com/johnbenz13/NavigationFlight/issues/283) |
| IMP-02 | Define shared visual foundations and Figma/code inventory | First | Proposed | — |
| IMP-03 | Unify action buttons and action footers | First visual slice | Proposed | — |
| IMP-04 | Share heading/time controls and editor surfaces | Editor components only | Implementation in review | #308 |
| IMP-05 | Unify labels, fields, cards, status and feedback families | Incremental | Proposed | — |
| IMP-06 | Extract durable amendment operation ownership | First logic slice | Proposed | — |
| IMP-07 | Align recorded pilot actions and workflow test interfaces | After focused seam design | Proposed | — |
| IMP-08 | Concentrate position-check lifecycle recording | Investigate | Proposed | — |
| IMP-09 | Reorganize tests and justify retention/removal | Incremental | Proposed | — |
| IMP-10 | Decompose remaining large views by responsibility | Incremental | Proposed | — |
| IMP-11 | Measure performance before optimizing | Evidence-led | Proposed | — |
| IMP-12 | Repair and maintain architecture documentation | First | Proposed | — |

### IMP-01 — Enforce scope before agents spend resources

Delivery status (2026-12-05): [#281](https://github.com/johnbenz13/NavigationFlight/issues/281)
established the [repository scope policy](../agents/validation-scope.md) and merged
through #284. [#282](https://github.com/johnbenz13/NavigationFlight/issues/282)
implements explicit routine/deferred plans, guarded launches and reviewed test
selection; [acceptance evidence](../evidence/issue-282/README.md) is prepared for
owner review. Human acceptance, PR merge and issue closure remain separate. [#283](https://github.com/johnbenz13/NavigationFlight/issues/283)
remains open and independent, awaiting separately authorized orientation
investigation and an explicit owner decision. No runtime
orientation-policy verification is delivered by #281 or #282; #282 verifies
supported full-screen iPad portrait/landscape and iPhone portrait test behavior.

**Evidence:** [AGENTS.md](../../AGENTS.md) excludes Larger Text, while older
feature documents still request it. The [shared scheme](../../NavigationFlight.xcodeproj/xcshareddata/xcschemes/NavigationFlight.xcscheme)
includes the UI-test target without an explicit deferred-test partition.
[UI tests](../../NavigationFlightUITests/NavigationFlightUITests.swift) include
`testArmReadyAmendmentWithLargerText`, whose skip still says supported maximum
text on iPad. [AIP download tests](../../NavigationFlightUITests/AIPDownloadsUITests.swift)
embed a larger content-size launch argument inside
`testBackgroundCancellationAndKnownOfferAfterOfflineRelaunch`.

**Outcome:** one documented device matrix, a scope preflight in implementation
and review workflows, and explicit routine versus deferred test selection.
Review [ticket workflow](../agents/ticket-workflow.md), planning configuration,
UI-test helper guidance and reviewer handoffs. Add supersession pointers to
active documents without erasing historical approvals or evidence.

**Proof:** inspect selected test identifiers/configurations; show that routine
runs cannot include excluded variants accidentally, including mixed scenarios.
Keep download cancellation/offline recovery assertions at default text size.
Confirm iPhone orientation behavior before reconciling the configuration mismatch.

### IMP-02 — Shared foundations and component inventory

**Outcome:** one reusable visual vocabulary across Figma and SwiftUI, with
semantic colors, typography roles, spacing, corners, borders, surfaces, shadows
and interaction states. Existing style sources include
[AviationMapVisualStyle](../../NavigationFlight/Map/AviationMapVisualStyle.swift)
and `RouteAmendmentPanelStyle` inside
[RouteAmendmentReview](../../NavigationFlight/Features/Cockpit/RouteAmendmentReview.swift).

Inventory current consumers before selecting shared values. Each approved
component needs a stable name, precise Figma node, variants, states, usage rules,
SwiftUI counterpart and reproducible preview/test fixture. Use the configured
[Navigation Flight Figma project](https://www.figma.com/files/folder/676737789).
Figma authoring/access and approved nodes are not yet established for this work.

Follow the [product/Figma workflow](../workflows/PRODUCT-SPEC-FIGMA-WORKFLOW.md)
when producing specifications and designs. The roadmap is not their substitute.
Start with actions and editors; expand the library as consumers migrate.

### IMP-03 — Actions and footers

**Evidence:** [FlightCompletionSummaryView](../../NavigationFlight/Features/Flights/FlightCompletionSummaryView.swift)
uses a capsule for Open Debrief;
[FlightPlanReviewView](../../NavigationFlight/Features/FlightPlans/FlightPlanReviewView.swift)
uses a 12-point radius; the heading editor in
[CockpitView](../../NavigationFlight/Features/Cockpit/CockpitView.swift)
uses an 8-point radius. Label sizing and tint sources also differ.

**Outcome:** reusable button styles with consistent geometry, typography,
pressed/disabled states and touch area. Define primary, secondary, destructive
and completion treatments. Standardize paired action placement, footer spacing
and helper text. Do not treat a completed status as interchangeable with a
destructive or committing action merely because it looks button-like.

**First slice:** migrate the three screenshot actions after design approval.
Verify actual background width and hit regions, not just outer view frames.
Preserve actions, roles and identifiers; check default-size iPad/iPhone layouts,
long labels and enabled/disabled variants.

### IMP-04 — Heading/time inputs and editor surfaces

**Evidence:** normal heading editing lives in
[CockpitView](../../NavigationFlight/Features/Cockpit/CockpitView.swift), and ETA
editing lives in [OfflineAviationMapView](../../NavigationFlight/Map/OfflineAviationMapView.swift).
The amendment already has
[heading](../../NavigationFlight/Features/Cockpit/RouteAmendmentHeadingSection.swift),
[time](../../NavigationFlight/Features/Cockpit/RouteAmendmentTimeSection.swift),
[compass](../../NavigationFlight/Features/Shared/NavigationInputs/MagneticHeadingControl.swift) and
[wheel](../../NavigationFlight/Features/Shared/NavigationInputs/TimeWheelControl.swift)
inputs. The shared controls now serve amendment, operational heading and every
elapsed-ETA entry through feature-owned adapters. See the
[consumer inventory and ownership](../technical/SHARED-NAVIGATION-INPUTS.md) and
[#308 verification ledger](../evidence/issue-308/README.md); human rendered-result
acceptance remains separate.

**Outcome:** shared input mechanics and visual surfaces based on the amendment
direction, with focused workflow adapters. Standardize header hierarchy, draft
readout, baseline/minimum information, clear actions, errors, surfaces and footers.
Keep native sheet/popover behavior appropriate to the device and workflow.

**Preserve:** ETA's moving minimum, stale-draft rejection and explicit commit;
heading normalization and revision history; amendment partial entries, newly
entered duration limits and longer accepted durations until deliberately edited.
Do not reuse cyclic duration wrapping as ETA policy. Cancellation must retain the
earlier operational value where that is the current contract.

**Proof:** existing domain tests plus integration tests through each consumer;
changing target/leg, cancel/dismiss, minimum advancing while editing, north
crossing, wheel carry and gesture interruption. Compare approved Figma states
and supported default-size device captures.

### IMP-05 — Other visual families

These are candidate families to inspect and unify incrementally, not an instruction
to restyle every screen in one change.

| Family | Shared rules to define | Important distinctions |
| --- | --- | --- |
| Labels and typography | Titles, section headings, field labels, helper text, numeric readouts, units and emphasis | Pilot-entered, imported, revised and reference values remain identifiable. |
| Panels, modals and popovers | Header, padding, surface opacity, corners, borders, shadows, scrolling and dismissal | Match presentation to device and workflow; preserve map context. |
| Field rows | Label/value/unit alignment, clear actions, missing values and error placement | Missing is not zero; advisory fields do not become required. |
| Instrument cards | Heading/time/altitude/frequency hierarchy, baseline and revised values | Preserve operational meaning and timer behavior. |
| Status indicators | Pending, recording, completed, warning and failure treatments | Color supplements explicit wording/symbols; distinct states stay distinct. |
| Lists and selection | Row spacing, separators, selection, disclosure and contextual actions | Preserve stable identity, ordering and selection behavior. |
| Feedback | Saving, retry, confirmation, undo, empty and unavailable states | Do not hide failure or imply success before durable acceptance. |
| Shared composition | Section spacing, dividers, footer hierarchy and value grouping | Avoid a single universal panel with many unrelated mode flags. |

**Proof:** a current-consumer inventory, approved common patterns and explicit
exceptions, then per-family migration evidence. Check default-size legibility
over maps, contrast, touch targets, relevant Reduce Motion and existing long or
Hebrew/English content. No new localization program is implied.

### IMP-06 — Durable amendment operations

**Evidence:** `commitDisarm` in
[CockpitFeatureView](../../NavigationFlight/Features/Cockpit/CockpitFeatureView.swift)
owns stage intent → recorded cancellation → finish draft edit/discard → install
preparation, with identity checks after suspension. Related state lives in
[CockpitFeatureState](../../NavigationFlight/Features/Cockpit/CockpitFeatureState.swift)
and [AmendmentDraftPersistence](../../NavigationFlight/Features/Cockpit/AmendmentDraftPersistence.swift).

**Outcome:** concentrate operation lifetime, retry identity, persistence ordering
and installation behind one testable module interface. Keep existing disk/memory
adapters and keep view presentation separate. Start with disarm alone; assess
arm/replacement after that bounded slice is proven.

**Proof:** exercise the actual production orchestration, including failure at
each durable step and Flight replacement during suspension. Preserve IDs,
timestamps and editable-preparation lockout until both writes succeed. Retain
[existing persistence tests](../../NavigationFlightTests/AmendmentDraftPersistenceTests.swift),
which test important lower-level behavior but manually sequence operations.

### IMP-07 — One production path for recorded pilot actions

**Evidence:** direct reach/revision methods in
[CockpitFeatureState](../../NavigationFlight/Features/Cockpit/CockpitFeatureState.swift)
are exercised by feature tests, while the UI uses recording commands and
committed-state installers. Some checklist, selection and undo knowledge spans
both paths.

**Outcome:** UI and workflow tests use the same recorded execution interface;
pure `Flight` transition tests remain independent of storage. Confirm all
production and DEBUG fixture callers before retiring redundant methods.

**Proof:** retain persistence failure, undo restoration, captured preferences,
stale-generation and recovery tests. Replace overlapping feature tests only
after equivalent coverage crosses the production seam. Coordinate the seam
design with IMP-06 rather than performing competing rewrites.

### IMP-08 — Position-check lifecycle

**Evidence:** [CockpitFeatureView](../../NavigationFlight/Features/Cockpit/CockpitFeatureView.swift)
coordinates recording request/end/restart with the timing coordinator and uses
`suppressNextPositionCheckEndRecording` to prevent a duplicate end after restart
failure.

**Outcome:** investigate concentrating recorded lifecycle ordering behind one
interface; retain the timing module and keep rendering/haptics in the view.

**Proof:** production-path tests for failure after recorded end but before new
request, Flight replacement, scene deactivation and cancellation. Preserve
explicit pilot request before GPS disclosure, deadlines and restoration
generations. This is an architectural opportunity, not a reproduced defect.

### IMP-09 — Test organization, relevance and gaps

Initial static inventory: 694 Swift Testing declarations across 60 app test
files, and 310 XCTest methods across four UI-test files. Parameterized invocations
are not expanded; FlightEvidenceCore package tests are outside these counts.
There were 32 Larger Text–named and 12 VoiceOver–named UI methods, plus embedded
variants and element-description audits. Counts must be refreshed when used.

| Disposition | Work |
| --- | --- |
| Keep | Current domain transitions, timing, undo, persistence, recovery, import compatibility, export and critical UI interaction coverage. |
| Separate | Deferred Larger Text/screen-reader checks from routine execution; retain in-scope assertions from mixed scenarios. |
| Reorganize | Split large catch-all suites by behavior, with reusable deterministic fixtures and discoverable focused commands. |
| Consolidate | Overlapping workflow tests after equivalent production-interface coverage exists. |
| Add | Orchestration failure/interleaving tests from IMP-06–08 and shared-control integration/visual coverage from IMP-03–05. |
| Remove only with evidence | Obsolete or redundant tests whose requirement is retired or whose equivalent coverage is identified and verified. |

For each removal record the test, protected requirement, retirement decision or
replacement, and validation result. Older import versions are not obsolete just
because newer decoders exist. Keep UI automation on XCTest/XCUIAutomation and
domain tests on Swift Testing; do not mechanically convert frameworks.

Proposed execution groups: deterministic domain/persistence, supported-device UI
smoke, focused feature regression and opt-in deferred accessibility. Establish
default text explicitly in routine fixture setup without changing the owner's
simulator defaults. Validate discovery and parameterized coverage when moving
tests. Measure test duration/flakiness before claiming resource savings.

### IMP-10 — Decompose remaining large views

Initial hotspots include `CockpitView` (4,446 lines), `OfflineAviationMapView`
(3,203), `CockpitFeatureView` (1,421), `FlightDebriefView` (1,377),
`CockpitPresentationAdapter` (1,277) and `RootView` (1,251).

Use these as navigation aids, not size limits. After focused extractions above,
identify remaining responsibilities such as cockpit instruments/checklists,
status presentation, debrief sections and app composition. Extract actual View
types with narrow inputs; preserve state lifetime, identity and navigation.
Moving methods into extensions alone does not establish a better interface.

Each candidate needs current callers, state ownership, before/after responsibility
maps and preserved tests. Avoid dozens of forwarding modules that scatter one
behavior across files. Do not relocate domain calculations into a shared UI kit.

### IMP-11 — Performance based on measurements

No performance regression or speed improvement was measured in the audit.
The cockpit already has a localized one-second operational-cue timeline.
Investigate timer invalidation, map update work, gesture responsiveness and
expensive projections only with a reproducible scenario and baseline.

Use `swiftui-performance` and `xctrace` when starting profiling. Record device,
fixture, build and metric before optimizing. Prefer narrower dependencies and
eliminating repeated work; add caching only with an explicit invalidation model.
Prove improvement while retaining operational timing and recording behavior.

### IMP-12 — Architecture and navigation documentation

[Architecture documentation](../architecture.md) still references a missing
`PlanInspectionView`, describes implemented feature areas as placeholders and
describes older decoder coverage. The README also retains bootstrap-era claims.

Update current entry points, state owners, module responsibilities, persistence
and decoder coverage, test entry points and support scope. Link reusable UI
inventory and Figma authority as those artifacts become available. Preserve
historical evidence and avoid duplicating feature contracts. Verify local links
and source claims; update the map after later refactors change ownership.

## Turning improvements into tasks

Use the `plan-feature-tickets` skill with the repository planning configuration
and [issue-tracker policy](../agents/issue-tracker.md) when ticket preparation is
requested. The roadmap entries
are not ready-to-implement tickets; resolve each slice's behavior/design first.

Each task should include:

- Its parent improvement ID and one independently verifiable outcome.
- Inspected source revision, affected consumers and preserved contracts.
- Explicit device/orientation/default-text scope and deferred checks.
- For visual work, exact approved Figma nodes and reproducible states; for
  nonvisual work, why design comparison is not applicable.
- State ownership, failure/retry behavior and migration/removal conditions.
- Tests to retain/add/replace, focused commands and required runtime evidence.
- Genuine blockers, acceptance criteria and separate human design decisions.

Prefer complete behavior slices: shared action style plus its initial consumers,
or one durable operation plus its production-path tests. Avoid separate all-UI,
all-logic and all-tests tasks. Shared visual decisions block their consumer
migrations; unrelated business-logic work need not wait for the entire Figma
library. IMP-09 accompanies each slice rather than postponing all testing to a
final cleanup phase.

Suggested starting order: IMP-01 and IMP-12; then IMP-02/03 and the bounded
disarm slice of IMP-06; next IMP-04 and IMP-07; expand IMP-05/10 as inventories
justify them. IMP-08/11 require targeted investigation before implementation.
This order is guidance, not a fabricated dependency graph.

Publish tasks to `johnbenz13/NavigationFlight` only when requested. Record their
links in the register and keep implementation, design acceptance, PR approval
and merge/issue closure distinct under [AGENTS.md](../../AGENTS.md).

## Maintaining progress and evidence

Use statuses: Proposed → Ready for task preparation → Ticketed → In progress →
Awaiting owner acceptance → Delivered, or Deferred with a dated owner decision.
A task can omit a stage that does not apply; do not claim design acceptance for
nonvisual work or infer acceptance from a passing build.

Update only affected entries as decisions and deliveries occur. Keep the
improvement IDs stable; add newly discovered items rather than silently expanding
an existing ticket. Link source/Figma/test evidence and record remaining consumers
when a shared component migration is partial.

Validation follows the repository matrix: documentation gets accuracy/local-link
checks and `git diff --check`; Swift changes get relevant tests and a build;
SwiftUI changes additionally get affected simulator interactions at supported
default-size configurations. Exact approved design and simulator evidence are
required before claiming a visual match. Never mark an unrun check as passed.
