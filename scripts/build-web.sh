#!/usr/bin/env bash
# Build the web version of the game: scripts/build-web.sh OUT
#
# Exports the `Web` preset (no threads, Compatibility renderer, see export_presets.cfg
# and the web overrides in project.godot) into OUT, which then holds index.html,
# index.js, index.wasm and index.pck. Needs Godot 4.4.1 and its export templates
# (web_nothreads_release.zip). Run scripts/import.sh once first in a fresh copy.
# Changes no tracked file; fails when a tracked file changed.
set -euo pipefail
if [ $# -ne 1 ] || [ -z "$1" ]; then
	echo "usage: scripts/build-web.sh OUT" >&2
	exit 2
fi
mkdir -p "$1"
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LOG_DIR="${LOG_DIR:-.godot/logs}"
mkdir -p "$LOG_DIR"
log="$LOG_DIR/build-web.log"

before=$(git status --porcelain --untracked-files=no)
status=0
"$GODOT" --headless --path . --export-release Web "$out/index.html" </dev/null >"$log" 2>&1 || status=$?

# Godot can exit 0 after a failed export: the files are the proof.
missing=""
for f in index.html index.js index.wasm index.pck; do
	[ -s "$out/$f" ] || missing="$missing $f"
done
if [ "$status" -ne 0 ] || [ -n "$missing" ]; then
	echo "FAIL: web export (exit $status), missing:${missing:- none}; log: $log"
	grep -E 'ERROR|error' "$log" | tail -20 || true
	exit 1
fi
if [ "$(git status --porcelain --untracked-files=no)" != "$before" ]; then
	echo "FAIL: the web export changed tracked files:"
	git status --short --untracked-files=no | head -20
	exit 1
fi
echo "build-web: ok, $out"
ls -l "$out"
