#!/usr/bin/env bash
# install.sh --update and scripts/daily-update.sh, with local git remotes, a fake claude and a
# throwaway HOME. Nothing is downloaded. Exit 0 = pass.
set -euo pipefail
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

export HOME="$T/home" OPENSKILL_HOME="$T/home/.openskill" OPENSKILL_STORE="$T/store"
export FAKE_LOG="$T/claude.log" GIT_CONFIG_GLOBAL="$T/gitconfig" OPENSKILL_UPDATE_WAIT=0
git config --global user.email t@t; git config --global user.name t; git config --global init.defaultBranch main
mkdir -p "$HOME/.claude" "$HOME/.agents/skills" "$OPENSKILL_HOME" "$T/bin" "$T/proj" "$T/up"; : > "$FAKE_LOG"
cat > "$T/bin/claude" <<'SH'
#!/bin/bash
echo "$*" >> "$FAKE_LOG"
case "$1 $2" in
  "plugin list") printf '  ❯ superpowers@claude-plugins-official\n    Version: %s\n    Scope: user\n' "$(cat "$HOME/version" 2>/dev/null || echo 1)" ;;
  "plugin update") [ -e "$HOME/plugin-hang" ] && sleep 60; [ ! -e "$HOME/plugin-fails" ] || exit 1; echo 2 > "$HOME/version" ;;
esac
SH
printf '#!/bin/sh\necho "$@" >> "%s"\n' "$T/notify.log" > "$T/bin/osascript"
printf '#!/bin/sh\necho "launchctl $*" >> "%s"\n[ "$1" != print ] || exit 1\n' "$T/launchctl.log" > "$T/bin/launchctl"
printf '#!/bin/sh\n' > "$T/bin/tccutil"
chmod +x "$T/bin/"*; export PATH="$T/bin:$PATH" OPENSKILL_UPDATE_PATH="$T/bin:$PATH"

# upstream <repo> <skill...> : a remote with skills/<skill>, cloned into the store
upstream() {
  local r="$1" s; shift; git init -q "$T/up/$r"
  for s; do skill "$r" "$s" v1; done
  push "$r"; git clone -q "$T/up/$r" "$T/store/$r"
}
skill() { mkdir -p "$T/up/$1/skills/$2"; printf -- '---\nname: %s\n---\n%s\n' "$2" "$3" > "$T/up/$1/skills/$2/SKILL.md"; }
push() { git -C "$T/up/$1" add -A; git -C "$T/up/$1" commit -q -m x; }
head_of() { git -C "$1" rev-parse HEAD; }
latest() { [ "$(head_of "$T/store/$1")" = "$(head_of "$T/up/$1")" ]; }
upstream superpowers sp-a
upstream emilkowalski-skills em-a em-old
upstream find-skills find-skills

# The repository itself, cloned from a remote so it can update itself.
mkdir "$T/up/openskill"; (cd "$SRC" && tar cf - --exclude .git --exclude .venv --exclude works --exclude reports .) | tar xf - -C "$T/up/openskill"
git init -q "$T/up/openskill"; push openskill; git clone -q "$T/up/openskill" "$T/repo"
/bin/bash "$T/repo/bootstrap.sh" >/dev/null 2>&1 || fail bootstrap

# setup <file> <repo=option...>
setup() {
  local f="$1" e o; shift
  { echo '# AI 툴 선택'; echo '- [x] Claude'; echo '- [x] Codex'; echo; echo '# 스킬'
    for e; do echo; echo "## 1. ${e%%=*}"; for o in 미설치 전역 지역; do [ "$o" = "${e#*=}" ] && echo "- [x] $o" || echo "- [ ] $o"; done; done; } > "$f"
}
G="$OPENSKILL_HOME/manifest-setup.local.md"
setup "$G" superpowers=전역 emilkowalski-skills=전역 find-skills=미설치 hallmark=전역
run() { set +e; out="$(/bin/bash "$@" 2>&1)"; rc=$?; set -e; }
A="$HOME/.agents/skills"
# First links without the network: hallmark has no clone, the others do.
run "$T/repo/install.sh" --project "$T/proj" --link-only
[ -L "$A/em-a" ] && [ -L "$A/em-old" ] && [ -L "$A/sp-a" ] || fail "setup links rc=$rc: $out"

