# User interface and menus

The 2D and 3D screens the player sees outside the world: launch logos, main menu, pause menu, settings menu, cursors, the loading transition and the debug overlay.

## Main files

- `source/user_interface/menus/menu_ui.tscn`, `source/user_interface/menus/menu_ui.gd`: `MenuUI`, a `SubViewportContainer` that holds the main menu and pause menu and registers itself as `Context.menu_ui`.
- `source/user_interface/menus/main_menu.gd`: main menu states (`MAIN`, `SETTINGS`), new game / continue / settings / quit buttons, the fade into gameplay.
- `source/user_interface/menus/pause.gd`: pause menu, toggled by the `Pause` input action; save, load, back to main menu, quit.
- `source/user_interface/menus/settings_menu.gd`: tabbed settings screen shared by the main and pause menus. The Graphics tab has Window, Resolution, Shadow Quality, Depth of Field, Anti-Aliasing and V-Sync (`source/user_interface/menus/settings_menu.tscn`, `VBoxContainerGraphicsSettings`). In the web build Window and Resolution are hidden, and focus starts on Shadow Quality: the browser owns the window ([globals](globals.md), "Must stay true"; `settings_menu.gd`, `_ready`).
- `source/user_interface/menus/menu_theme.tres`: theme used by the menus and by the credits scenes.
- `source/user_interface/menus/label.gd`, `source/user_interface/menus/support_button.gd`: scaled `Label`, and the Blender Studio support button.
- `source/user_interface/launch_logos.gd`, `source/user_interface/launch_logos.tscn`: startup logo animation.
- `source/user_interface/transition_screen.gd`, `source/user_interface/transition_screen.tscn`: fade and loading bar used while loading a save.
- `source/user_interface/mouse_cursor.gd`, `source/user_interface/mouse_cursor.tscn`: 2D cursor that follows Chocomel on screen and shows the mouse movement vector.
- `source/user_interface/debug_ui.gd`, `source/user_interface/old_mouse_cursor.tscn`: FPS, stamina and mood overlay (the scene is named `old_mouse_cursor` and carries the `DebugUI` node).
- `source/user_interface/cursor.gd`: 3D cursor script; no scene references it (`git grep -n "user_interface/cursor.gd" -- '*.tscn'` finds nothing).

## Talks to

- Uses: [globals](globals.md), through the `InputController` fields `current_input_mode`, `mouse_vector`, `movement_vector_mouse` and signal `input_mode_changed` (`source/user_interface/mouse_cursor.gd`, `source/user_interface/menus/settings_menu.gd`)
- Uses: [globals](globals.md), through `GameStatus.current_game_state`, `GameStatus.debug_ui` and signal `game_state_changed` (`source/user_interface/menus/main_menu.gd`, `source/user_interface/mouse_cursor.gd`, `source/user_interface/debug_ui.gd`)
- Uses: [globals](globals.md), through `Settings.apply`, `Settings.reset_settings`, `Settings.settings_defaults`, `Settings.settings_dict` and `Settings.config` (`source/user_interface/menus/settings_menu.gd`)
- Uses: [globals](globals.md), through `SaveManager.save_game`, `load_game`, `load_game_fade`, `save_exists`, `can_save` and `transition_screen` (`source/user_interface/menus/main_menu.gd`, `source/user_interface/menus/pause.gd`)
- Uses: [globals](globals.md), through the `Context` fields `menu_ui`, `background_elements_ui`, `camera`, `chocomel`, `pinda`, `level` and `debug` (`source/user_interface/launch_logos.gd`, `source/user_interface/menus/main_menu.gd`, `source/user_interface/debug_ui.gd`)
- Uses: [audio](audio.md), through `Context.audio_manager.ui_sound_manager.connect_ui_sounds_in` and `Context.audio_manager.set_lowpass_filter` (`source/user_interface/menus/pause.gd`, `source/audio/ui_sound_manager.gd`, `source/audio/audio_manager.gd`)
- Uses: [sequences](sequences.md), through `Intro` (`source/sequences/intro.gd`, `start`/`stop`), `res://source/sequences/credits/credits.tscn` and `BackgroundElementsUI` (`source/user_interface/menus/main_menu.gd`)
- Uses: [world](world.md), through the `MenuCamera` node in the level, which sets the camera pose for the main menu, and the `PR-logo` node it animates (`source/user_interface/menus/main_menu.gd`, `source/levels/world.tscn`)
- Used by: [globals](globals.md), through `res://source/user_interface/launch_logos.tscn` (`source/globals/launch.gd`), `res://source/user_interface/transition_screen.tscn` (`source/globals/save_manager.gd`) and `res://source/user_interface/menus/menu_theme.tres` (`source/globals/settings.gd`)
- Used by: [world](world.md), through `game.tscn` (instances `menu_ui.tscn`, `mouse_cursor.tscn`, `background_elements_ui.tscn`, `old_mouse_cursor.tscn`) and the level scenes that instance `old_mouse_cursor.tscn`, `main_menu.tscn` and `pause.tscn` (`game.tscn`, `source/levels/clearing.tscn`)
- Used by: [sequences](sequences.md), through `Context.menu_ui.main_menu`, `Context.menu_ui.pause_menu`, `menu_theme.tres`, `label.gd` and `support_button.tscn` (`source/sequences/credits/credits.gd`, `source/sequences/credits/credits.tscn`, `source/sequences/ending.gd`)

## Must stay true

