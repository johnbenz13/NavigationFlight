# Flight phase detection research

Research date: 2026-12-01. Status: investigation, not an accepted algorithm or implementation specification. Scope: a general aviation recording app using iOS location and optional device sensors, including offline operation. No thresholds below are validated for NavigationFlight unless explicitly identified as existing application behavior.

## Findings

Established implementations combine state, sustained evidence, asymmetric transitions and multiple signals. Neither low GPS groundspeed nor stable altitude proves ground contact. Stable altitude is compatible with level flight; low groundspeed is compatible with flight into a strong headwind. An altitude reference captured at departure cannot describe ground elevation at another airport. Terrain can add local ground context, but introduces coverage, datum and uncertainty requirements.

### Existing application behavior

The repository investigation found a landing candidate condition equivalent to `speed + speedAccuracy <= 15 m/s` and `altitude + verticalAccuracy <= departureGroundReference + 45 m`, held for 30 seconds, followed by a much slower stationary condition (`1.5 m/s`, 60 seconds). The altitude comparison is one-sided, not an absolute difference. It can reject a landing at a sufficiently higher destination and supplies little local-ground discrimination at a lower destination. This is a limitation of the reference, not evidence that those numerical thresholds should simply be widened.

Supplemental relative barometer data are recorded, but the physical detector consumes location samples rather than fused supplemental observations. The recording engine anchors relative barometer evidence to the first finite GPS altitude. No terrain-query implementation was identified in the targeted repository search; this is a search finding, not proof that no platform or external service exists.

## Inspected established detectors

### XCSoar: the closest inspected pilot-facing example

XCSoar's `FlyingComputer` has distinct takeoff and landing speed tests; the latter uses half the takeoff threshold to protect slow groundspeed flight. It accumulates movement evidence and drains it during stationary evidence, maintains candidate timestamps, and separates `flying` from `on_ground`. Valid AGL at least 300 m forces movement evidence; climbing can inhibit stationary evidence. Available airspeed also participates. Without AGL or airspeed, height above the last ground altitude reduces the speed threshold as a strong-headwind safeguard. This departure-height fallback does not establish destination ground elevation. The implementation requires time and location availability and handles elapsed-time discontinuities. Its comments and executable logic differ in places: inspect the actual timer implementation before reproducing any timing behavior. These are gliding-specific choices, not calibrated GA phone thresholds. [XCSoar source](https://raw.githubusercontent.com/XCSoar/XCSoar/master/src/Computer/FlyingComputer.cpp), [timer declarations](https://raw.githubusercontent.com/XCSoar/XCSoar/master/src/Computer/FlyingComputer.hpp).

### ArduPlane: useful architecture, substantially richer inputs

