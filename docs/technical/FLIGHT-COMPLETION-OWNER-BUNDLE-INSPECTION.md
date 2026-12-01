# Owner flight bundles — inspection for completion planning

Date: 2026-12-01. Read-only inspection of six owner-supplied JSON diagnostic
bundles. No app code or replacement detector was executed. This is data
inventory and descriptive analysis, not independently labelled validation.
Raw bundles remain in the supplied attachment location; none were copied into
the repository or public fixtures. Hashes identify the inspected inputs.

## Available evidence

All six contain timestamped coordinates, GPS altitude/speed observations, reported
accuracy, ordered events and original plan evidence. Detector policy context is
retained only where present (version 1); absent policy cannot be reconstructed
as fact from current defaults. Some measurements are missing within the degraded
recording.
Four contain barometric altitude; two return recordings contain none. Device
heading is present in some recordings but is not aircraft attitude or airspeed.
No independent touchdown/parking annotation was supplied with these bundles.

31,974 samples total. Five bundles have one approximately 1 Hz segment without
inter-sample gaps exceeding five seconds. The sixth has 934 segments and 936
chronologically adjacent sample gaps exceeding five seconds. Segment order is
not chronological; inspect timestamps within segments and preserve segment
identity rather than assuming the array order is flight chronology.

| Flight / date | Samples | Segments | Barometer samples | Recorded outcome |
| --- | --- | --- | --- | --- |
| LLHZ-LLIB-via-Jerusalem-20261116T113924Z-c00d451a | 5676 | 1 | 5676 | manual / incomplete |
| LLHZ-LLIB-via-Jerusalem-20261123T114732Z-983e966c | 5467 | 1 | 5467 | manual / incomplete |
| LLHZ-LLMZ-20261117T102109Z-22d5e3c1 | 3824 | 1 | 3824 | automatic / complete |
| LLIB-LLHZ-20261116T132427Z-5c71e15a | 3240 | 1 | 0 | automatic / complete |
| LLIB-LLHZ-20261123T133538Z-d59423d4 | 3247 | 1 | 0 | automatic / complete |
| LLMZ-LLHZ-20261117T130856Z-02b42024 | 10520 | 934 | 10513 | recoveryExpired / incomplete |

## Findings and limits

- Both Herzliya → Rosh Pina flights retain Airborne physical state and manual
  Incomplete closure despite completed navigation. Initial/final GPS altitudes are
  approximately 34–44 m / 269–273 m. This is consistent with the inspected
  departure-reference defect; actual touchdown still needs independent annotation.
- Their final continuous low-speed tails are 467 and 412 seconds. These are useful
  arrival candidates for review, not validated ground-contact labels.
- Herzliya → Masada and the 23 November Rosh Pina → Herzliya recording stop
  collecting after final low-speed tails of 61 and 60 seconds. A replacement policy
  requiring more than 120 seconds cannot be evaluated through its confirmation
  point from these truncated tails. Do not pad or repeat the final observation.
- The 16 November Rosh Pina → Herzliya recording has a 191-second low-speed tail
  and no barometer evidence, useful for GPS-only investigation.
- Masada → Herzliya retains observations from 17 November into 19 November and
  closes on recovery expiry. Treat flight evidence, later nonflight activity,
  degraded observations and long gaps separately. Closure time is not landing time.
- Existing landing/stopped events are outputs of the old detector, not ground
  truth for its replacement. Neither navigation completion nor manual ending
  establishes exact touchdown time.

Low-speed-tail calculation: sort observations by timestamp; walk backward from
the latest observation while each reported speed is at most 1.5 m/s, horizontal
accuracy is at most 50 m and adjacent spacing at most 3 seconds. Report elapsed
span. This deliberately simple descriptive query omits the full quality, speed
accuracy, position-dwell and vertical-motion checks required for detection. It
does not prove stationary parking or landing. It must not become the algorithm.

## Consequences for the evaluation plan

The six flights are a useful initial development corpus, including arrivals above
and below departure elevation, GPS-only evidence and degradation/recovery. They
are not enough to demonstrate coverage of touch-and-goes, post-landing holding,
strong-headwind slow flight or all devices/aircraft. Because they have already
been inspected, do not call all six untouched held-out validation data. Reserve
new whole flights independently, or explicitly document the exposure and split.

