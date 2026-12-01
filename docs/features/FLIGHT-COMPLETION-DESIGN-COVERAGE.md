# Flight completion — design coverage

Status: Direction 02 revision 02 full design approved by John on 2026-12-01
(explicit “I approve the design”). Technical direction is now approved; implementation is not
approved. Shared immutable spec permalink remains pending authorized publication. This inventory extends the approved
[product specification](FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md) and preserves
the [Direction 01 screen](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=3-465).

## Coverage inventory

| ID | Required region or state | Contract | Design target |
| --- | --- | --- | --- |
| DC-01 | Normal Complete result after late navigation confirmation | FC-003/013/014/020 | [Portrait](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-35), [method variants](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-766) |
| DC-02 | Navigation complete while airborne/awaiting stop | FC-001/006/010 | [Uncertain physical ending](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-384); [Landing phase](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-411) |
| DC-03 | Reliable stop with forgotten action; unreported final waypoint | FC-002/004 | [Nonblocking reminder](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-296) |
| DC-04 | Keep Recording, unanswered reminder, reopening details | FC-005/018 | [Suppressed reminder](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=20-634), [stopped disclosure](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-426) |
| DC-05 | Recording disclosure, phase and GPS availability | FC-012/019/026 | [Expanded disclosure](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-455), [phase matrix](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-315) |
| DC-06 | Unknown, stale or invalid evidence; absent optional sensors/terrain | FC-006/021/022/026 | [GPS gap cockpit](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-384), matrix rows 3–4 at [phase matrix](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-315) |
| DC-07 | End Flight with both conditions outstanding | FC-007/024 | [Both-condition confirmation](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-506), [saving](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-525), [failure](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-533) |
| DC-08 | End Flight after navigation already complete | FC-007/024 | [Physical-ending confirmation](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-515) |
| DC-09 | Pilot-confirmed ending, partial/no track, unavailable times | FC-007/014/020/027 | [No-track manual summary](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-339), [partial track](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-606) |
| DC-10 | Return to Flight without restarting | FC-015/025 | [Completed cockpit](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-523) |
| DC-11 | Continue This Flight and retained correction/gap | FC-017/023/025 | [Continued same Flight](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=20-713), [transition rule](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-567) |
| DC-12 | Continuation expired or another Flight loaded | FC-023 | [Continuation unavailable](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-607), [rule](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-575) |
| DC-13 | Unanswered reminder restored within recovery window; expired result | FC-005/018 | [Retained reminder recovery](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-582), [expiry](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-592); existing gate references below |
| DC-14 | Completion-save failure and retry | FC-028 | [Failure and cockpit return](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-533) |
| DC-15 | Debrief loading, cancel, failure/retry, successful entry/exit | FC-014/028 | [Loading/cancel](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-543), [failure](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=15-550); existing Debrief destination below |
| DC-17 | iPad landscape | FC-016 | [Wide summary](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-104), [wide reminder](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-588) |
| DC-18 | iPhone 16 Pro portrait | FC-016 | [Compact summary](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-177), [reminder](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=14-539) |
| DC-19 | Other supported compact portrait sizes; window resizing | FC-016 | [440 pt summary](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=12-258), [390 pt disclosure](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=17-676), resizing rules below |
| DC-20 | Contrast, legibility, touch, Reduce Motion | FC-016 | [Direction 02 rules/index](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=22-700); reviewed renders below |

## Scope boundaries

- Default system text size only. iPhone landscape and new screen-reader gates
  remain excluded under repository owner policy.
- Terrain download UI, new sensor permissions UI, detector tuning controls and
  raw live sensor values are not introduced by these designs.
- Numerical detector policy and calibration remain technical work. Illustrative
  phase labels or times are not evidence that a classifier has been validated.
- The existing approved Debrief and bounded recovery designs remain source
  authorities for unchanged regions; exact references must accompany the final map.
- Static rendered designs are design evidence, not simulator behavior verification.

## Inspectable iteration and retained evidence

- [Direction 02 review index](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=22-700)
  links 19 active frames/state sets (D02-17 withdrawn). Direction 01 remains intact on its original page.
