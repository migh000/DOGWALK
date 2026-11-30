"""Open a served web build in Chrome with Playwright and read the perf walk's result.

Run by scripts/web-perf.sh: python3 perf_browser.py URL OUT TIMEOUT_S [CHANNEL]
Writes the result as JSON to OUT. Exit 0 when the game published `window.dogwalkPerf`,
1 when it did not within TIMEOUT_S, 3 when Playwright is missing.
"""
import json
import sys

try:
    from playwright.sync_api import sync_playwright
except ImportError:
    print("FAIL: the Python package playwright is missing: "
          "python3 -m pip install playwright && python3 -m playwright install chromium",
          file=sys.stderr)
    sys.exit(3)

url, out, timeout_s = sys.argv[1], sys.argv[2], float(sys.argv[3])
channel = sys.argv[4] if len(sys.argv) > 4 and sys.argv[4] else None

# WebGL 2 in headless Chrome: ANGLE on SwiftShader (software drawing, as in CI).
args = ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"]
with sync_playwright() as p:
    browser = p.chromium.launch(channel=channel, headless=True, args=args)
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    page.on("console", lambda m: print("page:", m.text) if m.text.startswith(("perf:", "ERROR", "SCRIPT ERROR")) else None)
    page.goto(url)
    try:
        page.wait_for_function("() => window.dogwalkPerf !== undefined", timeout=timeout_s * 1000, polling=1000)
    except Exception as e:  # playwright's TimeoutError
        print(f"FAIL: no result from the game within {timeout_s:.0f} s ({type(e).__name__})", file=sys.stderr)
        browser.close()
        sys.exit(1)
    result = page.evaluate("() => window.dogwalkPerf")
    result["browser"] = browser.version
    browser.close()

with open(out, "w") as f:
    json.dump(result, f, indent=2)
    f.write("\n")
