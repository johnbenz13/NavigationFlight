# MAP-01 local raster renderer proof

[Issue #293](https://github.com/johnbenz13/NavigationFlight/issues/293) uses the real
Cockpit and MapLibre Native iOS 6.31.0. The Debug-only harness generates synthetic
Compact and Full PMTiles v3 archives in the app's temporary directory. Compact
has an amber grid at z12–13 and Full has a teal grid at z12–14. Both have an
identifiable east edge. All test inputs are local at runtime.

## Reproduce on iPad

Use an iPad Pro 11-inch simulator in portrait at the default text size. Run the
Routine UI test `testLocalRasterSwitchingPreservesFlight`. For the separate
operational route regression, run `testArmedOperationalRouteSurvivesStyleReload`.

```sh
scripts/build.sh -testPlan Routine -destination 'platform=iOS Simulator,id=<iPad UDID>' \
  -parallel-testing-enabled NO -resultBundlePath /path/to/results.xcresult \
  -only-testing:NavigationFlightUITests/NavigationFlightUITests/testLocalRasterSwitchingPreservesFlight \
  -only-testing:NavigationFlightUITests/NavigationFlightUITests/testArmedOperationalRouteSurvivesStyleReload test
```

If an independent unit-test compile failure prevents running either UI test,
use a local copy of the Routine test plan in Xcode with only the
`NavigationFlightUITests` target enabled. Keep the Routine selection and launch
environment. Preserve the resulting `.xcresult` and use
[the UI evidence exporter](../../../scripts/UI-EVIDENCE.md) to recover the
`293-*` screenshot attachments. `293-state-*` attachments contain the actual
camera, Flight, sources, layers and MapLibre event observations at each step.

For hands-on inspection, set `NAVIGATION_FLIGHT_UI_TEST_RASTER_PROOF=1` on a Debug
launch of the existing Cockpit fixture. Start its Flight and use **Raster proof**
at the bottom right of the map. Map taps and pans retain their usual behavior.
Full detail enables z14. **Frame covered area** moves to the known covered
viewpoint. Selecting Compact from z14 exercises the clamp. Use **Pan to coverage
edge** to see the raster end while the route continues. **Pan beyond coverage**
uses a blank viewport where the three candidate faults can be compared without
moving the camera. After selecting a new raster, use **Deliver old tile error**
to replay a superseded request in the same style. Select Full detail and frame
the covered area at z14, then reload the style to verify the selected fixture and
request survive. Use **Deliver old tile error** again to replay the prior style's
callback through the same handler as real tile events.

## Renderer contract for MAP-04

- Preserve the live map, its camera owner, and the existing operational layers.
  Insert the candidate raster beneath the route. Scope each attachment to the
  originating selection request and style generation. Reinstall the committed
  descriptor when a new style loads, and apply only the required zoom clamp.
- Use one bounded, known in-coverage tile read/decode independently of the
  current viewport as part of local readiness. The fixture probe reads the v3
  header, bounded root and one PNG at the fixture's maximum zoom. It is limited
  to these one-root, uncompressed fixtures. The production store owns verified
  releases, compressed directories and archive integrity.
- Treat MapLibre style, source and tile callbacks as renderer observations.
  Correlate data with the active attachment before handling it. A source change,
  successful parse or tile error does not by itself prove archive readiness or
  unavailability. Confirm current runtime failures against the active local
  archive before initiating fallback.
- Keep the previous raster attached through the candidate probe. In this proof,
  the missing file, a truncated tile data section and complete-length invalid PNG
  all fail before insertion. The stale error is explicitly injected. This
  fixture proves the decision and attachment seams. Production choice, notices
  and persistence are part of MAP-04.

The approved visual references are
[post-selection Cockpit](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-871),
[coverage edge](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-938) and
[failed choice retaining the previous map](https://www.figma.com/design/XTaW450lgLA7pB0odXlUsI?node-id=12-1180).
These iPhone reference frames document renderer layering and continuity. The
regression captures the actual iPad Cockpit and the synthetic imagery.
