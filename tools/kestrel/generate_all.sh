#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
export XDG_CACHE_HOME="$PWD/.godot/cache"
export XDG_CONFIG_HOME="$PWD/.godot/config"
export PYTHONDONTWRITEBYTECODE=1
blender -b --factory-startup --python-exit-code 1 -P tools/kestrel/generate.py
for model in Vela Atlas; do
  blender -b --factory-startup --python-exit-code 1 -P tools/kestrel/fleet.py -- "$model"
done
