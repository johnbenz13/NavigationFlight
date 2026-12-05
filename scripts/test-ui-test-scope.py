#!/usr/bin/env python3
"""Positive/deliberate-failure fixtures, including the real pure Swift launch policy."""
import importlib.util
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location('scope', Path(__file__).with_name('check-ui-test-scope.py'))
scope = importlib.util.module_from_spec(spec)
spec.loader.exec_module(scope)


class SelectionFixtures(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='ui-scope-')
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        for path in ['scripts/ui-test-inventory.json', str(scope.SCHEME), 'Routine.xctestplan', 'Deferred.xctestplan']:
            destination = self.root / path
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(scope.ROOT / path, destination)
        shutil.copytree(scope.ROOT / 'NavigationFlightUITests', self.root / 'NavigationFlightUITests')

    def test_valid_inventory_and_plans(self):
        self.assertEqual(scope.validate(self.root), [])

    def test_unclassified_test_fails_closed(self):
        path = self.root / 'NavigationFlightUITests/AIPDownloadsUITests.swift'
        path.write_text(path.read_text() + '\n    func testUnreviewed() {}\n')
        self.assertTrue(any('unclassified test:' in error for error in scope.validate(self.root)))

    def test_deferred_cannot_enter_routine_plan(self):
        path = self.root / 'Routine.xctestplan'
        plan = json.loads(path.read_text())
        plan['testTargets'][-1]['selectedTests'].append('AIPDownloadsUITests/testDownloadsAccessibility()')
        path.write_text(json.dumps(plan))
        self.assertTrue(any('inconsistent plan' in error for error in scope.validate(self.root)))

    def test_unauthorized_override_is_detected_even_if_review_hash_is_updated(self):
        path = self.root / 'NavigationFlightUITests/AIPDownloadsUITests.swift'
        path.write_text(path.read_text().replace('exerciseUpdate(orientation: .portrait)',
            'exerciseUpdate(orientation: .portrait)\n        let override = "UICTContentSizeCategoryAccessibilityM"', 1))
        inventory_path = self.root / 'scripts/ui-test-inventory.json'
        inventory = json.loads(inventory_path.read_text())
        inventory['reviewedSources']['NavigationFlightUITests/AIPDownloadsUITests.swift'] = scope.hashlib.sha256(path.read_bytes()).hexdigest()
        inventory_path.write_text(json.dumps(inventory))
        self.assertTrue(any('unauthorized deferred override' in error for error in scope.validate(self.root)))

    def update_review_hash(self, path):
        inventory_path = self.root / 'scripts/ui-test-inventory.json'
        inventory = json.loads(inventory_path.read_text())
        inventory['reviewedSources'][str(path.relative_to(self.root))] = scope.hashlib.sha256(path.read_bytes()).hexdigest()
        inventory_path.write_text(json.dumps(inventory))

    def test_landscape_guard_removal_fails_even_with_updated_source_hash(self):
        path = self.root / 'NavigationFlightUITests/NavigationFlightUITests.swift'
        source = path.read_text()
        start = source.index('    func testContinuationReviewLandscape()')
        guard = '        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad landscape baseline")\n'
        source = source[:start] + source[start:].replace(guard, '', 1)
        path.write_text(source)
        self.update_review_hash(path)
        self.assertTrue(any('landscape request lacks first-statement iPad guard' in e for e in scope.validate(self.root)))

    def test_guard_after_fixture_does_not_protect_landscape_request(self):
        path = self.root / 'NavigationFlightUITests/AIPDownloadsUITests.swift'
        path.write_text(path.read_text().replace(
            'try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)',
            'let app = makeApp(mode: "normal")\n        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)', 1))
        self.update_review_hash(path)
        self.assertTrue(any('landscape request lacks first-statement iPad guard' in e for e in scope.validate(self.root)))

    def test_mixed_phone_portrait_branch_cannot_silently_gain_landscape(self):
        path = self.root / 'NavigationFlightUITests/NavigationFlightUITests.swift'
        path.write_text(path.read_text().replace('? [.portrait, .landscapeLeft] : [.portrait]',
                                                '? [.portrait, .landscapeLeft] : [.portrait, .landscapeLeft]', 1))
        self.update_review_hash(path)
        self.assertTrue(any('mixed orientation review is stale' in e for e in scope.validate(self.root)))

    def test_changed_transitive_helper_requires_review(self):
        path = self.root / 'NavigationFlightUITests/AIPDownloadsUITests.swift'
        path.write_text(path.read_text().replace('private func makeApp(mode: String)', 'private func makeApp(mode: String /* changed */)'))
        self.assertTrue(any('source/helper review is stale' in error for error in scope.validate(self.root)))

    def test_raw_launch_is_rejected(self):
        path = self.root / 'NavigationFlightUITests/AIPDownloadsUITests.swift'
        path.write_text(path.read_text().replace('.launchForTesting()', '.launch()', 1))
        self.assertTrue(any('raw launch' in error for error in scope.validate(self.root)))

    def test_missing_transitive_helper_classification_is_rejected(self):
        path = self.root / 'scripts/ui-test-inventory.json'
        inventory = json.loads(path.read_text())
        inventory['helperPaths'].pop()
        path.write_text(json.dumps(inventory))
        self.assertIn('helper path inventory incomplete or inconsistent', scope.validate(self.root))

    def test_shared_policy_changes_invalidate_review(self):
        path = self.root / 'NavigationFlightUITests/UITestScopePolicy.swift'
        path.write_text(path.read_text().replace('scope == "deferred"', 'scope != "deferred"'))
        self.assertTrue(any('shared policy review is stale' in error for error in scope.validate(self.root)))

    def test_domain_and_parameterized_discovery_remain_unfiltered(self):
        routine = json.loads((self.root / 'Routine.xctestplan').read_text())
        domain = routine['testTargets'][0]
        self.assertEqual(domain['target']['name'], 'NavigationFlightTests')
        self.assertNotIn('selectedTests', domain)
        self.assertNotIn('skippedTests', domain)

    def test_opt_in_build_setting_has_an_expansion_target(self):
        deferred = json.loads((self.root / 'Deferred.xctestplan').read_text())
        options = deferred['defaultOptions']
        self.assertEqual(options['targetForVariableExpansion']['identifier'], '5269A1DE307A4CC2009CD5A1')
        environment = {entry['key']: entry['value'] for entry in options['environmentVariableEntries']}
        self.assertEqual(environment['NAVIGATION_FLIGHT_TEST_SCOPE'], 'deferred')
        self.assertEqual(environment['NAVIGATION_FLIGHT_DEFERRED_AUTHORIZATION'], '$(DEFERRED_TEST_AUTHORIZATION)')


