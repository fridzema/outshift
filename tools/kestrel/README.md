# R320 body tooling

From the repository root, regenerate both outputs with Blender 4.3.2. Save any manual edits separately before regenerating.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/kestrel/generate.py
./run.sh --headless --import
./run.sh --headless --fixed-fps 100 --script component_test.gd
```

Design coordinates are metres with +Y up, front towards −Z. Blender stores (x,−z,y). The generator lofts the shoulder and deck around two wheel openings on each side. It validates object names, mesh data, polygon limits, wheel diameter, body length and UV presence before exporting an uncompressed GLB. The editable file adds three linked wheel copies for inspection. Export only Shell, Fascia and WheelTemplate for the game. Keep both body origins at zero, preserve material names and keep the wheel origin at the axle. Use the existing import preset for LOD generation. Collision and wheel locations come from car.gd.

Shell has 5,890 polygons, Fascia 252 and WheelTemplate 1,500 in Blender before triangulation. Planar UVs overlap and suit tiling materials. Unwrap again before baking unique maps. The glass is tinted opaque. Wheels share one mesh including brake detail. There is no separately articulated caliper.