GPX is unnecessary to duplicate evidence already present. It would help only if
it contains additional recording time beyond the bundle closure, independent
timestamps/annotations, or evidence missing from a bundle. Pilot review of broad
arrival intervals can establish annotation ranges; it need not pretend to give
second-accurate touchdown when no independent record exists.

## Input identity

| Bundle stem | SHA-256 |
| --- | --- |
| LLHZ-LLIB-via-Jerusalem-20261116T113924Z-c00d451a | `74c0e5a329d5090885aec183cf7fb9918955abff677f1e4ec0710bc4240c3f28` |
| LLHZ-LLIB-via-Jerusalem-20261123T114732Z-983e966c | `1876ee7459f9f7167dcf61f696c9842a188f8208d6a3332f44411eb4ba9e15cf` |
| LLHZ-LLMZ-20261117T102109Z-22d5e3c1 | `690311aec1b63c334de7447cc0c50d3f35b73d8b55b6fe4f0dba59236280ba51` |
| LLIB-LLHZ-20261116T132427Z-5c71e15a | `f3f896ef1a13f497a2629b1f9dc1034d8dc3d595147ceb05615748800987d461` |
| LLIB-LLHZ-20261123T133538Z-d59423d4 | `215ae7547d56d7fb8abf629d3f691653af6e37276f4e127dc4ee71c07980a76b` |
| LLMZ-LLHZ-20261117T130856Z-02b42024 | `6399ade7563f43827ead6ce60478b1bf4d3ee61e06088b75526f9fb0cd9c93e4` |

## Joint annotation review — round 1, owner recollection received

Start with Herzliya → Rosh Pina, 16 November 2026. Review one arrival at a time;
record owner recollection with uncertainty rather than forcing exact timestamps.
Times below are Israel local time (Asia/Jerusalem, UTC+02:00 on this date).

| Observed interval | Descriptive evidence | Interpretation to ask owner about |
| --- | --- | --- |
| 15:02–15:04 | Minute median GPS altitude falls from about 1,466 ft to 890 ft; median groundspeed falls from about 69 kt to 13 kt. | Arrival/rollout interval; not an independently established touchdown time. |
| 15:04–15:06 | Minute median speed about 13 kt then 6 kt; altitude around 885–890 ft. | Possible taxi; ask about pauses/holding and parking. |
| 15:06:12–15:13:59 | Final low-speed tail under the descriptive query above; altitude remains near arrival elevation. | Ask whether this was final parking or a temporary hold. |
| 15:13:59 | Manual Incomplete closure in the bundle. | Ask whether the pilot ended recording while already parked. |

Questions for the owner: Was the final low-speed interval actual parking or a hold
before more taxiing? Was there a temporary post-landing stop longer than two minutes
before final parking on this flight? Approximate recollection, or “not sure”, is
acceptable. Owner recollection is recorded below; exact touchdown remains unlabelled.

Planned subsequent rounds: second Rosh Pina arrival, GPS-only return arrivals,
Masada arrival, then separate the Masada-return flight from later recording and
recovery activity. Existing observations are development evidence; future untouched
flights and explicit negative cases remain required for validation.

### Round 1 owner response and coordinate cross-check

John said final parking around 15:06 makes sense, with tentative confidence (“I
think”), and confirmed no post-landing wait at Rosh Pina: runway evacuation was
followed by direct taxi to the stand. He recalled departing from the same stopping
place on the return flight and requested a coordinate cross-check.

Read-only haversine distances from original WGS84 coordinates, spherical Earth
radius 6,371,000 m (no raw coordinates copied into this document):

- Arrival final sample → return first sample: 63.0 m.
- Median arrival low-speed position (468 samples, 15:06:12–15:13:59) → median
  return initial position (30 samples, 15:24:27–15:24:56): 61.4 m.
- Arrival low-speed positions have a 95th-percentile radius of 10.3 m about their
  coordinate-wise median. Reported horizontal accuracy is about 3.5 m; the initial
  return samples report about 3.5–3.6 m and speed zero.
