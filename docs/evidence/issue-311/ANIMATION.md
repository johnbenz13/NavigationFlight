# Animated follow-up evidence

Owner requested animation on 2026-12-10. Source inputs: [hashes](animation-inputs.json). Original result `/private/tmp/NavigationFlight-311-animation.xcresult`: **38 passed executions, zero failures, two expected phone landscape skips**. All three viewport scenarios, plus automatic/manual × tap/expiry/signal-loss/permission-loss restoration, across baseline layouts. Recording-test compilation workaround unchanged.

| Device/layout | State | Original screenshot | Exact Figma relationship |
| --- | --- | --- | --- |
| AP01-iPad-11-Reference, portrait | restored A | [Full screen](animation-portrait-0/8D898B91-1FA9-47DF-BDFF-26A42731B337.png) | [76:85](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-85) |
| AP01-iPad-11-Reference, portrait | active B | [Full screen](animation-portrait-0/9548B405-354C-4895-94B6-A0151BFE6311.png) | [76:57](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-57) |
| AP01-iPhone-16-Pro, portrait | restored A | [Full screen](animation-portrait-0/BF131E51-CD05-4EEE-9721-29B56D9D8280.png) | [76:85](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-85) |
| AP01-iPhone-16-Pro, portrait | active B | [Full screen](animation-portrait-0/C9F82A1C-B7E1-434D-9610-206079526FD5.png) | [76:57](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-57) |
| AP01-iPad-11-Reference, landscape | restored A | [Full screen](animation-landscape/1E8A607C-D05E-417B-A5D6-762D023485E4.png) | [76:85](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-85) |
| AP01-iPad-11-Reference, landscape | active B | [Full screen](animation-landscape/E7449468-E852-4929-818C-F5C6DAFDC11B.png) | [76:57](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=76-57) |

Implementing agent directly inspected all six full-screen originals. Endpoints preserve the previously inspected camera relationships; marker/halo remains clear in active offscreen state and original route framing returns. Human visual/product acceptance remains pending. The previously retrieved exact Figma camera references remain the design authority; the owner’s follow-up authorizes eased motion between these states. No layout or callout fallback change.

BuildProject passed at 06:48:34, no exclusions; log `/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/F1E0ED54-0420-4CEA-A26E-EF4CEDD47B42/BuildProject/BuildProject-Log-20261210-064834.txt`.

Live iPad validation: Reduce Motion OFF captured an intermediate zoom-out frame
([in-flight screenshot](animation-live/off-mid-transition-screenshot.png)), then
[settled active](animation-live/off-active-settled-screenshot.png) and
[restored original](animation-live/off-ended-settled-screenshot.png). Reduce Motion
ON was [verified in Settings](animation-live/motion-on-setting-screenshot.png),
activation/end repeated, and original OFF restored. Parent directly inspected
the four linked captures. A full original simctl recording is retained locally
at `/private/tmp/issue311-animation-live.mp4`; SHA-256/event times in
[video provenance](animation-live/video-provenance.json). The 112MB original is
not committed. The recording is for owner motion review; screenshot inspection
alone does not constitute human acceptance of timing/smoothness.

The updated iPad preview is left running in portrait, Offscreen Ready, same
worktree/scheme/bundle/device as the original handoff. Hold Position Check to see
zoom-out, tap to End and watch the return. Human visual acceptance and the phone
ETA-callout decision remain pending. No fallback or callout behavior changed.
