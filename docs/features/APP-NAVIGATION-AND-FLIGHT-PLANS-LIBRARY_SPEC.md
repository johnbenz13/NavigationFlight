# App Navigation and Flight Plans Library — Product Specification

Current validation scope: apply the [required preflight](../agents/validation-scope.md#required-preflight)
and dated AGENTS.md owner decisions before using the requirements below.
Historical Larger Text and new screen-reader audit requirements are superseded/
deferred unless explicitly authorized under that policy. Preserve approvals and
evidence, existing scaling/labels, and all in-scope parts of mixed criteria:
default-size behavior, legibility, contrast, touch targets and relevant Reduce Motion.

Status: changes requested to the approved paired product and design baseline. The feature owner approved corrective iteration **03 · Flight Plans Terminology Correction** on 2026-11-02 and iteration **04 · Pre-flight Review Action Hierarchy** on 2026-11-03, and approved the canonical-review information main-screen direction on 2026-11-15. Complete v2 coverage is in review and requires renewed paired-baseline approval. This describes desired behavior, not the current implementation.

## Summary

Provide persistent navigation between the Cockpit, Flight Plans, and Settings app sections. Pilots import prepared Flight Plans into the offline Flight Plans library, inspect them, and explicitly load them into Cockpit without losing an existing Flight merely by switching app sections.

## Scope and terminology

Use the definitions of Flight Plan, Flight Plans, Flight, Cockpit, and App section in the [domain glossary](../../GLOSSARY.md). Reserve destination for the aviation endpoint of a Flight Plan rather than an app-navigation concept.

Included: app navigation, local Flight Plan storage, import, inspection, loading, replacement, removal, restart, and an explanatory Settings placeholder.

Excluded: Flight Plan creation or editing, actual settings, Charts, Flights history, cloud synchronization, and restoring Flights after app termination. Flight Plans continue to be prepared in the external Navigation Editor. No inactive app sections advertise future features.

Existing cockpit behavior remains governed by [Flying a Leg](FLYING-A-LEG_SPEC.md) and the [current progression policy](PROGRESSION-POLICY_SPEC.md). This feature does not add a progression-policy setting or change the pilot's navigation authority.

## Figma

- Historical baseline status: `approved`. PR #290 native-review correction:
  `approved` by John on 2026-12-07, including the completed state set and
  [paired review index](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=183-2079)
  have final paired approval. Runtime acceptance remains separate.
- Stable file: [**App Navigation and Flights Library**](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1), file key `FDSRcz1yl7bkSoziKvGzQ1`, in the **Navigation Flight** Figma project. Rename the stable file to **App Navigation and Flight Plans Library** in the corrective iteration. The feature owner independently verified the project location on 2026-11-02.
- Approved iteration **02 · Adaptive Navigation Direction**: [iPad Pro 11-inch portrait](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=8-38) `8:38`, [iPad Pro 11-inch landscape](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=8-90) `8:90`, [iPhone 16 Pro portrait](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=8-146) `8:146`, review index `8:209`, and local row component `8:197`. Iteration **01 · Populated Flights** remains as superseded historical evidence.
- Required location: one stable feature file in the [Navigation Flight Figma project](https://www.figma.com/files/folder/676737789).
- Approved complete expansion: [coverage](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=11-35) `11:35`, [library/import](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=16-181) `16:181`, [inspection/session](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=16-34) `16:34`, and [shell/removal/accessibility](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=16-330) `16:330`.
- Previously approved spec revision: [`3c035f2dedd1dfce6a3b1354ba62d2d3eceb69c5`](https://github.com/johnbenz13/NavigationFlight/blob/3c035f2dedd1dfce6a3b1354ba62d2d3eceb69c5/docs/features/APP-NAVIGATION-AND-FLIGHTS-LIBRARY_SPEC.md). Direction, complete-design, and paired-baseline approver: feature owner; approval date: 2026-11-02. This remains historical approval evidence and is no longer the implementation baseline.
- Follow the [Product Spec + Figma Workflow](../workflows/PRODUCT-SPEC-FIGMA-WORKFLOW.md). The repository spec owns behavior; approved Figma nodes own visual presentation. Resolve conflicts through the feature owner.
- First direction proposal: the populated Flights list and native adaptive app navigation on iPad Pro 11-inch portrait. Show the floating top tab bar with Flights selected, plus the title, route, import date, loaded-plan indication, and + Add action. Defer complete state coverage until explicit main-screen direction approval.
- Direction brief confirmed by the feature owner on 2026-11-01:
  - Use native iOS styling: a clear title, restrained grouped rows, SF Symbols, and a prominent **+ Add** toolbar action.
  - Use a single-column list. Each row presents the plan title first, departure → destination second, and last-imported date third. Identify the loaded plan with a text-and-icon **Loaded in Cockpit** badge. Omit map thumbnails and additional metadata from this first proposal.
  - Show several saved plans, including one currently loaded, to review hierarchy and the loaded-plan distinction. Use the native iPad floating top tab bar with Flights selected. Keep the Flights navigation title and prominent **+ Add** toolbar action distinct from the app-level tab shell.
  - Use native adaptive tab presentation rather than custom navigation chrome. Regular-width iPad presents a floating top tab bar that can adapt into a leading sidebar; iPhone portrait and compact-width iPad present a bottom tab bar. The system owns the exact material, geometry, spacing, and transition animation.
  - Keep the three destinations fixed, labeled, non-customizable, and ordered **Cockpit**, **Flights**, **Settings**. Use the semantic SF Symbols `airplane`, `folder`, and `gearshape`; selection combines system tint, a filled-symbol variant where available, visible labels, and the platform selected state.
  - These decisions establish the proposal brief; they do not approve an unseen main-screen design. Empty states, inspection, confirmations, and secondary layouts remain deferred until explicit main-screen direction approval.
- Direction-draft limitations: the feature owner approved **Inter** as a draft font because Figma lists SF Pro but renders it as missing. Editable vector icons stand in for the intended named SF Symbols. Implementation retains native system typography and SF Symbols. Apple library imports were denied, so rows and styling use local editable elements.
- Draft verification: iteration 02 was rendered and inspected on 2026-11-02. The primary portrait frame shows the native floating top-tab direction, the canonical wide frame shows the expanded sidebar, and the compact portrait frame shows bottom navigation. All three retain the Flights title, prominent **+ Add** action, populated plan hierarchy, and text-and-icon loaded state. Structural inspection found editable text/vector layers, no image-filled nodes, no empty or zero-width text, and consistent use of the approved Inter draft substitution. The feature owner approved this main-screen direction on 2026-11-02.
- Historical baseline: the previously approved Figma nodes and spec revision above remain review evidence but no longer form an implementation baseline.
- Terminology correction requested by the feature owner on 2026-11-02: rename the current app section and library from **Flights** to **Flight Plans**; use **Flight Plan** for preparation imported from `.fplnav`; use **Flight** for an actual execution created by loading or restarting a Flight Plan; use **app section** rather than **destination** for top-level app navigation. Preserve **destination** for the aviation endpoint. The prior layout direction remains relevant, but all visible and annotated terminology must be corrected in a new named Figma iteration before renewed approval.
- Approved corrective iteration **03 · Flight Plans Terminology Correction**: [iPad Pro 11-inch portrait](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=28-187) `28:187`, [iPad Pro 11-inch landscape](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=28-239) `28:239`, [iPhone 16 Pro portrait](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=28-295) `28:295`, [review index](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=28-358) `28:358`, and local Flight Plan row component `28:346`.
- Corrective complete-coverage pages are [design coverage](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=28-371) `28:371`, [library/import](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=28-34) `28:34`, [inspection/Flight protection](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=28-502) `28:502`, and [shell/removal/accessibility](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=28-649) `28:649`.
- Historical design coverage is mapped on Figma page **03 · Design Coverage**, node `11:35`, with 18 checklist rows covering §§1–35, adaptive layouts, accessibility, protected-work confirmations, errors, cancellation, and traceability. The previously approved complete expansion is represented on **04 · Library and import flows** (`16:181`, content root `16:182`), **05 · Inspection and session flows** (`16:34`, content root `16:35`), and **06 · Shell removal and accessibility** (`16:330`, content root `16:331`).
- Paired-baseline approval: corrective iteration **03**, this corrected product-spec working revision, feature owner, 2026-11-02. The immutable GitHub permalink must be added to this record and the Figma review index when these documentation changes are committed. The exact corrective nodes above and this specification are the implementation baseline. Any later behavioral or visual change starts another named iteration under the paired-artifact workflow.
- Approved iteration **04 · Pre-flight Review Action Hierarchy**: [approved pre-flight review](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=41-76) `41:76`, [previous implementation reference](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=41-36) `41:36`, and [review index](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=41-119) `41:119`. The feature owner approved the action hierarchy and visible language on 2026-11-03. This iteration supersedes iteration 03 only for the loaded-Flight-Plan inspection action presentation; iteration 03 remains authoritative for the other inspection, confirmation, and error states.
- Approved canonical-review information direction: [G02 v2 · iPad Pro 11-inch portrait · loaded Flight Plan](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=43-169) `43:169`, direction approved by the feature owner on 2026-11-15. It preserves the approved map-led hierarchy and actions while adding **Frequency Plan**, **Route** (Departure and Destination), and **Flight Plan** (Revision and Imported) information.
- Complete G02 v2 coverage in review: [Route Details expanded](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-2) `46:2`, [Frequency Plan expanded](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-118) `46:118`, [saved plan not loaded](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-234) `46:234`, [map panned](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-329) `46:329`, [replacement confirmation](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-424) `46:424`, [geometry unavailable](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-527) `46:527`, [load failure](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-625) `46:625`, [loading](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-722) `46:722`, [iPad landscape](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-816) `46:816`, [iPhone portrait](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-885) `46:885`, and [flow/accessibility contract](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=46-948) `46:948`. The prior approved G02 v1 coverage remains historical approval evidence until this complete v2 set receives explicit renewed approval.

### Post-approval comparison finding D1 — gray disabled removal approved

John approved “I see, so let's get with the gray out” on 2026-12-07 after
reviewing red Figma versus gray runtime snapshots. **Disabled Remove uses native
gray; enabled Remove remains red.** The [D1 correction iteration](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=196-2079)
supersedes only disabled review-body treatment: iPad portrait `196:2191`/`196:2329`,
iPad landscape `196:2467`/`196:2596`, phone portrait `196:2725`/`196:2854`
(initial/scrolled). Native button variants and editable components are retained.
The original `2032f85` pair remains historical. See the [decision and inspected
renders](../evidence/issue-286/approved-d1-gray.json) and [current comparison
record](../evidence/issue-286/review-final-comparisons.json). Application behavior
already complies. John subsequently approved the presented runtime evidence at
`3c2690b` on 2026-12-07; subsequent main integration checks are recorded separately.

## Behavior

### PR #290 native navigation reconciliation — changes requested, 2026-12-07

John requested the [Apple HIG review findings](https://github.com/johnbenz13/NavigationFlight/pull/290#issuecomment-7460679684)
be addressed and supplied the desired Back alignment. This correction and its
[paired editable native-toolbar specimen](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=169-492)
received **direction approval from John on 2026-12-07**: “I approve, complete the
figma design”. The new [04 · Native review completion](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=173-397)
contains 24 completed review frames (three device/orientation layouts × four
action states × initial/scrolled views). The
[review index and interaction contract](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=183-2079)
link every frame and both governing specifications. John gave final paired
approval on 2026-12-07 (“approved”) against revision `2032f85cee75729cd439637d10eef527eebe3764`.
This approves design/spec scope; runtime acceptance and PR approval remain separate.
See the [evidence ledger](../evidence/issue-286/README.md#figma-completion-ledger--2026-12-07)
for exact render/audit evidence and remaining implementation work. Preserve historical approvals.

- In regular-width iPad's top-tab presentation, native Back shares the tab bar's
  horizontal band; the route title remains distinct below. On iPhone portrait,
  Back shares the inline-title row. Sidebar presentation retains native placement.
  Use adaptive system geometry, not fixed offsets or replacement navigation chrome.
- Verify cold launch/first push, scrolled inspection, Back/reopen, tab return and
  iPad rotation. Preserve navigation position, Flight state/timing and native pop
  gestures. A passing capture after a layout refresh does not prove first push.
- Respect system safe areas, margins and automatic scroll-edge treatment.
  Content/background underlap is permitted; all essential actions and final
  helpers must scroll into an unobscured region. Avoid duplicate safe-area padding.
- Verify effective touch regions of at least 44×44 points for Back, Fit route,
  disclosures, library removal and other accepted screen controls. Text/AX bounds
  alone neither prove nor disprove effective hit areas. Keep destructive actions
  clearly separated from routine controls.
- Keep scrolling Load/Continue after the information cards. John's 2026-12-07
  decision defers persistent action reachability to [#292](https://github.com/johnbenz13/NavigationFlight/issues/292);
  no pinned footer or information-density redesign is approved here.

Sources: Apple's [toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars#iPadOS),
[layout](https://developer.apple.com/design/human-interface-guidelines/layout),
[scroll views](https://developer.apple.com/design/human-interface-guidelines/scroll-views#Scroll-edge-effects)
and [UI design guidance](https://developer.apple.com/design/tips/).
Apple permits combining toolbars and tabs; the exact alignment above is John's
screen requirement, not a universal HIG mandate. Retain AGENTS.md text-size and
screen-reader scope.

### App navigation and launch

1. The app exposes three top-level app sections in this order: **Cockpit**, **Flight Plans**, **Settings**. Every app section has a text label and icon, with the selected section clearly identifiable.
2. App navigation remains available in Cockpit, including during an active Flight. Selecting an app section never ends, replaces, restarts, or resets the current Flight.
3. Switching app sections preserves the loaded Flight Plan, Flight progress, pilot edits, ongoing timing, and Cockpit presentation state, including the pilot's current map and interaction context. Returning shows the same Flight; elapsed time does not pause or restart because Cockpit was not visible.
4. Switching app sections preserves each section's place, including the Flight Plans list position or open inspection. Loading a Flight Plan switches to Cockpit; returning to Flight Plans returns to that Flight Plan's inspection.
5. A fresh app launch opens Flight Plans. Previously saved Flight Plans remain available, but the prior Flight is not restored. Returning to an app that remains running is not a fresh launch and must preserve its current Flight and app section.
6. With no Flight loaded, Cockpit explains the empty state and offers **Choose a Flight Plan**, which selects Flight Plans. Flight Plan import is offered through Flight Plans rather than a separate Cockpit import flow.
7. Settings presents an explanatory placeholder that settings will be available there. It contains no functional settings in this feature.

### Devices and adaptive presentation

8. The primary design target is **iPad Pro 11-inch portrait**. Secondary references are **iPad Pro 11-inch landscape** and **iPhone 16 Pro portrait**, with compact-layout coverage across other supported iPhone 16-generation-or-later sizes. iPhone landscape is outside the design baseline.
9. Navigation uses the platform's native adaptive tab presentation. Regular-width iPad presents a floating top tab bar that can adapt into a leading sidebar. iPhone portrait and compact-width iPad present a bottom tab bar. Available width and the system presentation determine the shell; orientation alone must not force a sidebar. The canonical wide iPad landscape Figma frame shows the expanded sidebar, while the primary iPad portrait frame shows the floating top tab bar.
10. Every presentation exposes the same fixed app sections and ordering, with customization and reordering disabled. Rotation, window resizing, or changing between tab bar and sidebar preserves selection, navigation position, Flight state, and timing. Adapting the shell must not obscure essential Cockpit actions or information. The Cockpit map may extend visually beneath floating system material, but essential flight controls, status information, and tap targets remain outside its occlusion region.
11. App-section labels, Flight Plan information, and actions must remain understandable with VoiceOver and supported Dynamic Type sizes. Selection and the loaded-Flight-Plan state must not rely on color alone. Destructive confirmations must identify the action and provide a clear cancellation path.

### Flight Plans library and import

12. Flight Plans contains imported Flight Plans, not records of Flights. Saved Flight Plans are available offline across launches without requiring continued access to the original imported file. This is a Flight-Plan-storage promise, not a new promise about offline map coverage.
13. An empty library explains how to add a Flight Plan and offers **+ Add**. The same action remains available in a populated library.
14. Each list item shows the Flight Plan title, departure → destination, and last-imported date. Sort most recently imported first. Clearly indicate the Flight Plan currently loaded in Cockpit, when its library entry still exists.
15. **+ Add** opens a file picker for one `.fplnav` file at a time. Selecting a file validates it against the app's supported Flight Plan requirements before saving. This feature does not relax existing compatibility or planned-navigation requirements.
16. Successful import saves the Flight Plan to the library and makes it available for inspection and loading. Import alone does not select Cockpit, create or replace a Flight, or start Flight timing.
17. Cancelling the picker changes neither library nor Flight. An unreadable, malformed, unsupported, or otherwise invalid file produces an understandable error and leaves existing library contents and the current Flight unchanged. A failed save must not be reported as a successful import.
18. Importing a different revision of a Flight Plan already in the library requires confirmation before replacing its saved copy. Cancellation preserves the previous copy. Successful replacement refreshes its import date and list ordering. Replacement must not create a second library entry for that same Flight Plan.
19. Updating a library copy never changes the version already loaded in Cockpit. The loaded Flight continues using its original Flight Plan until the pilot explicitly loads the update.
20. A Flight Plan's identity is its `.fplnav` **project.id**. Different identifiers represent distinct Flight Plans even when titles match. For the same identifier, **project.modifiedAt** identifies the revision: equal timestamps represent the same revision, a later timestamp a newer revision, and an earlier timestamp an older revision. **project.createdAt** records the Flight Plan's creation date rather than its revision. The imported modification date is distinct from the library's last-imported date. A same-revision reimport shows **Already imported** without replacing the saved copy or refreshing its import date. A newer revision requires replacement confirmation. An older revision may replace the saved copy only after confirmation explicitly warns that it is an older revision. None of these imports changes the loaded Flight.
21. Importing from a remote file provider may require connectivity to obtain the source file. Once successfully saved locally, using the Flight Plan must not require the provider or a network connection.

### Inspection and loading

22. Selecting a library item opens the canonical pre-flight Flight Plan review before loading. In addition to the whole-route map, whole-plan distance, and no-wind ETE, the review presents the saved plan's complete **Frequency Plan** as read-only planned information; a **Route** group with Departure and Destination; and a **Flight Plan** group with Revision and Imported date. Route and Flight Plan values use the same labels and saved values as the existing library inspection shown before loading. Frequency values remain planned data and never imply a tuned or live receiver state. Missing optional frequency information is omitted without inventing a placeholder or error; Departure, Destination, Revision, and Imported remain visible with an unavailable-value treatment when their saved value cannot be presented. When that saved version is not already loaded, the review offers **Load in Cockpit**. For a loaded Flight Plan, this review replaces the separate legacy `PlanInspectionView` presentation; entering, leaving, or opening and closing read-only disclosures must preserve every pre-flight capability and selection that remains valid before timing starts.
23. Loading creates a distinct ready Flight from the chosen Flight Plan and selects Cockpit. It does not start a leg timer; starting timing remains an explicit pilot action under existing Cockpit behavior.
24. When there is no current Flight, or the current Flight is untouched, another Flight Plan may load directly. If the current Flight contains recorded progress or pilot edits, loading a different Flight Plan requires confirmation that the current Flight will end and its progress and edits will be discarded.
25. Protection is not limited to a running timer. Recorded progress or edits still require confirmation when timing is stopped or navigation is complete. Merely switching app sections never triggers Flight replacement.
26. Cancelling replacement leaves the original Flight unchanged, including its ongoing timing. Confirming successfully replaces the Flight and selects Cockpit. A failed load must preserve the original Flight and explain the failure.
27. Inspecting the same Flight Plan version already loaded offers **Continue to Cockpit** as the prominent primary action. Continuing selects Cockpit without creating a fresh Flight, resetting progress, or starting timing. Explanatory copy states that the current Flight and its timing and progress are preserved.
28. If the library holds an updated version of the loaded Flight Plan, inspection offers **Continue to Cockpit** and **Load Updated Plan**. Continuing preserves the existing version and Flight; loading the update creates a distinct ready Flight and follows the same recorded-work confirmation rule.
29. The loaded Flight Plan's inspection includes **Restart Flight…** in a separate **Flight Actions** section. Restart is presented as destructive and accompanied by consequence text explaining that it creates a new ready Flight. If progress or pilot edits would be discarded, require confirmation; cancellation preserves the current Flight. **Continue to Cockpit** remains the primary action for the already loaded version.
30. When an updated library version exists, **Restart Flight** restarts from the original loaded Flight Plan version. **Load Updated Plan** explicitly loads the saved update. Restarting never silently updates the Flight Plan being flown.
31. Protected pilot work includes recorded timing and progress, committed edits, uncommitted ETA/heading drafts, and checklist acknowledgements. Replacing or restarting a Flight containing any of that work requires confirmation. Map movement, opening panels, and selecting a leg do not alone require confirmation.

### Removing plans

32. A pilot can remove a saved Flight Plan from Flight Plans after confirmation. Cancellation preserves it. Confirmed removal deletes the library copy; a failed removal is explained without falsely reporting success.
33. Removing a loaded Flight Plan does not end or change the current Flight. The confirmation explains that the library copy is removed while the Flight remains usable until replacement or app closure.
34. If the last Flight Plan is removed, Flight Plans shows its empty state. No removed library item remains offered for inspection or loading, while Cockpit remains accessible if a Flight is still loaded.
35. After removal of the loaded Flight Plan's library copy, Cockpit retains access to that loaded version's inspection and **Restart Flight**. Neither inspecting nor restarting recreates the saved library entry; adding the Flight Plan to Flight Plans again requires reimporting it.

## Baseline readiness

The behavioral questions raised during discovery are resolved, including the import policy confirmed on 2026-11-01. Additional uncovered gaps must remain visible rather than being decided through visual invention.

The feature owner approved the corrected product specification and complete corrective Figma iteration together on 2026-11-02. Implementation may proceed from that paired baseline, beginning with the terminology-migration prerequisite.