- The return remains around 63 m from the arrival final position for approximately
  its first minute, then moves away. The nearest pre-high-speed return observation
  is 62.8 m away at 15:25:26. The starts therefore do not establish the same exact
  parking position from these recordings.

Interpretation: provisional owner-recalled final parking from approximately 15:06,
with no intermediate arrival hold. This is not an independently measured parking
onset or touchdown label. The roughly 61–63 m cross-recording offset is unresolved;
do not silently attribute it to GPS error, aircraft movement or device handling.
Ask whether the aircraft/device moved between recordings or the stand location
was approximate. Reported accuracy is not a guaranteed bound, but it does not by
itself explain this offset. No replacement detector or accuracy claim follows.

### Round 1 clarification — owner landmarks and checklist stop

John clarified that after runway evacuation there may be a 30–60 second after-
landing checklist stop near screenshot 1, although he sometimes performs it while
moving and cannot recall whether he stopped on this flight. This supersedes the
previous broad “no intermediate arrival hold” interpretation: no extended hold is
recalled, but a brief checklist stop is possible. Full parking requires several
minutes for shutdown and unloading. Screenshot 2 marks the approximate stand area,
not the exact occupied stand. The iPad may have remained recording while carried
to the terminal (screenshot 3). John is confident the aircraft's return departure
was from its parked stand; this does not establish where retained capture began.

Distances to the owner-provided landmark pins (approximate, not surveyed points):

| Recorded representative position | Checklist pin | Approximate stand-area pin | Terminal pin |
| --- | --- | --- | --- |
| Arrival low-speed median | 75.5 m | 25.4 m | 48.1 m |
| Return initial 30-second median | 16.7 m | 80.5 m | 106.2 m |

The arrival passes within about 14.8 m of the checklist pin at 15:05:38, with
reported groundspeed 2.8 m/s at that instant. This one observation does not rule out
a pause nearby at another time. The arrival low-speed cluster is spatially
consistent with the broader apron/stand area, but does not identify a stand or
prove the device remained in the aircraft. The terminal pin does not establish a
recorded walk to the terminal.

The return's retained track begins at 15:24:27, near the checklist location, not
the approximate stand pin. Its first recordingStarted event is at 15:26:26 (cause
startLegWithoutLocation), 119 seconds later. This establishes that retained sample
start and recording-start event are distinct; it does not establish the physical
beginning of taxi. The inspected current engine has a rolling pre-promotion buffer,
but the bundle lacks retained detector-policy context and its historical capture
path is not proven. Missing early taxi capture is a plausible explanation, not an
observed fact. Do not treat the first retained sample as the aircraft's departure
stand, or reinterpret the 61–63 m offset as evidence that the owner's recollection
is wrong.

Detector implications: reject short post-landing checklist stops as final stops;
require a fresh continuous qualified stop longer than the proposed duration after
landing, restart on renewed taxi, and never treat carried-device movement as
proof of aircraft taxi/takeoff. A phone alone may not resolve aircraft-versus-
carried-device motion; preserve that ambiguity and explicit pilot confirmation.
No new terminal/stand geofencing or walking classifier is added to feature scope.

Round 1 label remains probable parking around 15:06, based on owner recollection
and track consistency, with possible later device handling and unknown exact
shutdown/touchdown times. Next review: 23 November arrival at Rosh Pina; its final
low-speed tail is 15:11:46–15:18:38 local, manual closure 15:18:39.

## Joint annotation review — rounds 2 and 3

### Rosh Pina arrival, 23 November

John confirmed the 15:11:46–15:18:38 local low-speed interval sounds like final
parking. He thinks he manually ended the recording at the stand, having learned
from the previous flight that landing was not detected. Label: probable final
parking, owner recollection; exact touchdown and shutdown remain unknown. Manual
closure is recorded at 15:18:39; recollection does not turn this into touchdown.

### Herzliya arrival, 16 November

John considers the approximately three-minute interval 16:15:16–16:18:27 local
very likely final parking/full stop. A possible exception is yielding to an aircraft
leaving a stand, near the point shown in his supplied screenshot. He considers that
less likely near sunset on this occasion; this is owner context, not a verified
sunset calculation. Label: probable final parking, with possible prolonged give-way
hold; no independently measured touchdown label.

### Owner priority clarification