- [Screenshot manifest](../assets/figma/flight-completion-direction-02/manifest.json)
  records each frame's exact node ID, retained PNG and SHA-256. All 20 coverage
  renders were inspected; fixes were followed by inspection of the affected renders.
- [Compact completed summary](../assets/figma/flight-completion-direction-02/direction-02-03.png),
  [landscape summary](../assets/figma/flight-completion-direction-02/direction-02-02.png),
  [nonblocking reminder](../assets/figma/flight-completion-direction-02/direction-02-06.png),
  [phase matrix](../assets/figma/flight-completion-direction-02/direction-02-11.png),
  and [confirmations/recovery/failures](../assets/figma/flight-completion-direction-02/direction-02-12.png)
  are the main review entry points.
- Structural checks establish editable text, instances, layout, legend and paths;
  only discrete chart artwork is raster. Font inspection found SF Pro throughout.
  Visual checks covered clipping, overlap, missing metrics/instruments, map/track
  distinctions, legibility and minimum-size actions. These are static checks,
  not an assertion of runtime accessibility, sensor correctness or touch behavior.
  The content-button audit checked 84 instances and found no height below 44 pt.
- Corrected before review: clipped second compact metric row, hidden landscape
  instruments, partial-track geometry, map artwork not filling its viewport,
  small map labels and faint caption treatment. Operational routes remain solid;
  summary planned paths are dashed to distinguish them from recorded tracks.

### Unchanged presentation authorities

The cockpit drawings provide context for the changed regions; they do not remove
or redesign existing frequency cards, map controls, header/legend, Position Check,
or navigation editors. Use the existing
[final-arrival cockpit](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=63-275)
and current source for unaffected regions. The new notices occupy their own layout
region and do not become a modal or cover chart controls. No new live position or
recorded track appears in the operational cockpit.

