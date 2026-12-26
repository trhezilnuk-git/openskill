#!/usr/bin/env bash
# Renaming the global skill openskill-install -> openskill: bootstrap.sh moves a
# machine that still has the old links, and never touches anything that is not ours.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$T/bin/claude"
cp "$T/bin/claude" "$T/bin/codex"
chmod +x "$T/bin/claude" "$T/bin/codex"
PATH="$T/bin:$PATH"

fail() { echo "FAIL: $*" >&2; exit 1; }

# new_home <name> : fresh HOME/OPENSKILL_HOME; sets OLD, STATE.
new_home() {
  HOME="$T/$1/home"; OPENSKILL_HOME="$T/$1/osh"; export HOME OPENSKILL_HOME
  mkdir -p "$HOME/.claude/skills" "$HOME/.agents/skills" "$OPENSKILL_HOME"
  OLD="$OPENSKILL_HOME/skill/openskill-install"; STATE="$OPENSKILL_HOME/install-links"
  : > "$STATE"
}

# old_install : the layout an older bootstrap.sh left behind.
old_install() {
  mkdir -p "$OLD"; echo old > "$OLD/SKILL.md"
  local d
  for d in .claude/skills .agents/skills .cursor/skills; do
    mkdir -p "$HOME/$d"
    ln -s "$OLD" "$HOME/$d/openskill-install"
    printf '%s\t%s\n' "$HOME/$d/openskill-install" openskill-install >> "$STATE"
  done
  ln -s "$T/foreign-target" "$HOME/.claude/skills/other"
  printf '%s\t%s\n' "$HOME/.claude/skills/other" foreign >> "$STATE"
}
mkdir -p "$T/foreign-target"

# run_bs <args> : sets rc and out.
run_bs() {
  set +e
  out="$(/bin/bash "$REPO_ROOT/bootstrap.sh" "$@" 2>&1)"; rc=$?
  set -e
}

# R1: old install -> new links only, twice in a row.
new_home r1; old_install
run_bs
[ "$rc" = 0 ] || fail "R1 rc=$rc: $out"
for d in .claude/skills .agents/skills .cursor/skills; do
  [ ! -e "$HOME/$d/openskill-install" ] && [ ! -L "$HOME/$d/openskill-install" ] || fail "R1 old link left in $d"
done
for d in .claude/skills .agents/skills; do
  [ "$(readlink "$HOME/$d/openskill")" = "$OPENSKILL_HOME/skill/openskill" ] || fail "R1 new link missing in $d"
done
grep -q '^name: openskill$' "$OPENSKILL_HOME/skill/openskill/SKILL.md" || fail "R1 SKILL.md name"
[ ! -e "$OLD" ] || fail "R1 old skill folder left"
if awk -F'\t' '$2 == "openskill-install"' "$STATE" | grep -q .; then fail "R1 old record left"; fi
grep -q $'\tforeign$' "$STATE" || fail "R1 foreign record dropped"
[ -L "$HOME/.claude/skills/other" ] || fail "R1 foreign link removed"
awk -F'\t' '$2 == "openskill"' "$STATE" | grep -q . || fail "R1 no new record"
before="$(find "$HOME" "$OPENSKILL_HOME" | sort)$(cat "$STATE")"
run_bs
[ "$rc" = 0 ] || fail "R1 second run rc=$rc: $out"
[ "$before" = "$(find "$HOME" "$OPENSKILL_HOME" | sort)$(cat "$STATE")" ] || fail "R1 second run changed state"

# R2: links that are not ours stay, and bootstrap still installs the new name.
new_home r2a; old_install; rm "$HOME/.claude/skills/openskill-install"
mkdir "$HOME/.claude/skills/openskill-install"; echo mine > "$HOME/.claude/skills/openskill-install/f"
run_bs
[ "$rc" = 0 ] || fail "R2a rc=$rc: $out"
[ -f "$HOME/.claude/skills/openskill-install/f" ] || fail "R2a real folder touched"
[ -L "$HOME/.claude/skills/openskill" ] || fail "R2a new link missing"
[ ! -L "$HOME/.agents/skills/openskill-install" ] || fail "R2a our other old link left"

new_home r2b; old_install; rm "$HOME/.claude/skills/openskill-install"
ln -s "$T/foreign-target" "$HOME/.claude/skills/openskill-install"   # recorded as ours, other target
run_bs
[ "$rc" = 0 ] || fail "R2b rc=$rc: $out"
[ "$(readlink "$HOME/.claude/skills/openskill-install")" = "$T/foreign-target" ] || fail "R2b other-target link touched"
grep -qF "$HOME/.claude/skills/openskill-install"$'\t'openskill-install "$STATE" || fail "R2b record dropped"

