# Decisions

Decisions a person made about this repository. Entries are append-only: a
change of mind is a new entry with a `Supersedes:` line. An entry outranks a
review finding or a failing test that collides with it; code that does not
match an entry is a bug.

## Committed material and animation files win over glTF values

Decided by: the repository owner (migh000)
Date: 2026-11-28

- Why: an import copied the glTF material values over 16 committed `.tres` materials and changed how the game looks; the committed files are what the shipped game uses.
- Evidence: [restated by the repository owner on #2](https://github.com/migh000/DOGWALK/pull/2#issuecomment-7253696891)

## Godot 4.4.1 is the engine version

Decided by: the repository owner (migh000)
Date: 2026-11-29

- Why: `project.godot` names only "4.4"; 4.4.1 imports, tests and exports the project, and the CI and the committed `.import` files are made with it.
- Evidence: [restated by the repository owner on #2](https://github.com/migh000/DOGWALK/pull/2#issuecomment-7253696891)

## This repository is the product; Blender Studio's project is a source to compare

Decided by: the repository owner (migh000)
Date: 2026-11-29

- Why: the upstream project is not on this code host and its `.blend` sources are not included, so changes land here.
- Evidence: [restated by the repository owner on #2](https://github.com/migh000/DOGWALK/pull/2#issuecomment-7253696891)

## Designs go in docs/designs/ and the repository owner approves them

Decided by: the repository owner (migh000)
Date: 2026-11-29

- Why: the repository had no place for designs and no named decider.
- Evidence: [restated by the repository owner on #2](https://github.com/migh000/DOGWALK/pull/2#issuecomment-7253696891)

## T1 and T2 merge alone on green checks

Decided by: the repository owner (migh000)
Date: 2026-11-29

- Why: the owner wants the factory to merge fixes and small additions without waiting for an approval; gate paths, T3 and T4 still need a person. `factory.yml` sets `automerge: true` for T1 and T2, and the ruleset on `main` no longer requires an approving review.
- Evidence: restated on this pull request

## Steps into a feature branch merge on green checks

Decided by: the repository owner (migh000)
Date: 2026-11-30

- Why: steps of a design that change the game settings, the export presets or the release workflow each waited for an approval. `factory.yml` sets `designs.step_checks: [check, factory-docs, ai-review]`: a step into a `feature/*` branch merges on those checks with no approval, and only `factory.yml` and `docs/designs/` hold it. The feature's pull request into `main` keeps every rule and is the one approval.
- Evidence: [#18](https://github.com/migh000/DOGWALK/issues/18), opened by the repository owner

## The web build uses the Compatibility renderer, no threads and streamed sound

Decided by: the repository owner (migh000)
Date: 2026-11-30

- Why: a browser runs only the Compatibility renderer, and the desktop must look and run as before, so only the web overrides `rendering/renderer/rendering_method` (`project.godot`, `rendering_method.web`). A build without threads runs on any static host, with no cross-origin isolation headers (`export_presets.cfg`, `Web`, `variant/thread_support=false`). The pause menu's low-pass needs audio effects, which the web's default sample playback lacks, so the web plays sound as streams (`project.godot`, `default_playback_type.web=0`).
- Evidence: [the web-build design, "Decisions" 1, 5 and 7](designs/2026-11-30-web-build.md#decisions), [handed over to the factory by the repository owner on #16](https://github.com/migh000/DOGWALK/issues/16#issuecomment-7287771168)
