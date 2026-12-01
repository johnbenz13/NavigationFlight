# Issue #268 — live detected phases and sensor availability

Base: `51392d2fed7629deb1cce712702075ef95db83a6`. Branch:
`feature/live-detected-phases-and-sensor-availability`.

Approved product/technical/design authority: planning commit
`8975c1832f916c3b0a68ff84d22104eb1f48f351`, as linked by #268. These
documents are on the published planning branch, not current main; read using
their immutable commit. Reuse #267's delivered candidate without activating it
for durable closure. Production activation remains #273.

Owner clarification in this implementation conversation: Stopped retains
**End Flight…** until #269; do not implement Complete Navigation here.

## Acceptance matrix and visual contract

| Criterion / state | Observable result / fixture | Authority | Verification |
| --- | --- | --- | --- |
| Synthetic disclosure | Inject phase/quality times, absent/conflicting barometer, no GPS, stale and interrupted; reopen details | FC-012/026; 15:315 | Objective checks passed below; human visual acceptance pending |
| Every phase | Preparing, Taxiing, Takeoff, Climbing, Cruising, Descending, Landing, Stopped, Unknown; explicit labels and palette | FC-019/026; 15:315 | Objective checks passed below; human visual acceptance pending |
| Freshness | Callback silence expires to Unknown; optional absence alone does not; Navigation Complete preserves capture/cockpit | FC-001/006/022/026; 14:384 | Objective checks passed below; human visual acceptance pending |
| Lifecycle | Flight replacement/disarm cancels old capture/expiry publication; no new owner/walking classifier | Approved technical design: Observations and time / Module ownership | Objective checks passed below; human visual acceptance pending |
| Interaction / preservation | Tap, dismiss, reopen, End Flight cancellation then next interaction; map/header/console/Charts/Position Check | FC-016; 14:455, 17:676; current cockpit authority | Objective checks passed below; human visual acceptance pending |

Exact Figma file: `Jom8coZgiTyf3Wq2uyp6dq`. Retrieved and directly inspected
14:455 (iPad expanded), 15:315 (all phases/availability), 17:676 (390 pt),
14:384 (GPS gap/navigation complete), 22:700 (approved index/rules).

Disclosure contract measured from design context: 350 pt ideal outer width,
16 pt horizontal/top inset, 22 pt bottom inset, 8 pt vertical spacing;
Title2 bold Recording, Body regular phase, Footnote availability/advisory text.
Use native popover material/chrome and bordered secondary action at least 44 pt.
Native placement is adaptive on regular width and above the control on compact
width; cockpit geometry outside the disclosure is preserved. Native font metrics
differ by at most 2 pt from the reference. Native secondary fill and the retained
recording-error explanation require owner visual acceptance.
Phase colors: Preparing/Stopped #315A83, Taxiing #176BA0, Takeoff #2854AA,
Climbing #2E754B, Cruising #176B3A, Descending #52702B, Landing #936000,
Unknown #62666D.

Devices/settings: iPad Pro 11 portrait (834 pt), landscape; iPhone 16 Pro
portrait (402 pt); 390/440 pt compact adaptation and affected window resizing.
Default text size only. Legibility, contrast, 44 pt actions and Reduce Motion;
no iPhone landscape, Larger Text or new screen-reader gates.

## Verification ledger

| Revision / inputs | Check | Result / artifact |
| --- | --- | --- |
| Base; clean working tree | #267 closed and links #274; #274 merged to main; merge ancestor; fresh fetch/pull; refs 0/0 | Passed; branch created |
| Base; initial normal sandbox | Git fetch | Tooling permission failure on FETCH_HEAD; elevated retry passed; no application rerun |
| Approved Figma nodes above | Current design context/screenshots | Inspected directly; corresponding final screenshots are retained below |
| Stable detector/lifecycle implementation; 00:40:22 | Focused recording, arrival/replay/shadow, physical detector and location regression suites | 131/131 passed; original `Test-NavigationFlight-2026.12.02_00-40-22-+0200.xcresult` retained under the same DerivedData Logs/Test directory as final provenance |
| Final source; iPhone 16 Pro 27.2, 402 pt; 00:55:44 | Full 14-state matrix; expiry without callback; navigation complete; final detector/presentation suite including fresh inaccurate fixes | 18/18 passed; [source/test/device provenance](iphone-402/provenance.json) |
| Final source; iPad Pro 11 27.2; 01:00:55 | Full 14-state matrix portrait and landscape, every confirmation cancellation, action bounds >=44 pt, map tools and Position Check | 2/2 passed; [portrait](ipad-portrait/provenance.json), [landscape](ipad-landscape/provenance.json) |
| Earlier source; 00:31:15 and 00:45:54 | Existing storage degradation and prepared/recovered recording regression | Passed; reused because later changes affect advisory text/placement and fresh-quality classification, not these contracts |
| Final app; iPhone 17e 27.2, 390 pt; 01:07:48 | Descending, optional-sensor and interrupted compact states; native cancellation/reopen, wrapping, bounds and map tools | 1/1 passed; [provenance](iphone-390/provenance.json), 1170 px at 3× |
| Final app; iPhone 18 Pro Max 27.2, 440 pt; 01:09:05 | Same compact adaptation and interactions | 1/1 passed; [provenance](iphone-440/provenance.json), 1320 px at 3× |
| Final app; iPad resized 391×904; Reduce Motion ON | Descending and longest interrupted panel, wrapping/action bounds | Passed; [Descending](device-handoff/resized-descending.png), [interrupted](device-handoff/resized-interrupted.png); End Flight 318×50.5 pt, full panel 350×272.5 pt including arrow; [post-dismissal Map tools](device-handoff/resized-map-tools.png) |
| Final source; iPad destination; 01:11:15 | Xcode BuildProject | Passed, zero errors; `BuildProject-Log-20261202-011115.txt` retained in ActionArtifacts |


