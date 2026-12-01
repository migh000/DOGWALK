# Effects and shaders

Visual effects that react to the dogs (footprints, snow trails and puffs, ice trail, the title logo) and the paper-look shaders that most surfaces in the game use.

## Main files

- `source/fx/footstep_fx/footsteps.gd`: `FootstepFX`, a pool of up to 1000 footprint quads in one `MultiMesh`, with ageing and fade-out. `footsteps.tscn` is the scene; `footsteps-chocomel.tres` and `footsteps-pinda.tres` are the per-dog materials.
- `source/fx/snow_fx/snow_interaction.gd`: switches snow particles on while the dog is on snow. `snow_interaction.tscn` bundles it with two trail layers and a `GPUParticles3D`.
- `source/fx/snow_fx/snow_trail.gd`: spawns trail pieces into a `MultiMesh` (up to 10000), with gaps. `snow_particle_process_shader.gdshader` is the particle process shader for the puffs.
- `source/fx/ice_fx/ice_interaction.gd`: draws a fading `Line3D` trail behind a dog on ice. `ice_interaction.tscn` is the scene.
- `source/fx/title.gd`: moves the letter bones of the title logo with the mouse and with button hover.
- `source/shaders/paper-default.gdshader`: the main surface shader (wind, wear, heightmap, displacement). `paper-basic.gdshader` is a simpler variant, `paper-interface.gdshader` is for emote bubbles, `paper-particles.gdshader` for particle and trail materials, `footsteps.gdshader` for footprints.
- `source/shaders/*.gdshaderinc`: shared code (`noise`, `wind`, `params`, `uv_tile_selection`).

## Talks to

- Used by: [characters](characters.md), through the `footstep_fx : FootstepFX` export and `add_footstep(pos, dir)` called from the walk code (`source/entities/player_entities/chocomel.gd`, `source/entities/player_entities/pinda.gd`).
- Used by: [characters](characters.md), through instancing `snow_interaction.tscn` (both dogs), `ice_interaction.tscn` (Pinda) and `footsteps.tscn` (both dogs) (`source/entities/player_entities/chocomel.tscn`, `source/entities/player_entities/pinda.tscn`).
- Used by: [world](world.md), through `res://source/shaders/paper-basic.gdshader` in ground materials (`assets/sets/world/ground_snow.tres`) and `PR-logo.tscn` using `title.gd` (`assets/props/logo/PR-logo.tscn`, `source/levels/world.tscn`).
- Used by: [import-pipeline](import-pipeline.md), through `mat.shader = preload('res://source/shaders/paper-default.gdshader')` for imported materials (`addons/blender_studio_gltf_import/gltf_scene_import_post.gd`).
- Used by: [characters](characters.md) and [world](world.md), through `res://source/shaders/paper-default.gdshader` in the material `.tres` files under `assets/char/`, `assets/lib/`, `assets/props/` (`git grep -l paper-default.gdshader -- assets`).
- Uses: [characters](characters.md), through `entity.terrain_detector.current_terrain_state`, the `terrain_state_changed` signal, `entity.velocity`, `entity.current_animation_state == "Digging"` and `Chocomel` (`source/fx/snow_fx/snow_interaction.gd`, `source/fx/ice_fx/ice_interaction.gd`, `source/entities/player_entities/terrain_detector.gd`).
- Uses: [globals](globals.md), through `Constants.terrain_states` (SNOW, ICE), `Context.player.chocomel_speed` and `Context.camera.camera3D` (`source/fx/snow_fx/snow_interaction.gd`, `source/fx/title.gd`).
- Uses: [globals](globals.md), through `InputController.window_size` for mouse speed in the title (`source/fx/title.gd`).
- Uses: the `lines_and_trails_3d` addon, through `Line3D` points and `rebuild` for the ice trail (`source/fx/ice_fx/ice_interaction.gd`, `addons/lines_and_trails_3d/line_3d.gd`).
- Uses: global shader parameters `chocomel_position` and `pinda_position`, declared in `project.godot` under `[shader_globals]` and set by `RenderingServer.global_shader_parameter_set` in the dog scripts (`project.godot`, `source/entities/player_entities/chocomel.gd`, `source/entities/player_entities/pinda.gd`). The shaders only mention them in comments (`git grep -n chocomel_position source/shaders` finds only commented uses).

## Must stay true

