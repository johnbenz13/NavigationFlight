# Compact configurable Undo

## Summary

Give pilots a configurable opportunity to reverse the latest eligible navigation
report without obscuring the map. John confirmed the behavior below on
2026-11-30 and approved both the main-screen direction and expanded visual design
later that day. John subsequently authorized implementation, verification, commit,
push and a pull request. Merge and human acceptance of simulator renders remain
separate decisions.

This approved revision supersedes the fixed twenty-second duration and separate
map-banner presentation in [Flying a Leg](FLYING-A-LEG_SPEC.md#twenty-second-reach-undo)
under the approved paired design baseline. Other restoration and navigation
rules remain authoritative there. It extends
[Settings](SETTINGS_SPEC.md) using its existing persistence and save-failure rules.

## Behavior

1. More → Settings → Cockpit preferences contains **Undo duration**, offering
   **None**, **5 seconds**, **10 seconds**, and **20 seconds**. The default is
   **5 seconds**, including existing installations without a saved selection.
2. Save immediately on selection. Apply the saved choice to subsequent eligible
   actions in the current or future Flight. An already-available Undo retains its
   captured deadline. Preserve the existing Settings retry/error behavior.
3. None disables the Undo opportunity; it does not delay or otherwise change
   successful reporting or progression.
4. Use one duration policy for identification-point and waypoint reaches,
   including final arrival, and the existing route departure/rejoin Undo scope.
   Every eligible successful action reliably exposes Undo, including
   identification-point reports that currently lack the required notice.
5. The chosen duration begins when the successfully saved action makes Undo
   available. Saving does not consume the pilot's response window.
6. Show only **Undo · 5s** with the system Undo symbol, replacing the console's
   leading status label while Undo is available, opposite Recording. Reserve the
   same header space in every state; instruments and primary controls do not move
   when Undo appears or disappears. The touch target is at least 44 points high.
7. Remove the successful reach announcement and explanatory map banner. Updated
   cockpit values and the Undo control communicate the transition. Preserve
   separate error feedback.
8. Use an amber accent and one brief background pulse when the offer appears.
   Text stays steady; do not flash continuously. With Reduce Motion, present the
   same accent without the pulse. Exact treatment is subject to design approval.
9. Display remaining whole seconds, rounded up, from the selected duration to
   **1s**. Reserve countdown width for **20s**. At the real-time deadline, remove
   Undo and restore the underlying console status label without a **0s** state
   or expiration announcement.
10. Preserve single-level atomic restoration, including the departing leg's
    continuous timer, checklist, map presentation, and removal of an automatically
    started successor. Preserve existing invalidation by later flight-state
    actions; passive map interactions do not invalidate Undo. Dismissing an
    identification-point callout neither hides the Undo control nor invalidates
    the available command.
11. The deadline continues across screen changes and backgrounding. Preserve the
    existing process-relaunch behavior; this change does not add durable Undo.
12. Preserve existing failed-save and failed-Undo recovery behavior. A failed
    report does not create a successful Undo opportunity.

## Figma

- Stable file: [Flying a Leg](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I).
- Main-screen iteration: **11 · Compact Undo**, **direction approved** by John,
  2026-11-30, explicit response: “approve”.
- Complete iteration: **12 · Compact Undo**; expanded visual design **approved**
  by John, 2026-11-30, explicit response: “Approved”.
- Complete-review index: [Iteration 12](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=282-902).
- Paired baseline published: [approved specification revision](https://github.com/johnbenz13/NavigationFlight/blob/2acf4c3/docs/features/COMPACT-UNDO_SPEC.md), linked from native Figma spec `282:902`.
  Implementation and PR publication were separately authorized by John.
- Main-screen candidate: [iPad portrait · Undo available](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=268-3).
- Review brief: [Iteration 11 direction review](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=272-50).
- Inspected static export: [iPad portrait preview](../design/compact-undo/iteration-11-ipad-portrait.png).
- Behavioral input: John’s confirmed decisions, 2026-11-30; source application
  baseline `ea3e91a384da1f59a7168aae56cd465eb2c4adc0`.
- Primary target: iPad Pro 11-inch portrait, default system text size. After
  direction approval, extend to iPad landscape and iPhone 16 Pro portrait.
  iPhone landscape and Larger Text variants are outside the agreed baseline.
- Complete-design frames, coverage and retained previews are indexed in
  [the design review](../design/compact-undo/README.md).
- Existing Figma screens provide editable context; the chart and route shown are
  illustrative. This proposal does not claim a rendered implementation match.

## Design review boundary

John has approved the behavior, main-screen direction and expanded visual design.
The paired baseline is published and implementation is authorized. Rendered
acceptance remains an explicit owner decision after simulator review.

## Included issue

[Issue #160 — identification-point Undo discoverability](https://github.com/johnbenz13/NavigationFlight/issues/160)
is included in this feature by John's instruction on 2026-11-30. Its bug remains
present at the inspected app baseline: the IP report path installs Undo state
without setting the progression notice required by the current banner.

The approved None/5s/10s/20s policy supersedes its original fixed 20-second
requirement. Preserve its callout-dismissal, restoration, exact-deadline,
invalidation and recording-history coverage. The existing repository screen-reader
scope supersedes the historical VoiceOver review gate; preserve existing support.

Keep #160 open through implementation and verification. Include **Closes #160**
in the feature's eventual PR so it closes when that PR merges, following the
repository delivery policy. The original design checkpoint did not authorize
implementation; John subsequently explicitly authorized implementation, commit,
push and a PR, leaving merge and human acceptance to him.
