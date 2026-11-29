# In-flight route amendment · Delivery plan

Approved by John and published · 2026-11-22

John approved the product, detailed Figma design, and technical architecture. He subsequently approved deferring the planned-wind selector and the choice to keep a scheduled amendment pending or cancel it and record an explicit original-destination reach. Confirming a scheduled mid-leg departure now shortens the original leg and retargets its normal controls. The existing pencil is the management entry while pending, with a transient iPad popover or iPhone sheet and no extra console row. John approved the revised frames and nine-ticket breakdown on 2026-11-22.

[Product spec](IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md) · [Technical design](../technical/IN-FLIGHT-ROUTE-AMENDMENT-TECHNICAL-DESIGN.md) · [Approved Figma coverage and dialog link](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=17-254)

## Flying amendments continuation · approved breakdown · 2026-11-29

John approved the current product/design paired baseline at `46de2ac` and the
technical agreement at `e0bd553`, including recording schema5 and diagnostic v2.
The [four-slice enriched breakdown](../reconciliations/2026-11-29-flying-amendments/proposed/tasks/README.md)
was **explicitly approved by John**, with a request to publish to GitHub.
It reconciles #211/#210 and retains #212 as the
tracking parent for two focused Debrief/diagnostic children. #211/#210 can proceed
independently; both evidence children depend on #210’s journal interpretation.

