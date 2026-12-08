# R1 phone wheel feedback verification

Scope: PR309 R1, default-size iPhone16Pro portrait only for this delegated check. iPad verification belongs to parent. No Larger Text, screen-reader audit, iPhone landscape or new motion test. Owner preview8699… untouched.

Device `AP01-iPhone-16-Pro`, `9F90CD21-A508-4DE1-9A64-E719176F17D7`, iOS27.2,402×874pt portrait. Existing built Debug simulator app installed via simctl; no Xcode build/test. Source base `c94238f6cbba6fb980876a9fc44b794a163d579e` plus R1 fix/tests. `TimeWheelControl.swift` SHA256 `1814c9433ee565c17a04ff6515d4fe56d9e44f9298e500cbd8bb9c48e73a2bf9`. Executable at initial install SHA256 `2a5cc6171c6f8ce70a5fd99fa7bbc5b68a96aeb29fbcdd7de23aa781960509ab`; parent continued building separate iPad tests afterward, so later DerivedData hash is not this phone's installed candidate.

Both flows use unchanged base64 `fixtures/FlightRecords/llhz-llib-via-jerusalem/flight-plan.fplnav`, existing disposable libraries `IMP04R1Phone30b` and `IMP04R1Phone90`, `NAVIGATION_FLIGHT_UI_TEST_EDITOR_ELAPSED` and `NAVIGATION_FLIGHT_UI_TEST_EDITOR_DRAFT` set respectively30/30 and90/90. Explicit default launch argument `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryL`. No amendment fixture or new bootstrap. Start leg→dismiss checklist→normal console Next ETA.

Physical seconds gestures use approximately43pt downward over0.7s for decrement and43pt upward for increment, using the current hierarchy's picker hit point. Rendered actual native row/readout inspected; fixture text alone is not counted.

| Flow | Decrement | Repeated decrement | Increment | Commit and reopen |
| --- | --- | --- | --- | --- |
| Minimum30/draft30 | Native selected30, readout00:30 | Native selected30, readout00:30 | Native31, readout00:31 | Cockpit00:31; summary Edit Revision→native31/readout00:31 |
| Minimum90/draft90 | Minutes01/native seconds30, readout01:30 | Minutes01/native seconds30, readout01:30 | Native31, readout01:31 | Cockpit01:31; summary Edit Revision→minutes01/native31/readout01:31 |

All requested app checks passed. Original full screens and hierarchies retained as `floor30-*` and `floor90-*`. Final90 flow reopening captured at approximately13:45;30 flow at13:36. Figma119:6550 owns minimum state; parent performs direct comparison/publication.

Tooling/retry notes: initial launch lost an earlier in-memory plan value and showed empty Flight Plans; diagnosed missing input, reloaded real file and relaunched before acceptance actions. Existing device-interaction session disappeared twice (Session not found; tool ActionArtifacts instance changed); recreated nonworkspace sessions without app/source modification. First30 commit was followed by console tap, which correctly toggled its open summary closed; reopened summary then Edit Revision verified saved31.90 flow used existing open summary directly. These were bootstrap/tooling/route retries, not product failures. No app crash observed.
