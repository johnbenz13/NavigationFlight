# Owner-authorized landing detector development corpus

On 1 December 2026 John supplied these six bundles again and explicitly requested
that they be saved in the repository and referenced for the coding agent. These
are the original JSON diagnostic exports, preserved byte-for-byte. The redundant
second `.nflightbundle` filename extension was removed; contents are unchanged.
All six SHA-256 hashes match the earlier research inventory at commit `8975c183`.

The files retain precise coordinates, timestamps, identifiers, sensor readings and
embedded Flight Plans. They are intentionally unsanitized original development
evidence under this specific owner storage request. This request supplies the
previously missing opt-in for local inspection/replay; it is not an instruction to
push or independently publish the files. They are outside app/test resource targets.

Use [manifest.json](manifest.json) for exact filenames, sizes and SHA-256 values.
Total: 15,821,418 bytes; 31,974 samples. Verify hashes before replay. Keep originals
immutable; store derived observations/results separately.

| Flight | Date | Samples | Segments | Development interpretation |
| --- | --- | --- | --- | --- |
| Herzliya → Rosh Pina via Jerusalem | 16 Nov | 5,676 | 1 | Probable parking around 15:06 local; missed by historical detector. |
| Herzliya → Rosh Pina via Jerusalem | 23 Nov | 5,467 | 1 | Probable parking around 15:11:46 local; missed by historical detector. |
| Herzliya → Masada | 17 Nov | 3,824 | 1 | Separate short pauses; final low-speed tail only 61 s. |
| Rosh Pina → Herzliya | 16 Nov | 3,240 | 1 | Probable parking around 16:15:16–16:18:27; GPS-only. |
| Rosh Pina → Herzliya | 23 Nov | 3,247 | 1 | Owner-confirmed go-around; final low-speed tail only 60 s; GPS-only. |
| Masada → Herzliya | 17 Nov | 10,520 | 934 | Possible go-around; probable parking 16:23–16:33; later possible device carriage and degraded capture. |

These labels are retrospective and approximate. Historical landing/closure events
are detector outputs, not ground truth. This exposed corpus is development data,
not a held-out performance benchmark. Never extend truncated tails or bridge gaps.

Read the [technical review and implementation handoff](../../../technical/FLIGHT-COMPLETION-ARRIVAL-REVIEW.md)
before changing detector policy. Full earlier owner annotations remain in the
[published research inventory](https://github.com/johnbenz13/NavigationFlight/blob/8975c1832f916c3b0a68ff84d22104eb1f48f351/docs/technical/FLIGHT-COMPLETION-OWNER-BUNDLE-INSPECTION.md).
