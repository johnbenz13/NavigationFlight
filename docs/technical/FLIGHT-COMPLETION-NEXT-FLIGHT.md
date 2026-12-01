# Next-flight arrival shadow evidence

Development capability for #267 / draft #274. Candidate `arrival-v2-sequence-3`
is **not** the production detector. Independent evaluation and owner activation
remain gated by #273. The native diagnostics page is available in a **Debug build**;
it is deliberately absent from ordinary Release builds. Install the verified Debug
build on the intended device before using this procedure. Physical background,
locked-device, sensor and battery behavior requires device evaluation; simulator
results do not establish those properties.

## Before departure

1. Load the intended Flight normally. Open **More → Settings → Arrival Diagnostics**.
2. Read the limits/privacy text, then choose **Start shadow capture for this Flight**.
   Confirm **Capturing shadow evidence** and the **Stop shadow capture** action.
   Consent is for this loaded Flight/session, off by default, and is not restored
   after a crash or relaunch. Start while parked; no extra in-flight action is needed.
3. Record device/model, app build, mount, barometer availability if known, timezone
   and whether the app will be backgrounded or the screen locked. Do not add unsafe
   manoeuvres for evaluation. Fly and use navigation actions normally.

## After landing and final parking

Leave the device mounted in the aircraft for **at least five minutes after final
parking** when practical. Navigation Complete is a navigation action, not a landing
annotation. Avoid **End Recording** until the parked tail has been collected: that
explicit action stops both production recording and shadow capture.

Production closure is unchanged. When it closes automatically, shadow continues
for at most **ten more minutes**, subject to the absolute bounds below. Its own
Landing or stop never ends capture. A long taxi/hold after production closure can
consume this extension: check the status after parking. If capture has already
ended, record that limitation; do not invent missing minutes or claim that flight
validates a sustained stop. Starting shadow again after production closure cannot
extend the deadline or reopen the recording.

Choose **Stop shadow capture** after the tail, before removing the device. If the
device must be removed earlier, stop when practical and record when it left the
aircraft. Do not label later walking/driving as aircraft motion automatically.
Manual End Recording, replacing/unloading the Flight and absolute limits also stop
shadow. Loss of GPS does not manufacture stop evidence; interruptions remain gaps.

## Limits and privacy

- Four hours from explicit start, 30,000 observations or 32 MiB per file, whichever
  comes first; additionally ten minutes after production closure. A suspended app
  checks limits on its next execution before accepting another observation.
  Absolute limits also use ContinuousClock, which includes device sleep; receipt
  uptime remains a separately retained input clock.
- The location service remains active while shadow is active, using additional
  battery. No background battery/runtime guarantee has been measured. Use normal
  cockpit power arrangements; this diagnostic does not affect flight authority.
- At most three recent sidecars are retained; starting a fourth removes the oldest.
  Export needed evidence before another session. No network transport is added.
- Local `Documents/ArrivalShadow/*.arrivalshadow` files are excluded from backup.
  They contain precise positions, dates, sensor evidence and identifiers. Share
  only deliberately. They do not include an embedded Flight Plan.
- Flush every five seconds and on meaningful changes/stop. A crash may lose the
  latest unflushed rows or leave an incomplete final line. Replay explicitly reports
  and discards only an incomplete last line; corrupt complete rows fail validation.
  Interrupted evidence remains exportable on relaunch, without automatic resumption.
- New sidecars use schema 2, separate from `.nflightbundle` schema 1 and recording
  track payload 3. The current reader accepts sidecar schemas 1 and 2; old readers
  reject schema 2 rather than silently losing new timing fields. Original bundles
  remain readable unchanged. Schema 2 retains barometer measurement uptime and
  callback receipt wall time/uptime separately. The associated observation wall
  date is estimated from those anchors. Schema 1 lacks those measurement clocks;
  replay discloses that its association dates may have been callback dates.

## Export and annotate after the flight

After stopping, use **Export shadow evidence** on the same page and save/share the
file explicitly. Export the normal Flight diagnostic bundle separately from Flights.
They are separate historical artifacts; shadow does not rewrite recorded outcomes.
Do not rely on a GPX export for receipt clocks or sensor association evidence.

Use this brief note with **local timezone/UTC offset** and honest ranges:

```text
Flight/date, build, device/mount:
Shadow start/stop and any interruptions/lock/background:
Approximate touchdown/rollout: HH:MM ± uncertainty, or unavailable
Final parking / sustained stop: HH:MM–HH:MM, uncertainty
Go-around / touch-and-go / extended taxi hold: approximate intervals or none recalled
Device removed from aircraft: HH:MM ± uncertainty; later walking/driving if known
Barometer available? Known GPS/sensor issues? Tail capture ended before five minutes?
Which observations are recollection versus independently timed reference?
Normal bundle filename + shadow filename:
```

Navigation reports and historical detector/closure events are not independent
physical-event labels. Do not tune thresholds on flights reserved for held-out
assessment. Keep future **whole flights** separate by device/airport as required
by the approved release contract. These six already exposed owner recordings are
only development data.

## Local reproducible replay

Commands compile the **same Swift detector source** as the app, use the real
FlightEvidenceCore codecs and never mutate input files. Output must be a new path.
No track, fixture or embedded Flight Plan is uploaded.

```sh
scripts/replay-arrival.sh \
  --manifest docs/evidence/issue-267/owner-bundles/manifest.json \
  --output /tmp/arrival-owner-comparison.json

scripts/replay-arrival.sh \
  --shadow /absolute/path/export.arrivalshadow \
  --output /tmp/arrival-shadow-comparison.json
```

Manifest replay verifies byte counts and SHA-256 before decoding. It compares stored
facts/closure, retained baseline policy where available (explicit current-default
comparison otherwise), original and deceleration-1 candidates, and sequence-2/3 in
GPS-only/assumed legacy-barometer modes. It preserves source indices, segment IDs
and all conflicting rows. Segment chronology is reconstructed from first fix time;
unsupported windows reset without discarding historical airborne state. Legacy
receipt clocks/association times are unavailable and explicitly reconstructed.
No first-per-time filtering or tail padding is performed.

Shadow replay uses captured policy parameters, original fix dates, source/receipt
clocks and retained barometer association dates with explicit timing provenance;
missing source clocks are reported as consumption-clock fallback. It retains
production-closure markers and source decisions separately from recomputed
transitions, including expiry/interruption stop revocations. Malformed complete rows,
unknown schemas/policies or reordered sequence identities fail rather than becoming
silent omissions.
