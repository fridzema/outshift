# OUTSHIFT — Greyhaven District

An automotive RPG with separate Career and Sandbox saves. After a macOS build, open `build/OUTSHIFT.app` to play. The app includes the runtime. Source builds use **Godot 4.7.2 standard**.

## Connected local alpha

[Start OUTSHIFT Network](ONLINE_ARCHITECTURE.md) for shared player trading, crafting and online practice. Register in the browser, then use Online career in Godot. Offline saves cannot fund an online account. [Transaction rules](ECONOMY.md) · [Local security limits](SECURITY.md) · [Screenshots and test logs](artifacts/mission4/)

## Play

For a fresh checkout, put Godot 4.7.2 on PATH and run `./run.sh`. The launcher imports the title icon and three vehicle GLBs automatically. Run from this directory on a graphical desktop. The launcher checks `.godot/runtime/Godot.app`, then `/Applications/Godot.app`, then `godot` on PATH.

```sh
./run.sh
# Or build and smoke-test the resource pack, then launch it
./pack.sh
./run.sh --main-pack artifacts/OUTSHIFT.pck
```

You can also import project.godot and press F6 with main.tscn open. On Linux the wrapper directs saves to `.godot/local`. **Back that directory up before clearing the import cache.** On macOS Godot uses `~/Library/Application Support/Godot/app_userdata/OUTSHIFT/` even with the wrapper.

## Your first car

Choose **New career** for a Vela and $180, or **Sandbox** for immediate access to the three models. On foot press E to collect the Board. Press G → Parts & craft → Make ECU. Resume, press G again and install the engine upgrade using that ECU. Resume and press E beside the Vela.

Press R and follow eight gates to earn $250. T returns the current car to Motor Works and cancels an active race. For an alternative start, accept an order from Deliveries. Press P or choose Phone from Pause or Inventory to check progress and your collection. On a controller use D-pad left.

![Motor Works](artifacts/mission3/after/facade.png)

## Restore a Kestrel

1. Stop at Motor Works. Open G → Market and buy GH-320 for $270. Leave $145 for its seized engine.
2. Select **Inspect** in the market. Fit the factory long block. The car is delivered to a free forecourt bay. Exit the Vela before entering the coupe.
3. Drive through the open central door. Park between the posts and walk to the inspection pedestal. Use E near the workbench, tire rack, parts shelves or wash area. Try Rally 6 and compare acceleration. The previous transmission stays in the car’s parts rack.
4. Keep the coupe or exit it and sell it at Motor Works. Sale includes its stored parts and is final. If a car was left elsewhere, return to Motor Works on foot and choose Phone → Tow to Motor Works.

![Service floor](artifacts/mission3/after/interior.png)

## Save and resume

**Continue** opens the selected mode’s autosave. **Load game** lists automatic and manual slots. F5 saves manually and F9 prompts before loading. Starting over requires confirmation when that mode has an autosave. An older manual slot stays until the next manual save. Legacy greyhaven.json and greyhaven-auto.json import into Sandbox without changing the source files.

Each mode uses outshift-{career,sandbox}-{auto,manual}.json in user data. The game validates the new file and retains the previous good snapshot as .bak. Video and input choices live in outshift-settings.cfg. Schema 3 reads versions 1 and 2. Back up saves before downgrading.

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
| Phone | P | D-pad left |
| Save / load | F5 / F9 | Pause menu |
| Diagnostics | F3 | — |

Touch defaults on mobile. Enable in the menu on desktop for inspection. Drag at lower left, use full deflection to sprint, and hold Gas, Brake / R or Handbrake while steering. Use the right edge buttons for actions and camera. Exit cars below 2 m/s. G works near the forecourt and inside the workshop. Use the labeled stations on foot with E. Scroll the pack to buy, sell, deposit or withdraw. New game requires confirmation and only replaces the manual slot on explicit save.

## Reproduce

* `./tools/check.sh` runs the local CI pipeline. Fresh import, script checks, regression logs and the smoke-tested pack are written under `build/check/`.
* ./verify.sh runs 25 regression scripts with fixed simulation time. Individual output is in artifacts.
* ./pack.sh imports, exports bytecode and smoke launches the pack. A standalone Linux executable would require matching export templates and `./run.sh --headless --export-debug Linux build/OUTSHIFT.x86_64` after creating build/. No binary templates were installed.
* `./run.sh --audio-driver Dummy --fixed-fps 30 --script navigation_capture_test.gd` captures the map, directions, fuel station and drift area on a graphical desktop.
* ./run.sh --audio-driver Dummy -- capture renders six screenshots in artifacts and exits. Run from source with a display. The capture script changes scenes and vehicles for inspection without saving.
* `./build_apple.sh macos` builds an ad hoc signed universal Mac development app. `./build_apple.sh` also exports `build/ios/OUTSHIFT.xcodeproj` and compiles the arm64 device target with signing disabled. Use macOS with Xcode selected. The script downloads the official 4.7.2 export archive on first use and verifies its SHA-256. Build outputs are regenerated. Keep local Xcode changes separate.
* For an iPhone or iPad, open the generated project in Xcode and choose your own permitted team and bundle identifier before device deployment. The local identifier is for development. No provisioning profile, certificate or team is provided. No physical device or simulator session has been verified.

See TEST_REPORT.md and KNOWN_ISSUES.md before evaluating the build.

## Mission V

Before starting the API, run npm run build in backend after npm ci --ignore-scripts. Choose Workshop in Network. Mill a gearbox from three alloy, sell it to another driver or fit it to a dock Kestrel. Post a supply commission and form a crew. In Godot, use Online career → Works for status and Fleet for practice.
