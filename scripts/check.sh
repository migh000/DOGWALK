#!/usr/bin/env bash
# The fast check: the unit tests, then that the import left no tracked file
# changed. Run scripts/import.sh once first in a fresh copy.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/test.sh
if ! git diff --quiet; then
	echo "FAIL: the import or the tests changed tracked files:"
	git diff --stat | tail -20
	exit 1
fi
echo "check: ok"
