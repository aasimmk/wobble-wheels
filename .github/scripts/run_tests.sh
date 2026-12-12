#!/usr/bin/env bash
# Runs the test suite the way CI does, on Linux, macOS or Windows (Git Bash):
# imports the project, checks every script and shader compiles, then runs the
# smoke tests. Godot exits 0 even after a script error, so every log is also
# checked with log_errors.sh.
#
#   .github/scripts/run_tests.sh                 everything
#   .github/scripts/run_tests.sh drive race      only these smoke tests
#
# GODOT is the Godot binary (default: godot on the path). Logs go to LOG_DIR
# (default: .godot/test-logs). Exits 1 if anything failed.
set -uo pipefail

cd "$(dirname "$0")/../.." || exit 1

GODOT="${GODOT:-godot}"
LOG_DIR="${LOG_DIR:-.godot/test-logs}"
SMOKE_TESTS=(input drive track race ai settings ui_layout audio feel scenery quality theme roster life weather)
check=.github/scripts/log_errors.sh

if [[ $# -gt 0 ]]; then
	SMOKE_TESTS=("$@")
fi

mkdir -p "$LOG_DIR"
failed=()

group() { [[ -n "${GITHUB_ACTIONS:-}" ]] && echo "::group::$1" || echo "== $1"; }
endgroup() { [[ -n "${GITHUB_ACTIONS:-}" ]] && echo "::endgroup::"; return 0; }
error() { [[ -n "${GITHUB_ACTIONS:-}" ]] && echo "::error title=$1::$2" || echo "FAILED $1: $2"; }

# Runs one Godot command, keeps its output in LOG_DIR/<name>.log, and records
# a failure if it exits non-zero or logs an error.
run() {
	local name="$1"
	shift
	local log="$LOG_DIR/$name.log" start=$SECONDS code
	group "$name"
	"$GODOT" "$@" > "$log" 2>&1
	code=$?
	cat "$log"
	endgroup
	if [[ $code -ne 0 ]]; then
		error "$name" "exited with code $code"
		failed+=("$name")
	elif ! "$check" "$log"; then
		error "$name" "logged an error"
		failed+=("$name")
	fi
	echo "$name: exit $code in $((SECONDS - start)) s"
}

# The first import prints errors for classes it has not seen yet, so only the
# second pass has to be clean.
group "import (first pass)"
"$GODOT" --headless --path . --import > "$LOG_DIR/import.log" 2>&1
endgroup
run import2 --headless --path . --import
run compile_scripts --headless --path . --script res://tests/compile_scripts.gd
run compile_shaders --headless --path . --script res://tests/compile_shaders.gd
for t in "${SMOKE_TESTS[@]}"; do
	run "${t}_smoke" --headless --fixed-fps 60 --path . "res://tests/${t}_smoke.tscn"
done

if [[ ${#failed[@]} -gt 0 ]]; then
	echo "Failed: ${failed[*]}"
	exit 1
fi
echo "All passed."
