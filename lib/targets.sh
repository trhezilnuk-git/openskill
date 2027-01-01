#!/usr/bin/env bash
# Link targets per AGENTS.md "도구별 경로". Only paths with evidence are listed.

# <scope> <base> <with-claude 0|1> : directories that receive skill links.
# The origin is the clone in STORE_DIR, so Claude is a target too.
# Paths follow the vercel-labs/skills agent table:
#   global: Codex/Cline/Gemini ~/.agents/skills (Gemini also reads ~/.gemini/skills;
#           linking both makes Gemini report duplicate-skill conflicts),
#           Antigravity ~/.gemini/antigravity/skills, Cursor ~/.cursor/skills
#   local : Codex/Cline/Cursor/Gemini/Antigravity share <project>/.agents/skills
# Only directories read by a tool in LINK_TOOLS (set by install.sh) are listed;
# an empty LINK_TOOLS means every tool.
tool_on() { [ -z "${LINK_TOOLS:-}" ] || [[ " $LINK_TOOLS " == *" $1 "* ]]; }
any_tool_on() { local t; for t; do tool_on "$t" && return 0; done; return 1; }

skill_link_dirs() {
  if [ "${3:-1}" = 1 ] && tool_on Claude; then printf '%s\n' "$2/.claude/skills"; fi
  if [ "$1" = "global" ]; then
    if any_tool_on Codex Cline Gemini; then printf '%s\n' "$2/.agents/skills"; fi
    if tool_on Antigravity; then printf '%s\n' "$2/.gemini/antigravity/skills"; fi
    if tool_on Cursor; then printf '%s\n' "$2/.cursor/skills"; fi
  elif any_tool_on Codex Cline Cursor Gemini Antigravity; then
    printf '%s\n' "$2/.agents/skills"
  fi
}

# <scope> <base> : directories that receive Cursor .mdc rule links.
cursor_rule_dirs() {
  [ "$1" = "local" ] && tool_on Cursor || return 0
  printf '%s\n' "$2/.cursor/rules"
}

# <scope> <base> : link every collected source into its target directories.
link_sources() {
  local scope="$1" base="$2" kind repo src name dir count=0 excluded=0
  while IFS=$'\t' read -r kind repo src name; do
    [ -n "$kind" ] || continue
    if [ "$kind" != cursor-rule ] && skill_excluded "$repo" "${name:-$(basename "$src")}"; then
      excluded=$((excluded + 1)); continue
    fi
    local dirs
    case "$kind" in
      skill)           dirs="$(skill_link_dirs "$scope" "$base" 1)" ;;
      skill-nonclaude) dirs="$(skill_link_dirs "$scope" "$base" 0)" ;;
      *)               dirs="$(cursor_rule_dirs "$scope" "$base")" ;;
    esac
    [ -n "$dirs" ] || continue
    while IFS= read -r dir; do
      link_one "$src" "$dir/${name:-$(basename "$src")}" "$repo"
    done <<< "$dirs"
    count=$((count + 1))
  done < "$SOURCES_FILE"
  log "  linked $count source(s) ($scope: $base)"
  [ "$excluded" = 0 ] || log "  excluded $excluded skill(s) (skill-excludes.md)"
}

