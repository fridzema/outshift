# OUTSHIFT — Greyhaven District

A native offline driving sandbox for one player. After a macOS build, open `build/OUTSHIFT.app` to play. The app includes the runtime. Source builds use **Godot 4.7.2 standard**.

## Play

For a fresh checkout, put Godot 4.7.2 on PATH and run `./run.sh`. The launcher imports the title icon and Kestrel GLB automatically. Run from this directory on a graphical desktop. The launcher checks `.godot/runtime/Godot.app`, then `/Applications/Godot.app`, then `godot` on PATH.

```sh
./run.sh
# Or build and smoke-test the resource pack, then launch it
./pack.sh
./run.sh --main-pack artifacts/OUTSHIFT.pck
```

You can also import project.godot and press F6 with main.tscn open. On Linux the wrapper directs saves to `.godot/local`. **Back that directory up before clearing the import cache.** On macOS Godot uses `~/Library/Application Support/Godot/app_userdata/OUTSHIFT/` even with the wrapper.

Select Enter district for a fresh session or Load to resume. Collect the Board with E. At G, select Parts & craft, make the ECU using the meter, wire, board and bolt, resume and press G again to install the free engine upgrade. Press E near the central coupe. Drive through the gates after pressing R. The countdown lasts three seconds. The map highlights the remaining route and the upper-left display shows the turn at the next gate. Press R again to cancel. D on the map is the drift circle, east and slightly south. Slide above 25.2 km/h and straighten out for 1.5 s to bank at least 20 points. Drive back or press T to tow to an open garage bay. Towing ends the run and preserves damage. Stop and use G to repair and wash. Save explicitly.

![Motor Works in Greyhaven](artifacts/after/facade.png)

## Workshop and resume

Walk to the marked Inventory, Service or Wash stations and press **E**. **G** opens the workshop directly. Use Orbit for a quarter turn and Tire rack to compare grip, wear and your stored sets. **F3** adds live wheel telemetry while driving.

**Resume autosave** appears on the title screen when a checkpoint exists. It uses greyhaven-auto.json. Activity rewards, vehicle service, tire swaps, application pause and window close trigger checkpoints in regular graphical sessions. **F5** and **F9** still use greyhaven.json. Both slots can recover their previous valid snapshot. A new session can replace the automatic slot. Back up saves before switching builds. Version 1 upgrades on the next write and older builds cannot load version 2.

## Finding your way

Press **M**, press D-pad right, or tap the minimap on touchscreens. Choose one of seven destinations. The map shows north at the top and the minimap rotates with the camera. The arrow points toward the next turn. Guidance recalculates as you drive. Open the map again to clear the route. Delivery and race routes take precedence.

![District map and route to Drift Crew](artifacts/district.png)

Harbor Run now compares each checkpoint against the fastest complete run for the current model. A negative split means you are ahead. The garage displays both the car record and overall best after you finish a run in that car. Save to keep the times.

## Deliveries

At Motor Works, open **G → Deliveries** or **Inventory → Deliveries**. Craft or buy the part first. You can deliver the first ECU to Tide Salvage instead of installing it. Drive north from the garage, turn west into the yard at the amber marker and hold the handbrake inside the ring for 1.5 seconds. Follow the amber street route or take a shortcut. Stop inside the destination ring.

Each delivery pays 40 driving XP and cash. Avoid hard impacts for an extra $30. Cancel from Inventory anywhere to keep your part. Save and load retain the active order and bonus eligibility. Harbor Run and a delivery cannot run together.

![Tide Salvage approach](artifacts/salvage.png)

## Controls

| Action | Keyboard | Controller |
|---|---|---|
| Move or steer | WASD | Left stick |
| Run / accelerate | Shift / W | RT |
| Brake then reverse | S | LT |
| Handbrake | Space | B |
| Collect, search, enter, exit | E | A |
| District map | M | D-pad right |
| Pack / shop | I / G | Y / X |
| Start or cancel race | R | D-pad up |
| Tow occupied vehicle | T | Back |
| Rotate / zoom | Q and F / wheel | Right stick |
| Menu | Esc | Start |
| Save / load | F5 / F9 | Pause menu |
| Diagnostics | F3 | — |

Touch defaults on mobile. Enable in the menu on desktop for inspection. Drag at lower left, use full deflection to sprint, and hold Gas, Brake / R or Handbrake while steering. Use the right edge buttons for actions and camera. Exit cars below 2 m/s. G works within 13 m of the forecourt. Use the labeled stations on foot with E. Scroll the pack to buy, sell, deposit or withdraw. New game requires confirmation and only replaces the manual slot on explicit save.

## Reproduce

* `./tools/check.sh` runs the local CI pipeline. Fresh import, script checks, regression logs and the smoke-tested pack are written under `build/check/`.
* ./verify.sh runs eighteen regression scripts with fixed simulation time. Individual output is in artifacts.
* ./pack.sh imports, exports bytecode and smoke launches the pack. A standalone Linux executable would require matching export templates and `./run.sh --headless --export-debug Linux build/OUTSHIFT.x86_64` after creating build/. No binary templates were installed.
* `./run.sh --audio-driver Dummy --fixed-fps 30 --script navigation_capture_test.gd` captures the map, directions, fuel station and drift area on a graphical desktop.
* ./run.sh --audio-driver Dummy -- capture renders six screenshots in artifacts and exits. Run from source with a display. The capture script changes scenes and vehicles for inspection without saving.
* `./build_apple.sh macos` builds an ad hoc signed universal Mac development app. `./build_apple.sh` also exports `build/ios/OUTSHIFT.xcodeproj` and compiles the arm64 device target with signing disabled. Use macOS with Xcode selected. The script downloads the official 4.7.2 export archive on first use and verifies its SHA-256. Build outputs are regenerated. Keep local Xcode changes separate.
* For an iPhone or iPad, open the generated project in Xcode and choose your own permitted team and bundle identifier before device deployment. The local identifier is for development. No provisioning profile, certificate or team is provided. No physical device or simulator session has been verified.

See TEST_REPORT.md and KNOWN_ISSUES.md before evaluating the build.
