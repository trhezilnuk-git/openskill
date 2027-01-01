#!/usr/bin/env bash
# Per-repo install recipes. Source of truth: manifest-skill-origin.md.
# Each repo_* takes <scope> <base> and emits link sources via emit_source.
# Origin of every skill is the clone in STORE_DIR; Claude is a link target like
# the other tools, except for Claude plugins and Claude-only installers.

GIT_HOST="https://github.com"

claude_scope() { [ "$1" = "global" ] && echo user || echo project; }

# <plugin-id> <claude-scope> <base> : true when listed, or when the list cannot be read.
plugin_installed() {
  local listed
  listed="$(cd "$3" && claude plugin list 2>/dev/null </dev/null)" || return 0
  awk -v i="$1" -v s="$2" '/❯/ { id = $2 } /Scope:/ { if (id == i && $2 == s) f = 1; id = "" } END { exit !f }' <<< "$listed"
}

# <repo> <base> : true when an earlier install left something for --update to work on.
repo_installed() {
  case "$1" in
    gstack)   [ -d "$HOME/.claude/skills/gstack" ] ;;
    graphify) [ -e "$2/.claude/skills/graphify" ] ;;
    spec-kit) compgen -G "$2/.claude/skills/speckit*" >/dev/null ;;
    # A clone alone is not enough: uninstall.sh keeps clones, and their links must not come back.
    *)        [ -d "$STORE_DIR/$1" ] && { link_recorded "$1" "$2" || cut -f3,4 "$PLUGIN_FILE" 2>/dev/null | grep -qxF -- "$(printf '%s\t%s' "$2" "$1")"; } ;;
  esac
}
# <repo> <base> : true when the repo owns a link in one of base's own tool directories.
link_recorded() {
  [ -f "$STATE_FILE" ] && awk -F'\t' -v r="$1" -v b="$2/." '$2 == r && index($1, b) == 1 { f = 1 } END { exit !f }' "$STATE_FILE"
}

# <plugin-id> <claude-scope> <base> : never installs, so a plugin the user removed stays removed.
plugin_update() {
  if [ "$DRY_RUN" = 0 ] && ! plugin_installed "$@"; then warn "$1: Claude 플러그인이 설치되어 있지 않음 - 건너뜀"; return 0; fi
  if run_in "$3" claude plugin marketplace update "${1#*@}" && run_in "$3" claude plugin update "$1" --scope "$2"; then return 0; fi
  # Remembered, not returned: the recipe must still collect links and put its stamps back.
  warn "$1: Claude 플러그인 갱신 실패"; plugin_update_failed=1
}

# <marketplace-source|""> <plugin-id> <scope> <base> <repo>
plugin_install() {
  local mkt="$1" id="$2" cscope base="$4"
  cscope="$(claude_scope "$3")"
  if [ "$UPDATE" = 1 ]; then plugin_update "$id" "$cscope" "$base"; return; fi
  if [ -n "$mkt" ]; then
    run_in "$base" claude plugin marketplace add "$mkt" --scope "$cscope" \
      || warn "marketplace add failed for $mkt (already added?)"
  fi
  # Already there without our record: the user's own plugin, so it is not recorded.
  local own=1
  if [ "$DRY_RUN" = 0 ] && [ "$LINK_ONLY" = 0 ] && ! plugin_recorded "$id" "$cscope" "$base" "$5" \
     && plugin_installed "$id" "$cscope" "$base"; then own=0; fi
  run_in "$base" claude plugin install "$id" --scope "$cscope"
  [ "$own" = 0 ] || record_plugin "$id" "$cscope" "$base" "$5"
}

# <clone-dir> <plugin-name> : plugin root inside a clone. A marketplace.json entry
# with a relative source names a subfolder; otherwise the clone root is the plugin.
plugin_root() {
  python3 -I - "$1" "$2" <<'PY'
import json, os, sys
root, name = sys.argv[1:3]
try:
    plugins = json.load(open(os.path.join(root, ".claude-plugin", "marketplace.json"))).get("plugins", [])
except Exception:
    plugins = []
for p in plugins:
    if p.get("name") == name and isinstance(p.get("source"), str):
        print(os.path.normpath(os.path.join(root, p["source"]))); sys.exit(0)
print(root)
PY
}

