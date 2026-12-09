# Position Check map context — design review

Status: Iteration 05 visual design approved by John in conversation on 2026-12-09
("I approve"), covering these expanded feature states and device adaptations.
The approval boundary below remains binding. The technical approach is approved by John, 2026-12-09;
implementation is not authorized by this design approval.

Contract: [approved product and decisions](POSITION-CHECK-MAP-CONTEXT_PLAN.md).
Reuse its validation scope: default text size, iPad Pro 11-inch portrait and
landscape, iPhone 16 Pro portrait, relevant cockpit usability and Reduce Motion.
No Larger Text, new screen-reader audit or iPhone-landscape scope is introduced.

## Approval boundary

Review only Position Check’s control, aircraft/neutral marker, uncertainty,
recovery guidance and feature-specific interaction. All other console controls,
the chart and surrounding map UI are excluded from this approval. Preserve the
current application’s surrounding design and navigation behavior. Device excerpts
deliberately omit neighboring console controls; their blank strips are contextual
placeholders, not proposed cockpit UI.

The approved Iteration 04 plane is reused as an editable component. The Rejoin
Active Leg card retains its hierarchy and sample values; its small heading now
uses the current Swift implementation’s darker orange for legibility. Ready text
also uses a darker green. These feature-only refinements are part of this review.

## Review entry points

| Sheet | Exact Figma target | Retained preview |
| --- | --- | --- |
| Camera and restoration diagrams | [05A · 76:14](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-14) | [Camera](assets/position-check-map-context/camera-05.png) |
| Hold, acquisition, countdown and failure controls | [05B · 77:24](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-24) | [Controls](assets/position-check-map-context/controls-05.png) |
| Recovery and marker outcomes | [05C · 78:48](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=78-48) | [Recovery](assets/position-check-map-context/recovery-05.png) |
| Device adaptations | [05D · 79:79](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-79) | Individual previews below |

Camera diagrams are behavioral illustrations, not geospatial or camera-test
evidence. The device excerpts show actual-size feature elements against contextual
chart imagery; map heights/crops do not prescribe new cockpit geometry.

![Camera transitions and restoration](assets/position-check-map-context/camera-05.png)

## Requirement and state coverage

| Contract | Design target or explicit treatment |
| --- | --- |
| PCMC-01: capture/restore original context | [Original A · 76:19](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-19) and [restored A · 76:85](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-85); focus, callout and camera ownership retained by written rule |
| PCMC-02: GPS cleanup, unrelated navigation preserved | Restored A plus [unusable fix · 78:134](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=78-134); timer/heading/ETA/progression preservation is a nonvisual invariant |
| PCMC-03: visible aircraft, unchanged camera | [On track · 76:28](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-28), [off-leg visible · 76:42](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-42) and approved Iteration 04 pair |
| PCMC-04: minimum zoom-out, fixed center/bearing/pitch | [Offscreen B · 76:57](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-57); framing prioritizes full marker, not recovery endpoint/whole accuracy area |
| PCMC-05: fresh fixes | Sheet 05A’s fresh-fix rule: further zoom-out only before manual input; never auto zoom-in |
| PCMC-06: manual camera ownership | [Manual C · 76:71](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-71) followed by original A, never temporary B or C |
| PCMC-07: 0.5s hold/restart | [Ready · 77:28](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-28), [holding · 77:37](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-37), [active · 77:67](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-67), [restart · 77:76](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-76); continuous hold accepts once, restart retains A/manual ownership |
| PCMC-08: signal/permission loss terminates | [Signal lost · 77:115](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-115), [permission lost · 77:124](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-124), restored A; no active countdown or automatic redisclosure |
| PCMC-09–10: schemes, plan and moving-GPS fixtures | No new product UI: developer launch configuration and deterministic sample relationships are technical-plan deliverables. On-track/visible-off-track/offscreen visual outcomes appear in 05A; drawings do not prove the over-1-km condition |
| PCMC-11: acquisition/cancellation/timeouts/readiness | [Readiness acquiring · 77:48](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-48), [request/cancel · 77:57](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-57), [timeout · 77:87](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-87), [unavailable/retry · 77:96](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-96), [permission · 77:106](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-106); preserve existing reason-specific explanations and authorization flow |
| PCMC-11: motion and device adaptation | 05A/05B motion notes and device targets below; timing remains elapsed-time based without requiring animation |
| PCMC-12: plane and unknown-course fallback | [Recovery available · 78:52](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=78-52), [on track · 78:77](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=78-77), [neutral marker · 78:92](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=78-92); no directional aircraft when GPS course is unusable |
| Existing guidance failure outcomes | [No sensible intercept · 78:104](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=78-104), [extreme displacement · 78:119](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=78-119); existing reason-specific messages, no invented course/time |

