# Working on OUTSHIFT

Work in this repository. Preserve saves under .godot/local. Use Godot 4.7.2 and ./run.sh. Keep simulation on the fixed clock and UI on the render clock. Add catalog entries in src/gameplay/stock.gd and IDs in src/persistence/save_store.gd, geometry in district/ or vehicle_view.gd, and device mappings in controls.gd. Preserve the order of car, component and mod arrays or introduce a save migration. Keep the world seed stable.

Run ./verify.sh and ./pack.sh after changes. Check artifacts logs for script errors even when Godot exits successfully. Capture and inspect the rendered game after presentation changes. Record the machine and renderer with any timing claims. Update DEVELOPMENT_STATUS.md. Do not commit .godot, signing credentials or local player data.

Use ./tools/check.sh for the same checks as CI. It runs both scripts above and writes fresh evidence under build/check. Use dedicated user:// test paths. Never write greyhaven.json or greyhaven-auto.json in a test. Keep disk IDs stable. Update migrations for schema changes. Regeneration instructions for the checked-in Blender source and GLB are in tools/kestrel/README.md. Keep generated caches and intermediate renders out of Git. Retain only selected in-engine benchmark PNGs, concise logs and the single smoke-tested reference PCK. A hosted run uploads its own PCK and logs for seven days.
