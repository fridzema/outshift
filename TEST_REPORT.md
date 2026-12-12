# Mission II verification

Baseline 22567519775b88ed3777e098add8671744fd1c86 passed its original 14 headless regressions, export and pack startup in an isolated source tree. Engine 4.7.2.stable.official.ed1daf0bf on Linux x86_64. The revised launcher also rejected a mock 4.6 binary.

## Clean build

Ran ./tools/check.sh against a new checkout of the staged files, with no imported project cache or player saves. It exited 0 after import, 48 GDScript checks, 18 headless regressions, resource export and a 10-frame pack launch. No warning or error matches in that run. A separate inspection script added outside the pack was checked individually and exercised against that same pack. Hosted GitHub Actions was not run. The upstream download step remains untested on hosted runners.

The final resource pack SHA-256 is `1bcc0414570ecc1d1cccef3732ef35c347d45574b3dac517c3b241e78d2473f9`. CI generates fresh results under build/check. The selected regression logs are in artifacts, one per script with the _test suffix removed.

| Coverage | Executed result |
|---|---|
| drive, handling, surface | Drive and handling logs byte-identical to baseline. Four-second speeds 15.6, 17.5, 18.2 m/s and slide angles at tick 700 of 21°, 49°, 26°. Wet stop 21.315 m with zero locked ticks. Gravel and wet soil slower than road. |
| route, split, drift | Synthetic keyboard cancellation and restart, all eight gates, time 62.4 s, $250 reward, XP and best record checked. Split and drift tests passed. |
| world_check, prop_reset, recovery, impact | 43 occlusion volumes. Two resets of 128 props over eight types. Tow and crate impact passed. |
| flow, acceptance | Collected supplies, drifted, earned $7, hit a crate, installed crafted ECU, repaired, washed and reloaded. Final acceptance balance $271. |
| delivery, navigation | Delivery settlement and all three client routes passed. |
| input, save | Synthetic multitouch, inset layouts, deadzone and active controller selection. Legacy migration, malformed fields, fractional mods, backup retention, unknown version protection and recipe prices. |
| component | All three stations, rack ownership, health, checkpoint recovery, suspension of active session, directional damage, failed engine and repair, free wheel spin and handbrake. |
| chassis | Mixed gravel and asphalt braking plus 80 mm one-sided raised strip. See VEHICLE_PHYSICS.md for measured trade-offs. |

## Rendered evidence

Compared actual 1280 × 720 engine renders in artifacts/before and artifacts/after. The matched filenames are coupe, works, garage, day, rain, touch, driving and drift. The coupe take includes some camera blending. The after-only detail and facade takes lock the camera. Blender regeneration and geometry assertions passed. Blender reported an unavailable optional Draco encoder and a read-only extensions cache. Export used standard uncompressed glTF.

The final pack was also run graphically via the external inspection script. The session picked up the board, entered the Kestrel, fitted Kite D2 for $70 and accelerated to 3.98 m/s. See artifacts/pack-inspection.log and the after/rack.png and after/telemetry.png captures. The X11 driver rejected V-Sync. Software rendering and dummy audio leave physical controls, sound, enjoyment, power use and Apple behavior unverified. These tests use scripted inputs and direct fixture setup in addition to key and touch events.

```sh
./tools/check.sh
mkdir -p build/inspection
EVIDENCE="$PWD/build/inspection" ./run.sh --main-pack artifacts/OUTSHIFT.pck --audio-driver Dummy --fixed-fps 13 --quit-after 80 --script "$PWD/tools/kestrel/inspect.gd"
```

See PERFORMANCE.md for comparison commands. See DEVICE_CHECKLIST.md for outstanding platform work.

## Historical records from earlier revisions

# Verification — 2026-12-12 UTC

Linux x86_64, Godot 4.7.2 stable official ed1daf0bf. The project was imported, exported to artifacts/OUTSHIFT.pck with compiled GDScript and smoke launched headlessly and via OpenGL on dummy X11. The first sandboxed editor invocation logged blocked TCP listeners. The final permitted pack run finished without these errors. The graphical driver rejected V-Sync. See artifacts/pack.log and render.log.

## Executed regressions

Run ./verify.sh. Scripts exercise the actual project in headless mode at fixed 100 Hz with synthetic inputs. Logs in artifacts use the following names.

| Log | Result and coverage |
|---|---|
| drive.log | PASS. Ride height, acceleration, shifts, cornering, braking, drift separation and a wall impact. See VEHICLE_PHYSICS.md |
| world_check.log | PASS. All cars stayed in their parking bays over 150 physics steps. 43 occlusion volumes, 42 route agents, 163 light locations |
| flow.log | PASS. Pickup, failed recipe, ECU craft, stacking, capacity rejection, purchase, sale, deposit, entry, installation, exit, reentry, synthetic race and drift scoring, collision cancellation, repair, wash, save twice, corrupt primary, recover backup, drive to z −24.9, tow, search and door interaction |
| input.log | PASS. Injected two touch indices, drag, simultaneous steering and gas then release |
| impact.log | PASS. Character walks, then coupe starts on a collision course, fractures a crate around 10.41 m/s and spawns a bolt |
| drift.log | PASS. Coupe at drift pad with throttle, right steer and handbrake. Peak 53.50° slip, 29.05 points, $7 reward |
| route.log | PASS. Input-driven coupe ran all eight checkpoints in 62.4 simulation seconds from the garage. Cash went from $320 to $570 |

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

## District map and handling revision

On Linux with Godot 4.7.2, ./verify.sh completed 14 headless regressions successfully. The individual input test also passed after the final D-pad pause-menu adjustment. The pack was rebuilt and smoke launched with ./pack.sh. No errors appeared in the pack log.

| Log | Additional evidence |
|---|---|
| navigation.log | A steering and pedal driver consumed the actual navigation turns and stopped at Fuel, Drift Crew and Tide Salvage, in order. Earnings including clean bonuses were $105, $190 and $155 before deducting supplies. Two tows returned the coupe to Motor Works. No test teleport was used to reach a customer. |
| handling.log | Assisted Kestrel wet stop from 20 m/s measured 21.31 m with zero rear lock ticks. Lateral displacement reached 1.63 m after one second in the steering test. See VEHICLE_PHYSICS.md for methodology and before/after comparison. |
| split.log | Synthetic ordered checkpoint times validated positive and negative differences, cancel, slower and faster finishes, model separation, save recovery, malformed timing rejection and old saves. |
| route.log | Physical time trial finished in 62.4 simulation seconds, earning $250. |
| input.log | Synthetic touch opened the map from the minimap. D-pad right opened it from play and preserved navigation in the pause menu. |

Inspected the rendered district map and both destinations in artifacts/district.png, approach.png, fuel.png, crew.png and arena.png. The capture script stages stationary vehicle poses. The independent navigation test drives the routes. No physical Apple device or live controller was used.
