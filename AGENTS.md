# Working on OUTSHIFT

Work in this repository. Preserve saves under .godot/local. Use Godot 4.7.2 and ./run.sh. Keep simulation on the fixed clock and UI on the render clock. Add catalog entries in src/gameplay/stock.gd and IDs in src/persistence/save_store.gd, geometry in district/ or vehicle_view.gd, and device mappings in controls.gd. Preserve the order of car, component and mod arrays or introduce a save migration. Keep the world seed stable.

Run ./verify.sh and ./pack.sh after changes. Check artifacts logs for script errors even when Godot exits successfully. Capture and inspect the rendered game after presentation changes. Record the machine and renderer with any timing claims. Update DEVELOPMENT_STATUS.md. Do not commit .godot, signing credentials or local player data.

Use ./tools/check.sh for the same checks as CI. It runs both scripts above and writes fresh evidence under build/check. Use dedicated user:// test paths. Never write greyhaven.json or greyhaven-auto.json in a test. Keep disk IDs stable. Update migrations for schema changes. Regeneration instructions for the checked-in Blender source and GLB are in tools/kestrel/README.md. Keep generated caches and intermediate renders out of Git. Retain only selected in-engine benchmark PNGs, concise logs and the single smoke-tested reference PCK. A hosted run uploads its own PCK and logs for seven days.

Mission III saves are schema 3. Never point scripted checks at outshift-career, outshift-sandbox, outshift-settings or legacy slots. Use a unique checkpoints.prefix before new_session. Keep fleet indices and model kinds distinct. Fleet.IDS identify chassis, Fleet.KINDS select chassis definitions, and the local serial plus VIN identifies a powertrain unit. Extend Fleet.valid and save migrations before changing this contract. Run ownership_test.gd, career_test.gd and roadside_test.gd on changes to inventory or session handling. Add generated .uid and .import sidecars. Keep reference captures grouped by mission. The target renderer and hardware matter more than an isolated FPS number.

## Mission IV

Keep backend/.gdignore and private .data exclusions. Use ./backend/check.sh on a disposable PostgreSQL cluster after any Network change. See ONLINE_ARCHITECTURE.md. Never upload local saves, record test passwords or accept client-authored rewards.

## Mission V

Build Vue with npm run build inside backend. Keep generated public/works.js ignored. Use isolated DATABASE_URL with node bench.mjs. Never use live credentials. Retain the disjoint player lock and cross-session listing tests.
