#!/usr/bin/env bash
# test-check-context-layout.sh — fixtures for scripts/check-context-layout.sh
#
# The checker carries two rule sets (project / aggregate), a .git-boundary
# branch and a spec-version comparison. None of that was exercised by anything
# repeatable: verification was a human breaking the repo by hand and restoring,
# which proves a rule fires once and proves nothing on the next change.
#
# Each case builds a throwaway .context/ tree, runs the checker against it, and
# asserts the exit code and (optionally) that a phrase appears in the output.
#
# Usage: ./scripts/test-check-context-layout.sh     # exit 1 if any case fails

set -u
CHK="$(cd "$(dirname "$0")" && pwd)/check-context-layout.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
pass=0
fail=0

# Kit installs the case runs against. Without these the suite inherits whatever
# is really installed in ~/.claude and ~/.copilot, so a result depends on the
# developer's machine — and the spec-version cases could not be written at all.
# Default: neither declares a version, so the comparison stays quiet and the
# layout cases are unaffected by it.
kit() { # $1 = copilot version (empty for none), $2 = claude version
  for pair in "cop $1" "cla $2"; do
    set -- $pair
    rm -rf "$TMP/$1"
    mkdir -p "$TMP/$1/skills/_shared/context_template/context"
    if [ -n "${2:-}" ]; then
      printf -- '---\ncontext_spec_version: %s\n---\nKIT BODY\n' "$2" \
        > "$TMP/$1/skills/_shared/context_template/context/META.md"
    else
      printf 'no version declared\n' \
        > "$TMP/$1/skills/_shared/context_template/context/META.md"
    fi
  done
}

# Build a tree. $1 = shape (or "none"), $2 = extra setup eval'd in the repo dir.
build() {
  rm -rf "$TMP/repo"
  mkdir -p "$TMP/repo/.context"/{decisions,retrospectives,tasks,workflows}
  cd "$TMP/repo" || exit 1
  if [ "$1" = "none" ]; then
    printf '# Overview\n' > .context/overview.md
  else
    printf -- '---\ncontext_shape: %s\n---\n' "$1" > .context/overview.md
  fi
  printf -- '---\ncontext_spec_version: 1\n---\n' > .context/META.md
  touch .context/workflows/pull-requests.md .context/decisions/ADR-001.md
  for f in standards testing architecture; do printf 'x\n' > ".context/$f.md"; done
  mkdir -p .git && : > .git/HEAD           # a repo boundary by default
  [ -n "${2:-}" ] && eval "$2"
  return 0
}

# $1 name, $2 expected exit, $3 expected phrase (or ""), $4 shape, $5 setup
case_() {
  local name=$1 want=$2 phrase=$3 shape=$4 setup=${5:-}
  build "$shape" "$setup"
  local out rc
  out=$(COPILOT_HOME="$TMP/cop" CLAUDE_HOME="$TMP/cla" "$CHK" .context 2>&1); rc=$?
  local ok=1
  [ "$rc" = "$want" ] || ok=0
  [ -n "$phrase" ] && { echo "$out" | grep -q -- "$phrase" || ok=0; }
  if [ "$ok" = 1 ]; then
    pass=$((pass + 1)); printf '  ok    %s\n' "$name"
  else
    fail=$((fail + 1))
    printf '  FAIL  %s (exit %s, wanted %s)\n' "$name" "$rc" "$want"
    [ -n "$phrase" ] && printf '        wanted phrase: %s\n' "$phrase"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi
}

kit "" ""          # neither install declares a version: comparison quiet

echo "Should pass:"
case_ "project node with a .git"            0 "" project
case_ "absent shape key defaults to project" 0 "" none
case_ "package in a monorepo (no .git)"     0 "" project 'rm -rf .git; rm -rf .context/workflows'
case_ "aggregate root with a .git"          0 "" aggregate \
  'rm -f .context/standards.md .context/testing.md; rm -rf .context/retrospectives .context/tasks'
case_ "aggregate node without a .git"       0 "" aggregate \
  'rm -rf .git .context/workflows; rm -f .context/standards.md .context/testing.md; rm -rf .context/retrospectives .context/tasks'
case_ "archived retrospectives exempt from cap" 0 "" project \
  'mkdir -p .context/retrospectives/archive; for i in $(seq 1 15); do touch .context/retrospectives/archive/e$i.md; done'

echo "Should fail:"
case_ "unrecognized shape"                  1 "unrecognized context_shape" projekt
case_ "aggregate missing decisions/"        1 "decisions" aggregate \
  'rm -rf .context/decisions; rm -f .context/standards.md .context/testing.md; rm -rf .context/retrospectives .context/tasks'
case_ "collapsed decisions.md"              1 "decisions.md is drift" project \
  'rm -rf .context/decisions; touch .context/decisions.md'
case_ "collapsed retrospectives.md"         1 "retrospectives.md is drift" project \
  'rm -rf .context/retrospectives; touch .context/retrospectives.md'
case_ "promoted folder without README"      1 "no README.md" project \
  'rm .context/standards.md; mkdir -p .context/standards; touch .context/standards/naming.md'
case_ "both shapes at once"                 1 "both" project 'mkdir -p .context/standards'
case_ "repo boundary without workflows/"    1 "pull-requests.md" project 'rm -rf .context/workflows'
case_ "project missing retrospectives/"     1 "retrospectives/" project 'rm -rf .context/retrospectives'
case_ "overview named project-overview.md"  1 "project-overview.md is drift" project \
  'mv .context/overview.md .context/project-overview.md'
case_ "missing META.md"                     1 "META.md" project 'rm .context/META.md'
case_ "retrospectives over the cap"         1 "max 10" project \
  'for i in $(seq 1 11); do touch .context/retrospectives/e$i.md; done'

echo "Spec version:"
# A stale install of the other tool must not mask a current one, and must not
# silently skip the comparison. Regression cases for the empty-version bug.
kit "" 2
case_ "behind: stale copilot, claude v2" 0 "installed template is v2" project \
  'printf -- "---\ncontext_spec_version: 1\n---\n" > .context/META.md'
case_ "unversioned repo names the real version" 0 "behind template v2" project \
  'printf "no version\n" > .context/META.md'
kit 1 2
case_ "highest install wins, repo current" 0 "" project \
  'printf -- "---\ncontext_spec_version: 2\n---\n" > .context/META.md'
kit "" ""
case_ "no install versioned stays quiet" 0 "" project \
  'printf -- "---\ncontext_spec_version: 1\n---\n" > .context/META.md'
kit "" 2
case_ "non-numeric version is an error" 1 "non-numeric context_spec_version" project \
  'printf -- "---\ncontext_spec_version: abc\n---\n" > .context/META.md'

echo "Kit-owned META.md (ADR-007 postcondition):"
# A repo at the same version must be byte-identical to the template. A
# difference is repo-authored content still in a file the kit overwrites, or a
# migration reported done that was not. This is the mobile case.
kit "" 2
case_ "same version, identical, stays quiet" 0 "" project \
  'printf -- "---\ncontext_spec_version: 2\n---\nKIT BODY\n" > .context/META.md'
case_ "same version with a repo-added section warns" 0 "differs from the installed template" project \
  'printf -- "---\ncontext_spec_version: 2\n---\nKIT BODY\n\n## Per-Package Context\nlocal\n" > .context/META.md'
case_ "behind reports behind, not differs" 0 "is spec v1, installed template is v2" project \
  'printf -- "---\ncontext_spec_version: 1\n---\nOLD\n" > .context/META.md'
kit "" ""

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
