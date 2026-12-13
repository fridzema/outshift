# Greyhaven chassis

Godot RigidBody3D, SI units, local forward −Z. Set kind before adding the node. Spawn on level ground with the origin about 0.85 m above the road. Drive through normalized throttle (negative brakes then reverses), steer (positive right), handbrake and assists. Poll impact in m/s and reset after handling it. Set wet false for dry tarmac and tag loose surfaces gravel.

| Model | kg | Wheelbase m | Static front load | Front torque | Peak Nm | Final drive |
|---|---:|---:|---:|---:|---:|---:|
| Vela |1060|2.49|59%|100%|153|4.10|
| Kestrel |1390|2.72|51%|0%|382|3.72|
| Atlas |2150|3.21|55%|43%|375|4.25|

## Force loop

At 100 Hz each suspension ray samples a contact point and normal. Static wheel share sets preload, stiffness scales with supported mass and damping is 67% of critical. A custom low center of mass sets axle loading. Road reactions applied at the actual contact positions produce pitch, roll, yaw and dynamic weight transfer. CCD and a separate chassis collider handle rigid impacts. Linear and quadratic resistance approximate rolling and aerodynamic losses.

RPM follows the driven axle speeds with an idle and launch floor. A parabolic torque curve drives six automatic forward gears and reverse with torque interruption during shifts. Axles share a viscous coupling between their wheels. Ackermann angles and angular chassis velocity determine wheel-local contact velocity. Predicted wheel spin incorporates drive torque and brake torque. A semi-implicit approximation resolves longitudinal slip against effective tire stiffness and rotational inertia. Lateral slip angle generates cornering force up to the remaining friction ellipse. The handbrake clamps rear wheel spin and reduces rear lateral force. Assists limit steering at speed, feed in countersteer and trim excessive straight-line wheelspin. Try a short handbrake tap around 50 km/h in the coupe, unwind the steering and modulate the throttle.

Mods in order add 26% torque, 16% grip, 32% spring rate, 28% service brake torque, extra differential coupling, alternative paint, wheel finish and 55 mm lowering. Component wear scales output, grip, brake torque and spring rate. Collision severity uses chassis velocity change while contact is present. Nose displacement and finish respond to damage.

## Regression

Run `./run.sh --headless --fixed-fps 100 --script drive_test.gd`. The bench checks ride height, acceleration, shifts, cornering, handbrake slides, distinct rear-drive response, deceleration and wall damage. See artifacts/drive.log. In the Apple M5 Pro headless run, after four seconds at full throttle the cars reached 15.6, 17.5 and 18.2 m/s respectively. Following the same steering and handbrake inputs at frame 700 the slip angles were 21°, 49° and 26°. A separate Vela hit a wall with a 15.95 m/s velocity change, leaving 61.7% body condition. Run `./run.sh --fixed-fps 30 --script showroom.gd` on a graphical desktop to regenerate artifacts/lineup.png.

This is a simcade model. Single-point suspension can miss abrupt edges, ground velocity is assumed zero, and the clutch and tire relaxation are approximations. An automatic direction change from motion requires ground speed at or below 0.22 m/s for 180 ms. Releasing the pedal and requesting the opposite direction at rest selects it immediately. During a spin the selector watches total ground speed, including sideways velocity. The wall test does not validate all collision geometries. Rotating tire inertia under loss of contact, uneven roads and on-device input tuning still need work.

## Road and yard contact

The district floor carries the `pavement` group. Each wheel samples `surface.gd` at its ray hit in world X/Z. The scrapyard and renderer share the same 68 m square. Grip blends across a 1.1 m margin of scattered aggregate. The crosswalk sampler follows the white stripes at 90 m intersections and softens each stripe edge by half a tire width. Thin lane lines retain road grip. Separate colliders in the `gravel` group act as loose ground anywhere.

| Effective peak friction before tire and wear modifiers | Dry | Rain |
|---|---:|---:|
| Asphalt | 1.11 | 0.94 |
| Crossing paint | 1.03 | 0.78 |
| Scrapyard surface | 0.72 | 0.54 |

Loose ground deposits dirt faster, especially in rain. Each loaded rear wheel throws dust above 2.83 m/s on dry aggregate. The particle budget is 18 particles per rear wheel. Grip values are design estimates. They do not model changing soil depth or standing water.

Run `./run.sh --headless --fixed-fps 100 --script surface_test.gd` for boundary, crossing, split-contact, acceleration, dirt and emitter checks. In a Linux headless run, three identical Velas after 2.2 seconds of full throttle reached 10.85 m/s on dry asphalt, 7.56 m/s on dry gravel and 5.79 m/s in wet soil.

## Service braking and manoeuvring

With assists enabled, service brake torque at each wheel is limited by its instantaneous road grip, normal load, radius and estimated torque to decelerate its own rotating mass. Steering demand or lateral slip reduces that ceiling to reserve grip for cornering. The limiter fades out between 3 and 1 m/s wheel-path speed. This approximates ABS with knowledge of the simulated contact forces. It does not simulate hydraulic pressure cycles. Disabling assists permits full lockup. Handbrake initiation bypasses modulation.

