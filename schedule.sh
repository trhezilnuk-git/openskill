#!/usr/bin/env bash
# Registers scripts/daily-update.sh as a daily macOS LaunchAgent.
# Usage: ./schedule.sh install [--at HH:MM] | status | run | remove
# Contract: docs/design/daily-update/api_spec.md
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Folders the user moved; the scheduled job does not see the shell's variables.
CUSTOM_HOME="${OPENSKILL_HOME:-}" CUSTOM_STORE="${OPENSKILL_STORE:-}"
# shellcheck source=lib/home.sh
source "$REPO_ROOT/lib/home.sh"
LABEL=com.openskill.daily-update
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
APP="$OPENSKILL_HOME/openskill-update.app"
DAILY="$REPO_ROOT/scripts/daily-update.sh"
DOMAIN="gui/$(id -u)"
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
usage() { echo "Usage: $0 install [--at HH:MM] | status | run | remove" >&2; exit 1; }

# macOS blocks background jobs from ~/Documents. A small app of our own can be allowed there
# once, without opening the folder to every background bash job.
build_app() {
  local info="$APP/Contents/Info.plist"
  # A rebuilt app counts as a new one and loses the permission, so keep it while the path is the same.
  if [ "$(plutil -extract OpenskillScript raw "$info" 2>/dev/null)" = "$DAILY" ] && codesign --verify "$APP" 2>/dev/null; then return 0; fi
  rm -rf "$APP"
  osacompile -o "$APP" -e "$(python3 -I - "$DAILY" <<'PY'
import sys
path = sys.argv[1].replace("\\", "\\\\").replace('"', '\\"')
print(f'''try
	do shell script "/bin/bash " & quoted form of "{path}" & " --scheduled"
on error
	display notification "갱신을 실행하지 못했습니다. 문서 폴더 접근을 허용했는지 확인하세요." with title "openskill 갱신"
end try''')
PY
)"
  plutil -replace CFBundleIdentifier -string "$LABEL" "$info"
  plutil -replace CFBundleName -string openskill-update "$info"
  plutil -replace LSUIElement -bool true "$info"
  plutil -replace NSDocumentsFolderUsageDescription -string "설치된 스킬과 저장소를 매일 갱신하는 데 필요합니다." "$info"
  plutil -replace OpenskillScript -string "$DAILY" "$info"
  codesign --force -s - "$APP" 2>/dev/null
}

# <HH:MM> : the set time plus two hourly retries (daily-update.sh skips them once today is done).
write_plist() {
  local exe; exe="$APP/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$APP/Contents/Info.plist")"
  mkdir -p "$(dirname "$PLIST")"
  python3 -I - "$PLIST" "$LABEL" "$exe" "$1" "$PATH" "$CUSTOM_HOME" "$CUSTOM_STORE" <<'PY'
import plistlib, sys
out, label, exe, at, path, home, store = sys.argv[1:]
custom = {k: v for k, v in (("OPENSKILL_HOME", home), ("OPENSKILL_STORE", store)) if v}
hour, minute = map(int, at.split(":"))
with open(out, "wb") as f:
    plistlib.dump({
        "Label": label, "ProgramArguments": [exe], "RunAtLoad": True,
        "StartCalendarInterval": [{"Hour": h, "Minute": minute} for h in range(hour, min(hour + 3, 24))],
        "EnvironmentVariables": {"PATH": path, "OPENSKILL_UPDATE_AT": at, **custom},
    }, f)
PY
}

loaded() { launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1; }
unload() {
  loaded || return 0
  launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
  local i; for i in 1 2 3 4 5 6 7 8 9 10; do loaded || return 0; sleep 0.5; done
  die "이미 등록된 작업을 내리지 못함: $LABEL"
}

[ "$(uname)" = Darwin ] || die "macOS에서만 등록할 수 있음"
cmd="${1:-}"; [ $# -eq 0 ] || shift
case "$cmd" in
  install)
    at=06:00
    if [ $# -gt 0 ]; then { [ "$1" = --at ] && [ $# -eq 2 ]; } || usage; at="$2"; fi
    [[ "$at" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ ]] || die "시각은 HH:MM (00:00~23:59): $at"
    [ "$(cat "$OPENSKILL_HOME/repo" 2>/dev/null)" = "$REPO_ROOT" ] \
      || die "전역 스킬이 가리키는 저장소가 아님: $REPO_ROOT - 쓸 저장소에서 ./bootstrap.sh 를 먼저 실행"
    unload; build_app; write_plist "$at"
    launchctl bootstrap "$DOMAIN" "$PLIST" || die "등록 실패: $PLIST"
    echo "등록됨: 매일 $at (네트워크가 없거나 다른 설치 중이면 1시간 간격으로 2번 더 시도)"
    echo "오늘 $at 이 지났고 아직 갱신하지 않았으면 지금 바로 시작함. 문서 폴더 접근 창이 나오면 허용을 누름"
    ;;
  status)
    loaded && [ -f "$PLIST" ] || { echo "등록되지 않음"; exit 1; }
    echo "등록됨: 매일 $(plutil -extract EnvironmentVariables.OPENSKILL_UPDATE_AT raw "$PLIST")"
    echo "마지막 실행: $(cat "$OPENSKILL_HOME/updates/last" 2>/dev/null || echo 없음)"
    run="$(cut -d' ' -f3- "$OPENSKILL_HOME/updates/last" 2>/dev/null || true)"
    [ ! -f "$run/summary.txt" ] || cat "$run/summary.txt"
    [ ! -s "$OPENSKILL_HOME/update-hold" ] || echo "갱신 제외: $(tr '\n' ' ' < "$OPENSKILL_HOME/update-hold")"
    ;;
  run) exec /bin/bash "$DAILY" ;;
  remove)
    unload
    tccutil reset SystemPolicyDocumentsFolder "$LABEL" >/dev/null 2>&1 || true
    rm -rf "$APP" "$PLIST"
    echo "해제됨 (기록은 $OPENSKILL_HOME/updates 에 남음)"
    ;;
  *) usage ;;
esac
