#!/usr/bin/env bash
# N32: a Claude plugin that cannot be installed does not end the run. Its skill folders are
# linked instead, later entries are still installed, and the plugin takes over once it works.
# Runs the real install.sh in a throwaway HOME with a fake claude. Exit 0 = pass.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

export HOME="$T/home" OPENSKILL_HOME="$T/home/.openskill" OPENSKILL_STORE="$T/store" FAKE_FAIL="$T/fail-install"
mkdir -p "$OPENSKILL_HOME" "$T/bin" "$T/proj"
cat > "$T/bin/claude" <<'SH2'
#!/bin/sh
case "$1 $2" in
  "plugin install") [ ! -e "$FAKE_FAIL" ] || { echo "Failed to install plugin $3" >&2; exit 1; } ;;
esac
SH2
chmod +x "$T/bin/claude"; export PATH="$T/bin:$PATH"

# Store clones, so nothing is downloaded.
skill() { mkdir -p "$T/store/$1"; printf -- '---\nname: x\n---\n' > "$T/store/$1/SKILL.md"; }
skill superpowers/skills/sp-skill
skill plannotator/apps/skills/core/pl-skill
skill archify/archify

G="$OPENSKILL_HOME/manifest-setup.local.md"
{ printf '# AI 툴 선택\n- [x] Claude\n- [x] Codex\n\n# 스킬\n'
  for r in superpowers plannotator archify; do printf '\n## 1. %s\n- [ ] 미설치\n- [x] 전역\n- [ ] 지역\n' "$r"; done; } > "$G"
inst() { set +e; out="$(/bin/bash "$REPO_ROOT/install.sh" --project "$T/proj" "$@" 2>&1)"; rc=$?; set -e; }
C="$HOME/.claude/skills" A="$HOME/.agents/skills"

# The plugins fail: both repos fall back to links, and the entry after them is installed.
touch "$FAKE_FAIL"; inst
[ "$rc" = 0 ] && [[ "$out" == *"Processed 3/3 entries."* ]] || fail "N32 run stopped early rc=$rc: $out"
for s in sp-skill pl-skill archify; do
  [ -f "$C/$s/SKILL.md" ] && [ -f "$A/$s/SKILL.md" ] || fail "N32 $s not linked: $out"
done
for r in superpowers plannotator; do
  [[ "$out" == *"WARN: $r: Claude 플러그인 설치 실패"* ]] || fail "N32 no warning for $r: $out"
done
[ ! -s "$OPENSKILL_HOME/install-plugins" ] || fail "N32 recorded a plugin that was not installed"

# The failure is a stop line, so neither install path reports a clean success.
printf '%s\n' "$out" > "$T/log"
set +e; v="$(python3 -I -B "$REPO_ROOT/scripts/selection.py" verdict "$T/log")"; rc=$?; set -e
[ "$rc" = 1 ] && [ "$(grep -c $'^stop\t.*플러그인 설치 실패' <<< "$v")" = 2 ] || fail "N32 verdict rc=$rc: $v"

# The plugins install again: Claude keeps the plugin only, other tools keep their links.
# A link of the same name that points elsewhere is the user's and stays.
rm "$FAKE_FAIL"; mkdir "$T/mine"; ln -sfn "$T/mine" "$C/pl-skill"; inst
[ "$rc" = 0 ] && [ ! -L "$C/sp-skill" ] || fail "N32 duplicate link left next to the plugin rc=$rc: $out"
[ "$(readlink "$C/pl-skill")" = "$T/mine" ] || fail "N32 removed a link that is not ours"
[ -L "$A/sp-skill" ] && [ -L "$A/pl-skill" ] && [ -L "$C/archify" ] || fail "N32 removed other links"
! grep -qF "$C/sp-skill" "$OPENSKILL_HOME/install-links" || fail "N32 record of the removed link left"
grep -q '^superpowers@' "$OPENSKILL_HOME/install-plugins" || fail "N32 plugin not recorded"
echo "PASS plugin_install_fail N32"
