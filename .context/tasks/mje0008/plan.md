# Implementation Plan: Move the Harness Toward Level 4

## Task

Define what Level 4 AI engineering means, assess the gap, and sequence the
changes that close it. Definition and assessment only — each change below
becomes its own branch and PR.

**The goal is that a team installs this kit and can then do Level 4
development in their own repo.** This repo holding itself to the same
standard is dogfooding, not the objective. ADR-002's Scope section tags
every phase by which of the two it serves.

Definition lives in `.context/decisions/ADR-002-level-4-ai-engineering.md`.
That ADR's test governs this plan: a change counts as Level 4 progress only
if it adds or strengthens a pass/fail signal that runs without a human.

## Start here (cold resume)

**Status:** definition merged. Phase 2 format designed 2026-11-19; the AC
format edit is the next thing to write.
**Next action:** Phase 2 step 1 — the tier + evidence format in
`skills/task-plan/SKILL.md`.

| | |
|---|---|
| Done | Phase 1 (#27), Phase 3 (ADR-003), definition docs (#28), skill rename (#29), hooks to `.githooks` (#33) |
| Designed, not built | **Phase 2** steps 1–3 — format decided, see the 2026-11-19 log entry |
| Blocked | Phase 4 — `claude plugin eval` gated by early access |
| Not started | Phase 2 steps 4–5, Phase 2b, Phase 5 |

Read in this order: ADR-002 Scope (what the goal actually is) → ADR-002
"Tests are necessary and not sufficient" (the central idea) → Phase 2 below.

## Progress Log

**2026-11-19 — Phase 2 format designed. Evidence replaces exit codes.**
- Worked the AC format against real criteria from `../auth-api`, not invented
  ones. Five of seven candidate criteria were satisfied by commands that
  already existed (`npm test`, `npm run build`, `npm run format:check`).
- **An exit code is not evidence.** Verified in auth-api:
  `npx jest -t "<pattern that matches nothing>"` exits **0** with 91 tests
  skipped and nothing run. A criterion naming a misspelled test name looks
  permanently green. Same failure as `claude plugin eval` exiting 0 while
  gated (2026-11-16) and as `core.hooksPath` pointing at a missing directory
  (2026-11-19). Three unrelated tools, one lesson: **a command that ran
  nothing must fail, and only a measurement proves it ran.**
- So the criterion carries *evidence*, not a command: a measurement with a
  baseline and a result. `npm test — baseline 300 tests / 299 passing,
  result 330 / 329` passes; a result of 299 tests fails on the count alone.
- **The evaluator writes both numbers, never the agent.** Baseline captured
  at plan creation, result at verification. An agent that types its own
  measurement rebuilds the self-grading problem one level down.
- Checks live task-local at `.context/tasks/<ID>/checks/`, promoted to
  `scripts/checks/` only when a second plan reaches for one. A check nobody
  reuses dies with its task instead of accumulating as cruft.
- Boundary that keeps this honest in a consumer repo: a task-local check is
  **not** a product test. Product behavior belongs in the repo's own suite,
  evidenced by `npm test`. Task-local checks are for non-product assertions
  (a token-logging grep, a structural invariant, a migration proof).
- Evaluator moved from step 5 to step 3. Steps that change behavior or gate
  merges cannot ship before the thing that verifies them exists.
- Goal B finding: `../auth-api` has **no lint script and no CI workflows**.
  "The specs pass" there resolves to one developer's laptop. Phase 2b.

**2026-11-17 — Definition complete, scope corrected twice.**
- ADR-002 through ADR-006 written; all six original open questions closed.
- Correction 1: the goal is enabling Level 4 in *consumer* repos (goal B),
  not this repo developing itself (goal A). Added ADR-002 Scope + Phase 2b.
- Correction 2: a test suite does not decide done. Added the three-layer
  model and made the spec completeness evaluator Phase 2's core deliverable.
- Phase 1 reclassified: real value, but goal A only. `validate.py` does not
  transfer to consumer repos.

**2026-11-16 — ADR-004 spike, $0, blocked.**
- `claude plugin eval` gated behind early access; both `init` and run refuse.
- It **exits 0** when gated, so a CI step would pass green running nothing.
- ADR-005: evaluate skills not agents; `superpowers:writing-skills` already
  prescribes manual ablation, so Phase 4 is only partly blocked.
- ADR-006 + #29: renamed the two confusingly-named agent-eval skills.

**2026-11-14/15 — Phase 1 built and merged (#27).**
- Found `main` red and unnoticed: missing `## Constraints`, stale model pin.
- Added CI workflow, `ALLOWED_MODELS` allowlist, index-drift check, pre-push
  hook. Index-drift check immediately caught `evaluate-skill`, a phantom
  skill cited in all three index docs.

## Key Files

| File | Why |
|---|---|
| `.context/decisions/ADR-002-*.md` | The target, scope, and three-layer model |
| `.context/decisions/ADR-003-*.md` | Two-tier cost rule governing every check |
| `skills/task-plan/SKILL.md` | Phase 2 edits this — the AC format lives here |
| `scripts/validate.py` | The standing oracle; Phase 2's evaluator sits beside it |
| `skills/_shared/context_template/context/testing.md` | Phase 2b's `Run tests:` field |
| `skills/initialize-repo/SKILL.md` | Phase 2b edits this |

## Blockers

| Blocker | Affects | Status |
|---|---|---|
| `claude plugin eval` early access not enabled | Phase 4 automation | Re-check periodically. Manual ablation via `superpowers:writing-skills` works now |
| Stale skills in `~/.claude/skills/` after the #29 rename | Local environment only | `rm -rf ~/.claude/skills/agent-evaluation ~/.claude/skills/agentic-evaluation && ./install.sh` |

No blocker prevents Phase 2 starting.

## Where we are: Level 2, wearing Level 3's clothes

| Level 4 requirement | Status | Evidence |
|---|---|---|
| Specs with acceptance criteria | **Partial** | `skills/task-plan/` produces criteria, but prose only, and the agent that did the work ticks its own boxes |
| Agents can build unattended | **Yes** | Manager + 10 specialists, delegation and handoff protocols exist |
| Automated pass/fail signal | **No** | `scripts/validate.py` exists but runs only by hand |
| Signal runs without a human | **No** | No `.github/workflows/` at all |
| Agents iterate until green | **No** | Nothing to iterate against |
| Behavioral evals | **No** | The two agent-eval skills are human-judgment rubrics, not executable. Nothing evaluates the 42 **skills** at all — see ADR-005 |
| Lessons captured durably | **Partial** | `.context/retrospectives/` + `task-retrospective` + `knowledge-graduation` exist; graduation is manual and unprompted |

### The headline finding

On 2026-11-14, `python3 scripts/validate.py` on `main` exited **1**:

```
❌ 1 error:   [context-specialist.agent.md] Missing required section: ## Constraints
⚠️  11 warnings: model pinned to claude-sonnet-4.6, fleet is on sonnet-5 / opus-5
```

A correct validator, in the repo, failing on the default branch, unnoticed.
This is not a prompt-quality problem and no amount of better agent writing
fixes it. It is the absence of anything that runs.

The 11 warnings are the second half of the same lesson: the validator still
pins `claude-sonnet-4.6` while the fleet moved on. Unrun checks rot into
noise, then get ignored on purpose, then get deleted.

## Sequencing

Ordered by dependency. Each phase is a separate branch and PR.

**Read the scope split in ADR-002 first.** Goal A is this repo developing
itself at Level 4; goal B is this repo enabling Level 4 in a consumer repo.
B is the point, A is dogfooding. Each phase below is tagged, because
progress on A must not be reported as progress on B.

| Phase | A | B |
|---|---|---|
| 1 — standing oracle | ✅ | ❌ |
| 2 — per-task acceptance checks | ✅ | ✅ ships |
| 2b — consumer repo readiness | ❌ | ✅ |
| 3 — eval cost decision | ✅ | ✅ |
| 4 — evaluate the 42 skills | ✅ | ✅ |
| 5 — lessons loop | ✅ | partly |

**Revised 2026-11-14.** The old order put behavioral evals before per-task
acceptance checks. That was wrong twice over: the acceptance checks are the
clause that actually defines Level 4, and they are free, while the evals
cost money and are gated on an unmade decision. Old Phase 4 is now Phase 2.

### Phase 1 — Make the standing oracle real (free) — DONE
Branch `fix/validate-ci`, pushed 2026-11-14.
1. ✅ Fixed `context-specialist.agent.md`, which used `## Governing
   Constraints` where the other ten agents use `## Constraints`.
2. ✅ Replaced the hardcoded `claude-sonnet-4.6` pin with an
   `ALLOWED_MODELS` allowlist, raised from warning to error.
3. ✅ Added `.github/workflows/validate.yml` running `validate.py --strict`
   on push and PR. First automated pass/fail signal in the repo.
4. ✅ Added an index-drift check: every repo-rooted path cited in
   `CLAUDE.md` and `skills/GUIDE.md` must resolve. It immediately caught
   real rot — all three indexes cited `evaluate-skill`, a skill with no
   directory. Rows repointed to `writing-skills`.

Confirmed free: the repo is public, so Actions minutes are unlimited.

### Phase 2 — Per-task acceptance checks (free, no model calls)  ← CURRENT
The spec is the definition of done. `validate.py` is not and never will be:
it proves nothing broke, not that the right thing was built. See ADR-002,
"Two oracles, by lifetime."

**Step order revised 2026-11-19.** The evaluator moved from step 5 to step
3: steps that change behavior or gate merges cannot ship before the thing
that verifies them exists.

1. Extend the `task-plan` acceptance-criteria format. Each criterion carries
   a **tier** (machine / human) and, when machine, **evidence** — not merely
   a command. Evidence is a measurement with a baseline and a result:

   ```
   - [ ] Existing behavior does not regress
         tier: machine
         check: npm test
         baseline: 300 tests, 299 passing, 1 skipped
         result:   330 tests, 329 passing, 1 skipped   ✅
   ```

   A result of `299 tests` fails on the count alone, no matter the exit code.
   Block form under each checkbox, not a table column — before/after will not
   fit a table row readably at seven criteria.

   **Why a command alone is not enough.** Verified 2026-11-19 in
   `../auth-api`: `npx jest -t "<pattern matching nothing>"` exits **0**,
   91 tests skipped, nothing run. A criterion naming a misspelled test looks
   permanently green forever. Only a measurement catches it.

   **The evaluator writes `baseline` and `result`, never the agent.**
   Baseline captured at plan creation, result at verification. An agent that
   types its own measurement rebuilds self-grading one level down.

2. Somewhere to write a check that does not exist yet. Default is
   **task-local**: `.context/tasks/<ID>/checks/`. Promote to
   `scripts/checks/` only when a second plan reaches for one — a check
   nobody reuses should die with its task rather than accumulate as cruft.

   **A task-local check is not a product test.** Product behavior belongs in
   the repo's own suite, evidenced by `npm test`. Task-local checks are for
   non-product assertions: a token-logging grep, a structural invariant, a
   migration proof. Hold this line or the convention tells a consumer to
   hide product tests in a docs folder.

   Most criteria need no file at all. Five of seven real auth-api criteria
   were satisfied by commands that already existed.

3. **Build the spec completeness evaluator** (was step 5). The phase's
   central deliverable. See the detailed spec below.

4. Change the completion path so an agent cannot tick a machine-checked box
   by self-assessment. The box is ticked by the recorded measurement or not
   at all. Today `task-plan` says to tick when "verified with evidence"
   (`skills/task-plan/SKILL.md:94`) and the agent both produces and grades
   that evidence. Likely also touches `verification-checklist` and
   `common-constraints`, where "done" actually gets declared.

5. Add the graduation path: a per-task check that proves generally true
   moves into `validate.py` as a standing invariant.

**Decided 2026-11-14: the planner writes a task's checks, not the coder.**
A coder that writes its own passing condition reproduces the
self-assessment problem one level up. This raises the bar on `@planner` and
on `skills/task-plan/` — writing a spec precise enough to be mechanically
checked is the real work that Level 4 names when it calls the human a
product manager.

5. **Build the spec completeness evaluator.** This is the phase's central
   deliverable, not a nice-to-have. A script that reads a task's spec and
   answers one question: *is every acceptance criterion accounted for, and
   did every machine-checked one pass?*

   It must fail, not pass, when:
   - a criterion carries no tier label
   - a machine-checked criterion names no command
   - a named command does not exist or cannot run
   - **a command runs but does nothing** — zero tests matched, zero
     assertions made. Verified real: see step 1. An exit code proves a
     command did not fail; only a measurement proves it did something
   - any machine-checked command exits non-zero
   - a result measurement regressed against its baseline

   And it must report human-judged criteria separately rather than omitting
   them. The honest output is "5 of 7 verified, 2 await review"; the
   dishonest one is "all tests passed". **A criterion with no check is an
   unknown, and an unknown is not a pass.**

   Model-free, so it runs in CI per ADR-003 tier 1. It is the artifact that
   makes "iterate until the specs pass" a real instruction rather than a
   figure of speech.

6. Add a CI gate that requires the checks to exist. If a PR's diff touches
   `agents/*.agent.md` or `skills/*/SKILL.md`, a matching eval or check file
   must be present in the diff too.

Step 3 changes agent behavior; step 5 is what makes the change checkable.
Steps 1, 2 and 6 only make those two possible.

**Why a test suite is not enough here.** Green tests prove the behaviors
somebody wrote tests for work. They do not prove the spec was fulfilled — a
criterion nobody tested still shows green, and nothing links a criterion to
the check that proves it. See ADR-002, "Tests are necessary and not
sufficient." The evaluator in step 5 is the layer that closes that, and it
exists nowhere today: not in this repo, not in a consumer repo, not in the
test runner.

### Enforce in CI, remind in the hook

"End of session" and "on push / on MR" are different events and must not be
conflated. A session-end hook runs on one person's machine when their
session ends. It does not fire for a teammate, for a cloud session, or for
a push from the web. It can therefore **remind, never enforce**.

| Mechanism | Scope | Can it block? | Role |
|---|---|---|---|
| CI check on PR | Everyone, always | Yes | Enforce that evals are present |
| Session-end hook | This machine, this session | No | Warn before the push, so CI is not where you find out |

Build the CI check first. The hook is a convenience on top, and shipping
only the hook would give us the feeling of a gate with none of the effect.

**Astonishment warning.** This repo's hooks are Copilot CLI hooks in
`.github/hooks/hooks.json` (`sessionStart`, `sessionEnd`, `postToolUse`).
Claude Code hooks are configured separately in `settings.json` with
different event names. Adding a Claude Code hook creates a second hook
system doing adjacent work in a different file, which a newcomer will not
expect. Decide deliberately: either keep hooks Copilot-only and put
enforcement entirely in CI, or document both clearly in one place.

### Phase 2b — Consumer repo readiness (goal B)

Phase 2 gives `task-plan` machine-checkable criteria. That ships. But a
consumer repo also needs something to check *against*, and for an
application repo that is **its own test suite**, not `scripts/validate.py`
— which checks agent and skill Markdown a consumer does not have.

The gap: a repo with no runnable test command cannot do Level 4 at all.
There is nothing for an agent to iterate against. Today `initialize-repo`
will finish on such a repo without complaint.

1. `initialize-repo` must identify the repo's test command and **run it**,
   not merely record it in `context/testing.md`. A command that was never
   executed is a guess.
2. If no test command exists or it fails to run, say so plainly: this repo
   is not Level 4 ready, and here is why. Do not silently complete.
3. `task-plan` machine-checked criteria reference that command, so a
   consumer agent knows what "the specs pass" resolves to locally.
4. `context_template/context/testing.md` gets a required field rather than
   a placeholder, and something checks it was filled.

The honest framing for a consumer: the kit does not make a repo Level 4
capable, and neither does its test suite alone. The repo's tests supply the
evidence; the kit's spec completeness evaluator (Phase 2 step 5) decides
whether that evidence covers every acceptance criterion. Phase 2b's job is
only to guarantee the tests exist and run, so the evaluator has something
real to point at.

### Phase 3 — Decide the eval-cost question — DONE
Resolved in `.context/decisions/ADR-003-eval-cost.md`. Two tiers:
model-free assertions run in CI on every push; behavioral evals that need a
model run locally, on demand. No new spend, and Phase 4 is unblocked.

Carry forward the limitation ADR-003 records: a model-free assertion
verifies what an agent *declares*, never what it *does*. The cheap tier
does not substitute for the expensive one.

### Phase 4 — Behavioral evals
Structural checks catch a malformed artifact. Per-task checks catch an
undone task. Neither catches an artifact that is well-formed and wrong — an
agent that routes to the wrong specialist or skips a handoff.

Executable cases asserting an agent routes, refuses, or delegates as
intended. Assert on shape and routing, never exact wording.

**Order decided 2026-11-14:** `manager`, then `coder`, then `reviewer`.
Manager first because its misrouting cascades to every specialist (see
ADR-001). Then `coder` as the most-invoked agent, then `reviewer` as the
last check before a merge.

Split each agent's cases by tier per ADR-003: whatever can be asserted
without a model goes into `validate.py` and runs in CI; the rest goes in the
local on-demand suite.

**The runner is off the shelf.** ADR-004 adopts `claude plugin eval` rather
than building one. It gives us `--threshold` for a pass/fail exit code,
`--max-cost-usd` for a hard budget cap, and `--ablation with-without` to
measure whether a skill changes behavior at all — a measurement we have
never had for the 42-skill library.

**Blocked.** The spike ran 2026-11-16 and cost $0: `claude plugin eval` is
gated behind early access and not enabled on this account. Both `init` and
the run command return only "`plugin eval` is currently in early access".
It never reached the manifest question.

Watch for: the gated command exits **0**, so a CI step calling it would pass
while running nothing. Assert on output, not the exit code.

Nothing else in this plan depends on Phase 4. Phase 2 is model-free and
unblocked — do that instead. See ADR-004 for the re-review conditions.

**But Phase 4 is no longer fully blocked.** ADR-005 decides we evaluate
**skills** first, not agents, and that the method is already installed:
`superpowers:writing-skills` v7.0.0 prescribes running a scenario without
the skill for a baseline, then with it — ablation by hand, the same method
the gated tool automates. What the block costs us is scoring, the cost
ceiling, and repeatability; not the ability to learn whether a skill works.

First measurement worth taking, because the answer is genuinely unknown:
**how many of the 42 skills change behavior at all?** One that never fires
is pure token cost.

### Phase 5 — Close the lessons loop
`task-retrospective` and `knowledge-graduation` both exist and both wait for
a human who remembers to invoke them. Trigger graduation on a schedule or a
task-count threshold, and have it open a PR rather than ask.

Note the dependency: Phase 2 step 4 makes checks graduate. This phase makes
documented lessons graduate. Same mechanism, two artifact types — build the
second on the first rather than separately.

### Keeping `.context/` current

The goal is that `.context/` is never stale. Split it the same way ADR-003
splits everything else, because the two halves have very different costs and
risks:

| Half | Cost | Automatic? |
|---|---|---|
| **Detect** staleness — compare `git log` dates for code paths against the dates in `.context/` | Free, model-free | Yes. Session-end hook and CI |
| **Rewrite** the docs — `context-maintenance` / `context-review` | Model calls | No. Deliberate, reviewed |

Detection writes a flag or a warning. It never edits a document.

Do **not** have a session-end hook invoke an agent to rewrite `.context/`.
Three reasons: it spends model calls on every session end whether anything
changed or not; it produces documentation nobody reviewed; and if it commits,
it writes to the repo outside a PR, which is the one place our new gates do
not look. The value of a context doc is that it is trustworthy, and an
unreviewed auto-rewrite is the fastest way to lose that.

So: automate the nagging, keep the writing deliberate.

## Guardrails: what is already here

Worth stating so Phase 4 does not rebuild it. `skills/common-constraints/`,
`verification-checklist`, and the per-agent Anti-Rationalization and Scope
Guard tables are a real guardrail layer. The gap is not that guardrails are
missing — it is that **nothing verifies the guardrails are working.** Every
one of them is an instruction the agent may or may not follow, with no
measurement. That is precisely what Phase 4 tests.

## Acceptance criteria for this task

- [x] Maturity ladder recorded with the repo's current position
- [x] Level 4 given a concrete, non-vacuous meaning for a definitions repo
- [x] Gating constraint identified and evidenced
- [x] Phases sequenced by dependency, each sized to one PR
- [x] Core value conflicts surfaced, not buried (Free and Frugal, K.I.S.S.)
- [x] Phase 1 scope confirmed with mje0002 and implemented on `fix/validate-ci`
- [ ] Phase 1 step 4 (index-drift check) decided: do now or defer

## Open questions

All six questions from the first pass are answered. Recorded 2026-11-14.

1. ~~Public or private?~~ **Public.** Actions minutes unlimited and free.
2. ~~Does `validate.py` own the model allowlist?~~ **It owns it**, as a named
   `ALLOWED_MODELS` constant at the top of the file. Still a hardcoded list,
   so it can still rot — but it now rots visibly, as a CI error rather than
   a warning nobody reads.
3. ~~Index-drift check now or later?~~ **Now.** Done, Phase 1 step 4.
4. ~~Who writes a task's per-task checks?~~ **The planner.** See Phase 2.
5. ~~How do evals get paid for?~~ **Two tiers.** See ADR-003.
6. ~~Which agent after the Manager?~~ **`coder`, then `reviewer`.** See Phase 4.

### New, from the Phase 1 work

7. ~~Does "evaluate a SKILL.md file" need its own skill?~~ **Yes, and we
   take it off the shelf rather than write one.** `claude plugin eval`
   already scores skills and reports an ablation delta — see ADR-004. The
   `writing-skills` rows stay as the authoring reference. Revisit the row
   wording once the ADR-004 spike confirms the runner resolves here.
9. **Does adopting Claude Code's eval format break the repo's cross-tool
   goal?** `CLAUDE.md` advertises `.copilot` compatibility, and eval cases
   in Claude Code's format are not portable to Copilot CLI. Named in
   ADR-004; needs a call before many cases are written.
10. **One hook system or two?** The repo's hooks are Copilot CLI hooks in
   `.github/hooks/hooks.json`. Claude Code hooks live in `settings.json`
   with different event names. Adding the latter means two hook systems
   doing adjacent work in different files. See Phase 2.
8. **Who owns the local eval suite's last-run date?** ADR-003 relies on it
   to stop the suite rotting, and calls the mitigation weak. A person
   checking a date is the kind of manual step Cruise Control dislikes.
