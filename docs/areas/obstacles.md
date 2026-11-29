# Obstacles

Scripts for the solid, trippable and reactive objects in a level: trees, rocks, walls, bushes that wiggle, grass and reeds that topple, snow patches. The scripts are attached to library scenes in `assets/lib/` and `assets/sets/`. The area has no pickup code.

## Main files

- `source/obstacles/collision_entity_class.gd`: `CollisionEntity` (`class_name`), the base class. Collects child `CollisionShape3D` nodes and sets layers and masks through `init_collision_layers`.
- `source/obstacles/topple_entity_class.gd`: `ToppleEntity`, extends `CollisionEntity`. Bends over when a body enters (`topple`), springs back after a timer (`untopple`), animated by `procedural_topple_anim`.
- `source/obstacles/grass.gd`, `source/obstacles/reeds.gd`, `source/obstacles/shrubs.gd`: `ToppleEntity` subclasses. Reeds and shrubs also join group `TrippingHazard` and emit `pinda_tripping_hazard`.
- `source/obstacles/bushes.gd`: wiggles when Chocomel enters its `Area3D` or Pinda collides (`chocomel_enter`, `pinda_collide`, `animate_wiggle`).
- `source/obstacles/trees.gd`, `source/obstacles/generic_obstacle.gd`, `source/obstacles/stone_wall.gd`: solid blockers on layer 7.
- `source/obstacles/rocks.gd`, `source/obstacles/generic_tripping_hazard.gd`: solid objects on layer 5. The hazard version emits `pinda_tripping_hazard` on body entry.
- `source/obstacles/snow.gd`: snow patch on layer 5, group `TerrainSnow`.
- `source/obstacles/testing/*.tscn`: test scenes (log, boulder, bush, grass, ice and snow terrain, and others). They do not reference the scripts in this folder (`grep -c source/obstacles source/obstacles/testing/*.tscn` gives 0).

## Talks to

- Uses: [globals](globals.md), through the `ToppleManager` and `WiggleManager` autoloads, whose `_process` calls `procedural_topple_anim` and `animate_wiggle` on registered entities (`source/globals/topple_manager.gd`, `source/globals/wiggle_manager.gd`).
- Uses: [globals](globals.md), through `SignalBus.pinda_tripping_hazard` (`source/globals/signal_bus.gd`, `source/obstacles/reeds.gd`).
- Uses: [globals](globals.md), through `Context.pinda` (reeds, shrubs) and `Context.sfx_manager` / `Context.audio_manager` (`source/globals/context.gd`, `source/obstacles/bushes.gd`).
- Uses: [audio](audio.md), through `SFXManager.SOUND.BUSH`, `TOPPLE`, `UNTOPPLE` and `play_sound_at_position` (`source/audio/sfx_manager.gd`).
- Used by: [world](world.md), through `res://source/obstacles/*.gd` scripts attached in library and set scenes (`git grep -l "res://source/obstacles" -- assets` lists `assets/lib/` and `assets/sets/` scenes).
- Used by: [characters](characters.md), through `pinda_collide(collisions, i)` called on colliders (`source/entities/player_entities/pinda.gd`).
- Used by: [characters](characters.md), through the `is_physical_object` property checked on colliders (`source/entities/player_entities/pinda.gd`, `source/entities/player_entities/chocomel.gd`).
- Used by: [characters](characters.md), through `SignalBus.pinda_tripping_hazard` connected to `_on_tripping_hazard` (`source/entities/player_entities/pinda.gd`).
- Used by: [characters](characters.md), through group `TerrainSnow` read by the terrain detector (`source/entities/player_entities/terrain_detector.gd`).
- Used by: [globals](globals.md), through group `TerrainSnow` read by `mark_visual_instance_layer` (`source/globals/assignment.gd`).

## Must stay true

