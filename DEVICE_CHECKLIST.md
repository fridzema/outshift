# Apple verification gate

Use a Mac with Xcode selected, matching 4.7.2 templates and authorized signing where required. Preserve device saves. Record Git revision, device, OS, power state, ambient conditions and renderer with each run.

1. Run ./tools/check.sh, then ./build_apple.sh macos and ./build_apple.sh. Check import errors, launch the Mac app and confirm the iOS generic ARM64 build in build/xcode.log. Verify the GLB and shader ship. Record simulator and hardware results separately.
2. On a provisioned iPhone 13 Pro Max and an iPad, test both landscape directions. Check the home indicator, cutouts, menus, telemetry and map. Combine steering, handbrake, brake and throttle with independent touches. Disconnect and reconnect a controller during play.
3. Use a disposable test career. Pick up the Board, fit the ECU, mount and wear slide tires, refit road tires and finish Harbor Run. Interrupt a delivery, background with a pedal held and resume. Check pause, audio, input release and restoration from automatic and manual slots after a process restart. Verify tire wear and balances exactly once.
4. Repeat a fixed route in rain and daylight in each mode for at least 15 minutes. Capture Instruments Game Performance, Metal System Trace, allocations and energy. Report interval percentiles, maximum, missed deadlines, resident memory and thermal state early and late. Compare present waits against CPU work, shader creation and GPU completion before deciding on synchronization changes.
5. Targets are 16.67 ms performance and 33.33 ms quality. Block release on data loss, stuck input, recurring exceptions or unexplained stalls. Keep signing materials, device IDs and raw personal traces out of source control.
