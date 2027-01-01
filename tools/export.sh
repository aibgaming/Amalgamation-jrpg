#!/usr/bin/env bash
# Builds the playable game into build/. Usage: tools/export.sh [Windows|macOS|Linux|Web ...]
# Needs Godot's export templates (Editor > Manage Export Templates).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
[ $# -gt 0 ] || set -- Windows macOS Linux Web
mkdir -p build/windows build/macos build/linux build/web
"$GODOT" --headless --path . --import >/dev/null 2>&1
for preset in "$@"; do
  "$GODOT" --headless --path . --export-release "$preset"
done
