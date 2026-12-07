# Rendered comparison index

Current comparison covers the approved native-review pair at `2032f85` and the
final app correction, plus the owner-approved [D1 gray-disabled correction](approved-d1-gray.json). The six disabled initial/scrolled frames use the [named correction iteration](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=196-2079); originals remain historical. All six corrected renders were inspected; disabled Remove now agrees with native runtime gray. All 24 simulator states and corresponding exact Figma PNGs
were inspected by the delegated device reviewer; the parent inspected representative
portrait, landscape, phone and disabled captures. John approved the presented correction/evidence on 2026-12-07 at `3c2690b`.
Subsequent main integration checks are recorded separately in the ledger. Historical action-only comparisons are preserved at
[158878cb](https://github.com/johnbenz13/NavigationFlight/blob/158878cb611ac6e50e4f55dad03a59eea90f99f9/docs/evidence/issue-286/COMPARISONS.md).

The [comparison manifest](review-final-comparisons.json) records exact image hashes,
design images, state and exceptions. Original-result provenance is retained in
each runtime capture directory.

| Device / state | Authoritative Figma frame | Simulator | Result |
| --- | --- | --- | --- |
| ipad-portrait / saved initial | [179:1844](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-1844) | [PNG](review-final-ipad-portrait/E492909E-CF81-43F6-BB7E-349E1A8F41D1.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-portrait / saved scrolled | [179:1978](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-1978) | [PNG](review-final-ipad-portrait/D4BD9F1E-5F35-4C2B-8C80-30A35A544CD7.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-portrait / loaded initial | [178:199](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=178-199) | [PNG](review-final-ipad-portrait/6CDAB881-0924-4279-A15B-716C5E5ADBB7.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-portrait / loaded scrolled | [179:422](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-422) | [PNG](review-final-ipad-portrait/2F5FB89F-19C3-4E9A-85F6-B4CE4A685558.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-portrait / update initial | [179:912](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-912) | [PNG](review-final-ipad-portrait/CE9BC8B9-E981-41B1-BF2C-47E735CFAB8E.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-portrait / update scrolled | [179:1054](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-1054) | [PNG](review-final-ipad-portrait/49821C7C-7AEE-4301-89BD-8472E72277C8.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-portrait / disabled initial | [196:2191](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=196-2191) | [PNG](review-final-ipad-portrait/4BB5A51B-3754-4CC5-B556-59C63F634134.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-portrait / disabled scrolled | [196:2329](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=196-2329) | [PNG](review-final-ipad-portrait/69658271-006F-45F1-9762-0EE1963ADDEE.png) | D1 resolved: disabled Remove gray; owner approved at 3c2690b. |
| ipad-landscape / saved initial | [179:2142](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-2142) | [PNG](review-final-ipad-landscape/B76D2A96-B7AA-4D22-B51E-54DF9D61BDC9.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-landscape / saved scrolled | [179:2274](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-2274) | [PNG](review-final-ipad-landscape/F03B9801-2970-48E2-9AFB-B0F02C657900.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-landscape / loaded initial | [178:418](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=178-418) | [PNG](review-final-ipad-landscape/B99AB3EC-A1D9-430B-9969-5B459887A6BA.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-landscape / loaded scrolled | [179:604](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-604) | [PNG](review-final-ipad-landscape/9293CDE8-0AA0-4163-89D5-22B5BF94ACAC.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-landscape / update initial | [179:1234](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-1234) | [PNG](review-final-ipad-landscape/FE0D152D-F5C0-415E-9CC4-659E6027CB31.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-landscape / update scrolled | [179:1374](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-1374) | [PNG](review-final-ipad-landscape/C0B88329-AB2F-4152-A75E-B46505CFACB5.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-landscape / disabled initial | [196:2467](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=196-2467) | [PNG](review-final-ipad-landscape/EAEB9375-0B56-460E-8178-925AC6649DB7.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| ipad-landscape / disabled scrolled | [196:2596](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=196-2596) | [PNG](review-final-ipad-landscape/D7934E44-3C1A-4272-9D41-D57EC29290A1.png) | D1 resolved: disabled Remove gray; owner approved at 3c2690b. |
| phone-portrait / saved initial | [179:2436](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-2436) | [PNG](review-final-phone-portrait/0510F9B8-A7DC-420D-8ED3-A6CB3DA6A262.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| phone-portrait / saved scrolled | [179:2559](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-2559) | [PNG](review-final-phone-portrait/D1B30CFD-4C16-4316-98D0-CAE2912F6932.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| phone-portrait / loaded initial | [176:140](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=176-140) | [PNG](review-final-phone-portrait/A689B759-09D3-46C4-B35C-0BB64F971584.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| phone-portrait / loaded scrolled | [179:742](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-742) | [PNG](review-final-phone-portrait/CC207462-50D2-4C88-9909-06828BE98BEC.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| phone-portrait / update initial | [179:1552](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-1552) | [PNG](review-final-phone-portrait/F1DD9D60-A0AE-457B-8166-2B7A8CCFC8A8.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| phone-portrait / update scrolled | [179:1683](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=179-1683) | [PNG](review-final-phone-portrait/82545B8D-2522-4E32-9A42-67C632A954B5.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| phone-portrait / disabled initial | [196:2725](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=196-2725) | [PNG](review-final-phone-portrait/3E01F77C-C013-4C09-AB84-3E02AE1018EF.png) | Governed native/adaptive rules consistent; owner approved at 3c2690b. |
| phone-portrait / disabled scrolled | [196:2854](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=196-2854) | [PNG](review-final-phone-portrait/E8780170-B9F8-4C64-84B2-28AA81F7AF0B.png) | D1 resolved: disabled Remove gray; owner approved at 3c2690b. |

## Measured scope and exceptions

Cold portrait first push aligns Back/tab centers at y54 on iPad; Back/reopen,
tab return and rotation checks pass. Phone Back shares the inline-title row.
Expanded landscape sidebar placement remains native; its review column is narrower
than the illustrative top-tab frame, including distance-unit wrapping. The approved
navigation spec explicitly permits native sidebar placement. No fixed geometry or
forced layout refresh is retained.

Bounds checks cover Back, native Large Fit, Frequency, 44pt Route, primary/update/
Restart and the separate 50pt removal row. Direct effective-hit probes and actual
background/contrast measurements are recorded in the verification ledger. Every
action and final helper can scroll fully into an unobscured region; the phone
viewport checks exclude the actual native floating tab-bar frame. At a later
scroll position a previously revealed primary may be clipped at the top edge.

Native control dimensions, system typography, content insets and actual fixture
data remain governed adaptations, not literal pixel equality with illustrative
Figma samples. The real plan has 19 legs and an offline chart; the Figma map is
schematic with four sample legs. No whole-app HIG or WCAG certification is claimed.

**Open design discrepancy:** disabled-scrolled frames `196:2329`, `196:2596` and
`196:2854` retain a red Remove label, while the existing request-held behavior
correctly disables removal with native gray styling. The owner has been asked to
resolve the paired-artifact mismatch. No silent Figma override or behavioral
change was made. Remaining runtime visual acceptance is separate from the already
approved design baseline.