# U1: new commits, a new skill and a vanished skill.
skill emilkowalski-skills em-new v1; rm -r "$T/up/emilkowalski-skills/skills/em-old"; push emilkowalski-skills
skill superpowers sp-a v2; push superpowers; skill find-skills find-skills v2; push find-skills
run "$T/repo/install.sh" --project "$T/proj" --update
[ "$rc" = 0 ] || fail "U1 rc=$rc: $out"
latest emilkowalski-skills && latest superpowers || fail "U1 clones not updated: $out"
[ -e "$A/em-new/SKILL.md" ] || fail "U1 new skill not linked"
[ ! -L "$A/em-old" ] && [ ! -L "$HOME/.claude/skills/em-old" ] || fail "U1 vanished skill still linked"
! grep -q em-old "$OPENSKILL_HOME/install-links" || fail "U1 vanished record kept"
! latest find-skills || fail "U1 updated a repo that is not selected"
# U2: plugins are updated, never installed; a selected repo without a clone is not installed.
grep -q '^plugin marketplace update claude-plugins-official$' "$FAKE_LOG" || fail "U2 marketplace"
grep -q '^plugin update superpowers@claude-plugins-official --scope user$' "$FAKE_LOG" || fail "U2 plugin update"
! grep -q '^plugin install' "$FAKE_LOG" || fail "U2 installed a plugin"
[ ! -e "$T/store/hallmark" ] && [[ "$out" == *"hallmark: 아직 설치되지 않음"* ]] || fail "U2 hallmark: $out"

# U3: one repo cannot be updated (local edit on a file upstream changed); the rest still is.
echo mine > "$T/store/emilkowalski-skills/skills/em-a/SKILL.md"; old="$(head_of "$T/store/emilkowalski-skills")"
skill emilkowalski-skills em-a v3; push emilkowalski-skills; skill superpowers sp-a v3; push superpowers
run "$T/repo/install.sh" --project "$T/proj" --update
[ "$rc" = 1 ] && [[ "$out" == *"Update failed: emilkowalski-skills"* ]] || fail "U3 rc=$rc: $out"
latest superpowers || fail "U3 stopped at the failure"
[ "$(head_of "$T/store/emilkowalski-skills")" = "$old" ] && [ "$(cat "$A/em-a/SKILL.md")" = mine ] || fail "U3 touched the edited clone"
git -C "$T/store/emilkowalski-skills" checkout -q .

# U4: a held repo is skipped. --dry-run changes nothing.
echo emilkowalski-skills > "$OPENSKILL_HOME/update-hold"
run "$T/repo/install.sh" --project "$T/proj" --update
[ "$rc" = 0 ] && ! latest emilkowalski-skills && [[ "$out" == *"update-hold"* ]] || fail "U4 rc=$rc: $out"
rm "$OPENSKILL_HOME/update-hold"
run "$T/repo/install.sh" --project "$T/proj" --update --dry-run
[ "$rc" = 0 ] && ! latest emilkowalski-skills || fail "U4 dry-run rc=$rc: $out"

# U5: a repo that was uninstalled (clone kept, no record) does not come back.
cp "$OPENSKILL_HOME/install-links" "$T/links"; rm "$A"/em-*
grep -v 'emilkowalski-skills$' "$T/links" > "$OPENSKILL_HOME/install-links"
run "$T/repo/install.sh" --project "$T/proj" --update
[ "$rc" = 0 ] && [ ! -L "$A/em-a" ] && ! latest emilkowalski-skills || fail "U5 rc=$rc: $out"
cp "$T/links" "$OPENSKILL_HOME/install-links"; run "$T/repo/install.sh" --project "$T/proj" --link-only

