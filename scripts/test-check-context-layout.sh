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
  out=$("$CHK" .context 2>&1); rc=$?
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

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
