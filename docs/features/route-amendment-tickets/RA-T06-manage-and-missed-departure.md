# RA-T06 · Replace or cancel a pending amendment and resolve a missed departure

Current validation scope: apply the [required preflight](../../agents/validation-scope.md#required-preflight)
and dated AGENTS.md owner decisions before using the requirements below.
Historical Larger Text and new screen-reader audit requirements are superseded/
deferred unless explicitly authorized under that policy. Preserve approvals and
evidence, existing scaling/labels, and all in-scope parts of mixed criteria:
default-size behavior, legibility, contrast, touch targets and relevant Reduce Motion.

Approved implementation contract · 2026-11-22. Cockpit reconciliation approved by John · 2026-11-23. Implementation requires separate authorization.

## Outcome

A pilot can manage one pending amendment and explicitly report the original destination reached if they continued on the original route.

**Requirements** RA-05, RA-12, RA-13, RA-19, RA-20, RA-22, RA-23. **Verification groups** T02, T06, T07, T10, T11. [Product spec](../IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md) · [Technical design](../../technical/IN-FLIGHT-ROUTE-AMENDMENT-TECHNICAL-DESIGN.md)

**Blocks on** [RA-T03](RA-T03-schedule-and-recover.md)

**Tracker** GitHub `johnbenz13/NavigationFlight`. The listed prerequisites must be closed before implementation readiness. This planning effort has no parent issue.

## Behavior

- Keep the saved amendment while reviewing replacement values. A confirmed replacement or cancellation changes the single pending record and creates the corresponding history fact.
- The explicit original-destination report from Manage opens the confirmation. The app compares route order after that pilot action. GPS, elapsed time, and passive map activity never cause the prompt. Keep pending records neither reach nor cancellation. Cancel and record reach commits both effects once and advances the current route under its existing policy.
- Expose the original-destination action only while the shortened leg is current. A report for its departure follows the normal transition and does not show this dialog. Retain earlier history and permit another draft on the remaining route after activation using RA-T01.
- Preserve the current route, pending amendment and requested intent on failure. Retry cannot apply only one part. Existing ordinary reach Undo retains atomic prior-state restoration when it applies.
- Pending management remains a disclosure over the regular Cockpit. Reporting the actual departure continues into the shared cockpit specified in #207. The cancel-and-reach path continues on the original route through the ordinary successor or final-arrival state.

## Interface and source context

Inspected NavigationFlight revision `258a42cd060195a24086908fecee9bb44312ff30`. Relevant existing owners and adapters follow. [Flight.swift](../../../NavigationFlight/Domain/Flight/Flight.swift) · [CockpitFeatureView.swift](../../../NavigationFlight/Features/Cockpit/CockpitFeatureView.swift) · [CockpitFeatureState.swift](../../../NavigationFlight/Features/Cockpit/CockpitFeatureState.swift) · [CockpitView.swift](../../../NavigationFlight/Features/Cockpit/CockpitView.swift) · [FlightRecordingCoordinator.swift](../../../NavigationFlight/Features/Recording/FlightRecordingCoordinator.swift) · [FlightRecordingEngine.swift](../../../NavigationFlight/Domain/Recording/FlightRecordingEngine.swift) · [FlightRecordingEvent.swift](../../../NavigationFlight/Domain/Recording/FlightRecordingEvent.swift) · [FlightRecoveryCoordinator.swift](../../../NavigationFlight/Features/Recording/FlightRecoveryCoordinator.swift)

Proposed change. Extend pending management on the existing route revision. Open the existing pencil as an accessible pending control, showing a popover in regular width and a native sheet in compact width. Dismissal is presentation only. Use one durable transaction for a replacement or cancellation and one indivisible cancel-plus-reach operation. Validate the expected pending identity and eligible target again at commit time.

## Visual contract

Compare iPad Pro 11-inch portrait (834 × 1194) first. Compare iPad landscape (1194 × 834) and iPhone 16 Pro portrait (402 × 874) using the [regular iPad landscape](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-2) and [regular iPhone portrait](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-176). Use the app’s existing native fonts, placement and spacing, 44-point interactive targets, and accessibility behavior. The reference route and values are illustrative.

| State or region | Figma or regular pattern | Visual acceptance |
| --- | --- | --- |
| Pending management | [pending Cockpit](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-1236) · [iPad anchored popover](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-266) · [iPhone sheet](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-461) | Reuse the clock pencil in the same slot with the Manage pending amendment label. Offer scoped actions in the popover or native sheet, show the original-destination report only on a shortened current leg, and return focus on dismissal. |
| Replace and cancel | [replacement review](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-743) · [editor/adaptation](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=42-4420) · [cancel confirmation](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-362) | Fit the named departure and rejoin within the chart’s visible region above the review console. Reuse the ordered review, leg fields, regular contrast and confirmation treatment. Keep saved route closes the review without replacing the pending record. |
| Original report and save failure | [surrounding Cockpit](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=23-384) · [exact dialog](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=23-457) · [save/retry pattern](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-751) | Use the destination name, Keep pending and Cancel and record reach. Keep secondary copy and destructive controls readable on the presented surfaces. Adapt the dialog to compact and Larger Text. Retry preserves the last committed route and requested action. |
| Report the actual departure | [shortened departure identified](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=23-296) · [Ready](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-3) · [Active](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-6) | Use the shortened leg’s standard Reach without opening the original-destination confirmation. The resulting regular replacement-leg Cockpit belongs to #207. |

## Reproduction and acceptance

**Fixture.** Route A with one pending departure partway along leg 2. Tap the pending pencil → Report original destination reached to report Ramat beyond the selected departure, then exercise both outcomes. Verify Ramat cannot be reported from the shortened leg’s normal controls. Repeat with a replacement draft, a reach at the departure itself, and a failed write. Use disposable synthetic fixtures and controlled clocks in the NavigationFlight scheme.

- Domain and transaction tests cover replace/cancel, both later-reach outcomes, the anchor equality branch, a stale prompt and persistence failure with no partial events.
- Verify that ordinary reach Undo restores the state before its atomic action when available, and recovery reconstructs pending or cancelled state from the same journal records.
- XCUITest opens and dismisses the pending pencil popover or compact sheet, checks both original-destination dialog paths, and verifies the normal Identify and Reach target is the departure point and proceeds without opening this dialog. Capture the updated iPad portrait path and the iPhone sheet and confirmation sizing. Verify VoiceOver announces Manage pending amendment and returns focus to the pencil on dismissal.

- Capture both dialog actions, iPad popover and iPhone native sheet dismissal, cancellation, replacement review with both anchors visible, and failure/retry. Under Larger Text the controls and instructions remain usable. Confirm the actual departure does not show the original-destination dialog.

Tests and rendered comparisons belong to the separately authorized implementation. Record the exact Figma node, device, scenario, and resulting evidence.

## Scope and documentation

**Exclusions.** Future route destination changes, a second simultaneously pending amendment, and a freehand eraser.

**Documentation on delivery.** Record RA-23 and the approved confirmation copy and visual node after review.

**GitHub issue.** [#209](https://github.com/johnbenz13/NavigationFlight/issues/209).
