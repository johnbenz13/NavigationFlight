# Cockpit toolbar and map space · Technical proposal

Status: technical approach approved by John, 2026-12-11 (“I approve”).
No implementation. Ticket breakdown approval is separate.
[Approved product and Figma plan](../features/COCKPIT-TOOLBAR-AND-MAP-SPACE_PLAN.md).
[Reviewed design inventory](../features/cockpit-toolbar-and-map-space/DESIGN-REVIEW.md).

## Scope and inspected revision

Continuing validation scope: iPad Pro 11-inch portrait first; same iPad landscape
and iPhone Pro portrait (reference iPhone 16 Pro); default system text size.
Preserve contrast, readable Hebrew, non-color distinctions, 44pt controls,
relevant Reduce Motion, map gestures and operational prompts. Larger Text,
screen-reader audits and iPhone landscape remain excluded. No new exception.
The owner approved product and the reviewed Figma set, then requested the next
planning stage. This authorizes technical documentation, not implementation,
test execution, builds, simulator launches or publication.

Inspected source at `2bbeefcf7d100282f87de14534a541e7a3bc9c53`.
Existing unrelated Xcode user-scheme modifications are preserved. No new external
dependency, language-mode change or chart-producer change is proposed. The app
target currently uses main-actor default isolation, Swift language mode 5 and
iOS deployment target 27; skill defaults do not authorize upgrading those settings.

## Existing interfaces and proposed changes

| Existing module | Inspected responsibility | Proposed change |
| --- | --- | --- |
| `CockpitPresentationState` | Exclusive disclosures, four-second quick-focus deadline, serialized chart sheet/viewer transitions | One cockpit toolbar visibility lifecycle; direct chart entry; combined map display disclosure; chart chooser destination |
| `CockpitView` / `CockpitFeatureView` | Map surface, native presentations, console, primary actions and alerts | Remove header; compose approved vertical toolbar; reuse console body and action builders; add collapsed presentation |
| `CockpitRestingLayoutPolicy` | Fixed lower console or 370pt iPad side rail | Explicit phone collapsed/expanded input and extents; preserve iPad rules |
| `AppPreferences` / `PreferenceChange` / `DiskSettingsStore` / `SettingsController` | Versioned device preferences, serial writes, publish after success, Retry | Toolbar visibility preference and remembered phone console choice |
| `CockpitChartList` | Endpoint matching, role grouping, deduplication | Phase/selection projection with unavailable rows; retain identifier-matching rules |
| `ChartCatalog` / `ChartSnapshotStore` / `ChartViewer` | Catalog identity, verified installed snapshot, existing PDF availability/viewer | Reuse; pin open viewer input independently from mutable list |
| `RootView` / `NavigationFlightApp` | Dependency composition and app-section navigation | Inject shared chart-selection controller; cockpit-scoped tab underlap |
| `FlightPlansFeatureView` / `FlightPlanReviewView` | Library/review state and unchanged Load/Continue actions | Insert approved Cockpit charts section and shared chooser |
| `Flight` / recovery replay | Leg timings and `hasRecordedLegTiming` | Read existing progress for chart phase; no new journal event or phase persistence |

## T-01 · Device preference ownership

Extend the existing Settings module with typed `CockpitToolbarVisibility`
(`alwaysVisible`, `onMapTap`) and a Boolean console-collapse preference. Defaults
are Always visible and expanded. Suggested keys are
`cockpit.toolbarVisibility` and `cockpit.phoneConsoleCollapsed`.

Use the existing version-1 per-key envelopes and atomic writes. Missing/unknown/
malformed values fall back independently, preserving unrelated files. Do not
change existing preference encodings. The Settings row exposes toolbar visibility
only; console choice is changed by its collapse/expand button.

The shared SettingsController owns accepted writes through completion and updates
effective preferences only after durable success. Reuse its serial request and
failure/retry conventions; do not add direct UserDefaults writes in views.
A console-choice failure retains the previous effective choice and uses the
existing save-failure presentation pattern. Operational confirmation/recovery
alerts must retain priority over a preference failure. Disable repeated toggle
submission while its request is pending. iPad ignores the saved phone collapse
choice without overwriting it.

