# Contact timing and Reduce Motion evidence

Dedicated simulator: NF-Issue-296-Preview, iPad Pro 11-inch M5, UUID 8699EAD2-F479-46C0-AFE9-F1C8A701AE53. Default system text size, portrait. Control hierarchy frame (420,1080.5),174×58 points, hitPoint (507,1109.5). Session Position Check Hold Timing Evidence ended.

Full screenshots and hierarchies: ready, active, ended; rmOn/rmOff (Settings values 1 and restored 0), rmShort, rmActive, rmEnded. A 0.25s hold stayed Ready; 0.65s became Active; a new 0.65s hold then ordinary tap returned Ready under Reduce Motion. Setting was initially off and restored off.

Within-contact video source retained at /tmp/pc312-holds-h264.mp4. Recorded with simctl recordVideo --codec=h264 while synthesizing exactly `t 507 1109.5 2 t 507 1109.5 2 t 507 1109.5`. Retained full-screen frame PNGs extracted with AVAssetImageGenerator, requested timestamps in filenames, 0.02s tolerance. Initial contact shows increasing orange progress at video 1.20/1.30s; Active10 with full progress at1.80s. Restart shows progress at3.40/3.60s and reset Active10/full progress at4.10s. Each contact lasts2s; initial progress begins near1.1s and restart near3.3s, so acceptance at1.8/4.1 is before release. This is visual timing evidence, not a precision latency benchmark. No overlays/crops/image alteration applied. The command's final ordinary tap ended disclosure.

Filtered retained recording journal is position-check-events.ndjson. The H264 video corresponds to requests sequences20 and22 (07:47:50/53Z) and final tap end23 (07:47:54Z). Earlier sequences4 and6 correspond to an earlier two-hold trial (07:45:19/21Z). Exactly one request each; system ended event21 occurs with replacement request22 at restart, not release. The earlier trial similarly has end5 paired with request6. Replacement request closes prior evidence lifecycle as designed. Later records include further timing captures and Reduce Motion trial; the latter requests sequences8/10 and tap-triggered ended11 (journal origin system) correspond to07:46:38/43Z. Source journal: application container029D6E2D-4837-47C2-87D1-EB3B490C0C08/tmp/position-check-7C3EECD7-5980-4D9F-A057-E82FF32A9E17-recordings/b23fc1ec-d71b-403b-b47d-0ede21df397d/events.ndjson.

An initial HEVC recording could not decode with AVFoundation. Concurrent screenshot trials had sandbox/timing limitations and were discarded; those trials are not acceptance evidence. The H264 video and extracted frames above supersede them.

Binary provenance: parent confirms DeviceInteractionInstallAndRun before this verification installed the final holdPolicy struct implementation built at09:41:47; no production changes occurred afterward. The subagent did not build or install an alternative binary.

H264 SHA256: df827e41f47704e7d9943660a2aec4ecf454ef3b93f9cb7cc8f29587f6ea5d57. Retained video frames are full-screen 1668×2420 pixels; frame filenames specify requested seconds from video start (±0.02s extraction tolerance).
