# R3 chart-only mockup inputs

These are off-screen Figma content assets, not application or simulator evidence.
The UI, route, track and endpoint tags remain separate editable Figma layers.

From the repository root, with the installed `pmtiles` CLI and Xcode Swift tools:

```sh
python3 docs/evidence/issue-271/layout-proposal/chart-source/prepare-charts.py
swift docs/evidence/issue-271/layout-proposal/chart-source/render-charts.swift
```

The scripts read the bundled archive and write temporary results under
`/tmp/r3-chart-source`. They do not change app resources. The renderer checks that
each final viewport is opaque. Disabling edge antialiasing avoids fractional
coverage seams between adjacent tiles; image sampling uses one uniform scale.

`provenance.json` records the archive and tile hashes, Web Mercator origin/scale,
synthetic coordinates, planned and recorded overlay points, PNG hashes and exact
2× dimensions. The two East/West mockups use synthetic planned points labelled
West and East. Other coordinates come from the existing synthetic summary fixture.
The 5 pt planned-route offset is expressed in viewport points, not added
raster artwork. Partial track omits the connection between points1 and2.

Archive-header bounds are source metadata, not proof that every location inside
that rectangle has chart pixels and not a new product coverage rule. The first
reference bitmap was insufficient for these extents; its margins must not be
interpreted as actual chart boundaries. No outside-coverage state is proposed.

`figma-readback.json` records the final six chart rectangles, editable paths/tags,
font families and absent unsupported legend. Runtime MapLibre camera behavior,
scrolling, device interaction and human paired approval remain pending.
