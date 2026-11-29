# Review calibration

What the AI review must know about this system that the code does not say. The review reads
this file from the target branch on every run. It is a gate path: a rule lands only through a
merge request a person approves.

Each entry has its reason and the case it came from (a merge request, an override, an
incident). A rule whose code is gone is flagged by the factory's diagnose and removed.

## Trust boundaries

Where untrusted input enters and what is trusted behind it. A security finding must cross one
of these, or show a new one.

- Save files: `user://savegame_<key>.save` is read back as JSON lines and each line's `node` path is resolved with `get_node`; anyone with access to the player's user folder can edit it (`source/globals/save_manager.gd`, `load_game`).
- Settings: `user://settings.cfg` and `user://project_overrides.cfg` are read with `ConfigFile` at start (`source/globals/settings.gd`).
- Import time only: glTF files and `asset_index.json` / `material_index.json` are read by the editor plugin during `godot --import`, never by the game (`addons/blender_studio_gltf_import/blender_studio_gltf_import.gd`). The game has no network code (`git grep -n HTTPRequest -- source` finds nothing).

## Do not report

Patterns the review has flagged that are correct here.

- None yet.

## Always report

Places where a change is riskier than it looks.

- Reordering or removing a value in `Constants.interactable_ids` changes the ids in existing save files (`source/globals/constants.gd`). Case: the readiness docs, `docs/areas/globals.md`.
- A change under `addons/blender_studio_gltf_import/` that writes over committed `.tres` materials or animation libraries goes against `docs/decisions.md`. Case: #1.