ArduPlane gates GPS movement on fix quality, combines it with airspeed and inertial stillness, and low-pass filters a flying score. Its armed/disarmed state changes the evidence needed to transition; approach and abort-landing context also affect the result. The score is called a probability in code, but that does not demonstrate statistical calibration. Its flight-controller sensors, aircraft configuration and commanded flight modes are unavailable to a typical phone app. Transfer the ideas of quality gating, history and conservative transition policy, not its constants or operational guarantees. [ArduPlane source](https://raw.githubusercontent.com/ArduPilot/ardupilot/master/ArduPlane/is_flying.cpp).

ArduCopter additionally checks filtered acceleration, vertical motion, propulsion state and optional rangefinder/weight-on-wheels. This shows how much direct landing evidence a vehicle controller can have that a phone lacks; it is not a fixed-wing GA landing detector to port. [ArduCopter source](https://github.com/ArduPilot/ardupilot/blob/master/ArduCopter/land_detector.cpp).

LK8000 search results were not used to characterize an algorithm: the attempted source path did not resolve. No peer-reviewed phone-GA detector validation or universal threshold set was established in this investigation.

## What the iOS observations mean

Apple defines `CLLocation.altitude` as orthometric height, approximately mean sea level, normally using EGM2008 and rarely DMA10x10. `ellipsoidalAltitude` is WGS84 ellipsoid height. These are different vertical references and must not be interchanged. Positive `verticalAccuracy` describes approximately one standard deviation (about 68% confidence), not a guaranteed bound; zero or negative values indicate invalid altitude. Thus adding one reported accuracy value does not create a guaranteed conservative bound. [Apple altitude](https://developer.apple.com/documentation/corelocation/cllocation/altitude), [ellipsoidal altitude](https://developer.apple.com/documentation/corelocation/cllocation/ellipsoidalaltitude), [vertical accuracy](https://developer.apple.com/documentation/corelocation/cllocation/verticalaccuracy).

`CMAltitudeData.relativeAltitude` starts at zero for the session; it cannot independently supply destination MSL or AGL. Runtime sensor availability must be checked. Absolute-altitude support cannot be assumed across the supported iPad fleet. A recorded relative barometer trace can help estimate vertical trend, but anchoring it to GPS inherits that anchor's bias. Pressure changes and cabin conditions also require evaluation rather than treating relative pressure altitude as ground truth. [Apple relative altitude](https://developer.apple.com/documentation/coremotion/cmaltitudedata/relativealtitude), [CMAltimeter](https://developer.apple.com/documentation/coremotion/cmaltimeter), [absolute altitude data](https://developer.apple.com/documentation/coremotion/cmabsolutealtitudedata).

Groundspeed is motion over the ground, not airspeed; wind makes the two differ. No GPS speed threshold by itself is a universal flying/not-flying test. [FAA Airplane Flying Handbook, ground reference maneuvers](https://www.faa.gov/sites/faa.gov/files/regulations_policies/handbooks_manuals/aviation/airplane_handbook/08_afh_ch7.pdf).

## Terrain options and offline feasibility

| Dataset | Inspected characteristics | Consequences for this investigation |
| --- | --- | --- |
| Copernicus GLO-30/GLO-90 | Global 30/90 m products; downloadable tiles; EGM2008 vertical reference; DSM includes vegetation and buildings; quality masks; free-license access with attribution obligations. | Candidate offline regional packs. Surface height is not always runway/bare-earth height. Review the actual distribution license and product metadata before shipping. |
| SRTM | Approximately 30 m posting for 1 arc-second product; one-degree tiles; WGS84 horizontal coordinates, EGM96 vertical heights; mission coverage roughly 60°N–56°S; some tiles retain voids. | Candidate downloadable fallback within coverage; requires explicit EGM96 versus GPS-height treatment and missing-data handling. |
| USGS 3DEP | US coverage at multiple resolutions; vertical reference typically NAVD88, with regional exceptions. | Useful regional option, but metadata and datum conversion are required; not a uniform global replacement. |

Sources: [Copernicus collection and access specifications](https://dataspace.copernicus.eu/explore-data/data-collections/copernicus-contributing-missions/collections-description/COP-DEM), [USGS SRTM specifications](https://www.usgs.gov/centers/eros/science/usgs-eros-archive-digital-elevation-shuttle-radar-topography-mission-srtm), [USGS DEM reference systems](https://www.usgs.gov/faqs/what-projection-horizontal-datum-vertical-datum-and-resolution-a-usgs-digital-elevation-model).

**Proposed engineering implications, not dataset guarantees:** predownload a region with a diversion margin and keep elevation lookup local during flight. Preserve dataset/version, vertical datum, missing-cell status and quality metadata. Test tile boundaries, interpolation and coordinate order. Do not replace a missing terrain result with zero elevation. Offline availability means the required tiles are actually present and readable, not merely that the provider supports downloads.

An AGL estimate requires aircraft height and terrain height in compatible vertical references. Approximate geoid heights are not automatically interchangeable merely because both are called MSL. Horizontal location uncertainty on sloping terrain can change the plausible ground elevation substantially. A single raster cell and reported GPS vertical accuracy omit that uncertainty, DSM bias and datum error. A negative computed AGL should trigger investigation/uncertainty handling rather than be interpreted as strong grounded evidence. Low AGL remains compatible with a low pass or approach.

## Candidate synthesis to evaluate

The following is a proposed research direction, not an established or approved NavigationFlight algorithm:

1. **Validate observations first.** Reject invalid accuracy values, stale or out-of-order samples and impossible elapsed-time continuity. Define whether gaps reset or suspend each candidate timer. Poor or absent evidence must not accumulate a landing duration.
2. **Maintain explicit uncertainty and transition history.** Consider airborne, possible landing, ground movement and stationary evidence separately. Preserve a known airborne state during ambiguous intervals rather than turning missing evidence into grounded evidence.
3. **Use a sustained combination.** Evaluate low ground motion together with local-ground compatibility when available and absence of credible climb/descent. Fit a robust altitude trend over a time window rather than differencing two noisy fixes. Estimate altitude spread separately from trend: low spread is supporting consistency evidence, never proof of ground contact.
4. **Use vetoes and hysteresis.** Credible climb, appreciable terrain clearance or renewed flight-like motion should cancel a landing candidate. Evaluate touch-and-go behavior before allowing a transient low-speed interval to finalize a flight. Separate confirmation delay from the estimated event timestamp.
5. **Degrade explicitly.** Compare GPS-only, GPS plus relative barometer, and terrain-assisted modes. Keep manual completion available when automatic evidence is insufficient. An airport/runway elevation can supply contextual evidence near that runway, but destination planning, proximity or airport reference elevation alone cannot prove touchdown or cover diversions/off-airport landings.

A more complex Bayesian/HMM classifier could encode the same temporal states, but was not validated by the inspected sources for this app. A transparent state machine is the first candidate worth comparing against the current detector because its failure reasons can be replayed and explained. Numerical windows, speed limits, trend tolerances, uncertainty multipliers and terrain-clearance limits remain experiment parameters.

## Evaluation before choosing an algorithm

Use independently annotated real GA traces as well as deterministic synthetic edge cases. Ground truth should distinguish touchdown, runway rollout, taxi, stop, touch-and-go and flight completion; GPS-derived labels alone would be circular. Split evaluation by entire flight, airport and device so adjacent samples do not leak into both tuning and evaluation sets.

| Case group | Required variation | Observe |
| --- | --- | --- |
| Normal arrivals | Destination far above and below departure; slow/fast taxi; delayed parking | Missed landings; touchdown versus completion delay; event-time error |
| Remain airborne | Level flight, slow flight, strong headwind, steep descent, low pass | False flight completion per flight/hour |
| Pattern operations | Go-around, touch-and-go, stop-and-go, rejected takeoff | Premature split/finalization; recovery behavior |
| Sensor faults | Jitter, biased altitude, invalid accuracy, speed unavailable, stale batches, GPS loss/reacquisition | False confidence; timer continuity; recovery delay |
| Terrain | Steep slope, coast/water, buildings, voids, missing pack, tile boundary, datum mismatch | Incorrect low AGL; availability fallback |
| Device operation | iPhone/iPad, barometer absent, different mount/orientation, engine vibration, background/lock, offline | Sensor-mode consistency; coverage and battery cost |
| Nonflight motion | Taxi-only, towing, driving with app running, parked cockpit handling | False takeoff and completed-flight records |

Compare the current detector, a GPS-only temporal baseline, and optional sensor/terrain variants using the same held-out traces. Report false completions separately from missed/delayed completions: their product costs differ. Also record unknown-state duration, manual corrections, reproducibility and per-mode coverage. Select acceptable error rates and confirmation latency with the owner before tuning; no measured result is supplied by this research.

## Owner decision after research

John approved terrain as optional supporting evidence on 2026-12-01. Terrain can
increase confidence but is not required for automatic detection; absent coverage
uses sufficient other evidence or the pilot-confirmed fallback. Terrain alone
cannot establish landing. Dataset selection, packaging and delivery scope remain
open; this decision does not select a provider or authorize a terrain subsystem.

## Unresolved decisions

- Is the intended event touchdown, landing confirmation after rollout, stationary parking, or end of recording? These need different evidence and latency.
- Which aircraft/operations must work, and how should ambiguous GPS-only flight behave?
- For optional terrain support, what delivery scope, region size, diversion margin
  and storage budget are acceptable?
- Which trace corpus and independent labels can be collected, with what device/airport diversity?
- What false-completion rate and delay are acceptable, and which manual correction behavior is required?
- Which datum-conversion and terrain-quality policy can be maintained across all supported regions?

This note establishes patterns and implementation candidates. It does not establish a safety-grade detector, endorse an algorithm, or authorize source changes.
