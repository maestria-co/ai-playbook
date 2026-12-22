---
last_executed: 2026-12-22T00:04:29Z
triggered_by: context-review (dogfooding run)
---

## Summary

- **Structural conformance:** pass — 0 errors, 0 warnings
- **Context shape:** `project` — written during this run; the node had no key
- **Pure copies:** `META.md` and `check-context-layout.sh` already in sync
  with the installed template (`./install.sh --claude` run immediately prior)
- **Reviewed:** `overview.md`, `architecture.md`, `standards.md`,
  `workflows/pull-requests.md`. `domains/` absent by design — conditional,
  and this repo has no rich domain vocabulary
- **Changes made:** yes
- **Files updated:**
  - `.context/overview.md` — was an unfilled template; written from evidence
  - `.context/standards.md` — three placeholder sections filled from real code
  - `.context/architecture.md` — stale skill count, new oracles, shipped pairs
  - `.context/cache/context_update.md` — created

## Reported, not fixed

- `CLAUDE.md` claims `context_template/` and `build-guide/` at the repo root.
  Neither exists; the template lives at `skills/_shared/context_template/`.
  Outside this skill's write scope (`.context/` only), so reported rather than
  edited. The index-drift check in `validate.py` misses it because its regex
  matches backticked `.md`/`.py`/`.sh` paths, not bare directory names.
- Task-id convention and reality disagree: `standards.md` declares `MKT-####`
  while six folders use `mje####`, including the active `mje0008`. Needs a
  human decision, not a mechanical rename.
