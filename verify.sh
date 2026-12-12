#!/bin/sh
set -eu
cd "$(dirname "$0")"
for spec in drive_test world_check flow_test input_test impact_test recovery_test drift_test route_test acceptance_test surface_test delivery_test handling_test split_test navigation_test prop_reset_test save_test component_test chassis_test; do
 log=${EVIDENCE:-artifacts}/${spec%_test}.log
 ./run.sh --headless --fixed-fps 100 --quit-after 14000 --script "$spec.gd" >"$log" 2>&1 || { cat "$log"; exit 1; }
 if grep -Eq 'ERROR|WARNING|FAIL' "$log" || ! grep -Eq 'PASS|passed' "$log"; then cat "$log"; exit 1; fi
 tail -1 "$log"
done
