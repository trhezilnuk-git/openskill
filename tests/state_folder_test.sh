#!/usr/bin/env bash
# The state folder moved from ~/.openskill-install to ~/.openskill: bootstrap.sh moves it,
# and every other script keeps reading the old folder until then.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

T="$(mktemp -d)"; T="$(cd "$T" && pwd -P)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$T/bin/claude"; chmod +x "$T/bin/claude"
PATH="$T/bin:$PATH"
unset OPENSKILL_HOME

fail() { echo "FAIL: $*" >&2; exit 1; }
run_bs() { set +e; out="$(/bin/bash "$REPO_ROOT/bootstrap.sh" "$@" 2>&1)"; rc=$?; set -e; }
shell_home() { /bin/bash -c 'source "$1/lib/home.sh"; echo "$OPENSKILL_HOME"' _ "$REPO_ROOT"; }
py_home() { python3 -I -c 'import importlib.util,sys
s=importlib.util.spec_from_file_location("sel",sys.argv[1]); m=importlib.util.module_from_spec(s); s.loader.exec_module(m); print(m.home())' "$REPO_ROOT/scripts/selection.py"; }
both_home() { [ "$(shell_home)" = "$1" ] && [ "$(py_home)" = "$1" ] || fail "$2: shell $(shell_home), python $(py_home), want $1"; }

# old_machine <name> : HOME with state in ~/.openskill-install, plus unrelated files in ~/.openskill.
old_machine() {
  export HOME="$T/$1"; OLD="$HOME/.openskill-install"; NEW="$HOME/.openskill"
  mkdir -p "$HOME/.claude/skills" "$HOME/.gone/skills" "$OLD/skill/openskill" "$NEW/repos/x"
  echo keep > "$NEW/repos/x/f"; echo old > "$OLD/skill/openskill/SKILL.md"
  echo /old/path > "$OLD/repo"; echo picks > "$T/$1.setup"; ln -s "$T/$1.setup" "$OLD/manifest-setup.local.md"
  # .gone is a tool dir that tool_dirs no longer reports; its link must not be left dangling.
  local d; for d in .claude .gone; do
    ln -s "$OLD/skill/openskill" "$HOME/$d/skills/openskill"
    printf '%s\topenskill\n' "$HOME/$d/skills/openskill" >> "$OLD/install-links"
  done
  ln -s "$T" "$HOME/.claude/skills/other"; printf '%s\tforeign\n' "$HOME/.claude/skills/other" >> "$OLD/install-links"
}

# S1: a new machine uses the new folder; an explicit OPENSKILL_HOME always wins.
export HOME="$T/s1"; mkdir -p "$HOME/.claude/skills"
both_home "$HOME/.openskill" S1
OPENSKILL_HOME="$T/x" both_home "$T/x" "S1 explicit"
run_bs; [ "$rc" = 0 ] || fail "S1 rc=$rc: $out"
[ -f "$HOME/.openskill/repo" ] && [ ! -e "$HOME/.openskill-install" ] || fail "S1 folder"

# S2: before the move every script reads the old folder; a dry run changes nothing.
old_machine s2; both_home "$OLD" S2
before="$(find "$HOME" | sort)"; run_bs --dry-run
[ "$rc" = 0 ] || fail "S2 rc=$rc: $out"
grep -qF "[dry-run] move $OLD -> $NEW" <<< "$out" || fail "S2 no move line: $out"
[ "$before" = "$(find "$HOME" | sort)" ] || fail "S2 dry run changed files"

# S3: the move keeps every file and record, repoints our links, and is idempotent.
run_bs; [ "$rc" = 0 ] || fail "S3 rc=$rc: $out"
[ ! -e "$OLD" ] || fail "S3 old folder left: $(ls -A "$OLD")"
both_home "$NEW" S3
[ "$(cat "$NEW/manifest-setup.local.md")" = picks ] && [ -L "$NEW/manifest-setup.local.md" ] || fail "S3 setup file"
[ "$(cat "$NEW/repos/x/f")" = keep ] || fail "S3 unrelated file"
[ "$(cat "$NEW/repo")" = "$REPO_ROOT" ] || fail "S3 repo"
for d in .claude .gone; do [ "$(readlink "$HOME/$d/skills/openskill")" = "$NEW/skill/openskill" ] || fail "S3 link in $d"; done
[ "$(readlink "$HOME/.claude/skills/other")" = "$T" ] || fail "S3 foreign link"
grep -q $'\tforeign$' "$NEW/install-links" || fail "S3 foreign record"
[ ! -e "$NEW/lock" ] || fail "S3 lock left"
before="$(find "$HOME" | sort)$(cat "$NEW/install-links")"; run_bs
[ "$rc" = 0 ] && [ "$before" = "$(find "$HOME" | sort)$(cat "$NEW/install-links")" ] || fail "S3 second run: $out"

# S4: same name in both folders, or a running install: stop before anything moves.
old_machine s4; echo mine > "$NEW/install-links"; before="$(find "$HOME" | sort)"; run_bs
[ "$rc" != 0 ] && grep -qF "$NEW/install-links" <<< "$out" || fail "S4 clash rc=$rc: $out"
[ "$before" = "$(find "$HOME" | sort)" ] && [ "$(cat "$NEW/install-links")" = mine ] || fail "S4 clash changed files"
rm "$NEW/install-links"; mkdir "$OLD/lock"; echo $$ > "$OLD/lock/pid"; before="$(find "$HOME" | sort)"; run_bs
[ "$rc" != 0 ] && [ "$before" = "$(find "$HOME" | sort)" ] || fail "S4 lock rc=$rc: $out"

# S5: an interrupted move resumes (repo goes last, so the old folder stays the active one).
old_machine s5; mv "$OLD/skill" "$NEW/skill"; both_home "$OLD" S5
run_bs; [ "$rc" = 0 ] && [ ! -e "$OLD" ] && [ -f "$NEW/install-links" ] || fail "S5 rc=$rc: $out"

echo "state_folder_test OK"
