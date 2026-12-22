# v0 → v1: adopt spec versioning

**Applies to:** any `.context/` whose `META.md` declares no
`context_spec_version`. Those repos predate versioning and are v0 by
definition, not v1.

**Action required:** stamp the version. Nothing else.

## Why this note does nothing else

It is tempting to fold the v1→v2 work in here, since a v0 repo is heading for
v2 anyway. Do not. A v0 repo reaches v2 by running this note and then
`v1-to-v2.md`, each doing one thing. Collapsing them produces a note that
cannot be reasoned about or re-run.

## Steps

**Do not re-sync `META.md` in this migration.** A v0 repo may have
repo-authored sections in it, and `v1-to-v2.md` is what rescues those. Copying
the template over now destroys them before anything has looked.

Add the frontmatter to the repo's existing `META.md`, surgically, preserving
every byte that follows:

```bash
# idempotent: does nothing if a version is already declared
grep -q '^context_spec_version:' .context/META.md || {
  printf -- '---\ncontext_spec_version: 1\n---\n\n' > .context/META.md.new
  cat .context/META.md >> .context/META.md.new
  mv .context/META.md.new .context/META.md
}
```

If `META.md` already begins with a `---` frontmatter block, add the key inside
that block instead of prepending a second one — two frontmatter blocks are not
valid and the extractor reads only the first.

## Postcondition

`.context/META.md` declares `context_spec_version: 1`, and every line it had
before is still present.

Asserted by `check-context-layout.sh`: a repo reporting
`declares no context_spec_version` has not completed this migration.
