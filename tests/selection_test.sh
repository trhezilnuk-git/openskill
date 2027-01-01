#!/usr/bin/env bash
# F04 scripts/selection.py: check, apply, verdict and the build-picker.py split.
# Throwaway HOME/OPENSKILL_*; the real HOME and the repo's setup files are never touched.
# Run: tests/selection_test.sh   (exit 0 = pass)
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SEL="$REPO_ROOT/scripts/selection.py"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
mkdir -p "$T/home" "$T/oh" "$T/proj" "$T/store"
export HOME="$T/home" OPENSKILL_HOME="$T/oh" OPENSKILL_STORE="$T/store"
PY="python3 -I -B"

# gen <out.json> [--tools A,B] [name=choice ...] : picker-selection.json shape, every sample item
# (미설치 unless overridden), kind/number from manifest-setup.md.
cat > "$T/gen.py" <<'PY'
import json, re, sys
out, args, sample = sys.argv[1], sys.argv[3:], sys.argv[2]
tools, over = None, {}
while args:
    a = args.pop(0)
    if a == "--tools": tools = args.pop(0).split(",")
    else: k, v = a.split("=", 1); over[k] = v
kind, sel = None, []
for line in open(sample, encoding="utf-8"):
    if line.startswith("# 스킬"): kind = "skill"
    elif line.startswith("# 도구"): kind = "tool"
    elif line.startswith("# "): kind = None
    m = re.match(r"^## (\d+)\. (.+?)\s*$", line)
    if m and kind:
        sel.append({"kind": kind, "number": int(m.group(1)), "name": m.group(2), "choice": over.get(m.group(2), "미설치")})
data = {"generated": "t", "project": "p", "selections": sel}
if tools is not None: data["tools"] = tools
json.dump(data, open(out, "w", encoding="utf-8"), ensure_ascii=False)
PY
gen() { local o="$1"; shift; $PY "$T/gen.py" "$o" "$REPO_ROOT/manifest-setup.md" "$@"; }
sel() { $PY "$SEL" "$@"; }
# run <cmd...> : sets rc, out (stdout+stderr) without tripping set -e
run() { set +e; out="$("$@" 2>&1)"; rc=$?; set -e; }

# --- check: pass -------------------------------------------------------------
gen "$T/ok.json"
run sel check "$T/ok.json" --tools Codex
[ "$rc" = 0 ] || fail "check ok: rc=$rc $out"
[ "$out" = "OK 82 items (스킬 52, 도구 30), tools=Codex" ] || fail "check ok stdout: $out"
gen "$T/ok-tools.json" --tools Claude,Cursor superpowers=전역 playwright=설치 gstack=전역 graphify=전역 spec-kit=지역
run sel check "$T/ok-tools.json"
[ "$rc" = 0 ] && [[ "$out" == *"tools=Claude,Cursor" ]] || fail "check JSON tools: rc=$rc $out"

# --- check --list: one name<TAB>choice line per item after the OK line -----------------
run sel check "$T/ok-tools.json" --list
[ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 83 ] || fail "check --list: rc=$rc $out"
[[ "$out" == *$'\nsuperpowers\t전역\n'* ]] && [[ "$out" == *$'\nspec-kit\t지역\n'* ]] || fail "check --list lines: $out"

# --- item: only the named blocks of the sample; an unknown name prints none ------------
run sel item agentmemory playwright
[ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | grep -c '^## ')" = 2 ] || fail "item: rc=$rc $out"
want_i="$(awk '/^#/{p=($0 ~ /^## [0-9]+\. agentmemory$/)} p' "$REPO_ROOT/manifest-setup.md" | grep '^>')"
[ -n "$want_i" ] && [[ "$out" == *"$want_i"* ]] && [[ "$out" == *"**설치 방법**"* ]] || fail "item body: $out"
run sel item agentmemory nope
[ "$rc" = 1 ] && [ "$out" = "ERROR: 샘플에 없는 항목: nope" ] || fail "item unknown: rc=$rc $out"

# --- check: AC19 a missing item fails -------------------------------------------
$PY - "$T/ok.json" "$T/missing.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
d["selections"] = [s for s in d["selections"] if s["name"] != "hallmark"]
json.dump(d, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False)
PY
run sel check "$T/missing.json" --tools Codex
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: 빠진 항목: hallmark"* ]] || fail "AC19 missing: rc=$rc $out"

