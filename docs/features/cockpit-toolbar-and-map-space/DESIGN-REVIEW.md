# Cockpit toolbar and map space · Remaining design review

Status: reviewed design set approved by John, 2026-12-11: “Ok, so I approve all
the figma I've reviewed”. Includes the linked current state set and amendment-only
Route input immediately after Discard, before Arm. Earlier rejected phone designs
remain superseded. References to candidates below describe the review iteration.
[Product plan and scope](../COCKPIT-TOOLBAR-AND-MAP-SPACE_PLAN.md).

[Open the Figma review index](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=350-1996).
The exact frame links below identify the review candidates. Old phone iterations
03–05 are superseded; do not implement them.

## Approved starting point

- [B02 iPad portrait](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=309-135):
  route in console header, red Recording disclosure, blue aligned Frequency Plan.
- [B06 iPhone expanded](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=322-859):
  original body spacing, typography, column alignment, frequency and action styles.
- Shared unchanged phone console body: component `322:675`.
  Map-choice component set: `343:1889`; chart-row component: `336:229`.
  The latter two reuse inspected app styling and remain part of this review.

## Device and state coverage

All candidates use default system text size. iPhone landscape, Larger Text and
new screen-reader audits are excluded by the recorded repository decisions.

| Requirements | State or region | Exact candidate |
| --- | --- | --- |
| CT-01/02/06/07/12/14 | iPhone Active collapsed; timer/report/expand only | [331:886](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-886) |
| CT-01/02/05/06/14 | iPhone before-first-start Ready expanded | [331:978](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-978) |
| CT-06/07/12 | iPhone Ready collapsed; timer/Start leg/expand | [331:1148](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1148) |
| CT-02/12/14 | Long Hebrew endpoints within existing header | [331:1264](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1264) |
| CT-03 | Toolbar hidden; empty-map tap reveals existing visible toolbar | [331:1346](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=331-1346) |
| CT-12/13/14 | iPad landscape candidate; original side-rail presentation retained | [314:297](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=314-297) |
| CT-04/07/11 | Combined map choices and Drift lines | [334:64](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=334-64) |
| CT-04 | Bundled-only map, conditional Open Downloads shortcut | [345:1856](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=345-1856) |
| CT-08 | Before first Start leg: departure-or-circuit defaults | [337:234](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-234) |
| CT-08 | After navigation starts: arrival-or-circuit defaults | [337:348](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-348) |
| CT-08/09 | Explicit selection replaces all defaults | [337:469](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-469) |
| CT-10 | No matching defaults; choose charts | [337:576](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-576) |
| CT-10 | Explicit selected chart unavailable; retained, Retry/choose | [337:664](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-664) |
| CT-08/10 | Circuit absent; available procedures remain | [337:777](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=337-777) |
| CT-09 | Draft selection, Save and Cancel | [338:1025](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1025) |
| CT-08/09 | Empty draft saves phase defaults | [338:1148](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1148) |
| CT-09/10 | Save failure retains draft and prior committed selection | [338:1271](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1271) |
| CT-09 | Browse any aerodrome within same draft | [338:1398](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1398) |
| CT-09/10 | Catalog failure; Retry/Cancel, Save disabled | [338:1658](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1658) |
| CT-09/11 | New review section before loading | [338:1755](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1755) |
| CT-09/11 | Same section during Flight | [338:1760](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=338-1760) |
| CT-03 | Settings default Always visible | [339:1716](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1716) |
| CT-03 | Settings Show on map tap | [339:1727](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1727) |
| CT-03 | Preference save failure retains previous value, Retry | [339:1738](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1738) |
| CT-03/14 | Focused Settings entry, existing card styling | [339:1751](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1751) |
| CT-05 | Route input beside existing amendment actions | [339:1758](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=339-1758) |
| CT-04/13 | iPad map panel, Drift lines on/off | [341:1534](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-1534), [341:1745](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-1745) |
| CT-08/09/13 | iPad arrival-default and selected-only lists | [341:1943](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-1943), [341:2117](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=341-2117) |
| CT-09/13 | iPad chart draft | [345:1972](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=345-1972) |

