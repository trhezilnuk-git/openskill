#!/usr/bin/env bash
# N11: stale_links must not treat nested-project links as this project's local.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_ROOT/lib/common.sh"
source "$REPO_ROOT/lib/targets.sh"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
HOME="$T/home"; STORE_DIR="$T/store"; PROJECT_DIR="$T/proj"
STATE_FILE="$T/install-links"
mkdir -p "$HOME/.agents/skills" "$PROJECT_DIR/.agents/skills" \
  "$PROJECT_DIR/sub/.agents/skills" "$STORE_DIR/r/s" "$STORE_DIR/nested/s"
ln -s "$STORE_DIR/r/s" "$PROJECT_DIR/.agents/skills/r"
ln -s "$STORE_DIR/nested/s" "$PROJECT_DIR/sub/.agents/skills/nested"
printf '%s\t%s\n' \
  "$PROJECT_DIR/.agents/skills/r" r \
  "$PROJECT_DIR/sub/.agents/skills/nested" nested > "$STATE_FILE"
SEL=$'local|r'

fail() { echo "FAIL: $*" >&2; exit 1; }

out="$(stale_links "$SEL" 2>&1)"
[[ "$out" != *"nested"* ]] || fail "N11 reported nested as STALE: $out"
[[ "$out" == *"Stale links: 0"* ]] || fail "N11 unexpected stale: $out"
[ -L "$PROJECT_DIR/sub/.agents/skills/nested" ] || fail "N11 nested link gone after report"

PRUNE=1
out="$(stale_links "$SEL" 2>&1)"
[ -L "$PROJECT_DIR/sub/.agents/skills/nested" ] || fail "N11 prune removed nested link"
[ "$(cut -f2 "$STATE_FILE" | tr '\n' ' ')" = "r nested " ] || fail "N11 ledger: $(cat "$STATE_FILE")"

# PROJECT_DIR=HOME must not treat another project's links under HOME as local.
PROJECT_DIR="$HOME"
OTHER="$T/otherproj"
mkdir -p "$OTHER/.agents/skills"
ln -s "$STORE_DIR/nested/s" "$OTHER/.agents/skills/nested2"
printf '%s\t%s\n' "$OTHER/.agents/skills/nested2" nested2 > "$STATE_FILE"
SEL=""
PRUNE=1
out="$(stale_links "$SEL" 2>&1)"
[ -L "$OTHER/.agents/skills/nested2" ] || fail "N11 HOME project pruned other"
[[ "$out" != *"nested2"* ]] || fail "N11 HOME treated other as STALE: $out"

echo "PASS stale_links N11"
