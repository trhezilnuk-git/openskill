#!/usr/bin/env bash
# F06 4.5 install lock: install.sh, uninstall.sh and selection.py share $OPENSKILL_HOME/lock/.
# AC-L1 two installs, AC-L2 apply while held, AC-L3 dead lock, AC-L4 install --dry-run,
# AC-L5 uninstall --dry-run. Throwaway HOME/OPENSKILL_*; a fake git blocks on "pull" so a
# real install.sh holds the lock while the checks run.
# Run: tests/lock_test.sh   (exit 0 = pass)
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
HOLD=""
stop_holder() {
  [ -z "$HOLD" ] || kill -9 "$HOLD" 2>/dev/null || true
  [ ! -s "$T/hang.pid" ] || kill "$(cat "$T/hang.pid")" 2>/dev/null || true
  [ -z "$HOLD" ] || wait "$HOLD" 2>/dev/null || true
  HOLD=""
}
trap 'stop_holder; rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
E="$T/e2e"; OH="$E/oh"; LOCK="$OH/lock"
mkdir -p "$E/work/skills/hallmark" "$E/proj" "$OH" "$E/home" "$T/shim" "$T/bin"
ENVV=(HOME="$E/home" OPENSKILL_HOME="$OH" OPENSKILL_STORE="$E/store" OPENSKILL_BACKUP="$E/bak")
REAL_GIT="$(command -v git)"

git -C "$E/work" init -b main >/dev/null 2>&1 || { git -C "$E/work" init >/dev/null; git -C "$E/work" checkout -b main; }
git -C "$E/work" config user.email t@t; git -C "$E/work" config user.name t
printf '%s\n' '---' 'name: hallmark' '---' 'body' > "$E/work/skills/hallmark/SKILL.md"
git -C "$E/work" add -A && git -C "$E/work" commit -m init >/dev/null
git clone -b main "$E/work" "$E/store/hallmark" >/dev/null 2>&1
printf '%s\n' '# AI 툴 선택' '- [x] Codex' '' '# 스킬' '' '## 1. hallmark' '- [ ] 미설치' '- [x] 전역' '- [ ] 지역' > "$OH/manifest-setup.local.md"
# git that blocks on "pull": install.sh --update-clones then sits inside its critical section.
printf '%s\n' '#!/bin/sh' 'case " $* " in *" pull "*) echo $$ > "$HANG_PID"; exec sleep 300;; esac' 'exec "$REAL_GIT" "$@"' > "$T/shim/git"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$T/bin/claude"; cp "$T/bin/claude" "$T/bin/uv"
chmod +x "$T/shim/git" "$T/bin/claude" "$T/bin/uv"

run() { set +e; out="$("$@" 2>&1)"; rc=$?; set -e; }
inst() { run env "${ENVV[@]}" PATH="$T/bin:$PATH" /bin/bash "$REPO_ROOT/install.sh" --project "$E/proj" "$@"; }
start_holder() {
  rm -f "$T/hang.pid"; rm -rf "$LOCK"
  env "${ENVV[@]}" PATH="$T/shim:$PATH" HANG_PID="$T/hang.pid" REAL_GIT="$REAL_GIT" \
    /bin/bash "$REPO_ROOT/install.sh" --update-clones --project "$E/proj" > "$T/hold.log" 2>&1 &
  HOLD=$!
  local i=0
  while [ ! -s "$T/hang.pid" ] || [ ! -s "$LOCK/pid" ]; do
    i=$((i + 1)); [ "$i" -lt 100 ] || fail "holder did not reach the pull: $(cat "$T/hold.log")"
    kill -0 "$HOLD" 2>/dev/null || fail "holder exited early: $(cat "$T/hold.log")"
    sleep 0.1
  done
}

# --- L1/AC-L1: a running install.sh holds the lock; a second one stops ---------------------------
start_holder
[ "$(cat "$LOCK/pid")" = "$HOLD" ] || fail "lock pid '$(cat "$LOCK/pid")' != install.sh pid $HOLD"
inst --link-only
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: 다른 설치가 실행 중 (pid $HOLD)"* ]] || fail "AC-L1: rc=$rc $out"
[ "$(cat "$LOCK/pid")" = "$HOLD" ] || fail "AC-L1: second install touched the lock"

# --- AC-L4: install --dry-run ignores the lock ---------------------------------------------------------
inst --dry-run
[ "$rc" = 0 ] && [[ "$out" == *"Dry run complete."* ]] || fail "AC-L4: rc=$rc $(printf '%s\n' "$out" | tail -n 2)"
[ "$(cat "$LOCK/pid")" = "$HOLD" ] || fail "AC-L4: dry-run changed the lock"

# --- AC-L5: uninstall --dry-run ignores it, a real uninstall stops before the backup folder -----------------
run env "${ENVV[@]}" PATH="$T/bin:$PATH" /bin/bash "$REPO_ROOT/uninstall.sh" --dry-run
[ "$rc" = 0 ] || fail "AC-L5 dry-run: rc=$rc $(printf '%s\n' "$out" | tail -n 2)"
run env "${ENVV[@]}" PATH="$T/bin:$PATH" /bin/bash "$REPO_ROOT/uninstall.sh"
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: 다른 설치가 실행 중 (pid $HOLD)"* ]] || fail "AC-L5 real: rc=$rc $out"
[ ! -e "$E/bak" ] || fail "AC-L5: backup folder created while locked"
[ "$(cat "$LOCK/pid")" = "$HOLD" ] || fail "AC-L5: uninstall touched the lock"

