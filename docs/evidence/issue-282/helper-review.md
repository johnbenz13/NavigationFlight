# Source and helper review

Reviewed the four suites and paths below against #282. The machine-readable
[inventory](../../../scripts/ui-test-inventory.json) lists each method's protected
requirement, disposition, direct helpers and routine replacements for every
deferred method. Source hashes make a changed test or embedded helper invalidate
that review; the checker never infers that a newly added test is routine.

| Path / purpose inspected | Disposition and protection |
| --- | --- |
| `launchCockpit`, `launchFlights`, `launchFlightPlans`, `recoveryApp`; direct and performance launches; cold relaunches | Mixed callers. Every launch goes through `launchForTesting`, which inspects all category arguments and writes one explicit default category unless the current deferred test is authorized. Fixture IDs, serialized plans and failure switches remain untouched. |
| `startAmendmentFixture`, `launchPartialAmendment`, `launchPendingAmendmentForManagement` | Mixed bootstrap. Default helper parameters remain routine. Preserve inherited VoiceOver disabling for touch setup, checklist/sidebar handling, readiness and disposable library identity. |
| `verifyPreparationArm`, `verifyUnarmedDepartureWarning`, draft save/discard/load, assisted preparation, map/point correction | Mixed wrappers. Timer continuity, save failure, retry, cold recovery, pilot overrides and route assertions remain in default wrappers. Size/actual speech variants are deferred. |
| `verifyPendingAmendmentManagement`, `verifyAcceptedAmendmentLifecycle`, `verifyFutureAmendment`, boundary undo and operational route | Mixed wrappers. Default versions retain management cancellation, rearm/discard, report controls, original destination, persistence and failure behavior. Existing unrelated historical skip conditions remain intact. |
| Manual review, heading/time wheels, D05.2, optional cues/note, workspace, deliberate rejoin and partial list | Mixed wrappers. Default versions retain value entry, range/validation, keyboard, cancellation, geometry and resume. Nondefault overrides remain deferred. Ordinary identifier/label/value queries are routine, including names containing “accessible” without a speech service. |
| Native rejoin occurrence, multiple overlap and Edit/Rejoin/Cancel/Outside overlap flows | Previously larger-text-only operational assertions. Extracted unchanged assertion bodies into shared helpers and added default wrappers; preserved deferred wrappers. Native rejoin keeps the existing operational name at default size, with an explicit larger-text wrapper. |
| Flights rows, Flight Plans, operational cues, checklist, Position Check | Deferred size-specific wrappers retain existing assertions. Inventory maps ordinary status meaning, revision badges, frequency/altitude values, touch controls and GPS/manual behavior to default cases. Screen layout assumptions specific to large text remain deferred. |
| Chart library `launch`/`initialize`, unreadable and offline-edition cold relaunch | Routine unless explicit size override. Published titles, original PDF, zoom/return, snapshot A/B isolation and offline persistence remain selected. Larger title-layout wrapper deferred. |
| Cockpit chart endpoint mutation helper and empty published-chart arrival | Mixed. Separate default and larger-text wrappers call the same empty-arrival/departure-open/return assertions. No endpoint mutation, plan data or chart identifiers changed. |
| Downloads `makeApp`, update/retry, transient states, background cancellation and offline relaunch | Routine defaults retain fixture mode, UUID, cancellation, offer/status and install/failure behavior. Offline recovery's embedded larger-text relaunch becomes a shared conditional override with separate default/deferred wrappers. |
| Downloads sufficient-element-description audits and speech focus | Deferred. Shared confirmation flow has a routine wrapper retaining reachable action, alert, cancel and restored action. Actual `.performAccessibilityAudit` and speech enable require authorization. Description audits are not counted as ordinary hierarchy queries. |
| All actual speech services (`captureArmSpeech`, warning capture and direct tests) | Deferred entry guard runs before body; enable/audit calls additionally require authorization. Existing restoration defers retained; speech capture helper restores its prior state. Touch bootstrap disabling remains routine. |
| Orientation loops and landscape wrappers | iPad landscape is baseline. Existing device gates and mixed portrait branches were inspected; no production orientation settings changed. Phone landscape portions are excluded from routine execution, retaining default portrait operations. Reduce Motion/live-resize remain separately named relevant coverage branches, not an automatic variant matrix. |
| Captures and original result export | Reuse normalized full-screen capture; export originals with source/device/hash provenance. No test rerun for export failure. Runtime screenshots establish behavior, not a Figma match. |

No test was retired. No count target drove selection. Deferred descriptions reflect
the current app-wide default-size policy; historical “supported maximum” skip
messages no longer claim those variants are routine product scope.
