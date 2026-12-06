# Published baseline — IMP-02 / IMP-03

Published baseline commit: `932213ba806274f086d3a551a9f10dd4b92c6d15`.
[Publication receipt](PUBLICATION-RECEIPT.md) records pinned links and verified
GitHub/Figma updates; it supersedes earlier pending-reference planning notes.

Publication authorized by John, 2026-12-06: “Ok so proceed with the immutable
published reference”. This checkpoint contains documentation and retained design
evidence only. No implementation, runtime verification or merge is claimed.

## Approved pair

- [Product specification](../../features/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS_SPEC.md).
- [Technical design](../../technical/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS-TECHNICAL-DESIGN.md).
- [Requirement/ticket coverage](tickets/README.md); published issues
  [#286](https://github.com/johnbenz13/NavigationFlight/issues/286),
  [#287](https://github.com/johnbenz13/NavigationFlight/issues/287) and
  [#288](https://github.com/johnbenz13/NavigationFlight/issues/288).
- Product/gallery, Pass 04 design, technical design and enriched breakdown
  approvals were explicitly granted by John on 2026-12-06, as recorded in the
  product specification. Heading/amendment editor work is excluded IMP-04.
- Inspected application source: `8c3efd70eba9b30a396b53f460a2a1484141d9c2`.

## Frozen design evidence and live editable targets

| Approved target | Figma reference | Retained evidence |
| --- | --- | --- |
| Action/footer gallery | [77:47](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=77-47); sets 77:46 and 79:98 | [Render](direction-02-component-gallery.png), [node/approval record](gallery-state.json) |
| Flight Plan action integration | [161:17](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=161-17) | [Render](integration-flightPlan.png), [state matrix](integration-state.json) |
| Pass 04 summary Close | [89:232](https://www.figma.com/design/Jom8coZgiTyf3Wq2uyp6dq?node-id=89-232), children 89:235/313/392/465/538 | [Board](summary-close-board.png), [detail](summary-close-ipad.png), [state/approval record](pass-04-state.json) |
| Pass 04 empty Add | [91:99](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=91-99), action 91:103 | [Render](empty-add-spacing.png), [state/approval record](pass-04-state.json) |

Figma links remain editable. The retained renders, node records and written
native-control rules at the baseline Git commit freeze the reviewed reference;
this does not claim an immutable native Figma version or a published component
library. Historical direction/Heading/old summary studies are retained as history,
not additional scope. Native geometry and feedback use the approved platform
rules rather than literal opacity or fixed specimen widths.

## Publication and validation

The Git commit containing this manifest and the approved files is the immutable
content baseline; final SHA permalinks and remote verification are recorded in
its publication receipt. The Figma review index must point back to that spec SHA.
Issues must link that SHA before their missing-reference blocker is removed.
A later documentation receipt does not silently replace this baseline.

Reuse the product validation scope: this phase reviews document accuracy, local
links, JSON parsing, PNG signatures, evidence hashes and `git diff --check` only.
No builds, tests or simulator sessions. Future implementation retains iPad Pro
11-inch portrait/landscape and iPhone 16 Pro portrait, default text size only;
no new screen-reader, Larger Text or iPhone-landscape scope. No exceptions.
Remaining gates are ticket readiness, implementation authorization and normal
acceptance/delivery checks; #287 and #288 still depend on #286.
