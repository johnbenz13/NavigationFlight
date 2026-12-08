# Shared Heading/ETA inputs

Issue [#308](https://github.com/johnbenz13/NavigationFlight/issues/308) implements the
[approved product contract](https://github.com/johnbenz13/NavigationFlight/blob/115ca11dfce90be297e19295b5c974eab8af4331/docs/features/HEADING-ETA-EDITORS_SPEC.md)
and [technical design](https://github.com/johnbenz13/NavigationFlight/blob/115ca11dfce90be297e19295b5c974eab8af4331/docs/technical/HEADING-ETA-EDITORS-TECHNICAL-DESIGN.md).
Implementation evidence and acceptance status: [ledger](../evidence/issue-308/README.md).

`Features/Shared/NavigationInputs` contains the presentation controls:

- `MagneticHeadingControl` and `MagneticHeadingMotion` retain the amendment dial's
  continuous angle, exact selection, coast, interruption and Reduce Motion behavior.
  The caller supplies a normalized optional value, identity and selection callback.
- `HeadingInputSection` composes the dial with an optional heading label/Clear.
- `TimeWheelControl` retains physical signed row steps and silent synchronization. The owner supplies the accepted selection; after each physical step the picker restores that authoritative input, including when a clamp leaves the owner state unchanged. Accepted changes then arrive through `updateUIView`.
  Cyclic presentation supports amendment unset/legacy anchors. Linear presentation
  uses a fixed-size window of actual minute numbers, including values above 59.
  Dismantling detaches callbacks; programmatic selection emits no input.
- `TimeInputSection` composes independent minute/second wheels and optional Clear.

## Consumer inventory and retained boundaries

| Consumer | Composition / adapter | Policy owner |
| --- | --- | --- |
| Amendment leg editor | RouteAmendmentHeadingSection + RouteAmendmentTimeSection | RouteAmendmentLegEntry and RouteAmendmentDraft; partial/unset/independent Clear, accepted longer duration, Check/Done |
| Operational heading | CockpitView heading editor | CockpitFeatureState verifies Flight/leg identity and translates absolute selection through existing heading adjustment; Flight owns normalization and history |
| Direct map ETA | TimingTargetCalloutContent | Existing canonical target routing and Flight ETA state |
| IP callout Revise/Edit ETA | Same TimingTargetCalloutContent through IdentificationPointCalloutContent | Same target-scoped adjustment/commit/cancel |
| Console Next ETA | Existing routing to the same map editor | Same target eligibility and Flight ETA state |

The old ±1°/±5-second controls are retired. `heading-draft` now identifies the
adjustable dial; `eta-field-minutes` and `eta-field-seconds` identify wheels.
Commit/Cancel identifiers remain or are made explicit as `commit-eta`/`cancel-eta`.
Amendment field/Clear identifiers remain. No production gallery is added.

ETA wheel input emits one second or sixty seconds per physical row. Feature
adjustment clamps deliberate input to the current minimum; clock advance alone
does not modify a draft. Commit-time validation and recording commands retain
final authority. Arithmetic rejects overflow without changing state. ETA never
inherits amendment duration limits, full-duration wrapping, unset or Clear.

Read-only plan inspection, accepted amendment inspection, reference estimates,
recorded history, non-navigation clock inputs and optional cue text fields are
not editable heading/elapsed-ETA consumers. Imported Flight Plans and persistence
schemas are unchanged. RepeatingActionButton remains available to other controls.
