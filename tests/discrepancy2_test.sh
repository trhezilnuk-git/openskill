#!/usr/bin/env bash
# N17 N18 N21 N19 N16 N20: install.sh parse_ai_tools, bootstrap tool_dirs, snapshot.sh,
# and the doc text that must match the code. Throwaway HOME/OPENSKILL_*; no real HOME.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
mkdir -p "$T/home" "$T/oh" "$T/store" "$T/proj" "$T/bin"
for b in claude uv gemini; do printf '%s\n' '#!/bin/sh' 'exit 0' > "$T/bin/$b"; chmod +x "$T/bin/$b"; done
export HOME="$T/home" OPENSKILL_HOME="$T/oh" OPENSKILL_STORE="$T/store"

# --- N17: "## N." item right after the AI tool section, no "# 스킬" heading ---
printf '%s\n' '# AI 툴 선택' '- [x] Codex' '' '## 1. hallmark' '- [ ] 미설치' '- [x] 전역' '- [ ] 지역' > "$T/oh/manifest-setup.local.md"
set +e; out="$(PATH="$T/bin:$PATH" /bin/bash "$REPO_ROOT/install.sh" --dry-run --project "$T/proj" 2>&1)"; rc=$?; set -e
[ "$rc" = 0 ] || fail "N17 install.sh exit $rc: $(printf '%s\n' "$out" | tail -n 1)"
[[ "$out" == *"Processed 1/1 entries."* ]] || fail "N17 no Processed line"

# --- N18: Cline extension under ~/.cursor/extensions makes bootstrap list ~/.agents/skills ---
mkdir -p "$T/home/.cursor/extensions/saoudrizwan.claude-dev-3.0.0"
out="$(PATH="/usr/bin:/bin" /bin/bash "$REPO_ROOT/bootstrap.sh" --dry-run 2>&1 || true)"
[[ "$out" == *"link $T/home/.agents/skills/openskill-install"* ]] || fail "N18 Cline in ~/.cursor/extensions not detected: $(printf '%s\n' "$out" | tail -n 2)"

# --- N21 + N19: snapshot summary counts links only; hook filter follows OPENSKILL_STORE ---
mkdir -p "$T/home/.agents/skills/realdir" "$T/linkdst/nolink" "$T/linkdst/okskill" "$T/home/.claude"
: > "$T/linkdst/okskill/SKILL.md"
ln -s "$T/linkdst/nolink" "$T/home/.agents/skills/badlink"
ln -s "$T/linkdst/okskill" "$T/home/.agents/skills/goodlink"
printf '{"hooks":{"PreToolUse":[{"matcher":"","hooks":[{"command":"%s/some-repo/hook.sh"},{"command":"/usr/bin/other"}]}]}}\n' "$T/store" > "$T/home/.claude/settings.json"
out="$(PATH="$T/bin:$PATH" /bin/bash "$REPO_ROOT/snapshot.sh" "$T/snap" 2>&1)"
[[ "$out" == *"links missing SKILL.md: 1"* ]] || fail "N21 summary: $(printf '%s\n' "$out" | grep 'missing SKILL.md')"
grep -q "some-repo/hook.sh" "$T/snap/claude-hooks.txt" || fail "N19 hook under OPENSKILL_STORE not listed"
if grep -q "/usr/bin/other" "$T/snap/claude-hooks.txt"; then fail "N19 unrelated hook listed"; fi

# --- N19 + N16 + N20: docs match the code ---
old="$(grep -n '\.openskill/\|\.install-links' "$REPO_ROOT/snapshot.sh" "$REPO_ROOT/manifest-setup.md" "$REPO_ROOT/skill-name-conflicts.md" || true)"
[ -z "$old" ] || fail "N19 old name left: $(printf '%s\n' "$old" | head -n 1 | cut -c1-160)"
grep -q "이 구역이 없으면 \`install.sh\`가 오류로 멈춘다" "$REPO_ROOT/manifest-setup.md" || fail "N16 manifest-setup.md still describes a fallback"
rows="$(grep -cE '^\| [^|]+ \| (스킬|도구) #[0-9]+ \|' "$REPO_ROOT/manifest-by-purpose.md")"
[ "$rows" = 82 ] || fail "N20 manifest-by-purpose.md rows $rows != 82"
[ "$(grep -cE '^\| ponytail \| 스킬 #24 \|' "$REPO_ROOT/manifest-by-purpose.md")" = 1 ] || fail "N20 ponytail rows != 1"
sed -n '/^## 2\. 코딩 지침/,/^## 3\./p' "$REPO_ROOT/manifest-by-purpose.md" | grep -q ponytail && fail "N20 ponytail still in category 2"
sed -n '/^## 5\. 토큰/,/^## 6\./p' "$REPO_ROOT/manifest-by-purpose.md" | grep -q '^| ponytail |' || fail "N20 ponytail not in category 5"

echo "PASS discrepancy2 N16 N17 N18 N19 N20 N21"
