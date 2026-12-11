# Story 3: Extend the iPad cockpit map behind the native tab bar

Status: approved and published as [#322](https://github.com/johnbenz13/NavigationFlight/issues/322), 2026-12-12. Blocked by: no other story.

Starting condition: iPad Pro 11-inch Cockpit in portrait.

1. View the chart around the floating native tabs.
2. Open/close the native sidebar and rotate to landscape.
3. Return to portrait and visit another app section.

Expected: the map occupies the former white strip, controls remain clear of system
chrome, and Flight, camera and app-section navigation state are preserved.

![Approved portrait target: actual chart behind floating tabs](../assets/option-b02-ipad-portrait.png)

The target applies to Cockpit's map/tab region. Unimplemented Story 1 toolbar or
Story 2 phone changes are not failures of this intermediate slice.

## Behavior, design and reuse

Requirements: CT-07/12/13/14; technical T-08.
Portrait [309:135](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=309-135);
landscape [314:297](https://www.figma.com/design/yvLXb8bUFBiZHqsag4hq6I?node-id=314-297).
Native sidebar adaptation/rotation is the approved existing system pattern,
not a new custom sidebar design. Exact region/reuse rules are in CT-13/T-08.

Keep sidebarAdaptable TabView and AppTabEnvironment. Extend the real map at the
top edge only; lay out interactive overlays and console in safe content.
Determine whether safe-area treatment, native bar-background visibility or both
cause the strip using simulator evidence. Do not mirror/blur geographic map
content with backgroundExtensionEffect or hardcode a tab-bar height.

## Implementation and verification

Reuse current plan/map fixtures and current native tab placement. Measure map
viewport and Position Check occlusion after layout. Preserve map view identity,
camera and manual camera ownership. Other sections and phone native tabs are unchanged.

- [ ] Portrait and landscape show real map rendering beneath the native top-tab area.
- [ ] Open/closed sidebar and rotation retain selected section, navigation state,
      active Flight, timing and map camera.
- [ ] Toolbar, callouts and Position Check overlays remain clear of native chrome.
- [ ] Focus fits use the effective viewport; no map/console overlaps or added bottom gaps.
- [ ] Other app sections and phone tabs retain their current background/layout.
- [ ] Appropriate layout/map regression checks and Xcode build pass.
- [ ] Human accepts paired Figma/simulator comparisons for both iPad orientations.

Safe-area behavior is a known implementation verification risk. If native behavior
requires a visual deviation, resolve it with John before claiming a match.

## Shared delivery contract

- Product/design/technical approvals: John, 2026-12-11. Breakdown approved by John, 2026-12-12.
  Publication authorized by John, 2026-12-12. Implementation remains unauthorized.
- [Product requirements and approval history](../../COCKPIT-TOOLBAR-AND-MAP-SPACE_PLAN.md).
  [Technical contract](../../../technical/COCKPIT-TOOLBAR-AND-MAP-SPACE_TECHNICAL.md).
  [Design inventory](../DESIGN-REVIEW.md). Source baseline:
  `2bbeefcf7d100282f87de14534a541e7a3bc9c53`.
- Scope record: reuse the plan's validation scope. Default text size; iPad Pro
  11 portrait, iPad landscape and iPhone Pro portrait. No Larger Text, new
  screen-reader audits or iPhone landscape. Preserve existing support.
- Application examples are fixtures, never hardcoded operational defaults.
  Keep existing labels/identifiers where meaningful; revise obsolete entry-path
  helpers without weakening underlying behavior assertions.
- Before editing, follow ticket-workflow's visual-contract gate: capture the
  relevant current app state, inspect exact approved nodes and identify unchanged
  regions. Historical source/Figma evidence is not a new runtime baseline.
- Acceptance checkboxes remain unchecked until implementation evidence exists.
  Human visual judgment requires John's explicit acceptance separately.
- On authorized implementation: focused tests, Xcode build and affected simulator
  interactions; final `git diff --check`. Do not execute those during planning.
  Update owning feature documentation to distinguish delivered and future behavior.
- Publication prerequisite: shareable product/technical revision and accessible
  preview links. These drafts use local image embeds; replace with published
  accessible assets on GitHub. No issue numbers, labels or dependencies have been
  published. No parent issue has been supplied.
