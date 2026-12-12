#!/bin/sh
set -eu
cd "$(dirname "$0")"
./run.sh --headless --import
./run.sh --headless --export-pack Linux artifacts/OUTSHIFT.pck
./run.sh --headless --main-pack artifacts/OUTSHIFT.pck --quit-after 10
