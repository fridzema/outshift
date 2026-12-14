# Decision 004 • Local connected world
Retain Godot. This Linux checkout lacks PHP, Composer and PostgreSQL executables. Docker access is denied. Use available Node 24, Express 5, pg and PostgreSQL with one same-origin web client. Backend has a .gdignore boundary. Versioned JSON also serves Godot. Only verified material consumption creates contract rewards. No offline upload, telemetry acceptance or local economic settlement.

## Local operation
Use Node 24, npm, Godot 4.7.2 and a dedicated development database. The commands below use the Linux x64 package as an unprivileged user. The hydration script restores links normally created at package install. Run these from the repository root in separate terminals.

```sh
cd backend
npm ci --ignore-scripts
npm run build
(cd node_modules/@embedded-postgres/$(node -p 'process.platform+"-"+process.arch') && node scripts/hydrate-symlinks.js)
node db.mjs
```

```sh
cd backend
node server.mjs
```

Open http://127.0.0.1:4177 and create a driver. Buy three alloy units in Inventory, forge a Rally 6 and list it. Sign out and register a different name. Search Marketplace for the seller, purchase the gearbox and install it. Launch `./run.sh` from the repository root, choose Online career and sign in as the buyer. Select Drive practice. Use the phone to return to the collection. The seller can log back in after the transaction.

For external PostgreSQL use a fresh, isolated development database with schema creation permission. Set DATABASE_URL privately in the server terminal instead of running db.mjs and skip hydration. Never point either path at production data. The API applies schema.sql at startup. The packaged development cluster persists under backend/.data on port 55437. Keep its key with the data, outside source control. Stop with Ctrl+C.

## Boundaries
server.mjs owns credentials, sessions, response projections and the transaction boundary. economy.mjs owns commands. The browser uses native modules and static CSS without a frontend build. The mobile UI and browser share backend/contract.json field expectations and API.md. Godot interprets only known vehicle definitions and slots in src/network.gd. Client prices are labels. Only the server catalog settles supply and crafting. No endpoint accepts savegames or race outcomes.

Each transaction takes the same PostgreSQL transaction advisory lock before reading current ownership or receipts. Read committed statements after lock acquisition see the preceding commit. This trades parallelism for consistent full snapshots. All writers must honor the gate. The purchase also locks the listing. Before expanding, bound snapshot and history sizes, measure lock wait and add deterministic multi-row lock ordering before removing the gate. Create versioned migrations before evolving live data.

## Verification
Stop the API first. Keep PostgreSQL running. Run `./backend/check.sh` on Linux with Chromium at /usr/bin/chromium or CHROMIUM set to an executable path. Needs ports 4177 and 4188, openssl and GNU timeout. Uses random schemas, drops only its own backend unit schema and retains a browser schema for inspection. Use disposable databases. Browser captures overwrite tracked references. Set CAPTURE_DIR to an absolute output path under a graphical session for native images. For offline checks run `./tools/check.sh`.

## Decision 005 • Living Economy
The Mission IV lock description above is historical. Node 24 remains the only API writer because PHP and Composer are absent here. Vue 3 with TypeScript and esbuild now powers the Workshop inside the existing browser shell. Build with npm run build in backend before starting Node. Keep the legacy client until Vue reaches feature parity.

Migration versions 1 and 2 run transactionally under a migration table lock. Version 1 is the original idempotent schema. Version 2 adds receipt metadata, per-player revision, one active press and commission per owner, crew membership and opt-in car displays. Do not edit applied migrations. Add another numbered file to the startup list. Rehearse upgrades on a private copy before any live cutover.

Runtime transactions use PostgreSQL repeatable read. Commands lock affected players in UUID order, including the seller or delivery recipient. Conflicting snapshots and deadlocks retry up to four times. Receipt, debit, asset state and settlement commit together. Ordinary reads no longer acquire the global gate. Board score aggregates the current members' completed presses and deliveries.

## macOS
The backend suite passes on Apple silicon with the darwin-arm64 embedded cluster. Run hydration from inside the platform package directory, as above. Chrome at /Applications is the default browser on macOS; CHROMIUM overrides it. GNU timeout comes from Homebrew coreutils.