new_home r2c; old_install; rm "$HOME/.claude/skills/openskill-install"
ln -s "$OLD" "$HOME/.claude/skills/openskill-install"
grep -vF "$HOME/.claude/skills/openskill-install" "$STATE" > "$STATE.new"; mv "$STATE.new" "$STATE"   # not recorded
run_bs
[ "$rc" = 0 ] || fail "R2c rc=$rc: $out"
[ -L "$HOME/.claude/skills/openskill-install" ] || fail "R2c unrecorded link removed"
[ -f "$OLD/SKILL.md" ] || fail "R2c old skill folder removed under a live link"

# R3: the new name belongs to someone else -> stop, keep every old link.
for kind in link dir; do
  new_home "r3$kind"; old_install
  if [ "$kind" = link ]; then ln -s "$T/foreign-target" "$HOME/.claude/skills/openskill"
  else mkdir "$HOME/.claude/skills/openskill"; fi
  state_before="$(cat "$STATE")"
  run_bs
  [ "$rc" != 0 ] || fail "R3 $kind: expected non-zero exit"
  for d in .claude/skills .agents/skills; do
    [ -L "$HOME/$d/openskill-install" ] || fail "R3 $kind: old link removed in $d"
  done
  [ -f "$OLD/SKILL.md" ] || fail "R3 $kind: old skill folder removed"
  [ "$state_before" = "$(cat "$STATE")" ] || fail "R3 $kind: state changed"
done

# R4: --dry-run lists the old links and changes nothing.
new_home r4; old_install
before="$(find "$HOME" "$OPENSKILL_HOME" | sort)$(cat "$STATE")"
run_bs --dry-run
[ "$rc" = 0 ] || fail "R4 rc=$rc: $out"
[[ "$out" == *"[dry-run] remove old link $HOME/.claude/skills/openskill-install"* ]] || fail "R4 dry-run does not list the old link: $out"
[ "$before" = "$(find "$HOME" "$OPENSKILL_HOME" | sort)$(cat "$STATE")" ] || fail "R4 dry-run changed something"

# R5: install.sh --prune must not prune the old links; it asks for bootstrap.sh.
new_home r5; old_install
mkdir -p "$T/r5/proj"
python3 -I - "$REPO_ROOT/manifest-setup.md" "$OPENSKILL_HOME/manifest-setup.local.md" <<'EOF'
import sys
s = open(sys.argv[1], encoding="utf-8").read()
s = s.replace("- [ ] Codex", "- [x] Codex", 1)
i = s.index("\n## 23. find-skills\n"); j = s.index("**설치 선택**", i); k = s.index("\n\n", j)
blk = s[j:k].replace("- [x] 미설치", "- [ ] 미설치").replace("- [ ] 전역", "- [x] 전역")
open(sys.argv[2], "w", encoding="utf-8").write(s[:j] + blk + s[k:])
EOF
set +e
out="$(cd "$T/r5/proj" && OPENSKILL_STORE="$T/r5/store" /bin/bash "$REPO_ROOT/install.sh" --link-only --prune 2>&1)"; rc=$?
set -e
[ "$rc" = 0 ] || fail "R5 rc=$rc: $out"
for d in .claude/skills .agents/skills .cursor/skills; do
  [ -L "$HOME/$d/openskill-install" ] || fail "R5 --prune removed old link in $d"
done
[[ "$out" != *"pruned $HOME/.claude/skills/openskill-install"* ]] || fail "R5 pruned the old link"
[[ "$out" != *"STALE"*"openskill-install"* ]] || fail "R5 old link reported STALE: $out"
[[ "$out" == *"옛 이름 openskill-install"* && "$out" == *"bootstrap.sh"* ]] || fail "R5 no bootstrap.sh warning: $out"
awk -F'\t' '$2 == "openskill-install"' "$STATE" | grep -q . || fail "R5 old record dropped"

# R6: uninstall --keep openskill keeps the install skill under either record name.
export OPENSKILL_STORE="$T/store" OPENSKILL_BACKUP="$T/backup"
mkdir -p "$OPENSKILL_STORE"
for keep in openskill openskill-install; do
  for owner in openskill openskill-install; do
    new_home "r6-$keep-$owner"
    mkdir -p "$OPENSKILL_HOME/skill/$owner"
    ln -s "$OPENSKILL_HOME/skill/$owner" "$HOME/.claude/skills/$owner"
    printf '%s\t%s\n' "$HOME/.claude/skills/$owner" "$owner" > "$STATE"
    /bin/bash "$REPO_ROOT/uninstall.sh" --keep "$keep" >/dev/null 2>&1 || true
    [ -L "$HOME/.claude/skills/$owner" ] || fail "R6 --keep $keep removed the $owner link"
    grep -q $'\t'"$owner"'$' "$STATE" || fail "R6 --keep $keep dropped the $owner record"
  done
done

echo "PASS bootstrap_rename R1 R2 R3 R4 R5 R6"
