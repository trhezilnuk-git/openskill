#!/usr/bin/env bash
# Shared helpers: logging, command execution (dry-run aware), symlink bookkeeping.

DRY_RUN=0
LINK_ONLY=0
UPDATE_CLONES=0
UPDATE=0
# Exit code of a recipe whose clone is up to date but whose Claude plugin is not.
PARTIAL_RC=86
plugin_update_failed=0
PRUNE=0
CONFLICTS=0

log()  { printf '%s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
# note: like warn, but silent under --dry-run (nothing is installed yet to find).
note() { [ "$DRY_RUN" = 1 ] || warn "$@"; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# run_in <dir> <cmd...> : executes in <dir>; skipped under --dry-run / --link-only.
run_in() {
  local dir="$1"; shift
  if [ "$DRY_RUN" = 1 ]; then log "  [dry-run] (cd $dir) $*"; return 0; fi
  if [ "$LINK_ONLY" = 1 ]; then return 0; fi
  log "  \$ (cd $dir) $*"
  (cd "$dir" && "$@")
}

run() { run_in . "$@"; }

# emit_source <kind> <repo> <path> [link-name] : kind is "skill" (link to every
# selected tool), "skill-nonclaude" (Claude already has it) or "cursor-rule".
emit_source() {
  printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "${4:-}" >> "$SOURCES_FILE"
}

# --- link ownership state (STATE_FILE lines: dest<TAB>repo) -----------------

link_owner() {
  [ -f "$STATE_FILE" ] || return 0
  awk -F'\t' -v d="$1" '$1==d {print $2}' "$STATE_FILE"
}

record_link() {
  local dest="$1" repo="$2" tmp
  tmp="$(mktemp)"
  [ -f "$STATE_FILE" ] && awk -F'\t' -v d="$dest" '$1!=d' "$STATE_FILE" > "$tmp"
  printf '%s\t%s\n' "$dest" "$repo" >> "$tmp"
  mv "$tmp" "$STATE_FILE"
}

# PLUGIN_FILE lines: plugin-id<TAB>claude-scope<TAB>base<TAB>repo, one per Claude plugin
# install.sh installed. --prune removes only these, never a plugin the user added alone.
plugin_recorded() {
  [ -f "$PLUGIN_FILE" ] && grep -qxF -- "$(printf '%s\t%s\t%s\t%s' "$@")" "$PLUGIN_FILE"
}
record_plugin() {
  if [ "$DRY_RUN" = 1 ] || [ "$LINK_ONLY" = 1 ]; then return 0; fi
  local line tmp
  line="$(printf '%s\t%s\t%s\t%s' "$@")"
  tmp="$(mktemp)"
  { [ ! -f "$PLUGIN_FILE" ] || grep -vxF -- "$line" "$PLUGIN_FILE" || true; printf '%s\n' "$line"; } > "$tmp"
  mv "$tmp" "$PLUGIN_FILE"
}

# Merges the state file from its old in-repo location (<repo>/.install-links) once.
migrate_state() {
  [ -f "${REPO_ROOT}/.install-links" ] || return 0
  [ "$DRY_RUN" = 1 ] && { log "  [dry-run] merge ${REPO_ROOT}/.install-links into $STATE_FILE"; return 0; }
  local tmp; tmp="$(mktemp)"
  mkdir -p "$(dirname "$STATE_FILE")"
  # One line per dest (link_owner expects that); existing lines win over the old file.
  { [ -f "$STATE_FILE" ] && cat "$STATE_FILE"; cat "${REPO_ROOT}/.install-links"; } \
    | awk -F'\t' '!seen[$1]++' > "$tmp" && mv "$tmp" "$STATE_FILE" && rm "${REPO_ROOT}/.install-links"
}

# conflict_winner <skill-name> : repo chosen in skill-name-conflicts.md (bold
# "링크된 쪽" column), empty when the name has no recorded decision.
conflict_winner() {
  [ -f "${REPO_ROOT}/skill-name-conflicts.md" ] || return 0
  awk -F'|' -v n="\`$1\`" '{ k = $2; gsub(/ /, "", k) }
    k == n { w = $4; gsub(/[ *]/, "", w); print w; exit }' "${REPO_ROOT}/skill-name-conflicts.md"
}

# skill_excluded <repo> <skill-name> : true when skill-excludes.md lists "- <repo>/<name>".
skill_excluded() {
  grep -qxF -- "- $1/$2" "${REPO_ROOT}/skill-excludes.md" 2>/dev/null
}

# link_one <src> <dest> <repo>
# Replaces broken links, links this repo owns, and links whose name
# skill-name-conflicts.md assigns to this repo; never overwrites other repos'
# links otherwise, or real files/directories.
link_one() {
  local src="$1" dest="$2" repo="$3"
  if [ -L "$dest" ]; then
    if [ "$(readlink "$dest")" = "$src" ]; then record_link "$dest" "$repo"; return 0; fi
    if [ ! -e "$dest" ] || [ "$(link_owner "$dest")" = "$repo" ] \
       || [ "$(conflict_winner "$(basename "$dest")")" = "$repo" ]; then
      ln -sfn "$src" "$dest"; record_link "$dest" "$repo"; return 0
    fi
    warn "CONFLICT (linked by another source): $dest"
    CONFLICTS=$((CONFLICTS + 1))
    return 0
  fi
  if [ -e "$dest" ]; then
    warn "SKIP (not a symlink): $dest"
    return 0
  fi
  mkdir -p "$(dirname "$dest")"
  ln -s "$src" "$dest"
  record_link "$dest" "$repo"
}