class SwiftLaunchGuardFixtures(unittest.TestCase):
    def test_real_policy_without_launching_app_or_deferred_audit(self):
        # Compile the actual Foundation-only policy into a temporary host executable.
        # No simulator setting, app, Larger Text UI or speech service is touched.
        source = (scope.ROOT / 'NavigationFlightUITests/UITestScopePolicy.swift').read_text()
        fixture = r'''
func expectRejection(_ arguments: [String]) {
    do {
        _ = try UITestScopePolicy.launchArguments(arguments, permitsDeferred: false)
        fatalError("Unauthorized arguments accepted: \(arguments)")
    } catch {}
}
let key = UITestScopePolicy.categoryArgument
let normal = UITestScopePolicy.defaultCategory
assert(!UITestScopePolicy.permitsDeferred(scope: "routine", authorization: "owner-reference"))
assert(!UITestScopePolicy.permitsDeferred(scope: "deferred", authorization: nil))
assert(!UITestScopePolicy.permitsDeferred(scope: "deferred", authorization: " "))
assert(!UITestScopePolicy.permitsDeferred(scope: "deferred", authorization: "$(DEFERRED_TEST_AUTHORIZATION)"))
assert(UITestScopePolicy.permitsDeferred(scope: "deferred", authorization: "owner-reference"))
let first = try UITestScopePolicy.launchArguments(["-fixture", "unchanged"], permitsDeferred: false)
assert(first == ["-fixture", "unchanged", key, normal])
assert(try UITestScopePolicy.launchArguments(first, permitsDeferred: false) == first)
expectRejection([key])
expectRejection([key, "UICTContentSizeCategoryAccessibilityM"])
expectRejection([key + "=UICTContentSizeCategoryAccessibilityM"])
expectRejection([key, "UICTContentSizeCategoryAccessibilityM", key, normal])
let authorized = try UITestScopePolicy.launchArguments([key, "UICTContentSizeCategoryAccessibilityM"], permitsDeferred: true)
assert(authorized == [key, "UICTContentSizeCategoryAccessibilityM"])
print("Launch guard fixtures passed")
'''
        # Swift assert's autoclosure cannot throw.
        fixture = fixture.replace('assert(try UITestScopePolicy.launchArguments(first, permitsDeferred: false) == first)',
                                  'let again = try UITestScopePolicy.launchArguments(first, permitsDeferred: false)\nassert(again == first)')
        with tempfile.TemporaryDirectory(prefix='ui-launch-guard-') as temporary:
            script = Path(temporary) / 'main.swift'
            script.write_text(source + fixture)
            binary = Path(temporary) / 'guards'
            subprocess.run(['xcrun', 'swiftc', str(script), '-o', str(binary)], check=True, capture_output=True, text=True)
            result = subprocess.run([str(binary)], check=True, capture_output=True, text=True)
            self.assertIn('Launch guard fixtures passed', result.stdout)


if __name__ == '__main__':
    unittest.main()
