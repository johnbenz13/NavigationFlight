# Compact Undo — design review

John approved the [Iteration 11 iPad direction](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=268-3)
on 2026-11-30 with “approve” and the **Iteration 12 expanded visual design** with
“Approved”. The paired baseline is published and John subsequently authorized
implementation, verification, commit, push and a PR. Human rendered acceptance and
merge remain separate.

Behavior is defined in [COMPACT-UNDO_SPEC.md](../../features/COMPACT-UNDO_SPEC.md).
The [Figma review index](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=282-902)
records the iteration, source, transitions, preserved errors and review boundaries.
The app baseline is `ea3e91a384da1f59a7168aae56cd465eb2c4adc0`.

## Screens

| Screen | Figma | Retained preview |
| --- | --- | --- |
| iPad portrait cockpit, primary | [276:2](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=276-2) | Approved direction retained as [Iteration 11](iteration-11-ipad-portrait.png) |
| iPhone 16 Pro portrait cockpit | [276:110](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=276-110) | [Preview](iteration-12-iphone-portrait.png) |
| iPad landscape cockpit | [276:594](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=276-594) | [Preview](iteration-12-ipad-landscape.png) |
| iPad Settings | [277:347](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=277-347) | [Preview](iteration-12-settings-ipad.png) |
| iPad duration selector | [277:568](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=277-568) | [Preview](iteration-12-selector-ipad.png) |
| iPhone Settings | [277:779](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=277-779) | [Preview](iteration-12-settings-iphone.png) |
| iPhone duration selector, default 5s | [277:995](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=277-995) | [Preview](iteration-12-selector-iphone.png) |
| Save failure, previous 5s retained | [277:1209](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=277-1209) | [Scroll-content reference](iteration-12-settings-failure.png) |
| None selected | [277:1475](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=277-1475) | Same selector structure; checkmark moves to None |
| 10 seconds selected | [278:623](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=278-623) | Same selector structure; checkmark moves to 10 seconds |
| 20 seconds selected | [278:722](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=278-722) | Same selector structure; checkmark moves to 20 seconds |
| Landscape Settings | [278:821](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=278-821) | Native layout adaptation |
| Landscape selector | [278:909](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=278-909) | [Preview](iteration-12-selector-landscape.png) |
| Fourteen-state matrix | [279:895](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=279-895) | [Preview](iteration-12-state-matrix.png) |

The tall save-failure frame exposes scroll content. It does not introduce a new
phone viewport; the reference iPhone remains 402 × 874 points. Other Settings
values, chart content and route names are contextual examples.

## Coverage against the behavior spec

| Invariants | Coverage | Evidence and limits |
| --- | --- | --- |
| 1 | Settings destination, four choices, default | Settings and selector frames, including all selected variants |
| 2 | Immediate save, future-action boundary, existing deadline preserved | Selector footer and Figma review transitions; failure frame retains 5s after attempted 20s |
| 3 | None | Selected-None frame and matrix None state; reporting remains immediate |
| 4 | Waypoint/IP/final and route departure/rejoin eligibility | Matrix reach, IP, manual and final states; shared scope annotated in review index |
| 5 | Full response time after successful save | Matrix new-reach and saving states; timing remains a runtime verification requirement |
| 6 | Stable header opposite Recording, 44pt target | All three cockpit frames; 140 × 32 visual within 140 × 44 target; portrait scan anchor remains 46pt from console top |
| 7 | Remove success banner; preserve errors | All cockpit frames have clear maps; review index identifies unchanged navigation and boundary-Undo alerts |
| 8 | Amber, one background pulse, Reduce Motion | Matrix and motion annotation; static designs do not demonstrate animation |
| 9 | 20s/1s, expiry, underlying Ready/Complete labels | Fourteen-state matrix; fixed width and no 0s/expiration message |
| 10 | Atomic restoration, successor removal, passive preservation, invalidation | Matrix restored, manual, IP and invalidated states plus review transitions; closing an IP callout must preserve the control and command per included #160 |
| 11 | Background/screen transitions, no durable Undo | Review index: remaining time or expired label on return; process relaunch does not restore offer |
| 12 | Report/Undo/save failures | Settings failure frame plus preserved platform-alert copy and actions in review index |

## Design checks and remaining gates

- Editable Figma frames reuse SF Pro, native library controls, existing instrument
  and disclosure instances, and semantic color bindings. Only the discrete chart
  is raster content; no complete-screen raster is used as editable UI.
- Default text size only. Primary iPad portrait, secondary iPad landscape and
  iPhone portrait are represented. iPhone landscape and Larger Text are excluded
  by the current repository baseline.
- Exported cockpit, Settings, selector and state-matrix compositions were
  inspected for placement, clipping and visual hierarchy. These are design
  exports, not simulator comparisons or proof of runtime behavior.
- Timing, persistence, background transitions, save/Undo recovery and motion need
  implementation tests and simulator checks; see the [verification ledger](../../verification/compact-undo/README.md).
- The [immutable approved spec](https://github.com/johnbenz13/NavigationFlight/blob/2acf4c3/docs/features/COMPACT-UNDO_SPEC.md) is published and linked from native Figma spec `282:902`.
  Historical behavior remains linked in Figma for source context.
- Complete visual approval: John, 2026-11-30, “Approved”. No app source changed;
  application builds and tests are outside this documentation/design checkpoint.
- [Issue #160](https://github.com/johnbenz13/NavigationFlight/issues/160) is included
  in this feature. It remains open until verification and merge; the eventual
  feature PR must contain **Closes #160**. Its original fixed duration and
  historical screen-reader gate are superseded by the approved feature and
  current repository scope.
