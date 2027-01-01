#!/usr/bin/env bash
# Clones repos into <repo>/works and symlinks their skills into the selected AI
# tools (Claude plugins install natively). Run it from the project folder. See AGENTS.md.
#   global file  $OPENSKILL_HOME/manifest-setup.local.md : AI tools, 전역 skills, tools
#   project file <project>/manifest-setup.local.md       : 지역 skills
#
# Usage: <repo>/install.sh [--dry-run] [--link-only] [--update-clones] [--update] [--prune]
#                          [--local-only] [--project DIR]
#   --dry-run        print install commands; install and link nothing
#   --link-only      skip install commands; only (re)collect and (re)link
#   --update-clones  git pull --ff-only clones that already exist
#   --update         bring what is installed up to date (clones, Claude plugins, CLIs); installs
#                    nothing new, goes on after a failed repo and exits 1 at the end
#   --local-only     process only the project file's 지역 skills
#   --prune          remove links of repos no longer selected (reported as STALE otherwise)
#   --project DIR    project root for 지역 skills (default: current directory)
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/home.sh
source "${REPO_ROOT}/lib/home.sh"
# Origin of every linked skill; links break if it moves.
STORE_DIR="${OPENSKILL_STORE:-$REPO_ROOT/works}"
STATE_FILE="${OPENSKILL_HOME}/install-links"
PLUGIN_FILE="${OPENSKILL_HOME}/install-plugins"
GLOBAL_SETUP="${OPENSKILL_HOME}/manifest-setup.local.md"
HOLD_FILE="${OPENSKILL_HOME}/update-hold"
PROJECT_DIR="$PWD"
LOCAL_ONLY=0

# shellcheck source=lib/common.sh
source "${REPO_ROOT}/lib/common.sh"
source "${REPO_ROOT}/lib/targets.sh"
source "${REPO_ROOT}/lib/repos.sh"

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)       DRY_RUN=1 ;;
    --link-only)     LINK_ONLY=1 ;;
    --update-clones) UPDATE_CLONES=1 ;;
    --update)        UPDATE=1; UPDATE_CLONES=1 ;;
    --local-only)    LOCAL_ONLY=1 ;;
    --prune)         PRUNE=1 ;;
    --project)       [ $# -ge 2 ] || die "--project needs a directory"; PROJECT_DIR="$2"; shift ;;
    *)               die "Unknown option: $1" ;;
  esac
  shift
done

