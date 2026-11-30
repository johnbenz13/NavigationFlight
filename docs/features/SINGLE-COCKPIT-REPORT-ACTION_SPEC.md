# Single Cockpit Report Action — Product Addendum

Status: behavior decisions and main-screen direction approved by John on
2026-11-30, with the button-only visual scope below. John approved product draft 02 and the revised
Iteration 02 paired baseline on 2026-11-30 and authorized implementation, commit,
push and PR creation. Runtime human acceptance and merge remain pending.

## Summary

Show one action for the current destination-reporting step. Remove the Cockpit's
Choose starting leg shortcut and let the pilot choose whether destination
reporting includes identification before reach. The same preference applies to
route-amendment departure points.

Work is tracked in [issue #262](https://github.com/johnbenz13/NavigationFlight/issues/262),
which includes the portable behavior review copy, design-ticket checklist,
implementation boundaries and verification requirements.

## Scope and authority

This approved addendum replaces the simultaneous Identify and Reach
actions in [Flying a Leg invariant 105](FLYING-A-LEG_SPEC.md#cockpit-map-and-instrument-presentation)
and removing the Cockpit's Choose starting leg shortcut. It adds a presentation
preference to [Settings](SETTINGS_SPEC.md), with immediate application instead of
the capture boundaries used by progression and recovery settings. It applies the
same choice to the departure-point controls governed by
[Route Amendment RA-08](IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md#agreed-scope-and-behavior).
The paired baseline was approved by John on 2026-11-30.

All other existing contracts remain in force, including
[Progression Policy](PROGRESSION-POLICY_SPEC.md), explicit pilot reporting,
amendment transitions, original-destination management, recording and undo.
The banner-height issue [#259](https://github.com/johnbenz13/NavigationFlight/issues/259)
and unrelated Settings preferences are outside this work.

Owner constraint, 2026-11-30: **Cockpit visual changes are limited to the
Start leg / destination-report button area.** Remove the specified secondary
actions and change the primary report step according to the preference. Preserve
the current app's surrounding layout, console height, map area, banner,
instruments, frequency cards, Position Check, navigation, typography, colors and
spacing outside that area. Do not copy incidental differences between the Figma
reference shell and the current app. The new Settings row/chooser and its
necessary supporting/error copy are the only additional UI scope; reuse existing
Settings patterns without redesigning other settings.

## Revision 03 — iPhone reclaimed report space

John approved this focused exception on 2026-11-30 after reviewing PR #263:
on iPhone portrait, remove the obsolete 48-point active/unidentified console
extension and empty secondary-action row. Use the existing 278-point resting
console extent in Ready, Identify, Reached-only and genuinely identified states.
Give the reclaimed 48 points to the map and move the console contents down
together. Keep the boundary stable across mode changes and identification.
Preserve existing control sizes, internal spacing, typography, touch targets and
native treatment, including genuine amendment departure notices. Align the
map-callout dismiss backdrop to the resulting console boundary. **iPad is
unchanged.** This supersedes only the iPhone geometry-preservation restriction
above; all other button-only scope remains in force.

The authoritative adaptive design rule is **Revision 03** in
[Figma index 130:204](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=130-204).
Existing button specimens remain the treatment reference. At the real-plan
fixture on iPhone 16 Pro, active/unidentified map height increases from 403 to
451 points; the heading origin moves from y494 to y542. Ready and genuinely
identified geometry already use that boundary. Default system text size only.
Owner approval authorizes this direction; runtime visual acceptance remains pending.

## Revision 04 — approved iPhone action alignment

Status: **approved by John, 2026-11-30**, after visual board143:178 and
vertically centered Start leg / Report reached labels were reviewed.
Implementation authorized; runtime human acceptance remains pending.
John requested aligning Position Check and the primary report action with the
frequency cards above, and permitted smaller text to reduce height.

- Reuse the frequency row’s equal columns, 8-point gap and 12-point outer insets.
  At 402pt width, each column is 185pt: x12–197 and x205–390.
- Propose a 52pt minimum action-row height, 15pt semibold report text and 15pt
  bold Position Check title; retain 11pt status detail and current icons/treatment.
  Both cells share top/bottom edges and grow together for longer status content.
  Never truncate operational status or reduce touch targets below 44pt.
- Keep a genuine departure-identification notice inside the right column above
  its action, with sufficient row growth; it must not create a third column.
- Apply the same boundaries to Start, Identify, Reached-only, genuine identified,
  amendment departure, busy and completion. Reporting behavior/hold duration stay
  unchanged. Preserve Revision 03’s map/console boundary and all other elements.
- iPhone portrait/default system text size only; all iPad layouts are unchanged.

Visual proposal: [editable current/proposed iPhone action rows](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=143-178).
Includes Identify, Reached, Start, GPS-unavailable and genuine departure notice.
This is a scoped console excerpt; the surrounding screen remains unchanged.

Exact draft design rule: **Revision 04** in
[Figma 130:204](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=130-204).
The paired design/spec direction is approved under the repository workflow. Verify equal row/column
edges, status visibility and usable actions across ordinary and amendment report
states, including Position Check’s ready/unavailable/permission/acquiring/active/
lost content branches. Reuse shared fixtures and evidence tools.

## Behavior

Owner decision, 2026-11-30: use the default system text size only throughout
the app, including Settings. Larger Text design and validation are excluded;
[project guidance](../../AGENTS.md#text-size-support) supersedes older text-size
requirements. Preserve existing runtime scaling during unrelated changes.

1. In every supported ready Cockpit layout, the destination-action area shows
   **Start leg** without **Choose starting leg** below it. Existing starting-leg
   selection remains available through Flight Plan review outside that shortcut.
   Inspecting or loading a plan does not start leg timing.
2. Settings → Cockpit offers **Destination reporting**, with exactly two exclusive
   choices: **Identify, then reached** and **Reached only**. The row shows the
   current choice. Supporting copy explains immediate application, device-local
   saving and applicability to route-amendment departure points.
3. **Identify, then reached** is the default on new installations, upgrades with
   no saved value and invalid stored values. Other valid settings are preserved.
4. In sequential mode, an unidentified active destination shows only
   **Report destination identified**. Its explicit report records identification
   at that time and changes the same primary action to **Report destination
   reached**. Identification does not complete a leg, reset its timer or start a
   successor. No secondary direct-reach action appears beneath it.
5. In reach-only mode, an active destination shows only **Report destination
   reached**, regardless of whether identification was previously reported.
   Reporting reach uses the existing reach transition and never invents an
   identification observation or timestamp.
6. The same rule applies to amendment departure X partway along leg A → B.
   Preserve the context-specific **Identify departure point** / **Report reached**
   labels and applicable departure notice. In reach-only mode the pilot may
   report X reached directly. The report records departure at X and uses existing
   amendment activation/progression, without recording arrival at B. Preserve the
   separate original-destination report in pending-amendment management.
7. After a successful save, the preference immediately updates the current
   Cockpit and subsequent legs. Changing mode changes presentation only: preserve
   the active target, prior reports/timestamps, elapsed time, route, completion,
   recording and checklist state. Switching to sequential mode shows reached if
   this target is already identified, otherwise identification. Completed targets
   remain completed; changing the preference cannot start or complete anything.
8. Save the preference on this device and restore it after relaunch. Opening a
   chooser and leaving without selecting changes nothing. Restored Flights use
   the saved reporting preference without changing retained observations. A
   chooser remains open with the new checkmark after a successful selection,
   following the current Amend Route chooser pattern. Back returns to Settings
   with its saved summary. A failed save leaves the previous choice effective,
   including the Cockpit CTA;
   reuse Settings retry/dismiss behavior and report the attempted/effective values
   accurately. A later deliberate selection supersedes a failed attempt.
9. Reach retains its existing explicit pilot timestamp, target identity,
   automatic/manual handoff, final-leg completion, passed-without-report effects,
   recording and bounded undo semantics. Undo restores genuine report state;
   derive the CTA from that state and the currently effective preference.
10. Preserve existing busy/disabled guards. One identification activation must
    not also trigger the newly displayed reach action. No observation or
    progression may be inferred from GPS, mode changes or elapsed time.
11. Keep the destination-report action's position and treatment stable when its
    step changes. Reuse current native fonts, semantic colors, control treatments
    and Settings patterns. Validate at the default system text size only. Preserve contrast, touch
    targets and Reduce Motion support. Preserve existing screen-reader support;
    no new screen-reader acceptance gate is added.

## Figma

- Stable file: [Cockpit reference and proposal](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M).
  Reuse the existing file for this small contract correction; preserve prior
  approved iterations.
- Design status: **approved** (Iteration 02 plus owner-approved Revisions 03/04, default text size only).
- Current phone action target: [Revision04 visual board143:178](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=143-178), approved by John2026-11-30 after vertical label centering. Original paired baseline below remains historical authority for unaffected states.
- Candidate complete iteration: **Issue 262 · Iteration 02**, 2026-11-30.
- Complete review index: [Iteration 02](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=130-204).
- Complete design coverage and previews: [design review](SINGLE-COCKPIT-REPORT-ACTION_DESIGN-REVIEW.md).
- Button matrix: [125:25](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-25).
- Settings states: [126:332](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-332).
- Main screen: [iPad portrait · active before identification](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=117-3).
- Review index: [Direction 01 behavior and coverage notes](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=117-126).
- Human direction approver/date: **John, 2026-11-30**, with visual changes limited
  to the button area and the required Settings addition. Approved complete iteration and
  paired-baseline approver/date: **John, 2026-11-30**.
- Approved product revision: [**draft 02, commit 6994429**](https://github.com/johnbenz13/NavigationFlight/blob/6994429/docs/features/SINGLE-COCKPIT-REPORT-ACTION_SPEC.md).
  Issue #262 and Figma review index 130:204 link this immutable paired baseline.
- Reuse sources: [before identification 112:19](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=112-19)
  and [after identification 112:139](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=112-139).
  Earlier approval applies to those sources, not to this new proposal.
- Primary target: iPad Pro 11-inch portrait, 834 × 1194 reference. Secondary:
  iPad landscape, 1194 × 834; iPhone 16 Pro portrait, 402 × 874; other supported
  iPhone portrait sizes. iPhone landscape is excluded. Cover constrained windows
  at the default system text size only; Larger Text is outside app-wide scope.

The main-screen slice demonstrates behavior 4's single identification CTA in the
existing cockpit hierarchy. It removes the secondary reach action from the
approved reconciled shell; other regions remain contextual references. Runtime
implementation must preserve the current app shell and avoid unrelated redesign.

Iteration 02 now covers the changed button and Settings states and maps unchanged
completion/Undo/recovery surfaces to explicit reuse rules. Its exact targets,
reproduction setup, visual inspection and runtime limits are in the linked design
review. John approved complete state coverage and the paired baseline on 2026-11-30.
Runtime screenshot acceptance remains separate. The original Direction 01 remains preserved below.

![Direction 01 — iPad portrait, before identification](single-cockpit-report-action-assets/direction-01-ipad-portrait.png)

Design-authoring inspection: 119 editable descendants, including one retained Eye
instance, all text in SF Pro, zero image-filled nodes. The composition was
visually compared with source 112:19: the secondary reach action is removed and
the main report action remains in its existing position. This is design evidence,
not simulator verification or human visual acceptance.
