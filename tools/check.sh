#!/usr/bin/env bash
# Imports the project, runs the tests and fails on any script error.
# Tests run on a fixed 60 fps clock, as fast as the machine allows.
# Usage: tools/check.sh [--only=<text in test path>]
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT
errors='SCRIPT ERROR|Parse Error|Failed to load script|Failed loading resource|^ERROR: (Db|res://)'

timeout 900 "$GODOT" --headless --path . --import >"$log" 2>&1
if grep -E "$errors" "$log"; then echo "Import failed"; exit 1; fi

timeout 900 "$GODOT" --headless --fixed-fps 60 --path . res://tests/run_tests.tscn -- "$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
if grep -qE "$errors" "$log"; then echo "Script errors above"; exit 1; fi
exit "$status"