## T-02 · One toolbar lifecycle

Extend CockpitPresentationState rather than adding an independent timer/controller.
Expose events for empty-map tap, toolbar interaction, toolbar-owned presentation
open/close, visibility-preference change and section/scene lifecycle, plus a
read-only visibility result. Supply time to transitions; no real sleeping in tests.

Always-visible mode has no hide task. Tap mode starts hidden; an empty-map tap
reveals it. Each toolbar interaction restarts four seconds. An open toolbar panel,
its nested chart chooser or viewer suspends expiry; closing the last such
presentation starts a fresh four-second window. Other map gestures may refresh an
already visible window but must not substitute for the agreed tap-to-reveal entry.
Waypoint taps preserve selection behavior and do not reveal a hidden toolbar.

The existing map `onMapInteraction` fires for pans, background taps and amendment
gestures. It therefore cannot alone identify an eligible reveal. Add a narrow
background-tap callback at OfflineAviationMapView's existing recognizer, excluding
annotation/control/amendment-plot taps; retain existing callbacks for camera and
Position Check bookkeeping. Do not overlay a SwiftUI tap layer above MapLibre.

Use a view-owned cancellable task for the current deadline, checking cancellation
and current generation/deadline before applying expiry. Re-evaluate on foreground
entry; switching sections cancels presentation work. No timer is persisted.
Replace the old compact five-second chrome timer for these toolbar controls to
avoid competing visibility owners. Preserve unrelated callout/checklist timing.

## T-03 · Disclosure and chart-viewer lifecycle

Keep one active disclosure. Map display contains the existing navigation-map
choices and Drift lines control; remove the old nested Charts/Inspect Flight Plan
entries. Existing map-selection asynchronous success/failure and conditional
Downloads routing remain unchanged. Focus-leg and focus-arrival continue emitting
the same AviationMapFocusRequest values.

Direct Flight charts entry must no longer require `isMapToolsPresented`.
Extend the existing compact-sheet dismissal state machine for chart list → chooser
and chart list → viewer; never present two modals simultaneously. Save/Cancel
returns to the invoking chart list or review section. Position Check, Flight exit
and existing modal cancellation invalidate pending openings, so late dismissal
callbacks cannot reopen stale panels.

Capture the selected chart and its verified ChartSnapshot/resources when opening
the viewer. Current `chartViewerBinding` re-resolves the row from `chartList` on
every read; that is unsafe once phase/selection changes can remove that row.
Hold the viewer input until dismissal. Phase, catalog or selection changes do not
dismiss or substitute an open PDF. On Back, recompute the list and restore focus
only if that chart still exists. Reuse existing viewer failures, Back and Close.

## T-04 · Chart phase and resolver

Use `Flight.hasRecordedLegTiming`: false → departure; true → arrival. It already
survives manual later Ready states and is reconstructed by FlightRecoveryCoordinator
from recorded leg-start events. Do not use current leg state, physical takeoff/
landing detection, recording start or active-leg index. Starting a later selected
first leg still changes phase on its first successful Start leg. Failed Start leg
does not change phase. Report Undo restores a Flight that already has started;
it does not restore departure defaults.

Without an explicit selection, resolve only the current phase's endpoint and
filter chart roles directly for departure-or-circuit or arrival-or-circuit.
Deduplicate IDs, retain catalog order, and preserve strict namespace/alias/conflict
matching from CockpitChartList. Factor its private aerodrome matcher into a shared
internal catalog helper if needed, without rewriting that contract.

With a nonempty explicit selection, show only those IDs, independently of phase,
including unavailable entries. Distinguish unresolved endpoint, no matching role,
missing circuit with available procedures, missing catalog entry and unreadable
asset. A missing circuit must not suppress available default procedures. Do not
guess from chart titles or silently substitute defaults. A selected PDF with a
current catalog row but unavailable file uses the existing viewer error/retry
flow; a missing row uses retained selection metadata and replacement access.

## T-05 · Separate chart-selection persistence

