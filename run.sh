#!/bin/sh
cd "$(dirname "$0")"
export XDG_DATA_HOME="$PWD/.godot/local" XDG_CACHE_HOME="$PWD/.godot/cache" XDG_CONFIG_HOME="$PWD/.godot/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
exec godot "$@"
