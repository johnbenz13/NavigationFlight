# Issue #281 scope record and verification

Date: 2026-12-05. Base: `7d77e84`; branch:
`feature/validation-scope-and-agent-preflight`. Implementation verification below was recorded before commit. The owner later
authorized commit, push and a review PR; human acceptance and merge remain separate.

## Resolved scope record

- Task: [#281](https://github.com/johnbenz13/NavigationFlight/issues/281) only;
  owner explicitly authorized documentation implementation and acceptance comment.
- Governing decisions: [AGENTS.md](../../../AGENTS.md#accessibility-scope),
  2026-11-26 screen-reader/cockpit scope and PR #248 deferral; 2026-11-30 default
  system text size throughout the app.
- Explicit active-ticket exceptions: none. #281 is documentation-only, with no
  visual redesign; it explicitly excludes builds/application tests.
- Required checks: accuracy, local links/anchors and referenced repository paths,
  written preflight examples, preservation of historical content, diff whitespace.
  Device/orientation/text/motion runs: none for this documentation task.
- Exclusions: #282 test plans/guards, #283 runtime orientation investigation,
  production configuration/source changes, installed skill edits, app tests/builds,
  issue closure. Commit, push and review PR were subsequently explicitly authorized.
  Supersession follows
  [the policy](../../agents/validation-scope.md#authority-and-exceptions).
- Selected skills: NavigationFlight implementation and writing-for-agents.
  Selected test plan/tests: none; documentation review only.
- Unresolved owner decisions: human acceptance of policy clarity, adequacy of
  routing/handoff instructions, and historical supersession treatment remains
  pending. No additional implementation authorization is inferred.
- Updates: Git metadata access initially failed; owner instructed use of Git to
  create the branch. Retry fetched, fast-forwarded main, confirmed `0 0` divergence,
  then created the branch. No scope expansion.

## Exercises performed

Applied each [worked example](../../agents/validation-scope.md#worked-preflight-examples)
to the required record fields; reviewed the resulting selection without executing
application tests:

1. Historical SET-15 mixed criterion: inspected the source clause. Choice/current
   selection/error retry, Hebrew readability and established layouts survive at
   default size. Larger Text/new VoiceOver audit portions are deferred against
   the two dated decisions, not passed. Handoff carries that split; no new
   deferral question. Result: pass.
2. Explicit exception: used the stated hypothetical later owner request. With a
   specific source it adds only Settings retry, iPhone 16 Pro portrait, requested
   Larger Text; it does not add speech audits. With no actual source, additional
   execution stays blocked. Result: pass for both authorization-present and
   authorization-missing branches; no real exception was created.
3. Ordinary cockpit behavior: no exception selects the primary iPad portrait and
   secondary iPad landscape/iPhone portrait at default size, relevant behavior
   tests/build and touch/contrast checks. Motion is conditional on affected
   behavior; nondefault-text/spoken checks remain deferred. Hierarchy queries
   remain allowed. Result: pass. The example is a selection exercise, not a
   claim that any hypothetical application checks passed.

All three include decisions, exceptions, required checks, exclusions, method
selection, unresolved decisions and handoff/update handling. Exact runtime test
identifiers must be selected against the actual future task, not invented here.

## Accuracy and preservation checks

- Read #281 body/labels/comments and native blockers (none), #282 and #283 full
  bodies/comments, and open PR list (no competing #281 implementation).
- Audited 32 active feature/technical documents in the policy inventory, including
  Settings, amendment and its ticket contracts, cues, Position Check and evidence/
  debrief. Added notices to conflicting documents; retained already scoped notices.
- Existing document bodies/approvals/evidence are retained. New text scopes
  validation; it neither changes product behavior nor closes follow-ups.
- Inspected shared scheme: `shouldAutocreateTestPlan="YES"` and UI target included.
  Therefore policy is instruction-enforced; mechanical enforcement is not claimed.
- IMP-01 links all three issues: #281 local and acceptance pending; #282 open,
  blocked on #281 merge; #283 open and independent. Neither follow-up implemented.
- Local Markdown links/anchors checked; no missing targets. Repository path review
  distinguished Settings `:30`/`:58` line suffixes from filenames (base file
  exists), and two historical proposed modules in Flying a Leg technical design:
  `DriftLineGeometry.swift` and `ChecklistTemplate.swift` do not exist as standalone
  files. They are preserved as historical proposed structure, not new executable
  instructions or verified implementation paths. New referenced paths resolve.
  `git diff --check` passed. No build or application test run.

## Acceptance mapping

| #281 criterion | Evidence | Disposition |
| --- | --- | --- |
| One linked matrix; review vs installation | Policy validation matrix; AGENTS routing | Objective structure present; owner policy judgment pending. |
| Same preflight before selection at entry points | AGENTS, ticket workflow, planning configuration, product/Figma workflow and both UI guides | Routing present; human adequacy acceptance pending. |
| Identifiable exceptions; historical checklists cannot reopen scope | Policy authority/exception rules and negative authorization exercise | Rules and exercise pass; owner judgment pending. |
| Delegated record and superseding decisions | Required-record fields and handoff/update instructions at all entry points | Documentation present; no delegation performed or needed. |
| Inventory and preserved history/mixed requirements | 32-row inventory, additive notices, preservation check | Objective preservation checked; supersession judgment pending. |
| Three worked examples | Exercises above and policy table | Documentation exercises pass; no runtime verification implied. |
| Links and diff whitespace | Local-link/anchor/path check and `git diff --check` | Pass. |

All human policy/product judgments remain unchecked until explicitly accepted.
Issue completion/merge/closure is not claimed.
