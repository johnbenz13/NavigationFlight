# Continue the same Flight — #272 delivery notes

Implementation is awaiting human product/visual acceptance. Governing behavior is
the [approved product contract](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/features/FLIGHT-COMPLETION-AND-DETECTED-PHASES_SPEC.md),
FC-004/016/017/023/025/027/028. This note describes this slice; it does not release
the detector work in #273.

The pilot may explicitly continue a mistakenly ended, still-loaded Flight before
its captured recovery window expires. Return to Cockpit, summary, Debrief and
exports remain read-only. Continuation preserves Flight/recording identity and
navigation completion, retains the original ending and records a correction and
new capture segment. Missing capture is never filled or connected. Expiry or a
different loaded Flight removes the action. Historical library entries cannot
reopen a Flight. A failed or uncertain write cannot start capture; Retry uses the
same operation until its durable outcome is resolved.

## Approved presentation amendment — 2026-12-03

John approved [primary 63:215](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=63-215)
and the [compact scrolling amendment 66:309](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=66-309).
[Approval index 70:390](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=70-390)
records the paired design decisions. **Return to Cockpit** replaces Return to
Flight, beside the title on wide layouts and below it on compact layouts.
**Continue This Flight** is above the bottom summary panel. **Open Debrief Panel**
remains the final pinned action. Compact summary details may scroll; constrained
windows also place endpoints/date in that region to retain a useful map and
reachable actions. This supersedes the earlier requirement to display all four
indicators without scrolling in eligible continuation layouts.

Native controls, semantic colors, existing typography and map rendering remain
in use. The cockpit drawings locate changed actions; existing cockpit controls
and menu-based Charts govern the rest. Default text size, iPad portrait/landscape,
phone 402/390/440 pt and affected window resizing are covered by the single
[acceptance matrix and verification ledger](../evidence/issue-272/README.md).
Design approval is separate from acceptance of the rendered implementation.

See [technical delivery notes](../technical/CONTINUE-THE-SAME-FLIGHT.md) for storage,
reader and capture contracts. Merge, release acceptance and issue closure remain
owner decisions.
