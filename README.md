# OUTSHIFT — Greyhaven District

A local single-player native 3D driving prototype. Requires **Godot 4.7.2 standard**. No packages, network, account or imported art needed at runtime. This is a Godot implementation. The requested Unity version remains outstanding. The Linux workspace had no licensed editor and official Unity release and Hub endpoints returned HTTP 403.

## Play

On a graphical desktop with Godot on PATH, run from this directory

```sh
./run.sh
# Or launch the compiled resource pack with the engine
./run.sh --main-pack artifacts/OUTSHIFT.pck
```

You can also import project.godot and press F6 with main.tscn open. The wrapper puts Godot's writable data under .godot/local in the project. **Back that directory up before clearing the import cache.** Editor and direct Godot launches use the normal OS user data directory and therefore a separate save slot.

Select Enter district for a fresh session or Load to resume. Collect the Board with E. At G, select Parts & craft, make the ECU using the meter, wire, board and bolt, resume and press G again to install the free engine upgrade. Press E near the central coupe. Drive through the gates after pressing R. The timer starts after three seconds. D on the map is the drift circle, east and slightly south. Slide above 25.2 km/h and straighten out for 1.5 s to bank at least 20 points. Drive back or tow, stop and use G to repair and wash. Save explicitly.

| Action | Keyboard | Controller |
|---|---|---|
| Move or steer | WASD | Left stick |
| Run / accelerate | Shift / W | RT |
| Brake then reverse | S | LT |
| Handbrake | Space | B |
| Collect, search, enter, exit | E | A |
| Pack / shop | I / G | Y / X |
| Start or cancel race | R | D-pad up |
| Tow occupied vehicle | T | Back |
| Rotate / zoom | Q and F / wheel | Right stick |
| Menu | Esc | Start |
| Save / load | F5 / F9 | Pause menu |
| Diagnostics | F3 | — |

Touch defaults on mobile. Enable in the menu on desktop for inspection. Drag at lower left, use full deflection to sprint, and hold Gas, Rev or Slide while steering. Use the right edge buttons for actions and camera. Exit cars below 2 m/s. G works within 13 m of the forecourt. Use the shop door or red tool cabinet on foot with E. Scroll the pack to buy, sell, deposit or withdraw. New game requires confirmation and only replaces the disk slot on subsequent save.

## Reproduce

* ./verify.sh runs seven regression scripts with fixed simulation time. Individual output is in artifacts.
* ./pack.sh imports, exports bytecode and smoke launches the pack. A standalone Linux executable would require matching export templates and `./run.sh --headless --export-debug Linux build/OUTSHIFT.x86_64` after creating build/. No binary templates were installed.
* ./run.sh --audio-driver Dummy -- capture renders six screenshots in artifacts and exits. Run from source with a display. The capture script changes scenes and vehicles for inspection without saving.
* For macOS or iOS, install matching export templates on a Mac, add the corresponding export preset, select a unique bundle ID, then export. iOS also requires Xcode and an authorized team for device deployment. These paths were not tested. No signing material is included.

See TEST_REPORT.md and KNOWN_ISSUES.md before evaluating the build.
