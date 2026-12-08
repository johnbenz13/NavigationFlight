# Heading/ETA editors · IMP-04

Approved future behavior; not delivered implementation. This publication
consolidates the approved [ticket contract](../evidence/imp-04/TICKET-DRAFT.md)
without adding product behavior. John approved the editor designs, technical
design and single-ticket scope on 2026-12-08 and then authorized publication.
[Technical design](../technical/HEADING-ETA-EDITORS-TECHNICAL-DESIGN.md).

## Outcome and requirements

| ID | Approved contract |
| --- | --- |
| HET-01 | Share the amendment-derived magnetic heading dial and time wheel inputs across combined amendment, heading-only and elapsed-ETA compositions. |
| HET-02 | Operational heading retains baseline, magnetic 001...360 normalization, continuous north crossing, exact slow selection, fast/coast interaction, interruption, draft/commit/cancel and history. No unset/Clear. |
| HET-03 | Direct map ETA, IP callout → Revise/Edit ETA and lower-console Next ETA resolve the correct canonical target and open the same time-only editor. Preserve entry availability and selection semantics. |
| HET-04 | ETA remains elapsed MM:SS, supports minutes beyond 59, seconds carry/borrow and precise selection, without amendment duration cap or full-duration wrap. Retain initialization rounding and moving-minimum calculation. |
| HET-05 | Flight owns ETA minimum/commit validation. Clock advance alone does not modify an untouched draft; stale draft disables commit and is revalidated at commit. Equality is allowed. Cancellation restores prior committed value or removes an uncommitted draft. |
| HET-06 | Amendment retains Not set, independent Clear, partial values, Check/Done, positive new durations up to 59:59, cyclic carry/wrap and unchanged accepted longer durations until deliberate editing. |
| HET-07 | Dismissal, target/leg changes and interrupted gestures cannot apply stale input elsewhere. Existing failures, recording journal, recovery, eligibility, confirmation and retry remain feature-owned. |
| HET-08 | Editor controls/actions remain legible and reachable in the approved baseline layouts, including body scrolling with pinned amendment footer and relevant Reduce Motion behavior. |
| HET-09 | Only Heading/ETA editor regions are approved design targets. Preserve existing surrounding UI. The lower console shown in Figma is incorrect illustrative context and must not be copied. |

No imported Flight Plan, storage schema, recording lifecycle, navigation model,
map gesture, frequency/report/Position Check action or unrelated callout redesign.
Shared inputs do not own workflow policy or persistence. No production gallery
route is introduced. Editor states, exact fixtures/reproduction steps and planned
verification are maintained in the single ticket, not duplicated here.

## Validation scope record

Reuse the [approved scope record](../evidence/imp-04/TICKET-DRAFT.md#validation-scope-record).
Inspected source: `0a026437b3a46d9827e236a663253077c7e104ef`.
Publication checks documentation, referenced paths, JSON, PNG signatures, hashes,
Git whitespace and published GitHub/Figma readback. No app builds/tests/simulator.
Future implementation: default system text size, iPad Pro 11-inch portrait and
landscape, iPhone 16 Pro portrait; retain legibility, contrast, touch and relevant
Reduce Motion. Larger Text, new screen-reader audits and iPhone landscape remain
excluded under AGENTS.md. Preserve existing scaling/support. No exceptions.

## Figma

- File: [Heading/time editor studies](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw).
- Status: **approved**, John, 2026-12-08, **editor regions only**.
- Iterations: Direction 01 component gallery and Context pass 02.
- [Gallery 110:3595](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=110-3595).
- [Device matrix 119:99](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=119-99).
- [Entry paths 119:5063](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=119-5063).
- [State coverage 119:6544](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=119-6544).
- [Tight layouts 122:3971](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=122-3971).
- Exact frames, editor-region IDs, exceptional states and reproduction are in the
  [ticket](../evidence/imp-04/TICKET-DRAFT.md#entrystate-trace-and-reproduction)
  and [state record](../evidence/imp-04/context-state.json).

Approval source: “Looks good, I approve the design. Make sure to mention that the
design is for the Heading/ETA edit components and not for the rest of the design.
I've seen for example that the lower console is not the proper one”.
Technical/single-ticket approval: “I approve the tech design and the single-ticket
scope”. Publication: “proceed with the publication”.

Figma stays editable. The [baseline manifest](../evidence/imp-04/PUBLISHED-BASELINE.md)
and hashed renders at the published Git SHA freeze the reviewed reference; no
immutable native Figma version or published component library is claimed. Earlier
captions in retained renders are review history, superseded by the scoped approval.
The Figma matrix caption links back to this spec at the exact publication SHA.
Implementation and rendered-result acceptance remain separate decisions.
