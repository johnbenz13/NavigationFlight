# AP12 final live verification

Device AP01-iPad-11-Reference, portrait 834×1194 points. Session AP12 Final Handoff left open and app running Armed inspection. Reduce Motion restored OFF (original value).

Artifact base: `/var/folders/37/w2lgd8v96_348s1hxcxgwlcr0000gn/T/ActionArtifacts/F377913F-4C06-45A7-8ED9-C8EE50280DFC/DeviceInteractionSynthesize/`.
Each prefix below has `-screenshot.png`, `-hierarchy.txt`, `-logs.txt`.

| State | Prefix |
| --- | --- |
| Armed console before interactions | AP12 Final Handoff-22_55_42_552 |
| Real vector tap accepted values | AP12 Final Handoff-22_55_53_522 |
| Map tools, no Route waypoints | AP12 Final Handoff-22_56_04_781 |
| Settings Reduce Motion ON, value 1 | AP12 Final Handoff-22_56_21_014 |
| Reduce Motion accepted values | AP12 Final Handoff-22_56_41_570 |
| Reduce Motion discard confirmation | AP12 Final Handoff-22_56_50_019 |
| Reduce Motion Keep armed | AP12 Final Handoff-22_56_55_818 |
| Reduce Motion Disarm/edit Ready | AP12 Final Handoff-22_57_00_081 |
| Reduce Motion rearmed | AP12 Final Handoff-22_57_06_633 |
| Settings Reduce Motion restored OFF, value 0 | AP12 Final Handoff-22_57_19_334 |
| Final owner Armed inspection | AP12 Final Handoff-22_57_28_750 |

Map AX center hitPoint (417,491) had no effect; after this confirmed no-op, screenshot vector midpoint (319,806) opened first leg static accepted values 087° /03:20, optional cues Not set, Done. This is the actual vector interaction, not the row tap. No amendment-map-input present in accepted inspection hierarchy. Map tools contains Drift lines, Charts, Inspect flight plan; Route waypoints absent. Map center tap did not append points or change Armed state.

With actual Reduce Motion ON, row inspection→Done→discard dialog→Keep armed→Disarm/edit→rearm succeeded. First leg retained 087°/03:20; active timer advanced monotonically (01:23 before disarm,01:27 Ready,01:34 rearmed,01:56 final), never reset. Original active destination Ramat returned during Ready; departure point became pending again after arm. No unintended motion observed in completed interaction captures; screenshots are not temporal animation recordings.

Geometry: console scroll viewport x20 y998 w794 h95.5, 20pt horizontal insets. Current-leg strip x20 y886 w794 h60. Armed title y958.8 h26.5. Disarm/edit x20 y1093.5 w144 h58; discard x172 y1100.5 w147 h44. Read-only values panel scroll x20 y194 w390 h572; Done x36 y772.5 w358 h58. Confirmation Keep armed/Discard each140×48. Pending pencil48×48. Rows50pt high, scroll within console; initially row2 partly clipped and row3 below viewport. No overlapping text found at normal iPad text.

No source/Git/build/tests changed by this verification agent. No session end/app stop performed.
