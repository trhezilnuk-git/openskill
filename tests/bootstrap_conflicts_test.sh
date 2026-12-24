#!/usr/bin/env bash
# N22: UTF-8 locale must print CONFLICTS count, not unbound variable.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
HOME="$T/home"
OPENSKILL_HOME="$T/osh"
mkdir -p "$HOME/.claude/skills" "$T/bin" "$T/other-skill" "$T/osh"
ln -s "$T/other-skill" "$HOME/.claude/skills/openskill-install"
printf '%s\t%s\n' "$HOME/.claude/skills/openskill-install" foreign > "$T/osh/install-links"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$T/bin/claude"
chmod +x "$T/bin/claude"
export HOME OPENSKILL_HOME
PATH="$T/bin:$PATH"

fail() { echo "FAIL: $*" >&2; exit 1; }

set +e
err="$(LC_ALL=ko_KR.UTF-8 /bin/bash "$REPO_ROOT/bootstrap.sh" 2>&1 >/dev/null)"
rc=$?
set -e
[ "$rc" = 1 ] || fail "N22 expected exit 1, got $rc; err=$err"
[[ "$err" != *"unbound variable"* ]] || fail "N22 unbound variable: $err"
[[ "$err" == *"링크 충돌"* ]] && [[ "$err" == *"1건"* ]] \
  || fail "N22 missing ERROR line: $err"

echo "PASS bootstrap N22"
