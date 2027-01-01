#!/usr/bin/env bash
# Generates the global "openskill" skill from AGENTS.md and links it into
# the global skill dir of every installed AI tool. Rerun after editing AGENTS.md.
# Usage: ./bootstrap.sh [--dry-run]
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/home.sh
source "${REPO_ROOT}/lib/home.sh"
SKILL_NAME=openskill
# The skill used to be called openskill-install; its links, record and folder are moved away below.
OLD_SKILL_NAME=openskill-install
set_paths() {
  STATE_FILE="${OPENSKILL_HOME}/install-links"
  SKILL_DIR="${OPENSKILL_HOME}/skill/${SKILL_NAME}"
  OLD_SKILL_DIR="${OPENSKILL_HOME}/skill/${OLD_SKILL_NAME}"
}
set_paths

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
name: ${SKILL_NAME}
description: 외부 AI 스킬·도구를 고른 AI 툴(Claude, Codex, Gemini, Antigravity, Cursor, Cline)에 설치하거나 초기화한다. "/openskill", "스킬 설치해줘", "스킬 골라서 설치해줘", "스킬 초기화해줘", "install skills"처럼 스킬 설치·변경·제거를 요청할 때 쓴다. /openskill은 picker.html을 열고, 내려받은 picker-selection.json의 미설치·전역·지역·설치를 설치에 쓴다.
---

# ${SKILL_NAME}

