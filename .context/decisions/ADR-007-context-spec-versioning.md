# ADR-007: Versioning the `.context/` layout spec, and migrating between versions

**Date:** 2026-12-22
**Status:** Accepted

## Context

`.context/META.md` section 2 is the canonical layout spec: what belongs in a
`.context/` directory and what shape each entry takes. It is copied into every
consumer repo at init time and then never updated — the repo keeps whatever
version it was built from.

PR #43 added `context_spec_version` so the checker can say a repo is behind.
That closed detection and left everything after it open:

1. **No scheme.** The field was an integer only because the extracting `sed`
   captured `[0-9]*`. Nobody decided whether `1.5` was legal. It was rejected
   by accident, not by rule.
2. **No migration path.** A repo told "you are behind" has nothing telling it
   what to *do*. With one version in existence the gap is invisible; it bites
   on the first bump, which is exactly when the mechanism is trusted most.
3. **The pure-copy assumption was false.** The re-sync step overwrites
   `META.md` wholesale on the stated grounds that it has no per-repo content.
   Checked against the four real consumer repos, all four differ from the
   template, and `mobile/.context/META.md` carries a hand-written
   `## Per-Package Context` section the template has never had — accurate,
   useful, and destroyed by `cp`.

### Requirements

Must have:
- A repo can determine, mechanically, whether it is behind and by how much.
- A repo can get current without a human reading a changelog.
- Re-syncing never destroys content a repo authored.
- Whether a migration actually applied is verifiable, not assumed.

Nice to have:
- Cheap enough to bump that nobody is tempted to skip it.

Constraint from ADR-002: a change counts as Level 4 progress only if it adds
or strengthens a pass/fail signal that runs without a human.

## Decision

`context_spec_version` is a **monotonic integer**. Every bump ships a
`migrations/vN-to-vN+1.md` note, applied in ascending order, each paired with a
**postcondition assertion in `check-context-layout.sh`** that is permanent.
`META.md` becomes entirely kit-owned; repo-authored notes about `.context/` live
in `.context/README.md`.

## Options Considered

### Option A: Monotonic integer + sequential migrations — **chosen**

One counter. `1 → 2 → 3`. Never fractional. A repo at v1 against a v4 template
applies three notes in order.

Pros:
- The version field *is* the state. No ledger, no applied-migrations table —
  one integer in a file the checker already reads, and re-syncing `META.md`
  carries the new number in automatically.
- Linear in the gap, not quadratic: notes are consecutive pairs, never
  "from any version to any version".
- The scheme the ecosystem already uses (Rails, Django, EF Core), so it is
  what a newcomer expects — *Least Astonishment*
  ([Raymond, *TAOUP* ch. 1](http://catb.org/esr/writings/taoup/html/ch01s06.html)).

Cons:
- No way to signal "this bump is trivial", which creates pressure to skip
  bumping. Mitigated below.

### Option B: Semantic versioning

`major.minor.patch`, with migrations keyed to ranges.

Pros:
- Familiar, and communicates severity at a glance.

Cons:
- Severity is the thing this field does not need. Semver's major/minor split
  encodes *is this breaking?* — but for a layout spec, **any** change needing
  consumer action is breaking, and a change needing none should not bump at
  all. Two states do not need three numbers.
- Ranges make migration selection a parsing problem in POSIX `sh`, where the
  checker has to run with no toolchain.
- Rejected.

### Option C: No version field — compare content

Diff the repo's `META.md` against the template and act on any difference.

Pros:
- Nothing to maintain or forget to bump.

Cons:
- Says *that* it differs, never *what to do*. A diff is not a migration.
- Needs the template present, so it cannot work where the kit is not
  installed; the version comparison degrades more gracefully.
- Cannot distinguish "behind" from "locally edited", which is precisely the
  distinction the `mobile` case turns on.
- Rejected — but retained as a *supplementary* assertion, see Consequences.

### Option D: Date-stamped versions

`context_spec_version: 2026-12-22`.

Pros:
- Never collides, obvious ordering.

Cons:
- Gives no count, so "apply the notes between here and there" needs a separate
  index mapping dates to notes — the ledger Option A avoids.
- Rejected.

## Rationale

Option A is the simplest thing meeting every must-have, and the decisive
property is that **the version field is the entire state**. Any scheme needing
a record of which migrations have run introduces a second source of truth that
can disagree with reality; a single integer in a file that is already read and
already overwritten cannot.

Bump pressure (A's one real cost) is removed by making a bump cheap: a
migration note is allowed to say *"re-sync only, no action required."* A
clarification still bumps, consumers are still told, and nobody has to judge
whether a change was "major enough" — the judgement that would otherwise let
the spec silently diverge from its version.

On `META.md` ownership: the file's seven sections are all kit-authored and
identical across repos, so the fix is not to split the file but to give
repo-authored notes somewhere else to be. The division answers two different
questions:

| File | Answers | Owner |
|---|---|---|
| `META.md` | What does the kit require of any `.context/`? | kit — overwritten wholesale, versioned |
| `.context/README.md` | What does **this** repo's `.context/` look like? | repo — never touched by the kit |

Both concern `.context/`, which is why the content accreted in the wrong place.
Keeping `cp` safe **by construction** beats a surgical re-sync that parses
structure and has to be right every time — fewer moving parts, per K.I.S.S.

## Consequences

**Ordering is load-bearing.** `context-review` must read
`context_spec_version` *before* re-syncing. The re-sync overwrites `META.md`,
which destroys the evidence of which version the repo was at — and a gap that
cannot be computed is silently treated as zero. The sequence is: read version →
compute gap → apply notes in ascending order → re-sync → re-run the checker.

**Unversioned means v0.** A repo with no key has not opted in rather than being
at v1, so `migrations/v0-to-v1.md` exists and does one thing: stamp the
frontmatter, surgically, preserving all content. The extraction happens in
`v1-to-v2.md`, so each note has a single purpose and a v0 repo reaches v2 by
running both in order.

**Migrations must be idempotent.** A half-applied migration leaves the repo at
the old version with some changes made, so re-running restarts from that old
version. Every step must therefore be safe to repeat. This is a requirement on
how notes are written, and it is why each note states its postcondition.

**Application is agent-driven; verification is not.** A migration note is prose
followed by an agent. That is *not* a pass/fail signal running without a human,
so by ADR-002's own test the application half is **not** Level 4 progress. The
postcondition assertion is: it runs in CI, it is permanent, and it keeps the
migration from silently reverting later. Do not describe the notes themselves
as automation.

**A postcondition must assert the outcome, not the absence of the old state.**
An agent that *deletes* `mobile`'s section instead of moving it satisfies
"`META.md` has no extra section". So `v1-to-v2`'s assertion also requires the
content to be present in `README.md`. Asserting only the negative is the
check-that-passes-by-finding-nothing failure this repo has now hit ten times.

**Option C returns as a supplement.** Where a template is installed, the
checker may also warn when `META.md` differs from it at the same version —
catching a local edit that the version comparison cannot see. Dev-machine only
by nature, and additive to the version check rather than a replacement.

**Accepted trade-offs:**
- Two files per repo instead of one (`META.md` + `.context/README.md`). The
  cost is one more file; the benefit is that overwriting is safe without a
  parser.
- No severity signal on a bump. Accepted, because severity is not what this
  field is for.
- Migration notes are judgement-based. Accepted, because the postcondition is
  not — and the postcondition is what CI enforces.
