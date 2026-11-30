#!/usr/bin/env bash
# Measure the web build's frame rate the same way every time:
#   scripts/web-perf.sh BUILD [--out perf.json] [--limit-ms MS] [--timeout S] [--channel chrome]
#
# Serves BUILD (the output of scripts/build-web.sh) on 127.0.0.1, opens
# index.html?perf=1 in headless Chrome with Playwright, lets the game walk Chocomel
# along its fixed path (source/utility/perf_walk.gd) and writes perf.json: frames,
# avg_fps, p50_ms, p95_ms, p99_ms, max_ms, the renderer and the browser.
# Exit 0 on a result, 2 when p99_ms is above --limit-ms (default 25), 1 on any other
# failure. Needs python3 with the playwright package and its Chromium
# (python3 -m pip install playwright && python3 -m playwright install chromium).
# Headless Chrome draws in software, so its number is not the laptop's number.
set -euo pipefail
usage() { echo "usage: scripts/web-perf.sh BUILD [--out FILE] [--limit-ms MS] [--timeout S] [--channel NAME]" >&2; exit 1; }
[ $# -ge 1 ] || usage
build="$1"
shift
out="perf.json"
limit=25
timeout=600
channel=""
while [ $# -gt 0 ]; do
	case "$1" in
	--out) out="${2:?}"; shift 2 ;;
	--limit-ms) limit="${2:?}"; shift 2 ;;
	--timeout) timeout="${2:?}"; shift 2 ;;
	--channel) channel="${2:?}"; shift 2 ;;
	*) usage ;;
	esac
done
[ -s "$build/index.html" ] || { echo "FAIL: $build/index.html not found; run scripts/build-web.sh first" >&2; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
PYTHON="${PYTHON:-python3}"
rm -f "$out"

port=$("$PYTHON" -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()')
"$PYTHON" -m http.server "$port" --bind 127.0.0.1 --directory "$build" >/dev/null 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
for _ in $(seq 50); do
	"$PYTHON" -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:$port/index.html')" 2>/dev/null && break
	sleep 0.2
done

status=0
"$PYTHON" "$here/web/perf_browser.py" "http://127.0.0.1:$port/index.html?perf=1" "$out" "$timeout" "$channel" || status=$?
if [ "$status" -ne 0 ]; then
	echo "FAIL: no frame-rate result (exit $status)" >&2
	exit 1
fi
cat "$out"
"$PYTHON" - "$out" "$limit" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
limit = float(sys.argv[2])
if "error" in r:
    print(f"FAIL: the walk did not run to the end: {r['error']}", file=sys.stderr)
    sys.exit(1)
missing = [k for k in ("frames", "avg_fps", "p50_ms", "p95_ms", "p99_ms", "max_ms") if k not in r]
if missing or r["frames"] == 0:
    print(f"FAIL: perf.json lacks {missing or 'frames'}", file=sys.stderr)
    sys.exit(1)
if r["p99_ms"] > limit:
    print(f"web-perf: p99 {r['p99_ms']:.1f} ms is above the limit {limit:g} ms")
    sys.exit(2)
print(f"web-perf: ok, p99 {r['p99_ms']:.1f} ms within {limit:g} ms, {r['avg_fps']:.1f} fps")
PY
