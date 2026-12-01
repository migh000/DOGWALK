# Import pipeline

The editor plugin and scripts that turn Blender Studio glTF exports into Godot scenes, materials, animation libraries and collision. The two JSON indexes map Blender asset ids to files in the project.

## Main files

- `addons/blender_studio_gltf_import/plugin.cfg`: registers the plugin; it is enabled in `project.godot` under `[editor_plugins]`.
- `addons/blender_studio_gltf_import/blender_studio_gltf_import.gd`: `EditorPlugin`. Before a glTF reimports, `import_preparation` writes the `.gltf.import` settings: external material paths (`mark_materials_export`), animation save paths (`mark_animation_export`) and the root node type (`config_root_type`).
- `addons/blender_studio_gltf_import/gltf_scene_import_post.gd`: `EditorScenePostImportPlugin`. After import it copies glTF material values into the committed `.tres` materials (`process_materials`, `update_material`) and registers and thins animations (`register_and_optimize_animations`, `optimize_animation`).
- `addons/blender_studio_gltf_import/gltf_import_script.gd`: the default scene import script (`[importer_defaults]` in `project.godot`). It builds collision from `collision_info`, sets shadows from `visibility_info`, instances assets named by `instance_asset_id`, writes the sibling `.tscn`, and adds `HLP-leash_point` nodes to the `LeashPivots` group.
- `tools/batch_reimport.gd`, `tools/batch_rename_imports.gd`, `tools/script_tools.tscn`: editor-only buttons on a `ScriptTools` node. They reimport every glTF (or one folder) and rename the glTF child of each scene root to `<name>-IMPORT`.
- `asset_index.json`: asset id to `name` and `filepath` (a `.gltf`).
- `scripts/web/make-copy.sh [DEST]` with `scripts/web/profile.json`: makes the web build's throwaway copy of the tracked files outside the checkout. In the copy only, it downscales every PNG and JPG under `assets/` and `animations/` that is imported as a plain 2D texture (`importer="texture"`; the 3D colour LUT `assets/textures/lut_world_01.png`, 33 slices, is kept whole, #43) to at most 512 px a side (`texture_max_size`, Godot's `Image`; the owner's choice on #24), re-codes `assets/music/*.ogg` as Vorbis at 32 kHz, quality 1 (ffmpeg), and removes the files matching `drop_globs`. That list is empty: the credits need their video, so it stays and goes to the last pack (#24); the credits script loads it when the credits start (#25). It prints the asset size of `assets/` and `animations/` in both, and fails when the copy is over half the checkout's or the checkout changed. The `.import` files are copied as they are, so an import of the copy uses the same settings (`scripts/web/make-copy.sh`).
- `material_index.json`: material asset id to `name` and `filepath` (the `.tres` path without extension).

## Talks to

- Uses: world, characters and sequences, through the `.gltf`, `.gltf.import`, `.tscn` and `.tres` files under `res://assets/` and `res://animations/` that it reads and writes (`addons/blender_studio_gltf_import/gltf_scene_import_post.gd`, `get_extracted_material`; `asset_index.json` paths start with `assets/`).
- Uses: fx, through `res://source/shaders/paper-default.gdshader`, the shader given to a `ShaderMaterial` that has none (`addons/blender_studio_gltf_import/gltf_scene_import_post.gd`, `update_material`).
- Used by: characters, through the `LeashPivots` group that `source/entities/player_entities/leash.gd` reads with `get_nodes_in_group` (`addons/blender_studio_gltf_import/gltf_import_script.gd`, `process_leash_collision_points`).
- Used by: every area that holds imported scenes, through `res://` paths in the indexes and the `-anim_lib.tres` libraries (`addons/blender_studio_gltf_import/gltf_scene_import_post.gd`, `register_and_optimize_animations`).
- Used by: CI, through the import cache key that hashes `asset_index.json` and `material_index.json` (`.github/workflows/ci.yml`).
- Used by: `scripts/import.sh`, through `godot --headless --import`, which runs the plugin on every glTF (`scripts/import.sh`).
- Used by: no runtime code. `git grep -n "asset_index\|material_index" -- '*.gd'` finds only files under `addons/blender_studio_gltf_import/`.

## Must stay true