# <repo> <github-path> <plugin-name> <marketplace-source|""> <plugin-id> <scope> <base>
# Claude gets the plugin itself (skills plus hooks, agents, commands); the other
# tools get the plugin's skill folders from the clone.
plugin_repo() {
  local repo="$1" gh="$2" name="$3" mkt="$4" id="$5" scope="$6" base="$7" s found=0 kind=skill-nonclaude
  ensure_clone "$repo" "$gh"
  if tool_on Claude && command -v claude >/dev/null 2>&1; then
    plugin_install "$mkt" "$id" "$scope" "$base" "$repo"
  elif tool_on Claude && [ "$UPDATE" = 1 ] && grep -qF "\"$id\"" "$HOME/.claude/plugins/installed_plugins.json" 2>/dev/null; then
    # Linking the folders too would give Claude every skill twice.
    warn "$repo: claude CLI를 찾지 못해 플러그인을 갱신하지 못함"; plugin_update_failed=1
  elif tool_on Claude; then
    # No claude CLI: fall back to the repos' manual route, skill folders into .claude/skills.
    kind=skill
    warn "$repo: claude CLI가 없어 스킬 폴더만 .claude/skills에 링크함 - 훅·에이전트·명령은 저장소 README의 수동 설치 참고"
  fi
  if [ ! -d "$STORE_DIR/$repo" ]; then note "$repo: clone not found in $STORE_DIR"; return 0; fi
  # Skill dirs: the "skills" list in plugin.json when present (Claude loads that,
  # and it may point at nested dirs), else skills/*/ holding a SKILL.md.
  while IFS= read -r s; do
    [ -f "$s/SKILL.md" ] || continue
    emit_source "$kind" "$repo" "$s"; found=1
  done < <(plugin_skill_dirs "$(plugin_root "$STORE_DIR/$repo" "$name")")
  [ "$found" = 1 ] || note "$repo: no skills found in $STORE_DIR/$repo"
  return 0
}

# <plugin-install-path> : one skill directory per line.
plugin_skill_dirs() {
  python3 -I - "$1" <<'PY'
import json, os, sys
root = sys.argv[1]
try:
    listed = json.load(open(os.path.join(root, ".claude-plugin", "plugin.json"))).get("skills")
except Exception:
    listed = None
if isinstance(listed, str):
    listed = [listed]
def emit(d):
    # A listed entry may be one skill or a folder of skills.
    if os.path.isfile(os.path.join(d, "SKILL.md")):
        print(d)
    elif os.path.isdir(d):
        for name in sorted(os.listdir(d)):
            if os.path.isfile(os.path.join(d, name, "SKILL.md")):
                print(os.path.join(d, name))
for s in (listed or ["skills"]):
    emit(os.path.normpath(os.path.join(root, s)))
PY
}

# Marker so a later --update-clones can put the rule back after git pull.
# Marker keeps the old repo name on purpose: clones already hold blocks with it, so renaming it
# would leave them undeleted and add a second block on the next --update-clones.
REPLY_LANG_BEGIN="<!-- openskill-install:reply-language -->"
REPLY_LANG_END="<!-- /openskill-install:reply-language -->"

# <skill.md> : insert the reply-language rule after frontmatter, once.
stamp_reply_language_file() {
  local file="$1"
  [ -f "$file" ] || return 0
  grep -q "$REPLY_LANG_BEGIN" "$file" && return 0
  [ "$DRY_RUN" = 1 ] && { note "reply-language: $file"; return 0; }
  python3 -I - "$file" "$REPLY_LANG_BEGIN" "$REPLY_LANG_END" <<'PY'
import sys
path, begin, end = sys.argv[1:]
# newline="" keeps CRLF as is; the block uses the file's own line ending.
with open(path, newline="") as f:
    text = f.read()
nl = text.find("\n")
eol = "\r\n" if nl > 0 and text[nl - 1] == "\r" else "\n"
block = (
    f"{begin}\n"
    "Reply in the language the user writes in. A request to answer in English "
    "means the reply is English, including labels and the words inside the UI "
    "you write. A request to answer in Korean means the reply is Korean. "
    "Keep code identifiers, file paths, commands, and component names as they are.\n"
    f"{end}\n\n"
).replace("\n", eol)
fence = "---" + eol
if text.startswith(fence):
    close = text.find(eol + fence, len(fence))
    if close != -1:
        insert_at = close + len(eol + fence)
        text = text[:insert_at] + eol + block + text[insert_at:]
    else:
        text = block + text
else:
    text = block + text
with open(path, "w", newline="") as f:
    f.write(text)
PY
}

