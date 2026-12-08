# IMP-04 · Published baseline

John authorized publication on 2026-12-08: “proceed with the publication”. This
checkpoint contains approved planning documents and retained design evidence only.
No implementation, runtime validation, PR or merge is claimed.

## Approved reference

- [Product specification](../../features/HEADING-ETA-EDITORS_SPEC.md).
- [Technical design](../../technical/HEADING-ETA-EDITORS-TECHNICAL-DESIGN.md).
- [Single implementation ticket, coverage and approval record](TICKET-DRAFT.md).
- [Artifact SHA-256 inventory](baseline-artifacts.json).
- Source inspected: `0a026437b3a46d9827e236a663253077c7e104ef`.
- John approved editor design, technical design and single-ticket scope, 2026-12-08.

## Frozen evidence and mutable Figma

| Target | Live Figma node | Frozen artifact |
| --- | --- | --- |
| Component gallery/compositions | 110:3595, 110:5073 | gallery-direction-01.png, editor-compositions-01.png, gallery-state.json |
| Device matrix | 119:99 | context-device-matrix.png, context-state.json |
| Heading phone | 119:1362 | context-heading-phone.png |
| ETA landscape | 119:2312 | context-eta-landscape.png |
| Amendment phone | 119:4453 | context-amendment-phone.png |
| ETA entry paths | 119:5063 | context-entry-paths.png |
| Validation/exit states | 119:6544 | context-state-coverage.png, context-final-audit.json |
| Scrolled controls | 122:3971 | context-scrolled-controls.png, context-adaptive-state.json |

Figma file: `JCyQhDDzCPfrrbv6SBcwKw`. Exact target links and reproduction steps
are in the specification/ticket. Scope is **Heading/ETA editor regions only**;
the reconstructed lower console is incorrect context. All surrounding UI remains
outside approval. Historical renders may retain pending-review captions; scoped
approval in the specification and current node records supersedes those captions.

The commit containing this manifest is the immutable content baseline. A later
publication receipt records its SHA, verified remote blobs, issue and Figma back
references; it does not replace the baseline. Git-pinned renders, node records and
written rules freeze the evidence without claiming a native Figma version.

Validation remains documentation-only: links/paths, JSON, PNG signatures, hashes
and diff checks. Follow the ticket's default-size device scope during subsequent
implementation. Publication resolves the missing-reference gate only. Normal
Git/dependency readiness, pre-edit visual inspection, explicit implementation
authorization and later human rendered-result acceptance remain required.