# U6: a failed plugin update still links what the pull brought, and is reported.
skill superpowers sp-new v1; rm -r "$T/up/superpowers/skills/sp-a"; push superpowers; touch "$HOME/plugin-fails"
run "$T/repo/install.sh" --project "$T/proj" --update; rm "$HOME/plugin-fails"
[ "$rc" = 1 ] && [[ "$out" == *"Update failed: superpowers"* ]] || fail "U6 rc=$rc: $out"
[ -e "$A/sp-new/SKILL.md" ] && [ ! -L "$A/sp-a" ] || fail "U6 links left half done: $out"
# U7: rules the user edited are not copied over, and a missing CLI is not installed.
mkdir -p "$HOME/.claude/rules/ecc/common" "$T/proj/.claude/skills/speckit-x"; echo mine > "$HOME/.claude/rules/ecc/common/r.md"
upstream ECC ecc-a; mkdir -p "$T/store/ECC/rules/common"; echo theirs > "$T/store/ECC/rules/common/r.md"
printf '#!/bin/sh\necho "$*" >> "%s"\n' "$T/uv.log" > "$T/bin/uv"; chmod +x "$T/bin/uv"
cp "$G" "$T/G"; setup "$G" ECC=전역; setup "$T/proj/manifest-setup.local.md" spec-kit=지역
printf '%s\tECC\n' "$A/ecc-a" >> "$OPENSKILL_HOME/install-links"
PATH="$T/bin:/usr/bin:/bin" run "$T/repo/install.sh" --project "$T/proj" --update
[ "$(cat "$HOME/.claude/rules/ecc/common/r.md")" = mine ] || fail "U7 overwrote a rule: $out"
[ ! -e "$T/uv.log" ] || fail "U7 installed a CLI: $(cat "$T/uv.log")"
# U8: only local skills selected is not an error.
setup "$G" emilkowalski-skills=미설치; rm "$T/proj/manifest-setup.local.md"
run "$T/repo/install.sh" --project "$T/proj" --update; [ "$rc" = 0 ] || fail "U8 rc=$rc: $out"
cp "$T/G" "$G"; grep -v 'ECC$' "$OPENSKILL_HOME/install-links" > "$T/links"; cp "$T/links" "$OPENSKILL_HOME/install-links"
# U9: after going back to an older commit, --link-only clears the links of skills that commit lacks.
git -C "$T/store/superpowers" reset -q --keep HEAD~1; run "$T/repo/install.sh" --project "$T/proj" --link-only
[ "$rc" = 0 ] && [ -e "$A/sp-a/SKILL.md" ] && [ ! -L "$A/sp-new" ] || fail "U9 rc=$rc: $out"

# D1: the daily run updates the repository itself, the global skills and every project with local skills.
setup "$T/proj/manifest-setup.local.md" emilkowalski-skills=지역
run "$T/repo/install.sh" --project "$T/proj" --link-only
[ -L "$T/proj/.agents/skills/em-a" ] || fail "D1 setup rc=$rc: $out"
skill emilkowalski-skills em-local v1; push emilkowalski-skills
echo "<!-- changed -->" >> "$T/up/openskill/AGENTS.md"; echo up >> "$T/up/openskill/picker.html"; push openskill
echo x >> "$T/repo/picker.html"  # regenerated by /openskill, must not block the update
D="$T/repo/scripts/daily-update.sh"
old="$(head_of "$T/store/emilkowalski-skills")"
run "$D"
[ "$rc" = 0 ] || fail "D1 rc=$rc: $out $(tail -20 "$OPENSKILL_HOME"/updates/20*/log 2>/dev/null)"
[ "$(head_of "$T/repo")" = "$(head_of "$T/up/openskill")" ] || fail "D1 repository not updated"
[ ! "$T/repo/AGENTS.md" -nt "$OPENSKILL_HOME/skill/openskill/SKILL.md" ] || fail "D1 install skill not regenerated"
[ -e "$A/em-local/SKILL.md" ] && [ -e "$T/proj/.agents/skills/em-local/SKILL.md" ] || fail "D1 new skill not linked"
R="$(ls -d "$OPENSKILL_HOME"/updates/20* | tail -1)"
grep -q "^emilkowalski-skills	$old	$(head_of "$T/up/emilkowalski-skills")$" "$R/changes.tsv" || fail "D1 changes: $(cat "$R/changes.tsv")"
grep -q '^openskill	' "$R/changes.tsv" || fail "D1 openskill change not recorded"
[ "$(cut -d' ' -f1,2 "$OPENSKILL_HOME/updates/last")" = "$(date +%F) ok" ] || fail "D1 last: $(cat "$OPENSKILL_HOME/updates/last")"
[ -s "$T/notify.log" ] || fail "D1 no notification"

# D2: a scheduled run does nothing when today is done, and nothing before the set time.
n="$(ls "$OPENSKILL_HOME/updates" | wc -l)"
OPENSKILL_UPDATE_AT=00:00 run "$D" --scheduled
[ "$rc" = 0 ] && [ "$(ls "$OPENSKILL_HOME/updates" | wc -l)" = "$n" ] || fail "D2 ran twice: $out"
rm "$OPENSKILL_HOME/updates/last"
OPENSKILL_UPDATE_AT=24:00 run "$D" --scheduled; [ ! -e "$OPENSKILL_HOME/updates/last" ] || fail "D2 ran too early"

