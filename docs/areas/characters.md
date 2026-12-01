# Characters

Chocomel the dog (the player's character) and Pinda the kid (an autonomous character on a leash), their state machines and animation trees, plus the small entities and character assets that sit beside them.

## Main files

- `source/entities/player.tscn`: the root scene that holds Chocomel, Pinda, Camera, Leash and debug settings, and wires their signals to each other.
- `source/entities/player.gd`: `Player`; holds every tuning value (speeds, leash lengths, stamina, mood) as exports, registers itself as `Context.player`, saves and loads Pinda's position.
- `source/entities/player_entities/chocomel.gd`: `Chocomel`; input-driven movement, `character_states` and `animation_states` enums, the queue that couples both.
- `source/entities/player_entities/pinda.gd`: `Pinda`; the autonomous kid, with a larger `character_states` machine, mood and stamina, interaction types and procedural arm and mouth rotation.
- `source/entities/player_entities/leash.gd`: `Leash`; the leash line, its pivot points and the `changed_leash_points` signal.
- `source/entities/player_entities/camera.gd`: the follow camera and its camera magnet zones.
- `source/entities/player_entities/emote_bubble.gd`: Pinda's emote bubbles (also used by `source/entities/snowman.gd`).
- `source/entities/player_entities/terrain_detector.gd`, `touch_detector.gd`, `interest_detector.gd`: ground type (ice, snow, none), touched bodies and points of interest.
- `source/entities/player_entities/chocomel_animation_tree/` and `pinda_animation_tree/`: the `.tres` state machines and blend spaces; `pinda_animation_tree.gd` randomizes the building blend position.
- `source/entities/camera_magnet_zone.gd`, `music_zone_trigger.gd`, `gate.gd`, `snowman.gd`, `carp.gd`: world entities that react to the characters.
- `assets/char/chocomel/` and `assets/char/pinda/`: glTF models, animation libraries (`Chocomel-anim_lib.tres`, `Pinda-anim_lib.tres`), materials and textures.
- `assets/char/birds/`, `assets/char/fish/`, `assets/char/carp/`: bird (`bird.gd`), fish and carp assets.

## Talks to

- Uses: globals, through `Context.pinda`, `Context.chocomel`, `Context.player`, `Context.leash`, `Context.camera` and `Context.interactable_nodes` (`source/entities/player_entities/chocomel.gd`, `_ready`; `source/globals/context.gd`)
- Uses: globals, through `InputController.movement_vector` and `InputController.action_pressed` (`source/entities/player_entities/chocomel.gd`, `update_variables`)
- Uses: globals, through `GameStatus.current_game_state`, `GameStatus.items_status`, `GameStatus.picked_up_item`, `GameStatus.placed_item` and `GameStatus.trigger_ending` (`source/entities/player_entities/pinda.gd`; `source/entities/snowman.gd`)
- Uses: globals, through `Constants.terrain_states` and `Constants.interactable_ids` (`source/entities/player_entities/terrain_detector.gd`; `source/entities/gate.gd`)
- Uses: globals, through the `SignalBus` signals `pinda_tripping_hazard`, `chocomel_entered_camera_magnet_zone` and `chocomel_exited_camera_magnet_zone` (`source/entities/player_entities/pinda.gd`, `set_up_signal_bus`; `source/entities/camera_magnet_zone.gd`; `source/globals/signal_bus.gd`)
- Uses: globals, through the group "Persist", which `SaveManager.save_game` walks and calls `save_state` on (`source/globals/save_manager.gd`, `save_game`; `source/entities/player.gd`, `save_state`; `source/entities/player_entities/pinda.gd`, `save_state`)
- Uses: [utility](utility.md), through `ValueSlicer` exports and `ProceduralAnimator` (`source/entities/player_entities/chocomel.gd`; `source/utility/procedural_animator.gd`, `class_name ProceduralAnimator`; `source/entities/player_entities/pinda.gd`, `create_procedural_animator_node`)
- Uses: [audio](audio.md), through `ChocomelSFX` and the Pinda SFX node exported as `sound_effects`, and `Context.audio_manager.music_manager` (`source/entities/player_entities/chocomel.gd`; `source/entities/music_zone_trigger.gd`, `activate_music_zone`)
- Uses: [fx](fx.md), through `FootstepFX` and the `footstep` functions (`source/entities/player_entities/chocomel.gd`, `footstep`)
- Uses: [obstacles](obstacles.md), through `CollisionEntity` (the base of `Gate`) and `is_physical_object` (`source/obstacles/collision_entity_class.gd`; `source/entities/gate.gd`)
- Used by: [world](world.md), through the bird scenes `res://assets/char/birds/bird_01.tscn` and `bird_02.tscn` (`source/levels/world.tscn`)
- Used by: [world](world.md), through the instanced scenes `res://source/entities/player.tscn`, `camera_magnet_zone.tscn`, `carp.tscn` and `music_zone_trigger.tscn` (`source/levels/world.tscn`)
- Used by: [world](world.md), through `res://source/entities/snowman.gd` on the snowman prop and `gate.gd` on the fence gate prop (`assets/props/snowman/PR-snowman.tscn`; `git grep -ln "gate.gd" -- '*.tscn'` finds `assets/props/fence_gate/PR-fence_gate.tscn`)
- Used by: [audio](audio.md), through `Context.pinda`, `Context.chocomel` and `Context.player` reads in the SFX and music code (`git grep -nE "Context\.(player|chocomel|pinda)\b" -- source/audio`)
- Used by: [sequences](sequences.md), through `Context.pinda`, `Context.chocomel` and `Context.player` reads (`source/sequences/intro.gd`, `source/sequences/ending.gd`, `source/sequences/sequence_gate.gd`)
- Used by: [globals](globals.md), through `Context.player` and `Context.chocomel` reads (`source/globals/save_manager.gd`)
- Used by: [obstacles](obstacles.md), through `Context.pinda` / `Context.chocomel` reads in `shrubs.gd` and `reeds.gd` (`git grep -nE "Context\.(player|chocomel|pinda)\b" -- source/obstacles`)

## Must stay true

- Chocomel, Pinda, Camera and Leash are children of one `Player` scene and talk through the signal connections in `player.tscn` (`source/entities/player.tscn`, `[connection ...]` lines).
- Code sets the camera's field of view through `GameCamera.view_fov` (vertical, as at 16:9), not `camera3D.fov`. In the web build a window narrower than 16:9 gets a wider vertical angle, so the view keeps the 16:9 width and the menu's 3D title is not cut. At 16:9 or wider, and on desktop, `camera3D.fov` is `view_fov` (`source/entities/player_entities/camera.gd`, `fitted_fov`; `source/user_interface/menus/main_menu.gd`, `source/sequences/ending.gd`).
- `Context.pinda`, `Context.chocomel` and `Context.player` are set in each node's `_ready`, so a scene that reads them runs after the player scene is in the tree (`source/entities/player_entities/pinda.gd`, `_ready`; `source/entities/player.gd`, `_ready`).
- A character state changes only when its queued animation state starts playing. `queue_next_character_state` ignores a second queue request, and `force_next_character_state` sets the state at once (`source/entities/player_entities/chocomel.gd`, `set_animation_tree_travel`, `queue_next_character_state`).
- Pinda and Chocomel use the same queue pattern, with different state machine paths: Chocomel reads `parameters/animation states/playback`, Pinda reads `parameters/AnimationStates/playback` (`source/entities/player_entities/pinda.gd`, `set_animation_tree_travel`).
- The state names in the `animation_state_names` dictionaries match the node names inside the `.tres` state machines, since `tree_playback.travel` takes the name (`source/entities/player_entities/chocomel.gd`, `animation_state_names`; `source/entities/player_entities/chocomel_animation_tree/chocomel_animtree_states.tres`).
- `Player.save_state` stores only Pinda's position, and `load_state` puts both characters at that position and calls `leash.reset` (`source/entities/player.gd`, `load_state`).
- Terrain is read from the collider's groups `TerrainIce` and `TerrainSnow` below the character (`source/entities/player_entities/terrain_detector.gd`, `_process`).
- Tuning values live as exports on `Player`, not as constants in the character scripts (`source/entities/player.gd`).

## Easy to break

- Renaming an enum value or state name in `chocomel.gd` or `pinda.gd` without the matching `.tres` node: the animation tree stays on the old state and the character keeps its pose (inferred: `travel` to an unknown node is the Godot behavior; no test covers it).
- Changing the order of enum values in `character_states`: `Pinda.save_state` stores `current_character_state` as an integer, so an old save loads into a different state (`source/entities/player_entities/pinda.gd`, `save_state`).
- Renaming a signal or handler without updating `player.tscn`: the connection is dropped on load and the characters stop reacting to each other, with an error in the log (`source/entities/player.tscn`, `[connection ...]` lines).
- Renaming an animation in a glTF model: the `Chocomel-anim_lib` and `Pinda-anim_lib` names are referenced from the trees and scenes by string, for example `Chocomel-anim_lib/ACTN-chocomel-bark` (`source/entities/player_entities/chocomel.tscn`).
- Re-importing a model and overwriting the committed `.tres` materials in `assets/char/` changes how the characters look (`docs/decisions.md`, "Committed material and animation files win over glTF values").
- Moving `terrain_detector` away from a ray that points down: the terrain stays `NONE` and the walking speed, slipping and footsteps for snow and ice are not applied (`source/entities/player_entities/terrain_detector.gd`, `is_colliding`).
- Editing `pinda.gd` is risky because of its size: one file holds states, movement, mood, stamina and animation parameters in the long `character_state_updates` function (`source/entities/player_entities/pinda.gd`, `character_state_updates`).
- Changing `Constants.interactable_ids` entries: the characters, the gate and the snowman register under them in `Context.interactable_nodes` and look each other up (`source/entities/gate.gd`, `_ready`; `source/entities/snowman.gd`).
- Renaming or moving `assets/char/birds/bird_01.tscn` or `bird_02.tscn` breaks the bird instances in the world level, which loads them by `res://` path (`source/levels/world.tscn`).

## How to check a change

- `scripts/import.sh`: imports the assets (fails on more than 6 import errors); run it once in a fresh copy and after a change in `assets/char/`.
- `scripts/check.sh`: about 5 s after the import; runs `tests/unit_tests_value_slicer.tscn`, which covers only `source/utility/value_slicer.gd`, and fails when the import changed a tracked file. No test covers `source/entities/` or `assets/char/` (`scripts/test.sh` runs only `tests/unit_tests_value_slicer.tscn`).
- By hand, `godot --path .`: start a new game in the main scene and walk Chocomel around. Check that Pinda follows, the leash draws, Chocomel's idle, moving, pulling and pushing animations play, and the camera follows. Walk onto snow and ice, trip over a shrub or reed, dig and bark, and look for Pinda's falling, crying and getting-up states. For a state change, open `source/levels/animation_testing.tscn`, which instances the player (`source/levels/animation_testing.tscn`).
- Watch the output log for "WARNING! The character state was already forced previously" (`source/entities/player_entities/chocomel.gd`, `queue_next_character_state`).

## Decisions

- [Committed material and animation files win over glTF values](../decisions.md#committed-material-and-animation-files-win-over-gltf-values)
- [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version)

## Terms

- **Character state**: the gameplay state of Chocomel or Pinda (`character_states` enum in each script); it drives the logic.
- **Animation state**: a node of the character's `AnimationTree` state machine (`animation_states` enum plus the name in `animation_state_names`); it drives the pose.
- **Queued state**: the pair of character state and animation state waiting for the animation tree to reach the animation state before the character state switches.
- **Mood / stamina**: Pinda's two meters. Mood falls by yanking, falling and being out of reach. Stamina falls when pulled or pushed and gates falling over (`source/entities/player.gd`, the "Mood Values" and "Pinda Stamina" export groups).
- **Slicer**: a `ValueSlicer` that turns a continuous value (rotation, speed) into discrete slices used as animation blend positions (`source/utility/value_slicer.gd`).
- **Point of interest**: a place or object Pinda walks to on their own, detected through `interest_detector.gd` (`spotted_point_of_interest` in `pinda.gd`).
- **Magnet zone**: a `CameraMagnetZone` that pulls the camera toward an interest point while Chocomel is inside.