The rack reaches full 0.59 rad lock at up to 3 m/s, then blends back to the driving curve by 7 m/s. Its parking sweep rate is 4.3 rad/s, versus 2.7 rad/s in motion. Countersteer assistance fades in between 3 and 5 m/s forward speed. A spin cannot trigger parking-rate steering while ground speed is high.

Run `./run.sh --headless --fixed-fps 100 --script handling_test.gd` for the wet Kestrel bench. Rolling starts set chassis and wheel velocities together after suspension settling. Values below are Linux Godot 4.7.2 measurements with assists enabled.

| Test | Before | Revised |
|---|---:|---:|
| Straight stop from 20 m/s to under 0.22 m/s | 20.90 m | 21.31 m |
| Rear wheel lock during braking above 5 m/s | 150 ticks | 0 ticks |
| Lateral displacement after 1 s at 65% steer and full brake from 20 m/s | 0.26 m | 1.63 m |
| Reverse selection relative to stop threshold | 50 ms early | 180 ms later |
| Forward yaw after 1 s at full lock from 3 m/s | 25.7° | 29.5° |
| Reverse yaw magnitude in the same test | 26.2° | 30.4° |

The revised calibration trades 0.41 m of straight stopping distance for steering authority. Lock is measured when the left rear tread speed falls below 45% of chassis speed. An unassisted control retained 150 lock ticks. A separate spin fixture starts at 10 m/s sideways, 3 m/s forward and 1.3 rad/s yaw. With the brake held, it reached the stop threshold in 1.21 s before engaging reverse. These measurements cover one chassis and level pavement. They do not establish stopping distances across all surfaces, loads or upgrades.

After parking, loading or towing, all four suspension rays refresh before the next tire force calculation. Cached ground contacts from a previous location could apply a large roll moment to the new pose. The sequential delivery test checks that the car remains upright after each return tow.

## Mission II calibration

TireShop supplies front/rear grip and skid wear multipliers. Road uses 1/1/1, sport 1.16/1.16/1.45 and slide 1.04/0.83/1.20. Below 10% tire health grip drops sharply. Free wheels integrate axle torque, differential coupling, braking and a 1.5 Nm drag torque without applying ground forces. The existing discrete wheel solver and chassis proxy remain. Failed engines and transmissions cut drive torque. Chassis-local acceleration direction estimates impact face. A positive Z impulse biases engine damage, a negative one gearbox damage and lateral impulses running gear. This cannot identify an exact contact patch.

F3 when driving shows acceleration magnitude, yaw speed, steering, RPM and gear. Each wheel row shows compression (mm), normal load and longitudinal/lateral forces (N), slip angle (degrees), slip ratio, wheel speed (rad/s), applied torque and requested brake torque (Nm). Samples are reused each tick. The assisted braking reference is a wet stop from 20 m/s around 21.3 m with no sustained lock. Retain the 100 Hz tick until recalibrating combined forces and launch control at a different rate.

## Split-grip braking

The first right-side wet asphalt / left-side gravel test produced 54.17° peak yaw without steering. The assisted brake limiter now uses the opposite tire's prior coefficient plus 0.045 as a cap when the difference exceeds 0.22 and both contacts were loaded. Sampling the last complete axle avoids favoring whichever wheel runs first. This limits commanded brake torque, leaving actual road grip available for steering. The filter is off with assists disabled or handbrake engaged.

The 20 m/s test now reaches 2.93° peak yaw, with 34.44 m forward travel before speed falls below 0.5 m/s, up from 25.53 m. Forward displacement understates path length when the vehicle yaws. The trade-off is intentional and warrants human review. The flat wet control remains at 21.26 m. Over a right-hand 80 mm strip, peak axle travel difference was 80 mm and peak absolute roll was 2.65°. All four wheels were loaded again at 1.5 s. See chassis_test.gd and artifacts/split-grip-before.log.

## Mission III

The wheel solver calculates the steering basis directly from the chassis and steering angle. The presentation pivots follow the result. The 100 Hz tick, chassis proxies and baseline handling are unchanged. Electronic assists use the existing on/off setting. The pause menu adjusts normalized steering gain and controller deadzone. Lead increases from 0.37 to 0.51 seconds between 14 and 32 m/s, with a 36 m/s velocity cap and smoothed response.

The 1.5 s parking gate requires a free seat, handbrake, no input, low linear and angular velocity, and four loaded contacts on flat static ground. A dormant chassis sleeps with its four automatic rays off. One manual support probe every third tick covers the whole axle set within 120 ms. Entry, impact, tow, pose changes, refresh or lost support reactivate the solver. See parked_test.gd.

A fitted gearbox scales final drive (Factory 1.0, Rally 1.18, Tour 0.88). The Kestrel RS long block scales torque by 1.22. The ECU toggle remains a separate multiplier. At 60% throttle the rear-left Kestrel fixture measured 980.55, 1157.05, 862.89 and 1196.28 Nm for stock, Rally, Tour and RS respectively. Menu comparisons use nominal values before wear.

Mirrored gravel/wet tests across three vehicles and three compounds gave 1.79–4.31° peak yaw and 30.06–35.58 m forward stopping displacement. The existing conservative brake cap remains. At 25 m/s each chassis reversed yaw seven times in the slalom. Directional impacts used real obstacles. See artifacts/dynamics.log. These fixtures do not establish human preference or complete handling coverage.
