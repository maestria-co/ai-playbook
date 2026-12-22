# Coding Standards & Conventions

> **Instructions:** This file defines the coding standards, naming conventions, error handling patterns, and code style requirements for this project. All code written must follow these standards.

---

## Task ID Convention

All tasks in this repository use the following ID pattern:

**Format:** `MKT-####`
- Prefix: `MKT-` (uppercase)
- Number: 4-digit zero-padded (0001, 0002, etc.)
- Separator: hyphen

**Examples:**
- MKT-0001
- MKT-0002
- MKT-0042
- MKT-0150

**Next available ID:** Check `.context/tasks/` and use the next sequential
number. Count only `MKT-` folders — the `mje####` folders predate this
convention and are not part of the sequence.

**Historical exception.** `mje0003`–`mje0008` were created before `MKT-####`
was settled (2026-12-22) and keep their names: the branches, plan references
and merged PR bodies that cite them would all break on a rename. New tasks use
`MKT-####` without exception.

**Folder structure:**
- `.context/tasks/MKT-####/plan.md`
- Branch naming: `feature/MKT-####-description` or `bugfix/MKT-####-description`

---

## Naming Conventions

Derived from the files actually in the repo, and enforced by
`scripts/validate.py` where noted.

| Artifact | Pattern | Example |
|---|---|---|
| Agent definition | `agents/<role>.agent.md`, kebab-case | `agents/code-researcher.agent.md` |
| Skill | `skills/<name>/SKILL.md`, kebab-case folder | `skills/context-review/SKILL.md` |
| Skill sidecar | `skills/<name>/references/<topic>.md` | `references/code-patterns.md` |
| ADR | `.context/decisions/ADR-NNN-<slug>.md`, 3-digit | `ADR-002-level-4-ai-engineering.md` |
| Task folder | `.context/tasks/<TASK-ID>/plan.md` | `.context/tasks/MKT-0001/plan.md` |
| Shared material | `_shared/` under `agents/` or `skills/` | `skills/_shared/conventions.md` |

**Name a flag for the state it turns on.** `must_execute`, never
`skip_execute_check`; `secureCookies`, never `disableSecureCookies`. Never
apply `!` to an already-negative name. This is True North's Least
Astonishment rule and it is not optional — if a name needs a "not" to read
right, rename it.

**Required frontmatter.** Every agent declares `name`, `description`, and
`model`; `model` must be in `ALLOWED_MODELS` in `scripts/validate.py`. Every
specialist agent carries `## Behavior Tiers`, `## Anti-Rationalization`,
`## Scope Guard`, and `## Constraints`. Both are CI errors, not conventions.

## Error Handling

**Exit codes are the contract.** Zero means pass, non-zero means fail. Every
check in this repo is consumed by CI or a git hook, so a check that cannot
fail is not a check.

**A command that ran nothing must fail, not pass.** This is the repo's most
expensive recurring bug, observed seven times across unrelated tools:
`claude plugin eval` exits 0 when gated behind early access; `jest -t` with a
pattern matching nothing exits 0 having skipped every test; `core.hooksPath`
pointing at a missing directory runs no hooks silently; a pre-flight guard
looking for one filename found nothing and reported "proceed". Assert on a
measurement — a count, a parsed result — never on the absence of a complaint.

**Shell checks report, then total.** `check-context-layout.sh` prints one
`ERROR: ` or `WARN: ` line per finding and exits on the error count. Callers
parse those prefixes, so the format is an interface — do not reword it
casually.

```bash
err()  { echo "ERROR: $*"; errors=$((errors + 1)); }
warn() { echo "WARN: $*"; }
```

**Collect findings, then print.** `validate.py` accumulates `errors` and
`warnings` lists and prints at the end. Do not exit early from a check: a
caller wants every finding in one run, and an early exit hides the rest.

**Report the cause, not just the symptom.** When a subprocess cannot run,
catch it and say so. An unhandled traceback escapes before the collected
findings print, discarding the one line that named the cause.

**Never fail a consumer's build over an absent upstream.** The spec-version
comparison stays quiet when no template is installed, because a CI runner has
no kit. Staleness is caught on a developer machine instead — a real limit,
written down rather than glossed.

## Code Style

**Python: stdlib only.** `scripts/validate.py` imports nothing external, so CI
needs no `setup-python` step and no dependency is in the supply chain. Keep it
that way — a new import is a decision, not a convenience.

**Shell: plain `sh`.** `check-context-layout.sh` ships to consumer repos of
any language, so it assumes no python, node, or toolchain. Test a `.git` with
`-e`, never `-d` — a worktree and a submodule both use a `.git` *file*.

**Module-level constants, uppercase, at the top.** `ALLOWED_MODELS`,
`SHIPPED_PAIRS`, `PROMOTE_AT_LINES`. A threshold belongs in a named constant,
never inline — a rule without a number is not enforceable.

**Comments carry the why, and the incident.** Several comments in this repo
name the date and the specific failure that motivated the code. That is
deliberate: a rule whose reason is recorded survives a future "consistency
fix" that would otherwise flatten it.

**One implementation per rule.** The `.context/` layout rules live only in
`scripts/check-context-layout.sh`; `validate.py` shells out and parses its
output rather than restating them. Where a file must ship twice, register the
pair in `SHIPPED_PAIRS` so CI asserts the copies are byte-identical.

**Point at the canonical doc, do not restate it.** Four files once listed what
belongs in `.context/` and they disagreed. The spec is `.context/META.md`
section 2; everything else links to it.
