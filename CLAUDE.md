# OUTSHIFT for Claude Code
Follow AGENTS.md first. This file adds the Mission VI working state.

## Layout
* Godot 4.7.2 game at the root (main.gd coordinates; src/, district/). 100 Hz fixed physics, UI on the render clock. Offline saves under .godot/local are player data.
* backend/: Node 24 + Express 5 + PostgreSQL. server.mjs (auth, sessions, projections, transaction loop, migration list), economy.mjs (commands, money, provenance, dealer), works.mjs (press, salvage, restoration, commissions), community.mjs (showcases, crews). Vue 3 + TS only in ui/works.ts; legacy shell in public/network.js.

## Commands
* Offline: ./tools/check.sh (68 scripts, 26 tests, pack). It rewrites artifacts/OUTSHIFT.pck; restore with git checkout unless releasing.
* Backend on macOS: cd backend && npm ci --ignore-scripts; hydrate from inside node_modules/@embedded-postgres/darwin-arm64 (node scripts/hydrate-symlinks.js); node db.mjs; then ./backend/check.sh. Browser and native captures overwrite artifacts/mission5; restore them unless refreshing references.

## Invariants
* All money in integer cents via money(); players.balance equals sum(entries). bound<=balance and bound_materials<=materials (migration 3).
* Starter value is bound: spent first, follows payments and escrow as bound, bound assets/alloy cannot be listed or delivered. GRANT_POLICY=open only in legacy test fixtures.
* Migrations are an ordered list in server.mjs (schema, works, starter, supply, crews). Never edit an applied file; append a new one and extend migrate.mjs.
* Commands lock affected players in UUID order; dealer purchases lock one supply row; crew single owner is a unique index.
* No client-authored rewards, offline uploads or telemetry settlement.

## Approval boundaries
New dependencies, schema changes outside disposable databases, deleting files, pushing, deploying and system installs need approval. Mission VI approvals given: new migrations on disposable DBs, npm ci of the existing lockfile, Godot/Node built-in WebSockets only for rooms, commits on branch mission-vi.
