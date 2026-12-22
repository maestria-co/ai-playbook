---
context_shape: project
---

# Project Overview

> **Instructions:** Read this file before starting any task. Update it when you discover facts about the project that aren't captured here. Keep it high-level — this is the "big picture" document.

---

## Project Name

agent-defs — published as `maestria-co/ai-playbook`

## One-Sentence Description

A reusable kit of agent definitions, skills, and project-context scaffolding
that gets installed into other repositories so AI coding agents start every
task informed.

## Purpose & Goals

AI agents start each session with no memory of a codebase. Reconstructing the
non-obvious parts — why a decision was made, which conventions are real, where
the pitfalls are — costs hours of context per task and is redone every time.

This repo is the durable half of that: role definitions for a fleet of agents,
composable skills they invoke, and a `.context/` template they maintain in the
repos they work on. **It is installed into consumer repos, not run as a
service** — the product is the definitions themselves.

Current direction is "Level 4 AI engineering": a change counts only if it adds
or strengthens a pass/fail signal that runs without a human. See
`.context/decisions/ADR-002-level-4-ai-engineering.md`.

## Tech Stack

| Layer | Technology |
|---|---|
| Language | Markdown (the artifacts), Python 3 and POSIX sh (the tooling) |
| Framework | None — consumed by Claude Code and GitHub Copilot CLI |
| Database | None |
| Auth | None |
| Hosting / Infra | None. Distributed by `./install.sh` into `~/.claude` or `~/.copilot` |
| CI/CD | GitHub Actions — `.github/workflows/validate.yml`, plus `.githooks/pre-push` locally |
| Testing | `scripts/validate.py` (structural), `scripts/test-check-context-layout.sh` (17 fixtures) |
| Key libraries | None. Python is stdlib-only and the shell scripts are plain `sh`, so CI needs no setup step |

## Architecture Overview

Definitions, not a running system. `install.sh` copies `agents/` and `skills/`
into the target tool's home, translating agent frontmatter per tool. Skills
resolve from that installed location, which is why `find-context-template`
probes `~/.copilot` then `~/.claude` rather than a repo path.

A task flows Manager → specialists, with `.context/tasks/<id>/plan.md` as the
durable handoff that survives a context reset. Full detail, including the
two-oracle verification split, is in `.context/architecture.md`.

## Key Directories

| Path | What lives here |
|---|---|
| `agents/` | 11 `*.agent.md` role definitions; `_shared/` holds conventions and the handoff protocol |
| `skills/` | 44 skills, one folder each with a `SKILL.md`; `_shared/context_template/` is what ships to consumer repos |
| `scripts/` | `validate.py`, `check-context-layout.sh`, its fixture suite, and the Copilot task-state library |
| `.githooks/` | `commit-msg` and `pre-push`, enabled per clone via `core.hooksPath` |
| `.github/` | The CI workflow and the Copilot CLI hook config |
| `recipes/` | End-to-end worked examples for humans |
| `.context/` | This repo's own project context |

There is no `src/`, `tests/`, or `docs/` — the artifacts are Markdown at the
paths above, and the tests are the two scripts named under Tech Stack.

## Team Conventions

**Task ID Pattern:** `MKT-####` — see `.context/standards.md`.

**Decided 2026-12-22: `MKT-####` is the format going forward.** Six folders
predate the decision and use `mje####` (`mje0003`–`mje0008`), including the
in-flight `mje0008`. They stay as they are — renaming an in-flight task folder
breaks the branch names, plan references and PR bodies that already cite it.
Treat `mje####` as historical, never as a template for a new task.

**Coding Standards:** See `.context/standards.md`.

**PR format:** See `.context/workflows/pull-requests.md`.

## Current State

Active and in use. The fleet is 11 agents and 44 skills, with 6 ADRs recorded.

Work in progress is the Level 4 push tracked in
`.context/tasks/mje0008/plan.md`. Landed so far: a structural validator
running in CI, the `.context/` layout spec with a shared checker and fixtures,
and the `context_shape` split that lets a non-project node stop failing the
spec. Next is Phase 2 — acceptance criteria that carry machine-checkable
evidence, so an agent cannot tick its own box by self-assessment.

## Known Constraints

- **Free tier only.** The repo is public, so Actions minutes are unlimited.
  Anything that costs money needs an explicit decision — see
  `.context/decisions/ADR-003-eval-cost.md`.
- **Two consumer tools.** Agent frontmatter differs between Claude Code and
  Copilot CLI, so `install.sh` translates it. A change that assumes one tool
  breaks the other.
- **Installed files are generated output.** Editing `~/.claude/agents/` is lost
  on the next install; change the source here and reinstall.
- **`claude plugin eval` is gated** behind early access, which blocks the
  behavioral-eval phase. See `.context/decisions/ADR-004-eval-harness.md`.
- **Two hook systems by necessity** — Copilot CLI hooks in
  `.github/hooks/hooks.json`, git hooks in `.githooks/`. Deliberately no
  Claude Code hooks; enforcement belongs in CI.

## Links

- Repo: https://github.com/maestria-co/ai-playbook
- Docs: `README.md`, `QUICK_START.md`, `TROUBLESHOOTING.md`, `skills/GUIDE.md`
- Issue tracker: GitHub Issues
- CI/CD: https://github.com/maestria-co/ai-playbook/actions
