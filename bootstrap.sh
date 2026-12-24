#!/usr/bin/env bash
# Generates the global "openskill-install" skill from AGENTS.md and links it into
# the global skill dir of every installed AI tool. Rerun after editing AGENTS.md.
# Usage: ./bootstrap.sh [--dry-run]
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OPENSKILL_HOME="${OPENSKILL_HOME:-$HOME/.openskill-install}"
STATE_FILE="${OPENSKILL_HOME}/install-links"
SKILL_DIR="${OPENSKILL_HOME}/skill/openskill-install"

# shellcheck source=lib/common.sh
source "${REPO_ROOT}/lib/common.sh"
case "${1:-}" in
  --dry-run) DRY_RUN=1 ;;
  "") ;;
  *) die "Unknown option: $1" ;;
esac

# Global skill dirs of the AI tools found on this machine (AGENTS.md 1단계 checks).
tool_dirs() {
  command -v claude >/dev/null 2>&1 && echo "$HOME/.claude/skills"
  if command -v codex >/dev/null 2>&1 || command -v gemini >/dev/null 2>&1 || command -v cline >/dev/null 2>&1 \
     || [ -n "$(find "$HOME/.vscode/extensions" "$HOME/.cursor/extensions" -maxdepth 1 -name 'saoudrizwan.claude-dev*' 2>/dev/null | head -1)" ]; then
    echo "$HOME/.agents/skills"
  fi
  if command -v agy >/dev/null 2>&1 || [ -n "$(find /Applications -maxdepth 1 -name 'Antigravity*.app' 2>/dev/null | head -1)" ]; then
    echo "$HOME/.gemini/antigravity/skills"
  fi
  if command -v cursor-agent >/dev/null 2>&1 || [ -d /Applications/Cursor.app ]; then
    echo "$HOME/.cursor/skills"
  fi
  return 0
}

# Procedure sections of AGENTS.md, with repo-relative doc links made absolute.
render_skill() {
  cat <<EOF
---
name: openskill-install
description: 외부 AI 스킬·도구를 고른 AI 툴(Claude, Codex, Gemini, Antigravity, Cursor, Cline)에 설치하거나 초기화한다. "/openskill-install", "스킬 설치해줘", "스킬 골라서 설치해줘", "스킬 초기화해줘", "install skills"처럼 스킬 설치·변경·제거를 요청할 때 쓴다. /openskill-install은 picker.html을 열고, 내려받은 picker-selection.json의 미설치·전역·지역·설치를 설치에 쓴다.
---

# openskill-install

이 스킬은 \`$REPO_ROOT/bootstrap.sh\`가 \`$REPO_ROOT/AGENTS.md\`에서 만들었다. 내용이 다르면 AGENTS.md가 기준이다.

- 저장소: \`$REPO_ROOT\` (스크립트 \`install.sh\`, \`uninstall.sh\`, \`snapshot.sh\`, clone \`works/<repo>\`)
- 현재 작업 폴더(cwd)가 **프로젝트 루트**다. 명령은 cwd에서 \`$REPO_ROOT/install.sh\`처럼 절대 경로로 실행한다.
- 전역 설정: \`$OPENSKILL_HOME/manifest-setup.local.md\` (AI 툴, 전역 스킬, 도구) · 지역 설정: \`<프로젝트>/manifest-setup.local.md\` (지역 스킬)
- 설치 원칙, 툴별 경로, 저장소 추가 절차는 \`$REPO_ROOT/AGENTS.md\`를 읽는다.

EOF
  awk '/^## 설치 요청 처리 절차/{p=1} /^## Flow/{p=0} p' "$REPO_ROOT/AGENTS.md" \
    | sed -E "s#\]\(([A-Za-z0-9_.-]+\.md)\)#]($REPO_ROOT/\1)#g"
}

log "Repo: $REPO_ROOT  Home: $OPENSKILL_HOME  dry-run=$DRY_RUN"
grep -q '^## 설치 요청 처리 절차' "$REPO_ROOT/AGENTS.md" || die "AGENTS.md에 '## 설치 요청 처리 절차' 구역이 없음"
dirs="$(tool_dirs)"
[ -n "$dirs" ] || die "설치된 AI 툴을 찾지 못함"

if [ "$DRY_RUN" = 1 ]; then
  log "  [dry-run] write $OPENSKILL_HOME/repo, $SKILL_DIR/SKILL.md ($(render_skill | wc -l | tr -d ' ') lines)"
  while IFS= read -r d; do log "  [dry-run] link $d/openskill-install -> $SKILL_DIR"; done <<< "$dirs"
  exit 0
fi

mkdir -p "$SKILL_DIR"
migrate_state
printf '%s\n' "$REPO_ROOT" > "$OPENSKILL_HOME/repo"
render_skill > "$SKILL_DIR/SKILL.md"
log "wrote $SKILL_DIR/SKILL.md"
while IFS= read -r d; do
  link_one "$SKILL_DIR" "$d/openskill-install" openskill-install
  log "linked $d/openskill-install"
done <<< "$dirs"
[ "$CONFLICTS" = 0 ] || die "openskill-install 링크 충돌 ${CONFLICTS}건 - 위 CONFLICT 줄 확인"
