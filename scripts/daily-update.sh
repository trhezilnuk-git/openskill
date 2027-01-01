#!/bin/bash
# Updates this repository, the selected skill repositories and their Claude plugins, for the
# global setup and every project with local skills. Contract: docs/design/daily-update/api_spec.md.
# Usage: daily-update.sh [--scheduled]
#   --scheduled : used by schedule.sh. Skips before OPENSKILL_UPDATE_AT and when today is done, exits 0.
set -uo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=../lib/home.sh
source "$REPO_ROOT/lib/home.sh"
export PATH="${OPENSKILL_UPDATE_PATH:-$PATH:/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin}"
# Nobody is there to answer a prompt, and a stalled download must end.
export GIT_TERMINAL_PROMPT=0 GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=60
STORE_DIR="${OPENSKILL_STORE:-$REPO_ROOT/works}"
UPDATES="$OPENSKILL_HOME/updates"
LAST="$UPDATES/last"   # "<date> <ok|failed|deferred> <run folder>"
KEEP_DAYS=30
TIMEOUT="${OPENSKILL_UPDATE_TIMEOUT:-1800}"   # seconds for one install.sh run
TIMEOUT_RC=124
NETWORK_TRIES=10

held() { grep -qxF -- "$1" "$OPENSKILL_HOME/update-hold" 2>/dev/null; }

notify() {
  osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title "openskill 갱신"' -e 'end run' "$1" >/dev/null 2>&1 || true
}

# <result> <message> : records the result, tells the user and ends the run.
finish() {
  printf '%s %s %s\n' "$(date +%F)" "$1" "$RUN" > "$LAST"
  echo "## $1: $2"
  printf '%s: %s\n' "$1" "$2" > "$RUN/summary.txt"
  notify "$2"
  [ "$SCHEDULED" = 0 ] || exit 0
  [ "$1" = ok ]; exit $?
}

# limited <seconds> <cmd...> : ends the command and everything it started after the limit
# (macOS has no timeout command), or when this run is stopped: the command has its own process
# group, so Ctrl-C alone would not reach it. TERM first, so install.sh releases its lock.
limited() {
  python3 -I -c '
import os, signal, subprocess, sys
rc, limit, cmd = int(sys.argv[1]), float(sys.argv[2]), sys.argv[3:]
stops = (signal.SIGINT, signal.SIGTERM, signal.SIGHUP)
class Stopped(Exception): pass
def stop(num, frame): raise Stopped(num)
for s in stops: signal.signal(s, stop)
p = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, start_new_session=True)
try:
    code = p.wait(limit)
    sys.exit(code if code >= 0 else 128 - code)
except (subprocess.TimeoutExpired, Stopped) as why:
    for s in stops: signal.signal(s, signal.SIG_IGN)
    if isinstance(why, Stopped): rc = 128 + why.args[0]
    for sig in (signal.SIGTERM, signal.SIGKILL):
        try:
            os.killpg(p.pid, sig)
            p.wait(10)
        except (subprocess.TimeoutExpired, ProcessLookupError, PermissionError):
            pass
    sys.exit(rc)
' "$TIMEOUT_RC" "$@"
}

