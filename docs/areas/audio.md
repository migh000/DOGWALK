# Audio and music

Plays the adaptive music (clip switching by game state, layered gameplay stems by zone and movement), the 3D sound effects, and the UI sounds, and owns the bus layout helpers (pause filter, music fade).

## Main files

- `source/audio/audio_manager.gd`: `AudioManager`, the top-level node. Holds the `BUS` enum, the credits-time SFX mute, the pause low-pass filter and the music volume fade.
- `source/audio/audio_manager.tscn`: instances `MusicManager` and `UISoundManager`; `SFXManager` is not in it.
- `source/audio/music_manager.gd`: `MusicManager`, an `AudioStreamPlayer` over an interactive stream with clips INTRO, GAMEPLAY, OUTRO, CREDITS. Switches clip on `GameStatus.game_state_changed`.
- `music_state_gameplay.tscn` (repo root) and `source/audio/music/music_state_gameplay.gd`: `MusicStateGameplay`. Turns zone and movement state into per-layer volumes on the synchronized stream `source/audio/music/gameplay_synchronized_streams.tres`.
- `source/audio/music/gameplay_music_setting.gd` and `source/audio/music/music_setting_*.tres`: `GameplayMusicSetting`, one layer on/off table per zone or movement state.
- `source/audio/sfx_manager.gd`: `SFXManager`, plays pooled 3D sounds (bush, topple, untopple) and holds the four item hint players.
- `source/audio/sfx/world/object_pool.gd`: `ObjectPool`, instances and shrinks the pooled players.
- `source/audio/sfx/chocomel/chocomel_sfx.gd`, `source/audio/sfx/pinda/pinda_sfx.gd`: per-character sound nodes. `source/audio/sfx/ui/emote_sounds.gd`: emote sounds.
- `source/audio/ui_sound_manager.gd`: `UISoundManager`, wires hover, focus, press and slider sounds onto every `Control` under a node.
- `default_bus_layout.tres`: the buses Master, Music, Ambience, SFX, UI and their effects.
- Audio streams live in `assets/music/` and `assets/sfx/`, imported by the engine.

## Talks to

- Uses: [globals](globals.md), through `GameStatus.game_state_changed` (`source/audio/music_manager.gd`, `update_music_state`; `source/audio/audio_manager.gd`, `update_audio_state`).
- Uses: [globals](globals.md), through `Context.audio_manager`, `Context.music_manager`, `Context.sfx_manager`, which the managers set in `_ready` (`source/audio/audio_manager.gd`, `source/audio/sfx_manager.gd`, `source/globals/context.gd`).
- Uses: [characters](characters.md), through `Context.chocomel` and `Context.pinda` state (velocity, `sitting_time`, `running_time`, `current_character_state`, `terrain_detector`, `started_petting_loops`) read by `MusicStateGameplay` (`source/audio/music/music_state_gameplay.gd`, `update_movement_state`, `setup`).
- Used by: [globals](globals.md), through `AudioManager.BUS` and `AudioServer` bus calls for the volume sliders and the music filters (`source/globals/settings.gd`).
- Used by: [characters](characters.md), through `MusicZoneTrigger.activate_music_zone`, which calls `gameplay_state.switch_music_zone` or `set_sync_stream_configuration` (`source/entities/music_zone_trigger.gd`). `ChocomelSFX` and `PindaSFX` are nodes in the character scenes (`source/entities/player_entities/chocomel.tscn`, `source/entities/player_entities/pinda.tscn`). `EmoteSounds.play_emote` is called by the emote bubble (`source/entities/player_entities/emote_bubble.gd`).
- Used by: [obstacles](obstacles.md), through `SFXManager.play_sound_at_position` with `SFXManager.SOUND` (`source/obstacles/bushes.gd`, `source/obstacles/topple_entity_class.gd`).
- Used by: [world](world.md), through the `SFXManager` node and the hint sounds in the level scene (`source/levels/world.tscn`). `game.tscn` instances `AudioManager` (`game.tscn`).
- Used by: [ui](ui.md), through `set_lowpass_filter` and `ui_sound_manager.connect_ui_sounds_in` (`source/user_interface/menus/pause.gd`, `source/user_interface/menus/main_menu.gd`).

## Must stay true

