# Verification — 2026-12-12 UTC

Linux x86_64, Godot 4.7.2 stable official ed1daf0bf. The project was imported, exported to artifacts/OUTSHIFT.pck with compiled GDScript and smoke launched headlessly and via OpenGL on dummy X11. The first sandboxed editor invocation logged blocked TCP listeners. The final permitted pack run finished without these errors. The graphical driver rejected V-Sync. See artifacts/pack.log and render.log.

## Executed regressions

Run ./verify.sh. Scripts exercise the actual project in headless mode at fixed 100 Hz with synthetic inputs. Logs in artifacts use the following names.

| Log | Result and coverage |
|---|---|
| drive.log | PASS. Ride height, acceleration, shifts, cornering, braking, drift separation and a wall impact. See VEHICLE_PHYSICS.md |
| world_check.log | PASS. All cars stayed in their parking bays over 150 physics steps. 42 occlusion volumes, 42 route agents, 158 light locations |
| flow.log | PASS. Pickup, failed recipe, ECU craft, stacking, capacity rejection, purchase, sale, deposit, entry, installation, exit, reentry, synthetic race and drift scoring, collision cancellation, repair, wash, save twice, corrupt primary, recover backup, drive to z −24.9, tow, search and door interaction |
| input.log | PASS. Injected two touch indices, drag, simultaneous steering and gas then release |
| impact.log | PASS. Character walks, then coupe starts on a collision course, fractures a crate around 10.41 m/s and spawns a bolt |
| drift.log | PASS. Coupe at drift pad with throttle, right steer and handbrake. Peak 53.38° slip, 29.05 points, $7 reward |
| route.log | PASS. Input-driven coupe ran all eight checkpoints in 62.9 simulation seconds from the garage. Cash went from $320 to $570 |

The race and drift drivers supply analog commands. The drift and crate tests position the car at their test sites before applying controls. The isolated service test supplies damage directly and verifies that a brake repair leaves gearbox damage intact. The wall test separately verifies collision damage. This evidence covers connected segments rather than one uninterrupted human session.

## Captures

Inspected actual PNGs from the running game. 12 shows the menu, 26 the character, 40 the shop, 56 the countdown, 70 the touch overlay at the drift pad and 84 the daylight intersection. The last two use scripted camera and vehicle placement. lineup.png is a separate vehicle study. Corrected initial overexposure, a spawn collision and numeric seat validation during testing. The initial audio generator run reported a playback leak at shutdown. Final dummy-audio capture skips synthesis. Real-device audio remains open.

## Mac regression additions

The headless suite now has nine checks. The recovery test parks another vehicle in the preferred tow bay, verifies the drivetrain resets without losing condition, then blocks all six bays with loose parts and checks that towing leaves the car and race untouched. The district check moves the camera away and checks that nearby traffic collisions remain active. The flow check covers countdown, cancellation, left and right calls, and finish guidance.

Run `./run.sh --script route_test.gd` on a graphical desktop to drive the complete course with the rendered game. This reports measured frame intervals and counts frames over 33.33 ms. Leave the game window visible during this run. The separate `./verify.sh` run uses a fixed clock for repeatable simulation tests and omits display timing.


## Integrated acceptance

The input-driven run in artifacts/acceptance.log starts at the title, walks to the board, collects it, enters the coupe and banks a 30.9-point physical drift for $7 and 6.2 Driving XP. It hits a wooden crate at 13.7 m/s, spawns a Bolt and returns to the workshop. Menu callbacks craft an ECU, store a Bolt, install the engine upgrade, repair the car and wash it. The resulting balance is $288. A private save is loaded into a fresh scene and the car drives away. Follow-up assertions cover legacy saves, duplicate loot prevention and a new game's rebuilt crates.

The touch test injects multiple contacts, release order, concurrent action taps, menu interruption, and phone and tablet safe rectangles. These tests cannot measure thumb reach or physical device latency.

## Apple outputs

Godot 4.7.2, macOS 27.2.1, Xcode 27.2, iOS SDK 27.2. All nine scripts passed, the compiled pack launched headlessly and the universal ad hoc signed development app passed codesign verification. A separate Mac application smoke run exited normally. The app opened in its own window with audio. The standalone app includes its own runtime. The arm64 Debug iOS device target compiled with CODE_SIGNING_ALLOWED=NO. Xcode warned about pragma once in the generated bridging header and skipped App Intents metadata. No iOS launch was attempted. The earlier Linux V-Sync warning remains in artifacts/render.log. The current Mac captures use artifacts/mac-capture.log and replace the numbered PNGs. The scripted captures show the scene and HUD rather than sustained performance. An earlier capture logged a shutdown leak after spatial emitters were added. The final capture completed cleanly after explicitly stopping the emitters before quit.

## Port Dispatch regression run

All 11 scripts in ./verify.sh passed under Linux Godot 4.7.2. The full route took 62.9 simulated seconds. The acceptance run verified the upgrade, repair, wash and reload sequence. The flow test also covered a legacy save without jobs and preserving a healthy backup on the first write after recovery.

* delivery.log covers a crafted ECU, accepted order, save and reload, a physical drive to Tide Salvage, unloading, a $155 payment and consumption of the part. Additional simulated samples test loss of the bonus, interrupted unloading and duplicate payment prevention. Only the Tide Salvage order received a full driving test.
* surface.log records dry road, dry gravel and wet gravel Vela speeds of 10.85, 7.56 and 5.79 m/s in the same acceleration test. Dust emission was checked programmatically.
* ./pack.sh completed the updated export and headless smoke launch. For source screenshots run `./run.sh --audio-driver Dummy --fixed-fps 30 --script dispatch_capture_test.gd` with a display. Inspected dispatch.png, salvage.png and yard.png. The dummy display rejected V-Sync. Earlier Apple results apply to the prior revision.
