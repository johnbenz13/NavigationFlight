# Issue 272 device verification

2026-12-03, AP01 iPad 11 Reference, simulator UUID `07C2B017-8241-45BD-B859-E82C930C634F`, portrait, default text size, light appearance.

Installed existing Debug-iphonesimulator/NavigationFlight.app from DerivedData after the parent reported the 14:03:17 build succeeded. No source edits or test runs performed by this device agent. Launched a disposable UI-test library using the existing completed-summary plan transformation, ready position state, completion actions stopped, normal completed-summary fixture, continuation eligible. Fixture is synthetic: the normal mode here renders partial GPS coverage. No Figma comparison or visual acceptance is claimed.

- `ipad-full-summary`: full 834×1194 app window, Return 50.5pt, Continue 50pt, Open Debrief 50.5pt tall.
- `ipad-summary-494x946`: live resized summary, actual hierarchy 494×946. All three actions visible, heights 50.5/50/50.5pt.
- `ipad-summary-495x604`: live resized summary, actual hierarchy 495×604. All three actions visible, heights 50.5/50/50.5pt. Details scroll viewport 463×58pt.
- `ipad-summary-495x604-details-scroll`: actual swipes move details content while Return, Continue, and Debrief remain fixed. The constrained viewport shows portions of taller metric cards during scrolling.
- `reduce-motion-on`: actual Settings > Accessibility > Motion switch value 1, enabled by tapping its hierarchy hitPoint. Initial value was 0.
- `ipad-summary-reduce-motion`: summary after activating the app with actual system Reduce Motion enabled.
- `ipad-continued-reduce-motion`: tapped summary Continue hitPoint (519.5,420.5). Summary closes; cockpit says Navigation complete · Recording continues; leg timer remains 30:00; continuation action disappears. No checklist-save warning in final installed build.
- `reduce-motion-restored-off`: actual Settings switch restored to value 0. Other settings untouched.

Every PNG has a matching losslessly compressed hierarchy text file (.txt.gz). Screenshots were opened at full resolution by the device agent; parent must inspect independently.

Replacement-flow exploration: returned from a freshly ended eligible Flight into cockpit and opened Flight Plans. Disposable fixture library has no saved plans. More offers Downloads and Settings. No replacement was performed; importing a plan is prerequisite in this disposable library. Replacement UI behavior remains unverified by this session.

The parent separately identified a regular portrait eligible-cockpit layout clipping issue and is updating it; these summary/Reduce Motion artifacts predate that final console-only adjustment.

## Final build follow-up and real replacement

Installed the parent’s 14:09:22 final build and launched a new disposable library with `NAVIGATION_FLIGHT_UI_TEST_LIBRARY_PLANS` seeded using the same completed-summary plan. Expanded to full 834×1194 window using the system Zoom control.

- `ipad-final-eligible-cockpit`: returned from summary, ended eligible cockpit. Continue This Flight frame 176×64pt; View Flight Summary frame 208×50.5pt ending at y1155, fully visible. Both controls are untruncated.
- Real UI sequence: Flight Plans tab → Coastal training navigation row → scroll inspection → Flight Actions / Restart Flight… → Restart this Flight? / Restart.
- `ipad-replaced-ready-flight`: resulting cockpit READY, leg timer 00:00 / Not started, Prepared · Sensing, Start leg visible. Neither Continue This Flight nor View Flight Summary is present in the hierarchy. This replaces the previous Flight using the same plan.

This follow-up resolves the earlier disposable-library replacement limitation. Session ended. System Reduce Motion remains restored OFF.
