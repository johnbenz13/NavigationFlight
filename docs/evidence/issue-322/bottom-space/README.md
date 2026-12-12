# Owner revision · trim iPad portrait console bottom space

Authority: John's 2026-12-12 follow-up and attached13:50:12 screenshot:
“Looks great ... too much space between the last row of the lower console and
the bottom of the iPad ... reduce it a little.”
[Owner screenshot](owner-request.png).

This supersedes only the normal iPad portrait288pt footprint from the prior
candidate/Figma309:135. Candidate264pt releases24pt to the map without changing
row spacing, control sizes or the18pt content bottom padding. Amendment keeps288,
landscape side rail370 and phone policies are unchanged. Main evidence index
measurements above remain historical for `cdb2e2b`; this revision's measurements
and captures govern the new portrait candidate. No final acceptance of this exact
trim is inferred from the request. Named Figma variation/current-app refresh
remains part of the previously recorded owner closeout.

Required checks: scope record's revision entry; default size, layout suite,
iPad native navigation/rotation scenario, portrait Position Check viewport,
Xcode build and direct Ready/Active/landscape inspection. Prior phone and
landscape Position Check evidence remains valid for unchanged branches.

Verification pending. No source changes beyond the policy and its focused test.

## Verification

- Xcode builds passed at13:51:48 and13:53:53. The latter includes the explicit
  regular-width phone guard; only iPad normal portrait receives264pt.
- First Xcode focused selection:4 layout tests and portrait Position Check passed;
  native-navigation UI returned No result/not run (not a pass), retained original:
  `ActionArtifacts/D3B3B243-7CE7-45CD-B26C-20232EED5440/RunSomeTests/Test-NavigationFlight-2026.12.12_13-51-53-+0200.xcresult`.
- Explicit Routine CLI `/private/tmp/issue-322-bottom-space.xcresult`, matching
  `.log`:4/4 layout tests plus native-navigation UI passed, no skips/failures.
  Tests assert the264pt normal footprint, retained288pt amendment/regular phone,
  existing compact phone and370pt landscape policy. The UI scenario checks
  renderer/manual camera, timing/navigation, both orientations and native sidebar.
  Source and test changes after the first run only added the regular-phone guard
  and its assertion; iPad behavior exercised by passing Position Check is identical.
- [Original-result screenshot provenance](rendered/provenance.json) retains the
  exact source patch, device/settings and attachment hashes. Original bundles
  retained locally; no tests rerun for screenshot export.

Ready portrait: [capture](rendered/BF46D4B4-1BFF-4728-96C9-9FE050CFA65D.png).
Active portrait after camera/sidebar/section roundtrip:
[capture](rendered/ADFDA4A3-2878-471F-8A22-E7F8F8F589C6.png).
Unchanged landscape side rail:
[capture](rendered/24A3C17F-DDA9-40DE-ADC7-28B1E092111D.png).

The owner-authorized change supersedes Figma309:135's normal portrait height only;
all other exact references and system-adaptive rules from the main ledger apply.
The implementing agent directly inspects the new captures against the previous
capture and owner's requested trim. This is a candidate for the owner's final
visual approval, not a claim of exact match to the historical288pt frame.

Direct comparison: Ready and Active portrait retain every instrument, frequency
and primary action at existing sizes. The final row moves24pt nearer the screen
bottom; whitespace below the tallest frequency card falls70→46pt. The map/console
boundary moves881→905, with no overlap. The landscape screenshot retains824pt map
width and370pt side rail; no change to its placement or spacing. These are measured
observations plus a bounded visual inspection, not inferred human acceptance.

[Revised Position Check capture provenance](position-check/provenance.json)
retains the passing portrait scenario; its controls/guidance remain clear of
native chrome and the smaller console.

Live device inspection also verified Start, checklist close, Frequency plan
open/close and rotation back to Active portrait. Action/Position Check heights
remain58pt; blank space below the tallest frequency card is46pt Ready/48pt Active,
down24pt. The final preview was inspected at13:56:57, default text size, portrait,
sidebar/panels closed. Original live captures and matching hierarchies:
`ActionArtifacts/D3B3B243-7CE7-45CD-B26C-20232EED5440/DeviceInteractionSynthesize/issue-322-bottom-preview-13_55_48_410-*`
(Ready), `13_56_16_697-*` (Active), `13_56_25_876-*` (landscape) and
`13_56_57_681-*` (returned portrait). No clipping, overlap or unusable control was
observed. Existing layout interactions and camera/timing remain intact.