# --- AC-L2 (apply): selection.py apply stops and writes nothing ---------------------------------------------
python3 -I -B - "$REPO_ROOT/manifest-setup.md" "$T/pick.json" <<'PY'
import json, re, sys
kind, sel = None, []
for line in open(sys.argv[1], encoding="utf-8"):
    if line.startswith("# 스킬"): kind = "skill"
    elif line.startswith("# 도구"): kind = "tool"
    elif line.startswith("# "): kind = None
    m = re.match(r"^## (\d+)\. (.+?)\s*$", line)
    if m and kind: sel.append({"kind": kind, "number": int(m.group(1)), "name": m.group(2), "choice": "미설치"})
json.dump({"selections": sel, "tools": ["Codex"]}, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False)
PY
mkdir -p "$T/ap"; g_before="$(shasum "$OH/manifest-setup.local.md")"
run env "${ENVV[@]}" python3 -I -B "$REPO_ROOT/scripts/selection.py" apply "$T/pick.json" --project "$T/ap"
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: 다른 설치가 실행 중 (pid $HOLD)"* ]] || fail "AC-L2 apply: rc=$rc $out"
[ "$g_before" = "$(shasum "$OH/manifest-setup.local.md")" ] && [ ! -e "$T/ap/manifest-setup.local.md" ] || fail "AC-L2: apply wrote while locked"
[ ! -e "$OH/manifest-setup.local.md.bak" ] || fail "AC-L2: apply made a .bak while locked"

# --- AC-L3: kill -9 leaves the lock; the next run clears it and goes on ------------------------------------------
dead="$HOLD"; stop_holder
[ -d "$LOCK" ] || fail "AC-L3: kill -9 should leave the lock behind"
inst --link-only
[ "$rc" = 0 ] || fail "AC-L3: rc=$rc $(printf '%s\n' "$out" | tail -n 3)"
[[ "$out" == *"WARN: 죽은 잠금을 치움 (pid $dead)"* ]] && [[ "$out" == *"Processed 1/1 entries."* ]] || fail "AC-L3 output: $out"
[ ! -e "$LOCK" ] || fail "AC-L3: lock left after a normal run"

# --- release: SIGTERM runs the EXIT trap; a failing run releases too ---------------------------------------------------
start_holder
kill -TERM "$HOLD"; kill "$(cat "$T/hang.pid")" 2>/dev/null || true
set +e; wait "$HOLD"; rc=$?; set -e; HOLD=""
[ "$rc" != 0 ] || fail "SIGTERM: install.sh exited 0"
[ ! -e "$LOCK" ] || fail "SIGTERM: lock left behind (rc=$rc)"
mkdir -p "$E/oh2"; cp "$OH/manifest-setup.local.md" "$E/oh2/"; sed -i '' 's/^- \[x\] 전역/- [x] 미설치/' "$E/oh2/manifest-setup.local.md"
run env "${ENVV[@]}" OPENSKILL_HOME="$E/oh2" /bin/bash "$REPO_ROOT/install.sh" --project "$E/proj"
[ "$rc" = 1 ] && [[ "$out" == *"Nothing selected."* ]] || fail "die path: rc=$rc $out"
[ ! -e "$E/oh2/lock" ] || fail "die path: lock left behind"
run env "${ENVV[@]}" PATH="$T/bin:$PATH" /bin/bash "$REPO_ROOT/uninstall.sh"
[ "$rc" = 0 ] && [ ! -e "$LOCK" ] || fail "uninstall: rc=$rc lock=$(ls "$LOCK" 2>&1) $(printf '%s\n' "$out" | tail -n 2)"

# --- a lock without a usable pid is never cleared automatically -------------------------------------------------------------
for mk in 'mkdir "$LOCK"' 'mkdir "$LOCK"; : > "$LOCK/pid"' 'mkdir "$LOCK"; echo abc > "$LOCK/pid"'; do
  rm -rf "$LOCK"; eval "$mk"
  inst --link-only
  [ "$rc" = 1 ] && [[ "$out" == *"ERROR: 다른 설치가 실행 중 (pid ?)"* && "$out" == *"지운다"* ]] || fail "no pid ($mk): rc=$rc $out"
  [ -d "$LOCK" ] || fail "no pid ($mk): lock removed"
done
rm -rf "$LOCK"

# --- selection.py take_lock / drop_lock ---------------------------------------------------------------------------------------------
python3 -I -B - "$REPO_ROOT/scripts/selection.py" "$T/pylock" <<'PY' || fail "take_lock/drop_lock"
import importlib.util, os, pathlib, subprocess, sys
spec = importlib.util.spec_from_file_location("selection", sys.argv[1])
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
home = pathlib.Path(sys.argv[2]); pidfile = home / "lock" / "pid"
m.take_lock(home)
assert pidfile.read_text().strip() == str(os.getpid())
try: m.take_lock(home); raise SystemExit("second take_lock should be Busy")
except m.Busy as e: assert e.pid == os.getpid()
pidfile.write_text("1\n")                 # pid 1 exists but is not ours: PermissionError counts as alive
try: m.take_lock(home); raise SystemExit("foreign live pid should be Busy")
except m.Busy as e: assert e.pid == 1
m.drop_lock(home); assert pidfile.exists(), "drop_lock removed a lock it does not own"
done = subprocess.Popen(["true"]); done.wait()
pidfile.write_text(f"{done.pid}\n")       # exited process: dead lock is cleared
m.take_lock(home); assert pidfile.read_text().strip() == str(os.getpid())
m.drop_lock(home); assert not (home / "lock").exists()
m.drop_lock(home)                          # nothing to drop is fine
PY

echo "PASS lock AC-L1 AC-L2 AC-L3 AC-L4 AC-L5"
