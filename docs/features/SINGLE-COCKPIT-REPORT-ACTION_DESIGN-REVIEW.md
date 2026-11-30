# Single Cockpit Report Action — Iteration 02 Design Review

Status: **approved by John, 2026-11-30**, including the revised default-text-size
scope. Implementation, commit, push and PR creation are authorized; runtime human
acceptance and merge remain separate.

Behavior authority: [product addendum, draft 02](SINGLE-COCKPIT-REPORT-ACTION_SPEC.md),
mirrored in [issue #262](https://github.com/johnbenz13/NavigationFlight/issues/262).
Exact Figma review index: [130:204](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=130-204).
Earlier Direction 01 and approved source pages are preserved in the same file.

## Visual scope

The 2026-11-30 owner decision excludes Larger Text throughout the app, including
Settings. Review only the default system text size under
[project guidance](../../AGENTS.md#text-size-support). Earlier Larger Text
specimens are excluded historical material, not acceptance targets.

Only the Start leg / destination-report button area changes in Cockpit. Keep the
current app's map area, console height, banner, instruments, frequency cards,
Position Check, app navigation, surrounding spacing and native styling unchanged.
The required Settings row, chooser and supporting/error copy reuse existing
patterns. Reference shell differences are not implementation instructions.

The new artifacts are **button-area and Settings-content excerpts**, not new
full-screen compositions. Existing native navigation and orientation layouts
remain authoritative. Main components are outside the review matrix; the matrix
uses linked instances, editable labels and the existing Eye/checkmark assets.

## Coverage and component reuse

All links below are the approved implementation targets, with Larger Text excluded.

| State / behavior | Exact candidate | Reuse and distinguishing requirement |
| --- | --- | --- |
| Ready; Manual successor, behavior 1 | [125:28](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-28) | Existing Start leg treatment; remove Choose starting leg. |
| Sequential before identification, behavior 4 | [125:44](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-44) | Existing light-blue identification CTA and Eye; no secondary reach. |
| Sequential after identification, behavior 4 | [125:66](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-66) | Existing blue reached CTA and checkmark in the same action area. |
| Reached only, behavior 5 | [125:89](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-89) | Reached directly, no invented identification observation. |
| Amendment departure X, behavior 6 | Middle column of 125:44, 125:66, 125:89 | Preserve context-specific labels and genuine Departure point identified notice. Reach still activates the amendment through existing policy. |
| Existing busy state, behavior 10 | [125:111](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-111) | Existing start-commit guard and native disabled appearance; no new blanket timing gate. |
| Narrow width at default text size, behavior 11 | Narrow column of [125:25](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-25) | Wrap within the button area; keep surrounding geometry. Specimens are not prescribed runtime widths. |
| Settings row, behavior 2 | [126:336](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-336); new row [126:396](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-396) | Append Destination reporting below existing Cockpit choices; show current value and immediate application timing. |
| Sequential selected, behaviors 2–3 | [126:421](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-421) | Two exclusive choices, default checkmark on Identify, then reached. |
| Reached-only selected, behaviors 5, 7–8 | [126:472](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-472) | Checkmark moves only after successful save; chooser stays open using current Amend Route pattern. Back returns to saved Settings summary. |
| Save failure / retry / dismissal, behavior 8 | [126:524](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-524) | Name failed attempt and effective choice; retain old checkmark and Cockpit flow; reuse Retry/Dismiss. |
| Compact Settings | Main [126:622](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=126-622); selector [129:242](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=129-242) | 354-point content example for iPhone Pro; existing margins/native shell remain. |
| Completion, Undo, recovery, behaviors 7–9 | [125:127 reuse rule](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=125-127), [130:204 transitions](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=130-204) | Existing completion action/status and Undo surfaces remain. Derive restored CTA from genuine report state plus current preference. No new completion/recovery UI. |

Buttons reuse source frames `117:109`, `112:245`, `7:119` through local specimen
components `125:7`, `125:14`, `125:21` with Label and Show icon properties. Source
appearance tokens and a shared SF Pro label style keep the specimen consistent;
production retains current native styling, including its existing radii.

Settings reuses the Apple iOS/iPadOS 27 Row set
`da6c778eb113a68c7fd6f3828741ab33c3ec8f12`, imported semantic grouped backgrounds,
label colors and blue accent, plus Body, Footnote and Large Title styles. Source
patterns were inspected in [Settings chooser 7:281](https://www.figma.com/design/HludOIJu7Ko46X4pmkGvTx?node-id=7-281),
its error pattern `7:956`, and current `RouteAmendmentModeSelectionView`.
Illustrative saved values are not application constants.

The amendment source [shortened leg 14:1236](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-1236)
and [departure identified 23:296](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=23-296)
were inspected. Their destination-report step changes as shown; pending-pencil
management and the separate original-destination report remain unchanged.

## Flow, adaptation and review setup

Ready → Start leg → Identify → Reached in sequential mode. Ready → Start leg →
Reached in reach-only mode. Identification never completes the leg. Reach uses
existing Automatic/Manual policy and final completion; at amendment departure X
it records X, not original destination B. Mode changes preserve observations,
timers and route state. The Figma index specifies switches before/after
identification, completed targets, Undo, save failure, relaunch and restored
Flights. These are runtime verification contracts, not effects proven by Figma.

Primary: iPad Pro 11-inch portrait, 834 × 1194. Secondary: iPad landscape,
1194 × 834; iPhone 16 Pro portrait, 402 × 874; other supported iPhone portrait
sizes. Preserve the current app's responsive layout rather than copying an older
side-console reference. Default system text size and constrained windows use the
same one-action rule. Keep 44-point touch targets, readable labels, current
contrast and Reduce Motion behavior. Dark appearance follows native semantic
tokens; no new appearance choice. Preserve screen-reader support without a new
screen-reader gate.

Use the [llhz-llmz Flight Plan fixture](../../fixtures/FlightRecords/llhz-llmz/flight-plan.fplnav).
Inspect ready, active before/after identification and reached-only. Complete a
leg with Automatic and Manual progression and finish the final leg. For amendment
coverage, schedule departure X partway along the active leg with a valid later
rejoin; inspect both report modes and then reach X. Retain the actual anchor and
rejoin selections with simulator evidence. Switch modes before/after
identification, inject a preference save failure and retry/dismiss, relaunch,
and exercise Undo/recovery. Compare the affected button area against its exact
candidate node and verify unchanged surrounding geometry against the pre-change
simulator capture at the same device, orientation, fixture and text size.

## Reviewed compositions and limits

![Iteration 02 — Cockpit button states](single-cockpit-report-action-assets/iteration-02-buttons.png)

![Iteration 02 — Settings states](single-cockpit-report-action-assets/iteration-02-settings.png)

Both final compositions were visually inspected. Narrow-label and Settings-copy
clipping found in draft exports was corrected. The active review frames exclude the historical Larger Text specimens;
updated exports are retained below. All inspected text uses SF Pro. Both boards
contain editable nodes and component instances, with zero image-filled nodes.
The images above are retained exports, not layers substituted into the designs.

This phase changes documentation and Figma only. No build, tests, simulator
interaction, timing, persistence, recovery or runtime accessibility verification
is claimed. John approved the paired baseline on 2026-11-30. The published product revision
is recorded in issue #262 and the Figma index; runtime human acceptance is pending.

## Revision 03 — owner-approved iPhone geometry exception

John approved reclaiming the obsolete 48-point active/unidentified reservation
on 2026-11-30. The [product revision](SINGLE-COCKPIT-REPORT-ACTION_SPEC.md#revision-03--iphone-reclaimed-report-space)
and **Revision 03** in [Figma 130:204](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=130-204)
govern the new compact boundary. Earlier preservation findings above remain
historical for iPhone and current for iPad. The button specimens are unchanged.
Compare Ready, sequential before/after identification, reached-only and amendment
X (including its genuine identification notice) at default system size in iPhone
portrait. Reuse valid iPad and preference/domain checks; retain new compact
screenshots and geometry in the existing acceptance ledger.

## Revision 04 — visual alignment approved by John

[Editable visual review board143:178](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=143-178)
shows current/proposed frequency/action excerpts at402pt width, Identify, Reached,
Start, longer unavailable status and genuine departure identification. Equal185pt
columns,8pt gap,52pt ordinary action height; notice row76pt. SF Pro15pt action/title
and11pt status remain editable. Existing report component instances and source
Position Check/frequency treatments are reused. 122 descendants:58text,32frames,
28instances,4vectors; zero raster/image nodes. Render inspected for alignment,
wrapping, status visibility and notice preservation. Runtime sizing/behavior is
not verified by this design proposal. John approved on 2026-11-30 after centering Start leg and Report reached.
Implementation is authorized; runtime acceptance remains pending.