`FlightPhaseDetectorTests` covers GPS-only trends/hysteresis, all phases, qualified
rollout, evidence gaps, optional/conflicting barometer, invalid/reordered fixes and
exact freshness boundaries. Coordinator lifecycle and suspended-capture tests
cover cancellation, disarm and Flight replacement. UI tests reopen each state.

Human visual/product acceptance remains pending. Runtime evidence is listed
above separately from the Figma inspection. This is the single matrix and ledger.


Final iPhone evidence: [402 pt phase matrix](iphone-402/provenance.json),
[callback-free expiry](expiry/provenance.json),
[navigation-complete preservation](navigation-complete/provenance.json).
Each export retains original screenshot hashes, test/device metadata and source
diff. The [verified source manifest](verified-source.json) records final Swift
file hashes plus executable/debug-library hashes for the matching built app. Original XCResults remain at the paths in provenance.

Phase states 0–8 pair with Figma 15:319/334/349/365/380/395/411/426/441;
state 9 pairs with 15:472 (optional sensors), 10 with 15:441 (conflicting
support/Unknown), 11 with 14:384 (GPS unavailable), 12 with 15:457 (stale),
and 13 with 15:487 (interrupted). Compact Descending also pairs with 17:676.
State 7 retains End Flight… by the owner clarification above. The warning panel
retains existing recording-error detail in addition to the approved advisory.
The full cockpit surrounds every original screenshot; contact sheets used for
inspection are diagnostic derivatives, not acceptance screenshots.

Palette contrast against the light reference surface is 5.37–7.19:1; phase text
always accompanies color. Default-size text and native 50 pt action were checked.
Dark appearance and physical-device/background classifier calibration are not
claimed. #273 retains automatic-ending release authority.


Failures were diagnosed before changes: compact map tools were normally hidden,
so the test now reveals chrome with a real map tap; long popover text needed
explicit wrapping; forcing above-control placement on regular-width iPad moved
the longest landscape panel offscreen, so regular placement is adaptive again.
The final matrices retain stronger complete action-bounds assertions. Intended
phone checks that actually ran on iPad after a device-tool destination change
were not counted as phone coverage; exact destination metadata is now retained.
A later 390 pt run passed all three disclosure states but failed its map-tools
reveal tap near annotation content; the test now taps clear background. Those
avoidable UI reruns cost approximately 12–17 minutes. Detector corrections
for rollout, evidence gaps and inaccurate fresh fixes required relevant reruns.

Tooling-only failures: new-file discovery required one incremental build retry;
Git/CoreSimulator/export permissions required elevated tool retries; incomplete
ActionArtifacts XCResult copies were replaced with retained original bundles.
Screenshot export and video diagnosis did not require application test reruns.
Generated source patches retain exact context whitespace using the same scoped
`.gitattributes` rule as #267. Final screenshot SHA-256 verification passed for
all 51 XCTest captures; documentation links and staged diff whitespace checks passed.


Rendered comparison: all final phase matrices and compact variants were directly
inspected against the exact nodes above. Labels, approved palette, wrapping,
component insets/spacing, native action, available cockpit and on-screen bounds
are evidenced. Native material/fill, OS font metrics and adaptive arrow placement
remain native equivalents; this is not a pixel-identical or human-approved match.
The test-only map-background coordinate changed after the 402 pt/iPad runs;
application source remained unchanged, so those passing app checks remain valid.


Approximate effort, excluding owner waiting: authority/preflight/design inspection
12 minutes; implementation 16 minutes; test/tool repair 8 minutes; verification
and evidence 31 minutes; documentation/delivery 10 minutes. Approximately 12–17
minutes of verification were avoidable reruns for the causes recorded above.

Live handoff interaction required one map-tools tap retry after a tooling app
reactivation delay let normal compact chrome auto-hide; immediate background
tap and Map tools access passed. No application change or test-suite rerun.

[Per-state visual pairings](visual-comparison.json) record bounded matches and
the interrupted-state extra-error-detail discrepancy explicitly; all human
visual acceptance remains pending. The [fullscreen preview](device-handoff/fullscreen-preview.png)
is running on AP01-iPad-11-Reference with disposable synthetic data. DeviceHub
is open; select that device and View Screen to interact. Host canvas selection
could not be verified through the available tools.
