# Sequences

Scripted story beats: the intro (snowman and branch), the gate challenge, the ending ceremony and the credits. Also holds the per-clip animation data (`animations/`) that the prop and character animation libraries reference.

## Main files

- `source/sequences/intro.gd`: `Intro`, a state machine (`MENU`, `PEBBLE`, `PICK_UP`, `ATTACH`, `REWARD`, `WAIT`, `GAME`) that walks Pinda, Chocomel, the snowman and the leash through the opening.
- `source/sequences/sequence_gate.gd`: `GateSequence`, the gate challenge (inspect three spots, enter the fence, unlock, open, exit). It lives as a node inside the gate prop.
- `source/sequences/ending.gd`: `Ending`, the ceremony (`CEREMONY`), then it adds the credits.
- `source/sequences/credits/credits.gd`: `Credits`, plays the making-of video and the slides (`PRE`, `SCROLL`, `END`).
- `source/sequences/credits/credit_slide_stack.gd`, `credit_slide.gd`: a `@tool` slide stack that rebuilds slides from `source/sequences/credits/credits.json`.
- `source/sequences/credits/single_credits.gd`, `group_credits.gd`, `text_credits.gd`, `credit_item.gd`: slide layouts.
- `source/sequences/background_elements/background_elements_ui.gd`: `BackgroundElementsUI`, the container for the making-of video, pause and settings backgrounds.
- `animations/<hub|gate|pond|clearing|world>/<clip>/`: one folder per clip with `.gltf`, `.bin`, `.gltf.import` and a committed `.tres` `Animation`.

## Talks to

- Uses: globals, through the `Context` autoload (`Context.pinda`, `Context.chocomel`, `Context.leash`, `Context.camera`, `Context.level`, `Context.interactable_nodes`, `Context.debug`) (`source/sequences/intro.gd`, `source/sequences/sequence_gate.gd`)
- Uses: globals, through `GameStatus.current_game_state`, `GameStatus.placed_item` and `GameStatus.gate_opened` (`source/sequences/intro.gd`, `source/sequences/sequence_gate.gd`)
- Uses: globals, through `SignalBus.trigger_auto_save` (emitted by `Intro.stop`) and `SignalBus.credits_next_slide` (`source/sequences/intro.gd`, `source/sequences/credits/credit_slide.gd`)
- Uses: globals, through `InputController.current_input_mode` to pick mouse or controller prompts (`source/sequences/intro.gd`)
- Uses: characters, through `force_next_character_state`, `queue_next_character_state`, `force_next_animation`, `animation_tree` and `reached_point_of_interest` on Pinda and Chocomel (`source/sequences/intro.gd`, `source/sequences/sequence_gate.gd`)
- Uses: world, through the props `res://assets/props/pinda_camera/PR-pinda_camera.tscn`, `PR-treat.tscn`, `PR-leash_handle.tscn` and the nodes `EndingCamera`, `CameraMagnetZone_branch`, `CameraMagnetZone_leash_point` found by name in the level (`source/sequences/ending.gd`, `source/sequences/intro.gd`)
- Uses: ui, through `Context.menu_ui` (`CreditsDummy`, `main_menu`, `pause_menu`) and `res://assets/videos/credits_making_of.ogv` (`source/sequences/credits/credits.gd`)
- Used by: ui, `MainMenu` creates `Intro` and calls its `start` and `stop`; the credits button instances `credits.tscn` (`source/user_interface/menus/main_menu.gd`)
- Used by: ui, `res://source/user_interface/menus/background_elements_ui.tscn` uses `background_elements_ui.gd` (`source/user_interface/menus/background_elements_ui.tscn`)
- Used by: globals, `GameStatus.trigger_ending` creates `Ending`; `load_state` calls `skip_gate_challenge`; `SaveManager` and `Context` read `Context.sequence_gate` (`source/globals/game_status.gd`, `source/globals/save_manager.gd`, `source/globals/context.gd`)
- Used by: characters, `Pinda` reads `Context.sequence_gate.active_sequence` (`source/entities/player_entities/pinda.gd`)
- Used by: world, the gate prop scene has a `GateSequence` node running `sequence_gate.gd` (`assets/props/fence_gate/PR-fence_gate.tscn`)
- Used by: characters and world, the `*-anim_lib.tres` files under `assets/char/` and `assets/props/` load the clip `.tres` files by `res://animations/...` path (`git grep -l 'res://animations/' -- ':!animations'`)

## Must stay true