- A footstep is only added when no recent footprint lies within `size / 2` on the ground plane, and the last `N_COLL` (20) footprints are the only ones checked (`source/fx/footstep_fx/footsteps.gd`, `check_intersection`).
- Footprint slots are reused in a ring of `N_MAX` (1000); a footprint lives `life_duration` (12 s) and is then scaled to zero, not freed (`source/fx/footstep_fx/footsteps.gd`, `animate_footsteps`).
- Footprints only appear when the dog's terrain state is `NONE`, in both dogs' `footstep` function (`source/entities/player_entities/chocomel.gd`, `source/entities/player_entities/pinda.gd`).
- Snow effects run only while the dog's terrain state is `SNOW`; the ice trail grows only on `ICE` and drops points older than 2000 ms (`source/fx/snow_fx/snow_interaction.gd`, `update_snow_interaction`; `source/fx/ice_fx/ice_interaction.gd`).
- `SnowInteraction.entity` must have `terrain_detector` and `velocity`; `snow_trail.gd` reads `main_interaction.entity` in `_ready`, so the parent `SnowInteraction` must have `entity` set before the trail node is ready (`source/fx/snow_fx/snow_trail.gd`, `_ready`; `source/entities/player_entities/chocomel.tscn` sets `entity` on each instance).
- Shader include paths are relative (`#include "./noise.gdshaderinc"`), so the `.gdshaderinc` files stay in `source/shaders/` next to the shaders that include them (`source/shaders/paper-default.gdshader`).
- Material files reference shaders by path and uid, so moving or renaming a shader file breaks every material that uses it (`assets/lib/trees/pine_tree.tres`, `ext_resource` line for `paper-default.gdshader`).
- Every shader compiles under both renderers: Forward+ on the desktop and Compatibility in the web build. `scripts/shader-check.sh` checks the Compatibility side (`scripts/shader_check.gd`).
- `paper-default.gdshader` reads the depth texture only through its function `scene_depth`. Under Forward+ it returns the depth (1 at the near plane). Under Compatibility it returns 1 everywhere, so the edge rim (`fake_depth`) is off in the browser: Godot 4.4.1's web renderer fails to compile a paper-default surface that reads the depth texture ("'depth_buffer' : undeclared identifier"), and the surface is then not drawn (`source/shaders/paper-default.gdshader`, `scene_depth`). `scripts/shader-check.sh` does not catch that error, because it does not run the browser's GLSL compiler.

## Easy to break

- Editing `paper-default.gdshader` changes the look of nearly every prop, tree and character at once; a break shows as a changed or missing surface look across the world (`git grep -l paper-default.gdshader -- assets` lists the materials).
- Renaming a `uniform` in a paper shader silently resets that parameter in the `.tres` materials, which still hold `shader_parameter/<old name>`; the surface renders with the default value (inferred: `source/fx/footstep_fx/footsteps-chocomel.tres` holds `shader_parameter/` entries; Godot's handling of unknown ones was not run).
- `snow_particle_process_shader.gdshader` is generated from Godot 4.4.1's `ParticleProcessMaterial`; hand edits are lost if the material is converted again (first line of `source/fx/snow_fx/snow_particle_process_shader.gdshader`).
- `snow_interaction.gd` reads `Context.player.chocomel_speed` for both dogs; a break in `Context.player` shows as an error in `_process` on any scene that instances `SnowInteraction` (`source/fx/snow_fx/snow_interaction.gd`, `process_particles`).
- `title.gd` looks up bones and nodes by name (`letter_D` to `letter_K`, `GEO-logo-letter_*`); renaming them in the logo asset breaks the logo animation (`source/fx/title.gd`, `letter_bone_names`).
- The title uses `Context.camera.camera3D` every physics frame; a scene with `title.gd` and no camera in `Context` errors (`source/fx/title.gd`, `mouse_interaction`).
- The trail and footprint effects allocate fixed pools (`MAX_N`, `N_MAX`); raising them costs per-frame work, since `animate_footsteps` loops over every visible instance in `_process` (`source/fx/footstep_fx/footsteps.gd`).

## How to check a change

- `scripts/check.sh` (about 5 s after `scripts/import.sh`) runs the only unit tests, `tests/unit_tests_value_slicer.tscn`, which covers `source/utility/value_slicer.gd` only. Nothing in this area has a test (`scripts/test.sh` runs only `tests/unit_tests_value_slicer.tscn`).
- By hand in `godot --path .`: start the game, walk both dogs over snow (trail pieces and puffs, puffs while Chocomel digs), over bare ground (footprints that fade after about 12 s), and on ice (a fading light-blue trail behind Pinda).
- For a shader change, look at a tree, a character and the ground in the same view, and at the emote bubbles. For `title.gd`, open the title screen, move the mouse over the letters and hover over buttons.
- `scripts/import.sh` runs a headless import; a shader compile error shows in its output.
- `scripts/shader-check.sh` (a few seconds, needs no import) compiles every `.gdshader` file and every shader inside a `.tres` or `.tscn` under the Compatibility renderer and exits 1 with the file name when one fails. It uses Godot's own shader compiler with the Compatibility rules, not the browser's GLSL compiler, so a look check in the browser is still a person's step.

## Decisions

- [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version): the particle shader is converted from 4.4.1 and the shaders use its built-ins.

## Terms

- **Paper shader**: one of the `paper-*.gdshader` files, which give surfaces the cut-paper look.
- **Interaction**: a scene that reacts to a dog's terrain (`SnowInteraction`, `IceInteraction`).
- **Trail piece**: one quad in a snow trail `MultiMesh`, spawned behind a moving dog.
