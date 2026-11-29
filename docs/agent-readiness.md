# Agent readiness: migh000/DOGWALK

Commit 34c527e59939fd40d315144aabe5127a571d8e71 (main), 2026-11-28, assessed by Kiro (Claude Opus 5.5) on Linux, x86_64.
Results file: agent-readiness-results/0.md. Code host: read. History: full (one commit).
Caches used from this machine: none (Godot config, data and cache dirs pointed into the scratch directory).
Tools brought in: Godot 4.4.1-stable Linux x86_64 (sha512 checked against the release's SHA512-SUMS.txt); Godot 4.4.1 export templates (sha512 checked).
Judged by: e76e06443315e3f833ed62d90ecbd0917526f5e4. Themes left out: none.

The machine was busy during the timed runs (load average 7 to 27 on 8 cores), so every time below is an upper bound.

## Summary

Start (docs):    none. An agent learns nothing beyond "this is a Godot project": no entry point, no areas, no commands.
Finish (checks): Not ready. Import, export, tests and game start all work by hand, but nothing is documented, the import dirties 159 tracked files, a failed test does not fail the command, and there is no CI.

Blocking an agent today:
- No CI (F8): nothing checks a change before it merges.
- No entry point or area docs (S1-S5): an agent does not know where anything lives.
- The import rewrites 159 tracked `*.import` and `*.tres` files (F6): every change starts dirty.
- The test command exits 0 even when an assert fails (F3), and no one command runs the checks (F5).
- Issues are disabled on this repository, so there is nothing for a factory to take.

Questions for you: 7 (below). Plan: Finish, one merge request (agent); Start, one merge request after your answers (agent); yours: 4 items.
Results per practice: agent-readiness-results/0.md (163 practices: 3 pass, 4 partial, 16 fail, 89 n/a, 9 unknown, 6 finding, 36 not needed yet).

## Start: can an agent learn what it is about to change?

Level: none

Areas found in the code (confirm or correct this list first):

| Area | Paths | Changed in 90 days | Doc today |
|---|---|---|---|
| Globals (autoloads: settings, saves, signals, input, game state) | `source/globals/` | 0 | none |
| Characters (Chocomel, Pinda, their animation trees) | `source/entities/`, `assets/char/` | 0 | none |
| Obstacles and interactables | `source/obstacles/` | 0 | none |
| Levels and world | `source/levels/`, `source/ground/`, `source/lighting/`, `assets/lib/`, `assets/props/` | 0 | none |
| Sequences and cinematics (gate, credits) | `source/sequences/`, `animations/` | 0 | none |
| Audio and music | `source/audio/`, `music_state_gameplay.tscn` | 0 | none |
| User interface and menus | `source/user_interface/` | 0 | none |
| Effects and shaders | `source/fx/`, `source/shaders/` | 0 | none |
| Utility (value slicer and helpers) | `source/utility/`, `tests/` | 0 | none |
| Asset import pipeline (glTF import plugin, batch tools, indexes) | `addons/blender_studio_gltf_import/`, `tools/`, `asset_index.json`, `material_index.json` | 0 | none |

The vendored addons `addons/kenney_prototype_textures/` and `addons/lines_and_trails_3d/` are third-party copies, not areas. Counts: the only commit is from 2025-07-15, more than 90 days ago; the upstream mirror (nikitalita/DOGWALK) has the same single commit, and Blender Studio's own history is not on this host.

Question test: fail. The repository has no contributor docs, so S8 fails by its first rule. With one commit there are also no changes to build questions from (fewer than 5).
Log: none.

Decisions found, not yet confirmed by a person: none.

### S1. Entry point: fail
No `AGENTS.md`, `CONTRIBUTING.md` or `docs/`. `README.md` is 10 lines and gives no command.

### S2. Areas: fail
No doc divides the code. The ten areas above are derived from `source/`, the autoloads in `project.godot` and the addons.

### S3-S5. Area contracts, overview, decisions: fail
None exist.

### S6. Terms: fail
The code's own words (Chocomel, Pinda, topple, wiggle, assignment, value slicer, context) are defined nowhere.

### S7. Docs are current: fail
`README.md` holds two claims (a Godot project; glTF assets, `.blend` files not included). Both are true, but there are fewer than ten claims and no rule that docs change with the code.

### S8. Question test: fail
No contributor docs.

## Finish: can an agent prove its change is right?

Level: Not ready

| Item | Status | Evidence |
|---|---|---|
| F1 Clean install | partial | `godot --headless --import --path .`, 898 s, exit 0 with 1845 ERROR lines (texture PNGs referenced but missing, scenes that fail to instantiate, import-script errors). Neither the command nor Godot 4.4.1 is documented. logs/import-a.log |
| F2 Build | partial | `godot --headless --path . --export-release Linux <out>`, 42 s after import, exit 0, a 1.4 GB `.pck`. Needs the 1.2 GB export templates, not documented. Preset export paths point outside the repository (`../../../shared/...`). logs/export-a.log |
| F3 Tests run | partial | `godot --headless --path . --quit-after 120 res://tests/unit_tests_value_slicer.tscn`, 5 s, 25/25 asserts. Not named anywhere. Exit code is 0 even when an assert fails; only the printed lines tell. Covers `source/utility/value_slicer.gd` only. logs/test-a-1.log |
| F4 Tests are stable | pass | Same 25/25 on the second run and on 20 more runs. logs/test-a-2.log |
| F5 Fast check | fail | No command, no task runner, no linter (`gdlint`/`gdformat` not set up: a finding). |
| F6 Clean worktree | fail | After import: 159 tracked files modified, +252,987 lines (`*.import`, `*.tres`). `.godot/` is ignored and stays per worktree. |
| F7 Worktrees do not interfere | pass | Import in a second worktree while the first ran the tests 20 times: all green, both imports identical. Shared: Godot's `user://` folder (save games, `settings.cfg`, logs) is one per OS user, so two copies of the running game share saves. The tests do not touch it. logs/f7.log |
| F8 Local matches CI | fail | No CI. Read on the code host: Actions enabled, `main` not protected, no rulesets. |
| F9 App starts isolated | partial | `godot --headless --path . --quit-after 600` reaches `MAIN_MENU` in 30 s, 0 errors. Not documented. A window game: no port. logs/start-a.log |
| F10 Visual check | fail | No way to capture a frame: the headless renderer draws nothing, and nothing in the repository takes a screenshot. |
| F11 Services | n/a | No service. |
| F12 End-to-end tests | fail | The game has a window and no end-to-end test. |

Commands (found, none documented): install `godot --headless --import --path .`, fast check none, full tests `godot --headless --path . --quit-after 120 res://tests/unit_tests_value_slicer.tscn`, start app `godot --path .`, build `godot --headless --path . --export-release Linux <out>`, services none.

Already red on the default branch: nothing fails, but the import prints 1845 errors and exits 0. Log: logs/import-a.log

## Support (no level)

- C1 Secrets: none needed to import, build, test or run. Signing exports for macOS, iOS or Windows would need certificates; none are in the tree.
- C2 Agent rules: none. The import writes no agent text.
- C3 Dangerous paths: `project.godot`, `export_presets.cfg`, `addons/blender_studio_gltf_import/` and `tools/` (they rewrite every asset on import), `asset_index.json`, `material_index.json`, `source/globals/save_manager.gd` (save file format), every `*.import` and `*.uid` file.
- C4 Source of truth: Blender Studio's own project, not on this host. The `.blend` files are not included, so every `.gltf` is generated: a hand edit is lost at the next export. The two vendored addons have their own upstreams.
- C5 Designs and approval: no designs folder and no named decider.
- C6 CI size and honest statuses: no CI, so no suites or times from real runs. Not a monorepo. No test is marked `repo_wide` yet, so the factory's job `repo-wide-merge` would pass on every merge request and run nothing; marking a whole-repository test (for example "every scene loads") would run it on each merge request as merged into its target.

## Other practices (no level, they stop nothing)

101 judged: 1 pass, 0 partial, 3 fail, 88 n/a, 9 unknown. Themes left out: none. Factory practices: not needed yet: no factory's files in the tree.

Needs the code host or the host (9, unknown without it): `agent_removes_only_what_it_made`, `access_confirmed_before_start_and_push`, `long_job_outlives_its_session`, `own_working_copy_per_worker`, `verdict_from_reviewer_who_did_not_write`, `statement_names_commit_it_read`, `worker_agent_pinned_and_scoped`, `full_text_shown_before_filing`, `write_reported_after_read_back`. All need agent run records, which do not exist yet.

### Agent environment
- `agent_can_run_tests_where_it_works`: fail. The test exit code hides a failure; no space threshold for a 2.8 GB tree plus import.
- `known_tool_failure_in_startup_rules`: fail. No rules file holds the known failures (import errors with exit 0, dirty `.import` files, test exit code).

### Release, versions and deploy
- `release_artifact_built_in_ci`: fail. Four export presets, no job builds them.

## T1 automerge outlook

unknown. This fork and its upstream mirror have 0 closed issues and one commit. Fewer than 10 issues, so there is nothing to sample.

Over-caution risk: unknown, for the same reason. Tier test size: no issues to freeze. Docs history: there are no docs.

What it means for you: automerge is set per tier. T2, T3 and T4 never merge alone, whatever the test says. Until T1 automerge is on, each T1 merge request waits for one approval from you. With no history the tier test cannot run, so T1 automerge can come on only after 20 T1 merge requests in a row that you approved unchanged.

## Questions for you

1. Is the area list right? Tried: derived from `source/`, autoloads and addons. Recommend: the ten areas above. Affects: S2-S4.
2. Turn Issues on for migh000/DOGWALK? Tried: the repository has issues disabled. Recommend: yes; the factory takes its work from issues. Affects: the factory.
3. Which Godot version is the truth: 4.4.1? Tried: `project.godot` says only "4.4"; 4.4.1 imports, tests and exports. Recommend: pin 4.4.1 in the docs and in CI. Affects: F1, F8.
4. Should the 159 `.import`/`.tres` files the import rewrites be committed as the importer writes them? Tried: a fresh import changes them every time. Recommend: one commit with the files as Godot 4.4.1 writes them, so later imports leave the tree clean. Affects: F6.
5. Where do designs go and who approves them? Recommend: `docs/designs/`, approved by you (migh000). Affects: C5, T3/T4.
6. Which upstream wins when this fork and Blender Studio disagree? Recommend: this fork is the product from now on; Blender Studio is only a source to compare. Affects: C4.
7. Where should this report live? It is written to `/local/home/mishenin/kirocrew-factory/workspace/dogwalk-readiness/`; Remediate commits it as `docs/agent-readiness.md` in the docs merge request.

## Answers from you

(none yet)

## Plan

Finish, owner agent, one pull request. Done when F1-F8 pass from a fresh worktree:
- Commit the 159 re-imported files as Godot 4.4.1 writes them (after question 4), so the import leaves the tree clean (F6).
- Add `scripts/` with `import.sh`, `test.sh` (fails when an assert fails or the "matches" count is not 25) and `check.sh` (lint with `gdlint` plus the tests) as the one fast check (F3, F5).
- Add `.github/workflows/ci.yml`: Godot 4.4.1 headless, import with a cache of `.godot/`, `check.sh`, on every pull request (F8).
- Write the commands and the Godot version in `AGENTS.md`'s commands block (F1, F2).

Start, owner agent, one pull request after you answer the area and decision questions. Done when the question test reaches 85%; with one commit of history, the test must wait for 15 merged changes, so Start reaches `contracts` at most:
- 10 area docs from the template in docs.md, each claim marked
- architecture overview built from the areas (autoloads, scenes, import pipeline, export)
- confirmed decisions with their links
- the entry point `AGENTS.md` last
- you read only the claims marked "inferred"

Yours:
- Turn Issues on in the repository's settings (question 2).
- Answer questions 1, 3, 4, 5 and 6.
- Protect `main` once CI exists (a ruleset with the CI job required).

Factory, if you set it up: T1 automerge outlook unknown (above). Until T1 automerge is on, you approve every factory pull request once; T2-T4 always wait for that approval.

Optional, See it run:
- F9: document `godot --path .` as the start command.
- F10: a script that renders one frame per level with `--write-movie` on a machine with a display or a virtual one.
- F12: one scene test that loads the main menu and starts a level.

Optional, other practices (none of them is needed for a level):
- `known_tool_failure_in_startup_rules`: put the import's known errors, the dirty files and the test exit code in `AGENTS.md`.
- `agent_can_run_tests_where_it_works`: state the disk needed (about 3 GB for the tree, 1.4 GB per export).
- `release_artifact_built_in_ci`: a workflow on `main` that exports the Linux preset to a path inside the job.
