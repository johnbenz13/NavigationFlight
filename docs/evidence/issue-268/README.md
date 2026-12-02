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
| Synthetic disclosure | Inject phase/quality times, absent/conflicting barometer, no GPS, stale and interrupted; reopen details; R1 also exercises real ground samples before Start Leg | FC-012/026; 15:315 | Objective checks passed below; human visual acceptance pending |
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
| R1 source; iPad portrait; 06:45:30 | New pre-Start-Leg Preparing/Taxiing/expiry/reopen UI plus entire detector/presentation and coordinator suites | 40/40 passed; [provenance](review-r1/ipad-portrait/provenance.json); no durable package in integration test |
| Same R1 source; iPad; 06:47:09 | Prepared landscape flow plus existing compact recording disclosure and prepared/gap/resumed regressions | 3/3 passed; [landscape provenance](review-r1/ipad-landscape/provenance.json) |
| Same R1 source; iPhone 16 Pro 402 pt; 06:49:46 | Prepared Preparing/Taxiing/Unknown with real cancellation/reopen, Start retained and no ending action | 1/1 passed; [provenance](review-r1/iphone-402/provenance.json) |
| Same R1 source; iPhone 17e 390 pt; 06:51:55 | Same prepared flow/adaptation | 1/1 passed; [provenance](review-r1/iphone-390/provenance.json) |
| Same R1 source; iPhone 18 Pro Max 440 pt; 06:53:50 | Same prepared flow/adaptation | 1/1 passed; [provenance](review-r1/iphone-440/provenance.json) |
| Same R1 source; iPad; 06:55:09 | Final BuildProject | Passed, zero errors; `BuildProject-Log-20261202-065509.txt` retained in ActionArtifacts/74709485-0DE8-471C-A69F-5C4D7B4F471B/BuildProject |
| R1 code 9bc1c64; live iPad handoff | Preparing and expired Unknown, explicit buffering/no recording, Start retained/no ending action; matching executable/dylib hashes; PID83506 alive | Passed; [live capture/provenance](review-r1/handoff/provenance.json). DeviceHub open, owner selects reference iPad and View Screen |
| R1 response on PR275 | Target/revision/finding/three remote embeds read back; actual GitHub body HTML rendered in WebKit and inspected | Passed; [published response](https://github.com/johnbenz13/NavigationFlight/pull/275#issuecomment-7335563491), [readback metadata](review-r1/publication.json). Preview CSS is custom; PR browser chrome not inspected |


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
diff. The [verified source manifest](verified-source.json) records the original implementation Swift
file hashes at `886cc23` plus executable/debug-library hashes for the matching built app. Original XCResults remain at the paths in provenance.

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
records the initial handoff on AP01-iPad-11-Reference with disposable synthetic
data. Updated R1 source and evidence are recorded below. Host canvas selection could not
be verified through the available tools.


Review remediation R1 ([originating finding](https://github.com/johnbenz13/NavigationFlight/pull/275#issuecomment-7329392042)):
reviewed head `886cc23`; clean matching PR branch. Source reproduced the prepared
projection omission regardless of sensor snapshot. Current Figma 15:315 was
retrieved and directly inspected before edits: reuse Preparing/Taxiing/Unknown
labels, palette, native typography/material and 350 pt component. The prepared
adaptation must retain the existing Prepared · Sensing heading, buffer explanation
and absent End Flight action, with GPS availability labelled Sensing rather than
Recording active/continues. This is an explicit lifecycle adaptation to the review
contract; no recording or closure policy changes.

R1 changes project advisory phase while prepared, add explicit not-yet-recording
copy and exercise stationary/22-second ground input through the normal capture
path (no injected phase or status). Focused integration asserts no package,
unchanged Flight and prepared status after callback-free expiry. UI checks retain
Start Leg, no ending action and a real dismissal/reopen after expiry. R1 is fixed and verified objectively; human visual acceptance remains pending.
The [R1 state pairings](review-r1/visual-comparison.json) identify all 20 fresh
full-screen captures and exact reused Figma components. The prepared heading,
sensing wording and absent action are lifecycle adaptations required by R1.
Synthetic samples bypass hardware location input; the unchanged Position Check
may therefore show native permission/unavailable state. No chart artwork fidelity
or hardware/background calibration is claimed.

R1 verification had no failed tests or avoidable application reruns. Previous
closure/map/phase-matrix evidence is reused for unchanged paths; current focused
suites and recorded-state regression cover shared presentation changes. Existing
Reduce Motion/native popover and resized-window evidence remains applicable: no
new animation or geometry mechanism, prepared panel is shorter than the already
verified interrupted panel and its compact wrapping is freshly checked above.

R1 original capture hashes (20/20), local links and `git diff --check` passed.
[Current R1 Swift/app hashes](review-r1/verified-source.json) distinguish this
remediation from the original implementation manifest. Approximate R1 effort:
review/authority 4m, implementation 4m, test/tool repair 4m, verification/evidence
8m, delivery/handoff 10m; no application test/build reruns. A temporary WebKit
publication verifier required actor-isolation correction, a visible window for
image painting and removal of an unsupported JavaScript promise result (three
avoidable tooling retries, about two minutes). No repository code or application
checks changed for those retries.

R1 generated patches also retain blank EOF context from the captured diff; the
existing issue-scoped `.gitattributes` exception includes that exact-provenance
case. The initial staged check caught this after the commit command had already
been queued; corrected and rechecked before push, without altering the patches.

R1 handoff tooling recovered an expired stored plan value (empty disposable library)
and expired device sessions. A live Taxiing capture missed the short freshness
window; it is not claimed as live evidence. One unnecessary fixture refresh had
already begun when stopped; Taxiing is covered by all five committed UI flows.
No application source or automated test/build rerun resulted. These avoidable
handoff/tooling retries add roughly three minutes to the publication-renderer
repairs recorded above. Current live preview is Prepared Unknown/GPS stale,
fullscreen portrait, with no Start Leg action taken. Original captures, matching
hashes and the publication readback are retained under review-r1. This follow-up
is evidence/documentation only; the verified Swift source remains 9bc1c64.
