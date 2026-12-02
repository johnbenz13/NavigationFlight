# iPad direct interaction evidence

Device: AP01-iPad-11-Reference, iPad Pro 11-inch (4th generation), iPadOS 27.2, UDID 07C2B017-8241-45BD-B859-E82C930C634F. Portrait, 834 × 1194 points, default system text size. Disposable representative-v7 plan fixture; see fixture-provenance.json for the second fixture used for the pending-reminder handoff.

Verified using the previously successful build provided by the coordinating agent, before its subsequent unreadable-package handoff guard change. These captures establish unchanged successful-path behavior; final installed-binary provenance must be refreshed after the next build.

Real Settings > Accessibility > Motion Reduce Motion was switched from OFF to ON (reduce-on.txt value 1). Pending recovery gate Continue restored the reminder. Both reminder actions measured 50.5 points high. Keep Recording removed the reminder and preserved recording. Recording disclosure reported GPS unavailable · Recording continues; Complete Navigation measured 50.5 points high. Its manual confirmation alert presented Confirm & End Flight and Cancel, both 48 points high. Cancel preserved active recording; opening Complete Navigation again and confirming produced Recording ended · Complete and Flight Completed · Recording Ended. Settings Reduce Motion was restored OFF (reduce-off.txt value 0).

The initial restored checklist overlay was closed to inspect cockpit legibility. No overlap or clipping was observed in the changed reminder, disclosure, or manual confirmation states at this size. The synthetic plan is near coordinates 0,0 and has no base-map coverage; its white map background is fixture context.

A window resize was attempted through the system resize grabber; window geometry remained 834 × 1194 points. Resizing is unverified by this attempt. No application code was changed to address tooling behavior.

Device Hub was located relative to active xcode-select (/Applications/Xcode.app/Contents/Developer), at ../Applications/DeviceHub.app. Opening required execution outside the sandbox; succeeded. A fresh disposable reminder fixture remains live on the iPad in portrait. The owner should select AP01-iPad-11-Reference in Device Hub and View Screen if needed. Live preview must be refreshed after the next build.

The standalone device interaction tool returned applicationState NotRun after app launch via simctl; hierarchy consistently identified the live Navigation Flight process and rendered state, so process/hierarchy evidence was used. No tests or builds ran during this inspection. git diff --check passed afterward.

Final refresh: installed the successful 15:08:48 guard-change build, launched disposable pending fixture process 93466, continued recovery, and verified live reminder in portrait 834 × 1194 points. Exact executable SHA256 and launch environment are in final-build-provenance.json. final-live.png/txt are the final preview captures. Reduce Motion remains OFF.

Resize diagnosis: activating com.apple.springboard as required by the resize-grabber hierarchy annotation moves to the Home Screen (resize-system-activation.png/txt). The held drag therefore cannot operate the hidden application resize handle. A second held-drag attempt left the cockpit at 834 × 1194 points after reactivation (final-live.txt). This is a device-interaction tooling limitation; resized cockpit behavior remains unverified. No additional resize retries were made.
