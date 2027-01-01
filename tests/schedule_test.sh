#!/usr/bin/env bash
# schedule.sh in a throwaway HOME. launchctl and tccutil are fakes, so nothing is registered.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[ "$(uname)" = Darwin ] || { echo "SKIP schedule: macOS only"; exit 0; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
export HOME="$T/home" OPENSKILL_HOME="$T/home/.openskill"; mkdir -p "$OPENSKILL_HOME" "$T/bin"
cat > "$T/bin/launchctl" <<SH
#!/bin/sh
echo "launchctl \$*" >> "$T/calls"
case "\$1" in bootstrap) touch "$T/loaded";; bootout) [ -e "$T/loaded" ] && rm "$T/loaded";; print) [ -e "$T/loaded" ];; esac
SH
printf '#!/bin/sh\necho "tccutil $*" >> "%s"\n' "$T/calls" > "$T/bin/tccutil"
chmod +x "$T/bin/"*; export PATH="$T/bin:$PATH"
run() { set +e; out="$(/bin/bash "$REPO_ROOT/schedule.sh" "$@" 2>&1)"; rc=$?; set -e; }
P="$HOME/Library/LaunchAgents/com.openskill.daily-update.plist"; APP="$OPENSKILL_HOME/openskill-update.app"
get() { plutil -extract "$1" raw "$P"; }

# S1: only the repository the install skill points at may be scheduled.
run install; [ "$rc" = 1 ] && [ ! -e "$P" ] || fail "S1 no repo file rc=$rc: $out"
echo "$T" > "$OPENSKILL_HOME/repo"; run install; [ "$rc" = 1 ] && [ ! -e "$P" ] || fail "S1 other repo rc=$rc: $out"
echo "$REPO_ROOT" > "$OPENSKILL_HOME/repo"
for bad in 6 25:00 06:60 "06:00;x"; do run install --at "$bad"; [ "$rc" = 1 ] && [ ! -e "$P" ] || fail "S1 accepted --at $bad"; done

# S2: default 06:00 with two hourly retries; the app runs the daily script.
run install; [ "$rc" = 0 ] && [ -e "$T/loaded" ] || fail "S2 rc=$rc: $out"
plutil -lint -s "$P" || fail "S2 plist"
[ "$(get StartCalendarInterval.0.Hour) $(get StartCalendarInterval.0.Minute) $(get StartCalendarInterval.1.Hour) $(get StartCalendarInterval.2.Hour)" = "6 0 7 8" ] || fail "S2 times"
[ "$(get RunAtLoad)" = true ] && [ -x "$(get ProgramArguments.0)" ] || fail "S2 program"
[ "$(get EnvironmentVariables.OPENSKILL_HOME)" = "$OPENSKILL_HOME" ] && ! get EnvironmentVariables.OPENSKILL_STORE >/dev/null 2>&1 || fail "S2 custom folders"
osadecompile "$APP" | grep -qF "$REPO_ROOT/scripts/daily-update.sh" || fail "S2 app script: $(osadecompile "$APP")"
codesign --verify "$APP" || fail "S2 signature"
# S3: a new time keeps the app, because a rebuilt app loses the folder permission.
before="$(codesign -dvvv "$APP" 2>&1 | grep ^CDHash)"
run install --at 23:30; [ "$rc" = 0 ] && [ "$(get StartCalendarInterval.0.Hour)" = 23 ] || fail "S3 rc=$rc: $out"
! get StartCalendarInterval.1.Hour >/dev/null 2>&1 || fail "S3 retry past midnight"
[ "$(codesign -dvvv "$APP" 2>&1 | grep ^CDHash)" = "$before" ] || fail "S3 app rebuilt"
run status; [ "$rc" = 0 ] && [[ "$out" == *"23:30"* ]] || fail "S3 status rc=$rc: $out"
# S4: remove leaves nothing, twice is fine, status says so.
run remove; [ "$rc" = 0 ] && [ ! -e "$P" ] && [ ! -e "$APP" ] && [ ! -e "$T/loaded" ] || fail "S4 rc=$rc: $out"
grep -q '^tccutil reset SystemPolicyDocumentsFolder com.openskill.daily-update$' "$T/calls" || fail "S4 permission kept"
run remove; [ "$rc" = 0 ] || fail "S4 twice rc=$rc: $out"
run status; [ "$rc" = 1 ] && [[ "$out" == *"등록되지 않음"* ]] || fail "S4 status rc=$rc: $out"
echo "PASS schedule S1 S2 S3 S4"
