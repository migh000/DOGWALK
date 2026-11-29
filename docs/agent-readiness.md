# Agent readiness: migh000/DOGWALK

Commit 803d9b53067eff463d93db3fb586c2efa259ee19 (detached, head of `agent-readiness/docs-2026-11-29`), 2026-11-29, assessed by Kiro on Linux 6.12, x86_64.
Results file: agent-readiness-results/1.md. Code host: read. History: full (7 commits).
Caches used from this machine: none (Godot's config, data and cache folders were pointed into the scratch directory).
Tools brought in: Godot 4.4.1-stable Linux x86_64 (sha512 of the release zip checked against the release's SHA512-SUMS.txt, the unpacked binary has the same sha512 as the zip's content); Godot 4.4.1 export templates `.tpz` (1,206,040,900 bytes, sha512 checked against the same file).
Judged by: fdb0cf1fa665a810e2ef5ee5ccb4b553f4ff8a7b. Themes left out: none.

The machine was busy during the timed runs: load average 5 at the first import, 1.4 at the export, 11 at the second import and 8 at the warm re-import (8 cores). The times are upper bounds. The question test was not run (see S8).

## Summary

Start (docs):    contracts (results file 1 said map; S5 rechecked in the factory's setup pull request, below). An agent finds `AGENTS.md`, 10 area docs, an overview and four decisions a person confirmed, and every link and path resolves.
Finish (checks): Change and verify. Install, build, tests, fast check, clean worktrees, two worktrees at once and CI all pass from a fresh worktree. See it run is not reached: the game has no way to capture a screen or an end-to-end test (F10, F12), and its start command needs a display (F9).

Blocking an agent today: none.

Questions for you: 3 open, 1 answered (below). Plan: Finish, nothing blocking left; Start, the window line of S7 is fixed and S8 waits for 15 merged changes; yours: 3 items.
Results per practice: agent-readiness-results/1.md (163 practices: 15 pass, 8 partial, 3 fail, 83 n/a, 12 unknown, 6 finding, 36 not needed yet).

## Since the last assessment

Results 1 compared with 0, commit 803d9b5. Previous: commit 34c527e, 2026-11-28.

Start:  none -> map
Finish: Not ready -> Change and verify

To pass (12):
- F1 `clean_install_unattended`: partial -> pass. `scripts/import.sh` is documented, finishes with exit 0 in 581 s, and allows only the 6 known errors.
- F2 `builds_from_fresh_copy`: partial -> pass. The Linux export is documented with its export-templates need; 37 s, exit 0.
- F3 `tests_pass_on_default_branch`: partial -> pass. `scripts/test.sh` is named, exits 1 on a failed assert or an empty run, 5 s.
- F5 `one_fast_check_command`: fail -> pass. `scripts/check.sh`, 4.2 s, tests plus a clean-tree check.
- F6 `working_copy_clean_and_independent`: fail -> pass. After import, build and tests `git status` is empty; the 159 `.import`/`.tres` files are committed as Godot 4.4.1 writes them.
- F8 `local_checks_match_pipeline`: fail -> pass. `ci.yml` runs the same two commands on every pull request and on push to main; three runs green.
- S1 `entry_point_read_first`: fail -> pass. `AGENTS.md`, 51 lines, 888 references checked, 0 broken.
- S2 `areas_follow_code`: fail -> pass. 10 areas in `AGENTS.md` and `docs/architecture.md` match the 10 derived from the code.
- S3 `area_contract_per_area`: fail -> pass. 10 area docs with every section.
- S4 `architecture_overview_matches_code`: fail -> pass. `docs/architecture.md`; names checked against the code.
- S6 `domain_terms_defined_once`: fail -> pass. Ten sampled words defined, one meaning each.
- `known_tool_failure_in_startup_rules`: fail -> pass. AGENTS.md "Known output" holds the import errors, the test exit code and the shared `user://` folder.

Away from pass (4), none blocking:
- `one_rule_same_everywhere`: n/a -> partial. The commands now repeat in README.md, AGENTS.md, the overview and the area docs, and agree; no check catches drift. Changed in 803d9b5 and 749807f (the docs and the README table were added in those commits).
- `item_opens_with_what_and_why`: n/a -> partial. A person now merges agent-written pull requests (#1, #2); both bodies open with "Read these first" and name files before saying what changed and why.
- `every_test_suite_blocks_in_ci`: n/a -> partial. The test scene runs in CI; `ci` is not a required check (main is unprotected).
- `check_without_work_never_passes`: n/a -> partial. The test step fails when it reads nothing; a merge needs no verdict (main unprotected).

New unknown (3):
- S8 `docs_answer_questions_from_real_changes`: fail -> unknown. Check `fifteen`: the history has no change with a test (below 5); no fresh agent was started.
- `done_after_recorded_real_run`: n/a -> unknown. Check `fix_proven_by_real_run`: the operations are now documented; the run records behind earlier fixes are in transcripts.
- `instructed_commands_run_as_written`: n/a -> unknown. Check `no_private_workaround`: needs transcripts; the commands themselves all ran as written.

Other moves (3):
- S5 `decisions_recorded_with_reason_and_person`: fail -> partial. 4 entries with reasons exist; no person's comment is linked.
- S7 `docs_claims_match_code`: fail -> partial. 21 of 22 checked claims are true; one is wrong (see S7).
- `agent_can_run_tests_where_it_works`: fail -> partial. The host runs the tests with a clear result and the start steps are in AGENTS.md; no low-space threshold, no "not run" list.

Practices new in the base or gone from it: none (the same 163 ids). The skill's version changed (e76e064 -> fdb0cf1); every row was judged again.

## Start: can an agent learn what it is about to change?

Level: contracts (map in results file 1; S5 rechecked in the factory's setup pull request)

Areas found in the code (confirm or correct this list first). The history has one upstream commit (2025-07-15, the copy; the upstream project nikitalita/DOGWALK has the same single commit) and the readiness work of 2026-11-28/29. Counts are non-merge commits in the 90 days before 803d9b5, all by the readiness work:

| Area | Paths | Changed in 90 days | Doc today |
|---|---|---|---|
| globals | `source/globals/`, `project.godot` | 0 | `docs/areas/globals.md` |
| characters | `source/entities/`, `assets/char/` | 0 | `docs/areas/characters.md` |
| obstacles | `source/obstacles/` | 0 | `docs/areas/obstacles.md` |
| world | `source/levels/`, `source/ground/`, `source/lighting/`, `assets/lib/`, `assets/props/`, `assets/sets/` | 2 (`.import` and `.tres` files of props, shared with sequences) | `docs/areas/world.md` |
| sequences | `source/sequences/`, `animations/` | 2 (same two commits, shared with world) | `docs/areas/sequences.md` |
| audio | `source/audio/`, `music_state_gameplay.tscn` | 0 | `docs/areas/audio.md` |
| ui | `source/user_interface/` | 0 | `docs/areas/ui.md` |
| fx | `source/fx/`, `source/shaders/` | 0 | `docs/areas/fx.md` |
| utility | `source/utility/`, `tests/` | 0 | `docs/areas/utility.md` |
| import-pipeline | `addons/blender_studio_gltf_import/`, `tools/`, `asset_index.json`, `material_index.json` | 1 | `docs/areas/import-pipeline.md` |

The two vendored addons (`addons/kenney_prototype_textures/`, `addons/lines_and_trails_3d/`), `scripts/` and `.github/` are not areas. `assets/textures/` and `assets/testing/` are in no area doc; `assets/music/`, `assets/sfx/` and `assets/videos/` are named inside area docs only.

Question test: ready in question-test/ as a rule, not run. The history has 0 changes that added or changed a test (4 non-merge commits since the copy: the plugin, two sets of `.import`/`.tres` files, the scripts and CI; 749807f adds `scripts/test.sh`, a runner for the existing test), below the 5 needed, so S8 is unknown. No fresh agent was started in this run.
Typical miss: none, the test did not run.
Log: question-test/ (in the scratch directory of the run: `README.md`, `changes.txt`)

Decisions found, not yet confirmed by a person:
- Committed material and animation files win over glTF values: `docs/decisions.md`, written by the readiness agent's commit; the owner said it in chat on 2026-11-28 and PR #1 shows the plugin change.
- Godot 4.4.1 is the engine version: `docs/decisions.md`, agent commit; `ci.yml` and `README.md` pin it.
- This repository is the product; Blender Studio's project is a source to compare: `docs/decisions.md`, agent commit, suggested by the readiness report.
- Designs go in `docs/designs/` and the repository owner approves them: `docs/decisions.md`, agent commit, suggested by the readiness report.

### S1. Entry point: pass
`AGENTS.md`, 321 lines after the factory's section was added in its setup pull request (51 before), a few hundred lines at most: what the game is, the commands (all run as written, see Finish), a path-to-area table, the same-change rule. `scripts/docs-check.py` over AGENTS.md, README.md and all docs: 888 references checked, 0 not resolving (logs/docs-check.log).

### S2. Areas: pass
The table in `AGENTS.md` and `docs/architecture.md` give 10 areas. I derived areas from `source/` folders, the `[autoload]` list, imports and `git log --name-only`, and got the same 10. The three areas with commits in 90 days have docs. Gaps: `assets/textures/` and `assets/testing/` are in no doc.

### S3. Area contracts: pass
10 docs of 63 to 83 lines. Each has a purpose line, Main files, Talks to, Must stay true, Easy to break, How to check a change, Decisions and Terms. `docs-check.py --claims`: 0 bullets without a source, 5 marked `(inferred)` (the owner reads these).

### S4. Architecture overview: pass
`docs/architecture.md` lists the areas with a diagram, where data lives, how the game is built and shipped, and terms. Paths resolve; the autoloads, the main scene uid, the shader globals, the four export presets and the CI triggers match the code.

### S5. Decisions: pass
Rechecked in the factory's setup pull request, 2026-11-29: each of the 4 entries now links [the owner's comment on #2](https://github.com/migh000/DOGWALK/pull/2#issuecomment-7253696891), "yes to the four decisions in docs/decisions.md" (merged in #3). The results file 1 row below stays as it was judged:

4 entries with a reason, each naming "the repository owner (migh000)" as decider, written in agent commit 803d9b5. Two sampled entries match the code (`UPDATE_EXISTING_MATERIALS := false` in `gltf_scene_import_post.gd`; Godot 4.4.1 in `ci.yml` and `README.md`). Each entry says "Evidence: restated on this merge request", which is not true on the code host today: PR #2 has 0 comments and 0 reviews. No entry links a comment of a person, so `person_made_each_one` is not met. This is the one practice between `map` and `contracts`.

### S6. Terms: pass
Ten sampled words (Chocomel, Pinda, Leash, Autoload, Topple, Wiggle, Item, Context, Slice, Assignment) each have one definition in `docs/architecture.md` or an area doc.

### S7. Docs are current: partial
22 claims checked against the code or by running (autoload list and order, main scene uid, shader globals, save and settings paths, the four presets, collision layers 8 and 1, the `or` check in `value_slicer.gd`, the 1450 and 6 import errors, import 10-15 min and under 1 min warm (36 s), check 5 s, export about 1 min (37 s), CI triggers, the `ValueSlicer`, `PivotGrid`, `LightArea` and audio bus claims). One is wrong: `AGENTS.md` ("Everything runs without a window") and `README.md` ("All commands run without a window") while the "Start the game" row, `godot --path .`, exits 1 on a host with no display ("X11 Display is not available", logs/start-doc-a.log). Same-change rule: recorded in `AGENTS.md`. No check enforces it: `docs-check.py` is not in CI.

### S8. Question test: unknown
See the question test line above.

## Finish: can an agent prove its change is right?

Level: Change and verify

| Item | Status | Evidence |
|---|---|---|
| F1 Clean install | pass | `scripts/import.sh`, 581 s cold at load 5 to 12 (744 s in the second worktree at load 11), exit 0, 1450 errors then 6 known ones as documented; warm re-run 36 s with `CI` unset. The cold runs had `CI=1` in my shell; Godot reads no such variable. logs/import-a.log, import-b.log, import-warm.log |
| F2 Build | pass | `godot --headless --path . --export-release Linux <out>`, 37 s, exit 0, 1.4 GB `.pck`; needs the 1.2 GB export templates (documented). 19 "Failed loading resource" lines for textures missing from the tree, exit stays 0. The pipeline builds nothing. logs/export-a.log |
| F3 Tests run | pass | `scripts/test.sh`, 3 of 3 groups, 5 s. With a failing assert it exits 1 (raw Godot exits 0); with `GODOT=/bin/true` (no tests read) it exits 1. logs/test-a-1.log, neg-assert.log, neg2/ |
| F4 Tests are stable | pass | Second run and 13 later runs, alone and in two worktrees: same result. logs/test-a-2.log, f7-* |
| F5 Fast check | pass | `scripts/check.sh`, 4.2 s after the import. No linter exists (a finding). logs/check-a-1.log |
| F6 Clean worktree | pass | `git status --short` empty after import, export, tests and check. `.godot/` is ignored. The presets' export paths (`../../../shared/...`) lie outside the checkout; `<out>` avoids them. |
| F7 Worktrees do not interfere | pass | Worktree b imported from scratch after a had built (744 s, same errors); `scripts/check.sh` in a and b at the same time, 5 rounds, 10 of 10 ok, both trees clean. Shared: Godot's `user://` folder (saves, settings.cfg, logs), one per OS user; the test scene does not touch it. logs/f7-*, import-b.log |
| F8 Local matches CI | pass | `ci.yml` runs `scripts/import.sh` and `scripts/check.sh`, the documented commands, with Godot 4.4.1-stable checked by sha512; runs 46199765138, 46205929352 and 46207024861 (head 803d9b5) success. Read on the code host: main not protected, no rulesets. |
| F9 App starts isolated | partial | A window game with no port. The documented `godot --path .` exits 1 with no display (logs/start-doc-a.log). `godot --headless --path . --quit-after 600` reaches `GAME STATE: MAIN_MENU` in 20 s (logs/start-a.log) but is not documented. |
| F10 Visual check | fail | No capture mechanism in the repository; the headless renderer draws nothing and the host has no display server. |
| F11 Services | n/a | No service. |
| F12 End-to-end tests | fail | The game has a window and no end-to-end test. |

Commands: install `scripts/import.sh`, fast check `scripts/check.sh`, full tests `scripts/test.sh`, start app `godot --path .` (windowed, no port), services none, build `godot --headless --path . --export-release Linux <out>`.

Already red on the default branch: nothing fails. The first import prints 1450 errors and the export prints 19 missing-resource errors, both with exit 0 (documented for the import).

Steps that ran in a throwaway copy: none. The failing-assert and no-tests checks ran in the second worktree, which I restored (`git status` empty).

### F9. App starts isolated: partial
`AGENTS.md` and `README.md` give `godot --path .` and say everything runs without a window. On a host with no display it fails; the headless start works but is not named.

## Support (no level)

- C1 Secrets: none needed to import, build, test or run; `ci.yml` holds no secret and `permissions: contents: read`. Export signing for macOS, iOS and Windows would need certificates; none in the tree and the docs do not say so.
- C2 Agent rules: one file, `AGENTS.md` (51 lines). No `.kiro`, `.cursor`, `CLAUDE.md`. The import writes no agent text.
- C3 Dangerous paths: `AGENTS.md` lists the third-party addons and the generated `.gltf`, `.bin`, `.import` files. Not listed: `project.godot`, `export_presets.cfg`, `asset_index.json`, `material_index.json`, `source/globals/save_manager.gd` (save format), the committed `.tres` materials, `*.uid` files.
- C4 Source of truth: `docs/decisions.md` says this repository is the product and committed `.tres` files win over glTF values; the `.blend` sources are not in the tree. Both entries wait for you (S5).
- C5 Designs and approval: `docs/designs/README.md` names the place and the decider (you); no design exists yet.
- C6 CI size and honest statuses: one job `check`, 2 min with a warm import cache (run 46207024861), 8 to 9 min cold (runs 46205929352, 46199765138); runs on every pull request and on push to main. No job skips its own work, so `large-ci.md` is not needed. Not a monorepo. No test is marked `repo_wide` (there are no Python tests), so the factory's job `repo-wide-merge` would pass on every merge request and run nothing; marking a whole-repository test (for example "every scene loads") would run it on each merge request as merged into its target.

## Other practices (no level, they stop nothing)

101 judged: 2 pass, 5 partial, 1 fail, 82 n/a, 11 unknown. Themes left out: none. Factory practices: not needed yet: no factory's files in the tree (36).

Needs the code host or the host (11, unknown without it): `agent_removes_only_what_it_made`, `access_confirmed_before_start_and_push`, `done_after_recorded_real_run`, `long_job_outlives_its_session`, `own_working_copy_per_worker`, `verdict_from_reviewer_who_did_not_write`, `statement_names_commit_it_read`, `worker_agent_pinned_and_scoped`, `full_text_shown_before_filing`, `write_reported_after_read_back`, `instructed_commands_run_as_written`. All need agent run records or transcripts, which are not in the tree.

### Agent environment
- `agent_can_run_tests_where_it_works`: partial. Tests run with a clear result and the steps are in AGENTS.md; no written low-space threshold (the tree is about 1.5 GB, an export adds 1.4 GB), no rule that a change lists what was not run.
- `agent_removes_only_what_it_made`, `access_confirmed_before_start_and_push`: unknown, host and transcripts.

### Branches, steps and docs
- `one_rule_same_everywhere`: partial. No check catches drift between README.md, AGENTS.md and the docs; agents' saved memory is not readable.
- `item_opens_with_what_and_why`: partial. The two pull request bodies start with "Read these first".
- `done_after_recorded_real_run`: unknown. Check `fix_proven_by_real_run` needs run records.

### Checks and CI
- `every_test_suite_blocks_in_ci`: partial. `ci` is not a required check.
- `check_without_work_never_passes`: partial. `scripts/import.sh` alone passes with a Godot that does nothing; `check.sh` after it does not. A merge needs no verdict.

### Release, versions and deploy
- `release_artifact_built_in_ci`: fail. Four export presets, no job builds them.

### Where agents work
- `instructed_commands_run_as_written`: unknown. Every command ran as written; Check `no_private_workaround` needs transcripts.
- `long_job_outlives_its_session`, `own_working_copy_per_worker`, `verdict_from_reviewer_who_did_not_write`, `statement_names_commit_it_read`, `worker_agent_pinned_and_scoped`, `full_text_shown_before_filing`, `write_reported_after_read_back`: unknown, transcripts and host.
- `known_tool_failure_in_startup_rules`: pass.

### Checks and CI, passes
- `tests_same_at_any_hour_and_host`: pass. No clock, OS, random or port use in the tests; 13 runs the same.

## T1 automerge outlook

Not assessed: the tree holds no factory's files and nobody asked for the assessment for a factory. For reference, this fork and its upstream have 1 upstream commit and 0 closed issues, so the outlook would be unknown (fewer than 10 issues).

## Questions for you

1. Please restate the four decisions in `docs/decisions.md` in one comment on [PR #2](https://github.com/migh000/DOGWALK/pull/2) (for example "yes to the four decisions"). Tried: PR #2 has 0 comments. Recommend: do it; then each entry links your comment and S5 passes. Affects: S5, `contracts`, C4, C5.
2. Is the area list right? Tried: derived from `source/`, autoloads, imports and history; it matches the 10 in the docs. Recommend: yes; add `assets/textures/` and `assets/testing/` to an area (import-pipeline for `assets/testing/`). Affects: S2.
3. Should `main` require the `ci` check? Tried: main is not protected, no rulesets. Recommend: a ruleset that requires `check` and refuses direct pushes. Affects: `every_test_suite_blocks_in_ci`, `check_without_work_never_passes`, `default_branch_refuses_direct_pushes`.
4. Are the textures missing from the tree (`assets/lib/trees/pine_trees/textures/`, `snow_gen_albedo-01.png`, 19 load errors in the export) meant to be missing? Tried: they are absent in this repository and in the upstream copy. Recommend: say whether to add them or remove the references. Affects: F2 (a note), the game's look.

## Answers from you

- Question 1 (restate the decisions): "yes to the four decisions in docs/decisions.md", [comment on #2](https://github.com/migh000/DOGWALK/pull/2#issuecomment-7253696891).

## Plan

Finish, owner agent: nothing blocks. F1-F8 pass from a fresh worktree.

Start, owner agent, one small pull request. Done when S5 and S7 pass, which makes `contracts` and, with S8, `verified` reachable:
- Fix the wrong claim: say `godot --headless --path . --quit-after 600` starts the game without a window and that `godot --path .` needs a display (AGENTS.md, README.md) (S7).
- After you answer question 1, link each decision to your comment (S5).
- Run the question test when the history has 5 merged changes that added or changed a test (15 for the full test); until then S8 stays unknown and Start cannot reach `verified`.

Yours:
- Question 1: one comment on PR #2.
- Question 3: protect `main` with the `check` job required.
- Read the 5 claims marked `(inferred)` (`docs/areas/audio.md:32`, `characters.md:53`, `fx.md:41`, `sequences.md:68`, `world.md:51`).

Factory, if you set it up: T1 automerge outlook unknown (above). Until T1 automerge is on, you approve every factory merge request once; T2-T4 always wait for that approval.

Optional, See it run:
- F9: document the headless start as the start command for agents.
- F10: a script that renders one frame per level with `--write-movie` on a machine with a display or a virtual one.
- F12: one scene test that loads the main menu and starts a level.

Optional, other practices (none of them is needed for a level):
- `one_rule_same_everywhere`: keep the command table in `AGENTS.md` only and link to it from README.md, or add `scripts/docs-check.py`-style check to CI.
- `release_artifact_built_in_ci`: a workflow on `main` that exports the Linux preset to a path inside the job.
- `agent_can_run_tests_where_it_works`: state the disk needed (about 1.5 GB for the tree, more for the `.godot/` import cache, 1.4 GB per export) and ask each change to list what it did not run.
- `item_opens_with_what_and_why`: open each pull request body with what the change is and why, then the questions.