# stale_links <selected> : links in STATE_FILE whose repo is no longer selected
# for their scope. <selected> holds "global|<repo>" and "local|<repo>" lines.
# Global dirs are judged by the global file, this project's dirs by its file;
# other projects' links are left alone. Reports them; with PRUNE=1 removes the
# symlinks that point into STORE_DIR or a .claude/skills install and drops
# their lines (plus lines whose link is already gone).
stale_links() {
  local selected="$1" dest repo scope target stale=0 pruned=0 tmp
  [ -f "$STATE_FILE" ] || return 0
  tmp="$(mktemp)"
  while IFS=$'\t' read -r dest repo; do
    case "$dest" in
      "$HOME"/.claude/skills/*|"$HOME"/.agents/skills/*|"$HOME"/.gemini/antigravity/skills/*|"$HOME"/.cursor/skills/*)
        scope=global ;;
      "$PROJECT_DIR"/.claude/skills/*|"$PROJECT_DIR"/.agents/skills/*|"$PROJECT_DIR"/.cursor/skills/*|"$PROJECT_DIR"/.cursor/rules/*)
        scope=local ;;
      *) scope="" ;;
    esac
    if [ -z "$scope" ] || grep -qxF -- "$scope|$repo" <<< "$selected"; then
      printf '%s\t%s\n' "$dest" "$repo" >> "$tmp"; continue
    fi
    if [ ! -L "$dest" ] && [ ! -e "$dest" ]; then
      [ "$PRUNE" = 1 ] && [ "$DRY_RUN" = 0 ] || printf '%s\t%s\n' "$dest" "$repo" >> "$tmp"
      continue
    fi
    stale=$((stale + 1))
    target="$(readlink "$dest" || true)"
    case "$target" in
      "$STORE_DIR"/*|"$HOME"/.claude/skills/*|"$PROJECT_DIR"/.claude/skills/*) ;;
      *) warn "STALE (kept, not our symlink): $dest ($repo)"
         printf '%s\t%s\n' "$dest" "$repo" >> "$tmp"; continue ;;
    esac
    if [ "$PRUNE" = 1 ] && [ "$DRY_RUN" = 0 ]; then
      rm "$dest"; pruned=$((pruned + 1)); log "  pruned $dest -> $target"
    else
      warn "STALE ($repo not selected for $scope): $dest"
      printf '%s\t%s\n' "$dest" "$repo" >> "$tmp"
    fi
  done < "$STATE_FILE"
  if [ "$PRUNE" = 1 ] && [ "$DRY_RUN" = 0 ]; then mv "$tmp" "$STATE_FILE"; else rm -f "$tmp"; fi
  log "Stale links: $stale (pruned $pruned)"
  [ "$stale" -eq 0 ] || [ "$PRUNE" = 1 ] || log "  remove with --prune (see AGENTS.md)"
}

# stale_plugins <selected> : the same for Claude plugins recorded in PLUGIN_FILE. Reports
# them; with PRUNE=1 uninstalls them (plugin data kept). A failed uninstall stays recorded.
stale_plugins() {
  local selected="$1" id cscope base repo scope stale=0 pruned=0 tmp
  [ -f "$PLUGIN_FILE" ] || return 0
  tmp="$(mktemp)"
  while IFS=$'\t' read -r id cscope base repo; do
    scope=""
    if [ "$cscope" = user ]; then scope=global; elif [ "$base" = "$PROJECT_DIR" ]; then scope=local; fi
    if [ -z "$scope" ] || grep -qxF -- "$scope|$repo" <<< "$selected"; then
      printf '%s\t%s\t%s\t%s\n' "$id" "$cscope" "$base" "$repo" >> "$tmp"; continue
    fi
    # Already removed by hand: --prune drops the record.
    if ! plugin_installed "$id" "$cscope" "$base"; then
      [ "$PRUNE" = 1 ] && [ "$DRY_RUN" = 0 ] || printf '%s\t%s\t%s\t%s\n' "$id" "$cscope" "$base" "$repo" >> "$tmp"
      continue
    fi
    stale=$((stale + 1))
    if [ "$PRUNE" = 1 ] && [ "$DRY_RUN" = 0 ] && [ "$LINK_ONLY" = 0 ]; then
      if (cd "$base" && claude plugin uninstall "$id" --scope "$cscope" --keep-data) </dev/null; then
        pruned=$((pruned + 1)); log "  pruned claude plugin $id ($cscope)"; continue
      fi
      warn "STALE (kept, claude plugin uninstall failed): claude plugin $id ($repo)"
    else
      warn "STALE ($repo not selected for $scope): claude plugin $id"
    fi
    printf '%s\t%s\t%s\t%s\n' "$id" "$cscope" "$base" "$repo" >> "$tmp"
  done < "$PLUGIN_FILE"
  if [ "$PRUNE" = 1 ] && [ "$DRY_RUN" = 0 ]; then mv "$tmp" "$PLUGIN_FILE"; else rm -f "$tmp"; fi
  log "Stale plugins: $stale (pruned $pruned)"
  [ "$stale" -eq 0 ] || [ "$PRUNE" = 1 ] || log "  remove with --prune (see AGENTS.md)"
}

# drop_vanished <repo> : removes this repo's links whose skill is gone from its clone.
drop_vanished() {
  local dest repo tmp
  [ -f "$STATE_FILE" ] || return 0
  tmp="$(mktemp)"
  while IFS=$'\t' read -r dest repo; do
    if [ "$repo" = "$1" ] && [ -L "$dest" ] && [ ! -e "$dest" ] && [[ "$(readlink "$dest")" == "$STORE_DIR/$1"/* ]]; then
      rm "$dest"; log "  removed $dest (원본에서 사라진 스킬)"; continue
    fi
    printf '%s\t%s\n' "$dest" "$repo" >> "$tmp"
  done < "$STATE_FILE"
  mv "$tmp" "$STATE_FILE"
}

# Reports broken links recorded in STATE_FILE; returns non-zero if any.
verify_links() {
  local dest repo broken=0
  [ -f "$STATE_FILE" ] || return 0
  while IFS=$'\t' read -r dest repo; do
    if [ -L "$dest" ] && [ ! -e "$dest" ]; then
      warn "BROKEN: $dest ($repo)"
      broken=$((broken + 1))
    fi
  done < "$STATE_FILE"
  log "Broken links: $broken / Conflicts: $CONFLICTS"
  [ "$broken" -eq 0 ]
}