- Each sequence registers itself on `Context` in `_ready` (`sequence_intro`, `sequence_gate`, `sequence_ending`, `sequence_credits`) because other areas read those fields (`source/globals/context.gd`, `source/sequences/ending.gd`)
- `Intro.stop` returns the game to `GameStatus.game_states.GAMEPLAY` (unless `LOADING`), hands the leash to the player and frees itself, so Continue can call it without `start` (`source/sequences/intro.gd`, `source/user_interface/menus/main_menu.gd`)
- `Credits.stop` unpauses the tree, sets `MAIN_MENU` state, resets `GameStatus` and reloads the scene (`source/sequences/credits/credits.gd`)
- On the web the making-of video and the credits music (`OUTRO.ogg`) are in the late pack `ending`, fetched after every other pack. While it is still coming, `Credits.start` waits on its first screen: the title, and a line "Loading the credits… N of M MB". The tree is not paused, and the music plays on (after the ending, the `outro` filler clip). Once the pack is mounted, it sets the video and puts `OUTRO.ogg` back on the music's `credits` clip, which the web build's copy had set to the filler (`scripts/web/packs.gd`), and goes on as on desktop. Elsewhere there is no `PackLoader`, and the credits start at once (`source/sequences/credits/credits.gd`, `wait_for_late_pack`, `use_late_pack`; `tests/unit_tests_late_pack.tscn`).
- A loaded save with `gate_opened` skips the gate challenge, and `GateSequence.start` ignores any interaction id that is not `GATE` (`source/globals/game_status.gd`, `source/sequences/sequence_gate.gd`)
- Sequence steps wait on animation names by suffix (`ends_with("attach_rock")`, `"_aha"`, `"bark_turn"`, `"outro"`), so a clip renamed in an anim lib stops the sequence advancing (`source/sequences/intro.gd`, `source/sequences/ending.gd`)
- `Context.debug` flags `skip_intro`, `skip_gate`, `skip_ending`, `skip_credits` each short-circuit the matching sequence (`source/utility/debug_settings.gd`)
- Committed `.tres` animation files are kept as they are on import (`docs/decisions.md`)

## Easy to break

- Connect/disconnect pairs on `animation_finished` and `reached_point_of_interest` are manual. A missed disconnect makes a step fire twice or a later sequence advance early; an extra disconnect logs an error (`source/sequences/sequence_gate.gd`, `source/sequences/intro.gd`)
- `advance_sequence` indexes the keys of `sequence_states` and calls `sequence_init[...]`. Advancing past the last state or onto a state with no entry is a runtime error (`source/sequences/intro.gd`, `source/sequences/ending.gd`)
- Bone names `Pinda-intro`, `Chocomel-intro`, `Pinda`, and the gate bones read by `find_bone` place the characters. Renaming a bone in the glTF puts them at the origin (`source/sequences/intro.gd`, `source/sequences/ending.gd`, `source/sequences/sequence_gate.gd`)
- Level nodes found by `find_child` (`EndingCamera`, `CameraMagnetZone_branch`) return null if renamed, and the sequence fails with a null error at start (`source/sequences/intro.gd`, `source/sequences/ending.gd`)
- Gate spots 2 and 3 are documented as rotated 180 degrees off, and spot 1 sometimes a few degrees (`source/sequences/sequence_gate.gd`, comment `BUG` in `queue_pinda_to_gate_transform`)
- Editing `credits.json` does not change the slides until "Update Credit Slides" is run in the editor, because slides are saved nodes in `credits.tscn` (`source/sequences/credits/credit_slide_stack.gd`, `update_credit_slides`)
- `animations/gate/` holds top-level copies (`ACTN-gate-gate_spot01.tres`, `ACTN-pinda-gate_spot01.tres`) that no anim lib loads; the libs load the nested copies. Editing a top-level copy changes nothing in the game (`git grep -n 'res://animations/gate/' -- assets` lists only nested paths)
- `Credits._process` prints on every frame while scrolling, so the log fills (`source/sequences/credits/credits.gd`, `seq_scroll_process`)

## How to check a change

- `scripts/check.sh`: unit tests and a clean-tree check, about 5 s after `scripts/import.sh`. It covers only `source/utility/value_slicer.gd` (`tests/unit_tests_value_slicer.tscn`); nothing tests this area (`scripts/test.sh` runs only that test).
- For `animations/` changes run `scripts/import.sh`. It fails on more than 6 import errors, and `scripts/check.sh` fails when the import changes a tracked file (`README.md`, "Known output").
- By hand in `godot --path .`: start a new game from the main menu and watch the intro to the point where Chocomel is released; walk Pinda to the gate and run the three inspections through unlocking; set `Context.debug` flags to jump to the ending, then watch the ceremony and the credits through to the return to the menu.

## Decisions

- [Committed material and animation files win over glTF values](../decisions.md#committed-material-and-animation-files-win-over-gltf-values): the `.tres` files in `animations/` are the ones the game uses.
- [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version): sequence scripts target that version.

## Terms

- **Sequence**: a node with a `sequence_states` enum and `sequence_init` / `sequence_process` dictionaries keyed by state, advanced by `advance_sequence`.
- **Pivot**: a `Node3D` placed at a snowman or gate bone pose; the sequence copies its transform to the character each frame (`reset_pinda_transform`).
- **Clip prefixes** in `animations/`: `ACTN` an action, `CINE` a cinematic, `LOOP` a loop, `POSE` a static pose, `SYNC` clips shared between characters (inferred: from folder names)
