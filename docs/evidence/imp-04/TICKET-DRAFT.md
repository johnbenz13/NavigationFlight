# IMP-04 — Standardize heading and time editors across cockpit workflows

Status: Heading/ETA editor component designs approved by John, 2026-12-08;
surrounding screen designs excluded. Technical design and single-ticket scope
approved by John, 2026-12-08. Publication authorized by John: “proceed with the
publication”. Implementation authorization remains separate. Owner reference: supplied screenshots and instruction to
use the amendment editor’s heading/time controls everywhere, separable when needed.
Screenshots are identified by visible content, not attachment order.

## Validation scope record

Inspected revision: `0a026437b3a46d9827e236a663253077c7e104ef`.
Authority: [AGENTS.md](../../../AGENTS.md) and
[validation preflight](../../agents/validation-scope.md#required-preflight).
This phase: document accuracy, source/reference paths and `git diff --check` only.
No application edits, builds, tests or simulator launches. Publication authorization
permits this scoped documentation/evidence commit and push, the GitHub issue and
Figma reference updates. Earlier no-publication notes below are historical.
Future baseline: iPad Pro 11-inch portrait/landscape and iPhone 16 Pro portrait,
default system text size. Retain contrast, legibility, non-color distinctions,
touch areas and relevant Reduce Motion behavior. Larger Text, new screen-reader
audits and iPhone landscape remain excluded; preserve existing scaling/support.
No exceptions. Historical mixed accessibility criteria retain ordinary usability
checks only. Skills: plan-feature-tickets and design-ticket. Exact test selection
awaits inspection of test bodies/helpers during technical enrichment.
Later authorization: John approved the Heading/ETA editor designs on 2026-12-08,
explicitly excluding the rest of the screen. No validation scope expansion.
Current phase: technical design and one-ticket enrichment authorized by John’s
“proceed with the next phase”. Technical design and single-ticket scope approved by John on 2026-12-08: “I
approve the tech design and the single-ticket scope”.
Checks remain documentation-only. John subsequently authorized publication;
implementation remains unauthorized. Add PNG signatures, artifact hashes and remote
blob/issue/Figma readback to the publication checks.
Skills: plan-feature-tickets, design-ticket and codebase-design.

## Owner design approval and authority boundary · 2026-12-08

John: “Looks good, I approve the design. Make sure to mention that the design is
for the Heading/ETA edit components and not for the rest of the design. I've seen
for example that the lower console is not the proper one”.

Approval covers the shared heading/time inputs and their combined amendment,
heading-only and elapsed-ETA editor compositions, editor actions/states and the
shown constrained-layout adaptations. It does not approve whole screens.

The lower console shown in these studies is not the correct current design and
must not be copied. All surrounding UI—including the lower console, map and route
overlays, navigation/tab bars, callouts outside the editor, frequency/report/
Position Check actions and amendment list—is illustrative context only. Existing
approved designs and feature contracts remain authoritative for those regions.
Implementation and visual comparison must isolate the exact editor regions;
these frames do not authorize rebuilding or restyling their surrounding screens.

This scoped approval supersedes earlier pending-review wording in historical
artifacts. Figma board captions also record the boundary; retained screenshots
are review-time renders and may retain their earlier captions. Design approval
is separate from technical agreement, implementation acceptance and PR approval.

## Outcome and component family

The pilot uses the same heading dial and minutes/seconds input mechanics and
visual hierarchy wherever heading or time is edited. Use the amendment editor
shown with “Magnetic heading”, semicircular dial, “Leg time”, minute/second wheels
and Check/Done as the source pattern. Compose three variants:

1. Combined heading and leg-time editor for route amendment.
2. Heading-only editor for operational heading revision.
3. Time-only editor for elapsed ETA revision, shared by all ETA entry points.

Shared controls do not own workflow eligibility, operational values, confirmation,
persistence or navigation. Amendment duration and elapsed ETA remain distinct
values with distinct validation. A future technical design should describe the
shared input interface and workflow adapters before implementation.

## Consumer inventory and behavior contract

| Consumer / entry | Standard presentation | Preserve |
| --- | --- | --- |
| Amendment leg editor | Combined dial and minute/second wheels | Partial entries, Not set/Clear, Check/Done semantics, optional cues and original-leg inspection |
| Lower-console operational heading | Heading-only dial instead of ±1° editor | Baseline context, draft, explicit commit/cancel, normalization, revision history |
| ETA opened directly on map | Time-only wheels instead of ±5 seconds | Target identity, moving minimum, explicit commit, cancellation |
| Identification Point callout → Revise/Edit ETA | Same time-only editor | Callout selection, target identity, existing eligibility and report-reached action |
| Lower-console Next ETA | Same time-only editor | Correct next target, same minimum/commit policy, existing entry availability |

Retain current map selection/gestures, route/Flight identity, recording lifecycle,
read-only imported Flight Plans and unrelated callout actions. Inventory additional
editable heading/time consumers before declaring “everywhere” complete; list any
newly discovered consumer or justified exclusion explicitly.

## Required invariants

- Heading remains magnetic and normalized across north. Replacing the stepper
  must preserve exact one-degree selection, fast/slow dial interaction and
  interruption behavior from the source control.
- Editing does not alter an operational heading or ETA before explicit commit.
  Cancel/backdrop dismissal retains the earlier operational value where that is
  the existing contract. Changing target/leg must not apply a stale draft elsewhere.
- ETA is elapsed time, not a clock-time picker or amendment leg duration. Its
  minimum advances with the Flight; revalidate at commit and preserve existing
  stale-draft rejection. Cyclic wheels must not wrap ETA below that minimum.
- Amendment keeps incomplete entries, positive newly entered durations up to
  59:59, and already accepted longer durations until deliberately edited.
  Do not apply the amendment limit or Not set semantics to ETA implicitly.
- Preserve existing error/retry/confirmation and persistence behavior. Shared
  appearance does not make the amendment’s Done action an operational commit.
- Preserve automation identifiers where their controls remain; record explicit
  replacements for retired steppers and add stable identifiers for shared controls.

## Source grounding

Roadmap authority:
[IMP-04](../../architecture/CODEBASE-AND-UI-IMPROVEMENT-ROADMAP.md#imp-04--headingtime-inputs-and-editor-surfaces).
Inspected existing interfaces, not proposed new production types:

- [Heading section](../../../NavigationFlight/Features/Cockpit/RouteAmendmentHeadingSection.swift)
  receives amendment entry/intent and embeds the compass.
- [Time section](../../../NavigationFlight/Features/Cockpit/RouteAmendmentTimeSection.swift)
  receives amendment entry/intent and embeds separate cyclic wheels.
- [Cockpit heading editor](../../../NavigationFlight/Features/Cockpit/CockpitView.swift)
  currently shows baseline/draft and ±1° actions with commit/cancel.
- [Map ETA editor](../../../NavigationFlight/Map/OfflineAviationMapView.swift)
  currently shows target/draft/minimum and ±5-second actions.

Extract reusable inputs without exposing amendment-specific entry/intent types to
ordinary heading/ETA consumers. Keep feature-owned validation and commits behind
adapters. Reuse delivered IMP-02/03 action styles where applicable after inspecting
their current interfaces; no speculative dependency on every sibling ticket.

## Visual contract — approved editor regions only

Use Direction 01 plus Context pass 02 and the exact frame/state matrix below.
The scoped owner approval above supersedes the initial pending adaptation notes.
Each frame supplies authority only for its Heading/ETA editor region. Use existing
approved patterns for native alerts, original-leg inspection and optional cues.
Reuse shared input mechanics and existing action styles as mapped in the
[technical design](../../technical/HEADING-ETA-EDITORS-TECHNICAL-DESIGN.md).

Retain the shown semicircular magnetic dial, minute/second wheels, baseline or
moving-minimum context, explicit operational commit/Cancel, and amendment pinned
Check/Done. Apply the approved compact/landscape adaptations listed below.
Do not copy illustrative lower-console geometry or any surrounding screen chrome.
Simulator comparisons must identify exact editor nodes and matching state/viewport;
Figma renders are design evidence only, not runtime verification.

## Acceptance and planned verification

- [ ] Combined, heading-only and time-only variants use shared heading/time inputs.
- [ ] Every inventory entry uses the standard family; remaining exceptions are explicit.
- [ ] Operational heading keeps draft/commit/cancel, north normalization and history.
- [ ] All ETA routes open the same editor for the correct target and preserve moving
  minimum, stale-draft rejection and explicit commit without duration wrapping.
- [ ] Amendment retains unset/partial/clear and existing accepted-duration behavior.
- [ ] Wheel carry, exact selection, fast/slow dial input and gesture interruption work.
- [ ] Target/leg changes, dismissal and errors cannot silently mutate another value.
- [ ] Default-size controls remain legible and reachable on the baseline; contrast,
  touch areas and relevant Reduce Motion behavior pass objective checks.
- [ ] Exact approved Figma ↔ simulator comparisons are recorded for affected states;
  John separately approves rendered implementation.

Future verification: focused existing domain tests plus consumer integration/UI
coverage for each entry, cancel/reopen, advancing minimum during editing,
north crossing, carry, partial entries and accepted durations above 59:59.
Inspect exact tests/helpers first; do not execute deferred text-size variants.
Use Swift Testing for any new domain tests and XCUIAutomation for interactions.
Build, simulator checks and test execution belong to authorized implementation.

## Approved technical agreement and delivery slice · 2026-12-08

Full interface, ownership, arithmetic, cancellation, migration and test contracts:
[Heading/ETA editors technical design](../../technical/HEADING-ETA-EDITORS-TECHNICAL-DESIGN.md).
Proposed types there are additions, distinct from inspected existing interfaces.

1. **IMP-04 — Standardize Heading/ETA editors across cockpit workflows.** One
   implementation ticket delivers shared inputs, combined amendment, operational
   heading and all ETA entries with regression/visual evidence. No library-only
   ticket and no dependency on IMP-05. Existing IMP-02/03 action controls are reused.

| Requirement | Ticket | Design target | Verification |
| --- | --- | --- | --- |
| Shared heading, normalization and explicit commit/cancel | IMP-04 | Heading device frames and north/cancel states below | Dial/motion tests, heading UI commit/cancel/reopen, revision journal |
| Shared elapsed ETA through every entry | IMP-04 | ETA device frames; entry scenes 119:5069, 119:5435, 119:5810 | Each route resolves canonical target; cancel/commit/history integration |
| ETA minimum, stale draft, beyond-hour values | IMP-04 | 119:6550, 119:6593, 124:3630 | Clock-controlled adapter/domain tests; 59:59/60:00 carry; stale commit race |
| Amendment unset/partial/Clear/accepted durations | IMP-04 | Combined frames; 119:6709, 119:6749 | Existing duration tests, partial/reopen/Check/Done UI |
| Safe interruption, target change and failure | IMP-04 | 119:6638, 119:6673, 119:6984; existing motion pattern | Session callback rejection, no unintended journal writes, error/exit UI |
| Reachable adaptive editor layouts | IMP-04 | Nine device frames and scrolled 122:3977, 122:4090 | Three baseline device/orientation comparisons, pinned footer/touch checks |
| Preserve surrounding approved UI | IMP-04 | Existing feature contracts; excluded reconstructed console | Source diff and simulator regression inspection |

Technical design and single-ticket scope approved by John, 2026-12-08.
Blocking gates before implementation: final published ticket, immutable approved
product/design reference and implementation authorization. This local
draft is not a published product-spec permalink. Record publication identifiers
and readback when that step is authorized; no new issue is created now.

Acceptance boxes above describe future implementation evidence and remain
unchecked. Design approval does not constitute implementation acceptance.
Documentation at delivery must update the roadmap/shared-input references and
record all consumers, retained exceptions, tests and exact visual evidence.

## Design-pass authorization · 2026-12-08

John requested “let’s proceed” after the proposal to create the component gallery.
This authorizes Figma gallery studies and local design evidence, not application
implementation, issue publication, commits or push. Scope remains the recorded
heading/time family, default text size and existing validation exclusions.
Design skills: figma-use, figma-generate-library and figma-generate-design.
Reuse the existing D05.2 amendment file for this named proposal page; preserve
approved source frames. Gallery direction approval precedes in-context expansion.

## Direction 01 · component gallery · 2026-12-08

[Review the gallery in Figma](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=110-3595)
· [Editor compositions detail](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=110-5074)
· [Retained full gallery](gallery-direction-01.png)
· [Retained editor detail](editor-compositions-01.png).

New named page 110:2818 in the existing amendment reference file; D05.2 approved
source frames remain untouched. Local components are outside the review board;
the gallery uses instances, editable text and vector compass ticks from the source
Canvas algorithm, not a screenshot of the editor.

| Family | Definition | Specimens |
| --- | --- | --- |
| Heading | NF/HeadingControl 110:3437 | 176°, north 360°, unset; separate operational wrapper hides Clear |
| Time | NF/TimeControl 110:3594 | Duration populated/partial/unset; ETA valid/at minimum/below advanced minimum |
| Compositions | NF/HeadingTimeEditor 110:5073 | Combined amendment with Check/Done; heading-only commit/cancel; ETA-only commit/cancel |

The operational heading example retains the imported baseline. All ETA entry
points reuse the time-only composition; minimum information and disabled stale
commit are visible proposals. Amendment retains independent Clear/Not set and
partial entries. Empty previous minute rows at zero in ETA avoid suggesting
amendment full-duration wrap. Illustrative values are not new defaults or bounds.

Validation: rendered gallery and composition detail inspected; repaired row/footer
height, single-line Not set and compass readout clearance. Final structural check
reports SF Pro only, 51 instances, 203 text nodes, 910 vector nodes and no image-filled
nodes inside the gallery. This proves editable design structure, not interaction
or production behavior. See [audit](gallery-audit.json) and [state](gallery-state.json).

Direction approval: John, 2026-12-08, “The designs are great”.
Next authorized pass (“proceed with what’s next”): in-context iPad
portrait/landscape and iPhone portrait, plus target-change, dismissal, validation
and retry branches. These are not claimed covered by the component gallery.
No GitHub publication, application changes, builds/tests, commits or pushes.

## In-context pass authorization · 2026-12-08

John approved the gallery (“The designs are great”) and requested the next pass
(“proceed with what’s next”). Design scope now includes the three baseline
device/orientation variants, each heading/ETA entry point, minimum/cancel/target
change and existing error handling. Same validation scope; no runtime validation,
application changes, commits, pushes or issue publication authorized.

## Context pass 02 · review ready · 2026-12-08

Gallery direction is approved by John (“The designs are great”); this expanded
pass remains pending human review. Existing D05.2 and gallery control definitions
were preserved; new context-specific adaptive definitions sit outside the review
boards. The gallery caption now records its approval; retained direction renders
remain the historical review images.

- [02A · Device/context matrix](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=119-99)
  — [retained board](context-device-matrix.png).
- [02B · ETA entry and cancellation paths](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=119-5063)
  — [retained board](context-entry-paths.png).
- [02C · Validation, target change and recovery](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=119-6544)
  — [retained board](context-state-coverage.png).
- [02D · Scrolled amendment controls](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=122-3971)
  — [retained board](context-scrolled-controls.png).

### Context/device coverage

All nodes below are in the same amendment/gallery Figma file. Device frames are
834 × 1194 iPad portrait, 1194 × 834 iPad landscape and 402 × 874 iPhone portrait.
The Apple library phone chrome is reused for this size class; its component name
is not evidence of a different supported-device policy.

| Consumer | iPad portrait | iPad landscape | iPhone portrait |
| --- | --- | --- | --- |
| Operational heading | 119:106 | 119:832 | 119:1362 |
| Shared elapsed ETA editor | 119:1924 | 119:2312 | 119:2669 |
| Combined amendment editor | 119:3036 | 119:3862 | 119:4453 |
| Amendment, scrolled to time | Main portrait fits the full body | 122:3977 | 122:4090 |

Compact heading drops the redundant inner Magnetic heading row and secondary
cancellation helper; the magnetic subtitle, baseline, dial and explicit Cancel
remain. Landscape ETA drops only the secondary cancellation helper to retain the
full time controls and explicit Cancel. These editor adaptations are included in the scoped owner approval above;
the original gallery definitions remain intact.

The combined editor retains body scrolling with pinned Check/Done in tight
layouts. The main and scrolled frames together establish reachability; the main
compact/landscape frames do not claim to show all body content simultaneously.
Measured editor bounds stay above the console in all nine baseline frames and
both scrolled companions. Static bounds do not prove runtime touch behavior.

Surrounding map and console content provide illustrative existing-workflow
context. Geographic chart imagery is reused as a discrete asset, with editable
route overlays and UI. These studies do not authorize unrelated console, map,
frequency, recording or navigation changes; existing feature contracts continue
to govern those regions.

### Entry/state trace and reproduction

| Requirement/state | Exact target | Reproduce in future implementation verification |
| --- | --- | --- |
| Heading draft/commit/cancel | Device matrix heading frames; closed result 119:6984 | Active Flight → lower-console heading; draft 176° against operational/baseline 196°; Cancel leaves 196°, commit uses existing handler |
| Direct map ETA | Entry scene 119:5069 → shared editor device frames | Tap map timing target IP1; open elapsed editor |
| IP callout → Revise ETA | 119:5435 → shared editor device frames | Select IP1; Revise ETA; keep Report IP1 reached separate |
| Lower-console Next ETA | 119:5810 → shared editor device frames | Tap Next ETA; resolve the current next target with existing handler |
| ETA Cancel/backdrop dismissal | 119:6180 and existing domain cancellation pattern | Edit draft then Cancel/dismiss; retain earlier operational ETA 04:17 |
| Equal moving minimum | 119:6550 | Draft 00:30 and minimum 00:30; existing commit policy allows equality |
| Minimum advanced/stale draft | 119:6593 | Draft 00:25 falls below minimum 00:30; disabled action plus preserved commit-time revalidation |
| Target change | 119:6638 | Cancel IP1’s draft before IP2 opens its own 05:30 draft; no cross-target commit |
| Recording save failure | Native alert 121:7840 in state scene 119:6673 | Existing save failure: “Couldn’t Revise ETA”; navigation unchanged; OK dismisses, retry uses the existing commit action |
| Amendment partial/independent Clear | 119:6709; gallery unset/partial variants | Clear one component, Done retains the partial entry; Check does not overwrite it |
| Accepted longer amendment duration | 119:6749 | Retain accepted 60:00 until deliberate editing; new-entry cap and wrap remain amendment policy |
| Elapsed ETA beyond an hour | 124:3630 | ETA 61:15, minimum 60:30; minute neighbors 60/61/62, without amendment cap or full-duration wrap |
| North crossing/gesture interruption | 119:6780 plus existing D05.2 gesture contract | 359° → 360° → 001°; stop momentum on contact; Reduce Motion removes coast |

Durable failure handling was checked against `presentNavigationCommitFailure` in
CockpitFeatureView: “The recording couldn’t be saved. Navigation remains
unchanged.” ETA cancellation/target changes were checked against
`dismissMapCallout`, `selectTimingTarget`, `reviseNextETA` and Flight’s existing
ETA draft/commit methods. This is source inspection, not executed behavior.

Optional amendment cues, original-leg inspection, Check comparisons, read-only
accepted entries and unrelated confirmation/error surfaces retain their existing
approved feature patterns. They are not redesigned by this input-family pass.
Historical heading/ETA screen treatments are replaced only in the input/editor
regions listed here. Existing unavailable/reached/completed target eligibility,
revision history and persistent recording contracts remain feature-owned.

### Validation and remaining gates

Rendered context/device matrix, representative portrait/compact/landscape frames,
entry/state boards and scrolled companion states were inspected. Fixed constrained
footer bounds, Not set/readout wrapping, callout label alignment and range-example
readouts. Final structural evidence reports SF Pro throughout, no missing fonts
and only discrete geographic chart images; there is no full-editor screenshot
used as a design layer. See [final audit](context-final-audit.json),
[current state](context-state.json) and [initial bounds audit](context-audit.json).

All screenshots here are Figma renders. No simulator, runtime gesture, persistence,
build or test verification is claimed. Document links, JSON integrity and
`git diff --check` are the checks for this phase. No source changes, issue
publication, commits or push. Scoped owner design acceptance is now recorded
above. Technical design and single-ticket scope are now approved above; ticket and
immutable reference publication remain outstanding. Implementation is not begun.

## Publication baseline · 2026-12-08

John authorized publication: “proceed with the publication”. The
[product specification](../../features/HEADING-ETA-EDITORS_SPEC.md) consolidates
the approved product contract without expanding it. The
[baseline manifest](PUBLISHED-BASELINE.md) and artifact inventory freeze this
draft, the technical design and retained design evidence at the publication
commit. The subsequent publication receipt records the exact SHA and issue URL,
superseding historical missing-publication statements. No implementation is
authorized or claimed; normal ticket readiness and visual-contract gates remain.
