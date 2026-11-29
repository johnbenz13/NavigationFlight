# Proposed reconciliation of #212 · Tracking parent

Tracker update approved by John · 2026-11-29; publication explicitly requested.
Retain existing #212 as the
source of its approved Debrief/diagnostic outcome; do not create another umbrella.
This is not a fifth implementation slice.

During publication, retain the original marker
`navigationflight:in-flight-route-amendment:RA-T09`, original requirements
RA-07/17/18/22/23 and historical approval links. Add the current approved FA-09/10
and technical/design authorities, explicit later supersessions and two native
implementation children:

1. [Debrief route history](03-debrief-route-history.md).
2. [Diagnostic v2 evidence](04-diagnostic-evidence.md).

Keep existing blockers #209 (closed) and #210 (open). Each child is blocked by
#210 for the real journal/Undo interface. Neither child blocks the other; parent
completion requires both. #212 becomes a tracking parent, not an implementation
entry that duplicates either child's scope.

Parent completion checklist after publication:

- [ ] Debrief child merged with original/bypassed/operational/observed-track roles,
  sequence/event/Undo selection, shared boundaries and no-GPS route evidence.
- [ ] Diagnostic child merged with validated normalized v2 round-trip, v1 public
  compatibility and observed-track-only GPX regression.
- [ ] Each original #212 requirement maps to passing child evidence; no requirement
  disappears because it moved into a child.
- [ ] Exact approved Figma nodes plus corresponding simulator screenshots and
  explicit John approval satisfy visual/mixed criteria on supported devices.
- [ ] Parent evidence comment consolidates both children; issue closure follows
  merged PRs and recorded acceptance, not planning or children merely being created.

This changes tracking/granularity only. Product/design/technical decisions and the
enriched breakdown are approved. John explicitly requested publishing the update
and creating children. No application implementation is authorized here.