[ -d "$PROJECT_DIR" ] || die "project directory does not exist: $PROJECT_DIR"
PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"
# Same rule as project_dir in scripts/selection.py; pwd -P so a symlink cannot hide it.
case "$(cd "$PROJECT_DIR" && pwd -P)/" in
  "$(cd "$REPO_ROOT" && pwd -P)"/*) die "저장소 폴더에는 설치하지 않는다: 프로젝트 폴더에서 실행한다" ;;
esac
PROJECT_SETUP="${PROJECT_DIR}/manifest-setup.local.md"
[ -f "$GLOBAL_SETUP" ] || die "전역 설정 파일이 없음: $GLOBAL_SETUP (AGENTS.md 설치 요청 처리 절차로 만든다)"

mkdir -p "$OPENSKILL_HOME"

# Install lock (docs/design/link-management/api_spec.md 4.5): one mkdir-based lock shared
# with uninstall.sh and selection.py apply. --dry-run changes nothing, so it never locks.
LOCK_DIR="$OPENSKILL_HOME/lock"
LOCK_HELD=0
SOURCES_FILE=""
take_lock() {
  local pid
  if mkdir "$LOCK_DIR" 2>/dev/null; then printf '%s\n' "$$" > "$LOCK_DIR/pid"; LOCK_HELD=1; return 0; fi
  pid="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
  # shortcut: a dead pid that is reused by another process looks alive, so the lock stays.
  if [[ "$pid" =~ ^[0-9]+$ ]] && ! kill -0 "$pid" 2>/dev/null; then
    warn "죽은 잠금을 치움 (pid $pid)"
    rm -rf "$LOCK_DIR"
    if mkdir "$LOCK_DIR" 2>/dev/null; then printf '%s\n' "$$" > "$LOCK_DIR/pid"; LOCK_HELD=1; return 0; fi
    pid="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
  fi
  if [[ "$pid" =~ ^[0-9]+$ ]]; then die "다른 설치가 실행 중 (pid $pid)"; fi
  die "다른 설치가 실행 중 (pid ?) - 실행 중인 설치가 없으면 ${LOCK_DIR}를 지운다"
}
# One EXIT trap: a second `trap ... EXIT` later would replace this one and leave the lock behind.
cleanup() {
  [ -z "$SOURCES_FILE" ] || rm -f "$SOURCES_FILE"
  if [ "$LOCK_HELD" = 1 ] && [ "$(cat "$LOCK_DIR/pid" 2>/dev/null || true)" = "$$" ]; then rm -rf "$LOCK_DIR"; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
[ "$DRY_RUN" = 1 ] || take_lock

migrate_state
skill_md="$OPENSKILL_HOME/skill/openskill/SKILL.md"
if [ -f "$skill_md" ] && [ "$REPO_ROOT/AGENTS.md" -nt "$skill_md" ]; then
  warn "AGENTS.md가 openskill 스킬보다 새로움 - $REPO_ROOT/bootstrap.sh 재실행"
fi
[ "$OPENSKILL_HOME" != "$OLD_OPENSKILL_HOME" ] || warn "상태 폴더가 아직 옛 위치($OLD_OPENSKILL_HOME)에 있음 - $REPO_ROOT/bootstrap.sh 를 다시 실행해 $NEW_OPENSKILL_HOME 로 옮김"
# The skill used to be openskill-install. Its links stay until bootstrap.sh moves them (never pruned here).
if [ -f "$STATE_FILE" ] && awk -F'\t' '$2 == "openskill-install" {f = 1} END {exit !f}' "$STATE_FILE"; then
  warn "옛 이름 openskill-install 링크가 남아 있음 - $REPO_ROOT/bootstrap.sh 를 다시 실행해 openskill 로 옮김 (STALE 로 보지 않고 --prune 도 지우지 않음)"
fi

# <file> : emits "repo|scope" for every selected option. scope: global | local |
# tool, or "conflict" (미설치 plus another option) / "unset" (nothing checked).
parse_setup() {
  awk '
    function flush() {
      if (repo == "") return
      if (!none && !glob && !loc && !inst) { print repo "|unset"; return }
      if (none && (glob || loc || inst)) { print repo "|conflict"; return }
      if (glob) print repo "|global"
      if (inst) print repo "|tool"
      if (loc)  print repo "|local"
    }
    /^## [0-9]+\. / { flush(); repo = $0; sub(/^## [0-9]+\. /, "", repo)
                      none = glob = loc = inst = 0; next }
    # Spaces inside the box are tolerated: [x], [ x], [x ], [X], [ ], [].
    /^- \[[[:space:]]*[xX][[:space:]]*\] 미설치/ { none = 1; next }
    /^- \[[[:space:]]*[xX][[:space:]]*\] 전역/   { glob = 1; next }
    /^- \[[[:space:]]*[xX][[:space:]]*\] 지역/   { loc = 1; next }
    /^- \[[[:space:]]*[xX][[:space:]]*\] 설치/   { inst = 1; next }
    END { flush() }
  ' "$1"
}

# <file> : AI tools checked under "# AI 툴 선택": "-" when the section exists but
# nothing is checked, nothing at all when the section is absent.
parse_ai_tools() {
  awk '
    /^# / { in_ai = ($0 ~ /^# AI 툴/); if (in_ai) seen = 1; next }
    /^## / { in_ai = 0; next }
    in_ai && /^- \[[[:space:]]*[xX][[:space:]]*\] / {
      t = $0; sub(/^- \[[^]]*\] /, "", t); sub(/[[:space:]].*/, "", t); out = out " " t
    }
    END { if (seen) print (out == "" ? "-" : substr(out, 2)) }
  ' "$1"
}

LINK_TOOLS="$(parse_ai_tools "$GLOBAL_SETUP")"
[ -n "$LINK_TOOLS" ] || die "전역 설정 파일에 'AI 툴 선택' 구역이 없음: $GLOBAL_SETUP"
for t in $LINK_TOOLS; do
  case "$t" in
    Claude|Codex|Cline|Gemini|Antigravity|Cursor) ;;
    -) die "AI 툴 선택에서 툴을 하나 이상 체크해야 함" ;;
    *) die "Unknown AI tool in setup file: $t" ;;
  esac
done

# Each file contributes only its own scopes: global file 전역/설치, project file 지역.
# (Functions, not $( ... case ... ): bash 3.2 misparses case patterns inside $( ).)
global_entries() {
  local repo scope
  parse_setup "$GLOBAL_SETUP" | while IFS='|' read -r repo scope; do
    case "$scope" in
      local) warn "$repo: 전역 설정 파일의 '지역' 체크는 무시함 (지역은 프로젝트 파일에 기록)" ;;
      *)     printf '%s|%s\n' "$repo" "$scope" ;;
    esac
  done
}
project_entries() {
  local repo scope
  [ -f "$PROJECT_SETUP" ] || return 0
  [ -z "$(parse_ai_tools "$PROJECT_SETUP" | tr -d -- '-')" ] \
    || warn "프로젝트 설정 파일의 AI 툴 체크는 무시함 (전역 설정 파일 기준)"
  parse_setup "$PROJECT_SETUP" | while IFS='|' read -r repo scope; do
    case "$scope" in
      local|conflict) printf '%s|%s\n' "$repo" "$scope" ;;
      global|tool)    warn "$repo: 프로젝트 설정 파일의 '$scope' 체크는 무시함 (전역 설정 파일에 기록)" ;;
    esac
  done
}
entries="$(global_entries; project_entries)"
entries="$(printf '%s\n' "$entries" | grep -v '^$' || true)"