# --- check: every bad input is listed at once -------------------------------------
FIRST="$(sed -n 's/^## 1\. //p' "$REPO_ROOT/manifest-setup.md" | head -1)"
$PY - "$T/ok.json" "$T/bad.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
s = d["selections"]
s.append({"name": "nope", "choice": "미설치"})                       # not in sample
s.append(dict(s[0]))                                                  # duplicate
for e in s:
    if e["name"] == "caveman": e["number"] = 999                      # wrong number
    if e["name"] == "billion-context": e["choice"] = "전역"           # held
    if e["name"] == "gstack": e["choice"] = "지역"                    # scope
    if e["name"] == "graphify": e["choice"] = "전역"                  # Claude only, Claude not chosen
    if e["name"] == "playwright": e["choice"] = "지역"                # tool takes 미설치/설치
json.dump(d, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False)
PY
run sel check "$T/bad.json" --tools Codex,Foo
[ "$rc" = 1 ] || fail "bad: rc=$rc"
for s in "ERROR: 샘플에 없는 항목: nope" "ERROR: 중복 항목: $FIRST" \
         "ERROR: 번호·종류가 샘플과 다름: caveman" "ERROR: 허용되지 않은 값: billion-context=전역 (허용: 미설치)" \
         "ERROR: 허용되지 않은 값: gstack=지역 (허용: 미설치)" "ERROR: 허용되지 않은 값: graphify=전역 (허용: 미설치)" \
         "ERROR: 허용되지 않은 값: playwright=지역 (허용: 미설치, 설치)" "ERROR: 알 수 없는 AI 툴: Foo"; do
  [[ "$out" == *"$s"* ]] || fail "bad: missing '$s' in: $out"
done
run sel check "$T/bad.json" --tools Claude
[[ "$out" != *"graphify=전역"* ]] || fail "graphify=전역 must pass when Claude is chosen"
[[ "$out" == *"ERROR: 허용되지 않은 값: gstack=지역 (허용: 미설치, 전역)"* ]] || fail "gstack scope with Claude: $out"

# --- check: tool resolution order --tools > JSON tools > global setup file -----------
gen "$T/jt.json" --tools Gemini
run sel check "$T/jt.json" --tools Cline
[[ "$out" == *"tools=Cline" ]] || fail "--tools should win: $out"
run sel check "$T/jt.json"
[[ "$out" == *"tools=Gemini" ]] || fail "JSON tools: $out"
run sel check "$T/ok.json"
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: AI 툴을 하나 이상 골라야 함"* ]] || fail "no tools anywhere: rc=$rc $out"
cp "$REPO_ROOT/manifest-setup.md" "$T/oh/manifest-setup.local.md"
sed -i '' 's/^- \[ \] Cursor$/- [ x] Cursor/' "$T/oh/manifest-setup.local.md"
run sel check "$T/ok.json"
[ "$rc" = 0 ] && [[ "$out" == *"tools=Cursor" ]] || fail "global setup tools: rc=$rc $out"
rm "$T/oh/manifest-setup.local.md"

# --- check: file and argument errors --------------------------------------------------
printf '%s' '[1]' > "$T/arr.json"; printf '%s' '{"selections": 3}' > "$T/ns.json"; printf '%s' '{oops' > "$T/broken.json"
run sel check "$T/arr.json" --tools Codex;    [ "$rc" = 1 ] && [[ "$out" == *"ERROR: JSON을 읽을 수 없음: $T/arr.json"* ]] || fail "array json: rc=$rc $out"
run sel check "$T/broken.json" --tools Codex; [ "$rc" = 1 ] && [[ "$out" == *"ERROR: JSON을 읽을 수 없음: $T/broken.json"* ]] || fail "broken json: rc=$rc $out"
run sel check "$T/ns.json" --tools Codex;     [ "$rc" = 1 ] && [[ "$out" == *"ERROR: selections가 목록이 아님"* ]] || fail "selections: rc=$rc $out"
run sel check "$T/none.json";                 [ "$rc" = 2 ] || fail "missing file should exit 2: rc=$rc $out"
run sel check;                                [ "$rc" = 2 ] || fail "no file arg should exit 2: rc=$rc"
run sel;                                      [ "$rc" = 2 ] || fail "no command should exit 2: rc=$rc"

# --- check does not write ------------------------------------------------------------------
[ -z "$(find "$T/oh" "$T/proj" -mindepth 1)" ] || fail "check wrote files"

