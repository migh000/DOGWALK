# Utility

Small helper scripts shared by other areas: a value slicer for stable angle and speed buckets, collectable props, light fading zones, a leash pivot grid, a bone override modifier, debug flags and the creek water scroll. It also holds the only unit test scene.

## Main files

- `source/utility/value_slicer.gd`: `ValueSlicer` node. Cuts a range into N slices and returns the slice index for a value, with a threshold so the index does not flicker at slice edges.
- `tests/unit_tests_value_slicer.tscn`: three `ValueSlicer` nodes (linear, linear with negative range, looping) under one test node.
- `tests/unit_tests_value_slicer.gd`: runs the test groups in `_ready` and uses `assert` per case.
- `source/utility/collectable_item.gd`: `CollectableItem` (Area3D). Keeps a prop's state (`NONE`, `HELD`, `PLACED`) in `GameStatus.items_status`, plays the matching pose animation and snaps the prop to the player or snowman.
- `source/utility/light_area.gd`: `LightArea` (Area3D). Fades its child lights in or out while bodies are inside (or outside with `INVERT`).
- `source/utility/pivot_grid.gd`: `PivotGrid`. Spatial hash on the x/z plane that maps points to grid cells and returns pivot indices near a position or a line.
- `source/utility/procedural_animator.gd`: `ProceduralAnimator` (`SkeletonModifier3D`, `@tool`). Applies per-frame bone pose overrides that other scripts register, then clears them.
- `source/utility/debug_settings.gd` and `source/utility/debug_settings.tscn`: exported debug flags (`skip_intro`, `always_happy` and others) published as `Context.debug`.
- `source/utility/animate_creek.gd`: scrolls the UV of the creek water material.
- `source/utility/perf_walk.gd` (autoload `PerfWalk`) and `scripts/web-perf.sh BUILD [--limit-ms MS]`: the web frame-rate probe. The script serves a web build on `127.0.0.1`, opens `index.html?perf=1` in headless Chrome with Playwright (`scripts/web/perf_browser.py`), and writes `perf.json` with `frames`, `avg_fps`, `p50_ms`, `p95_ms`, `p99_ms` and `max_ms`. It exits 2 when `p99_ms` is above the limit (25 ms by default, the design's pass mark). In the game, `PerfWalk` frees itself unless the build is web and the URL has `perf=1`. When it runs, it skips the launch logos, waits until they are gone, and starts a new game with `Context.debug.skip_intro`. It holds the move actions along a fixed path of stick directions (`PATH`, 28 s), records frame times after a 2 s warm-up, and sets `window.dogwalkPerf`. If the game leaves `GAMEPLAY` during the walk, it sets an `error` instead, and the script exits 1. Headless Chrome draws in software, so its numbers prove the probe runs. The real number comes from a laptop.

## Talks to

- Uses: globals, through `GameStatus.items_status`, `GameStatus.item_states` and `Constants.interactable_ids` in `CollectableItem` (`source/utility/collectable_item.gd`)
- Uses: globals, through `Context.interactable_nodes[...] = self` in `CollectableItem._ready` (`source/utility/collectable_item.gd`)
- Uses: characters, through `player.pinda.bone_snapping_targets` and `snowman.item_snapping_targets`, read each frame by `CollectableItem.set_item_transform` (`source/utility/collectable_item.gd`, `source/entities/player_entities/pinda.gd`)
- Uses: world, through the node groups `Player` and `Snowman` and a parent named `PR-snowman`, looked up in `CollectableItem._ready` (`source/utility/collectable_item.gd`)
- Uses: world, through `res://assets/sets/world/creek_water_surface.tres`, preloaded by `AnimateCreek` (`source/utility/animate_creek.gd`)
- Uses: world, through the `CameraMagnetZone` export of `CollectableItem` (`source/utility/collectable_item.gd`)
- Used by: characters, through the `ValueSlicer` exports and `get_snapped_slice` (`source/entities/player_entities/chocomel.gd`, `source/entities/player_entities/pinda.gd`)
- Used by: characters, through `PivotGrid` preloaded by `leash.gd` (`initialize_grid`, `cells_along_point_sequence`, `pivots_around_cells`) (`source/entities/player_entities/leash.gd`)
- Used by: characters, through a new `ProceduralAnimator` added to the skeleton and the `_on_bone_has_been_transformed*` methods (`source/entities/player_entities/pinda.gd`)
- Used by: characters, through `source/utility/debug_settings.tscn` instanced in the player scene (`source/entities/player.tscn`)
- Used by: sequences, through `Context.debug.skip_*` flags (`source/sequences/intro.gd`, `source/sequences/ending.gd`, `source/sequences/credits/credits.gd`)
- Used by: world, through `light_area.gd` set on Area3D nodes in the level scenes (`source/levels/world.tscn`, `source/levels/animation_testing.tscn`)
- Used by: world, through `animate_creek.gd` on the creek set scene (`assets/sets/world/SL-world-creek.tscn`)
- Used by: world, through `collectable_item.gd` on the prop scenes `PR-branch`, `PR-shovel`, `PR-tennis_ball`, `PR-traffic_cone` (`assets/props/branch/PR-branch.tscn`, `assets/props/shovel/PR-shovel.tscn`)
- Used by: audio, through the `CollectableItem` type in an export (`source/audio/sfx/world/item_hint_sound.gd`)

## Must stay true

- `ValueSlicer` returns the same slice for a value inside the threshold band around the previous slice, and the new slice outside it (`tests/unit_tests_value_slicer.gd`, `scripts/test.sh`).
- A looping `ValueSlicer` wraps the index with a modulo of `_slice_numbers` and shifts the value by half a slice, so slice 0 is centred on the range minimum (`source/utility/value_slicer.gd`, `get_snapped_slice`; test group `unit_tests_looping`).
- `ValueSlicer` pre-computes its sizes in `_ready`, so the range and slice exports are fixed after the node enters the tree (`source/utility/value_slicer.gd`, `_ready`).
- `scripts/test.sh` expects three "tests successful!" groups from `tests/unit_tests_value_slicer.tscn` and fails otherwise (`scripts/test.sh`, `check`).
- A `CollectableItem` has `item_id` set, an `anim_player`, a `skeleton` and a `Player` and `Snowman` node in the scene; `_ready` asserts the last two (`source/utility/collectable_item.gd`, `_ready`).
- A new item needs entries in the `item_world_anim`, `item_held_anim` and `item_snowman_anim` dictionaries; a missing entry resets the pose instead of playing one (`source/utility/collectable_item.gd`, `play_pose_from_dict`).
- `CollectableItem` takes the parent's placed transform and resets the parent to identity, so the prop scene has no extra rotation on the root (`source/utility/collectable_item.gd`, `_ready`).
- `CollectableItem` sits on collision layer 8 only and has no mask (`source/utility/collectable_item.gd`, `_ready`).
- `LightArea` collides on layer 1 and detects masks 3 and 4 (`source/utility/light_area.gd`, `_ready`).
- `Context.debug` points to the `DebugSettings` node once the player scene is ready (`source/utility/debug_settings.gd`, `_ready`).
- `PivotGrid.cell_from_position` uses x and z only; y is ignored (`source/utility/pivot_grid.gd`, `cell_from_position`).

## Easy to break

- Changing `get_snapped_slice` or `_snap_value_to_slice` shifts when characters change rotation, turning and speed animation slices; the unit test fails, but the animation feel is not tested (`tests/unit_tests_value_slicer.gd`, `source/entities/player_entities/chocomel.gd`).
- The non-looping range check in `get_snapped_slice` joins its two conditions with `or`, so it passes for any value and never fires (`source/utility/value_slicer.gd`, `get_snapped_slice`).
- `ValueSlicer` with `_range_maximum` equal to `_range_minimum` divides by zero in `_ready` and gives an infinite `_inverted_range_size` (`source/utility/value_slicer.gd`, `_ready`).
- Renaming a `res://` path or an animation name in `item_*_anim` breaks the prop pose; the prop plays no pose or errors in `AnimationPlayer.play` (`source/utility/collectable_item.gd`, `item_held_anim`).
- Adding a `CollectableItem` to a scene with no `Player` or `Snowman` node stops with an assertion in `_ready` (`source/utility/collectable_item.gd`, `_ready`).
- `CollectableItem._process` reads `player.pinda` every frame, so a player scene without `pinda` errors while an item is `HELD` (`source/utility/collectable_item.gd`, `set_item_transform`).
- Renaming a `DebugSettings` export leaves `Context.debug.<flag>` callers with a script error at runtime (`git grep -n "Context.debug\." -- source` lists the callers).
- `AnimateCreek` edits the shared material resource at `assets/sets/world/creek_water_surface.tres` in memory; it applies in every scene that loads that material (`source/utility/animate_creek.gd`).
- `ProceduralAnimator` clears its overrides every frame; a script that sets a bone only once sees the bone snap back (`source/utility/procedural_animator.gd`, `clear_bone_overrides`).
- `PivotGrid.cells_along_point_sequence` connects consecutive distinct cells with `Geometry2D.bresenham_line`; a change there alters which pivots the leash collides with (`source/utility/pivot_grid.gd`, `source/entities/player_entities/leash.gd`).

## How to check a change

- `scripts/check.sh`: runs `scripts/test.sh` (headless Godot on the test scene), then fails if a tracked file changed. About 5 s after `scripts/import.sh`.
- `tests/unit_tests_value_slicer.tscn` is the only unit test `scripts/test.sh` runs and covers `source/utility/value_slicer.gd` only. `tests/unit_tests_settings.tscn` covers the V-Sync setting of `Settings` and is run by hand ([globals](globals.md)).
- No test covers `collectable_item.gd`, `light_area.gd`, `pivot_grid.gd`, `procedural_animator.gd`, `debug_settings.gd` or `animate_creek.gd` (`git grep -l` for these names in `tests/` finds nothing).
- By hand, run `godot --path .`: pick up, carry and place an item on the snowman and watch the prop pose change (`CollectableItem`); walk through a `LightArea` and watch the lights fade; pull the leash around an object (`PivotGrid`); watch the creek water scroll.
- For `DebugSettings`, set a flag on the `DebugSettings` node in `source/entities/player.tscn` and start the game to see the skipped sequence.

## Decisions

- [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version): the helpers use `SkeletonModifier3D` and `Geometry2D.bresenham_line` from that engine version.

## Terms

- **Slice**: one of N equal segments of a `ValueSlicer` range; the returned integer index.
- **Threshold factor**: fraction of a slice that pulls a value toward the middle of the previous slice (`_threshold_factor`).
- **Pivot**: a leash bend point, stored by index in a `PivotGrid` cell.
- **Item state**: `NONE` (in the world), `HELD` (by the dog) or `PLACED` (on the snowman) from `GameStatus.item_states`.
