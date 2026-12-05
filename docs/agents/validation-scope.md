# Validation scope and agent preflight

This repository-owned policy routes current owner decisions into planning,
implementation, review, and evidence/handoffs. Dated decisions remain authoritative
in [AGENTS.md](../../AGENTS.md#accessibility-scope). Installed skills provide
methods; generic skill checklists do not grant additional product scope.

## Authority and exceptions

Apply the 2026-11-30 default-system-text-size decision app-wide, including Settings
and iPad. Apply the separate 2026-11-26 screen-reader deferral and cockpit-device
priority. Preserve the explicit PR #248 time-wheel announcement deferral.
Historical specifications, Figma specimens, approval records, test names and old
unchecked acceptance items do not renew authorization for deferred work.

Larger Text requires a later explicit owner request. New screen-reader audits
require explicit owner authorization or a requirement of the active ticket under
AGENTS.md. Identify that active-ticket clause and its provenance; an inherited
historical checklist is not an exception. If it conflicts with a later owner
instruction, retain the later instruction. An ambiguous or conflicting exception
is an unresolved owner decision: ask only about that decision before doing the
additional work. Cite already-granted deferrals instead of asking for them again.

Split mixed criteria: retain default-size operation, legibility, contrast,
non-color distinctions, touch targets, and relevant Reduce Motion; mark only the
deferred portion superseded/deferred, never passed. Preserve existing scaling,
labels, automation identifiers, navigation and map interactions. Ordinary
XCUITest hierarchy queries, accessibility identifiers/labels used for touch
setup, and touch-target checks remain in routine coverage. Their use is not a
screen-reader audit or proof of spoken behavior.

## Validation matrix

This is review coverage, not installation eligibility. It changes no deployment
target, device family, hardware eligibility or production orientation setting.
The declared iPhone landscape behavior is an independent investigation in
[#283](https://github.com/johnbenz13/NavigationFlight/issues/283); its exclusion
from the design baseline is not a claim about runtime rotation restrictions.

| Branch | Required selection rule |
| --- | --- |
| Documentation only | Accuracy, local links/referenced paths, applicable written examples and `git diff --check`; no app build, application tests or simulator runs. |
| Swift implementation | Relevant tests and application build per AGENTS.md. |
| SwiftUI behavior | Relevant tests, build and affected interactions on the baseline below; record relevant orientations. |
| Project configuration/resources | Relevant configuration/build checks and affected tests where applicable. |
| Primary UI review | iPad Pro 11-inch portrait, default system text size. |
| Secondary UI review | Same iPad landscape and iPhone 16 Pro portrait, default system text size. |
| Additional phone sizes/window resizing | Select affected branches for layout risk or explicit requirements; record the reason and exact variant. No automatic exhaustive matrix. |
| Reduce Motion | Exercise when the changed interaction uses motion or the active ticket requires it; retain available behavior. |
| Larger Text/nondefault sizes | Deferred app-wide unless later explicit owner request is recorded. Preserve existing scaling. |
| New VoiceOver/screen-reader audits | Deferred unless the identified active-ticket exception or explicit owner authorization applies. Preserve existing support. |
| iPhone landscape | Outside design/review baseline unless later authorized; installation/runtime declarations are a separate concern. |

## Required preflight

Complete this gate before selecting skills, tests, simulator variants or review
criteria. For an implementation ticket, also pass the separate Git/dependency
readiness gate in [ticket workflow](ticket-workflow.md#1-pass-the-readiness-preflight).

1. Read current AGENTS.md decisions, current task authorization, complete active
   ticket/comments, and relevant governing-document requirements.
2. Resolve each requirement against those decisions. Identify explicit exceptions
   and their authorization source; separate retained and deferred parts of mixed
   criteria. Consult the [supersession inventory](#supersession-inventory).
3. Write one scope record using the fields below in the effort's working notes or
   existing evidence index. Use an inspectable repository record for durable
   handoffs; include its content in delegation when the recipient cannot access it.
4. Select skills and exact tests/plans only after that resolution. Inspect mixed
   test bodies, transitive setup and relaunch arguments, rather than filtering by
   name. Retain operational assertions at default size. If routine selection
   cannot avoid deferred execution safely, report the gap; do not run deferred
   variants or silently drop operational coverage.
5. Proceed when every required check and exclusion has a source and unresolved
   decisions are identified. Pause only work dependent on an unresolved decision.

Required scope record (reuse one record across phases):

```text
Task / revision / record location:
Governing dated decisions and source links:
Explicit active-ticket exceptions / exact authorization source (or none):
Required checks: device / orientation / text size / motion / interactions:
Exclusions, mixed-criterion retained parts, and supersession pointers:
Selected skills, test plan and exact tests / documentation checks:
Unresolved owner decisions and dependent work (or none):
Updates: later authorization source, changed scope, invalidated evidence:
```

Every delegated planning, implementation, independent review and evidence/handoff
receives this record plus current superseding decisions, task boundary and
retained evidence. The receiver confirms it before choosing methods; it does not
restart deferral requests. Update the same record when a later authorized change
arrives, identify checks invalidated by the change, and propagate the update to
active recipients. Delegation itself requires applicable authorization.

Review findings and acceptance mappings use the resolved record: distinguish
passed, failed, unverified and superseded/deferred portions. Human product/design
judgment remains unchecked until explicit acceptance. Historical approvals and
evidence remain historical facts; this policy neither revokes them nor converts
excluded criteria to verified passes or closes follow-ups.

The current shared scheme auto-creates its test plan and includes the UI target;
this policy does not mechanically partition execution. Explicit routine/deferred
plans, launch guards and consistency checks belong to
[#282](https://github.com/johnbenz13/NavigationFlight/issues/282), blocked on #281
merging and separately authorized. Until then, inspect exact focused selections
and setup before execution; generic full-suite selection is not proof of scope
compliance. Helper options and historical evidence commands describe capabilities,
not permission to run their deferred variants.

## Worked preflight examples

These are documentation exercises, not application verification or new exceptions.

| Case | Sources and resolution | Selected checks and handoff |
| --- | --- | --- |
| Historical mixed criterion | [SET-15](../features/SETTINGS_SPEC.md) combines Dynamic Type/VoiceOver with choices, errors, Hebrew identity and established layouts. Apply AGENTS.md 2026-11-30 and 2026-11-26; no active exception. | Retain default-size choices, selection, error/retry reachability, Hebrew readability, contrast and touch checks on the baseline devices/orientations. Defer nondefault text and new spoken-order audits; preserve scaling and labels. Select relevant default-size Settings tests only after inspecting setup. Pass both retained/deferred portions and dates to the reviewer; no repeated deferral request. |
| Explicit authorized exception (hypothetical) | A later owner instruction explicitly requests one Settings Larger Text retry check on iPhone 16 Pro portrait and cites the active ticket. Record its exact comment URL/date/text before execution. No such authorization is asserted here. | Add only that text/device/interaction variant to the record and select its exact test after inspecting setup. Retain ordinary baseline checks; screen-reader work stays deferred. Send the updated record to reviewers and invalidate only affected evidence. Without the actual instruction, the additional check remains blocked. |
| Ordinary default-size task | A cockpit button behavior task has no exception. Apply both AGENTS.md dates and the cockpit baseline. | Select relevant domain/behavior tests, build and button interaction in iPad portrait/landscape and iPhone Pro portrait at default size. Check legibility, contrast and touch targets; select Reduce Motion only if motion is affected. Preserve map behavior and hierarchy queries; no new Larger Text or spoken audit. Record exact test identifiers when the real task is selected. |

## Supersession inventory

Audit dated 2026-12-05 for #281: targeted search of active `docs/features/` and
`docs/technical/` for Dynamic Type, Larger Text and screen-reader requirements.
The rows below identify the documents and treatment. A notice in each newly
flagged document scopes historical wording without changing its behavior or
approval/evidence body. Already scoped documents retain their existing notices.
For every row, default-size behavior, contrast, touch usability, non-color meaning
and relevant Reduce Motion remain required; existing support is preserved.

| Active document | Supersession treatment |
| --- | --- |
| [APP-NAVIGATION-AND-FLIGHT-PLANS-LIBRARY_SPEC.md](../features/APP-NAVIGATION-AND-FLIGHT-PLANS-LIBRARY_SPEC.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [AUTOMATIC-FLIGHT-RECORDING-AND-RECOVERY_SPEC.md](../features/AUTOMATIC-FLIGHT-RECORDING-AND-RECOVERY_SPEC.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [COCKPIT-OPERATIONAL-CUES_SPEC.md](../features/COCKPIT-OPERATIONAL-CUES_SPEC.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [COMPACT-UNDO_SPEC.md](../features/COMPACT-UNDO_SPEC.md) | Existing scope/deferral retained; historical evidence and approvals unchanged. |
| [COMPLETED-FLIGHT-SUMMARY_DELIVERY.md](../features/COMPLETED-FLIGHT-SUMMARY_DELIVERY.md) | Existing scope/deferral retained; historical evidence and approvals unchanged. |
| [FLIGHT-EVIDENCE-EXPORT-AND-DEBRIEF_DELIVERY-PLAN.md](../features/FLIGHT-EVIDENCE-EXPORT-AND-DEBRIEF_DELIVERY-PLAN.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [FLIGHT-EVIDENCE-EXPORT-AND-DEBRIEF_SPEC.md](../features/FLIGHT-EVIDENCE-EXPORT-AND-DEBRIEF_SPEC.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [FLYING-A-LEG_SPEC.md](../features/FLYING-A-LEG_SPEC.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md](../features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [LANDED-FLIGHT-COMPLETION_DELIVERY.md](../features/LANDED-FLIGHT-COMPLETION_DELIVERY.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [POSITION-CHECK_SPEC.md](../features/POSITION-CHECK_SPEC.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [SETTINGS_DELIVERY_PLAN.md](../features/SETTINGS_DELIVERY_PLAN.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [SETTINGS_DESIGN_REVIEW.md](../features/SETTINGS_DESIGN_REVIEW.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [SETTINGS_SPEC.md](../features/SETTINGS_SPEC.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [SINGLE-COCKPIT-REPORT-ACTION_DESIGN-REVIEW.md](../features/SINGLE-COCKPIT-REPORT-ACTION_DESIGN-REVIEW.md) | Existing scope/deferral retained; historical evidence and approvals unchanged. |
| [SINGLE-COCKPIT-REPORT-ACTION_SPEC.md](../features/SINGLE-COCKPIT-REPORT-ACTION_SPEC.md) | Existing scope/deferral retained; historical evidence and approvals unchanged. |
| [UNANSWERED-COMPLETION-REMINDER-RECOVERY_DELIVERY.md](../features/UNANSWERED-COMPLETION-REMINDER-RECOVERY_DELIVERY.md) | Existing scope/deferral retained; historical evidence and approvals unchanged. |
| [RA-T01-plot-and-pause.md](../features/route-amendment-tickets/RA-T01-plot-and-pause.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [RA-T02-manual-review-and-check.md](../features/route-amendment-tickets/RA-T02-manual-review-and-check.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [RA-T06-manage-and-missed-departure.md](../features/route-amendment-tickets/RA-T06-manage-and-missed-departure.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [RA-T08-assisted-estimates-and-aids.md](../features/route-amendment-tickets/RA-T08-assisted-estimates-and-aids.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [RA-T09-debrief-and-export.md](../features/route-amendment-tickets/RA-T09-debrief-and-export.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [APP-NAVIGATION-AND-FLIGHT-PLANS-LIBRARY-TECHNICAL-DESIGN.md](../technical/APP-NAVIGATION-AND-FLIGHT-PLANS-LIBRARY-TECHNICAL-DESIGN.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [AUTOMATIC-FLIGHT-RECORDING-AND-RECOVERY-TECHNICAL-DESIGN.md](../technical/AUTOMATIC-FLIGHT-RECORDING-AND-RECOVERY-TECHNICAL-DESIGN.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [COCKPIT-OPERATIONAL-CUES-TECHNICAL-DESIGN.md](../technical/COCKPIT-OPERATIONAL-CUES-TECHNICAL-DESIGN.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [FLIGHT-COMPLETION-ARRIVAL-EXPERIMENT.md](../technical/FLIGHT-COMPLETION-ARRIVAL-EXPERIMENT.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [FLIGHT-EVIDENCE-EXPORT-AND-DEBRIEF_TECHNICAL.md](../technical/FLIGHT-EVIDENCE-EXPORT-AND-DEBRIEF_TECHNICAL.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [FLYING-A-LEG-TECHNICAL-DESIGN.md](../technical/FLYING-A-LEG-TECHNICAL-DESIGN.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [IN-FLIGHT-ROUTE-AMENDMENT-TECHNICAL-DESIGN.md](../technical/IN-FLIGHT-ROUTE-AMENDMENT-TECHNICAL-DESIGN.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [POSITION-CHECK-TECHNICAL-DESIGN.md](../technical/POSITION-CHECK-TECHNICAL-DESIGN.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [SETTINGS_161_IMPLEMENTATION.md](../technical/SETTINGS_161_IMPLEMENTATION.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
| [SETTINGS_TECHNICAL.md](../technical/SETTINGS_TECHNICAL.md) | Added supersession notice; defer historical nondefault-text/new screen-reader checks, retain mixed operational requirements. |
