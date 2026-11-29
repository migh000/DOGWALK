#!/usr/bin/env bash
# Import every asset with Godot. The first import of a fresh copy loads some
# scenes before their models and prints about 1450 errors; the second run
# imports those scenes and must end with no more than KNOWN_ERRORS errors.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
KNOWN_ERRORS=6 # SL-fence-utility.gltf has no nodes (5) and one headless texture error
LOG_DIR="${LOG_DIR:-.godot/logs}"
mkdir -p "$LOG_DIR"

"$GODOT" --headless --import --path . </dev/null >"$LOG_DIR/import-1.log" 2>&1
"$GODOT" --headless --import --path . </dev/null >"$LOG_DIR/import-2.log" 2>&1

errors=$(grep -c 'ERROR' "$LOG_DIR/import-2.log" || true)
echo "import: $errors errors on the second run (known: $KNOWN_ERRORS)"
if [ "$errors" -gt "$KNOWN_ERRORS" ]; then
	grep -A1 'ERROR' "$LOG_DIR/import-2.log" | head -40 || true
	exit 1
fi
