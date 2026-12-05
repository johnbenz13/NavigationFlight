# Validation scope and agent preflight

Before choosing skills or tests, decide what the current task requires you to
check. Use the owner's current decisions, then write that scope down once.
Use the same record during planning, implementation, review and handoff.

The dated decisions in [AGENTS.md](../../AGENTS.md#accessibility-scope) remain
authoritative. Skills explain how to work; their checklists do not authorize
extra work.

## Required preflight

Do these steps before selecting skills, tests, simulator variants or review criteria.

1. **Read the current instructions.** Read AGENTS.md, the owner's request, the
   complete active issue and its comments, and the relevant specifications.
2. **Decide which checks apply.** Use the [current rules](#authority-and-exceptions)
   and [validation matrix](#validation-matrix). If an old requirement conflicts
   with a current decision, record which part is superseded. The
   [inventory](#supersession-inventory) lists documents already reviewed.
3. **Write one scope record.** Use the template below. Give every required check,
   exclusion and exception a source. Record any unresolved owner decision.
4. **Choose skills and exact tests within that scope.** Read test bodies, called
   helpers and relaunch arguments. A test name alone does not tell you whether
   it runs deferred checks. Keep useful behavior checks at default text size.
5. **Proceed when the record accounts for every requirement.** Ask only about
   unresolved decisions, and pause only the work that depends on them. If you
   cannot select useful tests without also running deferred checks, report that
   gap. Do not silently drop behavior coverage or run the deferred checks.

Implementation tickets must also pass the separate
[Git and dependency readiness checks](ticket-workflow.md#1-pass-the-readiness-preflight).

### Scope record

Keep this in the task's working notes or existing evidence index. For a lasting
handoff, save it in the repository where the next person or agent can inspect it.

```text
Task, revision and record location:
Current owner decisions, dates and source links:
Explicit exceptions and their authorization sources (or none):
Required checks: devices, orientations, text size, motion and interactions:
Excluded checks and the decisions that exclude them:
Old mixed requirements: parts retained and parts superseded:
Selected skills, test plan and exact tests (or documentation checks):
Unresolved owner decisions and work waiting on them (or none):
Later changes: authorization source, scope changes and evidence to rerun:
```

### Handoffs and later changes

Give every delegated agent the scope record, current superseding decisions, task
boundary and existing evidence. Include the record's contents if the recipient
cannot open it. The recipient must read it before choosing skills or tests.
Delegation still needs authorization under the applicable instructions.

Reuse the record across phases. When the owner authorizes a change, update the
record, identify evidence that must be rerun, and send the update to everyone
working on the task. Do not ask again for deferrals the owner already granted.

### Reporting results

Use the record when reviewing work or mapping acceptance criteria to evidence.
Report each check as passed, failed, unverified or superseded/deferred. A deferred
check is never a verified pass. Leave product and design judgments unchecked
until the owner explicitly accepts them.

Keep historical approvals and evidence intact. This policy does not revoke those
approvals or close existing follow-up issues.

## Authority and exceptions

| Current rule | What the agent must do |
| --- | --- |
| Default text size throughout the app — owner decision, 2026-11-30 | Use default system text size, including Settings and iPad. Larger Text work needs a later explicit owner request. Preserve existing scaling. |
| New screen-reader audits deferred — owner decision, 2026-11-26 | Start one only with explicit owner authorization or an explicit requirement in the active ticket under AGENTS.md. Preserve existing support. |
| Cockpit usability remains in scope | Check relevant behavior, legibility, contrast, non-color distinctions, touch targets and Reduce Motion. Preserve navigation and map interactions. |
| PR #248 time-wheel announcement deferred | Keep that existing deferral. Do not reopen it through a generic checklist. |

For an exception, record the exact owner instruction or active-ticket clause and
where it came from. An old specification, Figma example, test name or unchecked
historical criterion is not a new exception. Apply a later owner instruction
when it supersedes an older requirement. If the authority is unclear or
conflicting, ask before doing the additional work.

When an old criterion combines required and deferred checks, split it. For
example, keep default-size button usability checks while deferring the Larger
Text portion. Preserve existing labels and automation identifiers. Normal
XCUITest element queries and touch-target checks remain allowed; they are not
screen-reader audits and do not prove spoken behavior.

## Validation matrix

### Checks by change type

| Change | Required checks |
| --- | --- |
| Documentation only | Review accuracy, local links and referenced paths; exercise applicable written examples; run `git diff --check`. No app builds, application tests or simulator runs. |
| Swift implementation | Run relevant tests and build the app, as required by AGENTS.md. |
| SwiftUI behavior | Run relevant tests, build the app and verify affected interactions on the UI baseline below. Record the orientations checked. |
| Project configuration or resources | Run relevant configuration and build checks, plus affected tests where applicable. |

### UI coverage

| Coverage | Selection rule |
| --- | --- |
| Primary | iPad Pro 11-inch portrait, default system text size. |
| Secondary | Same iPad landscape and iPhone 16 Pro portrait, default system text size. |
| Other phone sizes and window resizing | Add checks when the changed layout or an explicit requirement makes them relevant. Record the exact variant and reason; do not run every combination automatically. |
| Reduce Motion | Check it when the changed interaction uses motion or the active ticket requires it. Preserve available behavior. |
| Larger Text and new screen-reader audits | Apply the exception rules above. |
| iPhone landscape | Outside the design and review baseline unless later authorized. |

This matrix says what to review. It does not change which devices can install the
app, the minimum OS, device families or production orientation settings. Excluding
iPhone landscape from review does not prove the app prevents rotation. That
runtime question belongs to [#283](https://github.com/johnbenz13/NavigationFlight/issues/283).

### Test selection enforcement

The shared scheme selects the explicit [Routine plan](../../Routine.xctestplan)
by default. It retains all domain/persistence discovery and selects a reviewed
allowlist of default-size UI methods. The [Deferred plan](../../Deferred.xctestplan)
retains nondefault-text and screen-reader cases; selecting it alone does not
authorize live deferred execution. Setup guards protect focused invocations, and
the shared launch policy establishes default size on every launch and relaunch.

See [UI test helpers](../../scripts/UI-TEST-HELPERS.md#routine-and-deferred-selection-282)
for focused and authorized opt-in commands, inventory maintenance and consistency
fixtures. [#282 evidence](../evidence/issue-282/README.md) records the partition
and runtime checks. Its prerequisite #281 merged through #284.

Continue inspecting exact test selections and setup before running them. A full
suite is not automatically within scope. Helper options and old evidence commands
show what can be run, not what the current task authorizes.

## Worked preflight examples

These examples show scope decisions. They do not authorize extra work or claim
that application checks have run. For a real task, fill in the exact tests after
inspecting their setup.

### Historical mixed criterion

[SET-15](../features/SETTINGS_SPEC.md) combines Dynamic Type and VoiceOver with
choices, errors, Hebrew readability and device layouts. There is no new exception.
Apply the 2026-11-30 text-size decision and 2026-11-26 screen-reader decision.

Keep default-size choices, current selection, reachable error/retry actions,
Hebrew readability, contrast and touch checks on the baseline devices and
orientations. Defer nondefault-text and new spoken-order audits. Preserve scaling
and labels. Select default-size Settings tests after checking their setup, and
pass this required/deferred split to the reviewer. No renewed deferral is needed.

### Explicit authorized exception

Suppose the owner later explicitly requests one Settings Larger Text retry check
on iPhone 16 Pro portrait for the active ticket. This is hypothetical; no such
request is asserted here.

Record the actual instruction's URL, date and text before running it. Add only
that text-size/device/interaction check to the scope record. Inspect its test
setup, keep ordinary baseline checks, and leave screen-reader work deferred.
Send the updated record to reviewers and rerun only evidence affected by the
change. Without the actual authorization, the extra check stays blocked.

### Ordinary default-size task

A cockpit button behavior task has no exception. Apply the same dated owner
decisions and cockpit baseline.

Select relevant domain and behavior tests, build the app, and check the button
on iPad portrait, iPad landscape and iPhone 16 Pro portrait at default size.
Check legibility, contrast and touch targets. Add Reduce Motion if the behavior
uses motion. Preserve map behavior and normal element queries. Record the exact
test identifiers and pass the record to reviewers. Add no Larger Text or spoken
audit.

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
