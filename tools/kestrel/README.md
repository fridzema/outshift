# Greyhaven fleet authoring

All three production bodies use original Blender meshes, a common module and a GLB import convention. From the repository root, regenerate with Blender 4.3.2 and import using Godot 4.7.2. Save manual edits separately before regenerating. The scripts overwrite the GLBs and editable sources.

```sh
./tools/kestrel/generate_all.sh
./run.sh --headless --import
./run.sh --headless --fixed-fps 100 --script drive_test.gd
# On a graphical desktop
./run.sh --audio-driver Dummy --fixed-fps 13 --script tools/kestrel/show_fleet.gd
```

The last command checks four hub hierarchies per vehicle and captures three views of each body under the same lighting to .godot/{vela,kestrel,atlas}-{front,side,rear}.png. This is a geometry inspection rig. Use benchmark_test.gd for the actual district, lights and rain.

## Source and export contract

coachwork.py builds shared parametric surfaces, badges, the wheel assembly and per-model checks. generate.py authors the Kestrel. fleet.py authors the Vela and Atlas with separate section curves, greenhouses, lights, trim and end panels. For a single model run Blender in factory background mode with -P tools/kestrel/generate.py or -P tools/kestrel/fleet.py -- Atlas or -- Vela. Standard uncompressed glTF requires no Draco extension.

Design coordinates are metres with +Y up, front towards −Z. Blender stores (x,−z,y). Keep the Shell and Fascia origins at zero, preserve material names and keep the wheel origin at the axle. Each editable .blend file contains all four wheels for inspection. Export only Shell, Fascia and the original right rear WheelTemplate, DiscTemplate and ClampTemplate. They are instanced at the four calibrated wheel ray origins. The disc and wheel spin on the same rotor. The caliper follows steering and suspension. Brake detail stops rendering past 16 m. Godot mesh LOD generation is enabled. Collision and wheel locations come from car.gd.

| Blender polygons | Shell | Fascia | Wheel | Disc | Caliper |
|---|---:|---:|---:|---:|---:|
| Vela | 5757 | 744 | 994 | 84 | 56 |
| Kestrel | 6012 | 252 | 1094 | 84 | 56 |
| Atlas | 6273 | 192 | 1312 | 84 | 56 |

The generator validates object names, mesh data, polygon limits, wheel diameter, body length and UV presence before export. Planar UVs overlap and suit tiling materials. Unwrap again before baking unique maps. Glazing is opaque and simulates a sky and distant roofline based on view direction. It does not show real district geometry or a cabin. Paint, rims, brake lights, indicators, glazing and front deformation use per-vehicle runtime overrides.
