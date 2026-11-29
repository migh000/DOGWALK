# AGENTS.md

DOGWALK is a short Godot 4.4.1 game by Blender Studio: the player steers Chocomel, a dog on a leash, while the kid Pinda follows. Game code is GDScript under `source/`; art is glTF under `assets/` and `animations/`. Read this file first, then the overview and the doc of the area you change.

## Commands

You need Godot 4.4.1 (official build). Point `GODOT` at it, or put it on `PATH` as `godot`. The import, the checks and the builds run without a window; `godot --path .` needs a display.

| Step | Command | Time |
|---|---|---|
| Import (once per fresh copy) | `scripts/import.sh` | 10-15 min the first time, under 1 min after |
| Fast check (tests and a clean tree) | `scripts/check.sh` | about 5 s |
| Unit tests only | `scripts/test.sh` | about 5 s |
| Start the game | `godot --path .` | - |
| Linux build (needs 4.4.1 export templates) | `godot --headless --path . --export-release Linux <out>/dogwalk.x86_64` | about 1 min after import |

CI runs `scripts/import.sh` and `scripts/check.sh` on every pull request (`.github/workflows/ci.yml`).

Known output:

- The first import prints about 1450 errors; the second prints 6 known ones. `scripts/import.sh` fails on more.
- Godot exits 0 when a test assert fails. Use `scripts/test.sh`, which reads the output.
- An import must not change a tracked file. `scripts/check.sh` fails when one did.
- Godot keeps saves and settings in `user://`, one folder per OS user, shared by every copy you run.

## Where things are

Overview: [docs/architecture.md](docs/architecture.md). Decisions: [docs/decisions.md](docs/decisions.md). Designs: [docs/designs/](docs/designs/README.md).

| Paths | Area doc |
|---|---|
| `source/globals/`, `project.godot` | [globals](docs/areas/globals.md) |
| `source/entities/`, `assets/char/` | [characters](docs/areas/characters.md) |
| `source/obstacles/` | [obstacles](docs/areas/obstacles.md) |
| `source/levels/`, `source/ground/`, `source/lighting/`, `assets/lib/`, `assets/props/`, `assets/sets/` | [world](docs/areas/world.md) |
| `source/sequences/`, `animations/` | [sequences](docs/areas/sequences.md) |
| `source/audio/`, `music_state_gameplay.tscn` | [audio](docs/areas/audio.md) |
| `source/user_interface/` | [ui](docs/areas/ui.md) |
| `source/fx/`, `source/shaders/` | [fx](docs/areas/fx.md) |
| `source/utility/`, `tests/` | [utility](docs/areas/utility.md) |
| `addons/blender_studio_gltf_import/`, `tools/`, `asset_index.json`, `material_index.json` | [import-pipeline](docs/areas/import-pipeline.md) |

`addons/kenney_prototype_textures/` and `addons/lines_and_trails_3d/` are third-party copies: do not edit them.

## Rules

- A change that alters an area's behaviour updates that area's doc in the same change.
- A claim in the docs carries its source (a path, a test or a command) or `(inferred)`.
- Decisions in `docs/decisions.md` are append-only; code that contradicts one is a bug.
- Do not hand-edit `.gltf`, `.bin` or `.import` files: they come from Blender and the importer. Committed material and animation `.tres` files win over glTF values ([decision](docs/decisions.md#committed-material-and-animation-files-win-over-gltf-values)).
- Readiness report: [docs/agent-readiness.md](docs/agent-readiness.md).
