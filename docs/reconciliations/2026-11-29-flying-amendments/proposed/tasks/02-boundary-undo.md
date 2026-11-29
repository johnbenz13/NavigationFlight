<!-- navigationflight:in-flight-route-amendment:RA-T07 -->

# Correct an accidental departure or rejoin report

Breakdown approved by John · 2026-11-29; publication explicitly requested.
Reconcile [#210](https://github.com/johnbenz13/NavigationFlight/issues/210), retaining
its RA-T07 identity. Product/design/technical agreement is approved;
implementation authorization remains separate.

## User story

As a pilot, I want to correct an accidental departure or rejoin report. During the
normal 20-second Undo offer, I can return to the previous route and target with
the timer continuing from its original start. My checklist and map context return
too. The correction survives an app restart. If saving fails, the last confirmed
state stays usable and I can safely resolve or retry the operation.

**Outcome:** the pilot reverses a recent departure/rejoin through the ordinary
Undo notice, restoring the prior target, continuous timer and route after disk recovery.

**Requirements:** FA-02, FA-05, FA-06, FA-08 exclusion, FA-10, related FA-09 links.
**Authority:** [approved product](https://github.com/johnbenz13/NavigationFlight/blob/46de2ac82d85a04efababed1f82253546667eac5/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md)
· [approved technical agreement and FT-06–09/15](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md)
· [approved design/reuse contract](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24).

## Behavior and scoped supersession

Use the ordinary strict 20-second reach Undo window after durable scheduled
departure/rejoin. Departure Undo returns Armed/pending with shortened source leg,
prior identification/revisions/checklists/map and original start time. Rejoin Undo
returns the last replacement in its pre-report state, including final-destination
rejoin before explicit Navigation Complete. Remove successor timing/checklist
effects together; never reopen an already closed recording.

Passive map/inspection preserves the offer; later successful flight-state action
invalidates it. An automatic successor merely running is not a later action.
Manual Start leg is. Rejected actions do not invalidate; background time counts.
No new offer after restart or slow acknowledgement. Persisted original events
remain and Undo links to the pilot boundary root, not an arrival companion.

Start Now UI/Undo-entry requirements in the old #210 body are explicitly
superseded for this delivery by approved FA-06; legacy journal support/tests remain.
No second independent amendment (#255). Undo then re-reporting the same Armed
amendment is supported and uses new report IDs with stable amendment/leg IDs.

## Interfaces, persistence and recovery

Source inspected at `064f3bc1816467d2106aafda7681c2d0c236db2d`: `Flight.swift`,
`CockpitFeatureState.swift`, `CockpitFeatureView.swift`, `RecordingCockpitContext.swift`,
`FlightRecordingCoordinator.swift`, `FlightRecordingEngine.swift`,
`FlightRecordingStore.swift`, disk/in-memory stores and `FlightRecoveryCoordinator.swift`.

- Keep Flight state ownership and existing coordinator/actor serialization.
  Extend `PendingReachUndo` and boundary retry state to capture restoration and
  committed group identity before publication. No caller-authorized arbitrary
  Flight restore; engine validates original transaction/prior state, expiry and
  intervening actions.
- Introduce the approved pure `RouteBoundaryJournalProjection` with validated
  groups, Undo/companion suppression, route history/identity and sequence fences.
  Engine, store, recovery and later Debrief/export consume one interpretation.
  Keep existing Flight replay; no persisted duplicate mutable route model.
- Extend `reachUndone(originalEventID:)` to validated activation/rejoin groups.
  Persist compensation and restored context atomically through `FlightRouteTransaction`.
  Full original group remains historical; replay suppresses the whole group’s
  effects coherently, including automatic/final-arrival companions.
- Introduce recording schema **5** only for boundary Undo. Preserve reads 1–4;
  reject boundary Undo under older schemas. Promote manifest before new semantics
  enter journal; interrupted promotion with old journal remains readable. Both
  stores keep schema monotonic across later re-report/route writes; no downgrade to 4.
- Validate historical contexts at their sequence’s legitimate leg identities,
  including replacement checklists before a later departure Undo. Restore final
  valid context; final active leg still requires its real captured checklist.
  Include Undo in draft/disarm sequence fencing so old AP-09/AP-12 work cannot win.
- Failure before commit leaves prior state; uncertain commit retains original
  IDs/timing and blocks incompatible changes until reconciled. Retry publishes
  once. Expiry cannot discard reconciliation of an already admitted uncertain
  Undo, and never permits a new late Undo. Guard Flight/generation after awaits;
  view dismissal/cancellation cannot lose a possible durable result.

The shared projection is introduced with this working Undo behavior and its tests;
no standalone schema-only/prefactoring ticket is proposed. Export v2 is separate.

## Visual contract · design-ticket enrichment

| State/region | Exact approved target | Reuse / comparison rule |
| --- | --- | --- |
| Bounded notice over current Cockpit | [C05 19:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=19-24), [ordinary notice 199:442](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=199-442) | Existing `ProgressionNoticeBanner`, ordinary countdown and independent disclosures; no replacement cockpit or extra status card. |
| Restored departure/rejoin | [D02 8:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=8-24), [C04 17:114](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=17-114) | Restore pre-report identity, map context and continuous timer. Manual Ready follows [C02 14:115](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=14-115). Existing pencil lifecycle; no draft editing after activation. |
| Expiry, failure/retry, recovery and secondary layouts | [approved reuse rules 23:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24) | Current native failure feedback and recovery choices, existing phone sheets/iPad panels and horizontal disclosures. No old yellow error panel or Start Now review. |

All images/rules were inspected and approved during planning; [retained renders
and hashes](../design-coverage.md) record provenance. This slice owns notice and
restoration regions, not the palette/preview work in #211. Compare affected
regions; do not claim an unchanged region’s complete pixel parity from a screenshot.

Use synthetic A→B→C→D→E with C→X→D (087°/03:20 and 04:10), plus partway
departure/rejoin and final rejoin. Capture prior identified/unidentified target,
heading/ETA revisions, noted/open checklist and panned/focused map. Exercise both
progression policies, strict 19.999s/20s and background expiry using injected clocks.
At Manual Ready, undo before Start leg; after Start leg offer is invalidated.

Primary iPad portrait 834×1194, secondary iPad landscape 1194×834 and iPhone Pro
portrait 402×874. Preserve current fonts, 44pt touch actions, supported text
scaling/wrapping, label contrast, disclosure reachability, resizing and Reduce
Motion. Screen-reader-only and maximum-small-iPhone-text gates/iPhone landscape
remain excluded. Values/routes are synthetic, not defaults.

## Acceptance and verification

- [ ] **AC1** Durable scheduled departure/rejoin create correct ordinary Undo offer and no extra window after late acknowledgement; original/report/Undo IDs are stable and linked. FT-06/07.
- [ ] **AC2** Undo restores complete pre-report Flight/context/map and continuous start time under automatic, Manual Ready, interior/waypoint/final rejoin; successor effects disappear together. FT-06 plus timed interaction evidence.
- [ ] **AC3** Passive/rejected actions preserve the offer; later successful flight action, exact expiry/background or restart behave as specified. FT-07.
- [ ] **AC4** Failure before install, durable-write/lost-acknowledgement and reconciliation failure preserve safe state, same-ID idempotence and fencing; no publication into another Flight/generation. FT-08.
- [ ] **AC5** Disk reopen reproduces committed Undo; re-report same boundary, draft recovery and staged disarm interleavings preserve authority and historical checklist validity. No fresh transient offer. FT-09.
- [ ] **AC6** Schemas 1–4 remain supported; boundary Undo below schema5 is rejected; interrupted promotion is valid and later route writes never downgrade. Invalid/stale/partial/duplicate-conflicting groups fail closed. FT-15.
- [ ] **AC7** Cited notice/restored regions and supported device interactions pass rendered comparisons and explicit owner visual approval; prior regular reach Undo and legacy Start Now recovery regressions remain intact. FT-17.
- [ ] **AC8** Shared journal interpretation and delivered schema/Undo behavior are documented with criterion → evidence mapping before closure after merge.

Use Swift Testing through feature, engine/coordinator, disk/in-memory store and
recovery seams, deterministic clocks/suspension gates, plus XCUIAutomation timed
flows and screenshots. Run affected suites and Xcode `BuildProject`, simulator
comparisons and `git diff --check` during authorized implementation. No tests,
build or simulator command is authorized by this planning document itself.

**Blockers:** existing #208 is closed; no new open prerequisite. Independent of
#211’s visual-map changes. The proposed Debrief/export child tickets depend on
this slice’s journal contract and schema5 fixtures.

**Exclusions:** Start Now entry, unlimited/restarted Undo, arbitrary history edit,
second independent activation, new estimate controls, diagnostic format/replay UI.
**Delivery docs:** update canonical Undo/recovery/format contracts and acceptance
ledger. Visual/mixed criteria need John’s explicit approval; objective checks need
concrete passing evidence.
