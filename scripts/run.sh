#!/usr/bin/env bash
# Run Wobble Wheels locally with Godot 4.7.2.
#
#   scripts/run.sh                      title screen
#   scripts/run.sh --track=paris        free drive on a track
#   scripts/run.sh --low                Low quality on the Compatibility renderer
#
# Anything else after the script name is passed to the game (after "--"),
# e.g. scripts/run.sh --track=beach --race
set -euo pipefail

cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot not found. Install it with: brew install --cask godot" >&2
	echo "or point GODOT at the binary: GODOT=/path/to/godot scripts/run.sh" >&2
	exit 1
fi

engine_args=()
game_args=()
for arg in "$@"; do
	if [[ "$arg" == "--low" ]]; then
		engine_args+=(--rendering-method gl_compatibility)
		game_args+=(--quality=low)
	else
		game_args+=("$arg")
	fi
done

# Import assets on the first run (or after a fresh clone) so classes resolve.
if [[ ! -d .godot/imported ]]; then
	echo "First run: importing assets..."
	"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
fi

exec "$GODOT" --path . "${engine_args[@]+"${engine_args[@]}"}" -- "${game_args[@]+"${game_args[@]}"}"
