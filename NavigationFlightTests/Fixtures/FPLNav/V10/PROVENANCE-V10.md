# V10 Flight Plan fixtures

Both inputs are synthetic regression fixtures. The Flight reader accepts
V5, V7, V8, V9 and V10. V6 and newer unsupported wire versions retain the
existing invalid-file handling.

- `representative-v10.fplnav` is a byte-for-byte copy of the
  [shared representative example](https://github.com/johnbenz13/fplnav-spec/blob/db819b3b06ce03720965eb3c5fcde1031d7dc2b3/packages/fplnav-spec/examples/v10/representative.fplnav)
  at `db819b3b06ce03720965eb3c5fcde1031d7dc2b3`. SHA-256
  `a85dd66efa02e6baee7f408a647023b22044c508bb17cdd3f24ad319968f7493`.
- `editor-v10.fplnav` captures the bytes written by **Save** on 2026-12-07
  from the Editor's main page, running
  [Editor main at 0845689](https://github.com/johnbenz13/ppl-navigation-editor/commit/08456895757b2f4e9c88545ff9cf17b334403323)
  with locked `@johnbenz13/fplnav-spec@0.5.0`. The synthetic
  `createPrintSelectionSnapshot` seed uses the test project's distinctive
  title and ID, Training Start and Training Finish, an 82 kt leg override,
  independent minute-mark and drift-line flags, and customized appearance
  provenance. Playwright exercised the actual Editor **Open Project** and
  **Save** buttons with the Editor's in-memory file-picker fixture and verified
  the written bytes with the shared V10 decoder. SHA-256
  `40278845d7f6820d3d12e416f09b9f7f0505109af9cd8aab0555f8d020f8240d`.

Decoder tests derive invalid inputs and appearance and map ID variants in memory
from the pinned shared example. The [canonical V10 contract](https://github.com/johnbenz13/fplnav-spec/blob/db819b3b06ce03720965eb3c5fcde1031d7dc2b3/packages/fplnav-spec/docs/FORMAT-V10.md)
defines the wire fields and provenance cases.