The existing approved bounded recovery gate and its irreversible-incomplete
confirmation remain authoritative:
[gate](https://www.figma.com/design/ZrGA7ZuOACWtXA4mR7cwdc?node-id=38-275),
[end as Incomplete](https://www.figma.com/design/ZrGA7ZuOACWtXA4mR7cwdc?node-id=42-38),
[expiry result](https://www.figma.com/design/ZrGA7ZuOACWtXA4mR7cwdc?node-id=42-67).
Their retained design images were inspected at
[gate](../reconciliations/2026-11-14-app/assets/figma/expanded/recovery-38-275.png),
[confirmation](../reconciliations/2026-11-14-app/assets/figma/expanded/recovery-end-42-38.png),
and [expiry](../reconciliations/2026-11-14-app/assets/figma/expanded/recovery-expired-42-67.png).
Direction 02 adds reminder restoration after Continue, not a bypass of that gate
or its confirmation, and not a replacement of its countdown or expiry semantics.

Successful Debrief entry uses the already approved
[compact Debrief](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=73-321),
[analysis expansion](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=73-487)
and [supported-layout/retained-state index](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=95-11).
The compact Debrief image was inspected during Direction 01; its destination
design is reused, not reapproved or redrawn here. Existing Flights-library and
Flight-detail entry/exit remain unchanged; the new Summary entry returns to Summary
when dismissed. Existing Debrief transitions remain governed by the Debrief spec.

### Flow and adaptation rules

1. Navigation complete first: keep cockpit/recording, including while awaiting
   stop or evidence; reliable physical ending admits Summary when unobstructed.
2. Physical ending first: show reminder. Complete Navigation admits Summary;
   Keep Recording returns directly to D02-19, without an acknowledgement modal.
   Reopen Recording to see the Stopped disclosure and Complete Navigation.
3. Manual ending: End Flight opens the applicable native confirmation. Cancel
   returns unchanged. Saving succeeds into the manually labelled summary or fails
   into retry/cockpit access; repeated intent must not duplicate completion history.
4. Return to Flight preserves a completed Flight and read-only navigation.
   Eligible Continue This Flight returns directly to D02-20, without an extra
   acknowledgement screen. Expiry/another loaded Flight removes continuation.
5. Debrief loading can be cancelled. Failure offers retry/summary; success uses
   the existing approved Debrief. Opening historical review never restarts recording.
6. Return to Flight uses the existing cockpit. Charts remains in its existing
   menu. Standalone chart/map states and detailed chart/editor completion flows
   are outside this proposal; D02-17 and its state-board annotation are archived.

Blue state names and bottom transition text in the state board are review
annotations, not additional app copy or modal steps. Only the native confirmation,
loading and failure panels define new presentation content there. Native
confirmation geometry is platform-owned: preserve the same wording/actions,
stack actions and wrap text at compact widths, and retain Cancel. The 516 pt review
cards are not fixed-width custom dialogs to implement.

Compact summaries use a two-column metric grid and full-width primary action;
wide summaries place metrics/actions beside the map. Recording details retain the
existing compact-popover adaptation. Intermediate window widths use these same
arrangements with wrapping rather than stretching phone typography or changing
action meaning. No new text input is introduced; existing editor/keyboard behavior
is preserved. The 390 pt frame is a narrow-layout check, not a new device promise.

Actions use native buttons at least 44 pt high; states have text labels rather
than color-only meaning. Reduce Motion requires immediate state changes without
celebratory motion or automatic map flyover. The light/default-size renders are
the observed design baseline; native semantic appearance, resizing and motion
behavior still require implementation validation. No new localization policy,
larger-text layout or screen-reader gate is introduced.

## Approval state and outstanding work

Product, Direction 02 revision 02 and technical-direction approvals are recorded
from explicit owner messages. No production detector validation is inferred from
those approvals or static design checks. Ticket breakdown is in review.
The linked spec branch remains local/unpublished. A reachable repository link and
immutable approved-spec permalink remain publication work before a paired handoff
can be marked complete. No commit/push, application build, tests or simulator work
is authorized or claimed by this design checkpoint.

## Review gate

Every row must resolve to inspected nodes, an exact approved existing reference,
or an explicit owner-approved exclusion before complete-design approval. Direction
01 approval does not approve the remaining states or technical algorithm.

## Revision 02 — owner feedback, 2026-12-01

Cockpit frames are visibly marked CONTEXT ONLY outside app UI. Their simplified
headers and lower consoles are not implementation references. Preserve the
existing cockpit authority linked above. Return to Flight replaces the earlier
return label in all six Direction 02 summaries; recording stays ended until an
eligible Continue This Flight action. No standalone chart mode is proposed.

| Phase | Proposed text color |
| --- | --- |
| Preparing / Stopped | Slate blue `#315A83` |
| Taxiing | Blue `#176BA0` |
| Takeoff | Indigo blue `#2854AA` |
| Climbing | Leaf green `#2E754B` |
| Cruising | Deep green `#176B3A` |
| Descending | Olive green `#52702B` |
| Landing / rollout | Amber `#936000` |
| Unknown | Neutral gray `#62666D` |

Explicit labels and independent GPS/recording availability remain. Colors indicate
phase, not confidence or sensor health. John approved this palette with the full revised design on 2026-12-01.

Revision renders in [revision-02](../assets/figma/flight-completion-direction-02/revision-02/)
were inspected for matrix colors, updated summary action, index scope and removal
of the chart state. Original manifest/screenshots retain the previous revision
and are historical evidence, not exact captures of the revised active frames.

Approval record: [metadata](../assets/figma/flight-completion-direction-02/revision-02/approval.json)
and [approved Figma index render](../assets/figma/flight-completion-direction-02/revision-02/approved-index.png).
The metadata fingerprints the approved Behavior section; publication linkage is
pending. Technical direction was subsequently approved separately; implementation
approval remains outstanding.

## Published approved baseline — 2026-12-01

- [Product immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md)
- [Technical immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-AND-DETECTED-PHASES-TECHNICAL-DESIGN.md)
- [Design immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-DESIGN-COVERAGE.md)
- [Research immutable contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-PHASE-DETECTION-RESEARCH.md)

Planning artifacts are committed and pushed; issue-hosted snapshots are historical.
The approved Figma index links to this specification revision. This resolves the
earlier pending-source-link gate. #267 has no native prerequisite issues and is
ready for implementation; dependent tickets and release gates remain unchanged.
No implementation work has started.
