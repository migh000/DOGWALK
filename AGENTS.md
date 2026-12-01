# AGENTS.md

DOGWALK is a short Godot 4.4.1 game by Blender Studio: the player steers Chocomel, a dog on a leash, while the kid Pinda follows. Game code is GDScript under `source/`; art is glTF under `assets/` and `animations/`. Read this file first, then the overview and the doc of the area you change.

## Commands

You need Godot 4.4.1 (official build). Point `GODOT` at it, or put it on `PATH` as `godot`. The import, the checks and the builds run without a window; `godot --path .` needs a display.

| Step | Command | Time |
|---|---|---|
| Import (once per fresh copy) | `scripts/import.sh` | 10-15 min the first time, under 1 min after |
| Fast check (tests and a clean tree) | `scripts/check.sh` | about 5 s |
| Unit tests only | `scripts/test.sh` | about 5 s |
| Start the game | `godot --path .` | - |
| Linux build (needs 4.4.1 export templates) | `godot --headless --path . --export-release Linux <out>/dogwalk.x86_64` | about 1 min after import |
| Web build (needs 4.4.1 web export templates, ffmpeg; `<out>` empty or new) | `scripts/build-web.sh <out>` | about 30 min, most of it the copy's import |
| Web frame rate (needs python3 `playwright` and its Chromium) | `scripts/web-perf.sh <out> [--limit-ms 25]`: writes `perf.json`, exits 2 when p99 is above the limit | about 1 min plus loading; headless numbers are software drawing |
| Build version (hash, `-dirty` on a changed tree) | `scripts/version.sh`; `--write` also writes `config/version` in the working copy, never commit it | under 1 s |
| Release (owner, on `main`): Linux, Windows, macOS and web zips | `gh workflow run release --ref main -f bump=patch` (`patch`, `minor` or `major`) | about 30-45 min, the web build is the longest |

CI runs `scripts/import.sh` and `scripts/check.sh` on every pull request (`.github/workflows/ci.yml`). `.github/workflows/release.yml` builds releases and, on every push to `main`, a Linux and a web artifact.

Known output:

- The first import prints about 1450 errors; the second prints 6 known ones. `scripts/import.sh` fails on more.
- Godot exits 0 when a test assert fails. Use `scripts/test.sh`, which reads the output.
- An import must not change a tracked file. `scripts/check.sh` fails when one did.
- Godot keeps saves and settings in `user://`, one folder per OS user, shared by every copy you run.

## Where things are

Overview: [docs/architecture.md](docs/architecture.md). Decisions: [docs/decisions.md](docs/decisions.md). Designs: [docs/designs/](docs/designs/README.md).

| Paths | Area doc |
|---|---|
| `source/globals/`, `project.godot` | [globals](docs/areas/globals.md) |
| `source/entities/`, `assets/char/` | [characters](docs/areas/characters.md) |
| `source/obstacles/` | [obstacles](docs/areas/obstacles.md) |
| `source/levels/`, `source/ground/`, `source/lighting/`, `assets/lib/`, `assets/props/`, `assets/sets/` | [world](docs/areas/world.md) |
| `source/sequences/`, `animations/` | [sequences](docs/areas/sequences.md) |
| `source/audio/`, `music_state_gameplay.tscn` | [audio](docs/areas/audio.md) |
| `source/user_interface/` | [ui](docs/areas/ui.md) |
| `source/fx/`, `source/shaders/` | [fx](docs/areas/fx.md) |
| `source/utility/`, `tests/` | [utility](docs/areas/utility.md) |
| `addons/blender_studio_gltf_import/`, `tools/`, `asset_index.json`, `material_index.json` | [import-pipeline](docs/areas/import-pipeline.md) |

`addons/kenney_prototype_textures/` and `addons/lines_and_trails_3d/` are third-party copies: do not edit them.

## Rules

