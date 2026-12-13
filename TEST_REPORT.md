# Mission III verification — 2026-12-13 UTC

Started from e97cd610d57008229c45b4586cde9948ef14907e. Local gameplay revisions 4429e89 and 2012543. The starting archive passed all 18 original regression scripts and a headless resource pack launch. The final clean source checkout passed ./tools/check.sh with Godot 4.7.2 stable official ed1daf0bf on Linux x86_64. It exited 0 with 64 GDScript validations, 25 headless regressions, export and 10-frame pack launch. No warning or error matches in the clean CI log. The hosted workflow was not run for Mission III.

## Reproduce

```sh
./tools/check.sh
./run.sh --headless --fixed-fps 100 --quit-after 23500 --script career_test.gd
mkdir -p build/inspection
EVIDENCE="$PWD/build/inspection" ./run.sh --main-pack artifacts/OUTSHIFT.pck --audio-driver Dummy --fixed-fps 13 --quit-after 80 --script "$PWD/tools/kestrel/inspect.gd"
```

The last command needs a graphical display. Final PCK SHA-256 is `ad1c2240e26a2aac091a2f3f1b7b2a9858d5a88e2f64e883062815c44360216a`. The external script ran against that pack and verified the Kestrel, slide tire purchase, $250 balance and acceleration to 3.98 m/s. See artifacts/mission3/pack-inspection.log. V-Sync unsupported on the dummy X11 display.

## Regression evidence

Individual outputs live under artifacts, named like the script without _test. The CI runner always creates fresh build/check results.

| Group | Executed outcomes |
|---|---|
| drive, handling, surface, chassis, dynamics | Baseline handling and drive logs matched byte for byte. Wet stop 21.315 m with zero locked ticks. Mirrored split-grip, 80 mm strip, three-way impacts, slalom and measured drivetrain effects passed. |
| world_check, prop_reset, recovery, impact, parked | 43 volumes, 42 NPCs, 167 lights. Two resets of 128 props, tow, crate impact and four wake paths passed. |
| flow, acceptance, input, workshop | Actual Sandbox and Continue buttons, synthetic keys, pickup and service. Multitouch and inset rectangles passed. Walked through the central opening, drove the pickup in and triggered all five inside menus with E. |
| drift, route, split, delivery, navigation | Drift reward, cancellation and all eight gates, recorded splits, delivery settlement and three routed customer drives passed. |
| save, component, ownership | V1 and V2 migration into schema 3, backup preservation, future-version rejection, malformed data, interrupted staging file, dirty debounce, pause notification, two R320s, cross-VIN mismatch, condition, sales, settings and isolation passed. |
| economy, career, roadside | 50 shop-funded craft/resale cycles per recipe all lost cash overall. Two real physics laps and a load across modes passed. Phone recovery, emergency restart and subsequent driving passed. |

The automated career drives the starter after collecting a Board and crafting an ECU. It finished in 72.33 s, bought the $270 project, replaced its seized engine for $145 and ran the coupe in 68.19 s. It fitted Rally 6 and washed the car, then verified $151, two records, ownership, the upgrade, XP and the odometer after reload. It uses menu callbacks and input signals. The avatar is positioned at the purchased car's door for the second entry. The separate ownership fixture supplies funds to exercise the two-coupe edge case. These are deterministic integration tests. Human enjoyment, tutorial clarity and session length remain open.

Early failures involved JSON numeric comparison, obsolete title bindings and exact floating-point mileage equality. The final test uses the real replacement buttons and a 1e-8 km tolerance for a measured 2.91e-11 km serialization difference. The ECU previously yielded $30 from $26 retail inputs and now sells for $23.

## Visual evidence

artifacts/mission3/before and after contain matching in-engine PNGs for works, facade, interior, day, rain, coupe, detail, walking, driving, drift, garage, touch and yard_day. The baseline interior angle looks into a cutaway with no usable interior. The after folder also includes the title, market, build and phone interfaces plus rack and telemetry from the final exported pack. Studio images under studio use the separate Godot vehicle inspection rig. Review found wheel-arch gaps in the early Vela and Atlas meshes. The corrected versions are used in the pack. The wider district remains stylized. See PERFORMANCE.md and DEVICE_CHECKLIST.md for measurements and unresolved platform coverage.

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

## Mission IV • Linux local

At e60e28c the clean archive passed ./tools/check.sh including the 25 existing scripts and pack smoke. The final run exited 0 with Godot 4.7.2, 67 script checks, 26 regressions and headless pack smoke. No backend paths appeared in the pack log. See artifacts/mission4/offline.txt. The new fault test exercises eight injected storage failures and sale replay, without filling a real disk.

./backend/check.sh passed headlessly and with CAPTURE_DIR under Xorg on Linux x86_64, Node 24, real local PostgreSQL 18 and Chromium. See artifacts/mission4/headless.txt and check.txt. The three-account API fixture tested simultaneous HTTP buyers, scoped authorization, reservation, failure rollback, identical retry after API process restart, transferred vehicle bundle, capped contract and ledger reconciliation. PostgreSQL stayed running.

The separate browser fixture used two accounts in sequence. Three alloy purchases, a craft and a $99 sale left the seller $1,059 and the buyer $901. The original component UUID was installed on the same Vela UUID in both clients. Native practice moved 8.63 m in the graphical capture and preserved the wallet and setup. A disposable offline save with altered cash did not alter the online balance. A subsequent $5 native alloy purchase appeared on browser login at $896. A first isolation fixture incorrectly opened Sandbox, activating its save guard. The corrected test reads the private fixture from the title context. Reviewed network.jpg, garage-phone.jpg, market.jpg, network-fleet.png and network-practice.png in artifacts/mission4. The phone image uses a 390 by 844 browser viewport. No hosted CI or Apple execution in this run.

## Mission V • local Linux
./tools/check.sh passed 68 script validations and 26 offline regressions. After the final narrow vehicle refresh change ./pack.sh passed again. ./backend/check.sh passed on isolated PostgreSQL 18.4 including TypeScript build, old and new HTTP and native scenarios and Chromium. node ui/smoke.mjs ran separately and passed before being appended to CI. Browser widths 390, 768 and 1366. No hosted run. See artifacts/mission5/results.txt and offline.txt.

The three-driver scenario uses HTTP and actual Godot. A press survived API restart, one of two claims succeeded, a dropped purchase response reconciled after login, another purchase failed and the same VIN reached 92%. Supplier received $35 once. Wallet sums matched. A second session reserved the practicing Kestrel. Compact refresh initially retained the stale cached vehicle. Replacing just its bundle fixed the failing test. Graphical test drove 9.84 m on llvmpipe and verified cancellation and unchanged wallet. Separate Playwright flows exercised browser refresh recovery and two-way purchases. No single continuous three-browser session or native OS termination test.

### Windowed collections
Hosted push checks passed for b0b066f. Local ./backend/check.sh and ./pack.sh passed with windowing. The API test seeded 62 cars and 58 listings and verified that all UUIDs matched the unpaged result exactly once and components stayed with their cars. Small-account browser and native tests passed. Large-account Load more controls still need UI automation. Final browser wording passed node --check.
