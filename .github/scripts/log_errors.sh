#!/usr/bin/env bash
# Prints the error lines in Godot logs and exits 1 if there are any, 0 if not.
# Godot exits 0 even after a script error, so every CI step greps its log.
#   .github/scripts/log_errors.sh import.log export.log
# "N resources still in use at exit" comes from the headless Dummy audio
# driver and is not a failure.
set -uo pipefail
pattern='SCRIPT ERROR|SHADER ERROR|Shader compilation failed|^ERROR:'
if grep -nHE "$pattern" "$@" | grep -v "resources still in use at exit"; then
	exit 1
fi
exit 0
