<!-- navigationflight:in-flight-route-amendment:RA-T08 -->

# Fly an Armed amendment using the normal Cockpit

Breakdown approved by John · 2026-11-29; publication explicitly requested.
Reconcile [#211](https://github.com/johnbenz13/NavigationFlight/issues/211), retaining
its RA-T08 identity. Product/design/technical agreement is approved;
implementation authorization remains separate.

## User story

As a pilot, I want to fly my Armed amendment using the normal Cockpit. Before I
arm it, I continue the regular Flight. Once Armed, Next leg automatically shows
the route I will actually fly. Reporting the departure makes the amended leg
current under my existing automatic/manual progression setting. I use the usual
heading, timer, checklist, Identify and Reach controls, then continue the original
route at rejoin. The map distinguishes the dashed bypass and solid teal amendment;
Assisted aids use my accepted values. Recovering the app preserves this state.

**Outcome:** the pilot previews and flies the accepted Armed route through the
existing Cockpit, with consistent geometry and captured Manual/Assisted aids.

**Requirements:** FA-01–FA-05, FA-07, FA-08 exclusion, FA-10–FA-11.
**Authority:** [approved product](https://github.com/johnbenz13/NavigationFlight/blob/46de2ac82d85a04efababed1f82253546667eac5/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md)
· [approved technical agreement](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md)
· [approved design/reuse contract](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24).

## Scope and existing delivery

Add the missing pending first-replacement successor and approved map styling;
verify regular replacement-leg execution and recovered Assisted behavior. Preserve
delivered activation/rejoin and retained timing/cue machinery. Preparation inputs,
fallback, override provenance and estimate calculations are already delivered by
[#232](https://github.com/johnbenz13/NavigationFlight/issues/232) under closed
#224. Keep that fulfillment trace; do not rebuild preparation or claim its past
visual acceptance from this new ticket.

- Unarmed preparation never changes route, timing, preview or flight controls.
- For A→B→C→D→E with Armed C→X→D: A→B previews B→C; B→C previews C→X;
  C→X previews X→D; X→D previews retained D→E. Disarm restores the original
  successor. Preview/map focus does not start timing, activate or advance.
- Scheduled departure uses ordinary Identify/Reach; automatic starts replacement
  timing at report time, Manual waits for Start leg. Checklist captures at actual
  start. Preserve regular revisions, cues, Frequency Plan and Previous/Next leg.
- Map replacement legs are solid teal, active uses existing emphasis; retained
  original uses ordinary styling and bypassed original is grey dashed. Keep
  Departure point/Rejoin point labels legible without adding a status card.
- Assisted marks follow accepted duration; the existing drift toggle hides only
  drift. Manual has neither aid, including after Check. Recovery restores captured
  mode/values/provenance; no estimate recalculation from current Settings.
- Position Check uses current shortened/replacement/retained geometry. GPS never
  reports a boundary. Notes remain in pencil → accepted leg inspection.

## Interface contract and inspected context

Source inspected at `064f3bc1816467d2106aafda7681c2d0c236db2d` (source unchanged
in the linked approval commits): `Flight.swift`, `RetainedRouteSegment.swift`,
`CockpitPresentationAdapter.swift`, `CockpitOperationalCueProjector.swift`,
`AviationMapPresentation.swift`, `RouteAmendmentMapOverlay.swift`,
`OfflineAviationMapView.swift`, `CockpitFeatureState.swift` and `CockpitView.swift`.

Proposed `OperationalLegSuccessor` is a pure Domain/Flight projection returning a
stable source/replacement reference and operational index. Both cockpit and map
adapters consume it. No persisted duplicate route and no separate preview mode.
Keep Flight as state owner. Existing accepted-value and retained-plan projections
resolve the reference; do not duplicate progression logic in views.

Represent route role separately from active/preview state in map data/rendering.
Avoid generic active/preview layers overpainting replacement teal or adding dashes.
Preserve camera ownership through inspection/pan/zoom/style reload/recovery.
No new schema, setting, persistence event or actor is required for this slice.

## Visual contract · design-ticket enrichment

Rendered targets and source patterns were retrieved/inspected during planning on
2026-11-29 and approved by John. [Retained images, exact references and hashes](../design-coverage.md)
are provenance; runtime comparison still must run during implementation.

| Affected state/region | Exact approved target | Reuse / comparison rule |
| --- | --- | --- |
| Armed and closed disclosures | [D02 8:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=8-24) | Existing grey pencil/play, no extra Armed card. Checklist · Noted aligns with Next leg in existing horizontal strip. |
| Next leg expanded | [C01 14:25](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=14-25) | Reuse `NextLegPreparationCard` layout, copy, spacing and controls. Change data only; no extra automatic-start paragraph or indicator. |
| Manual Ready / active / identified / retained | [C02 14:115](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=14-115), [C03 17:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=17-24), [C04 17:114](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=17-114), [C05 map 19:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=19-24) | Current instruments/actions and AP-12 pencil lifecycle; map roles and data states only. C05 Undo notice belongs to #210. |
| Assisted drift on/off | [C08 22:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=22-24), [C09 22:137](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=22-137) | Current aid geometry/visibility rules, accepted-duration marks. Thin reference drift dashes are distinct from route geometry. Manual C03 has no aids. |
| Expanded checklist, previous leg, heading/ETA revision, accepted notes, native failures/recovery | [Approved reuse inventory 23:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24) | Preserve exact current components/patterns and existing optional-data/cancel behavior. Accepted baseline must not be falsely attributed to imported planning. |
| iPhone/iPad landscape disclosures | [phone 207:876](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=207-876), [landscape 207:961](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=207-961) | Current adaptive containers, horizontal disclosure scrolling, native sheets/popovers; preserve existing fonts and controls. |

Reproduce with synthetic A→B→C→D→E, accepted C→X heading 087°/03:20 and X→D
04:10, optional altitude/frequency/notes populated then absent. Add departure at
0.4 of B→C, interior D-leg rejoin, same-leg shortcut and final rejoin variants.
Use fixed leg/stop IDs and injected clocks, both progression policies, both entry
modes, edited Assisted duration and drift on/off. Values/coordinates are fixtures,
not application defaults. No real aircraft location is required.

Primary iPad Pro 11-inch portrait 834×1194; secondary iPad landscape 1194×834 and
iPhone Pro portrait 402×874. Supported text sizes, long names/services/notes,
keyboard avoidance, contrast, touch usability, resizing and Reduce Motion apply.
Preserve map fit/follow/focus controls. iPhone landscape, maximum accessibility
text on small iPhones and new screen-reader gates remain excluded.

## Acceptance and verification

- [ ] **AC1** Both adapters return the same operational successor ID/endpoints and accepted values across prefix, departure, replacement, retained and final states; no successor after completion. FT-01/02.
- [ ] **AC2** Preview open/close/focus/disarm and unarmed draft states preserve timer/Flight/journal; disarm restores original preview. FT-01/02.
- [ ] **AC3** Scheduled automatic/manual departure, normal replacement controls and rejoin preserve timing, targets/cues, checklist start capture, accepted inspection and no bypass outcomes. Disk-recovered values match committed values. FT-03/04/05/09.
- [ ] **AC4** Manual after Check and recovered Assisted with both drift settings obey captured mode/accepted values; marks remain with drift off and no aids attach to bypassed route. FT-10.
- [ ] **AC5** Map colors/patterns/labels and active emphasis match the cited regions across Armed/active/identified/rejoined/preview/recovery; no duplicate overpaint or camera takeover. FT-11 plus exact-node simulator evidence and explicit owner visual approval.
- [ ] **AC6** Synthetic Position Check uses operational endpoints; location updates never Identify/Reach/activate/rejoin. Relevant #220 geometry/Reduce Motion/resizing checks are evidenced without silently closing unrelated #220 items. FT-12/17.
- [ ] **AC7** Existing ordinary flight/preparation regressions pass; documentation records delivered successor and role contracts with evidence mapped to every criterion.

Add focused Swift Testing tests through both presentation adapters, Flight/feature,
map symbology/style and Position Check seams; reuse existing scheduled/rejoin
recovery fixtures. Add XCUIAutomation for preview and normal controls. Build with
Xcode `BuildProject`, run affected suites, inspect all changed interactions on
supported devices/orientations and run `git diff --check` during separately
authorized implementation. This planning ticket itself runs none of those checks.

**Blockers:** #207 and #232 are closed; no new open prerequisite. Can proceed
independently of #210: this slice owns map roles; #210 owns the Undo notice and
restoration behavior. Neither claims the other's full-frame delivery.

**Exclusions:** preparation redesign/reimplementation, new Start now UI, successive
activated amendments (#255), boundary Undo/schema5 (#210), Debrief/export (#212
children), planned-wind selector, flight ruler and timed amendment IPs. Keep domain
planned-wind compatibility tests without adding a selector.

**Delivery docs:** update canonical amendment technical/design delivery sections,
record scope fulfilled from original #211, and map acceptance evidence before
closure after merge. Objective checks may be checked after evidence passes;
visual/mixed criteria need John’s explicit approval.
