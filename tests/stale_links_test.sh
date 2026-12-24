#!/usr/bin/env bash
# Self-check for stale_links (lib/targets.sh) in a throwaway HOME.
# Run: tests/stale_links_test.sh   (exit 0 = pass)
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_ROOT/lib/common.sh"
source "$REPO_ROOT/lib/targets.sh"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
HOME="$T/home"; STORE_DIR="$T/store"; PROJECT_DIR="$T/proj"; OTHER="$T/other"
STATE_FILE="$T/install-links"
mkdir -p "$HOME/.agents/skills" "$HOME/.claude/skills/gs" "$PROJECT_DIR/.agents/skills" "$OTHER/.agents/skills"
for r in keep gone foreign loc locgone other; do mkdir -p "$STORE_DIR/$r/s"; done
ln -s "$STORE_DIR/keep/s"    "$HOME/.agents/skills/keep"     # selected global
ln -s "$STORE_DIR/gone/s"    "$HOME/.agents/skills/gone"     # unselected, ours
ln -s "$HOME/.claude/skills/gs" "$HOME/.agents/skills/gs"    # unselected, Claude-install link
ln -s /elsewhere             "$HOME/.agents/skills/foreign"  # unselected, not ours
ln -s "$STORE_DIR/loc/s"     "$PROJECT_DIR/.agents/skills/loc"     # selected local
ln -s "$STORE_DIR/locgone/s" "$PROJECT_DIR/.agents/skills/locgone" # unselected local
ln -s "$STORE_DIR/other/s"   "$OTHER/.agents/skills/other"   # another project
printf '%s\t%s\n' \
  "$HOME/.agents/skills/keep" keep "$HOME/.agents/skills/gone" gone \
  "$HOME/.agents/skills/gs" gstack "$HOME/.agents/skills/foreign" foreign \
  "$HOME/.agents/skills/missing" missing \
  "$PROJECT_DIR/.agents/skills/loc" loc "$PROJECT_DIR/.agents/skills/locgone" locgone \
  "$OTHER/.agents/skills/other" other > "$STATE_FILE"
SEL=$'global|keep\nlocal|loc'

fail() { echo "FAIL: $*" >&2; exit 1; }

# Report mode changes nothing.
out="$(stale_links "$SEL" 2>&1)"
[[ "$out" == *"Stale links: 4 (pruned 0)"* ]] || fail "report count: $out"
[ "$(wc -l < "$STATE_FILE" | tr -d ' ')" = 8 ] || fail "report changed ledger"
[ -L "$HOME/.agents/skills/gone" ] || fail "report removed a link"

# Dry run with --prune changes nothing either.
PRUNE=1 DRY_RUN=1 stale_links "$SEL" >/dev/null 2>&1
[ -L "$HOME/.agents/skills/gone" ] || fail "dry run removed a link"

# Prune removes only our stale symlinks and their lines.
PRUNE=1; out="$(stale_links "$SEL" 2>&1)"
[[ "$out" == *"Stale links: 4 (pruned 3)"* ]] || fail "prune count: $out"
for l in "$HOME/.agents/skills/gone" "$HOME/.agents/skills/gs" "$PROJECT_DIR/.agents/skills/locgone"; do
  [ ! -L "$l" ] || fail "not pruned: $l"
done
for l in "$HOME/.agents/skills/keep" "$HOME/.agents/skills/foreign" "$PROJECT_DIR/.agents/skills/loc" "$OTHER/.agents/skills/other"; do
  [ -L "$l" ] || fail "wrongly pruned: $l"
done
[ "$(cut -f2 "$STATE_FILE" | sort | tr '\n' ' ')" = "foreign keep loc other " ] || fail "ledger: $(cut -f2 "$STATE_FILE")"
echo "PASS stale_links"