# <repo> [relative-skill.md ...] : stamp every SKILL.md under the clone, or the
# named files. Missing clone is fine during --dry-run before the first fetch.
stamp_reply_language() {
  local repo="$1" root="$STORE_DIR/$repo" rel
  shift
  if [ ! -d "$root" ]; then
    note "$repo: reply-language는 clone 뒤에 SKILL.md에 넣음"
    return 0
  fi
  if [ "$#" -gt 0 ]; then
    for rel in "$@"; do stamp_reply_language_file "$root/$rel"; done
    return 0
  fi
  local f
  while IFS= read -r f; do
    stamp_reply_language_file "$f"
  done < <(find "$root" -name SKILL.md -type f)
}

# <repo> <github-path> : clone into STORE_DIR when missing. A caller may set a
# local CLONE_BRANCH to clone a branch other than the default.
ensure_clone() {
  if [ ! -d "$STORE_DIR/$1" ]; then
    run git clone --depth 1 ${CLONE_BRANCH:+--branch "$CLONE_BRANCH"} "$GIT_HOST/$2.git" "$STORE_DIR/$1"
  elif [ "$UPDATE_CLONES" = 1 ]; then
    # Strip reply-language blocks before pull so upstream edits to SKILL.md can ff.
    # Restore the same files if pull fails. Unmarked clones must not abort (pipefail).
    local marked="" failed="" f
    if [ "$DRY_RUN" != 1 ] && [ -d "$STORE_DIR/$1" ]; then
      marked="$(mktemp)"
      find "$STORE_DIR/$1" -name SKILL.md -type f -exec grep -l "$REPLY_LANG_BEGIN" {} + 2>/dev/null >"$marked" || true
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        python3 -I - "$f" "$REPLY_LANG_BEGIN" "$REPLY_LANG_END" <<'PY'
import sys
path, begin, end = sys.argv[1:]
with open(path, newline="") as f:
    text = f.read()
start = text.find(begin)
stop = text.find(end)
if start != -1 and stop != -1 and stop > start:
    def after_eol(i):
        return i + 2 if text.startswith("\r\n", i) else i + 1 if text.startswith("\n", i) else i
    stop = after_eol(after_eol(stop + len(end)))
    # stamp_reply_language_file inserts a line break before the block; drop it too
    if start >= 2 and text[start - 2:start] == "\r\n":
        start -= 2
    elif start >= 1 and text[start - 1] == "\n":
        start -= 1
    with open(path, "w", newline="") as f:
        f.write(text[:start] + text[stop:])
PY
      done < "$marked"
    fi
    if run git -C "$STORE_DIR/$1" pull --ff-only; then
      : # repo_* stamp_reply_language puts blocks back after a successful pull
    else
      failed=1
      warn "$1: clone 갱신 실패 - 기존 clone을 그대로 씀"
      if [ -n "$marked" ] && [ -f "$marked" ]; then
        while IFS= read -r f; do
          [ -n "$f" ] || continue
          stamp_reply_language_file "$f"
        done < "$marked"
      fi
    fi
    [ -z "$marked" ] || rm -f "$marked"
    [ -z "$failed" ] || [ "$UPDATE" = 0 ]
  fi
}

# <repo> <github-path> <dir[:link-name]...> : skill folders of the clone, linked to
# every selected tool including Claude. dir is relative to the clone and may be a
# glob; link-name renames a folder (needed when the skill is the clone root).
store_skills() {
  local repo="$1" gh="$2" spec d name found=0; shift 2
  ensure_clone "$repo" "$gh"
  for spec in "$@"; do
    name=""; [[ "$spec" == *:* ]] && name="${spec#*:}"
    for d in "$STORE_DIR/$repo"/${spec%%:*}; do
      [ -f "$d/SKILL.md" ] || continue
      emit_source skill "$repo" "${d%/.}" "$name"; found=1
    done
  done
  [ "$found" = 1 ] || note "$repo: $STORE_DIR/$repo 에서 $* 스킬을 찾지 못함"
  return 0
}

# <repo> : Claude-only installers run only when Claude is selected.
claude_required() {
  tool_on Claude && return 0
  warn "$1: Claude 전용 설치 도구라 AI 툴 선택에 Claude가 있어야 설치함 - 건너뜀"
  return 1
}