- The order of `MusicStateGameplay.SYNC_STREAMS` matches the stream order in `gameplay_synchronized_streams.tres` (`source/audio/music/music_state_gameplay.gd`, comment on `SYNC_STREAMS`) (inferred: no test checks it).
- The order of `MusicManager.MUSIC_CLIPS` (INTRO, GAMEPLAY, OUTRO, CREDITS) matches the clip indices of the interactive stream, because `switch_to_clip` takes the enum value (`source/audio/music_manager.gd`, `start_music_transition_to`; `source/audio/music/music_manager_stream_player.tres`).
- The `AudioManager.BUS` order matches the bus order in `default_bus_layout.tres`, because code addresses buses by index (`source/audio/audio_manager.gd`, `BUS`; `default_bus_layout.tres`).
- Effect indices are fixed: Music bus 0 low-pass, 1 amplify, 2 high-pass; UI bus 1 panner. Code uses the numbers directly (`source/audio/audio_manager.gd`, `LOW_PASS_EFFECT_IDX`, `AMP_EFFECT_IDX`; `source/globals/settings.gd`; `source/audio/ui_sound_manager.gd`, `panner_effect`; `default_bus_layout.tres`, bus 4 effect 1 is the panner).
- `MusicManager.gameplay_state` is set in the scene, or `_ready` asserts (`source/audio/music_manager.gd`, `_ready`; `source/audio/music_manager.tscn`).
- The SFX bus is muted while the game state is CREDITS and unmuted when it leaves (`source/audio/audio_manager.gd`, `update_audio_state`).
- `Context.sfx_manager` exists only once the level scene is loaded, since `SFXManager` lives in `source/levels/world.tscn` and not in `audio_manager.tscn` (`source/audio/audio_manager.tscn`; `source/audio/sfx_manager.gd`, `_ready`).

## Easy to break

- Adding or reordering a `SYNC_STREAMS` entry without updating the `.tres` stream list and every `music_setting_*.tres` gives wrong layers or silence. The `configuration` tables in the settings carry integer keys, and the RUN setting has 10 of the 14 keys (`source/audio/music/music_setting_RUN.tres`, `source/audio/music/gameplay_music_setting.gd`).
- Renaming a bus or moving an effect slot breaks the pause filter and the settings toggles; a bad index raises an engine error at runtime (`source/audio/audio_manager.gd`, `set_lowpass_filter`; `source/globals/settings.gd`).
- `MusicManager.start_music_transition_to` ignores calls while a transition runs, so a state change during a transition can leave the old clip playing (`source/audio/music_manager.gd`, `is_music_transitioning`).
- `MusicStateGameplay.update` only runs when `should_update` and `setup_complete` are set; `setup` runs on the GAMEPLAY state, so a changed state flow can leave the layers silent (`source/audio/music/music_state_gameplay.gd`, `_process`; `source/audio/music_manager.gd`, `update_music_state`).
- `SFXManager` and the character code reach `Context.audio_manager.sfx_manager` and `Context.sfx_manager`; calling them before the level loads hits null (`source/obstacles/topple_entity_class.gd`; `source/audio/sfx_manager.gd`).
- The pools return `null` at `max_num_items`, and the sound is dropped without an error (`source/audio/sfx/world/object_pool.gd`, `get_item`; `source/audio/sfx_manager.gd`, `play_sound_at_position`).
- `ChocomelSFX` writes `Context.music_manager.volume_db` for the outro and credits fades, so it competes with `MusicManager` fades (`source/audio/sfx/chocomel/chocomel_sfx.gd`, `stop_outro_music`, `fade_in_credits_music`).
- Moving `music_state_gameplay.tscn` out of the repo root needs the path in `source/audio/music_manager.tscn` updated, or the manager fails to load (`source/audio/music_manager.tscn`).

## How to check a change

- `scripts/check.sh` (about 5 s after `scripts/import.sh`) runs the only unit tests, `tests/unit_tests_value_slicer.tscn`, which cover `source/utility/value_slicer.gd` only. Nothing in `tests/` covers audio (`ls tests/`: the value slicer and the V-Sync setting tests).
- `scripts/import.sh` for a changed audio file under `assets/music/` or `assets/sfx/`; `scripts/check.sh` fails when an import changes a tracked file.
- By hand in `godot --path .`, with sound on:
  - Main menu to intro to gameplay: the music clip changes without a gap.
  - Walk, run, sprint, sit, pet: layers fade in and out. Enter the pond (ice) and the fence and forest triggers: the zone layers change.
  - Open the pause menu: music goes low-passed; closing it restores it. Hover and press buttons: UI sounds play.
  - Topple an obstacle and walk through a bush: the 3D sounds play. Reach the credits: SFX are muted.

## Decisions

- [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version): the audio code and its imported streams are built with it.

## Terms

- **Clip**: one top-level track of the interactive music stream (INTRO, GAMEPLAY, OUTRO, CREDITS).
- **Layer / sync stream**: one stem of the gameplay clip inside the synchronized stream, faded by volume (`SYNC_STREAMS`).
- **Music zone**: a map region (`MUSIC_ZONE`) whose setting picks the layers.
- **Movement state**: a player-driven state (`MOVEMENT_STATE`) whose setting picks the layers.
- **Music setting**: a `GameplayMusicSetting` resource, a table of layer to on/off.