log "Global setup: $GLOBAL_SETUP"
log "Project: $PROJECT_DIR (setup: $([ -f "$PROJECT_SETUP" ] && echo "$PROJECT_SETUP" || echo none))"
log "dry-run=$DRY_RUN link-only=$LINK_ONLY update-clones=$UPDATE_CLONES store=$STORE_DIR"
log "Link tools: $LINK_TOOLS"
[ -n "$entries" ] || [ "$PRUNE" = 1 ] || [ "$UPDATE" = 1 ] || die "Nothing selected. (선택에서 뺀 항목을 지우려면 --prune)"
# Before stale_links: a conflicted repo would otherwise count as unselected.
conflicted="$(printf '%s\n' "$entries" | awk -F'|' '$2 == "conflict" {print $1}')"
[ -z "$conflicted" ] || die "$(printf '%s ' $conflicted): 미설치와 다른 옵션이 함께 체크됨"

# Pruned before linking, so a conflict winner can take the freed name this run.
# The install skill (openskill, and its old name openskill-install) comes from
# bootstrap.sh, not from a selection.
selected="$(printf '%s\n' "$entries" | awk -F'|' '$2 == "global" || $2 == "tool" {print "global|" $1} $2 == "local" {print "local|" $1}'
               echo "global|openskill"
               echo "global|openskill-install")"
stale_links "$selected"
stale_plugins "$selected"
if [ -z "$entries" ]; then
  if [ "$UPDATE" = 1 ]; then log "Nothing selected."; else log "Nothing selected: --prune only."; fi
  if [ "$DRY_RUN" = 1 ]; then log "Dry run complete."; else verify_links; fi
  exit 0
fi

[ "$LOCAL_ONLY" = 0 ] || entries="$(printf '%s\n' "$entries" | grep '|local$' || true)"
# Tools are installed by hand, so --update leaves them alone.
[ "$UPDATE" = 0 ] || entries="$(printf '%s\n' "$entries" | grep -v '|tool$' || true)"
if [ -z "$entries" ]; then log "Nothing to process."; exit 0; fi

installed_bases=()
update_failed=""
SOURCES_FILE="$(mktemp)"

expected="$(printf '%s\n' "$entries" | wc -l | tr -d ' ')"
processed=0
while IFS='|' read -r repo scope; do
  processed=$((processed + 1))
  case "$scope" in
    unset)       warn "$repo: 체크된 옵션이 없어 미설치로 처리함"; continue ;;
    conflict)    die "$repo: 미설치와 다른 옵션이 함께 체크됨" ;;
    global|tool) base="$HOME" ;;
    local)       base="$PROJECT_DIR" ;;
  esac
  log "== $repo ($scope: $base)"
  : > "$SOURCES_FILE"
  if [ "$UPDATE" = 1 ]; then
    if grep -qxF -- "$repo" "$HOLD_FILE" 2>/dev/null; then log "  update-hold에 있어 건너뜀"; continue; fi
    if ! repo_installed "$repo" "$base"; then warn "$repo: 아직 설치되지 않음 - 건너뜀"; continue; fi
    # A subshell, so one failing repo ends only its own recipe. Not `( ) || ...`: that turns set -e off.
    set +e; (set -e; install_repo "$repo" "$scope" "$base" < /dev/null; [ "$plugin_update_failed" = 0 ] || exit "$PARTIAL_RC"); rc=$?; set -e
    if [ "$rc" -ne 0 ]; then warn "$repo: 갱신 실패 (코드 $rc)"; update_failed="$update_failed $repo"; fi
    # The clone did move on a partial failure, so its links must follow it.
    if [ "$rc" -ne 0 ] && [ "$rc" -ne "$PARTIAL_RC" ]; then continue; fi
    if [ "$DRY_RUN" = 1 ]; then continue; fi
    link_sources "$scope" "$base"
    if [ -s "$SOURCES_FILE" ]; then drop_vanished "$repo"; fi
    continue
  fi
  # </dev/null: installers (npx, claude) must not consume the entry list on stdin.
  install_repo "$repo" "$scope" "$base" < /dev/null
  if [ "$DRY_RUN" = 1 ] || [ "$scope" = "tool" ]; then continue; fi
  link_sources "$scope" "$base"
  # A clone that was put back to an older commit lacks the newer skills.
  if [ "$LINK_ONLY" = 1 ] && [ -s "$SOURCES_FILE" ]; then drop_vanished "$repo"; fi
  installed_bases+=("$scope|$base")
done <<< "$entries"

# Guards against an installer silently eating the loop input.
[ "$processed" -eq "$expected" ] || die "processed $processed of $expected entries; the run stopped early"
log "Processed $processed/$expected entries."

if [ -n "$update_failed" ]; then log "Update failed:$update_failed"; fi
if [ "$DRY_RUN" = 1 ]; then log "Dry run complete."; [ -z "$update_failed" ]; exit; fi
verify_links
[ -z "$update_failed" ]
