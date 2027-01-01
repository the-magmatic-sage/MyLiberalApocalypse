#!/usr/bin/env bash
# Exports the browser game and makes the one ZIP that goes on itch.io.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
mkdir -p builds/web && touch builds/.gdignore
find builds/web -mindepth 1 -delete
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . --export-release "Web" builds/web/index.html >builds/export.log 2>&1 || { cat builds/export.log; exit 1; }
cp CREDITS_AND_DISCLOSURES.md builds/web/CREDITS.md
cp assets/fonts/*_OFL.txt builds/web/
python3 tools/check_zip.py builds/web builds/my-liberal-apocalypse-web.zip
python3 tools/size_report.py builds/web/index.pck