- A change that alters an area's behaviour updates that area's doc in the same change.
- A claim in the docs carries its source (a path, a test or a command) or `(inferred)`.
- Decisions in `docs/decisions.md` are append-only; code that contradicts one is a bug.
- Do not hand-edit `.gltf`, `.bin` or `.import` files: they come from Blender and the importer. Committed material and animation `.tres` files win over glTF values ([decision](docs/decisions.md#committed-material-and-animation-files-win-over-gltf-values)).
- Readiness report: [docs/agent-readiness.md](docs/agent-readiness.md).

<!-- factory:start -->
## Factory rules

This repository is worked by an agent crew (Kiro Crew Issue Radar). A separate merger merges
pull requests (pull requests on GitHub); people approve what it will not merge alone. The
rules themselves are in `factory.yml` on the default branch; this section says how to work
with them. Configure and upgrades replace only the text between the factory markers.

### Scope

- `scope.mode` in `factory.yml` on the default branch says which work is the crew's. `full`
  (or no `scope`): every issue. `own`: only issues labelled `scope.label` (`factory` by
  default), which a person puts on; every other issue and pull request is the team's.
  Never pick one up, comment on it, or add or remove that label. The merger and the factory's
  CI jobs ignore pull requests outside the scope the same way, on GitLab and on GitHub.
  One exception: when a pull request the merger already wrote on leaves the scope (its
  `Fixes` line changed to `Refs`, its label taken off), the merger says so once per head;
  not on an adopted pull request.
- In own mode your pull request is in scope because it fixes a labelled issue
  (`Fixes #<n>`), or because it goes into a feature branch. A person's older pull request
  that a person labels is *adopted*: the merger tells its author, waits, updates the branch
  and merges it on a new workflow run. Leave those alone too.

### Where you work

- **Every branch lives in its own git worktree.** Never switch the branch of the main clone:
  it stays on the default branch, because other chats start there and would see your branch.

### Tiers

A tier says what the change does to the product, not how big it is (`tiers` in `factory.yml`):

- **T1 fix**: the code contradicts documented behaviour (an area doc, the user docs, a test, the
  decision file) and the fix brings it back. The triage comment quotes that line
  (`` Spec: `<file>:<line>` "<quote>" ``). Do only what that line requires.
- **T2 addition**: a change whose decision fits in the docs there are: a new option, value or
  field, a fix with no doc line, a wrong text the product shows, a change of existing
  behaviour. **A T2 writes the behaviour it adds or changes into the area's doc** in the same
  pull request (a line in a doc that exists, or a new doc when it is plain which one). When
  choices are open that the operator can answer one by one in a comment, it stays T2 however
  many there are: ask them on the issue and write each answer into that doc. Replacing a
  documented behaviour, a rule, a gate or a dependency's behaviour that no person decided is T3.
- **T3 behaviour change**: the change needs a design of its own, a separate document: it spans
  several areas, leaves choices open that depend on each other, or has alternatives a person
  has to weigh. A short design in a feature branch, approved by a person, comes first.
- **T4 new concept**: something the product did not have (a new row in the area table, a new
  term in the architecture overview, a new public API family). A full design comes first, and
  you draft it only when a person asks.
- **T5 factory** (when `factory.yml` has it): the factory's own rules, the files under the
  tier's `paths` (its config, the merger, the review, the triage and design prompts, the CI
  template, the factory skill). A pull request that changes one of them is T5 whatever its
  issue says: a person approves it, its review adds the `factory_consistency` lens, and the
  `factory-replay` check runs the changed rules on the repository's history. For each row that
  changed, add one line to the description, then retry the `factory-replay` job (editing the
  description starts no workflow run): `Replay: #<n> merger: <why>`, `Replay: #<n> triage: <why>`
  or `Replay: #<n> review <model>: <why>`. An issue labelled T5 starts from a short design, as
  a T3 does.

**Tiers only go up.** When you find that a T1 needs a decision the issue does not take (to T2:
ask it on the issue), that a T1 or T2 needs a design document of its own (to T3), or that a T2
or T3 adds a concept, add the higher tier label yourself with a comment that cites the evidence
(`file:line`, the failing test, the review finding), and continue on that tier's path. Never
remove or lower a tier label: only a person in `humans` lowers a tier, and the merger ignores a
lower tier from anyone else. A person who wants an issue triaged again on the current rules
puts the label `factory::for_triage` on it; never set it yourself, it counts only from a
person. An AI review that blocks with `product-shape` says that a behaviour you
changed is written down nowhere: write it into the area's doc in the same pull request. On a
design file it says the design lacks part of its shape: fix the design. It is
no reason to move the issue up: the tier is the triager's call, and the review does not dispute it.

### Tests have a budget

A pull request adds a test for one of three things: the bug it fixes (the failing test you
write first), a point the issue states, or a regression you name in the description
(`regression: <symptom>`). It adds none for a review advisory, and none that repeats what
another test or the build already checks. A test runs the product; a test that reads the
source text for a string does not count as one. When a pull request's test lines outnumber
its product lines, the description says why in one sentence.

### Before you fix a bug

1. **Reproduce it first, on your own instance** of the app, from your worktree. Write the
   failing test before the fix, in the area's tests (each area doc says where under "How to
   check a change"); for a visual bug, a screenshot of the broken state. If you cannot
   reproduce it, do not guess a fix: pass on the issue as `not-reproducible` and say what you
   tried.
2. **Check that it is a bug.** Read the doc of the area the code belongs to (the area table in
   this file), its decisions, and the tests. If a doc, a decision or a test says the
   behaviour is intended, it is not a bug: comment with the reference and pass on it. If the
   docs are silent and the issue states the expected result, fix it as T2 and write that
   behaviour into the area's doc in the same pull request, so the next defect there is T1.
   When two behaviours are reasonable and the issue does not choose, ask the operator on the
   issue with your recommendation; it stays T2 when the answer fits a comment (see Tiers), unless
   it replaces a documented behaviour, a rule, a gate or a dependency's behaviour (T3).

### Questions in the triage comment

On a T2 whose triage comment lists `Questions:`, ask them first: one comment on the issue
with the numbered questions and your recommendation for each, then `crew: needs human`.
Build the parts that do not depend on the answers meanwhile. Write each answer into the
area's doc in the pull request, so the choice is recorded where the next crew reads it.

### The pull request

- Title says what the user sees change. Write the description by the pull request template,
  as `.kcfactory/schema.md`, "How an issue and a pull request are written" says: `**Goal:**`
  (one sentence, the outcome for a user), "Why it matters", "Not a goal", "What changed",
  "How it was checked", "Compatibility". Fill every section; "N/A" with its reason is an
  answer. Write the first three when it opens and do not rewrite them later; the rest follows
  the diff. An issue you open follows the same rule: a title a user would understand, then a
  "What this is about" paragraph with no file name, then the builder's part.
- One issue per pull request, `Fixes #<n>` on its own line. The merger reads the tier from
  the issues it fixes.
- **A change to what users see ships with a screenshot.** When the pull request changes a
  file matching `evidence.screenshot_when` in `factory.yml`, attach an *after* screenshot of
  the screen to the pull request, and a *before* one if the screen existed. The merger does
  not merge it without an image in its description or a comment. You attach them yourself:
  take each shot with the project's own browser tool (Playwright, for example), open the PNG
  and look at it (the screen under test, no token, key or sign-in page), then attach them
  from your worktree with `ee-crew picture <pull request> --state after --caption "<what
  the screen is and what to look at>" <after> [--state before --caption "<...>" <before>]`. Each
  picture gets its own `--state` (`before`, `after`, or `only` for a new screen) and `--caption`,
  which says when the data is a fixture. It stores each picture as your crew (PNG, JPEG, GIF or
  WebP, at most 10 MB, at most 4): on GitLab as an upload of the project, on GitHub, which has no
  upload, as a file `pr-<n>/<name>` of the repository's `factory/pictures` branch, linked at the
  commit that wrote it (#541). It adds each to the pull request's description under
  "Screenshots" as `- **<state>**, <caption>: <picture>`, a "before" above its "after"; it
  refuses a file name the section already holds, and prints `OK picture: ...` and the
  pictures' lines. The AI review reads every picture and checks it against what the
  description claims (#500). An `ee-crew` older than that refuses `--state` as a file that does
  not exist: then attach with `ee-crew picture <pull request> <after> [<before>]` and write the
  state and the caption into each picture's line of the description yourself. Use no other upload command: the gateway refuses a file sent with `-F
  file=@...`. Never commit a picture to your pull request's branch or link one from another
  commit (`/-/raw/<sha>/...`, `/-/blob/...`, `/blob/<sha>/...`): nobody sees it, and the merger
  counts only a picture that opens as an image and is an upload of the pull request, or on
  GitHub a file of `factory/pictures` that `ee-crew picture` wrote. Never ask a person to attach a picture you took. When you cannot take a shot (the
  browser does not start) or `ee-crew picture` is refused, say so in one comment on the issue,
  quote the command and its answer word for word, and set `crew: needs human` at once.
- A change to an area's behaviour updates that area's doc in the same pull request. The
  `factory-docs` check fails on links, paths and line citations that no longer resolve (and,
  where it is told to, on any line citation into a file the pull request changes: cite a
  function, a heading or a CI job instead), and
  when the area table here and `areas` in `factory.yml` differ.
- The repository's checks green locally before you push.

### Feature branches

- An issue can name a feature branch on its own line: `Feature branch: feature/<name>`. For
  such an issue, create your worktree from `origin/feature/<name>`, not from the default
  branch, and open the pull request **into `feature/<name>`**. The feature's design lives on
  that branch, in the designs folder (`designs.dir` in `factory.yml`). Do what your step of
  the design asks, no more.
- Write `Fixes #<n>` in the body as usual. The forge does not close issues for a merge into a
  feature branch; the merger closes them when it merges.
- With `designs.step_checks` in `factory.yml`, a step's pull request needs only those checks
  of its tier and merges without a person, unless it changes `factory.yml` or a design; the
  feature's pull request into the default branch gets every check and a person's approval
  (on GitHub with one person in `humans`, who opens it, GitHub allows no approval: that person
  merges it through the ruleset's bypass once the merger's only refusal left is that approval (its note asks only for a person's approval: `needs a person's approval` or `only a person ships a whole feature`), #2).
- Never open a pull request from a feature branch into the default branch: a person does
  that when the whole feature is ready. When the last step issue of a feature is closed,
  tell the person: comment on the T3 or T4 issue that every step is merged into `feature/<name>`
  and the feature is ready for its pull request into the default branch, and label it
  `crew: needs human`. Otherwise nobody learns that the feature waits. Give the person a
  ready description for that pull request in the same comment: the design and each step
  pull request by number, `Fixes #<T3 or T4 issue>`, and every screenshot the step pull requests
  carried (their upload links), because the reviews of the feature pull request check the
  new UI against its own description.
- Never change the design on a feature branch yourself. If a step cannot be done as
  designed, say why in the issue and label it `crew: needs human`.

### Designs (T3, T4, T5)

- **Never start T3, T4 or `tier::5` code without an approved design.** Such an issue with no
  design on a feature branch waits (T5: a short one; a pull request that is T5 only by its
  paths needs none): ask in the issue who designs it, and label it `crew: needs human`.
- Every design has one shape: the sections Summary, Motivation, Goals, Non-goals, Terms,
  Design, Decisions, Steps, Backward compatibility, Security considerations, Alternatives
  considered, Open questions and Code references, in that order (`.kcfactory/schema.md`, "The
  shape of a design"). A T3 design keeps each section short; a T4 design is full and also
  names the new area and its doc. For T4 the design merges first, then the new area doc (its own merge
  request into the feature branch, with the area table row in this file and `areas` in
  `factory.yml`), then the steps.
- Draft a design only when a person in `humans` asks for it in the issue. Draft it as one
  pull request into the feature branch they name (`feature/<name>`; create the branch from
  the default branch if it does not exist) that changes only the designs folder
  (`designs.dir` in `factory.yml`). Its `## Steps` section lists the steps, at most 24. Each
  is one pull request, isolated, and its "done" is checked by running something; a design of
  its own or a trial with people is never a step. Each step becomes an issue a crew builds
  alone, with no person watching.
- A person approves the design pull request (the designs folder is in `gate_paths`). After
  it merges, open one issue per step, each with `Feature branch: feature/<name>` on its own
  line, `Part of #<n>` for the T3 or T4 issue, and the step it does. Do not open them
  earlier. A step issue needs no `scope.label` and no tier label, even in own mode: the
  crew takes it on the strength of the approved design, and the triager leaves it alone.
- With Issue Radar EE a person may write the design in a chat of their own instead. Then the
  design is on `feature/<name>` without a pull request, and the person opens the step issues
  themselves when they hand the design over, each with a tier label. A design on a feature
  branch is yours to build only through such a step issue: never start from the design alone,
  and never open step issues for a design a person wrote.
- The T3 or T4 issue stays open until the feature reaches the default branch: refer to it as
  `Part of #<n>` in the design and step pull requests, never `Fixes #<n>`, because the
  merger closes the issues a merge into a feature branch fixes.

### Merging

- **Never merge, and never turn on auto-merge.** You do not have the rights, and trying
  wastes a turn. The merger merges a green pull request on its own.
- The merger refuses, and explains in a comment, when: a check the tier needs is not green or
  did not run (except a review that ended as an infra failure while another review model
  passed on the same head), a review thread is open, the pull request is labelled `crew: needs human` or
  `hold`, a screenshot is missing, the diff touches a gate path (`gate_paths` in
  `factory.yml`), or the tier is not merged alone. A gate path and such a tier need a
  person's approval; say in the body why the path had to change.
- **The merge result is tested too** (#240, on GitHub #542): when the target branch moved since
  your workflow run ran, the merger runs the `repo-wide-merge` job again (the `repo_wide` tests on your
  pull request merged into the target as it is now) and merges only when it passes there. When
  it fails, the merger's comment names the tests: fix them on your branch.
- **The default branch is red** while an issue labelled `factory: main red` is open: the
  merger merges nothing into it and says so once on each waiting pull request. Do not chase a
  red check your change did not cause; fixing the default branch is that issue's work, and it
  closes when the default branch is green again. In own mode that issue's `scope.label` counts
  though the merger, not a person, put it on (`merger` in `factory.yml`), so its fix is yours.
  The fix keeps `Fixes #<that issue>` (that is what puts it in scope). When the push closes the
  issue before the branch is green, the merger reopens the same issue instead of opening a
  second one (#503, on GitHub #543); only its own "green again" closes it for good.

### Review feedback

- A merger comment, a red check, an unresolved thread and an AI review ending in
  `VERDICT: BLOCK` are all review feedback on your pull request: fix what is real, push,
  and reply in the thread. Rebut a false positive with evidence instead of complying with it.
- **Record what you did with each AI review finding** in one comment per round, so the next
  review round does not raise it again. The comment starts with the marker line and has one
  line per finding, plus quoted lines with the evidence for a rebuttal:

  ```
  <!-- factory-disposition head=<full sha of the head the review judged> -->
  - **fixed** `<file>:<line>` <the finding's headline>: fixed in <full sha>
  - **rebutted** `<file>:<line>` <the finding's headline>
  > <why it is not a defect, with the file:line that shows it>
  ```

  The review reads only the marker, the `- **...**` lines and the `> ` lines, and only from
  you (the pull request's author) and from people in `humans`. Your rebuttal never covers a
  security, crash, data-loss, corruption or removed-guard finding: those come back until the
  code changes or a person rules on them.
- An AI review block is cleared by an override comment for the current head:

  ```
  /factory override ai-review <full 40-character head sha> <class> [model=<model>]: <reason>
  ```

  The class is one of `false-positive`, `not-applicable`, `pre-existing #<issue>`,
  `infra-failure <https job URL>`, `deferred #<open issue>` and `owner-decision`; the reason is
  20-500 characters; `model=` (one of `review.models`) clears only that model's review, without
  it both. A person in `humans` may use any class. A person's line in any other wording counts too, as `owner-decision`: the full head sha and some words are enough (`/factory override ai-review <sha>: go on`), so a mistyped class costs no second comment. A line with a `<placeholder>` left in, with only a class and no words after it, or with a `model=` that is not a review model, does not count. The review's comment ends with such lines ready up to the reason for the three classes that need no argument (`owner-decision`, `false-positive`, `not-applicable`), the forms of the three that need one (`pre-existing #<issue>`, `deferred #<issue>`, `infra-failure <job URL>`) with when each fits, and one line without `model=` when both reviews block the head (#86); each blocking finding there starts with two to four plain sentences for the person who decides.
- **You may override your own block only as `false-positive`**, only when you are sure the
  finding is wrong and the reason gives the evidence (`file:line`), and only when no blocking
  finding of that review is a security, crash, data-loss, corruption or removed-guard finding,
  or a product-shape, one-way design door, missing-screenshot (evidence-gap) or
  picture-against-its-claim (evidence-mismatch) one: the merger
  reads the review's anchors and ignores your override otherwise. Say in the merge
  request that you overrode, and why. Any other case is a person's call.
- After an override, propose the rule that would have prevented the false positive in
  `.kcfactory/review-calibration.md`, in its own pull request, citing the case; it lands only
  when a person approves it.
- **Two rounds, then a person.** When one review lens blocks the same place in two rounds in
  a row (`review.max_rounds` in `factory.yml`), stop fixing: label the issue
  `crew: needs human` and say what is stuck.
<!-- factory:end -->
