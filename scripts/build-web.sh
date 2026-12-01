#!/usr/bin/env bash
# Build the web version of the game: scripts/build-web.sh OUT
#
# 1. Makes the throwaway copy with smaller assets (scripts/web/make-copy.sh) and imports it.
# 2. Cuts the copy's world into zones and plans the packs (scripts/web/packs.gd).
# 3. Exports the `Web` preset (no threads, Compatibility renderer, see export_presets.cfg
#    and the web overrides in project.godot) from the copy.
# 4. Cuts the exported pack into the packs of the plan and writes packs.json, the list of
#    packs in download order (scripts/web/split-pck.py). Fails when a file is in two packs or
#    a size limit is broken (LIMITS in split-pck.py: 30 MB boot pack, 115 MB before play,
#    250 MB in total for now; #37 brings them back to the design's 10, 40 and 200 MB).
# OUT then holds index.html, index.js, index.wasm, index.pck (the boot pack), one .pck per
# other pack and packs.json. Needs Godot 4.4.1 and its export templates
# (web_nothreads_release.zip), ffmpeg and python3, like make-copy.sh. Takes about half an
# hour, most of it the copy's import. OUT must be empty or new (exit 2 otherwise), so no
# file of anyone else's is replaced. Changes no tracked file; fails when a tracked file
# changed.
set -euo pipefail
if [ $# -ne 1 ] || [ -z "$1" ]; then
	echo "usage: scripts/build-web.sh OUT" >&2
	exit 2
fi
mkdir -p "$1"
if [ -n "$(ls -A "$1")" ]; then
	echo "FAIL: $1 is not empty; give an empty or new folder (the build replaces the .pck files in it)" >&2
	exit 2
fi
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/.."
root=$(pwd)
GODOT="${GODOT:-godot}"
LOG_DIR="${LOG_DIR:-$root/.godot/logs}"
mkdir -p "$LOG_DIR"
LOG_DIR=$(cd "$LOG_DIR" && pwd)
export GODOT LOG_DIR

before=$(git status --porcelain --untracked-files=no)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
copy="$work/copy"

step() { # name, log, command...
	local name=$1 log=$2
	shift 2
	if ! "$@" </dev/null >"$log" 2>&1; then
		echo "FAIL: $name, log: $log"
		tail -20 "$log"
		exit 1
	fi
}

step "the copy" "$LOG_DIR/build-web-copy.log" scripts/web/make-copy.sh "$copy"
grep -E '^(asset size|resize|music|drop):' "$LOG_DIR/build-web-copy.log" || true
# Two runs, as scripts/import.sh does. Its error count does not hold for the copy: the
# credits script preloads the video the copy leaves out, which adds errors until step 8 (#27).
step "the copy's import" "$LOG_DIR/build-web-import-1.log" "$GODOT" --headless --import --path "$copy"
step "the copy's import" "$LOG_DIR/build-web-import-2.log" "$GODOT" --headless --import --path "$copy"
echo "import of the copy: $(grep -c ERROR "$LOG_DIR/build-web-import-2.log" || true) errors on the second run"
step "the cut and the plan" "$LOG_DIR/build-web-plan.log" \
	"$GODOT" --headless --path "$copy" -s res://scripts/web/packs.gd -- "$work/plan.json"
grep '^packs:' "$LOG_DIR/build-web-plan.log" || true
if [ ! -s "$work/plan.json" ]; then
	echo "FAIL: no plan written, log: $LOG_DIR/build-web-plan.log"
	exit 1
fi

log="$LOG_DIR/build-web.log"
mkdir -p "$work/export"
status=0
"$GODOT" --headless --path "$copy" --export-release Web "$work/export/index.html" </dev/null >"$log" 2>&1 || status=$?

# Godot can exit 0 after a failed export: the files are the proof.
missing=""
for f in index.html index.js index.wasm index.pck; do
	[ -s "$work/export/$f" ] || missing="$missing $f"
done
if [ "$status" -ne 0 ] || [ -n "$missing" ]; then
	echo "FAIL: web export (exit $status), missing:${missing:- none}; log: $log"
	grep -E 'ERROR|error' "$log" | tail -20 || true
	exit 1
fi

# The packs replace the one exported pack; the rest of the export is copied as it is.
find "$out" -maxdepth 1 -name '*.pck' -delete
rm -f "$out/packs.json"
for f in "$work/export"/*; do
	[ "$(basename "$f")" = index.pck ] || cp -r "$f" "$out/"
done
status=0
python3 scripts/web/split-pck.py "$work/export/index.pck" "$work/plan.json" "$out" || status=$?

if [ "$(git status --porcelain --untracked-files=no)" != "$before" ]; then
	echo "FAIL: the web build changed tracked files:"
	git status --short --untracked-files=no | head -20
	exit 1
fi
if [ "$status" -ne 0 ]; then
	echo "FAIL: the packs (exit $status)"
	exit 1
fi
echo "build-web: ok, $out"
ls -l "$out"
