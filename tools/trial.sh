#!/bin/sh
# Authoritative time-trial experiment: headless server owns simulation and completion; a native client predicts.
set -eu
cd "$(dirname "$0")/.."
out=${EVIDENCE:-build/trial}
mkdir -p "$out"
./run.sh --headless --script trial_server.gd >"$out/server.log" 2>&1 &
server=$!
trap 'kill $server 2>/dev/null || true' EXIT
for i in $(seq 1 60); do grep -q "ready" "$out/server.log" 2>/dev/null && break; sleep 0.5; done
./run.sh --headless --script trial_client.gd >"$out/client.log" 2>&1
wait $server || true
grep TRIAL "$out/client.log" "$out/server.log"
if grep -Eq 'SCRIPT ERROR|TRIAL FAIL' "$out"/*.log || ! grep -q 'TRIAL PASS' "$out/client.log"; then exit 1; fi
