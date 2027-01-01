#!/usr/bin/env bash
# Runs all tests, or only the named ones: tools/test.sh test_rules
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
log="$(mktemp)"; trap 'rm -f "$log"' EXIT
godot --headless --path . --import >"$log" 2>&1 || { cat "$log"; exit 1; }
timeout 300 godot --headless --path . --fixed-fps 60 res://tests/runner.tscn -- "$@" 2>&1 | tee -a "$log"
if grep -qE 'SCRIPT ERROR|SHADER ERROR|Parse Error' "$log"; then grep -E -A3 'SCRIPT ERROR|SHADER ERROR|Parse Error' "$log"; exit 1; fi
