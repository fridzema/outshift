#!/bin/sh
set -eu
cd "$(dirname "$0")"
export XDG_DATA_HOME="$PWD/.godot/local" XDG_CACHE_HOME="$PWD/.godot/cache" XDG_CONFIG_HOME="$PWD/.godot/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
for engine in "$PWD/.godot/runtime/Godot.app/Contents/MacOS/Godot" /Applications/Godot.app/Contents/MacOS/Godot godot; do
	if command -v "$engine" >/dev/null 2>&1; then
		case "$("$engine" --version)" in
			4.7.2.stable*) ;;
			*) echo "Expected Godot 4.7.2 stable, skipping $engine" >&2; continue ;;
		esac
		# A clean checkout has the SVG but no import cache for the title scene.
		case " $* " in
			*" --import "*|*" --main-pack "*|*" --editor "*) ;;
			*)
				icon=$(sed -n 's|^path="res://\(.*\)"$|\1|p' outshift.svg.import)
				stale=false
				for model in assets/vehicles/*.glb; do
					if ! find .godot/imported -name "$(basename "$model")-*.scn" -newer "$model" 2>/dev/null | grep -q .; then stale=true; fi
				done
				if [ ! -s "$icon" ] || [ outshift.svg -nt "$icon" ] || [ "$stale" = true ]; then
					"$engine" --headless --import
					test -s "$icon"
				fi
				;;
		esac
		exec "$engine" "$@"
	fi
done
echo "OUTSHIFT requires Godot 4.7.2 on PATH or in /Applications." >&2
exit 127
