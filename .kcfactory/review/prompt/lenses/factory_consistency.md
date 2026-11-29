FACTORY CONSISTENCY (T5: a change to how the factory itself works). The factory's rules live
in several places that must agree: `factory.yml`, `factory/schema.md`, the factory section of
`AGENTS.md`, `templates/` (and `templates/agents-factory-section.md`), the triage, design and
review prompts, the merger's and the review's code (`factory/`, `merger/`, `review/`), the
installed copies in `.factory/`, and the factory skill (`skills/kirocrew-factory/`). For each
rule the diff adds or changes, find every other place that states it (grep the repository, not
only the diff). A candidate, blocking with anchor `broken-contract`, is:
- a rule stated in more than one place that does not say the same thing in all of them: name
  each place with its line and the two wordings;
- a text that says the factory does something the code does not do, or code that enforces
  something no text states: name the text line and the code line;
- a template and this repository's own copy of it (`templates/triage-prompt.md` and
  `.factory/triage-prompt.md`, `templates/agents-factory-section.md` and `AGENTS.md`) that
  differ in a rule, unless the merge request's description says why;
- a new or changed rule with neither a test that checks it nor a line in `factory/schema.md`;
- a change that contradicts a decision on record (an issue, `factory/schema.md`, a design in
  `docs/designs/`) without naming that decision in the description.
Wording, order and examples that differ while the rule is the same are not candidates. A
candidate needs both places named, so the author can make them agree.
