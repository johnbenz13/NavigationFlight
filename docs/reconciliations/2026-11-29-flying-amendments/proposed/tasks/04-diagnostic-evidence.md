<!-- navigationflight:flying-amendments:diagnostic-v2 -->

# Export enough evidence to explain an amended Flight

Breakdown approved by John · 2026-11-29; creation explicitly requested as an
implementation child of [#212](https://github.com/johnbenz13/NavigationFlight/issues/212).
Approved future technical contract; implementation authorization remains separate.

## User story

As a pilot, I want to export enough evidence to explain my amended Flight. Using
the existing export flow, I receive a valid diagnostic file containing the accepted
route, values, reported actions and corrections so a reviewer can reconstruct the
route history. GPX continues to contain only recorded positions.

**Outcome:** diagnostic export of an amended Flight succeeds and round-trips the
accepted route, action history and Undo through a validated portable format,
without turning planning geometry into GPS evidence.

**Requirements:** FA-09, FA-10 and FA-06 history links.
**Authority:** [approved product](https://github.com/johnbenz13/NavigationFlight/blob/46de2ac82d85a04efababed1f82253546667eac5/docs/features/IN-FLIGHT-ROUTE-AMENDMENT_SPEC.md)
· [approved technical agreement TD-04 and FT-14/16](https://github.com/johnbenz13/NavigationFlight/blob/e0bd553c9928f11b08722f6eac8af9f46d78087a/docs/reconciliations/2026-11-29-flying-amendments/proposed/technical-agreement.md).

## Evidence and compatibility contract

`FlightEvidenceMapper` currently emits ID-only confirmation/replacement payloads
and amendment/presentation event kinds that the local `FlightEvidenceCore`
`DiagnosticBundleCodec` rejects. Fix the complete mapper→codec→staged-file decode
path, not only in-memory mapping or a whitelist without accepted geometry.

Introduce portable diagnostic **version 2**, distinct from recording schema5.
Write new diagnostic exports as v2, including ordinary recordings. Preserve strict
v1 encode/decode interfaces and fixtures; add a supported-version decode entry
point returning a versioned result. Old readers reject unsupported v2 explicitly;
they must not silently drop unknown route facts or mislabel a bundle as v1.
Do not change imported `.fplnav`, track-sample, recording or GPX formats here.

V2 retains the existing evidence envelope/source plan, recording/context, closure,
ordered stable event IDs/times/origins and observed track segments. Encode normalized
accepted amendment facts: Flight/amendment/leg/stop IDs, source occurrence/fraction,
departure/rejoin boundaries, replacement geometry, heading/duration, captured
entry/navigation modes, optional cues/notes and provenance. Preserve activation
progression facts, pending replacement/cancel, explicit original-destination bundled
action, rejoin and linked Undo/group identity. No unconfirmed draft/unsaved editor
state or recalculation from Settings/estimator. Missing legacy facts stay missing.

Consume `RouteBoundaryJournalProjection` from #210 to interpret group/link/identity
semantics consistently with recovery. Portable DTOs remain independent of app
storage DTOs. Add strict v2 kind/key/type/value/link validation, including the known
empty `cockpitPresentationChanged` payload. Validate finite coordinates, durations,
route ordering, uniqueness and event references. Unknown malformed facts fail
explicitly. Keep v1 validation unchanged rather than changing its version constant.

Update `DiagnosticBundleExporter` to encode v2 and decode the staged file through
supported-version dispatch before atomic publication. Keep existing progress,
cancellation, cleanup and export UI behavior. Validate the real published artifact.
Existing GPX serializes only observed track segments, sample times and gaps; zero
track does not become a route line or a GPS-confirmed action.

**Inspected source:** `064f3bc1816467d2106aafda7681c2d0c236db2d`, unchanged in
approval commits: `Data/Recording/FlightEvidenceMapper.swift`,
`DiagnosticBundleExporter.swift`, `GPXExporter.swift`, `FlightRecordingStore.swift`,
`FlightEvidenceCore/Sources/FlightEvidenceCore/FlightEvidenceBundle.swift` and
`DiagnosticBundleCodec.swift`; relevant tests in `DiagnosticBundleExporterTests`,
`GPXExporterTests` and `FlightEvidenceCoreTests/DiagnosticBundleCodecTests`.
V2 types/version dispatch are proposed additions; existing v1 public methods must
remain usable. Do not add a third-party dependency or broaden permission flows.

## Design applicability and fixture

No visual redesign or new screen is needed: acceptance is exported bytes, typed
decode results, errors and unchanged export interactions. The existing
`FlightExportView` and [approved preserved-control rules](https://www.figma.com/design/xWhkbk6rNMsqXG8oSLUoLQ?node-id=23-24)
govern progress/cancel/error/share presentation. If implementation discovers a
required visible change, resolve it against that contract before editing UI.
Debrief visual changes belong to the sibling child, not this ticket.

Use closed/active/recoverable synthetic snapshots with original A→B→C→D→E,
accepted C→X→D, optional values/notes/provenance, predeparture replacement/cancel,
scheduled departure/rejoin, linked Undo and re-report. Include full/gapped/no
track, normal presentation-change events and untouched v1 fixture bundles. Inject
export progress gates and cancellation instead of sleeping. No private Flight or
live aircraft location is required.

## Acceptance and verification

- [ ] **AC1** Actual exporter succeeds for amended and ordinary snapshots with their real mapped event kinds, including `cockpitPresentationChanged`; staged/published decode identifies v2 and validates metadata. FT-14.
- [ ] **AC2** Export/decode reconstructs accepted geometry/values/modes/provenance, route occurrence and durable action/Undo/group links exactly, with stable IDs/order and original source plan. Missing/unconfirmed facts are not invented. FT-14.
- [ ] **AC3** Existing explicit v1 encode/decode fixtures remain valid; supported-version decoding handles v1/v2; unknown versions/kinds/keys, invalid values/geometry/link/order and duplicate identities fail explicitly. FT-14.
- [ ] **AC4** Cancellation/failure before publication removes partial artifacts, preserves recording evidence and never shares an invalid file; unchanged progress/error/cancel UI behavior is checked through existing export tests. FT-14.
- [ ] **AC5** GPX sample coordinates/times/segments/gaps remain unchanged by amendment actions; action-only input adds no planned route as track. FT-16.
- [ ] **AC6** Portable/public compatibility and fact mappings are documented; retained synthetic output and test evidence map all criteria before closure after merge. Any visible change requires exact existing-pattern evidence and owner acceptance.

Use Swift Testing exporter/mapper/package codec suites, decoded-field assertions
and parsed GPX output; include disk-reopened schema5 input from #210. Unit/package
checks and Xcode `BuildProject` belong to separately authorized implementation;
run affected export UI checks if touched and `git diff --check`. No validation
commands execute merely because this planning ticket exists.

**Blocked by:** #210 for shared journal interpretation and real schema5 Undo
fixtures. No dependency on the Debrief child or #211; it exports source evidence,
not Debrief view models. Can land independently after #210.

**Exclusions:** new export/share UI, replay transport, recording schema mutation,
GPS inference/correlation changes, changed GPX semantics, second independent
activation or arbitrary extensible payload acceptance.

**Tracker delivery:** make this a native child of #212. Closure fulfills the
portable evidence and GPX regression portion; parent #212 also requires the
Debrief sibling and its explicit visual acceptance. Do not close #212 early.
