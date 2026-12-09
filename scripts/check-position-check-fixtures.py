#!/usr/bin/env python3
"""Validate shared Position Check schemes against the unchanged canonical plan."""
import base64
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent


def validate():
    source = (ROOT / "fixtures/FlightRecords/llhz-llib-via-jerusalem/flight-plan.fplnav").read_bytes()
    assert source == (ROOT / "NavigationFlightTests/Fixtures/FPLNav/V7/Official/llhz-llib-via-jerusalem-v7.fplnav").read_bytes()
    assert json.loads(source)["project"]["id"] == "9c6ef812-089a-4d97-8fa4-8d67b134d893"
    schemes = ROOT / "NavigationFlight.xcodeproj/xcshareddata/xcschemes"
    for suffix, scenario in [("On Track", "on-track"), ("Off Track Visible", "off-track-visible"), ("Offscreen", "offscreen")]:
        tree = ET.parse(schemes / f"NavigationFlight — Position Check {suffix}.xcscheme").getroot()
        launch = tree.find("LaunchAction")
        assert launch.get("buildConfiguration") == "Debug"
        assert launch.get("allowLocationSimulation") == "NO"
        assert launch.find("LocationScenarioReference") is None
        environment = {e.get("key"): e.get("value") for e in launch.findall("EnvironmentVariables/EnvironmentVariable") if e.get("isEnabled") == "YES"}
        assert set(environment) == {"NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE", "NAVIGATION_FLIGHT_UI_TEST_PLAN"}
        assert environment["NAVIGATION_FLIGHT_POSITION_CHECK_FIXTURE"] == scenario
        assert base64.b64decode(environment["NAVIGATION_FLIGHT_UI_TEST_PLAN"], validate=True) == source
        assert [a.get("argument") for a in launch.findall("CommandLineArguments/CommandLineArgument")
                if a.get("isEnabled") == "YES"] == ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        for action in ("TestAction", "ProfileAction"):
            assert tree.find(action).get("shouldUseLaunchSchemeArgsEnv") == "NO"
            assert tree.find(action).find("EnvironmentVariables") is None
        assert tree.find("ArchiveAction").get("buildConfiguration") == "Release"
    ordinary = ET.parse(schemes / "NavigationFlight.xcscheme").getroot()
    assert ordinary.find("LaunchAction/EnvironmentVariables") is None
    assert ordinary.find("LaunchAction/LocationScenarioReference") is not None
    for relative in ["NavigationFlight/App/PositionCheckNavigationFixture.swift", "NavigationFlight/Data/Location/PositionCheckNavigationSource.swift"]:
        assert "#if DEBUG && targetEnvironment(simulator)" in (ROOT / relative).read_text()
    assert hashlib.sha256(source).hexdigest() in (ROOT / "NavigationFlight/App/PositionCheckNavigationFixture.swift").read_text()
    print(f"PASS: 3 shared fixture schemes; exact plan SHA-256 {hashlib.sha256(source).hexdigest()}; ordinary/Test/Profile/Archive isolation.")


if __name__ == "__main__":
    validate()