- `MenuUI._ready` sets `Context.menu_ui`; menu and sequence code reads it as `Context.menu_ui.main_menu` and `Context.menu_ui.pause_menu` (`source/user_interface/menus/menu_ui.gd`, `source/sequences/credits/credits.gd`).
- Every setting key in `settings_sync` and `settings_nodes` exists in `Settings.settings_defaults`, because `sync_settings` calls `settings_sync[param]` for each default and config key (`source/user_interface/menus/settings_menu.gd`, `sync_settings`).
- Settings changes go through `Settings.apply(name, value, !silent_sync)`; `silent_sync` stops syncing the widgets from being stored as user choices (`source/user_interface/menus/settings_menu.gd`).
- A settings menu sets `parent_menu` to the menu that opened it, and `exit_settings` needs `parent_menu.state`, `menu_states.MAIN` and `settings_button` (`source/user_interface/menus/main_menu.gd`, `source/user_interface/menus/pause.gd`, `exit_settings` in `settings_menu.gd`).
- The pause menu ignores the `Pause` action while the game state is `MAIN_MENU` or `LOADING` (`source/user_interface/menus/pause.gd`, `_input`).
- Pausing sets `get_tree().paused`; unpausing clears it and restores the captured mouse mode (`source/user_interface/menus/pause.gd`, `pause`, `unpause`).
- The main menu returns to `GAME_STATE` `MAIN_MENU` and calls `GameStatus.init_state` and `reset_state` in `enter_main_menu`; the pause menu's "main menu" button reloads the scene first (`source/user_interface/menus/main_menu.gd`, `source/user_interface/menus/pause.gd`).
- `TransitionScreen` emits `screen_covered` after the fade in and `transition_done` then frees itself after the fade out; `SaveManager` depends on `screen_covered` and `resume` (`source/user_interface/transition_screen.gd`, `source/globals/save_manager.gd`).

## Easy to break

- Renaming a node that code finds by name (`SettingsDummy`, `CreditsDummy`, `TabContainer`, `TabButtonLeft`, `TabButtonRight`, `BackButton`, `ResetButton`, `LoadingBar`, `PR-logo`, `MenuCamera`) breaks the menu with a null-reference error when the menu opens (`source/user_interface/menus/main_menu.gd`, `source/user_interface/menus/settings_menu.gd`, `source/user_interface/transition_screen.gd`; `find_child` calls).
- Adding a setting to `Settings` without adding it to `settings_sync` and `settings_nodes` crashes the settings menu on open (a missing key in `sync_settings`) (`source/user_interface/menus/settings_menu.gd`).
- `debug_ui.gd` reads `Context.interactable_nodes[PINDA]` every frame; a level without Pinda crashes the overlay (`source/user_interface/debug_ui.gd`, `_process`).
- `mouse_cursor.gd` reads `Context.chocomel` and `Context.camera` every frame; a scene without them logs null errors every frame (`source/user_interface/mouse_cursor.gd`, `align_cursor_with_chocomel`).
- Quit from the pause menu saves only in state `GAMEPLAY`, and waits for the save sound before quitting (`source/user_interface/menus/pause.gd`, `_on_quit_button_pressed`).
- The pause menu's unpause keeps the audio low-pass filter on while Pinda is stuck in snow (`source/user_interface/menus/pause.gd`, `unpause`).
- The support button switches the window to `WINDOWED` after opening the browser; removing that call hides the browser tab behind a fullscreen game (`source/user_interface/menus/support_button.gd`).
- `settings_menu.gd` and `pause.gd` connect UI sounds with `connect_ui_sounds_in` on each new settings instance; a menu without this call is silent (`source/user_interface/menus/pause.gd`, `source/user_interface/menus/main_menu.gd`).
- Menu scaling assumes a 3840x2160 design size for `MenuUI` and 1080 for the cursor and loading bar (`source/user_interface/menus/menu_ui.gd`, `source/user_interface/transition_screen.gd`, `source/user_interface/mouse_cursor.gd`).

## How to check a change

- `scripts/check.sh` (about 5 s after `scripts/import.sh`) runs the unit tests of `scripts/test.sh`, `tests/unit_tests_value_slicer.tscn`, which cover `source/utility/value_slicer.gd` only. No test covers this area's scenes; `tests/unit_tests_settings.tscn` checks the V-Sync setting in `Settings` (see [globals](globals.md)).
- By hand in `godot --path .`: the launch logos play, then the main menu shows. Check Continue (disabled without a save), New Game, Settings (every tab, Reset, Back, tab switching with keyboard and gamepad), and Quit.
- In gameplay, press the `Pause` action. Check Continue, Save, Load, Settings, Main Menu and Save & Quit, and check the mouse cursor and the debug overlay (the `GameStatus.debug_ui` toggle in `source/globals/input_controller.gd`).
- Scene (`.tscn`) edits need `scripts/import.sh` first, which fails on more than 6 import errors (`README.md`).

## Decisions

- [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version)

## Terms

- **Menu state**: `menu_states` enum (`MAIN` or `SETTINGS`) on the main and pause menus; it decides whether the settings menu is open (`source/user_interface/menus/main_menu.gd`).
- **Dummy**: a placeholder `Control` in the menu scene (`SettingsDummy`, `CreditsDummy`) that holds or hides a sub-screen (`source/user_interface/menus/main_menu.gd`).
- **Silent sync**: copying stored settings into the widgets without writing them back (`source/user_interface/menus/settings_menu.gd`).
