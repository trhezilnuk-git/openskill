#!/usr/bin/env bash
# N12: plugin_names must list trading-skills packs and plannotator.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { echo "FAIL: $*" >&2; exit 1; }
eval "$(sed -n '/^plugin_names()/,/^}/p' "$REPO_ROOT/uninstall.sh")"
out="$(plugin_names)"
echo "$out" | grep -q $'claude-trading-skills\ttrading-skills-analysis' \
  || fail "N12 missing trading-skills-analysis; got: $(echo "$out" | grep trading || echo none)"
echo "$out" | grep -q $'claude-trading-skills\ttrading-skills-screeners' || fail "N12 missing screeners"
echo "$out" | grep -q $'claude-trading-skills\ttrading-skills-backtesting' || fail "N12 missing backtesting"
echo "$out" | grep -q $'claude-trading-skills\ttrading-skills-portfolio' || fail "N12 missing portfolio"
echo "$out" | grep -q $'plannotator\tplannotator' || fail "N12 missing plannotator"
packs="$(sed -n 's/.*for pack in \(.*\); do/\1/p' "$REPO_ROOT/lib/repos.sh" | head -1)"
[ -n "$packs" ] || fail "N12 could not read pack loop"
for pack in $packs; do
  echo "$out" | grep -qxF "claude-trading-skills	trading-skills-$pack" \
    || fail "N12 drift: pack $pack not in plugin_names"
done
grep -q 'plannotator@plannotator' "$REPO_ROOT/lib/repos.sh" || fail "N12 repos.sh lost plannotator"
echo "$out" | grep -q '\$pack' && fail "N12 still emits literal \$pack"
echo "PASS plugin_names N12"