John explicitly prioritizes reliably identifying landing. Occasionally treating a
post-landing stop before the stand as the final stop is acceptable for this app;
precise stand/parking identification is not its purpose. This qualifies previous
planning language that treated all such early parking classifications as release-
blocking false completions. Distinguish premature airborne/pre-landing closure
(unacceptable) from a qualified sustained stop after a genuine landing but before
the stand (accepted product tradeoff). Keep the proposed more-than-two-minute stop
rule and explicit continuation path; do not introduce mandatory parking-location
proof, stand geofencing or shutdown sensing. The sensor-quality/cockpit-retention
gates remain applicable when landing itself is uncertain.

## Joint annotation review — round 4

For the 23 November return to Herzliya, John agreed that the final low-speed
interval at approximately 16:28:45–16:29:45 local makes sense as parking. Label:
probable parking based on owner agreement, not independently timed touchdown or
shutdown. The existing detector automatically closed at 16:29:45. Only 60 seconds
of final low-speed observations were retained, so this trace cannot validate a
more-than-two-minute stop confirmation; do not extend it synthetically.

Review checkpoint: both Rosh Pina round trips now have owner-reviewed probable
parking intervals. Masada arrival and the degraded Masada-return recording remain
to review. No exact touchdown labels have been established.

## Joint annotation review — round 5, Masada arrival

John recalls substantial ground manoeuvring with multiple stops while finding the
stand, and is unsure whether any pre-parking pause lasted one minute. He requested
a check for two or three preceding short stops. Final parking is not yet confirmed.

Read-only descriptive scan from 13:18 local to recording end: consecutive samples
with reported speed at most 0.5 m/s, retaining runs spanning at least five seconds.
These are near-stationary observations, not independently verified aircraft stops.

| Local interval, 17 November | Span | Maximum displacement from first fix |
| --- | --- | --- |
| 13:19:46–13:19:52 | 6 s | 1.4 m |
| 13:21:27–13:21:44 | 17 s | 0.8 m |
| 13:21:58–13:22:15 | 17 s | 1.5 m |
| 13:23:57–13:24:52 | 55 s, cut off by closure | 11.7 m |

The second short pause begins about 419 m from the end of the first; the third
begins about 13 m from the end of the second. Thus there are three short near-
stationary intervals, with two relatively close together rather than three widely
separated areas. Intermediate low-speed manoeuvring also appears: the looser
1.5 m/s query finds 25/28/18-second intervals around 13:21:25–13:22:46, separated
by renewed movement. The final loose low-speed interval 13:23:51–13:24:52 spans
61 seconds and displaces up to 15.4 m from its initial fix; the strict interval
still spans 11.7 m. These values include possible GPS variation and do not establish
exact stand occupancy. Never concatenate separate pauses across taxiing to satisfy
a continuous stop duration. Recording closure truncates the final interval, so it
cannot establish how long the aircraft stayed there afterward.

No new detector was run; thresholds here are descriptive queries only. Owner review
of whether this matches the ground manoeuvring and whether the final interval was
parking remains pending. The prior simple final-parking interpretation is unconfirmed.

### Round 5 owner response

John agreed that the observed Masada short-stop/manoeuvring sequence makes sense.
This supports the qualitative sequence, not second-accurate stop labels or final
stand occupancy. Final parking remains possible/unconfirmed because capture ends
after approximately one minute of low-speed evidence. Separate pauses must not
accumulate toward the proposed continuous stop duration.

## Joint annotation review — round 6, Masada return, pending owner response

Read-only minute summaries for 17 November, Israel local time. Include observations
with horizontal accuracy at most 50 m and present GPS altitude/groundspeed; values
are minute medians and are not independently measured aircraft phases.

| Interval | Observations | Interpretation to review |
| --- | --- | --- |
| 16:17 | Median GPS altitude about 373 ft, groundspeed 63 kt | Descent/approach-like evidence. |
| 16:18 | Median GPS altitude about 848 ft, groundspeed 95 kt | Renewed climb/speed; ask about go-around or circuit, without assigning one. |
| 16:20–16:22 | Median altitude about 146 → 104 → 97 ft; speed about 58 → 7 → 10 kt | Arrival followed by ground-movement-like evidence. |
| 16:23–16:33 | Minute median speed zero, GPS altitude about 73–96 ft | Prolonged low movement, not yet owner-confirmed parking. |
| From 16:34 | Renewed movement, later long gaps and degraded observations | Could include device carriage or other nonflight activity; do not label aircraft movement from GPS alone. |

