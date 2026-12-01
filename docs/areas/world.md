# World

The playable level, its lighting, and the environment art (sets, library pieces, props) that fills it. `Game` instances the `World` level, and the level registers itself so other areas can find its cameras and zones.

## Main files

- `source/levels/world.tscn`: the shipped level. It holds the `SE-world` set, the `Player`, `MagnetZones`, `MusicZones`, `PondFish`, `MenuCamera`, `EndingCamera` and the `WorldEnvironment` with its sun, fill and `LightAreaEnvironment` lights.
- `source/levels/world.gd`: sets `Context.level` to the level root in `_ready`.
- `source/levels/clearing.tscn`, `source/levels/clearing.gd`: a small clearing test level with its own UI; `clearing.gd` also sets `Context.level`.
- `source/levels/fence.tscn`, `source/levels/vertical_slice.tscn`, `source/levels/pond_testing.tscn`, `source/levels/test_level.tscn`, `source/levels/animation_testing.tscn`, `source/levels/asset_zoo.tscn`, `source/levels/asset_ikea.tscn`: development and test levels. The game does not load them (`git grep -n "levels/" -- game.tscn project.godot` finds only `world.tscn`).
- `source/levels/test_music.gd`: a temporary music player that plays when `enabled` is set.
- `source/ground/test_grid.tscn`: a large textured plane with a world-boundary collider, used by `test_level.tscn` and `animation_testing.tscn`.
- `source/lighting/world_environment.tscn`: a reusable sky, fog, glow and sun setup.
- `assets/sets/world/`: `SE-world.tscn` and the `SL-world-*` layers (bridges, creek, pond, pond ice detection, utility), plus the ground, path, creek and pond materials (`*.tres`).
- `assets/sets/hub/`, `assets/sets/clearing/`, `assets/sets/fence/`, `assets/sets/asset_zoo/`, `assets/sets/asset_ikea/`: the sets of the other levels.
- `assets/lib/`: reusable environment pieces (trees, bushes, boulders, stone walls, shrubs and grass, snow, paths, signs, bird houses). Each piece is a `LI-*.gltf` with a `.tscn` wrapper.
- `assets/props/`: single interactive or decorative objects (`PR-*`), for example branch, tennis ball, shovel, snowman, fence gate, creek bridge.

## Talks to

- Used by: the game shell, through `res://source/levels/world.tscn`, instanced as the `World` node of `game.tscn` (`game.tscn`, node `World`).
- Used by: globals, through `Context.level`, a plain `Node` variable the level fills in `_ready` (`source/levels/world.gd`, `source/globals/context.gd`).
- Used by: globals, through `Context.level.add_child(ending)` when the ending starts (`source/globals/game_status.gd`).
- Used by: sequences, through `Context.level.find_child("EndingCamera")`, `"CameraMagnetZone_branch"` and `"CameraMagnetZone_leash_point"` (`source/sequences/ending.gd`, `source/sequences/intro.gd`).
- Used by: ui, through `Context.level.find_child("MenuCamera")` in the main menu (`source/user_interface/menus/main_menu.gd`).
- Used by: characters, through the `LeashPivots` group, filled from `HLP-leash_point` nodes when the glTF import runs (`source/entities/player_entities/leash.gd`, `addons/blender_studio_gltf_import/gltf_import_script.gd`, `process_leash_collision_points`).
- Used by: characters, through `res://assets/props/emote_bubble/animations/*.tres` and `res://assets/props/snowman_emotes/animations/*.tres` (`source/entities/player_entities/emote_bubble.gd`).
- Uses: characters, through the instanced `player.tscn`, `carp.tscn`, `camera_magnet_zone.tscn`, `music_zone_trigger.tscn` and the `assets/char/birds/` scenes (`source/levels/world.tscn`).
- Uses: audio, through `sfx_manager.tscn`, the `assets/sfx/world/LOOP-*.ogg` loops and the hint sound resources (`source/levels/world.tscn`).
- Uses: utility, through `LightArea` (`source/utility/light_area.gd`) as the script of the light-area nodes in `world.tscn` (`source/levels/world.tscn`, `ExtResource` for `light_area.gd`).
- Uses: obstacles, through the scripts attached to library scenes: `generic_obstacle.gd`, `grass.gd`, `shrubs.gd`, `snow.gd`, `reeds.gd`, `trees.gd`, `stone_wall.gd`, `rocks.gd`, `bushes.gd`, `generic_tripping_hazard.gd` (`git grep -ho "res://source/obstacles/[a-z_]*.gd" -- assets`).
- Uses: import-pipeline, because every `.gltf` under `assets/` is imported through the glTF import plugin (`assets/sets/world/SE-world.gltf.import`, `addons/blender_studio_gltf_import/`).

## Must stay true

