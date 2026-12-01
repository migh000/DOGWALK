# README

This directory is the unchanged Godot project directiory of the game DOGWALK.
This includes the source code, comprised of Gdscript, JSON, Python and other Godot related file formats.

Art assets and animations are primarily exported as the .glTF file format with additional image file formats for textures.
The original .blend files that were used to create and export these files are not included in this directory.

For more info about the licencing, read the LICENCE.md document in this directory.

More information, documentaiton and open source files are accessbile via studio.blender.org, as well as other Open Projects from the Blender Studio.

## Build and check

You need Godot 4.4.1 (the official build from godotengine.org). Point `GODOT`
at it, or put it on `PATH` as `godot`. The import, the checks and the builds run without a window;
`godot --path .` needs a display.

| Step | Command | Time |
|---|---|---|
| Import the assets (once per fresh copy) | `scripts/import.sh` | about 10-15 min the first time, under 1 min after |
| Fast check: unit tests and a clean tree | `scripts/check.sh` | about 5 s |
| Unit tests only | `scripts/test.sh` | about 5 s |
| Start the game | `godot --path .` | - |
| Linux build (needs the 4.4.1 export templates) | `godot --headless --path . --export-release Linux <out>/dogwalk.x86_64` | about 1 min after import |
| Web build (needs the 4.4.1 web export templates, ffmpeg and python3): `index.html`, `index.js`, `index.wasm`, the packs (`index.pck` first, then `start.pck`, `shared.pck`, one per zone, `rest.pck`) and `packs.json` in `<out>`; serve the whole folder | `scripts/build-web.sh <out>` | about 30 min, most of it the import of its copy |
| Web frame rate (needs `python3 -m pip install playwright` and `python3 -m playwright install chromium`): walks a fixed path in headless Chrome and writes `perf.json` | `scripts/web-perf.sh <out> [--limit-ms 25]`; exits 2 when the p99 frame time is above the limit | about 1 min plus loading |
| Version of a build that is not a release | `scripts/version.sh` (prints it), `scripts/version.sh --write` (also writes it into `config/version`; do not commit that) | under 1 s |
| Release: Linux, Windows, macOS and web builds on a GitHub Release | Actions, workflow `release`, Run workflow on `main`, pick `bump` (`patch`, `minor` or `major`); or `gh workflow run release --ref main -f bump=patch` | about 30-45 min |

Known output:

- The first import prints about 1450 errors, because some scenes load before
  their models. `scripts/import.sh` imports twice and allows only the 6 known
  errors on the second run (`assets/sets/fence/SL-fence-utility.gltf` has no
  nodes, plus one texture error that appears only without a window).
- Godot exits 0 even when a test assert fails. `scripts/test.sh` reads the
  output instead and fails on `Assertion failed`.
- The import must not change any tracked file. The glTF import plugin keeps
  committed materials and animation libraries; set `UPDATE_EXISTING_MATERIALS`
  in `addons/blender_studio_gltf_import/gltf_scene_import_post.gd` to copy the
  glTF material values over them again.

CI (`.github/workflows/ci.yml`) runs `scripts/import.sh` and `scripts/check.sh`
on every pull request.

A release's version is its git tag, `vMAJOR.MINOR.PATCH`. The `release`
workflow (`.github/workflows/release.yml`) raises the highest `v*` tag by
`bump`, builds the three presets and the web build, and only when all four
built tags the commit and publishes the release with
`dogwalk-<version>-linux.zip`, `dogwalk-<version>-windows.zip`,
`dogwalk-<version>-macos.zip`, `dogwalk-<version>-web.zip` and `SHA256SUMS`.
Pushing a `v*` tag yourself builds and publishes that tag. Every push to `main`
builds Linux and the web version, as workflow artifacts kept 7 days, with the
commit hash as their version. The first run needs a `v1.0.1` tag on `main`.