# --- apply: writes two files from the sample, byte for byte reproducible ----------------------
gen "$T/pick.json" --tools Codex,Gemini superpowers=전역 hallmark=전역 playwright=설치 ponytail=지역 caveman=지역
run sel apply "$T/pick.json" --project "$T/proj"
[ "$rc" = 0 ] || fail "apply: rc=$rc $out"
[[ "$out" == *"wrote $T/oh/manifest-setup.local.md (new)"* ]] || fail "apply global line: $out"
[[ "$out" == *"wrote $T/proj/manifest-setup.local.md (new)"* ]] || fail "apply project line: $out"
G="$T/oh/manifest-setup.local.md"; P="$T/proj/manifest-setup.local.md"
d="$(diff "$REPO_ROOT/manifest-setup.md" "$G" | grep '^[<>]' | grep -vc '^[<>] - \[' || true)"
[ "$d" = 0 ] || fail "global file differs from sample outside check lines ($d)"
d="$(diff "$REPO_ROOT/manifest-setup.md" "$P" | grep '^[<>]' | grep -vc '^[<>] - \[' || true)"
[ "$d" = 0 ] || fail "project file differs from sample outside check lines ($d)"
before="$(shasum "$G" "$P" | cut -d' ' -f1 | tr '\n' ' ')"
run sel apply "$T/pick.json" --project "$T/proj"
[[ "$out" == *"wrote $G (backup: $G.bak)"* && "$out" == *"wrote $P (backup: $P.bak)"* ]] || fail "second apply lines: $out"
[ "$before" = "$(shasum "$G" "$P" | cut -d' ' -f1 | tr '\n' ' ')" ] || fail "same input, different bytes"
cmp -s "$G" "$G.bak" && cmp -s "$P" "$P.bak" || fail ".bak is not the previous content"

# install.sh reads the written files the way the picker meant: AC-P1/AC18 end to end
run /bin/bash "$REPO_ROOT/install.sh" --dry-run --project "$T/proj"
[ "$rc" = 0 ] || fail "install.sh --dry-run on apply output: rc=$rc $(printf '%s\n' "$out" | tail -n 3)"
for s in "Link tools: Codex Gemini" "== superpowers (global:" "== hallmark (global:" "== playwright (tool:" \
         "== ponytail (local:" "== caveman (local:" "Processed 5/5 entries."; do
  [[ "$out" == *"$s"* ]] || fail "dry-run missing '$s'"
done
[ "$(grep -c '^- \[x\] Claude' "$G")" = 0 ] && [ "$(grep -c '^- \[x\] Codex' "$G")" = 1 ] || fail "AI tool boxes in global file"
[ "$(sed -n '/^# AI 툴 선택/,/^# 스킬/p' "$P" | grep -c '^- \[x\]')" = 0 ] || fail "project file has AI tool checks"

