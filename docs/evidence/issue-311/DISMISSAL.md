# Cancellation follow-up — final evidence

Owner instruction (2026-12-10): “when clicking on Check Position it should cancel/close every opened modal on the screen.” This resolves the previously reported no-fit case by canceling presentations before Position Check capture/activation. Canceled presentations stay closed after End. Original camera, ownership and committed values remain restorable. The one-second hold remains until #312.

Final source hashes: [dismiss-final-inputs.json](dismiss-final-inputs.json). Final result `/private/tmp/NavigationFlight-311-dismiss-v2.xcresult`: **79 passed executions, zero failures, one expected phone landscape skip** ([summary](dismiss-final-summary.json)). Presentation unit tests cover every cockpit disclosure, chart open/return cancellation and no Next-leg refocus; hit-region test verifies control pass-through and other-control blocking. Session tests preserve capture/restart/restore. UI tests cover all three scenarios on all baseline layouts, and cancellation of both uncommitted and committed ETA callouts through tap/expiry/signal-loss/permission-loss. Committed heading/ETA and exact original camera/padding/ownership assertions pass. The recording-test compiler workaround remains as documented; those recording suites are unverified.

Normal Xcode BuildProject passed at 07:21:07, no exclusions; log `/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/F1E0ED54-0420-4CEA-A26E-EF4CEDD47B42/BuildProject/BuildProject-Log-20261210-072107.txt`.

## Original captures

| Device/layout | Transition/capture | Original screenshot |
| --- | --- | --- |
| AP01-iPad-11-Reference, portrait | 148 portrait canceled-callout tap restored | [Full screen](dismiss-callout/E83156C7-3059-49BA-A13C-1463855166EC.png) |
| AP01-iPad-11-Reference, portrait | 148 portrait canceled-callout tap active | [Full screen](dismiss-callout/81C44334-BFC3-4E0C-B3AB-E2DD3402797A.png) |
| AP01-iPhone-16-Pro, portrait | 148 portrait canceled-callout tap restored | [Full screen](dismiss-callout/1D677BB8-107F-44F6-A52A-280AD165348D.png) |
| AP01-iPhone-16-Pro, portrait | 148 portrait canceled-callout tap active | [Full screen](dismiss-callout/263ADD74-7E4A-4A07-81F7-26E116BB68E8.png) |
| AP01-iPhone-16-Pro, portrait | 148 portrait canceled-callout tap before | [Full screen](dismiss-callout/3E739D2E-AB8D-47F8-B3BA-3A07832AB55E.png) |
| AP01-iPad-11-Reference, portrait | 148 portrait canceled-callout expiry active | [Full screen](dismiss-expiry/B1C99580-90BE-4648-9BF6-C7AAEB7649BB.png) |
| AP01-iPhone-16-Pro, portrait | 148 portrait canceled-callout expiry restored | [Full screen](dismiss-expiry/A1B517AF-E156-416A-90D5-EE0E5A7BEF9C.png) |
| AP01-iPhone-16-Pro, portrait | 148 portrait canceled-callout expiry active | [Full screen](dismiss-expiry/0DB2D5B8-D865-4BB9-9FB1-B46EC75F64F2.png) |
| AP01-iPhone-16-Pro, portrait | 148 portrait canceled-callout expiry before | [Full screen](dismiss-expiry/BBCBD8FE-7701-4975-85DE-6065B24F4703.png) |
| AP01-iPad-11-Reference, landscape | 311 off-track-visible landscape active | [Full screen](dismiss-landscape/4AB5C2C4-7BA3-4740-9F3F-57D1EA2A88F1.png) |

Implementing agent directly inspected all ten original captures. The tap-active captures intentionally follow a real pan/restart (manual C); they demonstrate cancellation and pilot framing, not automatic full-marker visibility after that pan. The expiry-active captures contain no manual pan and show the complete aircraft/halo with the callout closed. Original camera framing returns without reopening the callout. Landscape visible-fixture activation retains the original framing and removes the selected callout.

Exact previously retrieved Figma camera relationships remain [76:42 visible off-leg](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-42), [76:57 zoom-out B](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-57), [76:71 manual C](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-71), [76:85 restored A](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-85); device excerpts 79:83/108/133. The latest owner instruction, rather than the superseded selected-callout preservation rule, governs the closed presentations. Geometry, chart/control styling and existing marker remain unchanged. Matched camera relationships are agent observations only; human visual/product acceptance stays unchecked.

## Acceptance mapping

| Criterion | Current evidence/disposition |
| --- | --- |
| Fully visible marker does not move camera or change ownership | All three baseline viewport layouts pass; original phone fixture uses its authored camera. Explicit owner instruction now cancels callouts before evaluation. |
| Offscreen minimum zoom-out with fixed center/bearing/pitch | Final offscreen fixture matrix passes; unchanged pure policy and SDK projection/minimality evidence remains applicable. 0.45-second motion retained. |
| Fresh fixes only widen; manual override sticky through restart | Unchanged policy/session evidence plus final real pan/focus/restart checks pass. |
| Restore A and account for occlusion | Exact camera/padding/ownership restoration passes, every exit; selected callouts canceled and remain closed per latest owner instruction. Heading/ETA committed values preserved. |
| Minimality at pitch/asymmetric insets and no-fit decision | Existing native SDK 0°/24°/45° minimality evidence unchanged; the concrete phone callout conflict is resolved by authorized dismissal, with real phone evidence. No silent pan/fallback. |

Live phone: Ready → open ETA editor (draft04:15, operational04:17) → hold Position Check → editor closed/active → End, closed and operational04:17 unchanged. Repeated with heading editor196°; canceled and committed196° retained. [ETA editor](dismiss-live-phone/eta-editor-screenshot.png), [active](dismiss-live-phone/eta-active-screenshot.png), [ended](dismiss-live-phone/eta-ended-screenshot.png); [heading editor](dismiss-live-phone/heading-editor-screenshot.png), [active](dismiss-live-phone/heading-active-screenshot.png), [ended](dismiss-live-phone/heading-ended-screenshot.png). Hierarchies/provenance retained beside images.

No remaining behavior decision is known. Human visual acceptance, PR approval, merge and issue closure remain separate and unperformed. Historical failures and superseded acceptance statements are retained in the original ledger.

Primary iPad handoff is running fullscreen portrait in the **Off Track Visible**
shared scheme. Live [open ETA editor](dismiss-live-ipad/editor-screenshot.png) →
[active with editor canceled](dismiss-live-ipad/active-screenshot.png) →
[Ready after End](dismiss-live-ipad/ready-screenshot.png); operational ETA04:17
unchanged, original editor-focused framing restored. Implementing agent inspected
the final live captures. Select AP01-iPad-11-Reference in Xcode’s device canvas,
open Next ETA, hold Position Check, then tap to End. No modal reopens.
