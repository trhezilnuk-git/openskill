#!/usr/bin/env bash
# Removes what install.sh installed. Symlinks and Claude plugin registrations are
# deleted; real files and folders are moved into a backup, never deleted.
# See AGENTS.md "초기화 절차".
#
# Usage: <repo>/uninstall.sh [--dry-run] [--keep <repo>]... [--purge-store] [--purge-uv-tools] [--purge-outside] [--purge-setup]
#   --keep <repo>     leave this repo's links, folders and plugin alone (repeatable), e.g. --keep herdr
#   --purge-store     also move the clones (<repo>/works) to the backup
#   --purge-uv-tools  also uninstall uv tools the installers add (graphifyy, specify-cli, pr-agent)
#   --purge-outside   also move files installers write outside skill dirs (~/.claude/CLAUDE.md,
#                     ~/.gstack, <project>/CLAUDE.md)
#   --purge-setup     also move the global setup file ($OPENSKILL_HOME/manifest-setup.local.md)
#                     to the backup; project setup files are never touched
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/home.sh
source "${REPO_ROOT}/lib/home.sh"
STORE_DIR="${OPENSKILL_STORE:-$REPO_ROOT/works}"
STATE_FILE="${OPENSKILL_HOME}/install-links"
PLUGIN_FILE="${OPENSKILL_HOME}/install-plugins"
KEEP_MARKETPLACE="claude-plugins-official"
UV_TOOLS="graphifyy specify-cli pr-agent"

DRY_RUN=0 PURGE_STORE=0 PURGE_UV=0 PURGE_OUTSIDE=0 PURGE_SETUP=0 KEEP=" " FAILS=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)        DRY_RUN=1 ;;
    --keep)           [ $# -ge 2 ] || { echo "ERROR: --keep needs a repo name" >&2; exit 1; }
                      KEEP="$KEEP$2 "
                      # The install skill is recorded as openskill, or as openskill-install by older versions.
                      case "$2" in openskill|openskill-install) KEEP="${KEEP}openskill openskill-install " ;; esac
                      shift ;;
    --purge-store)    PURGE_STORE=1 ;;
    --purge-uv-tools) PURGE_UV=1 ;;
    --purge-outside)  PURGE_OUTSIDE=1 ;;
    --purge-setup)    PURGE_SETUP=1 ;;
    *) echo "ERROR: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

