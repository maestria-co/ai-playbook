---
name: initialize-repo
description: >
  Automates the setup of `.context/` for a new project. Use this skill whenever
  someone mentions setting up a new repository, onboarding a project to the agent
  system, bootstrapping context, or when you detect a project has no `.context/`
  directory. Also use when someone says "initialize", "set up", or "configure" in
  relation to project context, or when installing the skill kit for the first time.
  Skip only when `.context/` already exists and is populated — in that case use
  `context-review` instead.
user-invocable: true
---

# Skill: Initialize Repository

## Purpose

Set up the `.context/` knowledge base for a project so that AI agents and developers
start every task informed. This skill runs once per repository. It detects the project's
characteristics, copies the context template, populates it with inferred details, and
configures AI tool integration files.

If `.context/` already exists with content, do not overwrite — use `context-review` instead.

---

## Pre-flight Checks

**Check 1 — Verify no existing context**

Do not decide this on one filename. A repo whose overview is named something
else reads as uninitialized and gets a second, competing set of context files.
Check for **any** of these three signals:

```bash
find .context -maxdepth 2 -name '*.md' \
  \( -path '*/decisions/*' -o -name 'decisions.md' \
     -o -path '*/standards/*' -o -name 'standards.md' \
     -o -name 'overview.md' \) 2>/dev/null | head -5
```

- If it prints **anything** with content beyond placeholders → **Abort.**
  Report: "`.context/` already exists. Use `context-review` to update it."
- If it prints nothing, or every hit contains only `[PLACEHOLDER]` markers →
  proceed.

`decisions` and `standards` are the load-bearing signals: a repo that has
recorded a decision or written down its conventions is initialized, whatever
its overview file is called. Checking several paths instead of one costs
nothing and removes the failure mode where a guard passes by finding nothing.

**Each signal matches both shapes, because a drifted repo is exactly the repo
this guard has to catch.** The drift table in this PR lists `auth-api` with
`standards` promoted to a folder *and* `decisions/` collapsed to
`decisions.md` — inverted from the template on both counts. A probe that only
looked for `.context/decisions/*.md` and `.context/standards.md` would find
nothing there, leaving `overview.md` as the sole surviving signal and the
guard single-signal again in the one repo where it matters most.

One `find` with quoted patterns, rather than a list of `ls` globs, for the
same reason: in `zsh` an unmatched glob aborts the whole command, so
`ls .context/decisions/*.md .context/decisions.md` prints nothing when only
the collapsed file exists — a guard that passes by finding nothing, caused by
the shell. `find` does its own matching, so no pattern can abort it.

**Each signal probes both shapes, because a drifted repo is exactly the repo
this guard has to catch.** The drift table in this PR lists `auth-api` with
`standards` promoted to a folder *and* `decisions/` collapsed to
`decisions.md` — inverted from the template on both counts. Probing only
`.context/decisions/*.md` and `.context/standards.md` would find nothing
there, leaving `overview.md` as the sole surviving signal and the guard
single-signal again in the one repo where it matters most. These globs match
either shape, so promotion and collapse both still register.

**Found 2026-11-25 in this repo.** Its overview was named
`.context/project-overview.md`, so the old single-filename check found nothing
and reported "proceed" against a `.context/` holding six ADRs, eleven task
folders, and a populated `standards.md`. Following the skill literally would
have written a second overview file next to the real one — and broken this
skill's own constraint against overwriting populated context.

**Check 2 — Locate the skill kit template**

Find the `context_template/` directory using the **find-context-template** skill.

Detection approach (safe pattern):

```bash
template_dir=""
if [ -d ~/.copilot/skills/_shared/context_template/ ]; then
  template_dir=~/.copilot/skills/_shared/context_template
elif [ -d ~/.claude/skills/_shared/context_template/ ]; then
  template_dir=~/.claude/skills/_shared/context_template
fi
```

Check locations in order:

1. `~/.copilot/skills/_shared/context_template/` (Copilot install)
2. `~/.claude/skills/_shared/context_template/` (Claude Code install)
3. Ask the user for the path

- If found → note the path and verify it contains required files (see **find-context-template** skill)
- If not found → **fall back** to generating files from scratch using the structure in Step 2

**Security note:** Do not use nested command substitution like `$(realpath ...)` — use direct tilde expansion or `cd` + `pwd` for path resolution.

---

## Execution Steps

### Step 1 — Detect Project Characteristics

Scan the project to identify its stack. Check these files:

| File                                  | Detects                                            |
| ------------------------------------- | -------------------------------------------------- |
| `package.json`                        | Node.js — framework, test runner, key dependencies |
| `requirements.txt` / `pyproject.toml` | Python — framework, testing library                |
| `*.csproj` / `*.sln`                  | .NET — framework, target version                   |
| `pom.xml` / `build.gradle`            | Java/Kotlin — framework, build tool                |
| `Cargo.toml`                          | Rust — edition, key crates                         |
| `go.mod`                              | Go — module path, dependencies                     |

