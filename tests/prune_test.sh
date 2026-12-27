#!/usr/bin/env bash
# N26 (first bootstrap is quiet), N29 (--prune with nothing selected), N30 (--prune removes
# deselected Claude plugins), N31 (install.sh refuses the repository folder).
# Runs the real scripts in a throwaway HOME with a fake claude. Exit 0 = pass.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

export HOME="$T/home" OPENSKILL_HOME="$T/home/.openskill" OPENSKILL_STORE="$T/store" OPENSKILL_BACKUP="$T/backup"
export FAKE_PLUGINS="$T/plugins" FAKE_FAIL="$T/fail-uninstall"
mkdir -p "$HOME/.claude" "$HOME/.agents/skills" "$OPENSKILL_HOME" "$T/bin" "$T/proj" "$T/other"
touch "$FAKE_PLUGINS"

# Fake claude: keeps "id scope folder" lines; user plugins are listed everywhere, project ones in their folder.
cat > "$T/bin/claude" <<'SH'
#!/bin/bash
folder="$PWD"; [ "${5:-}" != user ] || folder=user
case "$1 $2" in
  "plugin install") grep -qxF "$3 $5 $folder" "$FAKE_PLUGINS" || echo "$3 $5 $folder" >> "$FAKE_PLUGINS" ;;
  "plugin uninstall")
    [ ! -e "$FAKE_FAIL" ] || exit 1
    grep -qxF "$3 $5 $folder" "$FAKE_PLUGINS" || exit 1
    grep -vxF "$3 $5 $folder" "$FAKE_PLUGINS" > "$FAKE_PLUGINS.new"; mv "$FAKE_PLUGINS.new" "$FAKE_PLUGINS" ;;
  "plugin list")
    while read -r id scope where; do
      [ "$where" = user ] || [ "$where" = "$PWD" ] || continue
      printf '  ❯ %s\n    Scope: %s\n' "$id" "$scope"
    done < "$FAKE_PLUGINS" ;;
esac
SH
chmod +x "$T/bin/claude"; export PATH="$T/bin:$PATH"

# Store clone, so nothing is downloaded.
mkdir -p "$T/store/superpowers/skills/superpowers-skill"
printf -- '---\nname: superpowers-skill\n---\n' > "$T/store/superpowers/skills/superpowers-skill/SKILL.md"
git -C "$T/store/superpowers" init -q

# setup <file> <option> : superpowers with only <option> checked
setup() {
  { echo '# AI 툴 선택'; echo '- [x] Claude'; echo '- [x] Codex'; echo; echo '# 스킬'; echo; echo '## 1. superpowers'
    for o in 미설치 전역 지역; do [ "$o" = "$2" ] && echo "- [x] $o" || echo "- [ ] $o"; done; } > "$1"
}
G="$OPENSKILL_HOME/manifest-setup.local.md"
inst() { set +e; out="$(/bin/bash "$REPO_ROOT/install.sh" --project "$T/proj" "$@" 2>&1)"; rc=$?; set -e; }
has() { grep -qF "$1" "$FAKE_PLUGINS"; }
LINK="$HOME/.agents/skills/superpowers-skill"
ID=superpowers@claude-plugins-official

# N26: no record file yet, so bootstrap must not print awk errors.
out="$(/bin/bash "$REPO_ROOT/bootstrap.sh" 2>&1)" || fail "N26 bootstrap failed: $out"
[[ "$out" != *"awk:"* ]] || fail "N26 awk error: $out"

# A plugin the user installed without openskill is never touched below.
echo "mine@market user user" >> "$FAKE_PLUGINS"

setup "$G" 전역; inst
[ "$rc" = 0 ] && [ -L "$LINK" ] && has "$ID user" || fail "setup install rc=$rc: $out"

# N29: nothing selected. Without --prune: still an error, nothing removed.
setup "$G" 미설치; inst
[ "$rc" = 1 ] && [[ "$out" == *"Nothing selected."*"--prune"* ]] || fail "N29 no-prune rc=$rc: $out"
[ -L "$LINK" ] && has "$ID user" || fail "N29 no-prune removed something"
# --dry-run reports the plugin but keeps it.
inst --dry-run --prune
[ "$rc" = 0 ] && [[ "$out" == *"STALE (superpowers not selected for global): claude plugin $ID"* ]] || fail "N30 dry-run rc=$rc: $out"
[ -L "$LINK" ] && has "$ID user" || fail "N30 dry-run removed something"

