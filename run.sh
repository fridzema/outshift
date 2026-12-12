#!/bin/sh
set -eu
cd "$(dirname "$0")"
export XDG_DATA_HOME="$PWD/.godot/local" XDG_CACHE_HOME="$PWD/.godot/cache" XDG_CONFIG_HOME="$PWD/.godot/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
for engine in "$PWD/.godot/runtime/Godot.app/Contents/MacOS/Godot" /Applications/Godot.app/Contents/MacOS/Godot godot; do
	if command -v "$engine" >/dev/null 2>&1; then
		exec "$engine" "$@"
	fi
done
echo "OUTSHIFT requires Godot 4.7.2 on PATH or in /Applications." >&2
exit 127
