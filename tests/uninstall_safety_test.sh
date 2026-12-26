#!/usr/bin/env bash
# N13/N14: uninstall --keep with purge-store/gstack; missing vs non-symlink; rm-fail ledger.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

T="$(mktemp -d)"; trap 'chflags -R nouchg "$T" 2>/dev/null; rm -rf "$T"' EXIT
HOME="$T/home"
OPENSKILL_HOME="$T/osh"
OPENSKILL_STORE="$T/store"
OPENSKILL_BACKUP="$T/backup"
export HOME OPENSKILL_HOME OPENSKILL_STORE OPENSKILL_BACKUP
mkdir -p "$HOME/.agents/skills" "$HOME/.gstack" "$OPENSKILL_HOME" \
  "$OPENSKILL_STORE/keepme/s" "$OPENSKILL_STORE/gone/s" "$T/bin"
STATE="$OPENSKILL_HOME/install-links"
ln -s "$OPENSKILL_STORE/keepme/s" "$HOME/.agents/skills/keepme"
ln -s "$OPENSKILL_STORE/gone/s" "$HOME/.agents/skills/gone"
printf '%s\t%s\n' \
  "$HOME/.agents/skills/keepme" keepme \
  "$HOME/.agents/skills/gone" gone \
  "$T/missing-path" gone \
  "$HOME/.agents/skills/realfile" gone > "$STATE"
echo notlink > "$HOME/.agents/skills/realfile"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$T/bin/claude"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$T/bin/uv"
chmod +x "$T/bin/claude" "$T/bin/uv"
PATH="$T/bin:$PATH"

fail() { echo "FAIL: $*" >&2; exit 1; }

out="$(/bin/bash "$REPO_ROOT/uninstall.sh" --dry-run --keep keepme --purge-store 2>&1)"
echo "$out" | grep -qE "\[dry-run\] move ${OPENSKILL_STORE}$" \
  && fail "N13 dry-run moves whole store"
echo "$out" | grep -q "move $OPENSKILL_STORE/gone" \
  || fail "N13 expected move of gone clone"
echo "$out" | grep -q "move $OPENSKILL_STORE/keepme" \
  && fail "N13 moved kept clone keepme"

out="$(/bin/bash "$REPO_ROOT/uninstall.sh" --dry-run --keep gstack --purge-outside 2>&1)"
echo "$out" | grep -q "move $HOME/.gstack" && fail "N13 moved ~/.gstack despite --keep gstack"

# N14 messages + ledger
ln -sf "$OPENSKILL_STORE/gone/s" "$HOME/.agents/skills/gone"
if chflags uchg "$HOME/.agents/skills/gone" 2>/dev/null; then
  RM_FAIL=1
else
  RM_FAIL=0
fi

set +e
out="$(/bin/bash "$REPO_ROOT/uninstall.sh" --keep keepme 2>&1)"
rc=$?
set -e
echo "$out" | grep -q "missing: $T/missing-path" \
  || fail "N14 missing path message: $(echo "$out" | grep -E 'missing|not a symlink' || true)"
echo "$out" | grep -q "not a symlink, left as is: $HOME/.agents/skills/realfile" \
  || fail "N14 not-symlink message missing"
grep -q $'\tkeepme$' "$STATE" || fail "N14 dropped keepme from ledger"
grep -q "realfile" "$STATE" || fail "N14 dropped non-symlink ownership"
if [ "$RM_FAIL" = 1 ] && [ -L "$HOME/.agents/skills/gone" ]; then
  grep -q $'\tgone$' "$STATE" || fail "N14 dropped ownership after rm fail"
  chflags nouchg "$HOME/.agents/skills/gone" 2>/dev/null || true
fi

# --purge-store regressions: symlinked store, hidden entries.
sbx() { S="$T/$1"; rm -rf "$S"; mkdir -p "$S/home" "$S/osh" "$S/store"; : > "$S/osh/install-links"; }
run_un() { env HOME="$S/home" OPENSKILL_HOME="$S/osh" OPENSKILL_STORE="${STORE:-$S/store}" OPENSKILL_BACKUP="$S/backup" \
  /bin/bash "$REPO_ROOT/uninstall.sh" "$@" 2>&1; }

