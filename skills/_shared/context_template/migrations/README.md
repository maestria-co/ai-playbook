# Spec migrations

One note per version step, applied in ascending order. A repo at v1 against a
v4 template runs `v1-to-v2`, then `v2-to-v3`, then `v3-to-v4`.

The rules are in `.context/decisions/ADR-007-context-spec-versioning.md`. The
four that matter when writing a note:

1. **Read the version before re-syncing.** `META.md` is overwritten wholesale,
   which destroys the evidence of where the repo started. A gap that cannot be
   computed is silently treated as zero.
2. **Be idempotent.** A half-applied migration leaves the repo at the old
   version with some changes made, so re-running starts over from there. Every
   step must be safe to repeat.
3. **State a postcondition, and assert the outcome.** Not the absence of the
   old state — deleting content satisfies "the old thing is gone" just as well
   as moving it does. Each note's postcondition becomes a permanent assertion
   in `check-context-layout.sh`.
4. **"No action required" is a legitimate note.** A clarification still bumps.
   Keeping a bump cheap is what stops the spec diverging from its version.

Version numbers are monotonic integers. There is no `v1.5`; the checker errors
on anything non-integer.