Ask whether the pilot recalls a go-around/another approach around 16:17–16:20,
and whether the prolonged stop around 16:23 was final parking. This flight's old
detector remained Airborne and closure was recovery expiry on 19 November; neither
that closure nor navigation completion is a physical touchdown label.

### Round 6 owner response and review outcome

John said there could have been a go-around; retain possible go-around, not a
confirmed manoeuvre or touchdown label. The 16:23–16:33 interval sounds to him like
parking and shutting down/securing the aircraft. He recalls possibly taking the
iPad away on foot afterward and ending the Flight later en route. Label: probable
parking, followed by possible carried-device/nonflight movement. Do not assign
later movement to aircraft taxi or flight. The bundle records recovery-expired
closure on 19 November, regardless of the owner's uncertain recollection of later
manual action; recorded outcome and recollection remain distinct.

## Consolidated owner-review labels

All six supplied recordings have now been discussed with the owner. These are
retrospective approximate annotations, with uncertainty; no exact touchdown times
or independent timed ground truth were obtained.

| Flight | Owner-reviewed interpretation | Remaining uncertainty |
| --- | --- | --- |
| Herzliya → Rosh Pina, 16 Nov | Probable parking around 15:06; possible brief checklist pause before taxi to stand. | Exact touchdown, stand and later iPad handling. |
| Herzliya → Rosh Pina, 23 Nov | Probable parking around 15:11:46; likely manual ending at stand due to known missed detection. | Exact touchdown/shutdown. |
| Rosh Pina → Herzliya, 16 Nov | Probable parking during 16:15:16–16:18:27. | Long give-way hold possible but considered unlikely. |
| Rosh Pina → Herzliya, 23 Nov | Owner-confirmed go-around; probable parking around 16:28:45–16:29:45. | Exact manoeuvre timing/touchdown unknown; capture ends before the proposed two-minute confirmation window. |
| Herzliya → Masada, 17 Nov | Multiple short pauses and manoeuvring agree with recollection. | Last pause may be parking; capture ends too early to confirm. |
| Masada → Herzliya, 17 Nov | Possible go-around; probable parking 16:23–16:33; possible iPad carriage afterward. | Go-around unconfirmed, exact touchdown and later device activity unknown. |

This corpus supports development cases for destination-elevation differences,
short-stop resets, interrupted approaches, optional barometer absence and device
movement after parking. It does not establish measured classifier performance or
cover every negative case. Preserve uncertain labels and obtain future held-out
recordings that continue beyond the proposed stop window. Never rewrite historical
Incomplete outcomes based on these retrospective labels.

## Additional owner confirmation — 23 November go-around

John is certain the Rosh Pina → Herzliya flight on 23 November included a go-around
because another aircraft took too long to take off. This is an owner-confirmed
manoeuvre, separate from the still-uncertain possible go-around on 17 November.
Exact start/end times and minimum height are not independently annotated.

Read-only minute medians from the arrival trace, Israel local time:

| Minute | GPS altitude median | Groundspeed median |
| --- | --- | --- |
| 16:21 | 537 ft | 72.6 kt |
| 16:22 | 409 ft | 65.7 kt |
| 16:23 | 802 ft | 71.7 kt |
| 16:24 | 834 ft | 82.9 kt |
| 16:25 | 174 ft | 62.4 kt |
| 16:26 | 97 ft | 5.5 kt |

The renewed climb around 16:22–16:24 is consistent with the confirmed go-around;
minute medians do not establish exact onset, lowest altitude or touchdown. This
supplies a real development regression case: the first approach must not finalize
a landing/Flight ending; renewed airborne evidence must cancel candidate evidence,
and the later arrival remains part of the same Flight. The old detector's automatic
closure after the subsequent stop does not validate its landing classifier. Its
one-sided departure-elevation condition is easier to satisfy at a lower destination
and must not be treated as correct local-ground evidence.