Add a small chart-preference module, separate from imported FlightPlan storage and
from device Settings. Recommended names: `CockpitChartSelectionStore`,
`DiskCockpitChartSelectionStore` and `CockpitChartSelectionController`.
Use a protocol only at the persistence seam, with disk and in-memory/failing
adapters for deterministic tests.

Persist one versioned record per Flight Plan UUID in Application Support, containing
ordered unique chart references and a revision token. Each reference includes
chart ID plus last-known title and aerodrome ID/name/code for unavailable rows.
Do not persist PDF bytes, asset paths, role guesses or a copied catalog.
Empty selection is an explicit saved empty record, meaning phase defaults.

The controller is shared by cockpit and Flight Plan review at app composition.
Both address the same plan UUID. Successful changes are immediately visible to
that plan's loaded Flight and future loads, without reloading the route. Other
plans remain isolated. This is a plan preference, not historical Flight evidence.
Recovery reads the preference by the recovered plan ID. A newer imported revision
of the same plan UUID retains it; a different UUID gets independent defaults.
Removing a library plan must not remove preferences needed by its still-loaded
Flight. Leave orphan records intact in this feature rather than introducing
cross-store cleanup transactions. General chart-library favorites are unchanged.

A disk write replaces that plan's record atomically. Update the controller's
committed selection only after success; failure retains old effective data and
the chooser draft. Missing files mean defaults; malformed/future records mean a
recoverable load error, never an overwrite or silent reset. Keep corrupt bytes
for retry/recovery and avoid automatic destructive repair.

A separate store is preferred over adding chart choices to `.fplnav` source data,
which would alter import/revision contracts, or adding them to the recording
journal, which would turn presentation preferences into navigation evidence.
One record per plan also avoids rewriting every plan's choices on each save.

## T-06 · Draft and asynchronous work

A chooser draft captures plan ID, initial revision and selected references.
A single shared chooser implementation serves review and cockpit. Endpoint rows
come first; catalog browsing uses existing grouping, then the same selection rows.
Toggling never saves; Save commits, Cancel discards; empty Save restores defaults.
Unavailable selections can be removed without resolving their assets.

The persistence seam checks the expected record revision. A stale Save leaves the
draft intact and reports failure instead of overwriting another accepted change.
Retry reloads the latest revision before explicit resubmission; display the
conflict through the existing recovery region. Catalog-load failure disables
Save. No new network fetch per toolbar tap: use the installed verified snapshot.

Capture plan/draft/request identities before awaits and validate them afterward.
A completed write may update its plan's shared committed preferences even if the
view has gone away, but may not dismiss or modify a newer chooser/another Flight.
Cancel unsent editing/loading work; an accepted atomic Save is controller-owned
through completion. Do not treat ordinary task cancellation as a user-visible
storage failure. Serialize per-plan writes and reject duplicate Save requests.
Catalog replacement does not silently delete unresolved selected IDs.

## T-07 · Preserve console composition

Keep the approved expanded compact body builders, typography, 12pt outer inset,
existing gaps, frequency cards, Position Check and state-derived primary action.
Add route identity to the existing header footprint, keeping Recording red. Do
not add a standalone phone Frequency Plan row; retain frequency-card access.
Long names wrap/truncate inside the approved header without moving columns.

Add an explicit collapsed phone branch: timer, existing primary-action builder and
44pt expand button. Reference extents are 268pt expanded and 72pt collapsed for the
402×874 frame, releasing 196pt. Calculate remaining map size from the actual
container safe area; never add a second tab/home-indicator spacer. Existing
continuation/report-specific layout branches require integration checks rather
than blindly applying a fixed screenshot height to every state.

Collapse only the normal phone console. Keep amendment workspace/editor layout
unchanged and retain the saved normal-console choice when returning. iPad portrait
and landscape retain their current lower-console/side-rail grouping. Do not infer
phone identity solely from compact size class, since narrow iPad windows must
retain established iPad behavior. Reuse the app's existing device context.

Primary actions still come from current progression state: Start leg, identify/
report target/destination, or summary. Collapse/expand must not mutate Flight,
restart its timer, change focus or suppress any existing alert. Prompt ownership
stays outside the conditional body. Preserve Position Check camera restoration.