# <repo> <base> <skill-name...> : emit named skills a Claude-only installer made.
emit_claude_skills_named() {
  local repo="$1" base="$2" name found=0; shift 2
  for name in "$@"; do
    if [ -f "$base/.claude/skills/$name/SKILL.md" ]; then
      emit_source skill-nonclaude "$repo" "$base/.claude/skills/$name"; found=1
    fi
  done
  [ "$found" = 1 ] || note "$repo: $base/.claude/skills 에서 $* 를 찾지 못함 (설치 결과 확인 필요)"
  return 0
}

repo_andrej_karpathy_skills() {
  local scope="$1" base="$2" rule
  plugin_repo andrej-karpathy-skills forrestchang/andrej-karpathy-skills andrej-karpathy-skills \
    forrestchang/andrej-karpathy-skills andrej-karpathy-skills@karpathy-skills "$scope" "$base"
  rule="$STORE_DIR/andrej-karpathy-skills/.cursor/rules/karpathy-guidelines.mdc"
  [ -f "$rule" ] && emit_source cursor-rule andrej-karpathy-skills "$rule"
  return 0
}

repo_gstack() {
  local scope="$1" dest="$HOME/.claude/skills/gstack" e found=0
  if [ "$scope" != "global" ]; then warn "gstack: 지역 설치 미지원 (프로젝트 적용은 './setup --team' 수동 실행)"; return 0; fi
  claude_required gstack || return 0
  [ -d "$dest" ] || run git clone --single-branch --depth 1 "$GIT_HOST/garrytan/gstack.git" "$dest"
  [ "$UPDATE" = 0 ] || run git -C "$dest" pull --ff-only
  run_in "$dest" ./setup
  for e in "$HOME/.claude/skills"/*; do
    # Older setup made symlinks into the clone; newer setup copies folders marked .gstack-owned.
    if [ -L "$e" ]; then
      case "$(readlink "$e")" in
        gstack/*|*/skills/gstack/*) emit_source skill-nonclaude gstack "$e"; found=1 ;;
      esac
    elif [ -f "$e/.gstack-owned" ]; then
      emit_source skill-nonclaude gstack "$e"; found=1
    fi
  done
  [ "$found" = 1 ] || note "gstack: setup이 만든 스킬 링크를 찾지 못함 (구성 확인 필요)"
  return 0
}

repo_spec_kit() {
  local scope="$1" base="$2" e found=0
  if [ "$scope" != "local" ]; then warn "spec-kit: 지역 전용 (전역 체크 무시)"; return 0; fi
  claude_required spec-kit || return 0
  if ! command -v specify >/dev/null 2>&1; then
    if [ "$UPDATE" = 1 ]; then warn "spec-kit: specify CLI가 없어 건너뜀"; return 0; fi
    run uv tool install specify-cli --from "git+$GIT_HOST/github/spec-kit.git"
  fi
  # init would overwrite files the project has edited since, so --update only upgrades the CLI.
  if [ "$UPDATE" = 1 ]; then run uv tool upgrade specify-cli
  else run_in "$base" specify init --here --force --integration claude; fi
  for e in "$base"/.claude/skills/speckit*; do
    [ -d "$e" ] || continue
    emit_source skill-nonclaude spec-kit "$e"; found=1
  done
  [ "$found" = 1 ] || note "spec-kit: .claude/skills/speckit* 를 찾지 못함 (생성 구조 확인 필요)"
  return 0
}

repo_superpowers() {
  plugin_repo superpowers obra/superpowers superpowers anthropics/claude-plugins-official superpowers@claude-plugins-official "$1" "$2"
}

repo_ECC() {
  local scope="$1" base="$2"
  plugin_repo ECC affaan-m/ECC ecc affaan-m/ECC ecc@ecc "$scope" "$base"
  # Rules are Claude-format .md files; no other tool reads them.
  tool_on Claude || return 0
  if [ "$UPDATE" = 1 ]; then log "  ECC rules는 고친 내용을 덮어쓸 수 있어 갱신하지 않음"; return 0; fi
  run mkdir -p "$base/.claude/rules/ecc"
  run cp -R "$STORE_DIR/ECC/rules/common" "$base/.claude/rules/ecc/"
}

repo_Understand_Anything() {
  plugin_repo Understand-Anything Egonex-AI/Understand-Anything understand-anything Egonex-AI/Understand-Anything understand-anything "$1" "$2"
}

repo_agentmemory() {
  local scope="$1" base="$2"
  if [ "$scope" != "global" ]; then warn "agentmemory: 전역 전용 (지역 체크 무시)"; return 0; fi
  # The server's first run is an interactive setup that wires several agents and
  # keeps the server running, so it cannot run inside this script.
  warn "agentmemory: 메모리 서버는 별도 터미널에서 직접 실행 - npx -y @agentmemory/agentmemory@latest (최초 대화형 설정)"
  store_skills agentmemory rohitg00/agentmemory 'plugin/skills/*'
}

repo_claude_mem() {
  plugin_repo claude-mem thedotmack/claude-mem claude-mem thedotmack/claude-mem claude-mem@thedotmack "$1" "$2"
}

repo_diagram_design() {
  store_skills diagram-design cathrynlavery/diagram-design 'skills/*'
}

repo_mattpocock_skills() {
  plugin_repo mattpocock-skills mattpocock/skills mattpocock-skills anthropics/claude-plugins-official mattpocock-skills@claude-plugins-official "$1" "$2"
}

repo_caveman() {
  # The proxy/CLI half is an interactive installer that rewires agents and logins,
  # so only the plugin (voice skills + hooks) is installed here.
  warn "caveman: 프록시·CLI(입력 압축 등)는 설치하지 않음 - 필요하면 npx @caveman-ai/cli@latest 직접 실행 (대화형)"
  plugin_repo caveman JuliusBrussee/caveman caveman JuliusBrussee/caveman caveman@caveman "$1" "$2"
}

repo_archify() {
  store_skills archify tt-a1i/archify archify
}

repo_emilkowalski_skills() {
  store_skills emilkowalski-skills emilkowalski/skills 'skills/*'
}

repo_ui_ux_pro_max_skill() {
  plugin_repo ui-ux-pro-max-skill nextlevelbuilder/ui-ux-pro-max-skill ui-ux-pro-max nextlevelbuilder/ui-ux-pro-max-skill ui-ux-pro-max@ui-ux-pro-max-skill "$1" "$2"
}

repo_web_design_guidelines() {
  store_skills web-design-guidelines vercel-labs/agent-skills skills/web-design-guidelines
}

repo_taste_skill() {
  plugin_repo taste-skill Leonxlnx/taste-skill taste-skill Leonxlnx/taste-skill taste-skill@taste-skill "$1" "$2"
}

repo_hallmark() {
  store_skills hallmark Nutlope/hallmark skills/hallmark
  stamp_reply_language hallmark skills/hallmark/SKILL.md
}

repo_astryx() {
  plugin_repo astryx meta/astryx astryx meta/astryx astryx@astryx "$1" "$2"
  stamp_reply_language astryx
}

repo_21st_dev() {
  plugin_repo 21st-dev 21st-dev/claude-code-plugin 21st 21st-dev/claude-code-plugin 21st@21st "$1" "$2"
  stamp_reply_language 21st-dev
}

repo_hairline() {
  store_skills hairline lucasmarkes/hairline 'skills/*'
  stamp_reply_language hairline
}

repo_unslop() {
  plugin_repo unslop heydamir/unslop unslop heydamir/unslop unslop@heydamir "$1" "$2"
  stamp_reply_language unslop
}

repo_univer() {
  store_skills univer dream-num/skills skills/build-with-univer
  stamp_reply_language univer skills/build-with-univer/SKILL.md
}

repo_modern_web_guidance() {
  plugin_repo modern-web-guidance GoogleChrome/modern-web-guidance modern-web-guidance \
    GoogleChrome/modern-web-guidance modern-web-guidance@googlechrome "$1" "$2"
  stamp_reply_language modern-web-guidance
}

repo_ag_ui() {
  plugin_repo ag-ui ag-ui-protocol/ag-ui ag-ui-dotnet ag-ui-protocol/ag-ui ag-ui-dotnet@ag-ui "$1" "$2"
  stamp_reply_language ag-ui
}

repo_plannotator() {
  local scope="$1" base="$2"
  # The published plugin root (apps/hook) has no skill list. Core skills are the
  # folders a manual install copies. Link those; do not run the install script.
  # store_skills also links Claude. Skip that when the plugin install owns Claude.
  warn "plannotator: 바이너리·훅은 수동 - curl -fsSL https://plannotator.ai/install.sh | bash (대화형일 수 있음). 훅이 settings.json을 바꾸므로 승인 없이 넣지 않음"
  claude_required plannotator || { store_skills plannotator backnotprop/plannotator 'apps/skills/core/*'; stamp_reply_language plannotator; return 0; }
  ensure_clone plannotator backnotprop/plannotator
  if command -v claude >/dev/null 2>&1; then
    plugin_install backnotprop/plannotator plannotator@plannotator "$scope" "$base" plannotator
    # Plugin owns Claude; emit non-Claude links only (LINK_TOOLS tweak is too late for link_sources).
    local d found=0
    for d in "$STORE_DIR/plannotator"/apps/skills/core/*; do
      [ -f "$d/SKILL.md" ] || continue
      emit_source skill-nonclaude plannotator "$d"; found=1
    done
    [ "$found" = 1 ] || note "plannotator: $STORE_DIR/plannotator 에서 apps/skills/core/* 스킬을 찾지 못함"
  else
    warn "plannotator: claude CLI가 없어 플러그인 훅은 설치하지 않음. 스킬 폴더만 링크함"
    store_skills plannotator backnotprop/plannotator 'apps/skills/core/*'
  fi
  stamp_reply_language plannotator
}

repo_chrome_devtools_mcp() {
  plugin_repo chrome-devtools-mcp ChromeDevTools/chrome-devtools-mcp chrome-devtools-mcp \
    ChromeDevTools/chrome-devtools-mcp chrome-devtools-mcp@chrome-devtools-plugins "$1" "$2"
  warn "chrome-devtools-mcp: Claude 외 툴의 MCP 등록은 수동. 툴 설정은 승인 없이 바꾸지 않음. CLI 스킬은 npm 전역 chrome-devtools-mcp가 필요"
  stamp_reply_language chrome-devtools-mcp
}

repo_claude_code_setup() {
  plugin_repo claude-code-setup anthropics/claude-plugins-official claude-code-setup \
    anthropics/claude-plugins-official claude-code-setup@claude-plugins-official "$1" "$2"
  stamp_reply_language claude-code-setup
}

repo_openui() {
  store_skills openui thesysdev/skills skills/openui
  stamp_reply_language openui
  warn "openui: 엔진 저장소 thesysdev/openui는 링크하지 않음. 스킬은 thesysdev/skills의 skills/openui. Gateway 키는 사용자가 만들고, 이 저장소는 CLI를 실행하지 않음"
}

repo_openworker() {
  store_skills openworker andrewyng/openworker skills/openworker-harness-builder
  warn "openworker: 데스크톱 앱 설치와 curl|bash는 하지 않음. 링크는 skills/openworker-harness-builder만"
}

repo_orca() {
  store_skills orca stablyai/orca 'skills/*'
  warn "orca: 데스크톱·모바일 앱 설치는 수동. skills/* 중 SKILL.md가 있는 폴더만 링크"
}

repo_pptx() {
  # document-skills also installs xlsx, docx, and pdf. Link only skills/pptx.
  store_skills pptx anthropics/skills skills/pptx
  warn "pptx: document-skills 플러그인은 xlsx·docx·pdf도 설치하므로 실행하지 않음. 링크는 skills/pptx만"
}

repo_remotion_skills() {
  store_skills remotion-skills remotion-dev/skills 'skills/*'
  warn "remotion-skills: 렌더링은 프로젝트에 설치한 Remotion이 함. 직원 4명 이상 영리 조직은 회사 라이선스 필요"
}

repo_skill_creator() {
  plugin_repo skill-creator anthropics/claude-plugins-official skill-creator \
    anthropics/claude-plugins-official skill-creator@claude-plugins-official "$1" "$2"
}

repo_claude_trading_skills() {
  local pack mkt=tradermonty/claude-trading-skills
  warn "claude-trading-skills: 스킬을 80개 넘게 설치함 - Codex 등 스킬 수 한도를 확인. API 키와 Python 의존성은 수동"
  for pack in analysis screeners backtesting portfolio; do
    plugin_repo claude-trading-skills tradermonty/claude-trading-skills "trading-skills-$pack" \
      "$mkt" "trading-skills-$pack@claude-trading-skills" "$1" "$2"
    mkt=""
  done
}

repo_ffmpeg_skill() {
  # main's skills/ffmpeg-skill has no scripts/; the plugin branch holds the full folder.
  local CLONE_BRANCH=plugin
  command -v ffmpeg >/dev/null 2>&1 || warn "ffmpeg-skill: ffmpeg가 없음 - brew install ffmpeg-full 필요"
  store_skills ffmpeg-skill kajisho5/ffmpeg-skill ffmpeg-skill
}

repo_pctf_prompt() {
  store_skills pctf-prompt trhezilnuk-git/pctf-prompt skills/pctf-prompt
}

repo_agent_harness() {
  store_skills agent-harness trhezilnuk-git/agent-harness 'docs/skills/*'
}

repo_rust_anything() {
  command -v rust-anything >/dev/null 2>&1 || warn "rust-anything: CLI가 없음 - cargo install rust-anything 필요. Claude 외 툴의 MCP 등록은 수동"
  plugin_repo rust-anything erkamyaman/rust-anything rust-anything \
    erkamyaman/rust-anything rust-anything@rust-anything "$1" "$2"
}

repo_impeccable() {
  plugin_repo impeccable pbakaus/impeccable impeccable pbakaus/impeccable impeccable@impeccable "$1" "$2"
}

repo_frontend_design() {
  plugin_repo frontend-design anthropics/claude-plugins-official frontend-design anthropics/claude-plugins-official frontend-design@claude-plugins-official "$1" "$2"
}

repo_pstack() {
  plugin_repo pstack cursor/plugins pstack cursor/plugins pstack@cursor-plugins "$1" "$2"
}

repo_find_skills() {
  store_skills find-skills vercel-labs/skills skills/find-skills
}

repo_ponytail() {
  plugin_repo ponytail DietrichGebert/ponytail ponytail DietrichGebert/ponytail ponytail@ponytail "$1" "$2"
}

repo_asd_ste100_skill() {
  store_skills asd-ste100-skill danyuchn/asd-ste100-skill .:asd-ste100
}

repo_graphify() {
  local scope="$1" base="$2"
  claude_required graphify || return 0
  if ! command -v graphify >/dev/null 2>&1; then
    if [ "$UPDATE" = 1 ]; then warn "graphify: CLI가 없어 건너뜀"; return 0; fi
    run uv tool install graphifyy
    if [ "$DRY_RUN" != 1 ] && ! command -v graphify >/dev/null 2>&1; then
      warn "graphify: CLI가 PATH에 없음 - 'uv tool update-shell' 후 다시 실행"; return 0
    fi
  fi
  if [ "$UPDATE" = 1 ]; then
    run uv tool upgrade graphifyy
  elif [ "$scope" = "global" ]; then
    run_in "$base" graphify install --platform claude
  else
    run_in "$base" graphify install --project --platform claude
  fi
  emit_claude_skills_named graphify "$base" graphify
}

repo_context_mode() {
  local t others=""
  # Other tools get only the skills; their ctx_* MCP server is registered by hand.
  for t in Codex Cline Gemini Antigravity Cursor; do tool_on "$t" && others="$others $t"; done
  [ -n "$others" ] && warn "context-mode:$others 는 MCP 서버를 직접 등록해야 스킬이 동작 - manifest-setup.md의 context-mode '수동 단계' 안내 참고"
  plugin_repo context-mode mksglu/context-mode context-mode mksglu/context-mode context-mode@context-mode "$1" "$2"
}

repo_onyx() {
  command -v onyx-cli >/dev/null 2>&1 || warn "onyx: 'onyx-cli' CLI가 설치되어 있지 않음 - pip install onyx-cli 또는 uv tool install onyx-cli 필요"
  store_skills onyx onyx-dot-app/onyx 'cli/internal/embedded:onyx-cli'
}

repo_last30days_skill() {
  plugin_repo last30days-skill mvanhorn/last30days-skill last30days mvanhorn/last30days-skill last30days@last30days-skill "$1" "$2"
}

repo_claude_kit() {
  # savvy-flow needs its Claude worker agents and savvy-progress is a Claude Code
  # hooks mod, so without Claude there is nothing useful to install.
  claude_required claude-kit || return 0
  plugin_repo claude-kit johnnyvizz/claude-kit savvy-flow johnnyvizz/claude-kit savvy-flow@claude-kit "$1" "$2"
  plugin_repo claude-kit johnnyvizz/claude-kit savvy-progress "" savvy-progress@claude-kit "$1" "$2"
}

# Repos whose Claude install changes settings/proxies or needs a user decision.
repo_on_hold() {
  warn "$1: 설치 보류 - $2 (manifest-skill-origin.md 참고)"
}

# Tools (manifest-tool-origin.md) are not installed by this script yet.
repo_tool_unsupported() {
  warn "$1: 도구 설치는 아직 자동화되지 않음 - manifest-tool-origin.md의 설치 방법을 직접 실행"
}

# <repo> <scope> <base>
install_repo() {
  case "$1" in
    andrej-karpathy-skills) repo_andrej_karpathy_skills "$2" "$3" ;;
    gstack)                 repo_gstack "$2" "$3" ;;
    spec-kit)               repo_spec_kit "$2" "$3" ;;
    superpowers)            repo_superpowers "$2" "$3" ;;
    ECC)                    repo_ECC "$2" "$3" ;;
    Understand-Anything)    repo_Understand_Anything "$2" "$3" ;;
    agentmemory)            repo_agentmemory "$2" "$3" ;;
    claude-mem)             repo_claude_mem "$2" "$3" ;;
    diagram-design)         repo_diagram_design "$2" "$3" ;;
    mattpocock-skills)      repo_mattpocock_skills "$2" "$3" ;;
    archify)                repo_archify "$2" "$3" ;;
    emilkowalski-skills)    repo_emilkowalski_skills "$2" "$3" ;;
    ui-ux-pro-max-skill)    repo_ui_ux_pro_max_skill "$2" "$3" ;;
    web-design-guidelines)  repo_web_design_guidelines "$2" "$3" ;;
    taste-skill)            repo_taste_skill "$2" "$3" ;;
    hallmark)               repo_hallmark "$2" "$3" ;;
    impeccable)             repo_impeccable "$2" "$3" ;;
    frontend-design)        repo_frontend_design "$2" "$3" ;;
    pstack)                 repo_pstack "$2" "$3" ;;
    find-skills)            repo_find_skills "$2" "$3" ;;
    ponytail)               repo_ponytail "$2" "$3" ;;
    asd-ste100-skill)       repo_asd_ste100_skill "$2" "$3" ;;
    graphify)               repo_graphify "$2" "$3" ;;
    caveman)                repo_caveman "$2" "$3" ;;
    context-mode)           repo_context_mode "$2" "$3" ;;
    onyx)                   repo_onyx "$2" "$3" ;;
    last30days-skill)       repo_last30days_skill "$2" "$3" ;;
    claude-kit)             repo_claude_kit "$2" "$3" ;;
    astryx)                 repo_astryx "$2" "$3" ;;
    21st-dev)               repo_21st_dev "$2" "$3" ;;
    hairline)               repo_hairline "$2" "$3" ;;
    unslop)                 repo_unslop "$2" "$3" ;;
    univer)                 repo_univer "$2" "$3" ;;
    modern-web-guidance)    repo_modern_web_guidance "$2" "$3" ;;
    ag-ui)                  repo_ag_ui "$2" "$3" ;;
    plannotator)            repo_plannotator "$2" "$3" ;;
    chrome-devtools-mcp)    repo_chrome_devtools_mcp "$2" "$3" ;;
    claude-code-setup)      repo_claude_code_setup "$2" "$3" ;;
    openui)                 repo_openui "$2" "$3" ;;
    openworker)             repo_openworker "$2" "$3" ;;
    orca)                   repo_orca "$2" "$3" ;;
    pptx)                   repo_pptx "$2" "$3" ;;
    remotion-skills)        repo_remotion_skills "$2" "$3" ;;
    skill-creator)          repo_skill_creator "$2" "$3" ;;
    claude-trading-skills)  repo_claude_trading_skills "$2" "$3" ;;
    ffmpeg-skill)           repo_ffmpeg_skill "$2" "$3" ;;
    rust-anything)          repo_rust_anything "$2" "$3" ;;
    pctf-prompt)            repo_pctf_prompt "$2" "$3" ;;
    agent-harness)          repo_agent_harness "$2" "$3" ;;
    knowledge-work-plugins) repo_on_hold knowledge-work-plugins "설치할 직무 플러그인(11종 중) 미선택" ;;
    billion-context)        repo_on_hold billion-context "Claude 연동이 managed settings·훅·프록시를 변경함" ;;
    Continuous-Claude-v3)   repo_on_hold Continuous-Claude-v3 "대화형 마법사가 Docker DB를 띄우고 ~/.claude 전체를 백업·교체함" ;;
    claude-plugins-official|vercel-labs-skills|pr-agent|open-code-review|jev-ultrafast|openship|tester-army-e2e|rea|system-design-notes|llm-wiki|herdr|paperclip|rtk|headroom|serena|magnitude|basalt|strata|omlx|infisical|unsloth|awesome-design-md|argus|hermes-agent|claude-code-best-practice|openai-plugins|langbot|playwright|security-guidance|discord)
      repo_tool_unsupported "$1" ;;
    *) die "Unknown repo in setup file: $1" ;;
  esac
}