- `world.tscn` is the only level `game.tscn` instances, and its root script sets `Context.level` (`game.tscn`, `source/levels/world.gd`).
- The nodes `MenuCamera`, `EndingCamera`, `CameraMagnetZone_branch` and `CameraMagnetZone_leash_point` exist in `world.tscn` under these names, because other areas look them up by name (`source/user_interface/menus/main_menu.gd`, `source/sequences/ending.gd`, `source/sequences/intro.gd`).
- Level scenes outside `world.tscn` that run on their own set `Context.level` themselves if they use sequences or the main menu (`source/levels/clearing.gd`; `git grep -n "Context.level =" -- '*.gd'` finds only `clearing.gd` and `world.gd`).
- Light areas react to bodies on collision masks 3 and 4 and sit on layer 1; lights under a `LightArea` fade between their saved energy and `DIMMING_TARGET_FACTOR` over `FADE_TIME` seconds (`source/utility/light_area.gd`, `_ready`, `fade_light_energy`).
- Leash anchor points are glTF nodes whose name contains `HLP-leash_point` (`addons/blender_studio_gltf_import/gltf_import_script.gd`, `process_leash_collision_points`).
- Committed `.tres` materials under `assets/sets/` and `assets/lib/` take priority over glTF values on re-import (`docs/decisions.md`, linked below).
- Every part of `world.tscn` is in exactly one zone of `scripts/web/zones.json`, the web build's zone map. A part is a top-level node, except `SE-world`, whose 16 imported children count instead (8 layers and sets, 8 empty `DELETE*` nodes). The zones, in fetch order: `hub` (start: `SE-hub`, `SL-world-utility`, the empty nodes, `Player`, the cameras and every other top-level node), `creek` (`SL-world-creek`, `SL-world-bridges`), `pond` (`SL-world-pond`, `SL-world-pond_ice_detection`), `fence` (`SE-fence`), `clearing` (`SE-clearing`). `Player` and the four nodes other areas find by name stay in `hub`. A new top-level node, or a node moved out of `hub`, fails `scripts/test.sh` (`tests/unit_tests_zones.tscn`).
- In the web build the small `world.tscn` holds a `ZoneStub_<zone>` node per zone but `hub` (`source/levels/zone_stub.gd`, set by `scripts/web/packs.gd` in the build's copy only). When the zone's pack is mounted, the stub adds `res://web/zones/<zone>.tscn` to the world, at most 8 nodes per frame (`SLICE`); a node with a script comes with its whole subtree. The stub can put a fence on the Walls layer (layer 7) over the zone's `bounds`, with a "still loading" hint; the web build gives no zone bounds for now, because the zones overlap the start area, so `fence` and `clearing`, which hold ground, are fetched before play instead (`before_play` in `scripts/web/zones.json`, the owner's choice on #26; fences return with #37).
- `SE-hub` is not instanced by any scene (`git grep -n "SE-hub" -- '*.tscn' '*.gd'` finds only the hub set's own files).

## Easy to break

- Renaming or deleting `MenuCamera` or `EndingCamera` in `world.tscn`: `find_child` returns null and the main menu or the ending fails with a null-instance error at runtime (`source/user_interface/menus/main_menu.gd`, `source/sequences/ending.gd`). No test covers it (`ls tests/`).
- Re-importing with `UPDATE_EXISTING_MATERIALS` on, or a `.gltf` re-export that renames nodes: the import rewrites tracked `.tres` or `.tscn` files, and `scripts/check.sh` fails on the dirty tree (`README.md`, `scripts/check.sh`).
- Moving or renaming a file under `assets/lib/` or `assets/props/`: scenes that reference it by `res://` path load with errors and show missing pieces in the level. Library pieces are referenced from 7 level scenes and the leash and emote scenes (`git grep -ln "res://assets/\(props\|lib\|sets\)" -- 'source/*.tscn'`).
- Changing `light_area.gd` collision layers or the `Area3D` shapes of `LightAreaEnvironment`: the sun or the clearing lights stop fading in and out when the player walks through (`source/utility/light_area.gd`, `init_collision_layers`).
- Removing a script from a library scene: grass, shrubs, snow or reeds stop tripping or slowing the player, because those scripts add the groups `CollisionGrass`, `TrippingHazard` and `TerrainSnow` (`source/obstacles/grass.gd`, `source/obstacles/shrubs.gd`, `source/obstacles/snow.gd`, `source/obstacles/reeds.gd`).
- Editing `world.tscn` by hand: the file has about 3000 lines and a single node rename breaks `NodePath` references inside it and in the sequences (inferred: no tool checks node paths).

## How to check a change

- `tests/unit_tests_zone_stub.tscn` (run by `scripts/test.sh`): the fence blocks before the zone's pack is mounted, no frame adds more than 8 nodes, and the fence is gone at the end.
- `scripts/import.sh`: imports assets, fails on more than 6 import errors (about 1 min after the first import). Run it for any change under `assets/`.
- `scripts/check.sh`: runs the unit tests and fails if the import changed a tracked file (about 5 s). The only unit test is `tests/unit_tests_value_slicer.tscn`, which covers `source/utility/value_slicer.gd`. Only the zone map (`tests/unit_tests_zones.tscn`) and the zone stub (above) have tests in this area (`ls tests/`).
- By hand: `godot --path .` starts `game.tscn`. Check that the menu camera shows the world, the lights fade when you walk between the clearing and the forest, bridges and the pond look right, and the ending camera view matches the world. For a single level scene, open it in the editor and run it with F6.

## Decisions

- [Committed material and animation files win over glTF values](../decisions.md#committed-material-and-animation-files-win-over-gltf-values): tracked `.tres` files for ground, path, creek and pond stay as authored.
- [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version): level and set scenes are saved with this version.

## Terms

- **SE-**: a set, the glTF of a whole level area, for example `SE-world` (`assets/sets/world/SE-world.tscn`).
- **SL-**: a set layer, one part of a set such as the pond or creek, exported as its own glTF (`assets/sets/world/`).
- **LI-**: a library piece, a reusable environment object (`assets/lib/`).
- **PR-**: a prop, a single object (`assets/props/`).
- **LightArea**: an `Area3D` that fades its child lights on or off by whether a body is inside (`source/utility/light_area.gd`).
