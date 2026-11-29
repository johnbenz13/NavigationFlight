# Flying amendments · affected-state coverage

Status: **approved by John** · 2026-11-29. John explicitly answered “approved”
to the C01–C09 coverage set and planning-only commit/push request.
[D02](design-direction-d02.md) remains the approved direction. Its frame has
not been changed. C01–C09 are additional review examples, not implementation
authorization or new Cockpit pixel contracts.

[Full coverage contract in Figma](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24)
maps new examples, preserved controls, native system presentation and device rules.
John explicitly confirmed active amended legs stay solid teal with existing
active-leg emphasis. This rule, the rendered state set and explicit reuse rules
are approved. No runtime validation or application implementation is implied.

## New examples

| Example | Exact target | Disposition |
| --- | --- | --- |
| C01 · Armed, expanded Next leg | [14:25](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=14-25), [render](../assets/figma/c01-next-leg.png) | Current `NextLegPreparationCard` structure and copy, with operational successor data. No automatic-start paragraph, separate Armed card or new indicator. Render inspected; owner approved. |
| C02 · Manual, departure committed, awaiting Start leg | [14:115](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=14-115), [render](../assets/figma/c02-manual-ready.png) | First replacement is Ready, timer not started, Start leg uses existing control. Prior leg's Checklist · Noted is hidden; checklist eligibility follows actual leg start. No Flying pencil before start. Owner approved. |
| C03 · Active replacement | [17:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=17-24), [render](../assets/figma/c03-active.png) | Solid teal with normal active emphasis; existing green Flying pencil. Manual example has no Assisted aids. |
| C04 · Identified, approaching rejoin | [17:114](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=17-114), [render](../assets/figma/c04-rejoin-identified.png) | Existing reached action; next successor is retained route. |
| C05 · Rejoined, Undo available | [19:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=19-24), [render](../assets/figma/c05-rejoin-undo.png) | Retained leg ordinary blue; existing timed Undo notice. Current-leg checklist is not inherited. |
| C06 · Debrief with GPS | [21:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=21-24), [render](../assets/figma/c06-debrief-track.png) | Original/bypassed/amended/observed-track roles; durable action history including Undo; reuse standard replay shell. |
| C07 · Debrief without usable GPS | [21:155](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=21-155), [render](../assets/figma/c07-debrief-no-track.png) | Planned routes/actions visible, no track or invented measured values/correlated position. |
| C08 · Assisted drift on | [22:24](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=22-24), [render](../assets/figma/c08-assisted-drift-on.png) | Accepted-duration minute ticks and existing thin drift reference aids. |
| C09 · Assisted drift off | [22:137](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=22-137), [render](../assets/figma/c09-assisted-drift-off.png) | Minute ticks retained; drift references hidden. |

All new renders were inspected. Source header/console text fitting defects and
an inherited Cockpit toolbar in the Debrief draft were corrected before the final
renders. UI remains editable and uses SF Pro; only discrete chart artwork is raster.
These examples specify changed map roles/data, not replacement controls. Existing
map focus, fit, follow, orientation, pan and export controls remain where they are
in the running app; an illustrative frame's omission never removes a control.
Thin drift reference aids retain their existing dashed style; they are not route
geometry. Actual amended route lines remain solid in every example.

## Inventory mapped for review