# Install lock shared with install.sh (docs/design/link-management/api_spec.md 4.5). This script
# does not source lib/common.sh, so the functions live here too. --dry-run never locks.
LOCK_DIR="$OPENSKILL_HOME/lock"
LOCK_HELD=0
take_lock() {
  local pid
  mkdir -p "$OPENSKILL_HOME"
  if mkdir "$LOCK_DIR" 2>/dev/null; then printf '%s\n' "$$" > "$LOCK_DIR/pid"; LOCK_HELD=1; return 0; fi
  pid="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
  # shortcut: a dead pid that is reused by another process looks alive, so the lock stays.
  if [[ "$pid" =~ ^[0-9]+$ ]] && ! kill -0 "$pid" 2>/dev/null; then
    echo "WARN: 죽은 잠금을 치움 (pid $pid)" >&2
    rm -rf "$LOCK_DIR"
    if mkdir "$LOCK_DIR" 2>/dev/null; then printf '%s\n' "$$" > "$LOCK_DIR/pid"; LOCK_HELD=1; return 0; fi
    pid="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
  fi
  if [[ "$pid" =~ ^[0-9]+$ ]]; then echo "ERROR: 다른 설치가 실행 중 (pid $pid)" >&2; exit 1; fi
  echo "ERROR: 다른 설치가 실행 중 (pid ?) - 실행 중인 설치가 없으면 ${LOCK_DIR}를 지운다" >&2
  exit 1
}
cleanup() {
  if [ "$LOCK_HELD" = 1 ] && [ "$(cat "$LOCK_DIR/pid" 2>/dev/null || true)" = "$$" ]; then rm -rf "$LOCK_DIR"; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
[ "$DRY_RUN" = 1 ] || take_lock

B="${OPENSKILL_BACKUP:-$HOME/.openskill-backup}/$(date +%Y%m%d-%H%M%S)"
if [ "$DRY_RUN" = 1 ]; then LOG=/dev/null; else mkdir -p "$B"; LOG="$B/uninstall.log"; fi

log()  { printf '%s\n' "$*" | tee -a "$LOG"; }
kept() { [[ "$KEEP" == *" $1 "* ]]; }

# act <cmd...> : runs a command in ${ACT_DIR:-.} and logs it; under --dry-run only prints it.
act() {
  if [ "$DRY_RUN" = 1 ]; then log "  [dry-run] (cd ${ACT_DIR:-.}) $*"; return 0; fi
  log "  \$ (cd ${ACT_DIR:-.}) $*"
  local out rc
  out="$(cd "${ACT_DIR:-.}" && "$@" 2>&1)"; rc=$?
  [ -n "$out" ] && printf '%s\n' "$out" | sed 's/^/    /' | tee -a "$LOG"
  if [ "$rc" != 0 ]; then log "    FAIL rc=$rc"; FAILS=$((FAILS + 1)); fi
  return "$rc"
}

# stash <path> : moves a real file or folder into the backup under its absolute path.
stash() {
  local p="$1" dest
  [ -e "$p" ] && [ ! -L "$p" ] || return 0
  dest="$B/files/${p#/}"
  if [ "$DRY_RUN" = 1 ]; then log "  [dry-run] move $p"; return 0; fi
  mkdir -p "$(dirname "$dest")"
  act mv "$p" "$dest" && printf '%s\t%s\n' "$p" "$dest" >> "$B/moved.tsv"
}

# $HOME plus every project root that has links in the state file (where local
# installs write). Read once, before step 1 rewrites the state file.
BASES="$(printf '%s\n' "$HOME"; [ -f "$STATE_FILE" ] && cut -f1 "$STATE_FILE" \
  | sed -nE 's#/\.(claude/skills|agents/skills|cursor/rules|cursor/skills|gemini/antigravity/skills)/.*##p' \
  | grep -vxF "$HOME" | sort -u)"
bases() { printf '%s\n' "$BASES"; }

# Lines "repo<TAB>plugin-name" for every Claude plugin repo in lib/repos.sh.
plugin_names() {
  # plugin_repo lines with literal names; skip "$pack" placeholders (expanded below).
  sed -e ':a' -e '/\\$/N; s/\\\n//; ta' "$REPO_ROOT/lib/repos.sh" \
    | awk '$1 == "plugin_repo" && $4 !~ /\$/ { print $2 "\t" $4 }'
  # claude-trading-skills: for pack in ...; plugin_repo ... "trading-skills-$pack"
  local packs pack
  packs="$(sed -n 's/.*for pack in \(.*\); do/\1/p' "$REPO_ROOT/lib/repos.sh" | head -1)"
  for pack in $packs; do
    printf 'claude-trading-skills\ttrading-skills-%s\n' "$pack"
  done
  # plannotator calls plugin_install directly (not plugin_repo).
  if grep -q 'plannotator@plannotator' "$REPO_ROOT/lib/repos.sh"; then
    printf 'plannotator\tplannotator\n'
  fi
}

# Lines "plugin-id<TAB>scope" for installed Claude plugins.
installed_plugins() {
  command -v claude >/dev/null 2>&1 || return 0
  claude plugin list 2>/dev/null | awk '/❯/ { id = $2 } /Scope:/ && id { print id "\t" $2; id = "" }'
}

log "# uninstall $(date '+%F %T') dry-run=$DRY_RUN keep=[${KEEP# }] store=$PURGE_STORE uv=$PURGE_UV outside=$PURGE_OUTSIDE setup=$PURGE_SETUP"
log "backup: $B"
if [ "$DRY_RUN" != 1 ]; then
  "$REPO_ROOT/snapshot.sh" "$B/before" >/dev/null 2>&1 || log "WARN: snapshot before failed"
  [ -f "$STATE_FILE" ] && cp "$STATE_FILE" "$B/install-links.orig"
  [ -f "$PLUGIN_FILE" ] && cp "$PLUGIN_FILE" "$B/install-plugins.orig"
fi

# Checked by the file under this $HOME, because launchctl's label is shared by every HOME of the user.
if [ -e "$HOME/Library/LaunchAgents/com.openskill.daily-update.plist" ] && ! kept openskill; then
  log "## 0. daily update schedule"
  act "$REPO_ROOT/schedule.sh" remove
fi

log "## 1. symlinks recorded in $STATE_FILE"
removed=0 skipped=0
if [ -f "$STATE_FILE" ]; then
  while IFS=$'\t' read -r dest repo; do
    kept "$repo" && continue
    if [ -L "$dest" ]; then
      if [ "$DRY_RUN" != 1 ]; then
        printf '%s\t%s\t%s\n' "$dest" "$(readlink "$dest")" "$repo" >> "$B/removed-links.tsv"
        rm "$dest" || { FAILS=$((FAILS + 1)); continue; }
      fi
      removed=$((removed + 1))
    elif [ -e "$dest" ]; then
      skipped=$((skipped + 1)); log "  not a symlink, left as is: $dest"
    else
      skipped=$((skipped + 1)); log "  missing: $dest"
    fi
  done < "$STATE_FILE"
  if [ "$DRY_RUN" != 1 ]; then
    tmp="$(mktemp)"
    while IFS=$'\t' read -r dest repo; do
      if kept "$repo"; then
        printf '%s\t%s\n' "$dest" "$repo"
      elif [ -L "$dest" ] || [ -e "$dest" ]; then
        # Still present: rm failed or not a symlink — keep ownership.
        printf '%s\t%s\n' "$dest" "$repo"
      fi
    done < "$STATE_FILE" > "$tmp"
    mv "$tmp" "$STATE_FILE"
  fi
fi
log "  removed=$removed not-symlink=$skipped"

log "## 2. folders made by Claude-only installers and copied rules"
if ! kept gstack; then
  for e in "$HOME/.claude/skills"/*; do
    if [ -f "$e/.gstack-owned" ]; then stash "$e"; fi
  done
  stash "$HOME/.claude/skills/gstack"
  # gstack setup registers hooks that point into its folder; they break once it moves.
  if [ -f "$HOME/.claude/settings.json" ] && grep -q '/.claude/skills/gstack/' "$HOME/.claude/settings.json"; then
    if [ "$DRY_RUN" = 1 ]; then
      log "  [dry-run] remove gstack hooks from ~/.claude/settings.json"
    else
      cp "$HOME/.claude/settings.json" "$B/claude-settings.json.orig"
      if n="$(python3 -I - "$HOME/.claude/settings.json" '/.claude/skills/gstack/' <<'PY'
import json, sys
path, needle = sys.argv[1:3]
settings = json.load(open(path))
hooks, removed = settings.get("hooks", {}), 0
for event in list(hooks):
    groups = []
    for g in hooks[event]:
        keep = [h for h in g.get("hooks", []) if needle not in h.get("command", "")]
        removed += len(g.get("hooks", [])) - len(keep)
        if keep:
            g["hooks"] = keep
            groups.append(g)
    if groups:
        hooks[event] = groups
    else:
        del hooks[event]
if removed:
    with open(path, "w") as f:
        json.dump(settings, f, indent=2, ensure_ascii=False)
        f.write("\n")
print(removed)
PY
)"; then
        log "  removed $n gstack hook(s) from ~/.claude/settings.json (original: claude-settings.json.orig)"
      else
        log "  FAIL: could not edit ~/.claude/settings.json"; FAILS=$((FAILS + 1))
      fi
    fi
  fi
fi
while IFS= read -r base; do
  kept graphify || stash "$base/.claude/skills/graphify"
  if ! kept spec-kit && [ "$base" != "$HOME" ]; then
    for e in "$base"/.claude/skills/speckit*; do stash "$e"; done
    stash "$base/.specify"
  fi
  kept ECC || stash "$base/.claude/rules/ecc"
done < <(bases)

log "## 3. Claude plugins (--keep-data)"
# <id> <scope> <base> : drops install.sh's record, so a later --prune leaves a plugin the user reinstalls.
forget_plugin() {
  [ "$DRY_RUN" != 1 ] && [ -f "$PLUGIN_FILE" ] || return 0
  local tmp; tmp="$(mktemp)"
  awk -F'\t' -v i="$1" -v s="$2" -v b="$3" '!($1 == i && $2 == s && $3 == b)' "$PLUGIN_FILE" > "$tmp" && mv "$tmp" "$PLUGIN_FILE"
}
managed=" "
while IFS=$'\t' read -r repo name; do kept "$repo" || managed="$managed$name "; done < <(plugin_names)
markets=" "
while IFS=$'\t' read -r id scope; do
  [ -n "$id" ] || continue
  [[ "$managed" == *" ${id%%@*} "* ]] || continue
  if [ "$scope" = user ]; then
    ACT_DIR="$HOME" act claude plugin uninstall "$id" --scope user --keep-data && forget_plugin "$id" user "$HOME"
  else
    # A project-scoped plugin is removed from the project whose settings enable it.
    root=""
    while IFS= read -r base; do
      if grep -qF "\"$id\"" "$base/.claude/settings.json" 2>/dev/null; then root="$base"; break; fi
    done < <(bases | grep -vxF "$HOME"; printf '%s\n' "$REPO_ROOT")
    if [ -n "$root" ]; then
      ACT_DIR="$root" act claude plugin uninstall "$id" --scope "$scope" --keep-data && forget_plugin "$id" "$scope" "$root"
    else
      log "  WARN: $id ($scope) project not found - run 'claude plugin uninstall $id --scope $scope' from its project root"
      FAILS=$((FAILS + 1))
    fi
  fi
  if [[ "$id" == *@* ]]; then markets="$markets${id#*@} "; fi
done < <(installed_plugins)

log "## 4. marketplaces left without plugins ($KEEP_MARKETPLACE kept)"
remaining=""; [ "$DRY_RUN" = 1 ] || remaining="$(installed_plugins)"
for m in $markets; do
  [ "$m" = "$KEEP_MARKETPLACE" ] && continue
  if printf '%s\n' "$remaining" | grep -q "@$m"$'\t'; then log "  kept $m (still used)"; continue; fi
  act claude plugin marketplace remove "$m"
done

if [ "$PURGE_UV" = 1 ]; then
  log "## 5. uv tools"
  for t in $UV_TOOLS; do
    if uv tool list 2>/dev/null | grep -q "^$t "; then act uv tool uninstall "$t"; fi
  done
fi

if [ "$PURGE_STORE" = 1 ]; then
  log "## 6. shared origin store"
  # Whole folder unless a clone is kept (stash skips a symlinked store). With a
  # kept clone, move every other entry, hidden ones too.
  keep_some=0
  for d in "$STORE_DIR"/* "$STORE_DIR"/.[!.]* "$STORE_DIR"/..?*; do
    if [ -e "$d" ] && kept "$(basename "$d")"; then keep_some=1; fi
  done
  if [ -L "$STORE_DIR" ] || [ "$keep_some" = 0 ]; then
    stash "$STORE_DIR"
  else
    for d in "$STORE_DIR"/* "$STORE_DIR"/.[!.]* "$STORE_DIR"/..?*; do
      [ -e "$d" ] || continue
      kept "$(basename "$d")" || stash "$d"
    done
  fi
fi

if [ "$PURGE_OUTSIDE" = 1 ]; then
  log "## 7. files written outside skill dirs"
  stash "$HOME/.claude/CLAUDE.md"
  kept gstack || stash "$HOME/.gstack"
  while IFS= read -r base; do [ "$base" = "$HOME" ] || stash "$base/CLAUDE.md"; done < <(bases)
fi

if [ "$PURGE_SETUP" = 1 ]; then
  log "## 8. global setup file"
  if [ -L "$OPENSKILL_HOME/manifest-setup.local.md" ]; then
    log "  symlink, not moved: $OPENSKILL_HOME/manifest-setup.local.md"
  fi
  stash "$OPENSKILL_HOME/manifest-setup.local.md"
fi

if [ "$DRY_RUN" != 1 ]; then
  "$REPO_ROOT/snapshot.sh" "$B/after" >/dev/null 2>&1 || log "WARN: snapshot after failed"
  log "## after"; sed 's/^/  /' "$B/after/summary.txt" | tee -a "$LOG"
fi
log "## done fails=$FAILS backup=$B"
[ "$FAILS" = 0 ]
