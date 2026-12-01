#!/usr/bin/env bash
# Run the unit test scenes. Godot exits 0 even when an assert fails, so this
# script reads the output: every scene must print its success lines and no
# "Assertion failed" or "SCRIPT ERROR" from the tests folder may appear.
# Run scripts/import.sh once first in a fresh copy.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LOG_DIR="${LOG_DIR:-.godot/logs}"
mkdir -p "$LOG_DIR"
status=0

check() { # scene, expected number of "tests successful!" lines
	local scene=$1 expected=$2 log
	log="$LOG_DIR/test-$(basename "$scene" .tscn).log"
	"$GODOT" --headless --path . --quit-after 120 "res://$scene" </dev/null >"$log" 2>&1 || true
	local ok
	ok=$(grep -c 'tests successful!' "$log" || true)
	if grep -qE 'Assertion failed|SCRIPT ERROR:.*res://tests/' "$log" || [ "$ok" -ne "$expected" ]; then
		echo "FAIL $scene ($ok of $expected groups passed), log: $log"
		grep -E -A2 'Assertion failed|SCRIPT ERROR' "$log" | head -20 || true
		status=1
	else
		echo "ok   $scene ($ok of $expected groups)"
	fi
}

check tests/unit_tests_value_slicer.tscn 3
check tests/unit_tests_zones.tscn 4
check tests/unit_tests_pack_loader.tscn 1
check tests/unit_tests_zone_stub.tscn 3
check tests/unit_tests_late_pack.tscn 2
exit $status
