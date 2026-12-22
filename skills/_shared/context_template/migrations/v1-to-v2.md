# v1 → v2: `META.md` becomes kit-owned, repo notes move to `.context/README.md`

**Applies to:** any `.context/` at `context_spec_version: 1`.

**Action required:** yes — and the order matters. This migration moves content.
Doing the re-sync first destroys it.

## Why

`META.md`'s sections are all kit-authored and identical across repos, which is
what makes overwriting it safe. But repos have added their own sections to it
— `mobile/.context/META.md` carried a hand-written `## Per-Package Context`
describing its two platform sub-projects. That content is accurate and worth
keeping; it is simply in a file the kit overwrites.

From v2 the division is:

| File | Answers | Owner |
|---|---|---|
| `META.md` | What does the kit require of any `.context/`? | kit — overwritten wholesale |
| `.context/README.md` | What does **this** repo's `.context/` look like? | repo — never touched |

## Steps

**1. List the sections your `META.md` has that the template does not.**

```bash
TEMPLATE=<template_dir>/context/META.md
comm -23 \
  <(grep '^## ' .context/META.md | sed 's/^## [0-9]*\. */## /' | sort) \
  <(grep '^## ' "$TEMPLATE"      | sed 's/^## [0-9]*\. */## /' | sort)
```

Section numbering differs between versions, so the `sed` strips the leading
number before comparing. An empty result means there is nothing to move — skip
to step 3.

**The list is candidates, not answers. Classify each one.** Headings were
renamed across spec versions, so a section missing from the template is not
automatically repo-authored:

| The section is | Then it is | Do |
|---|---|---|
| Absent from the template in both name *and* substance | repo-authored | **move** it (step 2) |
| An older name for a section the template still has — same table, same purpose | stale kit content | **discard** it; the step-3 re-sync supplies the current form |

Read the content, not just the heading. Observed on `mobile`: the command
returns `## File Roles` alongside `## Per-Package Context`, but `File Roles` is
that repo's older name for the template's `## 2. Separation of Concerns` — the
same file-role table. Moving it into `README.md` would plant a stale copy of
the spec in the one file the kit will never correct again.

When a section is genuinely ambiguous, **move it and say so in the report.**
Keeping content that turns out to be redundant is recoverable; deleting
content that turns out to be the repo's own is not.

**2. Move each repo-authored section into `.context/README.md`.**

Create the file if absent; the template ships one at
`<template_dir>/context/README.md` as a starting point. Append each section
under a heading that says where it came from. **Copy the content across before
removing it from `META.md`** — verify it is present in `README.md`, then
delete it from `META.md`.

Do not summarize, rewrite, or "clean up" while moving. The content was written
by someone who knew this repo; move it verbatim.

**3. Re-sync `META.md` wholesale.**

```bash
cp <template_dir>/context/META.md .context/META.md
```

This brings `context_spec_version: 2` with it. Do not hand-edit the version.

**4. Re-run the checker.** v2 asserts rules v1 did not.

## Idempotency

Re-running is safe. Step 1 returns empty once the sections have moved, step 2
becomes a no-op, and step 3 is a copy that is already byte-identical. A run
interrupted between steps 2 and 3 leaves the repo at v1 with the content
already in `README.md`, and the next run proceeds from there.

## Postcondition

Both halves, because the first alone is satisfiable by deleting the content:

1. `META.md` is byte-identical to the template's — which subsumes "contains no
   extra section" and also catches a stale renamed one left behind.
2. **If anything was moved, `.context/README.md` exists and contains it.**

A repo that deleted `mobile`'s section rather than moving it satisfies (1) and
fails (2). Asserting only (1) would be the check-that-passes-by-finding-nothing
failure ADR-007 names.

Asserted by `check-context-layout.sh` where a template is installed: a repo at
v2 whose `META.md` differs from the template's is reported, which catches both
an incomplete migration and a later re-edit.