- A `ShaderMaterial` that already has a shader is left as it is on import, unless `UPDATE_EXISTING_MATERIALS` is true (`addons/blender_studio_gltf_import/gltf_scene_import_post.gd`, `update_material`).
- `UPDATE_EXISTING_MATERIALS` is `false` in the committed file (`addons/blender_studio_gltf_import/gltf_scene_import_post.gd`).
- An animation already in a library is never replaced by the glTF one (`addons/blender_studio_gltf_import/gltf_scene_import_post.gd`, `register_and_optimize_animations`).
- Materials named `DUMMY-*` are skipped (`addons/blender_studio_gltf_import/gltf_scene_import_post.gd`, `process_materials`).
- Every `asset_id` a glTF material carries has an entry in `material_index.json`, or the import logs `Did not find material` (`addons/blender_studio_gltf_import/blender_studio_gltf_import.gd`, `mark_materials_export`).
- Every `instance_asset_id` in a glTF has an entry in `asset_index.json`, or the import logs `Could not find asset info` (`addons/blender_studio_gltf_import/gltf_import_script.gd`, `process_instancing_node`).
- The `asset_type` in a glTF scene decides the path: `ASSET` and `CHARACTER` get materials, collision and instancing; `ANIMATION` gets animation libraries (`addons/blender_studio_gltf_import/blender_studio_gltf_import.gd`, `import_config_setup`).
- The plugin stays listed in `[editor_plugins]` and the scene import script stays in `[importer_defaults]` (`project.godot`).
- The imported scene root is renamed `<name>-IMPORT` by `gltf_import_script.gd`, and `tools/batch_rename_imports.gd` skips roots that already end with it (`tools/batch_rename_imports.gd`, `rename_file`).

## Easy to break

- Turning on `UPDATE_EXISTING_MATERIALS` overwrites hand-set shader parameters in every committed `.tres` on the next import. It shows as a large `git diff` in `assets/**/*.tres`, and `scripts/check.sh` fails (`scripts/check.sh`, `git diff --quiet`).
- Editing a glTF `extras` key name (`asset_type`, `collision_info`, `visibility_info`, `instance_asset_id`, `ref_asset_id`, `asset_id`) without changing the plugin. Collision, instances or materials silently stop appearing in the scene (`addons/blender_studio_gltf_import/gltf_import_script.gd`, `process_collision_nodes`).
- Renaming or moving a `.gltf` without updating `asset_index.json`. Instances show up missing and the import log prints `Could not find asset info` (`addons/blender_studio_gltf_import/gltf_import_script.gd`, `process_instancing_node`).
- Renaming a `HLP-leash_point` node. The leash finds no pivots (`source/entities/player_entities/leash.gd`, `get_nodes_in_group`).
- A new import error. `scripts/import.sh` allows 6 known errors on the second run and fails above that (`scripts/import.sh`, `KNOWN_ERRORS`).
- A first import of a fresh copy prints about 1450 errors because scenes load before their models; only the second run counts (`scripts/import.sh`, header comment).
- A plugin change that makes an import rewrite a tracked file. `scripts/check.sh` fails on any tracked change after import (`scripts/check.sh`).
- "Batch Reimport All" reimports every glTF in one `reimport_files` call, which runs the plugin on each and can rewrite tracked files (`tools/batch_reimport.gd`, `batch_reimport`).

## How to check a change

- `scripts/import.sh`: imports every asset headless, twice, and fails above 6 errors on the second run. This runs the plugin on every glTF.
- `scripts/check.sh`: runs the unit tests, then fails if the import changed a tracked file. About 5 s after `scripts/import.sh`.
- `tests/unit_tests_value_slicer.tscn` is the only unit test and covers `source/utility/value_slicer.gd`. No test covers this area (`scripts/test.sh` runs only `tests/unit_tests_value_slicer.tscn`).
- By hand: open `godot --path .` and run "Batch Reimport Custom" on the `ScriptTools` node in `tools/script_tools.tscn` with `CUSTOM_PATH` set to one asset folder. Then open one `.tscn` there (for example under `res://assets/props/`) and check collision shapes, instanced child assets and materials. Run `git diff` for unwanted `.tres` changes.

## Decisions

- Committed materials and animations win over glTF values: hand edits survive reimport. [Committed material and animation files win over glTF values](../decisions.md#committed-material-and-animation-files-win-over-gltf-values)
- The engine is Godot 4.4.1: the plugin uses editor APIs of that version. [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version)

## Terms

- **asset index**: `asset_index.json`, the map from Blender asset id to glTF file.
- **material index**: `material_index.json`, the map from Blender material id to the committed `.tres` file.
- **extras**: custom properties that Blender writes into the glTF; the plugin reads them as scene or node meta.
- **anim lib**: the `<name>-anim_lib.tres` `AnimationLibrary` next to a character, filled from `ANIMATION` glTF files.
