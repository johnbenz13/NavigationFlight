# Position Check map context — delivery breakdown

Status: breakdown approved by John, 2026-12-09 ("The plan is approved"). Technical approach approved by John in conversation ("Approved"). Published Story 5 as #310, enriched existing #148 as Story 1, and published Stories 2–4 as #311–313. Native blockers and sub-issue relationships are recorded on GitHub. Existing #148 was reread including comments (none) on 2026-12-09; open Position Check issues were checked for overlap. #164 retry, #163 other restoration and #217 larger-text follow-up remain separate.

Reuse the existing [validation scope](../POSITION-CHECK-MAP-CONTEXT_PLAN.md#validation-scope-record). All five drafts are vertical outcomes including implementation and verification, rather than separate UI/test/infrastructure tasks. Owner sequencing correction, 2026-12-09: deliver the fixture schemes first so every subsequent story can be tested interactively. #148 remains the first behavior fix. Proposed publication reuses #148 (rename/enrich, preserve original contract/trace), then creates four related issues linked to #148 and this common feature baseline. No duplicate restoration issue or invented parent issue.

| Story and full draft | Outcome | Dependency |
| --- | --- | --- |
| [Story 1](01-restore-original-map.md) | Original map restored on every exit; reuse #148 | Story 5 schemes available; first behavior fix |
| [Story 2](02-preserve-leg-reference.md) | Visible plane without camera changes; minimum zoom-out otherwise | Stories 5 and 1 merged |
| [Story 3](03-half-second-hold.md) | Initial/restart hold accepts at 0.5 seconds | Stories 5 and 1 merged |
| [Story 4](04-clear-aircraft-marker.md) | Clear pink plane and neutral fallback | Story 5 merged; schedule after #148 |
| [Story 5](05-simulator-fixture-schemes.md) | Three repeatable active-leg/GPS simulator schemes | None; deliver first, validate current behavior without requiring future fixes |

## Requirement → ticket → design → verification

| Requirements | Story | Exact approved design | Required proof |
| --- | --- | --- | --- |
| PCMC-01/02/08, restoration 06/11 | 1 / #148 | A 76:19, restored 76:85; loss 77:115/124; empty 78:134 | All exits actual camera/padding/annotation and overlay observations, domain preservation, real-chart before/after |
| PCMC-03–06 | 2 | visible 76:28/42, zoom 76:57, manual 76:71 | No-op/minimality, projected marker/occlusion, fresh samples/manual override, return A |
| PCMC-07, control 11 | 3 | control set 77:144 and all inventoried variants | Threshold/arbitration and single deadline tests; baseline control screenshots/interactions |
| PCMC-12, marker/guidance 11 | 4 | plane 76:9; recovery states 78:52/77/92/104/119/134 | True-course/neutral/layer tests, exact-node real-chart comparisons |
| PCMC-09/10, isolation 11 | 5 | outcome relationships 76:28/42/57; no new UI | Shared scheme/payload/isolation/replay tests, measured geometry and integrated simulator runs |

Node links, approved previews, editable component mappings and device regions are embedded in each draft or the [shared design inventory](../POSITION-CHECK-MAP-CONTEXT_DESIGN.md). Figma previews were inspected during design planning and approved by John; they are targets, not simulator evidence. Only feature-specific regions are approved.

## Publication and readiness gates (approval/publication now completed)

1. Owner approves this enriched breakdown and reuse of #148 before issue publication, as required by plan-feature-tickets.
2. Publish portable committed product/technical/design documents and retained previews before marking issues ready. John authorized commit/push on 2026-12-09; this checkpoint publishes the approved files. Replace local links/images with accessible revision-pinned URLs. This is a delivery-readiness blocker, not a missing product decision.
3. Publish/update issues in dependency order (Story 5, Story 1, then Stories 2–4) after authorization, preserve #148's existing reconciliation provenance/acceptance, apply genuine native blocking dependencies where available (otherwise explicit issue links), then read back bodies and dependencies. Use existing triage vocabulary only; do not label ready-for-agent while approval/baseline gates remain open.
4. Implementation authorization is separate. Before source work follow repository readiness/main-sync/branch and UI visual-contract gates. A later issue cannot begin until its actual blockers merge into main.
5. Story 5 acceptance proves ready-to-run schemes against the current app; it does not require Stories 1–4 to pass. Each later story uses those schemes for its own incremental acceptance and records any expected pre-fix behavior. After Story 4, repeat the combined scenarios as final integration evidence. Implementation evidence and owner rendered acceptance are outstanding for every story. No acceptance boxes are checked by planning approval; PR creation, merge and closure are separate decisions.

## Planning validation

Documentation/links and diff whitespace are checked at this checkpoint. No application tests, builds or simulator runs are appropriate for these documentation-only drafts. Projection feasibility, exact replay constants and rendered implementation matches remain unverified until implementation.

## Published tickets

- Story 5: [#310](https://github.com/johnbenz13/NavigationFlight/issues/310).
- Story 1: [#148](https://github.com/johnbenz13/NavigationFlight/issues/148).
- Story 2: [#311](https://github.com/johnbenz13/NavigationFlight/issues/311).
- Story 3: [#312](https://github.com/johnbenz13/NavigationFlight/issues/312).
- Story 4: [#313](https://github.com/johnbenz13/NavigationFlight/issues/313).

Read back all five titles/bodies and native dependencies after publication. New issues are sub-issues of source #148; #148 is blocked by fixture #310. #311/#312 additionally depend on #148; #313 depends on #310 and retains the owner scheduling rule that #148 is the first behavior fix. No ready label, implementation acceptance, commit, push or issue closure was applied. The published #310 body retains a portable requirements/technical/design snapshot, with exact Figma references in place of unavailable image embeds. The immutable spec/preview URLs and paired Figma backlink are finalized immediately after this authorized push and recorded on GitHub/Figma.
