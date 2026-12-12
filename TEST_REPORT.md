# Verification — 2026-12-12 UTC

Linux x86_64, Godot 4.7.2 stable official ed1daf0bf. The project was imported, exported to artifacts/OUTSHIFT.pck with compiled GDScript and smoke launched headlessly and via OpenGL on dummy X11. The first sandboxed editor invocation logged blocked TCP listeners. The final permitted pack run finished without these errors. The graphical driver rejected V-Sync. See artifacts/pack.log and render.log.

## Executed regressions

Run ./verify.sh. Scripts exercise the actual project in headless mode at fixed 100 Hz with synthetic inputs. Logs in artifacts use the following names.

| Log | Result and coverage |
|---|---|
| drive.log | PASS. Ride height, acceleration, shifts, cornering, braking, drift separation and a wall impact. See VEHICLE_PHYSICS.md |
| world_check.log | PASS. All cars stayed in their parking bays over 150 physics steps. 35 occlusion volumes, 42 route agents, 153 light locations |
| flow.log | PASS. Pickup, failed recipe, ECU craft, stacking, capacity rejection, purchase, sale, deposit, entry, installation, exit, reentry, synthetic race and drift scoring, collision cancellation, repair, wash, save twice, corrupt primary, recover backup, drive to z −24.9, tow, search and door interaction |
| input.log | PASS. Injected two touch indices, drag, simultaneous steering and gas then release |
| impact.log | PASS. Character walks, then coupe starts on a collision course, fractures a crate around 10.46 m/s and spawns a bolt |
| drift.log | PASS. Coupe at drift pad with throttle, right steer and handbrake. Peak 53.38° slip, 29.05 points, $7 reward |
| route.log | PASS. Input-driven coupe ran all eight checkpoints in 62.8 simulation seconds from the garage. Cash went from $320 to $570 |

The race and drift drivers supply analog commands. The drift and crate tests position the car at their test sites before applying controls. The service test supplies damage directly. The wall test separately verifies collision damage. This evidence covers connected segments rather than one uninterrupted human session.

## Captures

Inspected actual PNGs from the running game. 12 shows the menu, 26 the character, 40 the shop, 56 the countdown, 70 the touch overlay at the drift pad and 84 the daylight intersection. The last two use scripted camera and vehicle placement. lineup.png is a separate vehicle study. Corrected initial overexposure, a spawn collision and numeric seat validation during testing. The initial audio generator run reported a playback leak at shutdown. Final dummy-audio capture skips synthesis. Real-device audio remains open.
