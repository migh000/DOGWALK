# Globals

The autoload singletons that hold shared game state: input, settings, saves, the node registry (`Context`), the game state machine, the signal hub and two per-frame managers for obstacles.

## Main files

- `project.godot`: the `[autoload]` list that loads every script below, in this order: Assignment, InputController, Constants, Context, SignalBus, Settings, GameStatus, SaveManager, ToppleManager, WiggleManager, Launch, PerfWalk (the web frame-rate probe, [utility](utility.md)).
- `source/globals/input_controller.gd`: turns mouse, touch, keyboard and joypad input into `movement_vector`, `action_pressed` and the mouse button state; holds the debug hotkeys; emits `input_mode_changed`.
- `source/globals/settings.gd`: reads and writes `user://settings.cfg` and `user://project_overrides.cfg`; each setting has `<name>_apply` and `<name>_store` functions.
- `source/globals/save_manager.gd`: writes and reads `user://savegame_<key>.save`, the autosave timer, the load fade.
- `source/globals/game_status.gd`: `game_states`, item states, the gate flag, debug toggles, the ending trigger.
- `source/globals/context.gd`: references to the live level, player, characters, camera, sequences and managers, set by those nodes when they are ready.
- `source/globals/constants.gd`: `interactable_ids`, `item_ids`, `terrain_states` enums.
- `source/globals/signal_bus.gd`: signals that connect nodes which hold no reference to each other.
- `source/globals/topple_manager.gd`, `source/globals/wiggle_manager.gd`: per-frame loops over registered obstacle nodes.
- `source/globals/launch.gd`: adds the launch logos scene to the current scene; on the web it waits until the boot scene has opened the game's scene.
- `source/globals/web_boot.tscn`, `web_boot.gd`: the web build's first scene (`application/run/main_scene.web` in `project.godot`; the desktop keeps `game.tscn`). It shows the title and a progress line at once, reads `packs.json` next to the page, and starts a `PackLoader`. When the packs `packs.json` marks `before_play` (start, shared and the zones named in `before_play` of `scripts/web/zones.json`), and the packs they need, are mounted, it opens `game.tscn` with its menu; the loader stays under the tree's root and fetches the zones and `rest` behind it.
- `source/globals/pack_loader.gd`: `PackLoader` fetches the packs of `packs.json` one at a time in its order, mounts a pack only when its sha256 matches, and fetches a failed or wrong pack again after `retry_delay` (5 s). Signals `pack_mounted`, `pack_rejected`, `progress`, `ready_to_play`, `all_mounted`. The boot pack holds every game script and what it preloads, and every shader, because the autoloads name the game's classes and compile before the first scene (`scripts/web/packs.gd`). `PackLoader.pending(tree, name)` returns the loader under the root (`PackLoader.NODE_NAME`) while it still has to fetch that pack, else null. `wait_for(name)` returns once the pack is mounted, and `pack_bytes` and `fetched_bytes` give its size and progress (`source/globals/pack_loader.gd`).
- `source/globals/assignment.gd`: a particle-collision layer helper that is switched off.

## Talks to

- Uses: [ui](ui.md), through `res://source/user_interface/menus/menu_theme.tres` (loaded by `Settings`) and `res://source/user_interface/transition_screen.tscn` and `res://source/user_interface/launch_logos.tscn` (`source/globals/settings.gd`, `source/globals/save_manager.gd`, `source/globals/launch.gd`)
- Uses: [audio](audio.md), through `AudioManager.BUS` indexes when it sets bus volumes and effects (`source/globals/settings.gd`, `master_volume_apply`)
- Uses: [characters](characters.md), through `Context.pinda`, `Context.chocomel`: `SaveManager` moves Pinda and resets its state after a load (`source/globals/save_manager.gd`, `fade_back`)
- Uses: [sequences](sequences.md), through `Context.sequence_gate.skip_gate_challenge` and the `Ending` class that `GameStatus.trigger_ending` adds to the level (`source/globals/game_status.gd`)
- Used by: [characters](characters.md), through `Context`, `Constants`, `InputController.movement_vector`, `GameStatus` and `SignalBus` (`git grep -l "InputController.movement_vector" source` lists `chocomel.gd`, `pinda.gd`)
- Used by: [obstacles](obstacles.md), through `SignalBus.pinda_tripping_hazard`, `ToppleManager.toppled_entities`, `WiggleManager.wiggle_entities` (`source/obstacles/reeds.gd`, `source/obstacles/topple_entity_class.gd`, `source/obstacles/bushes.gd`)
- Used by: [ui](ui.md), through `SaveManager.save_game`, `load_game_fade`, `save_exists`, `Settings.settings_defaults`, `InputController.input_mode_changed` (`source/user_interface/menus/pause.gd`, `source/user_interface/menus/main_menu.gd`, `source/user_interface/menus/settings_menu.gd`)
- Used by: [sequences](sequences.md), through `SignalBus.trigger_auto_save` and `SignalBus.credits_next_slide` (`source/sequences/intro.gd`, `source/sequences/credits/credit_slide.gd`)
- Used by: [audio](audio.md), [world](world.md), [fx](fx.md), [utility](utility.md), through `Context` and `GameStatus` (`git grep -l "Context\." source/audio source/levels source/fx source/utility`)