# Lines "name<TAB>version" for this repository, every clone and every Claude plugin.
versions() {
  local d
  printf 'openskill\t%s\n' "$(git -C "$REPO_ROOT" rev-parse HEAD)"
  for d in "$STORE_DIR"/*/; do
    [ ! -d "$d/.git" ] || printf '%s\t%s\n' "$(basename "$d")" "$(git -C "$d" rev-parse HEAD)"
  done
  limited 120 claude plugin list 2>/dev/null \
    | awk '/❯/ { id = $2 } /Version:/ { v = $2 } /Scope:/ { if (id) print "plugin:" id ":" $2 "\t" v; id = "" }' | sort -u
}

wait_for_network() {
  local i
  for i in $(seq "$NETWORK_TRIES"); do
    git -C "$REPO_ROOT" ls-remote -q origin HEAD >/dev/null 2>&1 && return 0
    [ "$i" = "$NETWORK_TRIES" ] || sleep "${OPENSKILL_UPDATE_WAIT:-15}"
  done
  return 1
}

# Only a clean main follows origin. picker.html is rebuilt by /openskill, so it does not count as an edit.
update_self() {
  local branch edits
  branch="$(git -C "$REPO_ROOT" symbolic-ref --short -q HEAD)"
  edits="$(git -C "$REPO_ROOT" status --porcelain --untracked-files=no | grep -v ' picker\.html$')"
  if [ "$branch" != main ] || [ -n "$edits" ]; then
    echo "WARN: openskill: main이 아니거나 수정한 파일이 있어 갱신하지 않음 (branch: ${branch:-없음})"; return 1
  fi
  git -C "$REPO_ROOT" checkout -q HEAD -- picker.html || return 1
  git -C "$REPO_ROOT" pull --ff-only || return 1
  # The global install skill is generated from AGENTS.md. Once uninstalled it stays away.
  local skill="$OPENSKILL_HOME/skill/openskill/SKILL.md"
  if [ -f "$skill" ] && [ "$REPO_ROOT/AGENTS.md" -nt "$skill" ]; then /bin/bash "$REPO_ROOT/bootstrap.sh"; fi
}

# Projects with recorded links or plugins that still have a local setup file.
projects() {
  { sed -nE 's#/\.(claude/skills|agents/skills|cursor/rules|cursor/skills)/.*##p' "$OPENSKILL_HOME/install-links"
    cut -f3 "$OPENSKILL_HOME/install-plugins"; } 2>/dev/null | sort -u | while IFS= read -r p; do
    [ "$p" = "$HOME" ] || [ ! -f "$p/manifest-setup.local.md" ] || printf '%s\n' "$p"
  done
}

# install_update <install.sh args...> : adds the repos that failed to FAILED.
install_update() {
  local out="$RUN/install.out" rc
  limited "$TIMEOUT" /bin/bash "$REPO_ROOT/install.sh" --update "$@" > "$out" 2>&1; rc=$?
  cat "$out"
  [ "$rc" != "$TIMEOUT_RC" ] || echo "WARN: install.sh: 시간 초과 (${TIMEOUT}초)"
  if grep -q '^ERROR: 다른 설치가 실행 중' "$out"; then finish deferred "다른 설치가 실행 중이라 갱신을 미룸"; fi
  [ "$rc" = 0 ] || FAILED="$FAILED $(sed -n 's/^Update failed: //p' "$out")"
  [ "$rc" = 0 ] || grep -q '^Update failed: ' "$out" || FAILED="$FAILED install.sh"
  rm -f "$out"
}

run_update() {
  local project count names
  # Set here, not in main: a subshell drops inherited traps.
  trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP
  echo "# openskill update $(date '+%F %T') repo=$REPO_ROOT"
  if [ -z "$RESUMED" ]; then
    wait_for_network || finish deferred "네트워크에 연결되지 않아 갱신을 미룸"
    versions > "$RUN/before.tsv"
    if held openskill; then echo "openskill: update-hold에 있어 건너뜀"
    elif ! update_self; then FAILED="openskill"
    elif [ "$(git -C "$REPO_ROOT" rev-parse HEAD)" != "$(awk -F'\t' '$1 == "openskill" {print $2}' "$RUN/before.tsv")" ]; then
      # The scripts changed under us: go on with the new ones.
      export OPENSKILL_UPDATE_RESUME="$RUN"
      if [ "$SCHEDULED" = 1 ]; then exec /bin/bash "$0" --scheduled; else exec /bin/bash "$0"; fi
    fi
  fi
  # $UPDATES has no setup file, so this run is the global selection only.
  install_update --project "$UPDATES"
  while IFS= read -r project; do
    [ -z "$project" ] || install_update --local-only --project "$project"
  done <<< "$(projects)"
  versions > "$RUN/after.tsv"
  # name, old, new
  awk -F'\t' 'NR == FNR { old[$1] = $2; next } old[$1] != $2 { print $1 "\t" old[$1] "\t" $2 }' "$RUN/before.tsv" "$RUN/after.tsv" > "$RUN/changes.tsv"
  echo "## changes"; cat "$RUN/changes.tsv"
  find "$UPDATES" -mindepth 1 -maxdepth 1 -type d -name '20??-??-??-*' -mtime "+$KEEP_DAYS" -exec rm -rf {} +
  count="$(wc -l < "$RUN/changes.tsv" | tr -d ' ')"
  names="$(printf '%s\n' $FAILED | sort -u | tr '\n' ' ')"
  if [ -n "${FAILED// /}" ]; then finish failed "${count}개 갱신, 실패: ${names% }"; fi
  finish ok "${count}개 갱신"
}

main() {
  SCHEDULED=0 FAILED="" RESUMED="${OPENSKILL_UPDATE_RESUME:-}"
  case "${1:-}" in
    "") ;;
    --scheduled) SCHEDULED=1 ;;
    *) echo "Usage: $0 [--scheduled]" >&2; exit 1 ;;
  esac
  if [ "$SCHEDULED" = 1 ] && [ -z "$RESUMED" ]; then
    [[ "$(date +%H:%M)" < "${OPENSKILL_UPDATE_AT:-06:00}" ]] && exit 0
    grep -qE "^$(date +%F) (ok|failed) " "$LAST" 2>/dev/null && exit 0
  fi
  RUN="${RESUMED:-$UPDATES/$(date +%F-%H%M%S)}"
  mkdir -p "$RUN" || exit 1
  # Appended, because a resumed run continues the same log. A process substitution would outlive exit.
  if [ "$SCHEDULED" = 1 ]; then exec >> "$RUN/log" 2>&1; run_update; fi
  if [ -n "$RESUMED" ]; then run_update; fi
  ( run_update ) 2>&1 | tee -a "$RUN/log"
  exit "${PIPESTATUS[0]}"
}
main "$@"