# AC18: the three readings agree on [ x] / [x ] / [X]
cp "$REPO_ROOT/manifest-setup.md" "$T/oh/manifest-setup.local.md"; rm -f "$P"
mark() { awk -v n="$1" -v b="$2" '
  /^## [0-9]+\. / { cur = $0; sub(/^## [0-9]+\. /, "", cur) }
  cur == n && /^- \[.\] 미설치/ { sub(/^- \[.\]/, "- [ ]") }
  cur == n && /^- \[.\] 전역/ { sub(/^- \[.\]/, b) } { print }' "$T/oh/manifest-setup.local.md" > "$T/g.tmp"; mv "$T/g.tmp" "$T/oh/manifest-setup.local.md"; }
sed -i '' 's/^- \[ \] Codex$/- [x] Codex/' "$T/oh/manifest-setup.local.md"
for pair in "superpowers:- [ x]" "hallmark:- [x ]" "caveman:- [X]"; do mark "${pair%%:*}" "${pair#*:}"; done
run /bin/bash "$REPO_ROOT/install.sh" --dry-run --project "$T/proj"
[ "$rc" = 0 ] || fail "AC18 install.sh: rc=$rc $(printf '%s\n' "$out" | tail -n 4)"
want="caveman hallmark superpowers"
got_sh="$(printf '%s\n' "$out" | sed -n 's/^== \(.*\) (global:.*/\1/p' | sort | tr '\n' ' ' | sed 's/ $//')"
got_py="$($PY - "$REPO_ROOT" "$T/oh/manifest-setup.local.md" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("selection", sys.argv[1] + "/scripts/selection.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
c = m.checks_of(open(sys.argv[2], encoding="utf-8").read())
print(" ".join(sorted(n for n, v in c.items() if "전역" in v)))
PY
)"
[ "$got_sh" = "$want" ] && [ "$got_py" = "$want" ] || fail "AC18 install.sh='$got_sh' selection.py='$got_py' want='$want'"
run env OPENSKILL_PROJECT="$T/proj" $PY - "$REPO_ROOT" <<'PY'
import importlib.util, os, pathlib, sys
spec = importlib.util.spec_from_file_location("bp", sys.argv[1] + "/scripts/build-picker.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
p = m.build_payload(pathlib.Path(os.environ["OPENSKILL_HOME"]), pathlib.Path(os.environ["OPENSKILL_PROJECT"]))
print(" ".join(sorted(i["name"] for i in p["items"] if i["current"] == "전역")))
PY
[ "$out" = "$want" ] || fail "AC18 build-picker current='$out' want='$want'"

# --- apply: project file rules ------------------------------------------------------------------
mkdir -p "$T/proj2"; rm -f "$T/oh/manifest-setup.local.md"*
gen "$T/noloc.json" --tools Codex superpowers=전역
run sel apply "$T/noloc.json" --project "$T/proj2"
[ "$rc" = 0 ] && [[ "$out" == *"skip $T/proj2/manifest-setup.local.md (지역 없음)"* ]] || fail "skip project: rc=$rc $out"
[ ! -e "$T/proj2/manifest-setup.local.md" ] || fail "project file created without 지역"
sel apply "$T/pick.json" --project "$T/proj2" >/dev/null 2>&1
run sel apply "$T/noloc.json" --project "$T/proj2"
[[ "$out" == *"wrote $T/proj2/manifest-setup.local.md (backup:"* ]] || fail "existing project file not rewritten: $out"
[ "$(grep -c '^- \[x\] 지역' "$T/proj2/manifest-setup.local.md")" = 0 ] || fail "old 지역 checks survived"

# --- apply: refuses (nothing written) --------------------------------------------------------------
rm -rf "$T/oh" "$T/proj3"; mkdir -p "$T/proj3"
run sel apply "$T/bad.json" --tools Codex --project "$T/proj3"
[ "$rc" = 1 ] && [ ! -e "$T/oh" ] || fail "invalid selection wrote files: rc=$rc"
run sel apply "$T/pick.json" --project "$REPO_ROOT"
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: 저장소 폴더에는 설치하지 않는다: 프로젝트 폴더에서 실행한다"* ]] || fail "repo as project: rc=$rc $out"
run sel apply "$T/pick.json" --project "$REPO_ROOT/docs"
[ "$rc" = 1 ] && [[ "$out" == *"저장소 폴더에는 설치하지 않는다"* ]] || fail "repo subfolder as project: rc=$rc $out"
run sel apply "$T/pick.json" --project "$T/nope"
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: project directory does not exist: $T/nope"* ]] || fail "missing project: rc=$rc $out"
run sel apply "$T/none.json" --project "$T/proj3";  [ "$rc" = 2 ] || fail "apply missing file should exit 2: rc=$rc"
[ ! -e "$T/oh" ] || fail "refused apply created OPENSKILL_HOME"

# --- M2: symlinked or non-regular setup files and .bak are never followed ---------------------------
guard() { # <label> <name shown> <make-cmd...> : make the bad path, apply must stop with rc 1 and write nothing
  local label="$1" name="$2"; shift 2
  rm -rf "$T/oh" "$T/proj4"; mkdir -p "$T/oh" "$T/proj4"; echo "victim" > "$T/victim"
  "$@"
  run sel apply "$T/pick.json" --project "$T/proj4"
  [ "$rc" = 1 ] || fail "M2 $label: rc=$rc $out"
  [[ "$out" == *"ERROR: 설정 파일이 일반 파일이 아님: $name"* ]] || fail "M2 $label message: $out"
  [ "$(cat "$T/victim")" = "victim" ] || fail "M2 $label: link target changed"
  [ -z "$(find "$T/oh" "$T/proj4" -mindepth 1 ! -name 'manifest-setup*')" ] || fail "M2 $label: stray files"
  for f in "$T/oh/manifest-setup.local.md" "$T/proj4/manifest-setup.local.md"; do
    [ ! -f "$f" ] || [ -L "$f" ] || fail "M2 $label: regular file written: $f"
  done
}
guard "global symlink to nothing" manifest-setup.local.md ln -s "$T/nope" "$T/oh/manifest-setup.local.md"
guard "global symlink to dir" manifest-setup.local.md bash -c 'mkdir "$1/adir"; ln -s "$1/adir" "$2/manifest-setup.local.md"' _ "$T" "$T/oh"
guard "global symlink to fifo" manifest-setup.local.md bash -c 'mkfifo "$1/afifo"; ln -s "$1/afifo" "$2/manifest-setup.local.md"' _ "$T" "$T/oh"
if [ "$(stat -f %u /etc/hosts 2>/dev/null || stat -c %u /etc/hosts)" != "$(id -u)" ]; then
  guard "global symlink to another user's file" manifest-setup.local.md ln -s /etc/hosts "$T/oh/manifest-setup.local.md"
fi
guard "global .bak symlink" manifest-setup.local.md.bak ln -s "$T/victim" "$T/oh/manifest-setup.local.md.bak"
guard "global .bak dir" manifest-setup.local.md.bak mkdir "$T/oh/manifest-setup.local.md.bak"
guard "global .bak fifo" manifest-setup.local.md.bak mkfifo "$T/oh/manifest-setup.local.md.bak"
guard "project symlink" manifest-setup.local.md ln -s "$T/victim" "$T/proj4/manifest-setup.local.md"
guard "project .bak symlink" manifest-setup.local.md.bak ln -s "$T/victim" "$T/proj4/manifest-setup.local.md.bak"

# --- the global setup file may be a symlink to a regular file of ours: written through, link kept ----------
rm -rf "$T/oh" "$T/proj5" "$T/cfg"; mkdir -p "$T/oh" "$T/proj5" "$T/cfg"
printf 'seed\n' > "$T/cfg/setup.md"; chmod 640 "$T/cfg/setup.md"
ln -s "$T/cfg/setup.md" "$T/oh/manifest-setup.local.md"
run sel apply "$T/pick.json" --project "$T/proj5"
[ "$rc" = 0 ] || fail "global symlink: apply rc=$rc $out"
[ -L "$T/oh/manifest-setup.local.md" ] && [ "$(readlink "$T/oh/manifest-setup.local.md")" = "$T/cfg/setup.md" ] || fail "global symlink was replaced"
grep -q '^# AI 툴' "$T/cfg/setup.md" || fail "global symlink: target not written"
[ "$(cat "$T/oh/manifest-setup.local.md.bak")" = seed ] && [ ! -L "$T/oh/manifest-setup.local.md.bak" ] || fail "global symlink: .bak is not a plain copy beside the link"
[ "$(ls -A "$T/cfg")" = setup.md ] || fail "global symlink: stray file in the target folder: $(ls -A "$T/cfg")"
[ "$(stat -f %Lp "$T/cfg/setup.md" 2>/dev/null || stat -c %a "$T/cfg/setup.md")" = 640 ] || fail "global symlink: target mode changed"
[[ "$out" != *"$T/cfg"* ]] || fail "global symlink: output names the target: $out"
run sel apply "$T/pick.json" --project "$T/proj5"; [ "$rc" = 0 ] && [ -L "$T/oh/manifest-setup.local.md" ] || fail "global symlink: second apply rc=$rc $out"
# chained links resolve to the final file; the rule is one function
ln -s "$T/cfg/setup.md" "$T/cfg/hop"; rm "$T/oh/manifest-setup.local.md"; ln -s "$T/cfg/hop" "$T/oh/manifest-setup.local.md"
run sel apply "$T/pick.json" --project "$T/proj5"; [ "$rc" = 0 ] && [ -L "$T/cfg/hop" ] && [ -L "$T/oh/manifest-setup.local.md" ] || fail "global symlink chain: rc=$rc $out"
# the checked target is the written target: a link that changes before the swap writes nothing
run $PY - "$SEL" "$T/cfg" <<'PY'
import importlib.util, os, sys
spec = importlib.util.spec_from_file_location("selection", sys.argv[1]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
target = os.path.join(sys.argv[2], "setup.md"); before = open(target, "rb").read(); names = sorted(os.listdir(sys.argv[2]))
try:
    m.replace_with(target, b"changed", verify=lambda: False)
except m.NotRegular:
    pass
else:
    raise SystemExit("replace_with ignored verify")
assert open(target, "rb").read() == before and sorted(os.listdir(sys.argv[2])) == names, "left something behind"
# the rule itself: a link to a regular own file is accepted only as the global setup file of OPENSKILL_HOME
os.environ["OPENSKILL_HOME"] = os.path.join(sys.argv[2], "h"); os.makedirs(os.environ["OPENSKILL_HOME"], exist_ok=True)
for where in ("h", "p"):
    os.makedirs(os.path.join(sys.argv[2], where), exist_ok=True)
    link = os.path.join(sys.argv[2], where, "manifest-setup.local.md")
    if not os.path.lexists(link): os.symlink(target, link)
assert m.setup_file(os.path.join(sys.argv[2], "h", "manifest-setup.local.md")) == os.path.realpath(target)
try:
    m.setup_file(os.path.join(sys.argv[2], "p", "manifest-setup.local.md"))
except m.NotRegular:
    pass
else:
    raise SystemExit("a symlink outside OPENSKILL_HOME was accepted")
print("ok")
PY
[ "$rc" = 0 ] && [ "$out" = ok ] || fail "verify guard: rc=$rc $out"

# --- verdict: stop conditions and warnings from a log (AC4) --------------------------------------------
cat > "$T/log.txt" <<'LOG'
Global setup: /x
== hallmark (global: /h)
  linked 0 source(s) (global: /h)
  linked 12 source(s) (global: /h)
WARN: CONFLICT (linked by another source): /h/.agents/skills/handoff
WARN: CONFLICT (linked by another source): /h/.agents/skills/brand-new-name
WARN: SKIP (not a symlink): /h/.agents/skills/real
WARN: x: 체크된 옵션이 없어 미설치로 처리함
WARN: STALE (old not selected for global): /h/.agents/skills/old
WARN: BROKEN: /h/.agents/skills/dead (old)
Broken links: 0 / Conflicts: 1
Broken links: 2 / Conflicts: 0
ERROR: 다른 설치가 실행 중 (pid 7)
LOG
run sel verdict "$T/log.txt"
[ "$rc" = 1 ] || fail "verdict rc=$rc (stop lines exist)"
want_v="$(printf '%s\n' \
  "stop	  linked 0 source(s) (global: /h)" \
  "warn	WARN: CONFLICT (linked by another source): /h/.agents/skills/handoff" \
  "stop	WARN: CONFLICT (linked by another source): /h/.agents/skills/brand-new-name" \
  "warn	WARN: SKIP (not a symlink): /h/.agents/skills/real" \
  "warn	WARN: x: 체크된 옵션이 없어 미설치로 처리함" \
  "stop	WARN: STALE (old not selected for global): /h/.agents/skills/old" \
  "stop	WARN: BROKEN: /h/.agents/skills/dead (old)" \
  "stop	Broken links: 2 / Conflicts: 0" \
  "stop	ERROR: 다른 설치가 실행 중 (pid 7)")"
[ "$out" = "$want_v" ] || fail "verdict lines differ:
$(diff <(printf '%s\n' "$want_v") <(printf '%s\n' "$out") || true)"
printf '%s\n' 'WARN: SKIP (not a symlink): /a' 'plain line' 'Broken links: 0 / Conflicts: 0' > "$T/log2.txt"
run sel verdict "$T/log2.txt"
[ "$rc" = 0 ] && [ "$out" = "warn	WARN: SKIP (not a symlink): /a" ] || fail "verdict warn only: rc=$rc $out"
run sel verdict "$T/none.log"; [ "$rc" = 2 ] || fail "verdict missing file should exit 2: rc=$rc"

# --- build-picker.py: parsing lives in selection.py only; payload is built without HOME ----------------
for def in "def checks_of" "def sections" "def allowed" "def status_for" "def conflicts_of" "^CHECKED = " "^HOLD = " "^SCOPE = " "^CLAUDE_ONLY = "; do
  ! grep -qE -- "$def" "$REPO_ROOT/scripts/build-picker.py" || fail "build-picker.py still defines: $def"
done
run $PY - "$REPO_ROOT" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("bp", sys.argv[1] + "/scripts/build-picker.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
p = m.build_payload(None, None, claude_selected=True)
assert p["server"] is None and p["claudeSelected"] is True, p.keys()
assert len(p["items"]) == 82
assert {i["current"] for i in p["items"]} <= {"미설치", "선택 불가"}
only = {i["name"] for i in p["items"] if i["claudeOnly"]}
assert only == {"gstack", "spec-kit", "graphify", "claude-kit"}, only
q = m.build_payload(None, None)
assert q["claudeSelected"] is False
assert {i["name"] for i in q["items"] if i["current"] == "선택 불가"} >= only | {"billion-context"}
print("ok")
PY
[ "$rc" = 0 ] && [ "$out" = "ok" ] || fail "build_payload: rc=$rc $out"

echo "PASS selection check apply verdict item build_payload"
