#!/usr/bin/env bash
# Exports only the character viewer (tools/rigs/character_room.tscn) for a browser. It is a tool, not part of the jam entry.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
copy="$(mktemp -d)"; trap 'rm -rf "$copy"' EXIT
git ls-files -co --exclude-standard | tar -cf - -T - | tar -xf - -C "$copy"
sed -i 's#^run/main_scene=.*#run/main_scene="res://tools/rigs/character_room.tscn"#' "$copy/project.godot"
sed -i 's#^exclude_filter=.*#exclude_filter="tests/*,docs/*,graphify-out/*"#' "$copy/export_presets.cfg"
rm -rf builds/viewer && mkdir -p builds/viewer "$copy/out" && touch builds/.gdignore "$copy/out/.gdignore"
godot --headless --path "$copy" --import >/dev/null 2>&1
godot --headless --path "$copy" --export-release "Web" out/index.html >builds/viewer.log 2>&1 || { cat builds/viewer.log; exit 1; }
cp "$copy"/out/* builds/viewer/
cp CREDITS_AND_DISCLOSURES.md builds/viewer/CREDITS.md
(cd builds/viewer && python3 -c "import shutil; shutil.make_archive('../character-viewer-web', 'zip', '.')")
ls -la builds/character-viewer-web.zip