## Must stay true

- The autoload names and paths in `project.godot` match the script names; other code calls them as bare names such as `Context.pinda` (`project.godot`, `[autoload]`).
- On the web the browser owns the window. `Settings.window_mode_apply` and `resolution_apply` do nothing there, and the settings menu hides both rows. Above `Settings.WEB_MAX_3D_PIXELS` (2560x1440) visible pixels, `fit_web_3d_scale` lowers the root viewport's `scaling_3d_scale` so the 3D view stays at about that many pixels. The menus keep the full resolution. It runs at start and on every resize (`source/globals/settings.gd`, `source/user_interface/menus/settings_menu.gd`).
- Nodes in the group `Persist` have a `save_state` function; `SaveManager.save_game` skips ones without it, and `load_game` calls `load_state(node_data)` when present (`source/globals/save_manager.gd`). `GameStatus`, the player and Pinda are in the group (`source/globals/game_status.gd`, `_ready`; `source/entities/player.gd`; `source/entities/player_entities/pinda.tscn`).
- Each save line is JSON with a `node` path; `load_game` resolves it with `get_node`, so a saved node keeps its path (`source/globals/save_manager.gd`, `load_game`).
- Saving is allowed only in `GAMEPLAY`, outside a gate sequence and outside Pinda's `INTERACTION` state (`source/globals/save_manager.gd`, `can_save`).
- Every setting listed in `settings_dict` and `settings_defaults` has both an `<name>_apply` and an `<name>_store` function, because `apply` and `store` call them by name (`source/globals/settings.gd`, `apply`, `store`).
- Values equal to their default are not written to `settings.cfg` (`source/globals/settings.gd`, `save_settings`).
- V-Sync is the Graphics setting `vsync`, on by default as Godot's own default (`project.godot` sets no `display/window/vsync/vsync_mode`). `vsync_apply` sets `DisplayServer.VSYNC_ENABLED` or `VSYNC_DISABLED` when settings load and when the player toggles it; off is kept as `vsync=false` under `[Graphics]` in `user://settings.cfg`, on is not written (`source/globals/settings.gd`, `vsync_apply`, `vsync_store`; `tests/unit_tests_settings.gd`).
- On the web only, `project.godot` sets `display/window/size/mode.web=0` (windowed: the page cannot go full screen without a click, and the canvas follows the browser window), `display/window/stretch/mode.web="canvas_items"` (the 2D and the 3D draw at the canvas size the browser gives, window size times `devicePixelRatio`, and follow a resize; the 1920x1080 base only sets the layout) and `rendering/renderer/rendering_method.web="gl_compatibility"` and `audio/general/default_playback_type.web=0` (Stream, so the bus effects work); the desktop keeps Forward+ and its default playback ([decision](../decisions.md#the-web-build-uses-the-compatibility-renderer-no-threads-and-streamed-sound); `project.godot`, `[rendering]`, `[audio]`).
- `Context` fields are filled by the nodes themselves on ready; the owner of a field sets it, not `Context` (`source/globals/context.gd`, comment above the `@onready` vars; `source/levels/world.gd` sets `Context.level`).
- Gameplay input is read only in `GAMEPLAY` and `INTRO`, and only while `bypass_controls` is false (`source/globals/input_controller.gd`, `_process`).
- Debug hotkeys and `Quit` are active only when the build lacks the `release` feature (`source/globals/input_controller.gd`, `process_gameplay_input`).
- `ToppleManager` and `WiggleManager` call `procedural_topple_anim` and `animate_wiggle` on each registered node every frame, and clear the whole dictionary when one entry is freed (`source/globals/topple_manager.gd`, `source/globals/wiggle_manager.gd`).

## Easy to break

- Renaming or removing an autoload, or changing its order in `project.godot`, breaks every script that names it; Godot reports a parse error on load (`project.godot`, `[autoload]`).
- Adding a setting without its `_apply` or `_store` function crashes at `call("%s_apply")` when settings load or the menu changes it (`source/globals/settings.gd`, `apply`).
- Setting `GameStatus.current_game_state` emits `game_state_changed(new, previous)` before the value changes, so a listener that reads the property sees the old state (`source/globals/game_status.gd`, `current_game_state` setter).
- `ready_for_ending` is true when every entry in `items_status` is `PLACED`; changing `items_status` keys changes when the ending starts (`source/globals/game_status.gd`, `check_ending`).
- Inserting a value in the middle of `Constants.interactable_ids` changes ids stored in `user://savegame_*.save` files and the keys of `Context.interactable_nodes` (`source/globals/constants.gd`; `source/globals/game_status.gd`, `save_state`).
- Leaving `InputController.bypass_controls` true after a load freezes player input; `SaveManager.fade_back` resets it (`source/globals/save_manager.gd`).
- A node that registers in `WiggleManager.wiggle_entities` and is freed without `erase` makes the manager drop all entries, so other wiggling obstacles stop (`source/globals/wiggle_manager.gd`; `source/obstacles/bushes.gd`).
- `Settings` setters that touch `Context.camera` or `current_scene.find_child("Sun")` fail when applied before a level exists (`scripts/test.sh` prints `SCRIPT ERROR` from `source/globals/settings.gd` in `shadow_quality_apply` and on `camera3D`, because the test scene has no level).

## How to check a change

- `scripts/check.sh`: runs the unit tests of `scripts/test.sh`, which cover `source/utility/value_slicer.gd` only (about 5 s after `scripts/import.sh`).
- `tests/unit_tests_pack_loader.tscn` (run by `scripts/test.sh`) serves three fake packs from `127.0.0.1` and checks that `PackLoader` mounts them in order, rejects one with a wrong sha256 and fetches it again.
- `tests/unit_tests_late_pack.tscn` (run by `scripts/test.sh`) holds a fake late pack back and checks that `PackLoader.wait_for` waits until it is mounted, and that `PackLoader.pending` finds nothing to wait for without a loader.
- The boot scene: `scripts/build-web.sh <out>`, serve `<out>` on `127.0.0.1` and open it in a browser: the title with "Loading N of M MB", then the launch logos and the menu.
- `tests/unit_tests_settings.tscn` covers the V-Sync setting only; `scripts/test.sh` does not run it yet. Run it with `godot --headless --path . --quit-after 120 res://tests/unit_tests_settings.tscn` and look for `All unit_tests_vsync() tests successful!` and no `Assertion failed`. It writes `user://settings.cfg` and puts the player's V-Sync choice back.
- By hand with `godot --path .`: the launch logos appear, then the main menu; start a game and move with the mouse and with a gamepad (the cursor icons should switch); open Settings, change volume and resolution, restart and see them kept; pick up an item, pause and save, return to the main menu and press Continue (Pinda walks to Chocomel and the items stay held).

## Decisions

- [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version): the autoload scripts rely on its typed dictionaries and `ConfigFile` API.

## Terms

- **Persist**: the node group whose members are saved and loaded by `SaveManager` (`source/globals/save_manager.gd`).
- **Context**: the registry of live scene nodes, not a game-state store (`source/globals/context.gd`).
- **Input mode**: `MOUSE` or `CONTROLLER`, chosen by the last input event; it decides which vector becomes `movement_vector` (`source/globals/input_controller.gd`).
- **Bypass controls**: the `InputController` flag that stops input processing during load fades (`source/globals/save_manager.gd`, `load_game_fade`).