- Each script sets its collision layers and masks in `_ready` through `init_collision_layers`, so the values in the script win over the scene's values (`source/obstacles/collision_entity_class.gd`).
- A subclass of `ToppleEntity` or `CollisionEntity` that overrides `_ready` calls `super._ready`, otherwise `collision_shapes` stays empty (`source/obstacles/grass.gd`, `source/obstacles/bushes.gd`).
- Layer 7 (Walls) is for blockers (trees, walls, generic obstacles), layer 5 (Terrain) for rocks, snow and topplable things, layer 6 (Obstacles) for bushes (`project.godot` `3d_physics/layer_5` to `layer_7`, `source/obstacles/trees.gd`, `source/obstacles/rocks.gd`, `source/obstacles/bushes.gd`).
- A script that a character should treat as physical declares `is_physical_object`; characters test `"is_physical_object" in node` (`source/entities/player_entities/pinda.gd`).
- An entity that is animating is a key in `ToppleManager.toppled_entities` or `WiggleManager.wiggle_entities`, and is erased when the animation ends (`source/obstacles/topple_entity_class.gd` `procedural_topple_anim`, `source/obstacles/bushes.gd` `end_wiggle`).
- The group names `TrippingHazard`, `CollisionGrass` and `TerrainSnow` are the names scenes use (`source/obstacles/testing/grass.tscn`, `source/obstacles/snow.gd`).
- No unit test covers any rule above (`scripts/test.sh` runs only `tests/unit_tests_value_slicer.tscn`).

## Easy to break

- Changing a layer or mask number in a script: characters stop colliding with the object, or collide with everything. It shows in play as walking through trees or sticking to grass (`source/obstacles/*.gd`, `init_collision_layers` calls; layer names in `project.godot`: 3 Chocomel, 4 Pinda, 5 Terrain, 6 Obstacles, 7 Walls).
- `ToppleEntity.untopple` calls `Context.sfx_manager` while `topple` calls `Context.audio_manager.sfx_manager`. If one path is null, the matching topple or untopple sound call errors at run time (`source/obstacles/topple_entity_class.gd`; both fields exist in `source/globals/context.gd` and `source/audio/audio_manager.gd`).
- `ToppleEntity.topple` reads `collision_shapes[0]`. A scene with no `CollisionShape3D` child warns in `_ready` and then errors when a body enters (`source/obstacles/collision_entity_class.gd`, `source/obstacles/topple_entity_class.gd`).
- `topple` and `trigger_wiggle` assume `body` has the properties they read (`velocity` in `chocomel_enter`). A body without `velocity` entering a bush errors (`source/obstacles/bushes.gd`).
- A freed entity left in a manager dictionary makes the manager clear the whole dictionary, so other entities freeze mid-animation (`source/globals/topple_manager.gd`, `source/globals/wiggle_manager.gd`).
- Renaming a script or moving it: library scenes reference the path and uid, so the scene loses its script (`git grep "res://source/obstacles" -- assets`).
- Bush wiggle resets `global_transform` to the transform saved in `_ready`. Moving a bush at run time snaps it back after a wiggle (`source/obstacles/bushes.gd`, `base_transform`).

## How to check a change

- `scripts/check.sh` (about 5 s after `scripts/import.sh`) runs `tests/unit_tests_value_slicer.tscn`, which covers only `source/utility/value_slicer.gd`. Nothing in `source/obstacles/` is tested (`ls tests/`).
- By hand: run `godot --path .`, open a level that uses library bushes, grass and trees, and walk both dogs through them. Check that grass bends and recovers, bushes wiggle once per touch, trees and walls block, reeds and shrubs trip Pinda, snow patches change the terrain state.
- `source/obstacles/testing/*.tscn` can be opened and run on their own to test one object type (`ls source/obstacles/testing`).

## Decisions

- [Godot 4.4.1 is the engine version](../decisions.md#godot-441-is-the-engine-version)

## Terms

- **Topple**: a `ToppleEntity` rotating down (rotation, scale and position change) when a body enters, then returning after `untopple_time` (`source/obstacles/topple_entity_class.gd`).
- **Wiggle**: a damped rotation and scale oscillation of a bush at 24 fps after a touch (`source/obstacles/bushes.gd`).
- **Tripping hazard**: an object in group `TrippingHazard` that makes Pinda trip through `SignalBus.pinda_tripping_hazard` (`source/obstacles/generic_tripping_hazard.gd`).