이 스킬은 \`$REPO_ROOT/bootstrap.sh\`가 \`$REPO_ROOT/AGENTS.md\`에서 만들었다. 내용이 다르면 AGENTS.md가 기준이다.

- 저장소: \`$REPO_ROOT\` (스크립트 \`install.sh\`, \`uninstall.sh\`, \`snapshot.sh\`, clone \`works/<repo>\`)
- 현재 작업 폴더(cwd)가 **프로젝트 루트**다. 명령은 cwd에서 \`$REPO_ROOT/install.sh\`처럼 절대 경로로 실행한다.
- 전역 설정: \`$OPENSKILL_HOME/manifest-setup.local.md\` (AI 툴, 전역 스킬, 도구) · 지역 설정: \`<프로젝트>/manifest-setup.local.md\` (지역 스킬)
- 설치 원칙, 툴별 경로, 저장소 추가 절차가 필요할 때만 \`$REPO_ROOT/AGENTS.md\`에서 그 구역만 읽는다(예: \`awk '/^## /{p=(\$0=="## 설치 원칙")} p' $REPO_ROOT/AGENTS.md\`). 아래 절차는 그 문서와 같은 내용이라 다시 읽지 않는다.

EOF
  awk '/^## 설치 요청 처리 절차/{p=1} /^## Flow/{p=0} p' "$REPO_ROOT/AGENTS.md" \
    | sed -E "s#\]\(([A-Za-z0-9_.-]+\.md)\)#]($REPO_ROOT/\1)#g"
}

log "Repo: $REPO_ROOT  Home: $OPENSKILL_HOME  dry-run=$DRY_RUN"
grep -q '^## 설치 요청 처리 절차' "$REPO_ROOT/AGENTS.md" || die "AGENTS.md에 '## 설치 요청 처리 절차' 구역이 없음"
dirs="$(tool_dirs)"
[ -n "$dirs" ] || die "설치된 AI 툴을 찾지 못함"

# Old-name links this script made and may remove. All three must hold: a symlink,
# recorded in STATE_FILE as ours, pointing at the old skill folder. Candidates are
# the links in the current tool dirs plus every recorded one (tool dirs that are
# gone from tool_dirs); anything else is only reported by old_link_state.
old_candidates() {
  { while IFS= read -r d; do printf '%s\n' "$d/$OLD_SKILL_NAME"; done <<< "$dirs"
    [ -f "$STATE_FILE" ] && awk -F'\t' -v o="$OLD_SKILL_NAME" '$2 == o {print $1}' "$STATE_FILE"
  } | sort -u
}
is_our_old_link() {
  [ -L "$1" ] && [ "$(link_owner "$1")" = "$OLD_SKILL_NAME" ] && [ "$(readlink "$1")" = "$OLD_SKILL_DIR" ]
}

# True when the new name at <dest> belongs to someone else (link_one would not take it).
new_link_blocked() {
  local dest="$1"
  if [ -L "$dest" ]; then
    [ "$(readlink "$dest")" = "$SKILL_DIR" ] && return 1
    [ ! -e "$dest" ] || [ "$(link_owner "$dest")" = "$SKILL_NAME" ] || [ "$(conflict_winner "$SKILL_NAME")" = "$SKILL_NAME" ] && return 1
    return 0
  fi
  [ -e "$dest" ]
}

blocked=0
while IFS= read -r d; do
  if new_link_blocked "$d/$SKILL_NAME"; then
    warn "CONFLICT (linked by another source): $d/$SKILL_NAME"; blocked=$((blocked + 1))
  fi
done <<< "$dirs"

# Moves the old state folder into ~/.openskill, which may already hold other files.
# "repo" goes last: lib/home.sh keeps using the old folder until it is there, so a rerun
# finishes an interrupted move.
move_home() {
  local from="$OLD_OPENSKILL_HOME" to="$NEW_OPENSKILL_HOME" path name dest target
  while IFS= read -r path; do
    name="${path##*/}"
    if [ -e "$to/$name" ] || [ -L "$to/$name" ]; then die "$to/$name 이 이미 있어 $from 을 옮기지 않음 - 두 파일을 확인하고 하나를 치운 뒤 다시 실행"; fi
  done < <(find "$from" -mindepth 1 -maxdepth 1 ! -name lock)
  mkdir "$from/lock" 2>/dev/null || die "다른 설치가 실행 중 (pid $(cat "$from/lock/pid" 2>/dev/null || echo '?')) - 실행 중인 설치가 없으면 $from/lock 을 지운다"
  trap 'rmdir "$OLD_OPENSKILL_HOME/lock" 2>/dev/null || true' EXIT
  mkdir -p "$to"
  while IFS= read -r path; do mv "$path" "$to/"; done < <(find "$from" -mindepth 1 -maxdepth 1 ! -name lock ! -name repo)
  # Our links into the old folder, also in tool dirs that tool_dirs no longer reports.
  if [ -f "$to/install-links" ]; then
    while IFS=$'\t' read -r dest _; do
      target="$(readlink "$dest" 2>/dev/null || true)"
      case "$target" in "$from"/*) rm "$dest"; ln -s "$to/${target#"$from"/}" "$dest" ;; esac
    done < "$to/install-links"
  fi
  [ ! -e "$from/repo" ] || mv "$from/repo" "$to/"
  rmdir "$from/lock" "$from"
  OPENSKILL_HOME="$to"; set_paths
  log "moved $from -> $to"
}

if [ "$DRY_RUN" = 1 ]; then
  [ "$OPENSKILL_HOME" != "$OLD_OPENSKILL_HOME" ] || log "  [dry-run] move $OLD_OPENSKILL_HOME -> $NEW_OPENSKILL_HOME (아래 경로도 새 폴더로 바뀜)"
  log "  [dry-run] write $OPENSKILL_HOME/repo, $SKILL_DIR/SKILL.md ($(render_skill | wc -l | tr -d ' ') lines)"
  [ "$blocked" = 0 ] || die "$SKILL_NAME 링크 충돌 ${blocked}건 - 위 CONFLICT 줄 확인 (옛 링크는 그대로 둠)"
  while IFS= read -r old; do
    if is_our_old_link "$old"; then log "  [dry-run] remove old link $old"
    elif [ -L "$old" ] || [ -e "$old" ]; then log "  [dry-run] keep $old (not ours: not a recorded symlink to $OLD_SKILL_DIR)"; fi
  done <<< "$(old_candidates)"
  [ ! -e "$OLD_SKILL_DIR" ] || log "  [dry-run] remove old skill file $OLD_SKILL_DIR/SKILL.md (folder only if empty)"
  while IFS= read -r d; do log "  [dry-run] link $d/$SKILL_NAME -> $SKILL_DIR"; done <<< "$dirs"
  exit 0
fi

# A conflict on the new name stops here, before any old link goes: never end up with no install skill.
[ "$blocked" = 0 ] || die "$SKILL_NAME 링크 충돌 ${blocked}건 - 위 CONFLICT 줄 확인 (옛 링크는 그대로 둠)"

[ "$OPENSKILL_HOME" != "$OLD_OPENSKILL_HOME" ] || move_home
mkdir -p "$SKILL_DIR"
migrate_state
printf '%s\n' "$REPO_ROOT" > "$OPENSKILL_HOME/repo"
render_skill > "$SKILL_DIR/SKILL.md"
log "wrote $SKILL_DIR/SKILL.md"

# Move off the old name: new SKILL.md is already written, so the new link has a target.
old_still_linked=0
while IFS= read -r old; do
  [ -n "$old" ] || continue
  if is_our_old_link "$old"; then
    rm "$old"; log "removed old link $old"
    tmp="$(mktemp)"; awk -F'\t' -v d="$old" -v o="$OLD_SKILL_NAME" '!($1 == d && $2 == o)' "$STATE_FILE" > "$tmp" && mv "$tmp" "$STATE_FILE"
  elif [ -L "$old" ] || [ -e "$old" ]; then
    warn "kept $old: not a symlink we recorded to $OLD_SKILL_DIR"
    [ "$(readlink "$old" 2>/dev/null)" != "$OLD_SKILL_DIR" ] || old_still_linked=1
  else
    # Record only; nothing is on disk any more.
    [ -f "$STATE_FILE" ] || continue
    tmp="$(mktemp)"; awk -F'\t' -v d="$old" -v o="$OLD_SKILL_NAME" '!($1 == d && $2 == o)' "$STATE_FILE" > "$tmp" && mv "$tmp" "$STATE_FILE"
  fi
done <<< "$(old_candidates)"
if [ -e "$OLD_SKILL_DIR" ] || [ -L "$OLD_SKILL_DIR" ]; then
  if [ "$old_still_linked" = 1 ]; then
    warn "kept $OLD_SKILL_DIR: a link we did not remove still points at it"
  else
    rm -f "$OLD_SKILL_DIR/SKILL.md"
    rmdir "$OLD_SKILL_DIR" 2>/dev/null && log "removed old skill folder $OLD_SKILL_DIR" \
      || warn "kept $OLD_SKILL_DIR: other files are in it"
  fi
fi

while IFS= read -r d; do
  link_one "$SKILL_DIR" "$d/$SKILL_NAME" "$SKILL_NAME"
  log "linked $d/$SKILL_NAME"
done <<< "$dirs"
[ "$CONFLICTS" = 0 ] || die "$SKILL_NAME 링크 충돌 ${CONFLICTS}건 - 위 CONFLICT 줄 확인"
