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

This is a simcade model. Single-point suspension can miss abrupt edges, ground velocity is assumed zero, and the clutch and tire relaxation are approximations. A direction change requires ground speed below 0.8 m/s. Holding brake through a spin now continues braking even when longitudinal speed crosses zero. The wall test does not validate all collision geometries. More work is needed on recovery after spins, rotating tire inertia under loss of contact, low-speed steering feel and on-device control tuning.