| Requirement | Affected states and existing pattern | Coverage / remaining work |
| --- | --- | --- |
| FA-01 | Unarmed draft open/hidden, incomplete, ready, stale; normal active/identified/ready leg | Preserve preparation/AP-12 and ordinary Cockpit. No operational route substitution until Armed. Existing ordinary Ready and Identified references below inspected. |
| FA-02 | Armed while approaching scheduled departure; Identify then Reach; automatic successor start; Manual awaiting Start leg | D02 covers Armed, C02 Manual Ready, C03 active replacement. Arming alone never starts timing. |
| FA-03 | Next leg closed/expanded, farther-ahead departure, first replacement, last replacement → retained successor, no successor | D02 and C01. Existing component handles values and empty eligibility. Explicitly test prefix successor versus departure successor; preview cannot mutate timing or route. |
| FA-04 | Active, identified, checklist noted/open, accepted heading/time revision, previous/next disclosures, map focus, notes | C03/C04 map states; current controls plus inspected checklist, previous-leg, heading and ETA editor references below. Bind accepted replacement values/current revisions; do not falsely label an accepted baseline as imported. Cancel keeps prior operational values. Passive inspection never changes timing. |
| FA-05 | Approach rejoin, rejoin committed, retained Ready/Active, final destination, interior versus waypoint boundary | C04/C05. Completed replacement solid teal, retained successor ordinary route styling; rebased target/cues. Manual retained Ready uses ordinary Ready pattern. Final destination has no fabricated Next leg. No repeated amendment entry after rejoin. |
| FA-06 | Departure/rejoin Undo visible, restored state, expired, invalidated, failed restoration | C05 and existing ordinary bounded Undo banner. 20 seconds real elapsed; passive map/inspection does not invalidate, later flight action does. Departure Undo restores D02, rejoin Undo restores last replacement state C04, including prior target/checklist and continuous timing. No recreated transient offer after restart. Failed durable restore keeps last confirmed state and existing error presentation. |
| FA-07 | Assisted minute marks/drift on; drift off; recovered flight; Manual without Assisted aids | C08/C09 and C03. Existing thin drift aid style; solid amended route. Accepted duration/heading drives aids; no Start now / Confirm for later controls. Recovery reconstructs captured mode, values and existing drift visibility policy. |
| FA-08 | Second activated amendment, including after rejoin | Explicitly excluded; [#255](https://github.com/johnbenz13/NavigationFlight/issues/255). Predeparture disarm/edit/rearm remains available. |
| FA-09 | Debrief with recorded track, event selection, departure/rejoin/Undo evidence; action-only/no usable GPS; export | C06/C07 extend standard Debrief map roles, preserving existing replay/export containers. Planned route evidence remains visible without usable GPS; no synthetic recorded track. GPX remains observed positions only. Event chips are a scrollable subset, not the full event schema. |
| FA-10 | Boundary save pending/failure/retry; cold recovery before/after commit; uncertain write | Native system geometry: current `.alert` in `CockpitFeatureView`, Departure/Rejoin could not be saved; Keep pending/Keep flying and Retry save; last confirmed route stays operational. No new yellow error panel. Disable duplicate commit; reconcile durable action identity before retry. Existing recovery reference below; Continue returns authoritative D02/C02/C03/C05 as appropriate. |
| FA-11 | Pencil opens accepted inspection, optional notes present/absent, dismissal | Preserve AP-12/current accepted inspection, no persistent new notes field. Historical accepted-list reference inspected for values/actions only, not its superseded dimensions. |

## Inspected existing references

These rendered PNGs were retrieved and inspected on 2026-11-29. Inspection is
reference research, not new owner acceptance or runtime validation. Historical
reference controls conflicting with the approved product are not carried forward.

| Pattern | Exact reference | Retained image / scope |
| --- | --- | --- |
| Ordinary Ready | [2:3](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-3) | [Ready](../assets/figma/reused/regular-ready.png); Start leg and not-started values |
| Ordinary Identified | [2:9](https://www.figma.com/design/o6gfoVEgyzJ0UA51d9Vi9M?node-id=2-9) | [Identified](../assets/figma/reused/regular-identified.png); normal reached action |
| Current Undo | [199:442](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=199-442) | [Undo](../assets/figma/reused/current-undo.png); banner container, not example target copy |
| Accepted inspection | [11:959](https://www.figma.com/design/JCyQhDDzCPfrrbv6SBcwKw?node-id=11-959) | [Inspection](../assets/figma/reused/accepted-inspection.png); read-only values/actions, current AP-12 sizing retained |
| Assisted aids | [13:924](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=13-924), [16:405](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=16-405) | [On](../assets/figma/reused/assisted-reference.png), [drift off](../assets/figma/reused/assisted-drift-off.png); map aids only |
| Amendment Debrief map | [15:423](https://www.figma.com/design/7RYloAn7AntwSMe3zz5F4B?node-id=15-423) | [Map roles](../assets/figma/reused/amendment-debrief.png); old two-amendment example and console excluded |
| Standard Debrief | [73:321](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=73-321) | [Standard shell](../assets/figma/reused/standard-debrief.png); preserve replay/export controls |
| Action-only Debrief | [95:522](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=95-522) | [No track](../assets/figma/reused/action-only-debrief.png); needs scoped amendment geometry extension |
| Secondary layouts | [26:2](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-2), [26:176](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=26-176) | [Landscape](../assets/figma/reused/cockpit-landscape.png), [phone](../assets/figma/reused/cockpit-phone.png); existing layout patterns, not new pixel contracts |
| Checklist expanded | [198:250](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=198-250) | [Checklist](../assets/figma/reused/checklist.png); current-leg snapshot and normal noting flow |
| Previous leg expanded | [198:320](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=198-320) | [Previous leg](../assets/figma/reused/previous-leg.png); completed operational facts, read-only |
| Heading revision | [199:607](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=199-607) | [Editor](../assets/figma/reused/revision.png); current structure, accepted baseline for replacement legs |
| ETA revision | [199:323](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=199-323) | [Editor](../assets/figma/reused/eta-editor.png); existing validation/commit/cancel |
| Position Check entry | [9:271](https://www.figma.com/design/hllTgfGTAG4cEXyqiDesSu?node-id=9-271) | [Reference](../assets/figma/reused/position-check.png); control pattern only, current Cockpit shell preserved |
| Recovery entry | [38:275](https://www.figma.com/design/ZrGA7ZuOACWtXA4mR7cwdc?node-id=38-275) | [Recovery](../assets/figma/reused/recovery.png); existing Continue/End presentation |
| Shared disclosure row | [phone 207:876](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=207-876), [landscape 207:961](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=207-961) | [Phone](../assets/figma/reused/disclosures-phone.png), [landscape](../assets/figma/reused/disclosures-landscape.png); current adaptive containers and horizontal disclosure scrolling |
| Debrief secondary layouts | [95:1088](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=95-1088), [95:1288](https://www.figma.com/design/OSPuLyy5Qtde2iajUNeWDL?node-id=95-1288) | [Landscape](../assets/figma/reused/debrief-landscape.png), [phone](../assets/figma/reused/debrief-phone.png); retain existing replay placement and action scrolling |

## Open frontier

Review C01–C09 and the explicit reuse rules as a set. Secondary device coverage
reuses the inspected current adaptive patterns; new amendment-specific phone or
landscape renders have not been produced and runtime parity is not claimed.
Preserve supported text scaling, wrapping/scrolling for long endpoint, frequency
and note content, keyboard avoidance, contrast, touch targets and Reduce Motion.
Boundary labels must remain legible and clear of controls. No animation infers a
departure or rejoin. iPhone landscape, screen-reader-only scope and maximum
accessibility sizes on small iPhones remain excluded by repository policy.

The repository workflow requires an immutable product-spec permalink for the
paired baseline. John authorized committing and pushing this planning-only
checkpoint; the Figma index records its resulting permalink after publication.
Historical source links remain provenance only. Approved PNG bytes are retained
by the SHA-256 manifest; the full-state approval applies to C01–C09 and their
written reuse rules, not superseded D01 or intermediate renders.

No new build, tests or simulator run accompanies these planning artifacts.
Technical approval and ticket publication follow full design agreement.