# D3: a busy install lock or no network is deferred, so the next hour tries again; a plain failure is not.
mkdir "$OPENSKILL_HOME/lock"; echo $$ > "$OPENSKILL_HOME/lock/pid"
run "$D"; grep -q ' deferred' "$OPENSKILL_HOME/updates/last" || fail "D3 lock: $(cat "$OPENSKILL_HOME/updates/last")"
rm -r "$OPENSKILL_HOME/lock"; mv "$T/up/openskill" "$T/up/gone"
run "$D"; grep -q ' deferred' "$OPENSKILL_HOME/updates/last" || fail "D3 network: $(cat "$OPENSKILL_HOME/updates/last")"
mv "$T/up/gone" "$T/up/openskill"; mv "$T/up/superpowers" "$T/up/gone"
OPENSKILL_UPDATE_AT=00:00 run "$D" --scheduled
[ "$rc" = 0 ] && grep -q ' failed' "$OPENSKILL_HOME/updates/last" || fail "D3 failure rc=$rc: $(cat "$OPENSKILL_HOME/updates/last")"
grep -q 'superpowers' "$T/notify.log" || fail "D3 failed repo not in the notification"
mv "$T/up/gone" "$T/up/superpowers"

# D4: a repository that is not on main, or has edits, is left alone and reported.
echo "<!-- again -->" >> "$T/up/openskill/AGENTS.md"; push openskill
echo edit >> "$T/repo/README.md"; before="$(head_of "$T/repo")"
run "$D"; [ "$(head_of "$T/repo")" = "$before" ] && grep -q ' failed' "$OPENSKILL_HOME/updates/last" || fail "D4 edits rc=$rc"
git -C "$T/repo" checkout -q README.md; git -C "$T/repo" switch -q -c work
run "$D"; [ "$(head_of "$T/repo")" = "$before" ] && grep -q ' failed' "$OPENSKILL_HOME/updates/last" || fail "D4 branch rc=$rc"
git -C "$T/repo" switch -q main

# D5: a hanging command is ended, the lock is free again, the failure is reported.
touch "$HOME/plugin-hang"; OPENSKILL_UPDATE_TIMEOUT=4 run "$D"; rm "$HOME/plugin-hang"
[ "$rc" = 1 ] && [[ "$out" == *"시간 초과"* ]] && [ ! -e "$OPENSKILL_HOME/lock" ] || fail "D5 rc=$rc: $out"
# D7: Ctrl-C ends the install too and frees the lock.
touch "$HOME/plugin-hang"
python3 -I - "$D" "$OPENSKILL_HOME/lock" "$FAKE_LOG" <<'PY' || fail "D7 still running after Ctrl-C"
import os, signal, subprocess, sys, time
script, lock, log = sys.argv[1:]
seen = open(log).read().count("plugin update ")
p = subprocess.Popen(["/bin/bash", script], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
end = time.time() + 30
while open(log).read().count("plugin update ") == seen and time.time() < end:
    time.sleep(0.1)
held = os.path.exists(lock)
os.killpg(p.pid, signal.SIGINT)
p.wait(20)
time.sleep(1)
sys.exit(0 if held and not os.path.exists(lock) and p.returncode != 0 else 1)
PY
rm "$HOME/plugin-hang"
# D6: uninstall ends the schedule, and a later run does not bring the install skill back.
mkdir -p "$HOME/Library/LaunchAgents" "$OPENSKILL_HOME/openskill-update.app"; P="$HOME/Library/LaunchAgents/com.openskill.daily-update.plist"; touch "$P"
run "$T/repo/uninstall.sh" --dry-run; [ -e "$P" ] || fail "D6 dry run removed the schedule"
OPENSKILL_BACKUP="$T/backup" run "$T/repo/uninstall.sh"
[ ! -e "$P" ] && [ ! -e "$OPENSKILL_HOME/openskill-update.app" ] || fail "D6 schedule left rc=$rc: $out"
run "$D"; [ ! -L "$A/openskill" ] && [ ! -L "$A/em-a" ] || fail "D6 came back: $out"
echo "PASS update U1 U2 U3 U4 U5 U6 U7 U8 U9 D1 D2 D3 D4 D5 D7 D6"
