# Designs

One file per design, named `<YYYY-MM-DD>-<topic>.md`. The repository owner approves each design on its pull request before the work starts ([decisions](../decisions.md#designs-go-in-docsdesigns-and-the-repository-owner-approves-them)).

A step's pull request into its `feature/*` branch merges once `check`, `factory-docs` and the AI reviews are green, with no approval, also when it changes `project.godot`, `export_presets.cfg` or a workflow. Only a step that changes `factory.yml` or this folder waits for a person. The feature's pull request into `main` keeps every check and gate path and needs the owner's approval (`factory.yml`, `designs.step_checks`; [decision](../decisions.md#steps-into-a-feature-branch-merge-on-green-checks)).
