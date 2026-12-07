# Navigation Flight map downloads and selection

Product agreement approved by John · 6 December 2026

[Original product approval baseline](https://github.com/johnbenz13/NavigationFlight/blob/d1b8254eb894e007dd91ee7ae41c8eb4d48735c9/docs/features/NAVIGATION-MAP-DOWNLOADS_SPEC.md)

Navigation Flight pilots can prepare for flights beyond the bundled North map by downloading Compact or Full detail maps for North, South or All Israel. In Cockpit the pilot explicitly chooses the active navigation map, including when offline.

## Baseline and agreed direction

- **More → Downloads** is the existing app screen for Israel AIP chart updates. It already shows the offered edition and size, asks for confirmation, and presents progress, cancellation, verification and retry. Navigation maps join that screen in their own section. [Downloads source on main](https://github.com/johnbenz13/NavigationFlight/blob/67f1842ffddad2fb72dcfd54f41e57f84b434c85/NavigationFlight/Features/Downloads/AIPDownloadsView.swift), [existing iPad Downloads evidence](https://github.com/johnbenz13/NavigationFlight/blob/67f1842ffddad2fb72dcfd54f41e57f84b434c85/docs/evidence/issue-282/ipad-downloads/4CC8424F-87BB-42E8-8B6B-42E7DACA4D85.png)
- Add a layers icon alongside the map controls at the top right of Cockpit. The existing quick-focus buttons appear after map interaction and then auto-hide. The first release keeps the current bundled North map for offline first use and fallback. [Cockpit source on main](https://github.com/johnbenz13/NavigationFlight/blob/67f1842ffddad2fb72dcfd54f41e57f84b434c85/NavigationFlight/Features/Cockpit/CockpitView.swift), [map resource and current zoom limits](https://github.com/johnbenz13/NavigationFlight/blob/67f1842ffddad2fb72dcfd54f41e57f84b434c85/NavigationFlight/Map/OfflineAviationMapView.swift)
- A **navigation map** is the background beneath the app’s route and other flight overlays. A **map area** names its geography. A **detail level** distinguishes Compact from Full detail. The **active map** is the one navigation map the pilot’s current selection displays. **Bundled North** is the map shipped in the app and is a distinct choice from the downloadable North maps.

## Downloads

1. **NMD-01** — Downloads shows navigation maps separately from Israel AIP charts. It lists North, South and All Israel, with the detail level and download size visible before confirmation. AIP chart offers, installation, offline use and Open Charts retain their existing behavior.
2. **NMD-02** — A download begins after the pilot confirms the area, detail level and size. Downloads shows transferred bytes against the total, offers Cancel during transfer and shows a separate verification state. A completed download is marked as installed and available offline after the app verifies its exact file size and SHA-256 and can use it as a local map. The active map stays selected when any download finishes.
3. **NMD-03** — Cancellation, interruption, connection failure, insufficient storage and failed verification leave installed maps available. A failed or incomplete archive cannot be selected. Downloads identifies the failed attempt, distinguishes what the pilot can do about it and offers retry. Retrying the same item yields one installed copy of that area and detail level. Installed maps and Bundled North remain available when the release host cannot be reached.
4. **NMD-04** — Downloads identifies installed maps and lets the pilot remove each one to recover storage. Confirm removal by map area and detail level. The confirmation also identifies the fallback when removing the active map. Removing an inactive map preserves the selection. Removing the active map selects Bundled North and explains the change. Bundled North is always available as a local choice.
5. **NMD-05** — A pilot can keep Compact and Full detail installed for the same area and remove either independently. A pilot replacing North Compact with North Full detail can download Full detail, explicitly select it in Cockpit and then remove Compact. Keeping both trades storage for the ability to switch detail levels offline.
6. **NMD-06** — Start one map transfer at a time. It continues when the pilot leaves Downloads and can continue while the app is backgrounded or the screen is locked, as iOS permits. Returning to Downloads shows the actual current state. If the system ends the transfer, the pilot can retry. Byte-level resume is outside the first-release promise. Use the device’s existing network settings and the size confirmation for each transfer.

| Map area | Compact · zoom 8–13 | Full detail · zoom 8–14 |
| --- | ---: | ---: |
| North | 126 MB | 329 MB |
| South | 108 MB | 263 MB |
| All Israel | 215 MB | 543 MB |

Sizes are rounded decimal MB. Use the six Flight PMTiles entries from immutable release `navigation-2026-qgis-1`. The manifest SHA-256 is `fc7b970988883aaf24d5ea43ebb94a1ac4b89dccfdac256d158c552d8fc01c7b`. The saved release record reports anonymous verification of all assets. This session checked the local manifest against that checksum and used it to confirm the sizes and zoom ranges. [Public release](https://github.com/johnbenz13/fplnav-downloads/releases/tag/navigation-2026-qgis-1), [public manifest](https://github.com/johnbenz13/fplnav-downloads/releases/download/navigation-2026-qgis-1/manifest.json)

## Select and use a map offline

1. **NMD-07** — The layers icon opens a chooser that identifies the active map by area and detail level, or as Bundled North. Pilots can select Bundled North or any installed map while offline. Dismissing the chooser preserves the current selection. When Bundled North is the only choice, the chooser provides a way to reach Downloads using normal app navigation.
2. **NMD-08** — Changing maps preserves the route, overlays, Flight progress, timing and camera position and orientation. Preserve zoom within the chosen map’s range and adjust only as needed at its limit. Full detail makes zoom 14 accessible. A selected area stays active as the pilot pans across its coverage boundary. Outside its coverage, the route and overlays remain visible where available. The pilot retains control of map selection.
3. **NMD-09** — A first launch without connectivity uses Bundled North wherever the active map is drawn. On relaunch the app restores the last selection if the installed archive is readable. A missing or unreadable active archive switches to Bundled North, names the affected map and makes redownload available. If a newly chosen map fails to open while the previous map is still usable, keep the previous map and explain the failed choice.
4. **NMD-10** — The layers control follows the existing top-right controls’ reveal and hide behavior. Keep an open chooser available until the pilot selects or dismisses it. Use the same top-right control availability during route amendment as for the existing quick-focus buttons.
5. **NMD-11** — The saved active map is shared by the Cockpit map and preflight Flight Plan review map. The pilot changes it from Cockpit. Flight completion and debrief keep their current map behavior for this release.

## Bundled North comparison

| North archive | Exact bytes | Zoom | Declared WGS84 extent, west / south / east / north |
| --- | ---: | --- | --- |
| Currently bundled on `main` | 148,764,919 | 8–13 | 34.0706258 / 31.1825535 / 35.9437947 / 33.4347366 |
| Release North Compact | 125,999,398 | 8–13 | 34.1119933 / 31.2659032 / 35.9035373 / 33.3532293 |

The release archive saves 22,765,521 bytes (15.3%). Its declared extent is narrower on all four sides, about 9 km inward at both the north and south edges. The bundled archive was matched to the `main` LFS pointer by SHA-256 before reading its PMTiles header. The release extent is from the manifest. Extents describe bounding rectangles. A future starter replacement needs an actual coverage and legibility comparison using representative routes and edge areas. [Bundled archive on main](https://github.com/johnbenz13/NavigationFlight/blob/67f1842ffddad2fb72dcfd54f41e57f84b434c85/NavigationFlight/Resources/Maps/navigation-north.pmtiles), [release manifest](https://github.com/johnbenz13/fplnav-downloads/releases/download/navigation-2026-qgis-1/manifest.json)

## Editor V10 import in this delivery

**FPL-01** — This delivery includes import of valid Editor exports in the released V10 schema through the existing Flight Plans flow. Preserve V5, V7, V8 and V9 import and saved-plan behavior. A V10 plan opens and can be loaded explicitly offline, with its original bytes available after relaunch. Import leaves the active map and Flight in place. The map ID must satisfy the released V10 schema. A schema-valid ID unknown to Flight still permits import. EDITOR-01 can ship alongside the map work and has no dependency on the manual map tickets. [Released V10 contract](https://github.com/johnbenz13/fplnav-spec/blob/db819b3b06ce03720965eb3c5fcde1031d7dc2b3/packages/fplnav-spec/docs/FORMAT-V10.md), [Flight decoder baseline](https://github.com/johnbenz13/NavigationFlight/blob/67f1842ffddad2fb72dcfd54f41e57f84b434c85/NavigationFlight/Data/FPLNav/FPLNavDecoder.swift)

## Separate work

- **Editor map recommendation.** After V10 import, recognize the saved `workspace.selectedMapId` as a map area and offer the pilot an explicit choice to select an installed map or download the area. The current map stays selected until the pilot chooses to switch. An unknown ID, or an older saved plan without a usable map ID, yields no recommendation. Track this separately from the current delivery. The Editor rollout was delivered in PR #224. [Editor rollout](https://github.com/johnbenz13/ppl-navigation-editor/pull/224)
- **Format compatibility and release policy.** Audit version support and differences across Flight, Editor and the shared schemas, then implement a rollout and compatibility policy before wider distribution. [Navigation Flight backlog #291](https://github.com/johnbenz13/NavigationFlight/issues/291)
- **Legacy map adoption.** `fplnav-spec` #12 owns the baseline bundled-map adoption work. [Legacy map adoption issue](https://github.com/johnbenz13/fplnav-spec/issues/12)

## Figma

John approved iteration **01 · Downloads direction** on 6 December 2026. The iPad Pro 11-inch portrait frame adapts the current Downloads layout, with the Israel AIP charts card above Navigation maps. Map rows are grouped by area and show both sizes before download. South Compact serves as the installed example. The frame uses editable layers with Apple iPadOS components, typography and colors. [Stable Figma file](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI), [approved iPad portrait direction](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=3-176), [direction review index](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=4-436)

| Direction element | Requirements illustrated | Figma node |
| --- | --- | --- |
| Existing charts card and separate Navigation maps section | NMD-01 | [Israel AIP charts](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=4-416), [Navigation maps](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=4-429) |
| Available map rows | NMD-01, NMD-02 download entry, NMD-05 | [North](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=4-458), [All Israel](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=4-492) |
| Installed example and Remove entry | NMD-04 removal entry, NMD-05 | [South](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=4-475) |
| Offline starter | Bundled map aspect of NMD-09 | [Bundled North](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=4-431) |

### Expanded coverage

Status **approved**, iteration **02 · Expanded coverage**, approved by John on 6 December 2026. This iteration extends the approved Downloads direction into transfer, removal and recovery. The Cockpit layers icon is below the top-right quick-focus buttons. The open chooser is anchored beside those controls on iPad and uses a bottom sheet on iPhone. The active row uses a checkmark and the word **Active**. Changes to the map source are shown with illustrative chart crops and Flight data. [Approved Figma review index](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=13-456)

| Requirement | Designed states and reference nodes |
| --- | --- |
| NMD-01 · Separate charts and maps, sizes before download | [Approved iPad portrait](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=3-176), [iPad landscape and iPhone layouts](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=9-87), [scrolled landscape with persistent Back to More](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-269), and [iPhone scrolled to All Israel](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=9-288). Keep the existing AIP chart interactions. |
| NMD-02 · Confirm, transfer, verify and install | [Download confirmation, transfer with Cancel, verification and installed result](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=9-386). Dismissing the confirmation returns to the catalog. Completion leaves the active map selected. |
| NMD-03 · Recovery and continued offline use | [Cancellation, interruption, connectivity, storage, verification, installation and catalog failures](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=9-438). The status identifies the affected map or catalog and gives the relevant retry path. |
| NMD-04 · Remove a map | [Inactive removal, active removal with advance fallback notice, and removal failure](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=9-506). Cancel returns to the installed list. |
| NMD-05 · Keep either or both detail levels | [South Compact and Full detail installed together](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-269), with a separate Remove action for each. The [full chooser](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-559) shows both levels as separate entries. |
| NMD-06 · One map transfer and re-entry | [In-progress re-entry with other map Download actions disabled and the active transfer cancelable](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=9-561). The device lifecycle and retry outcomes are annotated there. |
| NMD-07 · Choose explicitly while offline | [iPad portrait and landscape chooser and iPhone 16 Pro sheet](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-368), [Bundled North only with Open Downloads](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-783), and [return to the map after selection](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-871). Close or dismiss to retain the active choice. |
| NMD-08 · Keep map and Flight context | [Before and after selection, plus a coverage edge with route overlays visible](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-667). [Camera and zoom rules](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-1308) specify adjustment from zoom 14 to 13 for Compact or Bundled North while preserving position and orientation. |
| NMD-09 · First use, restoration and fallback | [Bundled-only](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-783), [restored offline, missing or unreadable active archive, and failed new choice](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-1054), and [explicit redownload after fallback](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=13-447). |
| NMD-10 · Layer control availability | [Quick-focus controls hidden and shown, chooser held open, and controls suppressed during route amendment](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-667). The existing quick-focus timing and amendment rules govern the layers icon. |
| NMD-11 · Share the map with Flight Plan review | [Preflight Flight Plan review drawing the chosen navigation map and retaining Fit route](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-1257). The completion and debrief workflows keep their existing designs. |

The rendered direction and expanded designs were inspected for iPad Pro 11-inch portrait and landscape and iPhone 16 Pro portrait at default text size. The iPhone 16 portrait width check shows all seven chooser rows. Scroll positions, control placement, 44-point chooser targets, and the text-plus-checkmark selection treatment are represented in Figma. Runtime accessibility, resizing, localization when relevant, and motion behavior remain for implementation validation under the repository scope. [iPhone 16 portrait width check](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=13-102), [Navigation Flight Figma project](https://www.figma.com/files/folder/676737789), [product and Figma workflow](https://github.com/johnbenz13/NavigationFlight/blob/67f1842ffddad2fb72dcfd54f41e57f84b434c85/docs/workflows/PRODUCT-SPEC-FIGMA-WORKFLOW.md)

### Iteration 03 · Native navigation and shared actions

John approved Iteration 03 on 7 December 2026. Use it as the implementation design baseline for the navigation and action treatments in this table. Iteration 02 supplies the remaining workflow and state coverage. The shared foundations first delivery supplies the Large content button roles. The platform owns the Back, tab and sidebar presentation, chooser Close and confirmation alerts. The AIP chart card keeps its current Check again treatment. [Approved Iteration 03 index](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=30-1139), [pinned shared foundations spec](https://github.com/johnbenz13/NavigationFlight/blob/932213ba806274f086d3a551a9f10dd4b92c6d15/docs/features/SHARED-VISUAL-FOUNDATIONS-AND-ACTIONS_SPEC.md), [first-delivery button gallery](https://www.figma.com/design/FDSRcz1yl7bkSoziKvGzQ1?node-id=77-47)

| Region | Approved design |
| --- | --- |
| Downloads | The iPad leading **Back to More** and floating tabs share one row. In portrait the open sidebar covers and dims the detail view. The large Downloads title follows the native content margin. Regular landscape represents the persistent sidebar, and iPhone shows the pinned Back with the inline title on scroll. [iPad portrait with sidebar open and closed](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=27-574), [iPad landscape and iPhone](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=27-857) |
| Flight Plan review | Native chevron-only Back aligns with the iPad tabs and with the centered iPhone title. The content follows the shared first-delivery treatments for Load into Cockpit and Remove from Flight Plans. [Flight Plan review layouts](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=29-1139), [shared Flight Plan reference](https://www.figma.com/design/BjpTMuX6RmEE7Ifs59Al7M?node-id=161-17) |
| Cockpit chooser and recovery | The chooser uses the native glass Close control. Open Downloads and recovery actions use their shared content button roles. [Chooser layouts](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=29-1572), [iPhone 16 width check](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=31-1072), [Cockpit recovery](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=29-1981) |
| Downloads actions | Use Large secondary bordered, plain cancel, and destructive content roles as shown. Use the corresponding native alert roles for confirmation and cancellation. [Shared map action roles](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=30-898), [native confirmations](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=30-935), [retry and redownload](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=30-1046) |

## Approval and handoff

| Stage | Status |
| --- | --- |
| Product agreement | Approved by John on 6 December 2026. The owner accepted all four review decisions in this chat. |
| Figma direction and complete coverage | John approved iterations 01 and 02 on 6 December 2026 and Iteration 03 on 7 December 2026. |
| Technical agreement | Approved by John. The design covers disk-backed transfer, staging, verification and offline restoration. [Approved technical design](../technical/NAVIGATION-MAP-DOWNLOADS-TECHNICAL-DESIGN.md) |
| Ticket review | John accepted the breakdown and approved Iteration 03 as the design baseline for the affected ticket contracts. The delivery consists of MAP-01 through MAP-05 and EDITOR-01. |

The app baseline for this agreement is `main` at `67f1842ffddad2fb72dcfd54f41e57f84b434c85`.