## T-08 · iPad underlap and map geometry

Preserve the native sidebarAdaptable TabView. Scope top-area underlap/background
changes to Cockpit and the map surface; preserve other sections and phone tabs.
Use the existing AppTabEnvironment placement and scene/container safe-area
measurements. Keep toolbar and map overlays clear of native status/tabs/sidebar.
Do not ignore safe areas for the entire console or use hardcoded tab-bar heights.

The planned approach is to extend the real map rendering surface into the top
container safe area while retaining overlay/console layout in safe content.
If the remaining strip is system bar background, apply the narrow native
background-visibility modifier at the Cockpit tab root. Determine the exact
modifier placement with simulator evidence during implementation; static source
inspection cannot prove the origin of all system-owned white pixels.

Apple documentation confirms that tabBarPlacement is scoped to TabView content
and that topBar/sidebar are native placements. `ignoresSafeArea` can extend
specified edges. `backgroundExtensionEffect` produces blurred mirrored copies,
so it is not the mechanism for displaying geographically accurate chart content
in the newly exposed map area. Do not replace the native bar or fake map
continuation with a mirrored image.

Map camera fitting and Position Check occlusion rectangles must use the actual
viewport and measured visible chrome after console/underlap changes. Preserve
MapLibre view identity across collapse, tab placement and rotation; do not recreate
the map just to resize it. Retain manually controlled camera and active Flight.

## T-09 · Amendment and app navigation

Route input appears only in amendment mode, directly after Discard and before Arm.
Use the existing `amendment-map-input` action and point-picker path; preserve
`!isAcceptedInspection && legPanel == nil` eligibility. Pencil eligibility still
includes later Ready legs while a Flight is underway. Never commit or arm via
toolbar reveal, focus or panel opening.

Flight Plans tab entry remains ordinary app-section navigation. Remove the
cockpit shortcut without adding a redirect to the loaded plan. Preserve review/
library position, loaded-plan Continue to cockpit, independent Charts library
and map Downloads destination. No unrelated navigation refactor.

## T-10 · Proposed test and evidence contract

These are future tests, not claims of execution. Add pure Swift Testing coverage
for state/resolver/persistence interfaces; retain XCUIAutomation for rendered
interaction. Existing tests inspected include SettingsTests round-trip/fallback/
failed-write cases, CockpitPresentationStateTests deadline and chart transitions,
CockpitChartListTests endpoint matching, and CockpitRestingLayoutPolicyTests.

| Contract | Required future verification |
| --- | --- |
| CT-03, T-01/02 | Missing/unknown preferences default independently; round-trip; failed writes keep saved/effective values; Retry; fake-time visibility at 3.999/4s, deadline replacement, always-visible, panel pin/unpin, scene return and canceled expiry |
| CT-06/07, T-07 | Expanded/collapsed layout policy; phone-only selection; relaunch persistence; correct Ready/Active/completed primary action; no Flight/timer/camera mutation; prompts remain usable |
| CT-08/10, T-04 | No timings, first successful start, failed start, later manual Ready, progression Undo, amendment/rejoin, recovered Flight; multi-role deduplication; absent/conflicting endpoints; missing circuit; explicit selected-only and retained missing IDs |
| CT-09, T-05/06 | Atomic disk round-trip/reload; plan isolation and same-UUID revision; empty selection; malformed/future data; failed first/replacement save; stale revision; draft Cancel/Retry; completion after plan switch; existing source bytes/journal unchanged |
| CT-08/09, T-03 | Direct chart entry; compact sheet dismiss before viewer; immutable viewer input across phase/catalog/selection change; Back/Close; Position Check and Flight exit cancel pending transitions |
| CT-04/05/11 | Combined map chooser and Drift lines; retained map failure/Downloads; focus modes; Route input order and guards; unchanged review/library/Continue route |
| CT-01/02/12/13/14 | Rendered comparison to exact approved frames on iPad portrait/landscape and iPhone portrait, default size; red disclosure, blue Frequency Plan alignment, original console spacing, Hebrew, 44pt controls, map underlap, sidebar and rotation |
| Motion and interactions | Reduce Motion reveal/collapse remains usable; empty-map tap vs annotation tap; pan/zoom; no accidental plotting/report; Position Check camera restore |

