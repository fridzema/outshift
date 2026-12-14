#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
for f in *.mjs public/*.js; do node --check "$f"; done
npm run build
node migrate.mjs
node provenance.mjs
node crew.mjs
node search.mjs
node chain.mjs
node scenario.mjs
node friends.mjs
node workshop.mjs
node roomtest.mjs
export REGISTER_LIMIT=1000
export GRANT_POLICY=open # legacy trade fixtures predate starter provenance
node test.mjs
node living.mjs
export PGOPTIONS="-c search_path=browser_$(openssl rand -hex 8)"
node --input-type=module <<'JS'
import pg from 'pg'
import fs from 'node:fs'
const db=new pg.Client(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
await db.connect()
await db.query('CREATE SCHEMA '+process.env.PGOPTIONS.split('=')[1])
await db.end()
JS
node server.mjs &
api=$!
trap 'kill "$api" || true' EXIT
sleep 1
kill -0 "$api"
export NETWORK_NAME="Driver$(openssl rand -hex 5)"
export NETWORK_PASSWORD="$(openssl rand -hex 20)"
unset DATABASE_URL PGOPTIONS
mkdir -p .data
export NETWORK_FIXTURE="$PWD/.data/$NETWORK_NAME.json"
node browser.mjs
cd ..
if [[ -n "${CAPTURE_DIR:-}" ]]; then
 timeout -k 5 150 ./run.sh --audio-driver Dummy --fixed-fps 13 --script online_test.gd
else
 timeout -k 5 150 ./run.sh --headless --script online_test.gd
fi

cd backend
NETWORK_VERIFY=1 node browser.mjs
node ui/smoke.mjs