Also scan:

- **Top-level directory structure** — identify feature-based vs. layer-based organization
- **3–5 representative source files** — infer naming conventions, code style, error handling patterns
- **2–3 test files** — identify test framework, mocking approach, file naming pattern
- **`.github/workflows/`** or other CI config — identify CI/CD pipeline
- **Git history** — `git log --oneline -20` for recent activity; `git branch -a` for branching patterns

Record findings. These feed into Step 3.

### Step 2 — Create Directory Structure

Create the following directories:

```bash
mkdir -p .context/{decisions,retrospectives,tasks,workflows}
```

`workflows/` is always created — every repo needs a documented PR format (see Step 3a).
Add `branching.md` and `ci-cd.md` alongside it only if the project has non-obvious
workflows (complex branching, multi-step CI).
If the project has a rich domain with many entities or project-specific terminology, also create `.context/domains/`.

**Create only the folders named above** — the four in the `mkdir`, plus
`domains/` when the project warrants it. The full layout spec is the table in
the template's `context/META.md`, which is copied into the repo in Step 3.

The part that matters at init time: do **not** create `standards/`, `testing/`, or `architecture/` as folders here,
however much content the repo seems to warrant. Those are promoted later by
`context-maintenance` when a file passes 300 lines. Splitting at init time
produces four near-empty files instead of one useful one, and it is how six
repos ended up with six different shapes.

### Step 3 — Copy and Populate Files

**Universal files (copy verbatim from template):**

- `META.md` — kit-owned. Replaced wholesale on every spec upgrade, so nothing
  repo-specific may be written into it (ADR-007)
- `README.md` — the repo-owned counterpart, shipped as a stub. This is where
  anything specific to *this* repo's `.context/` goes. Leave its `TODO`
  markers if there is nothing to say yet; do not delete the file
- `decisions/README.md`
- `decisions/ADR-001-example-decision.md`
- `retrospectives/README.md`

### Step 3a — Populate `workflows/pull-requests.md`

Copy `workflows/pull-requests.md` from the template, then fill in its **Repo Configuration**
table from observed evidence. Do not guess — derive each value:

| Setting | How to derive |
| --- | --- |
| Ticket prefix | Most frequent `[A-Z]+-[0-9]+` token across branches, tags and commit subjects. If none exists, ask the human rather than inventing one. |
| Ticket number format | Digit count and zero-padding of the matches found above (`MAE-0009` → 4 digits, zero-padded). |
| Default target branch | `dev`/`develop` if present on the remote, else `main`. |
| Secondary integration branch | `dev` if it exists and is not already the default, else _none_. |
| Tracker | From repo config, README, or ask the human. |

```bash
# ticket prefix and format
{ git branch -a --format='%(refname:short)'; git tag; git log --format='%s%n%b' -500; } \
  | grep -oiE '[A-Z]+-[0-9]+' | tr 'a-z' 'A-Z' | sort | uniq -c | sort -rn | head
# integration branch
git branch -r --format='%(refname:short)' | grep -E 'origin/(dev|develop)$'
```

Also replace the `<PREFIX>` placeholder in the Step 2 fallback command with the resolved
prefix, and swap the illustrative worked example for a real PR from this repo if one exists.

**Project-specific files (generate from Step 1 scan):**

| File                                    | Generation approach                                                                                                         | Don't duplicate                                                                |
| --------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------ |
| `overview.md`                           | Infer from manifest + directory structure. Leave `<!-- TODO -->` for unknowable fields (business goals, compliance). **Keep the template's `context_shape: project` frontmatter.** | —                                                                              |
| `architecture.md`                       | System structure: layers, data flow, key integrations, where it runs. Structural — not code style, not decisions.           | Don't repeat tech stack from `overview.md`                                     |
| `standards.md`                          | Code style, naming conventions, error handling, structural patterns. Read 3+ source files. Use real file names as examples. | Don't describe what the code does — that's `architecture.md`                   |
| `testing.md`                            | Test framework, how to run tests, file naming, mocking approach. Read 2–3 real test files.                                  | Don't duplicate file paths already in `standards.md`                           |
| `decisions/ADR-001-example-decision.md` | Replace the example with 1–2 real architectural choices visible in the codebase. Keep the ADR format exactly.               | Don't re-document patterns in `standards.md` or structure in `architecture.md` |

### Step 4 — Configure AI Tool Integration

**For Claude Code — create or update `CLAUDE.md`:**

If `CLAUDE.md` does not exist, copy it from the template:

```
~/.copilot/skills/_shared/context_template/CLAUDE.md → CLAUDE.md
```

Then fill in the `[Project Name]` and brief description placeholders.

If `CLAUDE.md` already exists, add at the top (preserve existing content):

```markdown
## Project Context

See @.context/overview.md for project overview and tech stack.
See @.context/architecture.md for system structure, layers, and integrations.
See @.context/standards.md for coding conventions and patterns.
See @.context/testing.md for test framework and patterns.
See @.context/decisions/ for architectural decision records (ADRs).
```

