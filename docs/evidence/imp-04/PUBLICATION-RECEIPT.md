# IMP-04 · Publication receipt

Published 2026-12-08 under John’s instruction: “proceed with the publication”.
This authorizes the scoped documentation/evidence commit and push, single GitHub
issue and Figma back-reference updates. No implementation, PR, merge or issue
closure is authorized by publication.

## Immutable baseline and ticket

- Commit: [`115ca11dfce90be297e19295b5c974eab8af4331`](https://github.com/johnbenz13/NavigationFlight/commit/115ca11dfce90be297e19295b5c974eab8af4331).
- Branch: `feature/heading-eta-editors`.
- [Product specification](https://github.com/johnbenz13/NavigationFlight/blob/115ca11dfce90be297e19295b5c974eab8af4331/docs/features/HEADING-ETA-EDITORS_SPEC.md).
- [Technical design](https://github.com/johnbenz13/NavigationFlight/blob/115ca11dfce90be297e19295b5c974eab8af4331/docs/technical/HEADING-ETA-EDITORS-TECHNICAL-DESIGN.md).
- [Design/approval manifest](https://github.com/johnbenz13/NavigationFlight/blob/115ca11dfce90be297e19295b5c974eab8af4331/docs/evidence/imp-04/PUBLISHED-BASELINE.md).
- [Artifact SHA-256 inventory](https://github.com/johnbenz13/NavigationFlight/blob/115ca11dfce90be297e19295b5c974eab8af4331/docs/evidence/imp-04/baseline-artifacts.json).
- [Implementation ticket #308](https://github.com/johnbenz13/NavigationFlight/issues/308).

John approved the editor designs and technical design/single-ticket scope on
2026-12-08. Approval is limited to Heading/ETA editor regions and states. The
illustrative lower console is incorrect and must not be copied; surrounding UI
retains its existing authority. Publication does not expand this scope.

The product specification consolidates the already approved ticket requirements;
no new behavior was added. HET-01 through HET-09 map to the one ticket, which
contains the consumer inventory, technical seam, exact visual targets, state and
fixture trace, acceptance criteria and future verification contract.

## Verified external references

Issue #308 body was read back and matched the intended body after newline
normalization. It is open with `enhancement`; no readiness label or assignment
was added. No sibling dependency or source GitHub parent was identified; roadmap
IMP-04 remains the parent scope. IMP-05 is not a blocker.

The [Figma matrix approval index](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=119-99)
caption `119:101` links to the product spec, technical design and manifest at the
exact baseline SHA. A separate readback verified all three hyperlinks, approved
status, approver/date and the explicit lower-console exclusion. Editor geometry
was not changed during publication. Figma remains editable; retained renders,
node records and written rules pinned at the Git SHA freeze the reference, not
a native Figma version. This receipt does not replace the content baseline.

## Checks and remaining gates

- Local document paths/links, JSON integrity and PNG signatures passed.
- All 20 artifact SHA-256 hashes match the baseline inventory.
- All 21 published file blob identities match the baseline Git tree.
- Unstaged and staged whitespace checks passed before baseline publication.
- No source/project/runtime-resource changes; no build, tests or simulator run.

The missing-reference/publication gates are resolved. Earlier pending-publication
statements in frozen planning history are superseded by this receipt. Future
implementation still requires explicit authorization, repository Git/dependency
readiness, mandatory pre-edit visual inspection and the normal scoped build,
test, simulator and human acceptance workflow. Close #308 only after its eventual
implementation PR merges unless John explicitly chooses another closure point.
