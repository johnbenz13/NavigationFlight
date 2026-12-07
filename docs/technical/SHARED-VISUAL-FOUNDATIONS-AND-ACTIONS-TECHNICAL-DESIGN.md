# Shared visual foundations and actions — technical design

Status: approved by John, 2026-12-06 (“approved”).

Product contract: [approved specification](../features/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS_SPEC.md).
Source inspected: `8c3efd70eba9b30a396b53f460a2a1484141d9c2`.
Scope: combined IMP-02/IMP-03; Heading editor and amendment editor remain IMP-04.
Authorization: John, “ok so proceed with tech design”, 2026-12-06.
This document proposes implementation; it does not report implemented or runtime-verified behavior.

## Validation scope

Reuse the product specification’s scope record and the repository
[validation preflight](../agents/validation-scope.md#required-preflight).
This phase checks documentation accuracy, local links and `git diff --check`.
No application changes, builds, tests or simulator launches are authorized here.

Future implementation checks iPad Pro 11-inch portrait and landscape, and iPhone
16 Pro portrait at default system text size. Preserve existing scaling and
accessibility metadata; Larger Text, new screen-reader audits and iPhone
landscape remain excluded under the dated AGENTS.md decisions. Check legibility,
contrast, non-color meaning and touch targets; check Reduce Motion if introducing
motion. No explicit scope exceptions or unresolved product decisions.

Technical guidance used: codebase-design, swiftui-pro and swift-testing, following
the continuing plan-new-feature workflow. Exact proposed UI tests are below;
execution requires implementation authorization and the ticket readiness gates.

## Design authority

Use the approved component gallery and Pass 04 corrections together. Later
Close/Add decisions supersede older integration studies, and Heading studies are
historical only. Exact Figma references and retained renders are indexed in the
[product specification](../features/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS_SPEC.md)
and [Pass 04 record](../evidence/imp-02-03/pass-04-state.json).

| Contract | Authoritative target |
| --- | --- |
| Action family and footer patterns | [Gallery 77:47](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=77-47), NF/Action 77:46 and NF/ActionFooter 79:98 |
| Flight Plan integration and variants | [Board 161:17](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=161-17) |
| Completed summary Close, including device variants | [Pass 04 board 89:232](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=89-232) |
| Empty Flight Plans center Add | [Pass 04 frame 91:99](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=91-99) |

The context studies use Apple library primitives; they are not published
cross-file instances of a NavigationFlight component library. Implementation
must record the code-to-design mapping without claiming that library exists.
System-owned material, corner geometry and pressed/disabled rendering follow
native controls. The gallery’s illustrative pressed opacity is not a custom
opacity algorithm. The empty Add specimen’s 140-point width is not an app-wide
fixed-width requirement.

## Architecture and interfaces

Keep existing feature ownership and introduce a small presentation-only family
under `NavigationFlight/Features/Shared/Actions/`. No new package, environment
service, view model, dependency protocol or persistence layer is needed.

| Proposed type | Interface and responsibility |
| --- | --- |
| `FlightActionButton<Label: View>` | Initializer takes emphasis, width policy, optional native `ButtonRole`, synchronous main-actor action and a label builder. Wraps a native `Button`; owns common content-button sizing and appearance. |
| `FlightActionEmphasis` | `primary`, `secondary`, `plain`; selects native prominent, bordered or plain styling. Destructive/cancel semantics come from `ButtonRole`, independently of emphasis. |
| `FlightActionWidth` | `intrinsic` or `fill`; caller chooses placement. Fill expands the label width inside the native button so its background expands with it. |
| `FlightActionGroup<Content: View>` | Stacks caller-provided actions and optional consequence text with shared spacing. Owns layout, not action availability or dispatch. |
| `FlightDestructiveActionSection<Content: View>` | Divider, section heading and caller-provided action groups. Keeps Flight Actions visibly separate from routine actions. |

These are proposed interfaces, not compiled declarations. Use separate small
source files for button and group/section implementations as warranted. A local
preview gallery should exercise primary/secondary/plain, destructive/cancel,
intrinsic/fill and enabled/disabled variants without creating new production
navigation. Pressed feedback remains native rather than a persisted app state.

Callers supply existing labels, optional system symbols, consequences and action
closures. They apply `.disabled(...)` and existing automation identifiers to the
result; the component must preserve native enabled-state propagation. It does
not accept a second busy flag, dispatch tasks, catch errors or synthesize success
states. Activation invokes the existing handler once.

Use native Large content controls, capsule border shape and semantic system
colors. Target the approved approximately 50-point content-control height while
verifying at least 44-point touch areas. Do not put a 50-point minimum on an
already padded label and inadvertently increase the native control’s height.
Avoid fixed label heights or truncation. Use system `Label` spacing for plus and
text. Keep spacing values local to this family; do not introduce a broad token
framework or replace unrelated typography.

A modifier-only alternative keeps native Button syntax but makes consistent
label width and icon/text construction easier to vary accidentally. The small
wrapper centralizes those mechanics while preserving native Button behavior.
A custom `ButtonStyle` that redraws native backgrounds or installs gestures would
add state and appearance maintenance; use built-in styles instead.

## Consumer integration

### PR #290 standards reconciliation — in review

Follow the product-spec [correction](../features/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS_SPEC.md#pr-290-apple-hig-reconciliation--changes-requested-2026-12-07)
and paired Figma contract. John approved the direction on 2026-12-07; the
[24-frame draft](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=173-397)
received final paired approval from John on 2026-12-07; its
[index](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=183-2079)
records layout and lifecycle rules. The transient tool limit has cleared.
Historical approvals remain intact. R1 restores the existing contrast contract:
the section heading uses semantic `.primary` with `.body`, preserving native
role/state behavior and typography. Measure actual rendered contrast; semantic
`.secondary` alone does not guarantee sufficient contrast on content backgrounds.
Use existing geometry assertions plus effective-hit probes for the full accepted
screen, including controls outside this family. Preserve scrolling actions under
the owner's #292 disposition.


The approved full-screen correction also covers native Large Fit route, an
expanded 44-point Route disclosure label and a separate 50-point borderless
library-removal row. The latter retains leading alignment, destructive role,
availability and confirmation handler. `FlightActionPalette.supportingText`
uses approved opaque `#525259` on light surfaces and preserves native secondary
label resolution in dark appearance. Review metadata values use semantic primary.
This is a scoped review/action-family treatment, not an app-wide color system.
Headings/helpers must still be measured against their rendered backgrounds;
these source choices alone do not certify contrast or effective touch regions.

### Flight Plan review

Change only the action region in
[FlightPlanReviewView.swift](../../NavigationFlight/Features/FlightPlans/FlightPlanReviewView.swift).
Keep `FlightPlanInspectionPresentation` as the owner of labels, consequences,
action choices and destructive classification. Keep existing `onAction`,
`onRemove`, availability checks, confirmation flows and identifiers.

Construct the primary action and helper with the shared action group; construct
update actions from the existing collection and stable action identity. Use the
separate destructive section for Flight Actions. Keep library removal separate
from restarting a Flight. Do not move feature action enums into the shared UI.

Retain the current review ScrollView and portrait/landscape map split. Long review
content scrolls to reveal actions as today. Figma coordinates describe appearance,
not a new fixed-position footer or nested scroll region.

### Completed Flight summary

Change [FlightCompletionSummaryView.swift](../../NavigationFlight/Features/Flights/FlightCompletionSummaryView.swift)
to host its content in a local `NavigationStack` with a native top-trailing Close
button using `Button(role: .close, action: onReturn)`. Use the native toolbar’s
appearance rather than a gray content pill. A compact “Flight summary” toolbar
title may supply the approved context label; retain the main Flight Completed
identity in the content.

This stack provides the toolbar only: no path, push destination or new back
history. Keep the existing overlay presentation in `CockpitFeatureView` and
existing tab-bar visibility. Do not replace it with a sheet or call environment
`dismiss()`. `onReturn` remains the single exit callback that reveals the ended,
read-only cockpit; it neither restarts nor continues the Flight.

Preserve identifier `completion-return-to-flight` on Close, and provide its
meaningful Close label. Preserve `completion-open-debrief` and use the shared
primary content action for Open Debrief. Keep Debrief’s full-screen presentation,
continuation actions, retry/failure alert and ownership in the existing summary.

Remove the old return button from the identity layout. Retain the custom
`CompletionSummaryLayout` five-slot contract: identity, map, continuation or
placeholder, details and primary action. Measure its GeometryReader inside the
new toolbar container, so available height excludes the bar. Recheck compact and
constrained calculations against that reduced height. The map’s 200/265-point
minimum intent, scrollable details and visible primary action must coexist;
if they cannot match the approved baseline, return the discrepancy for a focused
design decision rather than silently cropping content.

Apple documents the [close role](https://developer.apple.com/documentation/swiftui/buttonrole/close),
[default-label button initializer](https://developer.apple.com/documentation/swiftui/button/init(role:action:))
and [top trailing placement](https://developer.apple.com/documentation/swiftui/toolbaritemplacement/topbartrailing).
Their local Xcode documentation was consulted. Native toolbar rendering and
resulting available content height still require runtime verification.

### Empty Flight Plans

Change the center Add action in
[FlightPlansFeatureView.swift](../../NavigationFlight/Features/FlightPlans/FlightPlansFeatureView.swift)
to the shared primary, intrinsic-width Large control with a system plus/Add label.
Keep it in `ContentUnavailableView` actions. Add identifier
`empty-add-flight-plan` to distinguish it from toolbar `add-flight-plan`.

Keep the folder, explanatory text, existing loading ProgressView and importer
callback. Keep toolbar navigation and its Add action intact. Verify center Add
opens the same file importer, and cancellation leaves the empty state usable.
Do not infer a proven root cause from the supplied spacing screenshot: native
control size and label spacing are the proposed correction to verify.

## State, compatibility and failure behavior

No changes to imported plan schema, recordings, Flight identity, saved revision
selection, timing, progress, recovery or ownership. Preserve current deployment
and Swift language settings (inspected iOS 27.0, Swift 5 language mode). No Combine
or concurrency migration is involved.

Confirmation cancellation must preserve the inspected/loaded Flight. A failed
import or continuation still uses the existing feature-owned error/retry path.
Open Debrief failure and cancellation return to the summary. Disabled review
actions remain noninteractive and retain their meaning; styling must not replace
availability guards. No new loading or success state is introduced.

## Implementation verification contract

Use the [Routine plan and launch policy](../../scripts/UI-TEST-HELPERS.md#routine-and-deferred-selection-282).
The following existing UI method bodies and relevant launch helpers were inspected
at the source revision above. They are selections for future execution, not
passing evidence from this planning phase.

| Area | Existing `NavigationFlightUITests` methods to retain/run |
| --- | --- |
| Empty state | `testFreshLaunchShowsEmptyFlightPlans` |
| Load/return | `testListInspectionLoadCreatesReadyFlightInCockpit`, `testReturnToCockpitAndBackRetainsInspection` |
| Revision and restart semantics | `testRestartKeepsLoadedSnapshotAndLoadUpdatedPlanAdoptsSavedRevision`, `testProtectedRestartRequiresConfirmationAndCancellationPreservesInspection` |
| Summary exit and Debrief | `testCompletedFlightSummaryPrimary`, `testCompletedSummaryLandscape`, `testCompletedSummaryDebriefFailureAndCancel` |

Extend empty-state coverage to assert both Add controls are hittable, center Add
has an adequate touch area and unclipped label, opens the importer and survives
cancel. Extend summary coverage to assert Close placement/touch area, ended
cockpit return and successful reopening; retain manual/partial evidence and
Debrief retry/cancel coverage. Add focused review coverage for disabled actions,
helper wrapping and scrolling to destructive actions using deterministic existing
fixtures. Inspect fixture availability before adding any DEBUG-only test seam;
do not add production state solely for tests.

Register new UI methods in the reviewed routine inventory and plan as required
by the scope guard. Reinspect bodies and all launch/relaunch arguments before
execution; do not select neighboring Larger Text methods. Reuse existing domain
tests where business behavior changes would justify them; do not add unit tests
that merely repeat visual constants. New domain logic, if unexpectedly necessary,
requires focused Swift Testing coverage and reconsideration of this boundary.

After implementation stabilizes: build with Xcode, run focused relevant tests,
verify affected interactions on the three baseline variants and run
`git diff --check`. Capture corresponding simulator images for the exact Figma
nodes above: review normal/update/disabled/scrolled states, summary normal/manual/
partial and empty Add. Record the frame, device/orientation and image for each
comparison. Agent checks establish objective behavior; owner approval establishes
visual acceptance. Existing design approval does not prove implementation parity.

## Delivery boundaries and approval

Proposed ticket boundaries, to refine after technical approval:

1. Shared action family and Flight Plan review consumer, including component
   previews, design mapping and review regression evidence.
2. Completed summary Close/Open Debrief integration using the same family,
   including toolbar-height and return-path evidence.
3. Empty Flight Plans Add integration, including importer/cancel and spacing
   evidence. This depends on the shared family, not the summary change.

Each ticket delivers a real consumer rather than an unused foundations-only
layer. Heading/amendment work remains outside all three. Subsequent approved ticket
publication created #286, #287 and #288; see the linked breakdown. The working product/design baseline
still needs an immutable published reference before implementation readiness can
be established under the repository workflow.

Technical approval: John, 2026-12-06, “approved”. The
[enriched ticket breakdown](../evidence/imp-02-03/tickets/README.md) records
its subsequent approval and publication. Implementation,
commits, push, PR approval and issue closure remain separate steps.

## Issue #286 implementation notes

The first consumer uses `FlightActionButton`, `FlightActionEmphasis`,
`FlightActionWidth`, `FlightActionGroup` and `FlightDestructiveActionSection`
under `Features/Shared/Actions`. The button expands its label for fill width,
uses native Large bordered-prominent/bordered/borderless styles and capsule
shape, and retains native role/disabled/pressed behavior. Borderless labels have
50-point minimum height because they have no native platter padding. Helpers
use footnote text and 12-point spacing; groups retain natural wrapping.

`FlightPlanInspectionPresentation` still owns labels, consequences, stable action
identities and action selection. Review retains callbacks, availability,
confirmations, identifiers, ScrollView, map split and separate library removal.
No domain or persistence behavior changed. A DEBUG-only fixture begins an
existing request after library bootstrap to hold the existing disabled input;
it adds no production busy property or delayed task.

Local previews group role/availability/width variations and footer compositions,
including mixed Hebrew/English wrapping. Pressed feedback is native rather than
an artificial preview state. Current evidence and limitations are maintained in
[one acceptance matrix and ledger](../evidence/issue-286/README.md).

## Issue #288 implementation notes

The empty library's center Add reuses `FlightActionButton(width: .intrinsic)`
with a system `Label("Add", systemImage: "plus")` and explicit native
`.titleAndIcon` style. The shared family owns Large sizing and primary capsule
appearance. The consumer identifier is `empty-add-flight-plan`; the existing
toolbar identifier and importer callback remain unchanged. No fixed specimen
width, custom spacing, loading state, navigation or persistence change is added.

The existing loading conditional still substitutes ProgressView. Focused Routine
coverage reuses UUID-isolated library launch, both real importer/cancel entry
points, the existing held-request fixture and invalid-input/storage-failure
paths. See [one acceptance matrix and verification ledger](../evidence/issue-288/README.md)
for runtime evidence and separate pending human spacing acceptance.
