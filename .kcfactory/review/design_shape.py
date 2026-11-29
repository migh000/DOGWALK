"""The shape of a design (#222, `factory/schema.md`, "The shape of a design").

Which of the sections a design file lacks, and which it has out of order. Only `## `
headings outside code fences count; a heading matches a section by its name, case and
trailing punctuation aside. `prepare.py` writes the result for each changed design file into
`design_shape.md`, and the review's `design_doc` lens reports each line as a finding.
Standard library only.
"""

from __future__ import annotations

import re

SECTIONS = ("Summary", "Motivation", "Goals", "Non-goals", "Terms", "Design", "Decisions", "Steps",
            "Backward compatibility", "Security considerations", "Alternatives considered",
            "Open questions", "Code references")


def _key(name: str) -> str:
    # A plain scan from the end, not a regex: a heading is text from the merge request, and a
    # long run of spaces or punctuation before another character must not cost more than its
    # length (review of !263).
    end = len(name)
    while end and (name[end - 1].isspace() or name[end - 1] in ":.?!"):
        end -= 1
    return name[:end].strip().casefold()


def headings(text: str) -> list[str]:
    """The `## ` headings of *text*, in order, outside fenced code blocks."""
    out, fence = [], ""
    for line in text.splitlines():
        stripped = line.lstrip()
        m = re.match(r"(`{3,}|~{3,})", stripped)
        if m:
            if not fence:
                fence = m.group(1)[0] * len(m.group(1))
            elif stripped.startswith(fence):
                fence = ""
            continue
        if not fence and line.startswith("## "):
            out.append(line[3:].strip())
    return out


def check(text: str) -> list[str]:
    """One line per problem: a section that is missing, or one that comes too early."""
    known = {_key(s): s for s in SECTIONS}
    seen = [known[_key(h)] for h in headings(text) if _key(h) in known]
    problems = [f"missing section: ## {s}" for s in SECTIONS if s not in seen]
    order = [s for s in SECTIONS if s in seen]
    first = []
    for s in seen:
        if s not in first:
            first.append(s)
    for i, s in enumerate(first):
        if s != order[i]:
            problems.append(f"out of order: ## {s} comes before ## {order[i]}")
            break
    return problems


OLD = "old design: advisory"
HELD = "held to the shape"
#: #504: a design a merge request into a feature branch brings in byte for byte as the default
#: branch has it (a sync of the default branch): it was reviewed there, so the lens only advises.
UNCHANGED = "from the default branch unchanged: reviewed there, advisory"


def held(target_text: str | None) -> bool:
    """Whether a changed design is held to the shape (the owner on !263): a file the merge
    request adds (no copy on the target branch), or one that holds the shape there. A design
    on the target that does not hold it is an old design, and the lens only advises on it."""
    return target_text is None or not check(target_text)


def report(files: dict[str, str | None], targets: dict[str, str | None] | None = None,
           reviewed: set[str] | frozenset[str] = frozenset()) -> str:
    """The text of `design_shape.md` for {path: content}; a deleted file (None) is skipped.
    *targets*: {path: content on the target branch, None when the file is not there}; each
    file then gets the line `old design: advisory` or `held to the shape`. Without it every
    file is held. *reviewed*: the paths whose content equals the default branch's copy on a
    merge request into a feature branch (#504); they get `from the default branch unchanged`."""
    lines = []
    for path, text in files.items():
        if text is None:
            lines.append(f"{path}: deleted")
            continue
        problems = check(text)
        lines.append(f"{path}: " + ("every section, in order" if not problems else f"{len(problems)} problem(s)"))
        mark = UNCHANGED if path in reviewed else HELD if held((targets or {}).get(path)) else OLD
        lines.append(f"- {mark}")
        lines += [f"- {p}" for p in problems]
    return "\n".join(lines) + "\n"