# N30: a failing uninstall is reported and stays recorded for the next run.
touch "$FAKE_FAIL"; inst --prune; rm "$FAKE_FAIL"
[[ "$out" == *"STALE (kept, claude plugin uninstall failed)"* ]] && has "$ID user" || fail "N30 failure rc=$rc: $out"
# --link-only never runs claude installers or uninstallers.
inst --link-only --prune
has "$ID user" || fail "N30 --link-only removed the plugin"
# N29 + N30: links and the plugin go, the exit code is 0.
inst --prune
[ "$rc" = 0 ] && [[ "$out" == *"Stale plugins: 1 (pruned 1)"* ]] || fail "N29/N30 prune rc=$rc: $out"
[ ! -L "$LINK" ] || fail "N29 link left"
! has "$ID" || fail "N30 plugin left"
has "mine@market" || fail "N30 removed a plugin openskill did not install"
[ -L "$HOME/.agents/skills/openskill" ] || fail "N29 removed the install skill"
inst --prune
[ "$rc" = 0 ] && [[ "$out" != *"STALE"* ]] || fail "N30 second prune rc=$rc: $out"

# Local plugin: pruned only from the project that deselected it.
P="$T/proj/manifest-setup.local.md"
setup "$P" 지역; inst; [ "$rc" = 0 ] && has "$ID project $T/proj" || fail "local install rc=$rc: $out"
set +e; out="$(/bin/bash "$REPO_ROOT/install.sh" --project "$T/other" --prune 2>&1)"; rc=$?; set -e
[ "$rc" = 0 ] && has "$ID project $T/proj" || fail "N30 pruned another project's plugin rc=$rc: $out"
setup "$P" 미설치; inst --prune
[ "$rc" = 0 ] && ! has "$ID" || fail "N30 local prune rc=$rc: $out"

# A plugin the user already removed by hand is dropped without a warning.
setup "$G" 전역; rm "$P"; inst
grep -vF "$ID" "$FAKE_PLUGINS" > "$T/p"; mv "$T/p" "$FAKE_PLUGINS"
setup "$G" 미설치; records="$(cat "$OPENSKILL_HOME/install-plugins")"; inst --dry-run --prune
setup "$P" 지역; inst --link-only; rm "$P"  # something selected, so the run reaches stale_plugins
[ "$rc" = 0 ] || fail "N30 --link-only rc=$rc: $out"
[ "$(cat "$OPENSKILL_HOME/install-plugins")" = "$records" ] || fail "N30 a run without a real --prune changed the records"
inst --prune
[ "$rc" = 0 ] && [[ "$out" != *"claude plugin $ID"* ]] || fail "N30 already gone rc=$rc: $out"

# uninstall.sh drops its records: a plugin the user reinstalls later is theirs.
setup "$G" 전역; inst
out="$(/bin/bash "$REPO_ROOT/uninstall.sh" 2>&1)" || fail "uninstall failed: $out"
! has "$ID" || fail "uninstall left the plugin"
echo "$ID user user" >> "$FAKE_PLUGINS"; setup "$G" 미설치; inst --prune
has "$ID user" || fail "N30 pruned a plugin reinstalled by the user"
# Selecting a plugin the user already had does not make it ours, also after a second run.
setup "$G" 전역; inst; inst; setup "$G" 미설치; inst --prune
[ "$rc" = 0 ] && has "$ID user" || fail "N30 pruned a plugin the user had before selecting it rc=$rc: $out"

# N31: the repository folder and anything below it are refused, also through a symlink.
ln -s "$REPO_ROOT" "$T/repo-link"
for d in "$REPO_ROOT" "$REPO_ROOT/docs" "$T/repo-link"; do
  set +e; out="$(/bin/bash "$REPO_ROOT/install.sh" --dry-run --project "$d" 2>&1)"; rc=$?; set -e
  [ "$rc" = 1 ] && [[ "$out" == *"저장소 폴더에는 설치하지 않는다"* ]] || fail "N31 $d rc=$rc: $out"
done
echo "PASS prune N26 N29 N30 N31"
