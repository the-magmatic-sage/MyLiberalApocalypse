#!/usr/bin/env bash
# Installs the pinned Godot version and its web export template on Linux.
set -euo pipefail
V=4.7.2
URL="https://github.com/godotengine/godot/releases/download/$V-stable"
BIN="$HOME/.local/bin"
TPL="$HOME/.local/share/godot/export_templates/$V.stable"
mkdir -p "$BIN" "$TPL"
if ! "$BIN/godot" --version 2>/dev/null | grep -q "^$V.stable"; then
  tmp="$(mktemp -d)"
  curl -fsSL --retry 3 -o "$tmp/g.zip" "$URL/Godot_v$V-stable_linux.x86_64.zip"
  unzip -qo "$tmp/g.zip" -d "$tmp"
  install -m 755 "$tmp/Godot_v$V-stable_linux.x86_64" "$BIN/godot"
  rm -rf "$tmp"
fi
if [ ! -f "$TPL/web_nothreads_release.zip" ]; then
  tmp="$(mktemp -d)"
  curl -fsSL --retry 3 -o "$tmp/t.tpz" "$URL/Godot_v$V-stable_export_templates.tpz"
  unzip -qjo "$tmp/t.tpz" 'templates/version.txt' 'templates/web_nothreads_*' -d "$TPL"
  rm -rf "$tmp"
fi
"$BIN/godot" --version
