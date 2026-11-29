# D01 · Armed Next leg · iPad portrait

Status: **superseded / changes requested**. John rejected the additional Armed
status card and amendment-specific Next leg presentation on 2026-11-29.
[D02](design-direction-d02.md) is the current direction. This file and its PNG
retain unapproved exploration history; neither is an implementation target.
Product behavior was approved separately and remains intact.

[Open D01 in Figma](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=3-2)
· [Figma product/index document](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=3-4)
· [Canonical approved behavior](../../../features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md#flying-amendments--product-approved--2026-11-29).

![D01 · Armed and approaching departure with the first replacement leg preview open](../assets/figma/d01-armed-next-leg-ipad.png)

## Main-screen slice

Primary reference: iPad Pro 11-inch portrait, **834 × 1194**. The current original
leg approaches the scheduled Departure point. An amendment is Armed, and the
ordinary Next leg disclosure is expanded. Automatic progression is the illustrative
case; Manual progression is deferred to state coverage after direction approval.

The current leg retains heading **074°**, timer **07:22**, and elapsed ETA **08:00**
to Departure point. Next leg automatically shows **Departure point → New waypoint**,
accepted heading **087°**, leg time **03:20**, altitude **2,500 ft MSL** and advisory
frequency **123.50 MHz**. These values are examples, not defaults.

The blue current original prefix ends at Departure point. The accepted replacement
route is orange, and bypassed original geometry remains a grey dashed reference.
Opening the panel does not report departure or start replacement timing. The pilot
still uses ordinary Identify/Reach; the panel explains automatic start after the
departure report. There is no Start now, route-preview selector or second amendment.

## Reused authorities and bounded adaptation

| Region | Inspected source | D01 treatment |
| --- | --- | --- |
| Regular Cockpit shell, chart, console, tab chrome and report controls | [Approved Active Cockpit · 2:6](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-6) | Reconstructed editable hierarchy; change illustrative current-leg context and route roles, preserve the regular composition |
| Expanded Next leg | [Approved Next leg preview · 198:387 / panel 198:435](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=198-387) and source NextLegPreparationCard | Existing preview pattern; display accepted replacement values and compact content spacing, above the fixed console |
| Armed status and accepted inspection | AP-12 product contract and [F07 lifecycle · 13:639](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=13-639) | Grey Armed/awaiting departure pencil status; placement in D01 is proposed and is not claimed to match an inspected F07 screenshot |
| Typography / panel surface | Inspected source SF Pro and iOS/iPadOS 26 semantic Backgrounds/Primary variable | SF Pro only; bind panel surface to the existing Apple semantic background variable |

This direction tests FA-02/03/04: the active leg stays operational, Next leg follows
the armed successor automatically, and the disclosure remains passive. FA-08's
repeated-amendment exclusion is preserved. Approval would accept this direction,
not assert pixel equality with the prior frames or approve all later states.

## Deliberately deferred coverage

Do not expand until main-screen direction approval: closed preview and farther-ahead
departure, Manual Awaiting Start leg, replacement Active/Identified and revisions,
intermediate handoff, rejoin/final completion, departure/rejoin Undo, failed or
uncertain storage/retry/recovery, Assisted aids/drift off, accepted note inspection,
Debrief/action-only evidence and export, supported Larger Text/Reduce Motion,
iPad landscape and iPhone Pro portrait. Reuse their existing approved contracts;
investigate actual visual gaps during the full coverage stage.

## Evidence and limits

Created in the configured Navigation Flight project `676737789`, file
`xWhkbk6rNMsqXG8oSLUoLQ`, using the existing team plan. Frame `3:2`; native spec
index `3:4`; reusable Next leg master `5:2`, instance `5:3`.

Final structural readback: **111 descendants** — 66 editable text, 27 frames,
7 vectors, 4 ellipses, 6 rectangles and 1 component instance. The only image fill
is the discrete aviation chart artwork, **834 × 708**; there is no whole-screen
raster inside the design. Font readback confirmed SF Pro. The source's unsupported
`wdth` font axis was removed while preserving named SF Pro styles; visual identity
was checked against the inspected source screenshot, with no pixel-equality claim.

The first composition screenshot exposed a wrapped system-date label. A targeted
width correction and panel componentization preceded the retained final screenshot;
the final frame was visually inspected. No further frame mutation followed it.
Source and final PNG hashes are in [the evidence manifest](../evidence/figma-sha256.txt).

The Figma index embeds the approved product behavior and reviewed pre-approval draft
digest. Its portable GitHub source link is explicitly the inspected historical
baseline, because the approved continuation is not committed/pushed yet. Replace
or supplement it with the approved immutable repository permalink at the shared
checkpoint; do not pretend the historical URL contains the new agreement.

This is Figma-only evidence. No new simulator, build, test or physical-device
validation is claimed. Product approval, direction approval, full visual approval,
technical approval and implementation remain separate.