Extend existing suites where their interfaces change; add focused resolver/store/
draft tests rather than shallow assertions mirroring view internals. Existing
`mapToolsActions`, chooser hidden-by-default and old phone 278pt assertions must
be updated only for the superseded contract, keeping behavior coverage.

UI regressions to adapt include
`testOfflineMapChooserInPortrait`,
`testOfflineMapChooserRotatesOnIPad`,
`testBundledMapChooserOpensDownloads`,
`testUseMapCenterPlotsBesideAnExistingAmendmentPoint`,
`testCompactRestingCockpitKeepsMapAndOperationalScanVisibleWithoutScrolling`
and `testFrequencyPlanDisclosureOpensAndClosesWithoutReplacingRestingReferences`.
Their helpers reveal old Map tools/navigation-map entry; update helpers for the
new controls, retaining underlying assertions and identifiers where meaningful.
Add dedicated toolbar preference, console relaunch and chart selection/recovery UI
scenarios. A persistence relaunch test must reuse its disposable library/preferences
identity rather than call the helper that creates a new UUID each launch.

Before executing any future selection, re-read full test bodies and helpers,
fixture paths and Routine allowlist. The inspected defaults do not authorize
Larger Text branches; do not run similarly named deferred tests. Inspect any newly
changed helper again. Build through Xcode BuildProject, use relevant focused tests
first, then affected Routine coverage once stable; no full-suite repetition
without a relevant failure/change. Retain logs and exact device/OS/fixture IDs.
Match each visual claim to an approved Figma node plus simulator screenshot.
Human visual acceptance remains separate from objective automated checks.

## Risks and next gate

- Native tab underlap and map occlusion are implementation verification risks,
  not proven by the Figma approval. Any required design deviation returns to John.
- Chart metadata may include helicopter/IFR procedures in defaults; retain the
  approved role filter. No catalog-producer work is required.
- Chart preference failures must never overwrite imported plans or recording
  evidence, reset a Flight, or block navigation/operational controls.
- Review metadata uses local documents; a shareable specification permalink still
  needs an authorized publication checkpoint. No commit/push requested.
- John approved the technical approach in the subsequent “I approve” exchange.
  Local vertical-slice ticket proposals follow; their breakdown and publication
  approval remain separate. No implementation is authorized by this approval.

## References

