#!/usr/bin/env bash
# Records install state into <out-dir> so two runs can be compared with diff -r.
# Usage: ./snapshot.sh <out-dir>
set -uo pipefail
[ $# -eq 1 ] || { echo "Usage: $0 <out-dir>" >&2; exit 1; }
OUT="$1"; REPO="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/home.sh
source "$REPO/lib/home.sh"
STATE_FILE="$OPENSKILL_HOME/install-links"
mkdir -p "$OUT"
# Paths are written relative to $HOME so snapshots from different runs diff cleanly.
rel() { sed "s#$HOME#~#g"; }

{ grep -v $'\therdr$' "$STATE_FILE" 2>/dev/null || true; } | rel | sort > "$OUT/install-links.tsv"
awk -F'\t' '{d=$1; n=split(d,a,"/"); sub("/" a[n] "$","",d); c[$2"\t"d]++} END{for(k in c) print k"\t"c[k]}' \
  "$OUT/install-links.tsv" | sort > "$OUT/links-per-repo-dir.tsv"

claude plugin list 2>&1 | awk '/❯/{p=$2} /Version:/{v=$2} /Scope:/{s=$2} /Status:/{print p"\t"v"\t"s"\t"$3; p=""}' | sort > "$OUT/claude-plugins.tsv"
claude plugin marketplace list 2>&1 | grep '❯' | awk '{print $2}' | sort > "$OUT/claude-marketplaces.txt"

# Global tool dirs plus the local ones of every project that has links in the state file.
projects="$({ cut -f1 "$STATE_FILE" 2>/dev/null || true; } \
  | sed -nE 's#/\.(claude/skills|agents/skills|cursor/rules)/.*##p' | grep -vxF "$HOME" | sort -u)"
for d in "$HOME/.claude/skills" "$HOME/.agents/skills" "$HOME/.gemini/antigravity/skills" "$HOME/.cursor/skills" \
         $(for p in $projects; do printf '%s ' "$p/.claude/skills" "$p/.agents/skills"; done); do
  for e in "$d"/*; do
    [ -e "$e" ] || [ -L "$e" ] || continue
    if [ -L "$e" ]; then k="link -> $(readlink "$e")"; else k="dir"; fi
    [ -f "$e/SKILL.md" ] && ok=ok || ok=NO-SKILL.md
    printf '%s\t%s\t%s\n' "$e" "$k" "$ok"
  done
done | rel | sort > "$OUT/tool-dirs.tsv"

STORE="${OPENSKILL_STORE:-$REPO/works}"
for r in "$STORE"/*; do [ -d "$r" ] || continue; printf '%s\t%s\n' "$(basename "$r")" "$(git -C "$r" log -1 --format='%h %cs' 2>/dev/null)"; done | sort > "$OUT/store-repos.tsv"

{ find "$HOME/.claude/rules" -type f 2>/dev/null | rel | sort; } > "$OUT/claude-rules.txt"
{ [ -f "$HOME/.claude/CLAUDE.md" ] && cat "$HOME/.claude/CLAUDE.md" || echo "(none)"; } > "$OUT/claude-CLAUDE.md.txt"
uv tool list 2>/dev/null | grep -v '^-' | sort > "$OUT/uv-tools.txt"
# Hooks that installers wrote into Claude settings and point at installed skill files.
python3 -I - "$HOME/.claude/settings.json" "$STORE" <<'PY' | rel | sort > "$OUT/claude-hooks.txt"
import json, sys
try:
    hooks = json.load(open(sys.argv[1])).get("hooks", {})
except Exception:
    hooks = {}
for event, groups in hooks.items():
    for g in groups:
        for h in g.get("hooks", []):
            c = h.get("command", "")
            if "/.claude/skills/" in c or sys.argv[2] in c:
                print(f"{event}\t{g.get('matcher', '')}\t{c}")
PY
{ [ -d "$HOME/.gstack" ] && ls "$HOME/.gstack" || echo "(none)"; } > "$OUT/gstack-state.txt"

gemini skills list 2>/dev/null | sed -n 's#^  Location: *##p' | sed 's#/SKILL.md$##' | rel | sort > "$OUT/gemini-locations.txt"

{
  echo "links (non-herdr): $(wc -l < "$OUT/install-links.tsv" | tr -d ' ')"
  echo "links missing SKILL.md: $(awk -F'\t' '$2 ~ /^link -> / && $3 == "NO-SKILL.md"' "$OUT/tool-dirs.tsv" | wc -l | tr -d ' ')"
  echo "claude plugins: $(wc -l < "$OUT/claude-plugins.tsv" | tr -d ' ')"
  echo "claude skills entries: $(grep -c '^~/.claude/skills/' "$OUT/tool-dirs.tsv")"
  echo "store repos: $(wc -l < "$OUT/store-repos.tsv" | tr -d ' ')"
  echo "gemini skills: $(wc -l < "$OUT/gemini-locations.txt" | tr -d ' ')"
  echo "claude rules files: $(wc -l < "$OUT/claude-rules.txt" | tr -d ' ')"
  echo "claude hooks into skills: $(wc -l < "$OUT/claude-hooks.txt" | tr -d ' ')"
  echo "uv tools: $(grep -c . "$OUT/uv-tools.txt")"
  echo "~/.claude/CLAUDE.md: $([ -f "$HOME/.claude/CLAUDE.md" ] && echo present || echo none)"
} > "$OUT/summary.txt"
cat "$OUT/summary.txt"
