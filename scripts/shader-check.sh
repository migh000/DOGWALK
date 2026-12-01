#!/usr/bin/env bash
# Check that every shader of the project compiles under the Compatibility renderer, the one
# the web build draws with: scripts/shader-check.sh
#
# Loads each `.gdshader` file, and each `.tres` or `.tscn` file that holds a shader of its own,
# with Godot started as `--rendering-method gl_compatibility` (scripts/shader_check.gd). Godot's
# shader compiler then applies the Compatibility rules, for example that a Forward+-only hint
# is an error. Exits 0 when no shader has an error, 1 when one has, and names the file.
# Needs no import. It does not run the browser's own GLSL compiler.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LOG_DIR="${LOG_DIR:-.godot/logs}"
mkdir -p "$LOG_DIR"
log="$LOG_DIR/shader-check.log"

status=0
"$GODOT" --headless --rendering-method gl_compatibility --path . -s res://scripts/shader_check.gd \
	</dev/null >"$log" 2>&1 || status=$?

# Godot exits 0 after a shader error: the log is the proof. The done line proves the
# script ran to its end and how many shaders it compiled.
done_line=$(grep -E '^shader-check: done, [0-9]+ files, [0-9]+ shaders$' "$log" || true)
files=$(echo "$done_line" | grep -oE '[0-9]+ shaders' | grep -oE '[0-9]+' || echo 0)
failed=$(awk '
	/^checking res:\/\// { current = $2 }
	/SHADER ERROR|Shader compilation failed|^LOAD FAILED/ { if (current != "") bad[current] = 1 }
	END { for (f in bad) print f }
' "$log" | sort)

if [ "$status" -ne 0 ] || [ -z "$done_line" ] || [ "$files" -eq 0 ] || [ -n "$failed" ]; then
	echo "FAIL: shader check (exit $status, ${files:-0} shaders), log: $log"
	[ -n "$failed" ] && echo "$failed" | sed 's/^/  error in /'
	grep -E -B6 'SHADER ERROR' "$log" | head -40 || true
	exit 1
fi
echo "shader-check: ok, $files shaders compile under the Compatibility renderer"
