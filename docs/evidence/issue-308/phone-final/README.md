# Phone runtime evidence

Final width correction, 2026-12-08 12:38–12:45: `combined390-*` supersedes the earlier 386pt amendment geometry only. Final app executable SHA-256 `4036609880a309b587b6e87b4368978b95a72720b574cff2a7fd646e6cfc1785`, from the parent's successful 12:37 Xcode build. Disposable library `IMP04Phone390`, otherwise same fixture switches (no editor clock overrides needed). Body x6, width390, height338; pinned Check/Done175×50.3; original/optional actions175×44. Top/scrolled/optional screenshots inspected; no clipping. `combined390-populated-top` and `combined390-populated-scrolled` show heading176° and02:15 entered through the current dial/wheels. Fixture label is Leg1·46%→Point1, differing from Figma's Point1→Point2; editor controls/state remain comparable. Final sessions closed. Earlier heading/ETA/motion observations remain valid.

Captured 2026-12-08, approximately 12:28–12:34 Asia/Jerusalem. Device: iPhone 16 Pro, simulator `9F90CD21-A508-4DE1-9A64-E719176F17D7`, portrait 402×874 points. Session `IMP04 Phone Final`, closed afterward. Default text size explicitly selected with `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryL`. No Larger Text or screen-reader audit.

Installed existing Debug simulator app from DerivedData, without building or touching the parent's iPad. HEAD `0a026437b3a46d9827e236a663253077c7e104ef` plus current implementation working tree. App executable SHA-256 `2489ff9a26a8c82218f7de1fa22e7dc88b631697fdfdee9209939d7dfcd9d82e`.

Disposable environment: library `IMP04PhoneFinal1`; plan is unchanged base64 of `fixtures/FlightRecords/llhz-llib-via-jerusalem/flight-plan.fplnav`; amendment workspace `A-partial`; camera `1`; editor elapsed `30`; editor draft `255`, using the existing fixture switches. Bootstrap: Start leg, dismiss checklist, use cockpit controls. No new fixture or scheme edit.

Each PNG has a corresponding `-hierarchy.txt`. Parent owns comparison to authoritative Figma and human acceptance remains separate.

| Check | Observed result | Artifact stem |
| --- | --- | --- |
| Heading slow precision | 2.7pt horizontal arc movement over 1s changes 196° to195° | heading-one-degree |
| Heading draft/cancel | Continued slow arc changes195° to176°; Cancel/reopen restores196° | heading-draft176; heading-cancel-reopen196 |
| Heading fast motion | Same approximately49pt arc over .05s reaches153° with motion enabled; Cancel/reopen196° | heading-flick; heading-flick-cancel |
| ETA draft and wheels | 04:15, minimum00:30; seconds wheel changes to04:16 | eta0415-min0030; eta-wheel0416 |
| ETA explicit Cancel | Returns to cockpit04:17 planned | eta-cancel |
| ETA explicit commit | Cockpit04:16 revised | eta-commit |
| Combined viewport | 386×338pt scrolling body; pinned Check/Done173×50.3pt at y478 | combined-top; combined-scrolled |
| Combined independent Clear | Numeric entry then Clear seconds, minutes edit leaves01:-- | combined-partial-clear |
| Original and optional actions | Both44pt controls reachable after scrolling; inspection mode and optional cue inputs open | original-action; optional-actions |
| Reduce Motion | Settings switch0→1; fast arc196°→178° (no additional coast); slow precision196°→195° remains | motion-off-before; motion-on; motion-on-flick; motion-on-one-degree |
| Settings restoration | Reduce Motion restored to prior0 | motion-off-restored |

No clipping or unreadable text observed. A swipe starting on the dial arc edits heading, while scrolling from body text or the outside edge reaches the time and optional sections; the footer stays fixed.

New stationary contact during active coast remains unverified: the ordinary chained swipe/hold settled before contact and the low-level multi-touch lift/recontact attempt did not perform the intended flick (ended196°). `heading-flick-new-contact` is a failed tooling attempt, not passing acceptance evidence. Cancel/dismiss teardown was verified separately.

Tooling: sandboxed simctl could not connect to CoreSimulator (log permission denied, POSIX61); escalated simctl resolved access. First installation then reported Shutdown; starting the nonworkspace device session booted the phone, after which installation and launch succeeded. Map annotation hierarchy geometry can lag a render; screenshot fallback was used only after hierarchy-based attempts failed. No application crash occurred in this phone run.
