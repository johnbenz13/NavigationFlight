# NavigationFlight Glossary

NavigationFlight supports preparing for and executing visual-navigation flights
while preserving the pilot as the navigation authority.

## Core flight concepts

**NavigationFlight**:
The application for executing navigation flights. It is the product name, not a
domain entity.

**App section**:
One of the application's top-level areas, such as Cockpit, Flight Plans, or
Settings, independent of whether the interface presents it as a tab or sidebar
item.
_Avoid_: Destination

**Flight Plan**:
The complete preparation for a Flight, including its route, map information,
headings, speeds, altitudes, radio information, and resolved planning data. A
`.fplnav` file contains one Flight Plan.
_Avoid_: Navigation plan, NavigationFlight

**Flight Plans**:
The application's offline library and app section containing imported Flight
Plans available to inspect and load in Cockpit.
_Avoid_: Flights, Flight library

**Flight**:
One actual execution of a Flight Plan, created when the pilot explicitly loads
or restarts that plan and retained through its ready, active, and completed
states. Separate loads or restarts create distinct Flights.
_Avoid_: Flight session

**Operational route**:
The ordered path the pilot follows in a Flight. A confirmed mid-leg departure
shortens the departing leg to that point. The replacement legs follow after
the pilot reports reaching it.

**Route amendment**:
A pilot-confirmed change for the current Flight that replaces a continuous
portion of its operational route between a departure point and a later rejoin
point. The imported Flight Plan remains the original planning reference.

**Flights**:
The collection of actual Flight instances across their ready, active, completed,
or aborted states. It is reserved for a future app section and does not refer to
the Flight Plans library.

**Planned navigation**:
The resolved headings, speeds, timings, annotations, radio information, and
related planning values contained in a Flight Plan.
_Avoid_: Execution data

**Cockpit**:
The application's operational destination for executing the currently loaded
Flight.

## Manual navigation

**Manual-navigation primacy**:
The pilot remains the navigation authority during a Flight; the application
records pilot actions and presents explicitly requested cross-checks without
silently replacing those actions.

**Navigation target**:
An identification point or arrival waypoint toward which the pilot is navigating
within a leg.

**Pilot-reported position fix**:
The resolved map position of an identification point or waypoint that the pilot
reports reaching. It is the pilot's asserted position, not a GPS-confirmed
aircraft position.

**Passed without report**:
The historical state of an identification point preceding a later
pilot-reported position fix that was never itself reported reached. It has no
Actual ETA and its revisions can no longer be edited.

**Drift lines**:
Optional dashed reference lines drawn from a leg's endpoints using the configured
drift angle. They support manual heading calculation and do not represent an
actual or GPS-derived track.

**Revised ETA**:
The pilot's updated estimate of elapsed time from the start of the current leg
to a navigation target.

**Revised Heading**:
The pilot's updated heading for regaining or maintaining the intended track.

**Reference result**:
An application-computed value revealed only when the pilot explicitly requests
a cross-check after committing a result. It never overwrites or automatically
applies a pilot-authored revision.

**Detected Phase**:
A current advisory interpretation of supported physical-flight observations,
separate from GPS availability, recording health and navigation completion.
_Avoid_: Flight status, completion confidence

**Landing**:
The detected touchdown/rollout context; airborne descent remains Descending.

**Pilot-confirmed ending**:
The pilot's explicit confirmation that landing and stopping have occurred, with
navigation also confirmed finished when outstanding. Its confirmation time is
separate from an estimated physical landing time; unreported waypoints remain unreported.

**Flight Completed summary**:
A historical review of a durably completed Flight, showing planned endpoints and
retained physical-flight evidence with unavailable values and track gaps explicit.

**Continue This Flight**:
The pilot's explicit correction of a mistaken ending while that same Flight is
still loaded and its captured continuation window remains open. It preserves the
original ending, missing capture interval and already confirmed navigation.

**Completion candidate**:
Landing and sustained-stop evidence eligible for confirmation while it remains
current. A candidate or an advisory Stopped phase alone is not pilot consent to
finish navigation.

**Unanswered completion reminder**:
A retained request for pilot navigation confirmation, distinct from current physical-stop
eligibility. Its absence of a response never means consent to finish a Flight.

## Arrival detection development evidence

**Shadow capture**:
An explicitly enabled, bounded collection of observations and experimental detector
results for a loaded Flight. Its results are diagnostic evidence and cannot confirm
navigation or end the Flight.
