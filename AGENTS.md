# Working on OUTSHIFT

Work in this repository. Preserve saves under .godot/local. Use Godot 4.7.2 and ./run.sh. Keep simulation on the fixed clock and UI on the render clock. Add catalog entries in career.gd, geometry in world.gd or car.gd, and device mappings in controls.gd. Preserve the order of car, component and mod arrays or introduce a save migration. Keep the world seed stable.

Run ./verify.sh and ./pack.sh after changes. Check artifacts logs for script errors even when Godot exits successfully. Capture and inspect the rendered game after presentation changes. Record the machine and renderer with any timing claims. Update DEVELOPMENT_STATUS.md. Do not commit .godot, signing credentials or local player data.
