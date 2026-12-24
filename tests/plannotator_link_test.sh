#!/usr/bin/env bash
# N10: after Claude plugin install, core skills must not re-link into .claude/skills.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_ROOT/lib/common.sh"
source "$REPO_ROOT/lib/targets.sh"
source "$REPO_ROOT/lib/repos.sh"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
HOME="$T/home"; STORE_DIR="$T/store"; STATE_FILE="$T/install-links"
SOURCES_FILE="$T/sources"; : > "$SOURCES_FILE"
mkdir -p "$HOME/.claude/skills" "$HOME/.agents/skills" \
  "$STORE_DIR/plannotator/apps/skills/core/p1" "$T/bin"
printf '%s\n' '---' 'name: p1' '---' 'x' > "$STORE_DIR/plannotator/apps/skills/core/p1/SKILL.md"
git -C "$STORE_DIR/plannotator" init >/dev/null 2>&1
printf '%s\n' '#!/bin/sh' 'exit 0' > "$T/bin/claude"
chmod +x "$T/bin/claude"
PATH="$T/bin:$PATH"
LINK_TOOLS="Claude Codex"
plugin_install() { :; }
stamp_reply_language() { :; }  # avoid unrelated set -u local quirk during this unit test

fail() { echo "FAIL: $*" >&2; exit 1; }

repo_plannotator global "$HOME"
while IFS=$'\t' read -r kind repo src name; do
  [ "$repo" = plannotator ] || continue
  [ "$kind" = skill-nonclaude ] || fail "N10 kind=$kind (want skill-nonclaude) src=$src"
done < "$SOURCES_FILE"
grep -q plannotator "$SOURCES_FILE" || fail "N10 no plannotator sources"

link_sources global "$HOME"
[ ! -e "$HOME/.claude/skills/p1" ] || fail "N10 linked p1 into .claude/skills"
[ -L "$HOME/.agents/skills/p1" ] || fail "N10 did not link p1 for non-Claude tools"

# No skill folder found: the old store_skills notice must still appear.
rm -rf "$STORE_DIR/plannotator/apps/skills/core/p1"
out="$(repo_plannotator global "$HOME" 2>&1)"
[[ "$out" == *"스킬을 찾지 못함"* ]] || fail "N10 missing not-found notice: $out"

echo "PASS plannotator N10"