for keep in "" "--keep clone2"; do
  sbx link; mkdir -p "$S/real/clone1" "$S/real/clone2"; ln -s "$S/real" "$S/works"
  STORE="$S/works" run_un $keep --purge-store >/dev/null
  [ -d "$S/real/clone1" ] && [ -d "$S/real/clone2" ] || fail "symlinked store moved its target [keep=$keep]"
done

sbx hidden; mkdir -p "$S/store/a"; : > "$S/store/.DS_Store"
run_un --purge-store >/dev/null
[ ! -e "$S/store" ] || fail "no --keep: store dir left behind: $(ls -A "$S/store")"
[ -n "$(find "$S/backup" -name .DS_Store)" ] || fail "no --keep: .DS_Store not in backup"

sbx hiddenkeep; mkdir -p "$S/store/keepme" "$S/store/gone" "$S/store/.hid"; : > "$S/store/.DS_Store"
run_un --keep keepme --purge-store >/dev/null
[ "$(ls -A "$S/store")" = keepme ] || fail "keep: store holds: $(ls -A "$S/store" | tr '\n' ' ')"
moved="$(find "$S/backup" -name moved.tsv)"
[ -n "$moved" ] || fail "keep: no moved.tsv"
while IFS=$'\t' read -r from to; do [ -e "$to" ] || fail "moved.tsv: $to missing"; done < "$moved"
grep -q "$S/store/.DS_Store" "$moved" || fail "keep: .DS_Store not recorded in moved.tsv"

# --purge-setup: a symlinked (even broken) global setup file stays as is and the output says so, also in --dry-run.
for kind in link broken file; do
  for mode in "--dry-run" ""; do
    sbx "setup-$kind"; GS="$S/osh/manifest-setup.local.md"; mkdir -p "$S/cfg"
    case "$kind" in
      link) echo keep > "$S/cfg/setup.md"; ln -s "$S/cfg/setup.md" "$GS" ;;
      broken) ln -s "$S/cfg/gone.md" "$GS" ;;
      file) echo keep > "$GS" ;;
    esac
    set +e; out="$(run_un $mode --purge-setup)"; rc=$?; set -e
    [ "$rc" = 0 ] || fail "setup $kind [$mode]: rc=$rc"
    case "$kind" in
      file)
        grep -q "symlink, not moved" <<<"$out" && fail "setup file [$mode]: said symlink for a regular file"
        if [ -n "$mode" ]; then grep -q "\[dry-run\] move $GS" <<<"$out" || fail "setup file dry-run: no move line"; [ -f "$GS" ] || fail "setup file dry-run moved it"
        else [ ! -e "$GS" ] || fail "setup file not moved"; fi ;;
      *)
        grep -q "symlink, not moved: $GS" <<<"$out" || fail "setup $kind [$mode]: no notice: $(grep -i setup <<<"$out" || true)"
        [ -L "$GS" ] || fail "setup $kind [$mode]: link touched"
        [ "$kind" = broken ] || [ "$(cat "$S/cfg/setup.md")" = keep ] || fail "setup link [$mode]: target changed"
        [ ! -e "$S/backup" ] || [ -z "$(find "$S/backup" -name 'manifest-setup*')" ] || fail "setup $kind [$mode]: moved into backup" ;;
    esac
  done
done
# the notice belongs to --purge-setup only
sbx nosetup; mkdir -p "$S/cfg"; echo keep > "$S/cfg/setup.md"; ln -s "$S/cfg/setup.md" "$S/osh/manifest-setup.local.md"
out="$(run_un --dry-run)"
grep -q "symlink, not moved" <<<"$out" && fail "notice without --purge-setup"

echo "PASS uninstall N13 N14 setup-symlink"
