# Shared visual foundations and actions

Status: product, component-gallery direction and Pass 04 Close/Add designs
approved by John, 2026-12-06; technical design approved by John, 2026-12-06; ticket breakdown approved and published as #286–#288.
Created 2026-12-05.
Roadmap parents: [IMP-02 and IMP-03](../architecture/CODEBASE-AND-UI-IMPROVEMENT-ROADMAP.md#imp-02--shared-foundations-and-component-inventory).

## Summary

Establish the initial shared visual foundations through a working action-button
and footer family. Deliver approved Figma components, corresponding reusable
SwiftUI components and their first real consumers together. The pilot should
recognize equivalent action roles across screens while retaining each workflow's
existing meaning and behavior.

## Planning record

- Owner agreement: plan IMP-02 and IMP-03 together, following the discussion of
  foundations validated through the first action consumers. This authorizes
  planning, not implementation. John approved the product and requested design
  on 2026-12-06: “product is approved, proceed to design”. This includes the
  complete action regions and Flight Plan review as the first direction screen.
- Inspected source revision: `8c3efd70eba9b30a396b53f460a2a1484141d9c2`.
- Branch: `feature/shared-visual-foundations-and-actions`; initial tree clean.
- Current stage: approved baseline publication; implementation remains separately
  authorized. John requested “proceed with the immutable published reference”
  on 2026-12-06, authorizing the scoped documentation commit, push and reference
  updates. This does not authorize application changes or a pull request. John authorized technical design on
  2026-12-06: “ok so proceed with tech design”. The
  [technical proposal](../technical/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS-TECHNICAL-DESIGN.md)
  defines interfaces, migration boundaries and verification. Technical approval
  was granted on 2026-12-06 (“approved”). The
  [enriched ticket drafts](../evidence/imp-02-03/tickets/README.md) are ready for
  historical review. John approved the breakdown and publication on 2026-12-06
  (“approved”); issues #286–#288 were published and verified. Implementation
  authorization remains separate.
- Pass 04 approval: John, 2026-12-06, “I've reviewed both design and I approve.”
  Applies to summary Close (`89:232` / `89:235`) and empty-state Add (`91:99`).
  Supersedes their pending-review wording retained in historical pass notes.
  Heading editor stays excluded. This is design approval, not implementation,
  commit, push, ticket-publication or PR authorization. A published immutable
  spec/design baseline is still pending.
- Next-pass authorization: John, 2026-12-06, “ok proceed with the next design
  pass”. Reuse the approved gallery direction in the three consumer contexts and
  baseline device/orientation variants. Create new named studies; preserve
  existing approved source frames, chart content and product behavior.
- Owner review correction, 2026-12-06: exclude heading-editor changes from this
  batch; standardize the editor with the amendment editor in IMP-04 instead.
  Keep the heading studies as historical proposals, not implementation scope.
  Integrated designs received favorable feedback with an unresolved request for
  a more standard summary dismissal control. No unconditional final approval.
- Owner follow-up, 2026-12-06: show the Close proposal and inspect the empty
  Flight Plans center Add button in the supplied screenshot. This authorizes
  the focused empty-state action spacing study below, preserving import/loading
  behavior and surrounding app navigation.
- Owner correction, 2026-12-06: review components as a gallery grouped by family
  and variations. John accepted the revised approach (“sounds good”). The gallery
  replaces the isolated screen as the primary direction surface; the earlier
  screen remains context. This authorizes primary/secondary/cancel/destructive
  enabled/pressed/disabled specimens, four footer patterns and supporting
  foundations before direction approval. It does not grant visual approval.
- Approvals: product scope and component-gallery direction approved by John,
  2026-12-06. Gallery approval source: “yes it looks good” after the rendered
  gallery and direction proposal. Pass 04 supersedes the historical pending
  design gate. Immutable paired-reference publication remains pending. Ticket
  breakdown and issue publication were subsequently approved. Technical approval is recorded above. This does not
  authorize code.
- No builds, tests or simulator sessions run during this planning phase.
- GitHub issue publication authorized by John’s approval of the enriched
  breakdown/publication request. No commits or pushes authorized.

### Validation scope record

- Authority: [AGENTS.md](../../AGENTS.md#accessibility-scope), owner decisions
  2026-11-26 and 2026-11-30, and the
  [validation preflight](../agents/validation-scope.md#required-preflight).
- This phase: documentation accuracy, local links/source references,
  Figma structure/font inspection, rendered direction review and
  `git diff --check`. No runtime validation or application changes.
- Future implementation baseline: iPad Pro 11-inch portrait, the same iPad
  landscape and iPhone 16 Pro portrait, all at default system text size.
- Retain behavior, legibility, contrast, non-color meaning and touch targets;
  check Reduce Motion if changed interaction states introduce motion.
- Exclude Larger Text, new screen-reader audits and iPhone landscape. Preserve
  current scaling, labels and automation identifiers. No explicit exceptions.
- Historical mixed accessibility requirements retain their ordinary usability
  portions; excluded variants remain superseded by the dated owner decisions.
- Skills: plan-new-feature, grilling and write-product-spec for product planning.
  Design uses the connected figma-use, figma-spec, figma-generate-design and
  figma-generate-library guidance, scoped to the owner-authorized actions/footer
  gallery and reuse of native library actions, not a full app component library.
  Platform/interface and ticket skills enter at their respective later stages.
- Technical guidance: codebase-design, swiftui-pro and swift-testing. Exact
  proposed tests and inspected source are recorded in the linked technical design.
  Runtime/simulator evidence remains unverified; this phase runs documentation
  checks only.
- Ticket-stage skills: plan-feature-tickets and design-ticket; documentation
  checks only, with the same validation scope and no exceptions.
- Remaining gates: immutable baseline publication, ticket readiness and
  implementation authorization. Product, gallery and Pass 04 design
  approvals are recorded above; implementation acceptance remains separate.
  Update this record only against an identified owner authorization.

## Approved product delivery boundary

One combined delivery covers the foundations needed by the action family,
its Figma/code mapping, and these source-inspected consumers:

| Consumer | Current action region | Proposed treatment |
| --- | --- | --- |
| Completed Flight summary | Open Debrief | Shared primary action; preserve Debrief navigation. |
| Completed summary dismissal | Replace Return to Cockpit pill with native Close | Approved Close; preserve existing return handler and ended Flight. |
| Flight Plan review | Primary action, consequence text, update actions and destructive Flight Actions | Shared semantic action treatments and spacing; preserve workflow-dependent labels, availability and grouping. |
| Empty Flight Plans | Center Add action | Focused native control sizing and symbol/label spacing proposal. |
| Cockpit heading editor | Deferred to IMP-04 by John, 2026-12-06 | No heading-editor changes in this batch; unify the complete editor with the amendment editor together. |

Relevant sources:
[FlightCompletionSummaryView](../../NavigationFlight/Features/Flights/FlightCompletionSummaryView.swift),
[FlightPlanReviewView](../../NavigationFlight/Features/FlightPlans/FlightPlanReviewView.swift),
[CockpitView](../../NavigationFlight/Features/Cockpit/CockpitView.swift).
These are code observations, not current simulator or visual-match evidence.

Inventory other consumers and explicit exceptions, but do not migrate every
button in this delivery. Define only foundations actually exercised here;
do not invent unused component variants merely to fill a library.

## Behavior

### PR #290 Apple HIG reconciliation — changes requested, 2026-12-07

John requested remediation of the [review and standards addendum](https://github.com/johnbenz13/NavigationFlight/pull/290#issuecomment-7460679684).
The [paired native-toolbar specimen and review contract](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=169-492)
received direction approval from John on 2026-12-07 (“I approve, complete the
figma design”). The [complete review iteration](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=173-397)
has final paired approval from John on 2026-12-07 (“approved”), against
revision `2032f85cee75729cd439637d10eef527eebe3764`. Its
[review index](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=183-2079)
links all 24 states, governing specifications and lifecycle rules. The transient
tool-access blocker has cleared. Historical gallery/Pass 04 approvals remain intact.
R1 restores the existing contrast requirement independently. The
[ledger](../evidence/issue-286/README.md#figma-completion-ledger--2026-12-07)
records final design evidence and remaining runtime verification work.

- Measure heading and helper/consequence text against actual rendered backgrounds:
  at least 4.5:1 for normal text and 3:1 for large text. Native semantic styling
  alone is not proof. Disabled controls are exempt from these text thresholds;
  their disabled state must remain recognizable. Preserve typography/scaling.
- Retain one routine prominent primary action, a quieter update action when
  available and a separate destructive region. Distinguish choices through native
  styles/roles, labels and consequences rather than arbitrary sizes or color alone.
- Use native Liquid Glass where appropriate for navigation/floating controls;
  standard backgrounds/materials belong in the content layer. Do not turn all
  inline actions or information cards into glass. Preserve system feedback.
- Screen acceptance includes the full touch, safe-area/scroll and navigation
  lifecycle checks in the [navigation correction](APP-NAVIGATION-AND-FLIGHT-PLANS-LIBRARY_SPEC.md#pr-290-native-navigation-reconciliation--changes-requested-2026-12-07),
  including controls outside the component migration. Record legacy gaps
  explicitly rather than counting them as passing migrated-control evidence.
- Primary actions keep their current scrolling placement; persistent reachability
  is deferred to [#292](https://github.com/johnbenz13/NavigationFlight/issues/292).

Sources: Apple's [buttons](https://developer.apple.com/design/human-interface-guidelines/buttons),
[materials](https://developer.apple.com/design/human-interface-guidelines/materials#Liquid-Glass)
and [UI design guidance](https://developer.apple.com/design/tips/).
Retain the default-size device baseline and Larger Text/screen-reader deferrals;
these standards do not authorize unrelated restyling.

1. Equivalent action roles share approved geometry, typography, spacing and
   interaction treatment across the migrated consumers. Primary, secondary,
   destructive and completion meanings remain distinguishable. Completed status
   is not presented as an actionable control solely to reuse a visual style.
2. Each migrated action retains its existing label, action, availability,
   confirmation requirements, navigation destination and automation identifier.
   Shared appearance does not change commit, cancellation or persistence policy.
3. Enabled, pressed and disabled states are distinguishable. Disabled actions
   cannot invoke their operation. Styling introduces no new loading state or
   claim of durable success; existing progress/failure behavior remains intact.
4. Action groups preserve their hierarchy and association with consequence/helper
   text. Destructive Flight Actions remain separate from ordinary primary and
   update actions. Layout adaptation does not change action order or meaning.
5. Open Debrief continues to open the completed Flight's Debrief without changing
   completion, continuation, retry or return-to-cockpit behavior elsewhere.
6. Flight Plan review continues to choose its actions from the existing workflow
   state. Styling does not enable unavailable operations, mutate imported Flight
   Plans or bypass existing confirmation and failure handling.
7. **Deferred to IMP-04; preservation only in this batch.** Heading commit
   applies the current draft through the existing commit flow;
   Cancel preserves the earlier operational value. Heading normalization,
   adjustment controls, revision history and dismissal behavior remain unchanged.
8. Visible backgrounds and actual touch regions follow the approved component
   contract. Labels remain readable and actions reachable at the default system
   text size on the validation baseline, including relevant long and mixed
   Hebrew/English content. Color alone does not convey action meaning or state.
9. Unmigrated consumers retain their current presentation. The component inventory
   records migrated consumers, remaining consumers and intentional exceptions so
   a partial migration is explicit.

## Non-goals

- Heading/time control mechanics or wholesale editor redesign (IMP-04).
- Any heading-editor button migration in this batch, following the owner's
  2026-12-06 review correction. Generic commit/cancel gallery patterns remain
  available for future work; they do not authorize migrating this consumer.
- General typography, card, field, status, list or feedback migration (IMP-05).
- Restyling every screen, changing navigation or persistence architecture, or
  altering map gestures and operational route behavior.
- Changing existing feature contracts or silently replacing their Figma authority.

## Figma

### Post-approval comparison finding D1 — gray disabled removal approved

John approved “I see, so let's get with the gray out” on 2026-12-07 after
reviewing red Figma versus gray runtime snapshots. **Disabled Remove uses native
gray; enabled Remove remains red.** The [D1 correction iteration](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=196-2079)
supersedes only disabled review-body treatment: iPad portrait `196:2191`/`196:2329`,
iPad landscape `196:2467`/`196:2596`, phone portrait `196:2725`/`196:2854`
(initial/scrolled). Native button variants and editable components are retained.
The original `2032f85` pair remains historical. See the [decision and inspected
renders](../evidence/issue-286/approved-d1-gray.json) and [current comparison
record](../evidence/issue-286/review-final-comparisons.json). Application behavior
already complies. John subsequently approved the presented runtime evidence at
`3c2690b` on 2026-12-07; subsequent main integration checks are recorded separately.

- Historical gallery baseline: approved by John, 2026-12-06, including Pass 04.
  PR #290 native-review correction is `approved` by John on 2026-12-07; the completed [24-state iteration and review index](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=183-2079)
  have final paired approval. Runtime acceptance remains separate.
  Technical design and ticket breakdown subsequently approved. Publication is
  recorded in the [baseline manifest](../evidence/imp-02-03/PUBLISHED-BASELINE.md).
  Earlier “in review” captions in retained renders are historical.
  Stable file: existing
  [App Navigation and Flights Library](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1),
  already recorded in the Flight Plans specification as owner-verified in the
  configured project. Reuse a separate proposal page without changing approved
  historical iterations; no new file or library home is introduced.
- Current iteration: **IMP-02-03 · 02 · Component gallery**, page `76:36`.
  [Primary review gallery](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=77-47),
  [gallery review index](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=79-99).
  Previous **01 · Action direction**, page `72:344`, remains as
  [screen context](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=72-345),
  with its [historical review index](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=72-392).
  Gallery direction approver/date: John, 2026-12-06. Approved consumer targets
  include the Flight Plan integration and Pass 04 Close/Add corrections; see
  the linked baseline manifest for the complete approved pair and publication.
- Destination: configured [Navigation Flight project](https://www.figma.com/files/folder/676737789).
- Existing feature designs remain references under their specifications:
  [Flight Plans library](APP-NAVIGATION-AND-FLIGHT-PLANS-LIBRARY_SPEC.md#figma),
  [Flying a Leg](FLYING-A-LEG_SPEC.md#figma) and
  [completed summary delivery](COMPLETED-FLIGHT-SUMMARY_DELIVERY.md).
- Primary direction surface: component gallery, following the owner's correction.
  Flight Plan review on iPad portrait remains a context example, not the complete
  component-system proposal or a substitute for the gallery.
- Source reference: inspected and rendered existing approved review frame
  `41:76`. Direction 01 retains its contextual data and screen structure while
  replacing the primary and destructive action frames with Apple iOS/iPadOS 27
  **Button - Content Area** instances (component-set key
  `bba76d7e88d66c8704a07953ccc6056a185022b0`).
- Proposed treatment: Large / Title only / enabled; prominent native capsule
  for Continue to Cockpit, separate centered borderless destructive Restart
  Flight, both 50 pt high. The gallery direction is approved; consumer-specific
  integration remains subject to full design review.
- Gallery component sets:
  [NF/Action](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=77-46)
  has four roles (Primary, Secondary, Cancel, Destructive) × three states
  (Enabled, Pressed, Disabled), for 12 variants. Local wrappers retain nested
  Apple instances and editable native Label properties. Pressed proposes 72%
  opacity; it is not a measured native pressed-state contract. Disabled uses
  the native disabled variant. No completion-status button role is invented.
- [NF/ActionFooter](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=79-98)
  has four patterns: Single, stacked CommitCancel, Helper and DestructiveGroup.
  Gallery specimens are instances; source definitions sit outside the review
  frame. Labels illustrate the three consumers without claiming full screen
  integration. Native Label overrides remain nested rather than exposing a
  finalized application-level component interface.
- Supporting foundations show SF Pro action labels at 17 pt, helper text at
  13 pt, 50 pt visible action bounds and proposed 12 pt action/helper gaps.
  Existing native semantic colors and role geometry are reused. Six new spacing
  variables have explicit GAP scopes and proposal-only iOS code syntax; gallery
  margins/comparison spacing do not prescribe app-wide layout. No production
  Swift symbols or Code Connect mapping have been created.
- Typography: imported actions use SF Pro Regular 17 with no missing fonts;
  inherited context retains its previously approved Inter draft substitution.
  Production retains native system typography. This is not a new app-wide
  typography decision.
- Evidence: [Direction 01 rendered frame](../evidence/imp-02-03/direction-01-ipad-portrait.png),
  inspected 2026-12-06. Structure: 42 descendants (16 frames, 22 text nodes,
  2 rectangles, 2 instances), zero image-filled nodes; 834 × 1194 design frame.
  Both action labels and helper text are visible without clipping or overlap.
  This is Figma evidence, not simulator comparison or human visual acceptance.
- Gallery evidence: [Direction 02 rendered gallery](../evidence/imp-02-03/direction-02-component-gallery.png),
  inspected 2026-12-06, 1120 × 1319. Structural audit: 102 descendants
  (46 text, 18 frames, 38 instances), zero image-filled nodes, no missing fonts,
  all SF Pro. Repaired multiline notes/helper text after visual inspection;
  inspected the corrected direct render. The screenshot service initially
  returned stale dimensions; the retained export uses the corrected dimensions.
  Static visibility is verified; touch behavior, motion and runtime comparison
  remain unverified. John approved the gallery direction on 2026-12-06; full
  consumer/device design acceptance remains pending.
- Figma index links to the portable feature-branch specification URL and records
  source baseline, status and deferred coverage. The local document has not been
  published, so that branch link is not yet a resolvable shared approval artifact.
  An approval permalink requires separately authorized commit/publication.
- Follow the [product/Figma workflow](../workflows/PRODUCT-SPEC-FIGMA-WORKFLOW.md):
  use the owner's gallery-first direction adjustment, obtain explicit direction
  approval before full screen/device expansion, then obtain paired spec/design
  approval. Gallery construction does not grant approval of its visual choices.

## Direction gate and remaining coverage

John approved the gallery direction on 2026-12-06. Preserve its approved
geometry, emphasis, states and footer patterns while expanding
workflow-dependent Flight Plan actions, full heading-editor and completed-summary
screen context, plus iPad landscape and iPhone portrait. Inspect their governing
specifications and exact Figma references before designing those screens. Final
shared-library organization, production component interfaces, themes and any
necessary token additions remain to be settled from that coverage.

### Consumer coverage inventory after direction approval

Source inspection on 2026-12-06 identified the following next design coverage.
These are required targets, not completed screen designs or new approvals.

| Consumer | Action-region states to represent | Existing context authority | Current coverage |
| --- | --- | --- | --- |
| Flight Plan review | Not loaded: Load into Cockpit only. Loaded: Continue to Cockpit, consequence text and separate Restart Flight. Update available: add Load Updated Plan. Disabled: retain all visible actions and their groups, with activation unavailable. | [Current map-led G02 v2 direction](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=43-169); presentation behavior in `FlightPlanInspectionPresentation.swift`. | Gallery patterns approved. Current context node inspected structurally; new integrated designs pending. Earlier `41:76`/`72:345` examples predate this map-led context and cannot establish current full-screen coverage. |
| Heading editor | Commit revised heading plus Cancel; opened/reopened draft, adjusted draft, north crossing and cancellation retain existing editor mechanics and values. | [Current approved heading-draft screen](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=199-607), editor panel `199:655`, under approved iteration 10. | Current context located and inspected structurally. Gallery illustrates the footer; integrated editor and dismissal/commit state mapping pending. |
| Completed Flight summary | Open Debrief; normal, partial/no-track and manual-ending content retain the same navigation action. Existing Return, continuation, retry and Debrief loading/cancellation/failure behavior remain unchanged. | [iPad portrait](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-35), [iPad landscape](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-104), [iPhone portrait](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-177), governed by the [existing delivery notes](COMPLETED-FLIGHT-SUMMARY_DELIVERY.md). | Existing baseline nodes inspected structurally; gallery demonstrates the shared action. Integrated screen variants pending. |

The inventory above records the discovery checkpoint. Pass 03 below now provides
the baseline device and selected state studies. Preserve existing native
presentation and scrolling; only action-region appearance/composition is being
standardized. New loading, validation or error states must not be invented to
fill a component matrix. Figma evidence does not substitute for implementation
verification or human complete-design approval.

### Pass 03 — consumer integration, 2026-12-06

Review disposition: the heading board below is retained historical work and is
excluded from the active batch by the owner's subsequent review. Active consumer
scope is Flight Plan review and completed summary. Summary dismissal remains
under review; the older rendered Return to Cockpit pill is not a final contract.

[Central review index](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=85-98).
The stable gallery and review index remain in the existing shared proposal file.
New named study pages in the three existing feature files retain editable source
layouts and their chart assets without cross-file rasterization. Original
approved source frames are unchanged. All new study nodes are proposals.

| Board | Device baseline and state coverage | Retained render |
| --- | --- | --- |
| [Flight Plan review](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=161-17), page `160:312` | iPad portrait `160:313`, iPad landscape `160:421`, iPhone portrait `160:504`; update available `160:581`/`160:691`; saved plan `160:770`; disabled actions `160:841`; scrolled loaded/update/disabled phone states `163:34`/`163:105`/`163:177`. | [Rendered board](../evidence/imp-02-03/integration-flightPlan.png) |
| [Heading editor](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=298-80), page `297:1232` | iPad portrait `297:1233`, iPad landscape `297:1300`, iPhone portrait `297:1362`; north crossing `297:1420`; reopened draft `297:1474`. | [Rendered board](../evidence/imp-02-03/integration-heading.png) |
| [Completed summary](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=84-137), page `83:992` | iPad portrait `83:993`, iPad landscape `83:1064`, iPhone portrait `83:1139`; manual ending/no track `83:1206`; partial track `83:1275`. | [Rendered board](../evidence/imp-02-03/integration-summary.png) |

All compact studies now use 402 × 874, matching the configured iPhone Pro
reference. iPad contexts retain their source frame sizes (portrait 834 × 1194
or 1210; landscape 1194 or 1210 × 834). These are existing design viewports,
not a new device-support policy or measurements of runtime safe areas.

#### Presentation and behavior trace

| Product behavior | Integrated treatment and preserved transition |
| --- | --- |
| Behavior 1–4, 6, 8–9: Flight Plan action roles and availability | Native prominent Continue/Load primary, bordered Load Updated Plan secondary, separate destructive Restart and existing library removal. Not-loaded context says Saved Flight Plan; it offers no Continue/Restart. Busy context disables the existing operations. Action labels and consequences follow the inspected presentation model. |
| Behavior 2–4, 6, 8: review scrolling and consequences | Review region scrolls independently of map/tab context, following the existing ScrollView. Initial views intentionally clip offscreen content. Separate scrolled compact frames expose lower actions, consequences and library removal. Restart/removal stay distinct; existing confirmations remain required. Static frames do not prove interactive scrolling. |
| Behavior 2, 4, 7–8: heading drafts, commit and cancellation | A 344-point editor retains baseline/draft/adjustment content. Its 304-point-wide footer stacks 50-point Commit revised heading and Cancel actions with a 12-point gap. iPad keeps the editor near the top trailing edge; phone centers it. North-crossing specimen shows `000°`; the underlying operational value remains unchanged until commit. Cancel and backdrop dismissal retain the prior value under the existing code contract. |
| Behavior 2, 5, 8: completed-summary navigation | Open Debrief uses the same 50-point prominent native action on each layout and evidence variant. Return/continuation/retry routes are not redesigned. Study copy uses current Return to Cockpit and unavailable takeoff/airborne values rather than retaining obsolete illustrative source values. No new metric derivation is proposed. |

Native Apple **Button - Content Area** definitions are reused in all study files,
with the same roles and Large / Title only treatment approved in the gallery.
The source contexts use those shared published Apple primitives directly;
they are not linked instances of the unpublished local NF wrappers. A published
NavigationFlight Figma library and production SwiftUI component interfaces have
not been established or claimed. That mapping remains part of technical planning.

#### Verification and review limits

- Inspected all three rendered comparison boards, including baseline layouts and
  the additional state rows. Source chart images remain discrete content assets;
  no complete screen is embedded as a bitmap.
- Corrected a map line incorrectly reparented into the review region, saved-plan
  status text, compact baseline geometry and existing removal availability.
  Retained corrected Flight Plan and summary renders; heading needed no visual
  correction after its first comparison render.
- Final study audit covers 20 frames. All changed native action instances are
  50 points high, and the explicit font-loaded recheck reports zero missing fonts.
  A first cross-file batch reported transient missing fonts in review frames;
  scoped reads and the explicit recheck resolved that diagnostic. This is design
  geometry/font evidence, not runtime touch-target or behavior verification.
- No new animated interaction is introduced. Runtime Reduce Motion, contrast,
  touch behavior, scrolling, persistence, failures and cancellation will require
  implementation verification. Larger Text, new screen-reader audits and iPhone
  landscape remain excluded by the existing scope record.
- Native confirmation/failure/loading flows and unrelated cockpit controls retain
  their existing contracts. This pass does not restyle those flows or claim fresh
  runtime verification of them. Source reference artwork and illustrative data
  do not become application defaults.
- Human acceptance of these integrated layouts is pending. Product and gallery
  direction approval do not approve the new consumer studies. Final paired
  baseline also needs a publishable spec revision and explicit owner approval.
  No code, tests, builds, simulator runs, commits or pushes were performed.

## Delivery accounting

### Summary dismissal recommendation — pending design approval

Apple's current [button guidance](https://developer.apple.com/design/human-interface-guidelines/buttons)
favors recognizable system styles, semantic roles, clear hierarchy and adequate
hit regions. Rounded/capsule content buttons in the approved gallery are
compatible with the native iOS/iPadOS 27 library; this is not an instruction to
make every navigation or dismissal control a wide capsule. System controls should
own their platform appearance and states. Liquid Glass belongs primarily to
controls/navigation, not a decorative treatment for all content.

The current summary return action reveals the ended cockpit from a view overlay;
it does not pop a NavigationStack entry. A native bordered text button is valid,
but the wide standalone Return to Cockpit pill reads as a content action. For
this review surface, recommend a standard Close symbol in a dedicated top
toolbar, at the trailing edge, with an accessible label that explains closing
the summary returns to Cockpit. Retain the existing return handler, read-only
ended Flight and no-rearming contract. Keep Open Debrief as the content primary.
The toolbar's native geometry/material should be system-owned.

This recommendation follows Apple's
[toolbar navigation guidance](https://developer.apple.com/design/human-interface-guidelines/toolbars#Navigation)
on familiar Back/Close controls. A chevron Back control would be appropriate if
this became a real navigation-stack destination; introducing that navigation
change is outside this batch. Close is proposed presentation for the existing
return transition, not a new save, completion or recording operation. Revised
Figma frames are provided in Pass 04; owner approval remains pending.

### Pass 04 — Close control and empty-state Add spacing

Approved by John, 2026-12-06: “I've reviewed both design and I approve.” The
pending-review wording in this pass's original review notes below is historical
and superseded for these two artifacts. Technical design and final publication
of the paired baseline remain separate.

| Proposal | Exact Figma target | Evidence / review state |
| --- | --- | --- |
| Standard summary Close | [Comparison board](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=89-232); [iPad portrait](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=89-235), iPad landscape `89:313`, iPhone `89:392`, manual/no-track `89:465`, partial track `89:538`. | [Rendered board](../evidence/imp-02-03/summary-close-board.png), [iPad detail](../evidence/imp-02-03/summary-close-ipad.png). Native xmark at top trailing inspected; approval pending. |
| Empty-state Add spacing | [Focused action-region study](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=91-99), action `91:103`. | [Rendered proposal](../evidence/imp-02-03/empty-add-spacing.png). Inspected balanced icon/text spacing and visible label. This is an action-region specimen, not a complete app-screen reconstruction. |

Close uses Apple's native **Button - Liquid Glass - Symbol**, normal Glass,
enabled and non-destructive, with the nested symbol explicitly set to xmark.
The initial render exposed the asset's default checkmark; corrected all five
controls and inspected the updated board. The 50 × 50 design control sits in
a toolbar reference row with a Flight summary context label. Runtime material
and geometry remain system-owned. Activation retains the existing return
callback and must not resume recording, change completion or discard history.
The new frames remain proposals until human acceptance.

`FlightPlansEmptyView` currently uses a bordered-prominent Add button without
explicit control sizing. The toolbar uses a literal `+ Add` string; the empty
state uses a system-plus label. The screenshot shows the center control's more
compact vertical treatment, but source inspection alone does not establish the
runtime hit region or prove the framework's layout cause. Propose shared Large
native content-button treatment, system plus and Add label, a 50-point design
height and balanced horizontal space (140-point specimen width). Preserve
intrinsic label/layout adaptation; this width is not a fixed-width requirement
for every device. Keep the existing folder icon, description, loading indicator,
import action and toolbar availability. Specimen context/measurement annotations
are design documentation, not app copy. No application code or runtime checks
were performed for this spacing observation.

This slice provides the initial IMP-02 foundations and inventory, with IMP-03's
initial consumer migration. Neither roadmap entry becomes delivered merely by
approving this plan. Keep remaining library coverage and action migrations
explicit; decide their completion boundaries when approving the ticket breakdown.

Technical interfaces, exact test selections, design-state coverage and ticket
boundaries follow their approval stages. No implementation ticket is ready yet.

## Component inventory — issues #286–#288

| Design | Code mapping | Consumer / disposition |
| --- | --- | --- |
| NF/Action 77:46 (gallery 77:47) | `FlightActionButton`, emphasis and width policies | Flight Plan review primary, update and Restart actions migrated together. Native roles/styles/availability; no published Figma code library claimed. |
| NF/ActionFooter 79:98 | `FlightActionGroup`, `FlightDestructiveActionSection` | Review consequences and separate Flight Actions region. Existing native library removal retained outside this group. |
| Summary Close / Open Debrief | Remaining consumer, #287 | Not migrated by #286. |
| Empty Flight Plans center Add, Pass 04 91:99 / 91:103 | `FlightActionButton(width: .intrinsic)` with native plus/Add Label | Issue #288 consumer; native Large primary in ContentUnavailableView actions. Toolbar and loading/import ownership retained. |
| Heading and amendment editors | IMP-04 exception | Preserved; unify complete editors in their own scope. |
| Other cards, fields, statuses and buttons | IMP-05 exclusion | No general visual migration. |

[Issue #286 evidence](../evidence/issue-286/README.md) records current verification
and separate pending human visual acceptance. Historical approvals above remain
unchanged; they do not establish runtime parity.
