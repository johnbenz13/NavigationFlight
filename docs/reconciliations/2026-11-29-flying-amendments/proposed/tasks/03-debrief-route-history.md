<!-- navigationflight:flying-amendments:debrief-route-history -->

# Review what happened during an amended Flight

Breakdown approved by John · 2026-11-29; creation explicitly requested as an
implementation child of [#212](https://github.com/johnbenz13/NavigationFlight/issues/212).
Product/design/technical agreement is approved; implementation authorization is separate.

## User story

As a pilot, I want to review what happened during my amended Flight. In the
existing Debrief, I select departure, rejoin or Undo actions and distinguish the
original route, bypassed portion, amended route and recorded GPS track. Without
usable GPS, I can still review the planned route and reported actions while the
app clearly shows that no recorded track is available.

**Outcome:** a pilot selects amendment actions in the existing Debrief and sees
the correct planned route history independently of recorded aircraft track.

**Requirements:** FA-09, FA-10 and FA-06 history links.
**Authority:** [approved product](https://github.com/johnbenz13/NavigationFlight/blob/46de2ac82d85a04efababed1f82253546667eac5/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md)
· [approved technical agreement and FT-13/17](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md)
· [approved design/reuse contract](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24).

## Behavior and interfaces

Retain imported, bypassed, replacement/retained operational geometry and durable
confirmation, predeparture replacement/cancel, departure, rejoin and linked Undo
facts. Resolve selected history by event sequence and stable leg/stop/operation
IDs. Shared departure/rejoin occurrences are consistent, including same-leg and
partway intervals. Unconfirmed drawings create no operational event or route.
Undo does not delete its original action. Re-report of the same boundary remains
distinct history; successive independent amendments remain deferred to #255.

Use `RouteBoundaryJournalProjection` delivered by #210, original immutable source
plan and accepted amendment facts. Do not implement a second Undo/group parser.
Extend `FlightDebriefProjector`/presentation with role-bearing route segments and
history links; keep current model selection/transport and recorded event IDs.
Reconstruct accepted geometry without estimator, Settings or GPS.

Draw known planned geometry even without trustworthy GPS, preserving the no-track
message and action controls. Known planned boundary positions are route evidence,
never a measured/correlated aircraft position. Existing GPS interpolation,
correlation thresholds, gaps and unavailable measured values remain unchanged.
Source plan/route unavailable or invalid follows existing evidence-preservation
rules; do not silently draw the imported route as if it were the amended route.

Inspected source at `064f3bc1816467d2106aafda7681c2d0c236db2d`:
`FlightDebrief.swift` currently has one imported planned route;
`FlightDebriefView.swift` hides the map without trustworthy position. Relevant
adjacent contracts are `FlightRecoveryCoordinator`, `RetainedRouteSegment`,
`RecordedFlightEventPayload` and `FlightEvidenceSnapshot`. The journal projection
is an approved proposed interface supplied by #210, not existing baseline code.

## Visual contract · design-ticket enrichment

| Affected region/state | Exact approved target | Reuse / comparison rule |
| --- | --- | --- |
| Route history, legend and selected action with GPS | [C06 21:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=21-24) | Original/retained ordinary blue, bypass grey dashed, replacement solid teal, observed track cyan. Keep shared boundaries and distinct action facts. |
| No usable GPS / action-only | [C07 21:155](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=21-155) | Route evidence remains visible with no track or invented measured values/correlation. Existing no-track meaning retained. |
| Header, replay transport, selection and export entry | [standard Debrief 73:321](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=73-321), [reuse rules 23:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24) | Current fonts, placement, spacing and controls; no playback redesign. Illustrative C06/C07 omissions never remove fit/follow/orientation/pan/export controls. |
| Secondary layouts and expanded controls | [landscape 95:1088](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=95-1088), [phone 95:1288](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=95-1288) | Existing side console/phone controls, scrollable action list, existing analysis expansion and no-track/empty selection behavior. Data/route-role substitution only. |

The exact references were inspected during planning and approved by John;
[retained images and hashes](../design-coverage.md) establish provenance.
Source historical two-amendment console and old action-only full map placeholder
are superseded where they conflict with C06/C07. They are not implementation targets.

Use a closed synthetic A→B→C→D→E recording: accept C→X→D, include a predeparture
disarm/edit/rearm or historical pending replacement/cancel, report scheduled
departure, rejoin, Undo rejoin, then re-report and complete. Choose heading087°,
durations03:20/04:10 and optional cues/notes for identifiable accepted values.
Create full-track, gapped-track, zero-track, poor-accuracy-only, untouched legacy
and malformed-route variants. Select each event before/after boundaries and Undo;
each selection must resolve the right geometry. No unconfirmed local draft appears.

Primary iPad portrait 834×1194; secondary iPad landscape1194×834 and iPhone Pro
portrait402×874. Preserve supported text scaling, long title/event wrapping,
legend contrast, direct-touch target sizes, resizing and Reduce Motion. iPhone
landscape, maximum accessibility text on small iPhones and new screen-reader-only
gates remain excluded. Fixtures/illustrative event chips are not fixed defaults
or a limit on stored history.

## Acceptance and verification

- [ ] **AC1** Selected journal sequence projects correct original/bypassed/operational geometry and shared occurrences, including same-leg/interior/waypoint/final rejoin. Stable IDs and original action/Undo/re-report links survive reopen. FT-13.
- [ ] **AC2** Predeparture replacement/cancel and committed activation/rejoin remain distinct; unconfirmed drawings are absent. Undone group effects are not treated as current route. FT-13.
- [ ] **AC3** Full/gapped/no usable GPS variants preserve track/correlation meaning. Known route remains inspectable without GPS; no synthetic track, position correlation, speed/altitude/course is introduced. FT-13.
- [ ] **AC4** Existing replay transport, analysis, map camera controls, event selection and export entry keep their current interactions, including unavailable/invalid route evidence and empty selections. Existing ordinary Debrief tests pass.
- [ ] **AC5** C06/C07 and existing secondary/expanded patterns pass exact-target rendered comparison on supported devices, text sizes, long content and Reduce Motion; John explicitly approves visual/mixed criteria. FT-17.
- [ ] **AC6** Canonical Debrief/amendment docs record roles, sequence selection and no-track semantics; acceptance evidence maps every criterion before closure after merge.

Add focused Swift Testing journal/Debrief projection fixtures and regression
assertions; use XCUIAutomation for timeline selection and preserved replay/map
controls. Build with Xcode `BuildProject`, run affected suites, verify simulator
interactions and `git diff --check` during separately authorized implementation.
No tests/build/simulator run is authorized by this planning document alone.

**Blocked by:** #210 (shared validated journal groups/Undo interpretation and
schema5 recovered fixtures); existing #209 is closed. No dependency on #211’s
Cockpit styling or the diagnostic-export sibling; Debrief uses its own renderer
and shared journal, not the portable bundle. Can land independently after #210.

**Exclusions:** playback/correlation/detector redesign, second independent
amendment, diagnostic codec/export implementation (sibling), GPX schema changes,
preparation or current Cockpit redesign.

**Tracker delivery:** make this a native child of #212. Closing this child fulfills
Debrief criteria only; #212 remains open until its diagnostic child also merges
and all parent criteria have evidence/owner acceptance. Preserve original #212
requirement/history links rather than silently dropping exported evidence.
