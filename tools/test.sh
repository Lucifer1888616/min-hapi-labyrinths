#!/bin/sh
# Rules, stages, generator and models, then the interface end to end.
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" XDG_DATA_HOME="$tmp/data"
"$GODOT" --headless --path . --import >/dev/null 2>&1
timeout 300 "$GODOT" --headless --path . -s tests/run_tests.gd 2>&1 | tee "$tmp/unit.log"
timeout 300 "$GODOT" --headless --path . --fixed-fps 60 -- --uitest 2>&1 | tee "$tmp/ui.log"
if grep -qE "FAIL| 0 checks|[1-9][0-9]* failures" "$tmp/unit.log" "$tmp/ui.log"; then
	echo "Tests failed."; exit 1
fi
if grep -q "SCRIPT ERROR" "$tmp/unit.log" "$tmp/ui.log"; then
	echo "Script errors were printed."; exit 1
fi
