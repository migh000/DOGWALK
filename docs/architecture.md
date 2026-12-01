# Architecture overview

DOGWALK is a short Godot 4.4 game: the player steers Chocomel, a big dog on a leash, while the kid Pinda follows, and together they find items to decorate a snowman. The project is one Godot project; all game code is GDScript under `source/`, and the art comes in as glTF files exported from Blender (`README.md`).

## Areas and how they talk

| Area | Paths | Job |
|---|---|---|
| [globals](areas/globals.md) | `source/globals/` | autoload singletons: input, settings, saves, game state, the node registry, the signal hub |
| [characters](areas/characters.md) | `source/entities/`, `assets/char/` | Chocomel, Pinda, the leash, the snowman and gate logic, their state machines |
| [obstacles](areas/obstacles.md) | `source/obstacles/` | bushes, reeds and objects that wiggle, topple or trip Pinda |
| [world](areas/world.md) | `source/levels/`, `source/ground/`, `source/lighting/`, `assets/lib/`, `assets/props/`, `assets/sets/` | the level scene, ground, light and the environment art |
| [sequences](areas/sequences.md) | `source/sequences/`, `animations/` | intro, gate, ending and credits, and the animation data they play |
| [audio](areas/audio.md) | `source/audio/`, `music_state_gameplay.tscn` | music states, sound effects, buses |
| [ui](areas/ui.md) | `source/user_interface/` | main menu, pause, settings, transitions, launch logos |
| [fx](areas/fx.md) | `source/fx/`, `source/shaders/` | snow, ice and footstep effects, the paper shaders |
| [utility](areas/utility.md) | `source/utility/`, `tests/` | helpers such as the value slicer and the procedural animator, and the unit test scene |
| [import-pipeline](areas/import-pipeline.md) | `addons/blender_studio_gltf_import/`, `tools/`, `asset_index.json`, `material_index.json` | turns exported glTF files into Godot scenes, materials and animation libraries |

```mermaid
flowchart LR
  globals --- characters
  globals --- obstacles
  globals --- sequences
  globals --- audio
  globals --- ui
  characters --> obstacles
  characters --> audio
  characters --> fx
  characters --> utility
  world --> characters
  world --> obstacles
  world --> fx
  sequences --> characters
  import-pipeline --> world
  import-pipeline --> characters
  import-pipeline --> sequences
```

- Every area reaches the others through the autoloads of [globals](areas/globals.md), declared in `project.godot` under `[autoload]`: `Context` holds the live nodes (`Context.pinda`, `Context.chocomel`, `Context.camera`), `GameStatus` holds the game state and emits `game_state_changed`, and `SignalBus` carries signals between nodes that hold no reference to each other (`source/globals/context.gd`, `source/globals/game_status.gd`, `source/globals/signal_bus.gd`).
- The game starts at `game.tscn`, the main scene `project.godot` names by uid (`run/main_scene`); `game.tscn` instances the level scene `source/levels/world.tscn`, which instances the player, the obstacles, the props and the music zones (`game.tscn`, `source/levels/world.tscn`).
- Shaders read the dogs' positions through the global shader parameters `chocomel_position` and `pinda_position` (`project.godot`, `[shader_globals]`).
- The [import-pipeline](areas/import-pipeline.md) is an `@tool` `EditorPlugin`: it runs in the editor or in `godot --headless --import`, never in the game (`addons/blender_studio_gltf_import/blender_studio_gltf_import.gd`).

## Where data lives

