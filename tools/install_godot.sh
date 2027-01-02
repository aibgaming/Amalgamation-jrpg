#!/usr/bin/env bash
# Installs the Godot version this project uses as `godot` (Linux x86_64).
set -euo pipefail
version=4.8-stable
dir="${1:-/opt/godot}"
bin="${2:-/usr/local/bin}"
mkdir -p "$dir"
curl -fsSL --retry 4 -o "$dir/godot.zip" \
  "https://github.com/godotengine/godot/releases/download/$version/Godot_v${version}_linux.x86_64.zip"
unzip -qo "$dir/godot.zip" -d "$dir"
rm "$dir/godot.zip"
ln -sf "$dir/Godot_v${version}_linux.x86_64" "$bin/godot"
godot --version
