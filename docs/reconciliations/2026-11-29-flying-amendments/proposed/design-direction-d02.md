# D02 · Map amendment roles; existing Cockpit preserved

Status: **direction approved by John · 2026-11-29**. John explicitly answered
“I approve” after reviewing D02 with aligned disclosures and solid amended legs.
Approved frame: `8:24`; reviewed PNG SHA-256: `937f77ed52b50583e79559270e67aa24bd9a5a8c7ee5e757b0168e2e72158c9e`.
This corrects the rejected additions in D01. Product behavior remains approved;
full-state design approval, technical agreement and implementation remain separate.
John subsequently approved C01–C09 and their reuse rules on 2026-11-29; see
[the coverage approval record](design-coverage.md).

[D02 in Figma](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=8-24)
· [Product/index document](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=3-4).

![D02 · Armed route on the map with existing Cockpit controls](../assets/figma/d02-map-focused-ipad.png)

## Owner correction and preservation contract

John rejected D01's separate **Armed · awaiting departure** card and its
amendment-specific Next leg presentation. Preserve the existing Cockpit design,
including the #224/AP-12 pencil placement, lifecycle badge, colors and behavior.
Next leg keeps the existing layout, wording, spacing, controls and behavior; only
the operational successor and its values change automatically. A small amended
symbol was suggested as optional, not as a requirement. D02 adds none.

The direction now shows Next leg **closed** to expose the complete amendment map.
This does not remove expanded-preview coverage: the implementation must reuse
the current `NextLegPreparationCard` without an amendment-specific visual fork.
In particular, D01's separate automatic-start explanation and split preview-copy
treatment are not approved requirements.

## Map treatment under review

- Blue current leg continues to the scheduled **Departure point**.
- Bypassed original route remains **grey dashed** chart reference geometry.
- Accepted replacement legs use **solid teal** lines. Dashed route lines are
  reserved for the bypassed previous planned route, including while Armed.
- Retained route lines remain solid.
- **Departure point**, **New waypoint** and **Rejoin point** remain legible.
- Pencil stays in the route toolbar, using the existing grey pencil/play badge
  for Armed. No extra status card or banner occupies the map.
- **Checklist · Noted** and **Next leg** occupy one aligned horizontal disclosure
  row, with the same height and text baseline, rather than stacked labels.

The solid-amendment rule and disclosure alignment are John's subsequent explicit
corrections on 2026-11-29. They supersede D02's first render and any conflicting
earlier pending-amendment dash treatment; ordinary navigation behavior is unchanged.

Teal reuses `RouteAmendmentMapOverlay.proposedColor` (0, 0.42, 0.41), rather than
introducing a new amendment palette. Future active-leg and retained-route states
must preserve clear active/accepted/bypassed roles; they are not approved by this
single Armed frame. John subsequently confirmed that active amended legs stay
solid teal with the existing active-leg emphasis (2026-11-29). This settles the
color rule; full-state rendered approval remains separate. Geometry and values
are illustrative.

## Authorities and evidence

| Region | Authority | D02 disposition |
| --- | --- | --- |
| Pencil lifecycle and toolbar placement | [AP-12 retained Armed Cockpit](../../2026-11-23-route-amendment-preparation/assets/ap-12/final-portrait/AC95C66E-F616-4C9D-A29D-56D66E7415FE.png), inspected; current `amendmentPencilLabel` and `pendingAmendmentPencil` in [CockpitView](../../../../NavigationFlight/Features/Cockpit/CockpitView.swift) | Existing small toolbar control; no new status text container |
| Expanded Next leg | Current `NextLegPreparationCard` in [CockpitView](../../../../NavigationFlight/Features/Cockpit/CockpitView.swift); owner's explicit preservation instruction | Reuse without restyling; closed in this map-focused direction; D01 component is archived and must not be implemented |
| Map colors and boundary labels | [RouteAmendmentMapOverlay](../../../../NavigationFlight/Map/RouteAmendmentMapOverlay.swift), existing #224 evidence and owner's map-focused clarification | Preserve existing palette and distinguish bypass/accepted/current roles |
| Other Cockpit regions | Existing approved source patterns retained in D01's base, plus owner preservation rule | D02 does not authorize changes to instruments, tabs, spacing, action text or ordinary panels; static recreation is not a new pixel contract |

Figma file: `xWhkbk6rNMsqXG8oSLUoLQ`; D02 frame `8:24`, 834 × 1194;
existing-style pencil `8:136`. D01 frame `3:2` and panel master `5:2` remain
explicitly superseded, unapproved history. Do not select them as implementation
targets.

Structural readback after the disclosure-row correction: 89 descendants —
50 text, 22 frames, 7 vectors,
4 ellipses and 6 rectangles. The only image fill is the discrete 834 × 708 chart
artwork; UI, geometry and labels remain editable. The final rendered D02 PNG was
inspected after making amendment/retained lines solid and aligning the disclosures.
Only the bypassed original line and its matching halo retain dash patterns.
The preceding D02 render is retained as `d02-r1-map-focused-ipad.png`.
No frame changes followed the corrected render.
Hashes are retained in [the manifest](../evidence/figma-sha256.txt).

This is a scoped Figma direction, not proof of exact runtime parity. No new build,
simulator or tests ran. The direction gate is satisfied. Full affected-state
coverage C01–C09 and explicit reuse/device rules were subsequently approved;
technical agreement remains a separate gate.