- Game state at run time: the autoloads (`GameStatus.items_status`, `Context`) (`source/globals/game_status.gd`, `source/globals/context.gd`).
- Saves: `user://savegame_<key>.save`, one JSON line per node in the group `Persist` (`source/globals/save_manager.gd`).
- Settings: `user://settings.cfg` and `user://project_overrides.cfg` (`source/globals/settings.gd`). `user://` is Godot's per-user data folder, one for every copy of the game on the machine.
- Art: glTF files with their `.bin` and textures under `assets/` and `animations/`; the `.blend` sources are not in the repository (`README.md`). Materials and animation libraries are committed `.tres` files; the import keeps them as they are ([decision](decisions.md#committed-material-and-animation-files-win-over-gltf-values)).
- Asset ids: `asset_index.json` and `material_index.json` map the ids the Blender exporter writes into each glTF to the files in the tree (`addons/blender_studio_gltf_import/gltf_scene_import_post.gd`, `get_extracted_material`).
- The import cache: `.godot/`, ignored by git and made by `scripts/import.sh` (`.gitignore`).

## Built and shipped

- Engine: Godot 4.4.1 ([decision](decisions.md#godot-441-is-the-engine-version)).
- Import: `scripts/import.sh` imports twice and allows only the 6 known errors on the second run (`scripts/import.sh`).
- Check: `scripts/check.sh` runs `scripts/test.sh` and fails when a tracked file changed (`scripts/check.sh`). CI runs both on every pull request and on `main` (`.github/workflows/ci.yml`).
- Builds: `export_presets.cfg` holds the Linux, Windows, macOS and iOS presets; `godot --headless --path . --export-release <preset> <out>` builds one with the 4.4.1 export templates. The presets' own export paths point outside the repository, so pass `<out>` (`export_presets.cfg`).
- Web build: `scripts/build-web.sh <out>` makes the smaller throwaway copy, cuts its world into zones (`scripts/web/zones.json`), exports the `Web` preset (no threads) from it and cuts the pack into packs: `index.pck` (boot), `start.pck`, `shared.pck`, one per zone and `rest.pck`, then the late pack `ending.pck` (the making-of video and the credits music, #27), listed in download order in `packs.json` (`scripts/web/packs.gd`, `scripts/web/split-pck.py`). It fails when a file is missing, a file is in two packs, a size limit is broken (30 MB boot, 115 MB before play, 250 MB in total, raised for now on #24, #25 and #26; #37 brings them down) or a tracked file changed. The page loads only the boot pack; on the web the game starts in a boot scene that fetches the other packs (`source/globals/web_boot.tscn`, [globals](areas/globals.md)). On the web the game draws with the Compatibility renderer and plays sound as streams; desktop keeps Forward+ ([decision](decisions.md#the-web-build-uses-the-compatibility-renderer-no-threads-and-streamed-sound); `scripts/build-web.sh`, `export_presets.cfg`, `project.godot`).
- Version: a release's version is its git tag, `vMAJOR.MINOR.PATCH`; any other build's version is the 12-character commit hash, with `-dirty` when the working tree differed from the commit (`scripts/version.sh`). The build writes it into `config/version` of its own working copy; the committed `project.godot` keeps its value (`scripts/version.sh --write`).
- Release: the owner runs the workflow `release` on `main` with `bump` (`patch`, `minor`, `major`). It raises the highest `v*` tag (stops when there is none or the next one exists), builds the `Linux`, `Windows Desktop` and `macOS` presets and the web build (`scripts/build-web.sh`, zipped) from that commit with the checked 4.4.1 editor and export templates, and only when all four built tags the commit and publishes a GitHub Release `<version>` with `dogwalk-<version>-linux.zip`, `-windows.zip`, `-macos.zip`, `-web.zip` and `SHA256SUMS`, one line per zip. A `v*` tag a person pushes builds and publishes the same way, without a new tag. No signing, no iOS (`.github/workflows/release.yml`).
- Every push to `main` builds the `Linux` preset and the web build and keeps them as the workflow artifacts `dogwalk-<commit hash>-linux` and `dogwalk-<commit hash>-web` for 7 days; no tag, no release (`.github/workflows/release.yml`, jobs `build` and `web`).

## Terms

- **Chocomel**: the dog the player steers (`source/entities/player_entities/chocomel.gd`).
- **Pinda**: the kid on the other end of the leash, moved by its own state machine (`source/entities/player_entities/pinda.gd`).
- **Autoload**: a script Godot loads once at start and names globally, listed in `project.godot` under `[autoload]`.
- **Topple** and **wiggle**: the two procedural reactions of obstacles to the characters, run each frame by `ToppleManager` and `WiggleManager` (`source/globals/topple_manager.gd`, `source/globals/wiggle_manager.gd`).
- **Item**: one of the things Pinda places on the snowman, listed in `Constants.item_ids` (`source/globals/constants.gd`).
- **Asset id**: the id the Blender exporter writes into a glTF's `extras`, looked up in `asset_index.json` or `material_index.json` (`asset_index.json`).