- [Presentation state](../../NavigationFlight/Features/Cockpit/CockpitPresentationState.swift)
- [Settings controller](../../NavigationFlight/Features/Settings/SettingsController.swift)
- [Settings persistence](../../NavigationFlight/Data/Settings/DiskSettingsStore.swift)
- [Chart list and matching](../../NavigationFlight/Features/Charts/CockpitChartList.swift)
- [Flight timing](../../NavigationFlight/Domain/Flight/Flight.swift)
- [Recovery replay](../../NavigationFlight/Features/Recording/FlightRecoveryCoordinator.swift)
- [Map interaction adapter](../../NavigationFlight/Map/OfflineAviationMapView.swift)
- [Apple: tabBarPlacement](https://developer.apple.com/documentation/swiftui/environmentvalues/tabbarplacement)
- [Apple: ignoresSafeArea](https://developer.apple.com/documentation/swiftui/view/ignoressafearea(_:edges:alignment:))
- [Apple: background extension effect](https://developer.apple.com/documentation/swiftui/view/backgroundextensioneffect(isenabled:))

## Story 1 implementation boundary · 2026-12-12

The [#320 candidate evidence](../evidence/issue-320/README.md) covers T-01's toolbar
preference only, T-02's toolbar lifecycle, T-03's direct entry and pinned viewer
input, and T-09's Route input and ordinary Flight Plans navigation. No console
collapse preference, chart chooser, phase resolver, per-plan chart persistence,
or native tab-underlap implementation is delivered by this ticket. Those remain
owned by #321–#323. The visibility preference uses the existing version-1 atomic
per-key Settings store; it adds no Flight or recording event.

### Owner revision: fixed top pencil · 2026-12-12

John requested the pencil first in both normal and amendment toolbars, with its
slot already present but grey/disabled on the initial Ready leg. Starting enables
the same slot under existing amendment eligibility without moving the other
tools. This supersedes the original bottom-pencil order and initial-Ready omission
only; completed-flight guards and toolbar visibility preference remain unchanged.
Runtime comparisons and verification are in the [#320 evidence](../evidence/issue-320/README.md#owner-revision-pencil-first--2026-12-12).

## Story 2 implementation boundary · 2026-12-12

The [#321 candidate evidence](../evidence/issue-321/README.md) covers T-01's
`cockpit.phoneConsoleCollapsed` version-1 Boolean preference and T-07's phone-only
normal console composition. The existing SettingsController serial save path
publishes only durable choices; pending writes disable the toggle. The feature
owns the nonmodal save-failure banner outside the console branch, leaving all
operational alert owners intact. The resting policy receives phone identity,
choice and amendment state explicitly; narrow iPad remains an iPad. Map rendering
stays outside the expanded/collapsed branch. Existing timer and primary-action
builders provide Ready, Active, completed and summary behavior; secondary
continuation remains available after expansion. No Flight/recording contract or
map camera command is added. Human acceptance and merge remain pending.

## Story 3 implementation candidate · 2026-12-12

The [#322 candidate evidence](../evidence/issue-322/README.md) covers T-08.
Cockpit reads its container's top safe-area inset on iPad and extends only the
MapLibre surface by that amount. Its clip includes the extended top and retains
the prior console boundary. Runtime inspection showed this removes the strip
without any native bar-background override, so RootView, AppTabEnvironment,
phone tabs and unrelated sections need no background changes.

Safe-content overlay exclusions are translated into rendered-map coordinates;
the top system-chrome region is also excluded from Position Check. Camera fits
and callout bounds include the measured top extension. These geometry inputs do
not issue camera commands on resize. `AnyLayout` switches between the lower
console and side rail while keeping the map at one structural location, retaining
its renderer and manual camera ownership. Existing map identity/Flight transitions
remain the owners of intentional resets. Human visual acceptance remains pending.

### Owner revision: portrait console extent · 2026-12-12

John requested reducing unused bottom console space after inspecting #322.
CockpitRestingLayoutPolicy now allocates264pt for the normal regular-width lower
console, preserving288pt for amendment. Map height uses the released24pt through
the existing measured layout; instrument/action builders, row spacing, bottom
padding, phone policy and landscape side rail are unchanged. The policy test
checks both normal and amendment extents. See the [revision ledger](../evidence/issue-322/bottom-space/README.md).

## Story 4 implementation candidate · 2026-12-12

The [#323 evidence index](../evidence/issue-323/README.md) records T-03–06.
`CockpitChartAccessList` projects actual catalog roles from
`Flight.hasRecordedLegTiming`, retaining strict shared catalog endpoint matching.
`CockpitChartSelectionController` is composed once in the App and shared through
Observation environment with cockpit and review. It addresses preferences by
plan UUID, with no dependency on plan revisions, library removal or journal events.

`DiskCockpitChartSelectionStore` serializes version-1 per-plan JSON records,
validates the expected revision without suspending between read and atomic
replacement, and preserves unreadable/future data. An in-memory/failing adapter
and a suspended test adapter cover durable failure, conflicts and late completion.
The controller owns accepted writes through completion, rejects duplicate writes,
and validates captured plan/draft identities before updating presentation.
Canceled loading work never reports a storage failure. Retry retains a previously
initialized draft while refreshing its revision; an initially failed read must
recover the saved choices before permitting Save.

Cockpit switches list and chooser content within its existing panel/sheet, so
there is no second modal presentation or delayed opening to race. Presentation
cancellation clears the chooser identity along with pending viewer transitions.
Review uses the same chooser in its native sheet and returns to the same review.
The original pinned `CockpitChartViewerInput` remains the owner of viewer data;
list replacement cannot substitute a PDF or its resources. No new physical-flight
heuristic, persisted phase flag, imported-plan field, recording event or library
cleanup transaction was introduced.
