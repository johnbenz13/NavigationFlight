#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/arrival-replay.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
xcrun swiftc -O -swift-version 6 -module-cache-path "$work/modules" -o "$work/replay" \
  "$root/NavigationFlight/Domain/Navigation/WGS84Coordinate.swift" \
  "$root/NavigationFlight/Domain/Location/AircraftLocationSample.swift" \
  "$root/NavigationFlight/Domain/Recording/PhysicalFlightState.swift" \
  "$root/NavigationFlight/Domain/Recording/PhysicalFlightDetector.swift" \
  "$root/NavigationFlight/Domain/Recording/ArrivalDetectionExperiment.swift" \
  "$root/FlightEvidenceCore/Sources/FlightEvidenceCore/FlightEvidenceBundle.swift" \
  "$root/FlightEvidenceCore/Sources/FlightEvidenceCore/DiagnosticBundleCodec.swift" \
  "$root/FlightEvidenceCore/Sources/FlightEvidenceCore/ArrivalShadowEvidence.swift" \
  "$root/NavigationFlight/Domain/Recording/ArrivalShadowReplay.swift" \
  "$root/NavigationFlight/Domain/Recording/ArrivalReplay.swift" \
  "$root/Tools/ArrivalReplay/main.swift"
"$work/replay" --source-root "$root" "$@"