## Detailed flow proposed for approval

1. Open Flight charts from its dedicated toolbar button.
2. Show saved charts only, or the current phase defaults if no selection exists.
3. Open Choose cockpit charts. Edit a draft with endpoint charts first.
   Browse all aerodromes continues the same draft; entering an aerodrome uses the
   same selectable chart-row pattern. No keyboard input is required.
4. Save commits and returns to the chart window. Cancel abandons draft changes.
   Clear then Save restores phase defaults. Failures retain draft and old committed
   selection for Retry. Opening a chart retains existing PDF viewer behavior.
5. The Flight Plan review's new section opens the same chooser before loading or
   during a Flight; existing Load and Continue to cockpit actions remain unchanged.

Settings changes immediately save. The alternate toolbar mode reveals on an
empty-map tap, hides after four idle seconds and stays visible while a toolbar
panel is open. Waypoint taps preserve existing map behavior.

Expand/collapse changes only presentation. The primary action remains the existing
state-derived action: Start leg, report target/destination, or completed summary.
The depicted labels are examples; do not hardcode fixture values or Ready labels.
Phase defaults change only on the Flight's first Start leg and never interrupt
an already open PDF.

## Preserved patterns and explicit exclusions

| Region or behavior | Disposition and later verification |
| --- | --- |
| General Flight Plans tab/library/review | Preserve existing section navigation and Continue to cockpit behavior; no redirect introduced. Inspect current app behavior before removing old cockpit shortcut. |
| Review information card and Load/Continue actions | Unchanged. New section inserted between them; only focused new-region designs are proposed. |
| Native iPad sidebar, rotation and tab adaptation | Preserve system-owned behavior and selection/navigation state; approved existing app-navigation pattern is the reference. No custom sidebar proposed. Later runtime evidence required on both iPad orientations. |
| Map loading, fallback and selection failures | Preserve current NavigationMapNoticeBanner and download behavior. No new error surface. |
| PDF download/loading/error/Back/Close | Preserve current chart viewer; chart list reorganization does not replace it. |
| Amendment workspace, Undo/Discard/Arm, point picker | Existing workflow remains. Only Route input placement is new; same eligibility guards apply. |
| Recording, Position Check, completion/recovery alerts | Unchanged; alerts remain independent of collapsed console and must not be suppressed. Later interaction regression checks required. |
| Completed/no-Flight console bodies | Existing content and state-derived primary action retained; no independent redesign. Collapse logic must use current action instead of assuming report is always available. |
| Reduced Motion | Preserve support; later implementation must keep reveal/collapse usable without motion. Static designs do not verify runtime behavior. |
| Future chart geolocation, reporting points, CVFR overlays | Explicitly outside this feature. |

## Preview and verification limits

The phone panels and Settings samples were compared with source and the approved
main screens. The iPad popovers clone B02; phone body instances reuse B06.
Landscape remains a source-informed candidate, not an assertion of runtime pixel
fidelity. Tab/sidebar adaptation, safe areas, runtime touch targets, persistence,
timers and Reduce Motion require later authorized implementation verification.

In-file renders were inspected for the phone layouts, panel contents and iPad
context. Some standalone exports intermittently omitted text; only small in-file
panel renders are retained here. [Evidence index](remaining-design-evidence.json)
records exact node IDs and image hashes. These are Figma renders, never simulator
captures.

![Map display using existing map choice treatment](assets/panel-334-64.png)

![Chart selection draft](assets/panel-338-1025.png)

![Selected unavailable chart retained with recovery actions](assets/panel-337-664.png)

John approved this reviewed visual set. A shareable specification revision remains
pending authorized publication. Technical planning is next; tickets and application
implementation have not occurred.