**For VS Code Copilot — create or update `.github/copilot-instructions.md`:**

```markdown
## Project Context

Read `.context/overview.md` for project overview and tech stack before starting any task.
Read `.context/architecture.md` for system structure and integration points.
Read `.context/standards.md` for coding conventions and patterns.
Read `.context/testing.md` for test framework and patterns.
Read `.context/decisions/README.md` for architectural decision records.
```

### Step 4b — Install the Layout Checker

Copy the conformance checker in, so the repo can verify its own `.context/`
without the kit installed:

```
<template_dir>/scripts/check-context-layout.sh → scripts/check-context-layout.sh
```

Copy the migration notes too — without them the repo can be told it is behind
and have nothing describing how to catch up:

```
<template_dir>/migrations/ → .context/migrations/
```

`chmod +x` it and **run it**. A fresh `.context/` must pass — if it does not,
Step 2 or Step 3 left something out, and that is a bug in this run rather than
something to hand the human. Plain sh, so it works in a repo of any language.

The checker reads `context_shape` from `overview.md` to pick its rule set.
This skill only ever initializes a **project** node, which is also what an
absent key means — so a repo initialized here passes whether or not Step 3
kept the frontmatter. Keep it anyway: it is the difference between a node
that declares what it is and one that is merely assumed, and
`initialize-monorepo` and `initialize-workspace` both rely on reading it.

Add it to CI if the repo has one: the layout only stays conformant if
something checks on every push.

### Step 4a — Install the `commit-msg` Hook

Copy the Conventional Commits hook into the target repo as a **tracked** file, so
it travels to everyone who clones. Source it from the template directory resolved
by **find-context-template**:

```
<template_dir>/githooks/commit-msg → .githooks/commit-msg
```

**Install only if you can do so without taking something away.** Check all three
before copying:

```bash
existing_path=$(git config --local --get core.hooksPath)
ls .githooks/commit-msg 2>/dev/null
ls .git/hooks/commit-msg 2>/dev/null
```

| Finding | Action |
|---|---|
| Nothing set, no hook present | Copy the file, `chmod +x`, report it installed |
| `.githooks/commit-msg` already exists | **Do not overwrite.** Report that the repo already has one and leave it alone |
| `.git/hooks/commit-msg` exists | **Do not overwrite.** Report the conflict — the repo has an untracked hook that `core.hooksPath` would disable |
| `core.hooksPath` already set elsewhere | **Stop.** The repo uses husky, lefthook, or pre-commit. Report it; do not change the setting |

Never run `git config core.hooksPath` yourself, and never overwrite a hook you
did not write. Setting `core.hooksPath` replaces `.git/hooks` wholesale, so
changing it silently disables every hook the repo already had. Reporting a
conflict is the correct outcome, not a failure.

The hook file alone does not enforce anything — git only runs hooks it was
pointed at. Print the config command in the output (Step 5) so a human runs it
deliberately. A clone does not inherit `core.hooksPath`, so each clone needs it
once.

### Step 5 — Verification

Confirm all required files exist and are non-empty:

```bash
for f in .context/META.md .context/overview.md .context/architecture.md \
         .context/standards.md .context/testing.md \
         .context/decisions/README.md .context/retrospectives/README.md; do
  [ -s "$f" ] && echo "✅ $f" || echo "❌ $f — missing or empty"
done
```

**Quality bar:** Before finishing, apply the **context-document-guidelines** skill to each
generated file. Each file must pass the quality checklist (specific to this project, contains
real file paths, explains rationale, not generic boilerplate). Files that only contain
placeholder text should be flagged for human completion rather than left as misleading stubs.

---

## Output Format

```
Initialized: .context/ for [project name]

Tech stack detected: [language, framework, test runner]
Files created: [count]
Files with TODOs: [count] — these need human input

Commit hook: [installed | already present, left alone | skipped — reason]

Next steps:
1. Review .context/overview.md — fill in business goals, external links, compliance
2. Commit .context/ and .githooks/ to version control
3. Turn on the git hooks — once per clone, from the repo root:

   git config --local core.hooksPath .githooks

4. Tell your team — link to META.md, and tell them to run the command in step 3
```

Always print step 3, even when the hook was already present or skipped. The
file being on disk is not the same as git being pointed at it, and that gap is
exactly what people miss.

---

## Constraints

- Never overwrite existing `.context/` files that have content beyond placeholders
- Use real file paths from the codebase in examples — never generic ones
- Leave `<!-- TODO: [reason] -->` for anything that cannot be inferred from code
- Do not invent business rules — only document what's visible in the code
- Do not modify source code during this skill — only `.context/`, `.githooks/`, `CLAUDE.md`, and `copilot-instructions.md`
- Never overwrite an existing git hook, and never set `core.hooksPath` — report the conflict instead