The permission sample depicts denied/restricted authorization. Before an initial
authorization decision, retain the existing **Allow Location** remedy and native
system permission prompt; this is an existing platform-owned pattern, not a
redesigned prompt. Guidance reasons remain those of the existing product contract.

## Exit and recovery transitions

| Trigger | Observable result |
| --- | --- |
| Tap to end or natural ten-second expiry | GPS layers disappear, original A returns, control reflects current readiness ([77:133](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=77-133)) |
| Usable GPS is lost | Restore A immediately; show GPS signal lost and Dismiss; no remaining active countdown |
| Location permission is lost | Restore A immediately; show permission-required remedy; returning authorization does not redisclose |
| Background/lock, cockpit dismissal or active flight/leg loss/change | End disclosure and remove GPS layers; restore captured map context in the owning cockpit lifecycle, without changing flight progression |
| Cancel acquisition or acquisition times out | No position ever appears; no disclosure camera change; return to undisclosed cockpit and retain retry behavior |
| Usable fix arrives during requested acquisition | Start exactly one ten-second disclosure; apply visible/offscreen camera rule to the captured pre-check view |
| Another deliberate hold during disclosure | Restart one window; retain original A and manual camera ownership; no stacked timers |

![Control and failure states](assets/position-check-map-context/controls-05.png)

![Recovery and marker outcomes](assets/position-check-map-context/recovery-05.png)

## Device adaptations

| Target | Exact node | Preview |
| --- | --- | --- |
| iPad Pro 11-inch portrait | [79:83](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-83) | [Portrait](assets/position-check-map-context/ipad-portrait-05.png) |
| iPad Pro 11-inch landscape | [79:108](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-108) | [Landscape](assets/position-check-map-context/ipad-landscape-05.png) |
| iPhone 16 Pro portrait | [79:133](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=79-133) | [Phone](assets/position-check-map-context/iphone-portrait-05.png) |

Feature excerpts retain a 284-point recovery card and 40-point aircraft asset.
Actual adaptive control width and neighboring actions remain governed by current
CockpitView. Guidance insets follow its regular 20/80 and compact 12/58-point
leading/top rules. These references approve neither new fixed map heights nor a
new console layout. Occlusion-aware visibility must account for actual runtime
feature card, chart chrome and cockpit bounds.

## Validation and remaining gates

Inspected the four composed Figma sheets and the three device exports. Corrected
acquisition state color and small-text contrast, then inspected affected output.
All newly authored text uses SF Pro; controls/marker/recovery examples reuse local
components. Only contextual chart backgrounds are raster content; UI and aircraft
remain editable. The [state ledger](assets/position-check-map-context/figma-state-05.json)
retains node IDs and structural counts for continuation.
The six [export records](assets/position-check-map-context/exports-05.json) retain
PNG dimensions and SHA-256 hashes. Local links, PNG/JSON validity and staged/
unstaged `git diff --check` passed. No changes were committed or pushed.
These are the reviewed candidate exports subsequently approved by John; Figma
sheet names/captions now record approval. The feature visuals were not changed
when that approval metadata was added.

Final control small-text contrast on white: ready green 5.64:1, acquiring blue
5.15:1, failure red 4.74:1, active/dark orange 6.26:1. The recovery heading uses
that same dark orange. This palette calculation does not establish live chart
legibility or complete application contrast compliance.

No application tests, builds or simulator sessions ran: this is design planning.
Runtime camera equality, hold boundaries, GPS movement, chart occlusion, fixtures,
permission/lifecycle behavior, actual adaptive layout and Reduce Motion remain
implementation verification work. The fixtures and dedicated schemes do not
exist yet. This review does not complete #148 or change its tracker state.

John approved this expanded feature design on 2026-12-09. A published product-spec
permalink is still pending commit/push
authorization; no shared paired baseline is claimed finalized. Preserve the
already approved product decisions and main-screen direction independently.