The original ticket history below remains intact. Current approved product and
technical supersessions govern conflicting Start Now UI, repeated-amendment and
visual language. Closed #224 remains preparation delivery; repeated amendments
remain deferred to #255. The current proposal preserves original #212 requirements
by explicit child delegation rather than dropping them. GitHub publication is
complete: [#211](https://github.com/johnbenz13/NavigationFlight/issues/211),
[#210](https://github.com/johnbenz13/NavigationFlight/issues/210),
[#256](https://github.com/johnbenz13/NavigationFlight/issues/256) and
[#257](https://github.com/johnbenz13/NavigationFlight/issues/257). Exact bodies,
labels and native relationships were read back and verified. Application
implementation, tests, build and simulator work remain separately authorized.

## Implementation tickets

| Planning ticket | Outcome | GitHub blockers | GitHub issue |
| --- | --- | --- | --- |
| [RA-T01](route-amendment-tickets/RA-T01-plot-and-pause.md) | Plot, edit, and pause a route amendment draft | None | [#204](https://github.com/johnbenz13/NavigationFlight/issues/204) |
| [RA-T02](route-amendment-tickets/RA-T02-manual-review-and-check.md) | Enter and check Manual amendment leg values | [#204](https://github.com/johnbenz13/NavigationFlight/issues/204) | [#205](https://github.com/johnbenz13/NavigationFlight/issues/205) |
| [RA-T03](route-amendment-tickets/RA-T03-schedule-and-recover.md) | Confirm a future amendment and restore it with the Flight | [#205](https://github.com/johnbenz13/NavigationFlight/issues/205) | [#206](https://github.com/johnbenz13/NavigationFlight/issues/206) |
| [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md) | Start the amendment and fly its replacement legs | [#206](https://github.com/johnbenz13/NavigationFlight/issues/206) | [#207](https://github.com/johnbenz13/NavigationFlight/issues/207) |
| [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md) | Rejoin the retained route with rebased timing and cues | [#207](https://github.com/johnbenz13/NavigationFlight/issues/207) | [#208](https://github.com/johnbenz13/NavigationFlight/issues/208) |
| [RA-T06](route-amendment-tickets/RA-T06-manage-and-missed-departure.md) | Replace or cancel a pending amendment and resolve a missed departure | [#206](https://github.com/johnbenz13/NavigationFlight/issues/206) | [#209](https://github.com/johnbenz13/NavigationFlight/issues/209) |
| [RA-T07](route-amendment-tickets/RA-T07-undo-route-transitions.md) | Undo a departure or rejoin with the previous timer and route intact | [#208](https://github.com/johnbenz13/NavigationFlight/issues/208) | [#210](https://github.com/johnbenz13/NavigationFlight/issues/210) |
| [RA-T08](route-amendment-tickets/RA-T08-assisted-estimates-and-aids.md) | Review and fly an amendment with Assisted estimates and map aids | [#207](https://github.com/johnbenz13/NavigationFlight/issues/207) | [#211](https://github.com/johnbenz13/NavigationFlight/issues/211) |
| [RA-T09](route-amendment-tickets/RA-T09-debrief-and-export.md) | Review the amendment in Flight History and diagnostic evidence | [#209](https://github.com/johnbenz13/NavigationFlight/issues/209), [#210](https://github.com/johnbenz13/NavigationFlight/issues/210) | [#212](https://github.com/johnbenz13/NavigationFlight/issues/212) |

Each ticket delivers an independently reviewable behavior through the necessary app layers. The slices land through the route-amendment integration branch. Draft-only, pending-only, and departure-only checkpoints are demonstrable with disposable fixtures before the feature as a whole is ready to release. Review the full flow, including durable recovery, rejoin and Undo, before making it available in a release. Normal flights stay regression-tested at each checkpoint.

GitHub destination is `johnbenz13/NavigationFlight`. A read-only search of existing issue titles for route amendment, reroute, and unplanned leg found no existing parent or duplicate. The nine issues were published in dependency order with nine native blocking relationships. GitHub issue bodies and prerequisites were read back after publication. The issues link to the [approved planning revision](https://github.com/johnbenz13/NavigationFlight/tree/047ff3d0b57f035926829009a1cfba17aaf4fc73).

## Coverage and verification

| Requirement | Planning tickets | Design entry point | Verification |
| --- | --- | --- | --- |
| RA-01 | [RA-T01](route-amendment-tickets/RA-T01-plot-and-pause.md) | [Pencil and mode entry](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=10-92) | T01, T10 |
| RA-02 | [RA-T01](route-amendment-tickets/RA-T01-plot-and-pause.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md) | [Plot anchors and points](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=12-222) | T01, T02 |
| RA-03 | [RA-T02](route-amendment-tickets/RA-T02-manual-review-and-check.md), [RA-T08](route-amendment-tickets/RA-T08-assisted-estimates-and-aids.md) | [Manual and Assisted values](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=6-34) | T03 |
| RA-04 | [RA-T01](route-amendment-tickets/RA-T01-plot-and-pause.md), [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md) | [Bypassed route and correction](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-114) | T02, T04 |
| RA-05 | [RA-T03](route-amendment-tickets/RA-T03-schedule-and-recover.md), [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md), [RA-T06](route-amendment-tickets/RA-T06-manage-and-missed-departure.md) | [Confirm, activate, and follow](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-1236) | T04, T06 |
| RA-06 | [RA-T02](route-amendment-tickets/RA-T02-manual-review-and-check.md), [RA-T08](route-amendment-tickets/RA-T08-assisted-estimates-and-aids.md) | [Per-mode map aids](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-924) | T03, T10 |
| RA-07 | [RA-T09](route-amendment-tickets/RA-T09-debrief-and-export.md) | Outside release | T10 scope check |
| RA-08 | [RA-T03](route-amendment-tickets/RA-T03-schedule-and-recover.md), [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md), [RA-T07](route-amendment-tickets/RA-T07-undo-route-transitions.md) | [Shared boundaries and operational Cockpit](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-2) | T04, T08 |
| RA-09 | [RA-T02](route-amendment-tickets/RA-T02-manual-review-and-check.md), [RA-T08](route-amendment-tickets/RA-T08-assisted-estimates-and-aids.md) | [Default and captured preference](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-230) | T03 |
| RA-10 | [RA-T02](route-amendment-tickets/RA-T02-manual-review-and-check.md), [RA-T08](route-amendment-tickets/RA-T08-assisted-estimates-and-aids.md) | [Required values and fallback](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-1068) | T03 |
| RA-11 | [RA-T02](route-amendment-tickets/RA-T02-manual-review-and-check.md) | [Optional cues and visual notes](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-485) | T05 |
| RA-12 | [RA-T03](route-amendment-tickets/RA-T03-schedule-and-recover.md), [RA-T06](route-amendment-tickets/RA-T06-manage-and-missed-departure.md) | [Manage pending and further amendments](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=26-266) | T02, T07 |
| RA-13 | [RA-T01](route-amendment-tickets/RA-T01-plot-and-pause.md), [RA-T03](route-amendment-tickets/RA-T03-schedule-and-recover.md), [RA-T06](route-amendment-tickets/RA-T06-manage-and-missed-departure.md), [RA-T07](route-amendment-tickets/RA-T07-undo-route-transitions.md) | [Draft lifetime and stale/recovered state](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-258) | T01, T02, T07 |
| RA-14 | [RA-T02](route-amendment-tickets/RA-T02-manual-review-and-check.md), [RA-T08](route-amendment-tickets/RA-T08-assisted-estimates-and-aids.md) | [Estimate inputs, provenance and map marks](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-659) | T03 |
| RA-15 | [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md) | [Retained interval and timing](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-664) | T04, T05 |
| RA-16 | [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md) | [Altitude and radio cue continuity](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-664) | T05 |
| RA-17 | [RA-T07](route-amendment-tickets/RA-T07-undo-route-transitions.md), [RA-T09](route-amendment-tickets/RA-T09-debrief-and-export.md) | [Amendment Undo](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-484) | T08 |
| RA-18 | [RA-T03](route-amendment-tickets/RA-T03-schedule-and-recover.md), [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md), [RA-T07](route-amendment-tickets/RA-T07-undo-route-transitions.md), [RA-T09](route-amendment-tickets/RA-T09-debrief-and-export.md) | [History and diagnostic evidence](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-423) | T07, T09 |
| RA-19 | [RA-T01](route-amendment-tickets/RA-T01-plot-and-pause.md), [RA-T06](route-amendment-tickets/RA-T06-manage-and-missed-departure.md) | [Edit and suspend drawing](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=7-94) | T01, T10 |
| RA-20 | [RA-T01](route-amendment-tickets/RA-T01-plot-and-pause.md), [RA-T06](route-amendment-tickets/RA-T06-manage-and-missed-departure.md) | [Anchor validation and ambiguity](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-114) | T02 |
| RA-21 | [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md), [RA-T07](route-amendment-tickets/RA-T07-undo-route-transitions.md) | [Regular Ready](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-3) · [Regular checklist](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=41-2) | T04, T05, T08 |
| RA-22 | [RA-T03](route-amendment-tickets/RA-T03-schedule-and-recover.md), [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md), [RA-T06](route-amendment-tickets/RA-T06-manage-and-missed-departure.md), [RA-T07](route-amendment-tickets/RA-T07-undo-route-transitions.md), [RA-T08](route-amendment-tickets/RA-T08-assisted-estimates-and-aids.md), [RA-T09](route-amendment-tickets/RA-T09-debrief-and-export.md) | [Durability and failure handling](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=14-751) | T06, T07 |
| RA-23 | [RA-T06](route-amendment-tickets/RA-T06-manage-and-missed-departure.md), [RA-T09](route-amendment-tickets/RA-T09-debrief-and-export.md) | [Explicit original-destination report](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=23-384) | T11 |
| RA-24 | [RA-T04](route-amendment-tickets/RA-T04-depart-and-fly.md), [RA-T05](route-amendment-tickets/RA-T05-rejoin-and-rebase.md), [RA-T07](route-amendment-tickets/RA-T07-undo-route-transitions.md), [RA-T08](route-amendment-tickets/RA-T08-assisted-estimates-and-aids.md) | [Ready](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-3) · [Active](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-6) · [Destination Identified](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-9) | T04, T05, T08, T10 |

Ticket-specific frames and approved reused patterns are listed within each draft. Verification groups T01–T11 are defined in the technical design. The worktree baseline is `258a42cd060195a24086908fecee9bb44312ff30`. All nine issues are published. Implementation remains a separate decision.

## Scope exclusions
 The flight ruler, planned-wind selector, timed identification points on amendment legs, eraser, and iPhone landscape remain outside this release.
