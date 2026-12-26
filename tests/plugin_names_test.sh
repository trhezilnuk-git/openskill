#!/usr/bin/env bash
# N12: plugin_names must list trading-skills packs and plannotator.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { echo "FAIL: $*" >&2; exit 1; }
eval "$(sed -n '/^plugin_names()/,/^}/p' "$REPO_ROOT/uninstall.sh")"
out="$(plugin_names)"
grep -q $'claude-trading-skills\ttrading-skills-analysis' <<<"$out" \
  || fail "N12 missing trading-skills-analysis; got: $(echo "$out" | grep trading || echo none)"
grep -q $'claude-trading-skills\ttrading-skills-screeners' <<<"$out" || fail "N12 missing screeners"
grep -q $'claude-trading-skills\ttrading-skills-backtesting' <<<"$out" || fail "N12 missing backtesting"
grep -q $'claude-trading-skills\ttrading-skills-portfolio' <<<"$out" || fail "N12 missing portfolio"
grep -q $'plannotator\tplannotator' <<<"$out" || fail "N12 missing plannotator"
packs="$(sed -n 's/.*for pack in \(.*\); do/\1/p' "$REPO_ROOT/lib/repos.sh" | head -1)"
[ -n "$packs" ] || fail "N12 could not read pack loop"
for pack in $packs; do
  grep -qxF "claude-trading-skills	trading-skills-$pack" <<<"$out" \
    || fail "N12 drift: pack $pack not in plugin_names"
done
grep -q 'plannotator@plannotator' "$REPO_ROOT/lib/repos.sh" || fail "N12 repos.sh lost plannotator"
grep -q '\$pack' <<<"$out" && fail "N12 still emits literal \$pack"
echo "PASS plugin_names N12"
