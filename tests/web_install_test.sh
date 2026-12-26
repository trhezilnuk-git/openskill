#!/usr/bin/env bash
# F09 web install server (scripts/serve-picker.py): HTTP contract, security checks, plan/install flow,
# shutdown. Throwaway HOME/OPENSKILL_*; fake codex/claude on a private PATH; fake clones in
# OPENSKILL_STORE, so nothing touches the network or the real HOME.
# Run: tests/web_install_test.sh   (exit 0 = pass)
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
PIDS=""
cleanup() {
  local p
  for p in $PIDS; do kill -9 "$p" 2>/dev/null || true; done
  [ ! -s "$T/hang.pid" ] || kill "$(cat "$T/hang.pid")" 2>/dev/null || true
  [ ! -s "$T/sleeper.pid" ] || kill "$(cat "$T/sleeper.pid")" 2>/dev/null || true
  [ ! -s "$T/sleeper2.pid" ] || kill "$(cat "$T/sleeper2.pid")" 2>/dev/null || true
  [ ! -s "$T/slow.pid" ] || kill "$(cat "$T/slow.pid")" 2>/dev/null || true
  pkill -f "$T/repo/install.sh" 2>/dev/null || true
  rm -rf "$T"
}
trap cleanup EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "SKIP web_install: curl not found"; exit 0; }

PYBIN="$(command -v python3)"
SEL="$REPO_ROOT/scripts/selection.py"
PY="$PYBIN -I -B"
mkdir -p "$T/bin" "$T/pybin" "$T/home" "$T/os" "$T/store" "$T/projx9q"
ln -s "$PYBIN" "$T/pybin/python3"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$T/bin/codex"
printf '%s\n' '#!/bin/sh' "if [ -e \"$T/hang\" ]; then echo \$\$ > \"$T/hang.pid\"; exec sleep 300; fi" 'exit 0' > "$T/bin/claude"
printf '%s\n' '#!/bin/sh' "if [ -e \"$T/slowdry\" ]; then echo \$\$ > \"$T/slow.pid\"; exec sleep 300; fi" 'exec /usr/bin/grep "$@"' > "$T/bin/grep"
chmod +x "$T/bin/codex" "$T/bin/claude" "$T/bin/grep"
# repo copy: reports/ and the server's files stay inside the temp folder
mkdir "$T/repo"
(cd "$REPO_ROOT" && tar --exclude=./.git --exclude=./reports --exclude=./works --exclude=./.harness -cf - .) | (cd "$T/repo" && tar -xf -)
# fake clones: hallmark has one skill, asd-ste100-skill is empty (linked 0), the rest only need to exist
mkdir -p "$T/store/hallmark/skills/hallmark" "$T/store/asd-ste100-skill" "$T/store/superpowers" "$T/store/ponytail" "$T/store/caveman"
printf '%s\n' '---' 'name: hallmark' '---' 'body' > "$T/store/hallmark/skills/hallmark/SKILL.md"
ENVA=(HOME="$T/home" OPENSKILL_HOME="$T/os" OPENSKILL_STORE="$T/store" PATH="$T/bin:$T/pybin:/usr/bin:/bin")

cat > "$T/gen.py" <<'PY'
import json, re, sys
sample, args = sys.argv[1], sys.argv[2:]
tools, over, drop, dup = None, {}, None, False
while args:
    a = args.pop(0)
    if a == "--tools": tools = args.pop(0).split(",")
    elif a == "--drop": drop = args.pop(0)
    elif a == "--dup": dup = True
    else: k, v = a.split("=", 1); over[k] = v
kind, sel = None, []
for line in open(sample, encoding="utf-8"):
    if line.startswith("# 스킬"): kind = "skill"
    elif line.startswith("# 도구"): kind = "tool"
    elif line.startswith("# "): kind = None
    m = re.match(r"^## (\d+)\. (.+?)\s*$", line)
    if m and kind and m.group(2) != drop:
        sel.append({"kind": kind, "number": int(m.group(1)), "name": m.group(2), "choice": over.get(m.group(2), "미설치")})
if dup: sel.append(dict(sel[0]))
data = {"selections": sel}
if tools is not None: data["tools"] = tools
print(json.dumps(data, ensure_ascii=False))
PY
gen() { $PY "$T/gen.py" "$REPO_ROOT/manifest-setup.md" "$@"; }
J() { $PY -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$T/body" "$1"; }
keys() { $PY -c 'import json,sys; print(",".join(sorted(json.load(open(sys.argv[1])))))' "$T/body"; }
free_port() { $PY -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'; }
port_free() { ! lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1; }
mode_of() { stat -f %Lp "$1" 2>/dev/null || stat -c %a "$1"; }

# raw <curl args...> : sets CODE, body in $T/body
raw() { CODE="$(curl -s -o "$T/body" -w '%{http_code}' "$@" || true)"; }
# req <METHOD> <path> [json] : with the token
req() {
  local d="${3:-}"
  if [ -n "$d" ]; then raw -X "$1" -H "X-Token: $TOK" -H 'Content-Type: application/json' --data-binary "$d" "http://127.0.0.1:$PORT$2"
  else raw -X "$1" -H "X-Token: $TOK" "http://127.0.0.1:$PORT$2"; fi
}
# start_server <name> [args...] : sets SP PORT OPEN TOK
start_server() {
  local name="$1" i=0; shift
  env "${ENVA[@]}" "$PYBIN" "$T/repo/scripts/serve-picker.py" --project "${PROJ:-$T/projx9q}" "$@" > "$T/$name.out" 2> "$T/$name.err" &
  SP=$!; PIDS="$PIDS $SP"
  while [ ! -s "$T/$name.out" ]; do
    i=$((i + 1)); [ "$i" -lt 100 ] || fail "$name: no start line: $(cat "$T/$name.err")"
    kill -0 "$SP" 2>/dev/null || fail "$name: exited: $(cat "$T/$name.err")"
    sleep 0.1
  done
  PORT="$(sed -n 's#^http://127\.0\.0\.1:\([0-9]*\)/ .*#\1#p' "$T/$name.out" | head -n 1)"
  OPEN="$(sed -n 's#.* open: \(.*\)$#\1#p' "$T/$name.out" | head -n 1)"; OPEN="${OPEN/#\~/$T/home}"
  [ -n "$PORT" ] && [ -f "$OPEN" ] || fail "$name: start line: $(cat "$T/$name.out")"
  TOK="$($PY -c 'import re,sys; print(re.search(r"#t=([A-Za-z0-9_-]+)", open(sys.argv[1]).read()).group(1))' "$OPEN")"
}
wait_job() { # <id> : until state != running
  local i=0
  while :; do
    req GET "/api/job?id=$1"; [ "$CODE" = 200 ] || fail "job poll: $CODE $(cat "$T/body")"
    [ "$(J 'd["state"]')" != running ] && break
    i=$((i + 1)); [ "$i" -lt 300 ] || fail "job still running after 60s"
    sleep 0.2
  done
}
same_files() { cmp -s "$1" "$2"; }
sums() { shasum "$G" "$PF" 2>/dev/null || true; }

# ---- start failures (AC17 and the 2.1 checks) -----------------------------------------------------------
set +e
out="$(env "${ENVA[@]}" "$PYBIN" "$T/repo/scripts/serve-picker.py" --port 0 --project "$T/repo" 2>&1)"; rc=$?
[ "$rc" != 0 ] && [[ "$out" == *"저장소 폴더"* ]] || fail "AC17: rc=$rc $out"
out="$(env "${ENVA[@]}" "$PYBIN" "$T/repo/scripts/serve-picker.py" --port 0 --project "$T/repo/docs" 2>&1)"; rc=$?
[ "$rc" != 0 ] || fail "AC17: repo subfolder accepted"
out="$(env "${ENVA[@]}" "$PYBIN" "$T/repo/scripts/serve-picker.py" --port 0 --project "$T/nope" 2>&1)"; rc=$?
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: project directory does not exist: $T/nope"* ]] || fail "missing project: rc=$rc $out"
out="$(env "${ENVA[@]}" "$PYBIN" "$T/repo/scripts/serve-picker.py" --port x --project "$T/projx9q" 2>&1)"; rc=$?
[ "$rc" = 2 ] || fail "argparse error should exit 2: rc=$rc"
P="$(free_port)"; $PY -c 'import socket,sys,time; s=socket.socket(); s.bind(("127.0.0.1",int(sys.argv[1]))); s.listen(1); time.sleep(30)' "$P" & LP=$!; PIDS="$PIDS $LP"; sleep 0.5
out="$(env "${ENVA[@]}" "$PYBIN" "$T/repo/scripts/serve-picker.py" --port "$P" --project "$T/projx9q" 2>&1)"; rc=$?
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: 포트를 열 수 없음: $P ("* ]] || fail "port busy: rc=$rc $out"
kill "$LP" 2>/dev/null; wait "$LP" 2>/dev/null
P="$(free_port)"; mkdir "$T/os/open-$P.html"
out="$(env "${ENVA[@]}" "$PYBIN" "$T/repo/scripts/serve-picker.py" --port "$P" --project "$T/projx9q" 2>&1)"; rc=$?
[ "$rc" = 1 ] && [[ "$out" == *"ERROR: 열기 파일을 쓸 수 없음: "* ]] || fail "open file dir: rc=$rc $out"
rmdir "$T/os/open-$P.html"; port_free "$P" || fail "port left open after open-file error"
set -e

# ---- a setup made by the terminal path: hallmark=전역 (M1 needs a non-default setup) -----------------------
gen --tools Codex hallmark=전역 > "$T/a.json"
env "${ENVA[@]}" $PY "$SEL" apply "$T/a.json" --project "$T/projx9q" >/dev/null || fail "initial apply"
G="$T/os/manifest-setup.local.md"; REC="$T/os/$($PY -c 'import hashlib,sys; print("pending-plan-%s.json" % hashlib.sha256(sys.argv[1].encode()).hexdigest()[:16])' "$T/projx9q")"; PF="$T/projx9q/manifest-setup.local.md"
picker_sum="$(shasum "$T/repo/picker.html")"

P="$(free_port)"; echo OLD > "$T/victim"
ln -s "$T/victim" "$T/os/open-$P.html"
start_server s1 --port "$P"
[ "$PORT" = "$P" ] || fail "port: $PORT != $P"

# ---- N1: the token only lives in the 0600 open file --------------------------------------------------------
[ "$(cat "$T/victim")" = OLD ] || fail "N1: open file symlink was followed"
[ ! -L "$OPEN" ] && [ -f "$OPEN" ] && [ "$(mode_of "$OPEN")" = 600 ] || fail "N1: open file mode/type: $(mode_of "$OPEN")"
grep -q 'http-equiv="refresh"' "$OPEN" && grep -q 'name="referrer" content="no-referrer"' "$OPEN" || fail "N1: open file content"
[[ "$(cat "$T/s1.out")" != *"#t="* && "$(cat "$T/s1.out")" != *"$TOK"* && "$(cat "$T/s1.err")" != *"$TOK"* ]] || fail "N1: token in stdout/stderr"
[ "$(wc -l < "$T/s1.out" | tr -d ' ')" = 1 ] || fail "N1: start line count"
[[ "$(cat "$T/s1.out")" == "http://127.0.0.1:$PORT/ (project: projx9q) open: "* ]] || fail "start line: $(cat "$T/s1.out")"
ps -axo args | grep -F 'serve-picker.py' | grep -v grep > "$T/ps.txt" || true
[ -s "$T/ps.txt" ] && ! grep -qF -e '#t=' -e "$TOK" "$T/ps.txt" || fail "N1: ps shows the token"

# ---- M1/M3/AC16: the page without a token ---------------------------------------------------------------------
raw -D "$T/h1" "http://127.0.0.1:$PORT/"
[ "$CODE" = 200 ] || fail "GET /: $CODE"
cp "$T/body" "$T/page1"
raw -D "$T/h2" "http://127.0.0.1:$PORT/"
$PY - "$T/page1" "$T/body" "$T/h1" "$T/h2" "$TOK" "$HOME" <<'PY' || fail "page checks (M1 M3 AC16)"
import json, re, sys
p1, p2 = open(sys.argv[1], encoding="utf-8").read(), open(sys.argv[2], encoding="utf-8").read()
h1, h2 = open(sys.argv[3]).read(), open(sys.argv[4]).read()
tok, home = sys.argv[5], sys.argv[6]
for p in (p1, p2):
    assert tok not in p, "token in page"
    assert "projx9q" not in p, "project name in page"
    assert home not in p, "real HOME in page"
    data = json.loads(re.search(r'<script id="data" type="application/json">(.*?)</script>', p, re.S).group(1))
    assert data["server"] is True, data.get("server")
    assert {i["current"] for i in data["items"]} <= {"미설치", "선택 불가"}, "checks in page"
    assert any(i.get("claudeOnly") for i in data["items"])
def csp(h):
    m = re.search(r"(?im)^content-security-policy: (.*)$", h); assert m, "no CSP"
    return re.search(r"script-src 'nonce-([^']+)'", m.group(1)).group(1), m.group(1)
n1, c1 = csp(h1); n2, c2 = csp(h2)
assert n1 != n2, "nonce repeats"
assert "frame-ancestors 'none'" in c1 and "connect-src 'self'" in c1 and "default-src 'none'" in c1
assert len(re.findall(r'<script[^>]*nonce="%s"' % re.escape(n1), p1)) >= 1, "script nonce != header nonce"
for h in (h1, h2):
    for k in ("cache-control: no-store", "x-frame-options: deny", "x-content-type-options: nosniff", "referrer-policy: no-referrer"):
        assert k in h.lower(), k
PY
grep -q 'e.offline || e.status >= 500' "$T/page1" || fail "poll() should keep polling on 5xx"
[ "$picker_sum" = "$(shasum "$T/repo/picker.html")" ] || fail "AC16: picker.html changed"

# ---- AC9 AC10 AC11 AC15 L2 ---------------------------------------------------------------------------------------
for p in / /api/state; do
  raw -H 'Host: evil.example' -H "X-Token: $TOK" "http://127.0.0.1:$PORT$p"; [ "$CODE" = 403 ] || fail "AC9 $p: $CODE"
done
raw -X POST -H "X-Token: $TOK" -H 'Origin: http://evil.example' -d '{}' "http://127.0.0.1:$PORT/api/plan"; [ "$CODE" = 403 ] || fail "AC10: $CODE"
raw -X POST -H "X-Token: $TOK" -H 'Origin: null' -d '{}' "http://127.0.0.1:$PORT/api/plan"; [ "$CODE" = 403 ] || fail "AC10 Origin null: $CODE"
raw -X POST -d '{}' "http://127.0.0.1:$PORT/api/plan"; [ "$CODE" = 403 ] || fail "AC11 no token: $CODE"
raw -X POST -H 'X-Token: wrong' -d '{}' "http://127.0.0.1:$PORT/api/plan"; [ "$CODE" = 403 ] || fail "AC11 wrong token: $CODE"
raw "http://127.0.0.1:$PORT/api/job?id=x"; [ "$CODE" = 403 ] || fail "AC11 job no token: $CODE"
raw -H 'X-Token: 한글' "http://127.0.0.1:$PORT/api/state"; [ "$CODE" = 403 ] || fail "L2 non-ASCII token: $CODE"
raw -H 'X-Token;' "http://127.0.0.1:$PORT/api/state"; [ "$CODE" = 403 ] || fail "L2 empty token: $CODE"
raw -X OPTIONS -H 'Origin: http://evil.example' "http://127.0.0.1:$PORT/api/plan"; [[ "$CODE" != 2* ]] || fail "AC11 OPTIONS evil: $CODE"
raw -X OPTIONS "http://127.0.0.1:$PORT/api/plan"; [ "$CODE" = 405 ] || fail "OPTIONS: $CODE"
raw -X PUT -H "X-Token: $TOK" "http://127.0.0.1:$PORT/api/plan"; [ "$CODE" = 405 ] || fail "PUT: $CODE"
for p in /AGENTS.md /works/ /picker.html "/openskill-manifest?path=$G" "/x/manifest-setup.local.md" /api/nope; do
  raw "http://127.0.0.1:$PORT$p"; [[ "$CODE" = 404 || "$CODE" = 403 ]] || fail "AC15 $p: $CODE"
done
raw -H "X-Token: $TOK" "http://127.0.0.1:$PORT/AGENTS.md"; [ "$CODE" = 404 ] || fail "AC15 with token: $CODE"
[ "$(J 'd["error"]')" = not_found ] || fail "404 body: $(cat "$T/body")"

# ---- /api/state (AC-P4, M1) -------------------------------------------------------------------------------------------
raw "http://127.0.0.1:$PORT/api/state"; [ "$CODE" = 403 ] || fail "state without token: $CODE"
req GET /api/state; [ "$CODE" = 200 ] || fail "state: $CODE $(cat "$T/body")"
[ "$(keys)" = "current,job,project,selectedTools,tools" ] || fail "state keys: $(keys)"
[ "$(J 'd["project"]')" = projx9q ] && [ "$(J 'd["selectedTools"]')" = "['Codex']" ] && [ "$(J 'd["current"]["hallmark"]')" = 전역 ] || fail "state: $(cut -c1-300 "$T/body")"
[ "$(J 'len(d["current"])')" = 81 ] && [ "$(J '[t["name"] for t in d["tools"]]')" = "['Claude', 'Codex', 'Cline', 'Gemini', 'Antigravity', 'Cursor']" ] || fail "state shape"
[ "$(J '[t["installed"] for t in d["tools"] if t["name"] in ("Claude","Codex")]')" = "[True, True]" ] || fail "tools installed (fake claude/codex)"
[ "$(J '[t["installed"] for t in d["tools"] if t["name"] == "Cline"][0]')" = False ] || fail "Cline should not be installed"
[ "$(J 'd["job"]')" = None ] || fail "job should be null"
cp "$T/body" "$T/state.json"
$PY - "$T/state.json" "$G" "$PF" "$SEL" <<'PY' || fail "AC-P4 current != files"
import importlib.util, json, sys
spec = importlib.util.spec_from_file_location("selection", sys.argv[4]); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
cur = json.load(open(sys.argv[1]))["current"]
g, p = (m.checks_of(m.read(f)) for f in sys.argv[2:4])
for kind, number, name, _ in m.sections(m.read(m.SAMPLE)):
    want = m.status_for(kind, name, g, p)
    if want not in m.allowed(kind, name, True): want = "미설치"
    assert cur[name] == want, (name, cur[name], want)
PY
# AC-P4 with a terminal-made setup that has a 지역 item
gen --tools Codex hallmark=전역 caveman=지역 playwright=설치 > "$T/p4.json"
env "${ENVA[@]}" $PY "$SEL" apply "$T/p4.json" --project "$T/projx9q" >/dev/null
req GET /api/state
[ "$(J 'd["current"]["caveman"]')" = 지역 ] && [ "$(J 'd["current"]["playwright"]')" = 설치 ] || fail "AC-P4 지역/설치: $(cut -c1-200 "$T/body")"
env "${ENVA[@]}" $PY "$SEL" apply "$T/a.json" --project "$T/projx9q" >/dev/null
rm -f "$PF" "$PF.bak"   # back to "no project file", so a plan with a 지역 item creates it
# M2: symlinked .bak makes state 400 bad_setup_file and plan 400, target untouched
echo victim > "$T/victim2"; mv "$G.bak" "$T/g.bak.keep"; ln -s "$T/victim2" "$G.bak"
req GET /api/state; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = bad_setup_file ] || fail "M2 state: $CODE $(cat "$T/body")"
req POST /api/plan "$(gen --tools Codex hallmark=전역)"; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = bad_setup_file ] || fail "M2 plan: $CODE $(cat "$T/body")"
[ "$(cat "$T/victim2")" = victim ] || fail "M2: link target changed"
rm "$G.bak"; mv "$T/g.bak.keep" "$G.bak"

# ---- AC12 bad requests -------------------------------------------------------------------------------------------------------
before="$(sums)"
check400() { req POST /api/plan "$2"; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = "$1" ] || fail "AC12 $1 ($3): $CODE $(cut -c1-200 "$T/body")"; }
check400 bad_selection "$(gen --tools Codex gstack=지역)" "gstack=지역"
check400 bad_selection "$(gen --tools Codex --drop hallmark)" "missing item"
check400 bad_selection "$(gen --tools Codex --dup)" "duplicate"
check400 bad_selection "$(gen hallmark=전역)" "no tools"
check400 bad_selection '{"tools": ["Codex"], "selections": 3}' "selections not a list"
check400 tool_not_installed "$(gen --tools Codex,Cline hallmark=전역)" "Cline missing"
check400 terminal_only "$(gen --tools Codex,Claude gstack=전역)" "gstack"
check400 terminal_only "$(gen --tools Codex,Claude graphify=전역)" "graphify"
req POST /api/plan '[1]'; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = bad_json ] || fail "bad_json array: $CODE"
req POST /api/plan '{oops'; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = bad_json ] || fail "bad_json: $CODE"
raw -X POST -H "X-Token: $TOK" -H 'Content-Length: abc' "http://127.0.0.1:$PORT/api/plan"; [ "$CODE" = 400 ] || fail "bad Content-Length: $CODE"
head -c 1200000 /dev/zero | tr '\0' 'a' > "$T/big"; raw -X POST -H "X-Token: $TOK" --data-binary @"$T/big" "http://127.0.0.1:$PORT/api/plan"
[ "$CODE" = 413 ] || fail "1MB body: $CODE"
req POST /api/install '{"plan": "nope"}'; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = no_plan ] || fail "install without plan: $CODE"
req POST /api/cancel '{"plan": "nope"}'; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = no_plan ] || fail "cancel without plan: $CODE"
req GET "/api/job?id=nope"; [ "$CODE" = 404 ] || fail "job unknown: $CODE"
[ "$before" = "$(sums)" ] || fail "AC12: a rejected request changed the setup files"

# ---- AC2 AC3 AC-P1: plan, cancel -----------------------------------------------------------------------------------------------
PICK="$(gen --tools Codex hallmark=전역 caveman=지역)"
req POST /api/plan "$PICK"; [ "$CODE" = 200 ] || fail "plan: $CODE $(cut -c1-300 "$T/body")"
[ "$(keys)" = "changes,exit,expiresIn,log,plan,restored,tools" ] || fail "plan keys: $(keys)"
[ "$(J 'd["exit"]')" = 0 ] && [ "$(J 'len(d["plan"])')" = 16 ] && [ "$(J 'd["expiresIn"]')" = 900 ] && [ "$(J 'd["restored"]')" = False ] || fail "plan fields"
[[ "$(J 'd["log"]')" == *"Processed 2/2 entries."* && "$(J 'd["log"]')" == *"Dry run complete."* ]] || fail "AC2 log: $(J 'd["log"]' | tail -n 3)"
[ "$(J '[(c["kind"], c["name"], c["from"], c["to"], c["manual"], c["claudePlugin"], sorted(c)) for c in d["changes"]]')" = "[('skill', 'caveman', '미설치', '지역', False, False, ['claudePlugin', 'from', 'kind', 'manual', 'name', 'number', 'to'])]" ] || fail "AC2 changes: $(J 'd["changes"]')"
[ "$(J 'd["tools"]')" = "{'from': ['Codex'], 'to': ['Codex']}" ] || fail "plan tools: $(J 'd["tools"]')"
PLAN1="$(J 'd["plan"]')"
[ -f "$REC" ] && [ "$(mode_of "$REC")" = 600 ] || fail "crash record missing or not 0600 while a preview is pending"
# AC-P1: the same JSON through selection.py apply in another environment gives the same bytes
mkdir -p "$T/osB" "$T/projB" "$T/homeB"
printf '%s' "$PICK" > "$T/pick.json"
env HOME="$T/homeB" OPENSKILL_HOME="$T/osB" $PY "$SEL" apply "$T/pick.json" --project "$T/projB" >/dev/null || fail "AC-P1 apply"
same_files "$G" "$T/osB/manifest-setup.local.md" && same_files "$PF" "$T/projB/manifest-setup.local.md" || fail "AC-P1: web and terminal files differ"
# AC3: cancel puts both files back byte for byte and keeps the .bak
req POST /api/cancel "{\"plan\": \"$PLAN1\"}"; [ "$CODE" = 200 ] && [ "$(keys)" = "message,restored" ] && [ "$(J 'd["restored"]')" = True ] || fail "cancel: $CODE $(cat "$T/body")"
[ "$before" = "$(sums)" ] || fail "AC3: cancel did not restore"
[ ! -e "$REC" ] || fail "crash record left after cancel"
[ -f "$G.bak" ] || fail "AC3: .bak missing"
[ ! -e "$PF" ] || fail "AC3: project file created by plan not removed"
req POST /api/cancel "{\"plan\": \"$PLAN1\"}"; [ "$CODE" = 400 ] || fail "cancel twice: $CODE"
# AC3 (dry-run failure): nothing selected makes install.sh die, the files are restored
req POST /api/plan "$(gen --tools Codex)"; [ "$CODE" = 200 ] || fail "failing plan: $CODE"
[ "$(J 'd["plan"]')" = None ] && [ "$(J 'd["exit"]')" = 1 ] && [ "$(J 'd["restored"]')" = True ] || fail "failing plan fields: $(cut -c1-300 "$T/body")"
[ "$before" = "$(sums)" ] || fail "AC3: failed dry-run did not restore"
[ ! -e "$REC" ] || fail "crash record left after a failed dry-run"
# a new plan replaces the old one (the old plan id stops working)
req POST /api/plan "$PICK"; OLD="$(J 'd["plan"]')"
req POST /api/plan "$(gen --tools Codex hallmark=전역 ponytail=지역)"; NEW="$(J 'd["plan"]')"
[ "$OLD" != "$NEW" ] && [ "$CODE" = 200 ] || fail "second plan"
req POST /api/install "{\"plan\": \"$OLD\"}"; [ "$CODE" = 400 ] || fail "old plan id still valid: $CODE"
# AC6: the setup changed after the preview
echo >> "$G"
req POST /api/install "{\"plan\": \"$NEW\"}"; [ "$CODE" = 409 ] && [ "$(J 'd["error"]')" = setup_changed ] || fail "AC6: $CODE $(cat "$T/body")"
req POST /api/install "{\"plan\": \"$NEW\"}"; [ "$CODE" = 400 ] || fail "AC6: plan survived setup_changed: $CODE"
[ ! -e "$REC" ] || fail "crash record left after setup_changed"
env "${ENVA[@]}" $PY "$SEL" apply "$T/a.json" --project "$T/projx9q" >/dev/null

# ---- AC-L2 (web): a lock held by another process -> 409 -----------------------------------------------------------------------------
sleep 300 & echo $! > "$T/sleeper.pid"; mkdir "$T/os/lock"; cp "$T/sleeper.pid" "$T/os/lock/pid"
before="$(sums)"
req POST /api/plan "$PICK"; [ "$CODE" = 409 ] && [ "$(J 'd["error"]')" = busy ] && [[ "$(J 'd["message"]')" == *"다른 설치가 실행 중 (pid $(cat "$T/sleeper.pid"))"* ]] || fail "AC-L2: $CODE $(cat "$T/body")"
[ "$before" = "$(sums)" ] || fail "AC-L2: plan wrote files while locked"
SL="$(cat "$T/sleeper.pid")"; kill "$SL"; wait "$SL" 2>/dev/null || true; rm -rf "$T/os/lock"

# ---- AC1 AC5 AC-P2: plan -> install -> done -----------------------------------------------------------------------------------------------
INST="$(gen --tools Codex hallmark=전역)"
req POST /api/plan "$INST"; PLAN2="$(J 'd["plan"]')"; [ "$CODE" = 200 ] && [ -n "$PLAN2" ] || fail "plan for install: $CODE $(cut -c1-200 "$T/body")"
req POST /api/install "{\"plan\": \"$PLAN2\"}"; [ "$CODE" = 202 ] && [ "$(keys)" = job ] || fail "install: $CODE $(cat "$T/body")"
JOB="$(J 'd["job"]')"; [ "${#JOB}" = 16 ] || fail "job id: $JOB"
[ ! -e "$REC" ] || fail "crash record left after the install started"
wait_job "$JOB"
[ "$(keys)" = "ended,exit,id,log,run,started,state,verdict" ] || fail "job keys: $(keys)"
[ "$(J 'd["state"]')" = succeeded ] && [ "$(J 'd["exit"]')" = 0 ] || fail "AC1: $(cut -c1-600 "$T/body")"
test -f "$T/home/.agents/skills/hallmark/SKILL.md" || fail "AC1: SKILL.md not linked"
RUN="$T/repo/$(J 'd["run"]')"
[ -f "$RUN/logs/install.log" ] && [ -f "$RUN/logs/dry-run.log" ] && [ -f "$RUN/logs/verdict.txt" ] && [ -f "$RUN/snapshot/summary.txt" ] && [ -f "$RUN/manifest-setup.global.md" ] || fail "AC5: run folder: $(ls -R "$RUN" | head -20)"
[[ "$(J 'd["run"]')" == reports/*-projx9q-run1 ]] || fail "run name: $(J 'd["run"]')"
req GET /api/state; [ "$(J 'd["job"]')" = "$JOB" ] || fail "state job id"
req POST /api/install "{\"plan\": \"$PLAN2\"}"; [ "$CODE" = 400 ] || fail "plan reused: $CODE"
# AC-P2: the terminal path with the same selection leaves the same link records
mkdir -p "$T/osB2" "$T/homeB2" "$T/projB2"; printf '%s' "$INST" > "$T/inst.json"
env HOME="$T/homeB2" OPENSKILL_HOME="$T/osB2" $PY "$SEL" apply "$T/inst.json" --project "$T/projB2" >/dev/null
(cd "$T/projB2" && env HOME="$T/homeB2" OPENSKILL_HOME="$T/osB2" OPENSKILL_STORE="$T/store" PATH="$T/bin:$T/pybin:/usr/bin:/bin" /bin/bash "$T/repo/install.sh" > "$T/b2.log" 2>&1) || fail "AC-P2 terminal install: $(tail -n 3 "$T/b2.log")"
diff <(sed "s#$T/home#X#g" "$T/os/install-links" | sort) <(sed "s#$T/homeB2#X#g" "$T/osB2/install-links" | sort) > /dev/null || fail "AC-P2: link records differ"

# ---- AC4: exit 0 but linked 0 source(s) -> needs_check ------------------------------------------------------------------------------------
req POST /api/plan "$(gen --tools Codex asd-ste100-skill=전역)"; PLAN3="$(J 'd["plan"]')"
req POST /api/install "{\"plan\": \"$PLAN3\"}"; JOB="$(J 'd["job"]')"; wait_job "$JOB"
[ "$(J 'd["exit"]')" = 0 ] && [ "$(J 'd["state"]')" = needs_check ] || fail "AC4: $(cut -c1-500 "$T/body")"
[[ "$(J '[v["line"] for v in d["verdict"] if v["level"] == "stop"]')" == *"linked 0 source(s)"* ]] || fail "AC4 verdict: $(J 'd["verdict"]')"
RUN="$T/repo/$(J 'd["run"]')"; [[ "$(J 'd["run"]')" == *-run2 ]] || fail "second run folder: $(J 'd["run"]')"
set +e; v="$(env "${ENVA[@]}" $PY "$SEL" verdict "$RUN/logs/install.log")"; rc=$?; set -e
[ "$rc" = 1 ] && [[ "$v" == *"linked 0 source(s)"* ]] || fail "AC4: selection.py verdict: rc=$rc $v"
[ "$(J '[v["level"] for v in d["verdict"]][0]')" = stop ] || fail "verdict level"

# ---- AC13 AC14: a running job blocks everything, SIGINT stops it cleanly ------------------------------------------------------------------------------
touch "$T/hang"
req POST /api/plan "$(gen --tools Codex,Claude superpowers=전역)"; PLAN4="$(J 'd["plan"]')"; [ "$CODE" = 200 ] && [ -n "$PLAN4" ] || fail "plan with Claude: $CODE $(cut -c1-300 "$T/body")"
[ "$(J 'd["changes"][0]["claudePlugin"]')" = True ] || fail "claudePlugin flag: $(J 'd["changes"]')"
req POST /api/install "{\"plan\": \"$PLAN4\"}"; [ "$CODE" = 202 ] || fail "install (hang): $CODE"
i=0; while [ ! -s "$T/hang.pid" ]; do i=$((i + 1)); [ "$i" -lt 150 ] || fail "job never reached claude"; sleep 0.1; done
req POST /api/plan "$PICK"; [ "$CODE" = 409 ] && [ "$(J 'd["error"]')" = busy ] || fail "AC13 plan: $CODE"
req POST /api/install "{\"plan\": \"$PLAN4\"}"; [ "$CODE" = 409 ] || fail "AC13 install: $CODE"
req POST /api/cancel "{\"plan\": \"$PLAN4\"}"; [ "$CODE" = 409 ] || fail "AC13 cancel: $CODE"
req GET "/api/job?id=0000000000000000"; [ "$CODE" = 404 ] || fail "job id mismatch: $CODE"
req GET /api/state; JOB="$(J 'd["job"]')"; req GET "/api/job?id=$JOB"; [ "$(J 'd["state"]')" = running ] && [ "$(J 'd["exit"]')" = None ] && [ "$(J 'd["ended"]')" = None ] || fail "running job: $(cut -c1-300 "$T/body")"
RUN="$T/repo/$(J 'd["run"]')"
kill -INT "$SP"; set +e; wait "$SP"; rc=$?; set -e
[ "$rc" = 0 ] || fail "AC14: server exit $rc: $(tail -n 3 "$T/s1.err")"
! pgrep -f "$T/repo/install.sh" >/dev/null || fail "AC14: install.sh still running"
[ ! -e "$T/os/lock" ] || fail "AC14: lock left"
[ ! -e "$OPEN" ] || fail "N1: open file left after SIGINT"
port_free "$PORT" || fail "AC14: port still open"
grep -q '== 서버 종료로 중단 (signal 2)' "$RUN/logs/install.log" || fail "AC14: no result line: $(tail -n 3 "$RUN/logs/install.log")"
grep -q '서버 종료로 중단 (signal 2)' "$RUN/logs/verdict.txt" || fail "AC14: verdict.txt"
[[ "$(cat "$T/s1.err")" == *"stopping (signal 2)"* && "$(cat "$T/s1.err")" == *stopped* ]] || fail "stop messages: $(cat "$T/s1.err")"
rm -f "$T/hang" "$T/hang.pid"

# ---- N1/S6: SIGTERM and SIGHUP end the server and remove the open file; a plan left open is restored -------------------------------------------------
for sig in TERM HUP; do
  env "${ENVA[@]}" $PY "$SEL" apply "$T/a.json" --project "$T/projx9q" >/dev/null
  before="$(shasum "$G")"
  start_server "s_$sig" --port 0
  req POST /api/plan "$(gen --tools Codex hallmark=전역 ponytail=전역)"; [ "$CODE" = 200 ] || fail "plan before SIG$sig: $CODE"
  [ "$before" != "$(shasum "$G")" ] || fail "plan did not write"
  kill -"$sig" "$SP"; set +e; wait "$SP"; rc=$?; set -e
  [ "$rc" = 0 ] || fail "SIG$sig: exit $rc"
  [ ! -e "$OPEN" ] && port_free "$PORT" && [ ! -e "$T/os/lock" ] || fail "SIG$sig: leftovers"
  [ "$before" = "$(shasum "$G")" ] || fail "SIG$sig: pending plan not restored"
  [ ! -e "$PF" ] || [ "$(grep -c '^- \[x\] 지역' "$PF")" = 0 ] || fail "SIG$sig: project file not restored"
done
[ ! -e "$REC" ] || fail "crash record left after SIGTERM/SIGHUP"
# a stale open file of the same port is overwritten
echo STALE > "$T/os/open-$P.html"
start_server s_stale --port "$P"; [ "$(head -c 5 "$OPEN")" != STALE ] || fail "stale open file kept"
kill -TERM "$SP"; wait "$SP" 2>/dev/null || true

# ---- crash restore: SIGKILL while a preview is on disk ------------------------------------------------------------------------------
stop_server() { kill -TERM "$SP" 2>/dev/null; { wait "$SP"; } 2>/dev/null || true; }
kill_orphans() { pkill -f "$T/repo/install.sh" 2>/dev/null || true; [ ! -s "$T/slow.pid" ] || kill "$(cat "$T/slow.pid")" 2>/dev/null || true; rm -f "$T/slowdry" "$T/slow.pid"; sleep 0.3; }
crash_plan() { # <name> <json>: the preview hangs in its dry-run, then the server dies by SIGKILL
  start_server "$1" --port 0
  touch "$T/slowdry"; rm -f "$T/slow.pid"
  curl -s -o /dev/null -X POST -H "X-Token: $TOK" -H 'Content-Type: application/json' --data-binary "$2" "http://127.0.0.1:$PORT/api/plan" & CP=$!
  local i=0
  until [ -s "$T/slow.pid" ]; do i=$((i + 1)); [ "$i" -lt 150 ] || fail "$1: dry-run never started"; sleep 0.1; done
  kill -9 "$SP"; { wait "$SP"; } 2>/dev/null || true; { wait "$CP"; } 2>/dev/null || true
}
DEAD="$(sh -c 'echo $$')"
cat > "$T/mkrec.py" <<'PY'
import base64, hashlib, json, sys
out, pid, rest = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
files = []
for path, before, written in zip(rest[0::3], rest[1::3], rest[2::3]):
    files.append({"path": path,
                  "before": None if before == "-" else base64.b64encode(open(before, "rb").read()).decode(),
                  "written": "absent" if written == "-" else hashlib.sha256(open(written, "rb").read()).hexdigest()})
json.dump({"pid": pid, "project": "x", "files": files}, open(out, "w"))
PY
gen --tools Codex hallmark=전역 caveman=지역 > "$T/c0.json"
gen --tools Codex hallmark=전역 ponytail=전역 > "$T/c1.json"   # global changes, caveman=지역 goes away: both files are rewritten
reset_c0() {
  env "${ENVA[@]}" $PY "$SEL" apply "$T/c0.json" --project "$T/projx9q" >/dev/null || fail "reset_c0"
  rm -f "$T"/os/pending-plan-*.json; cp "$G" "$T/g0"; cp "$PF" "$T/p0"
}
mkdir -p "$T/osC" "$T/homeC" "$T/projC"; : > "$T/projC/manifest-setup.local.md"
env HOME="$T/homeC" OPENSKILL_HOME="$T/osC" $PY "$SEL" apply "$T/c1.json" --project "$T/projC" >/dev/null   # preview bytes for both files
PG="$T/osC/manifest-setup.local.md"; PP="$T/projC/manifest-setup.local.md"

# A: kill -9 during the dry-run, restart -> originals back, .bak not lost, no record, orphan dry-run child documented
reset_c0
crash_plan cA "$(cat "$T/c1.json")"
! cmp -s "$G" "$T/g0" && ! cmp -s "$PF" "$T/p0" || fail "crash A: the preview was not on disk"
[ -f "$REC" ] && [ "$(mode_of "$REC")" = 600 ] || fail "crash A: no 0600 record: $(ls -l "$REC" 2>&1)"
pgrep -f "$T/repo/install.sh" >/dev/null || fail "crash A: the orphan dry-run child is gone (expected: it survives its server)"
start_server cA2 --port 0
[[ "$(cat "$T/cA2.err")" == *"되돌렸다"* ]] || fail "crash A: no restore line: $(cat "$T/cA2.err")"
cmp -s "$G" "$T/g0" && cmp -s "$PF" "$T/p0" || fail "crash A: files are not the original bytes"
[ ! -e "$REC" ] && [ ! -e "$T/os/lock" ] || fail "crash A: record or lock left"
pgrep -f "$T/repo/install.sh" >/dev/null || fail "crash A: restart touched the orphan (it should be left alone)"
kill_orphans
req POST /api/plan "$(cat "$T/c1.json")"; [ "$CODE" = 200 ] || fail "crash A: plan after restart: $CODE"
cmp -s "$G.bak" "$T/g0" || fail "crash A: .bak is not the original after the next preview"
req POST /api/cancel "{\"plan\": \"$(J 'd["plan"]')\"}"; [ "$CODE" = 200 ] || fail "crash A: cancel"
cmp -s "$G" "$T/g0" && cmp -s "$PF" "$T/p0" && [ ! -e "$REC" ] || fail "crash A: cancel after restart"
stop_server

# B: the user edited a file after the crash -> that file is left alone, the other is restored, one line says so
reset_c0
crash_plan cB "$(cat "$T/c1.json")"
echo "# user edit" >> "$G"; cp "$G" "$T/g_edit"
start_server cB2 --port 0
[[ "$(cat "$T/cB2.err")" == *"건드리지 않음"* ]] || fail "crash B: no left-alone line: $(cat "$T/cB2.err")"
cmp -s "$G" "$T/g_edit" || fail "crash B: the user's edit was overwritten"
cmp -s "$PF" "$T/p0" || fail "crash B: the untouched file was not restored"
[ ! -e "$REC" ] || fail "crash B: record left"
kill_orphans; stop_server

# C: only one of the two files was written before the crash
reset_c0
cp "$PG" "$G"
$PY "$T/mkrec.py" "$REC" "$DEAD" "$G" "$T/g0" "$PG" "$PF" "$T/p0" "$PP"; chmod 600 "$REC"
start_server cC --port 0
cmp -s "$G" "$T/g0" && cmp -s "$PF" "$T/p0" && [ ! -e "$REC" ] || fail "crash C: partial write not undone"
[[ "$(cat "$T/cC.err")" == *"되돌렸다"* && "$(cat "$T/cC.err")" != *"건드리지 않음"* ]] || fail "crash C: lines: $(cat "$T/cC.err")"
stop_server

# D: broken, symlinked and foreign records never write anywhere else
echo V > "$T/victim3"; printf OLD > "$T/old.bin"
mkvictim() { $PY "$T/mkrec.py" "$1" "$DEAD" "$T/victim3" "$T/old.bin" "$T/victim3"; }
reset_c0; before="$(sums)"
echo '{oops' > "$REC"
start_server cD1 --port 0
[ "$before" = "$(sums)" ] && [ ! -e "$REC" ] || fail "crash D1: broken record"
[[ "$(cat "$T/cD1.err")" == *"깨짐"* ]] || fail "crash D1: no line: $(cat "$T/cD1.err")"
stop_server
mkvictim "$T/victimrec"; ln -s "$T/victimrec" "$REC"; cp "$T/victimrec" "$T/victimrec.keep"
start_server cD2 --port 0
[ "$(cat "$T/victim3")" = V ] && cmp -s "$T/victimrec" "$T/victimrec.keep" && [ -L "$REC" ] || fail "crash D2: symlinked record must be left alone"
[[ "$(cat "$T/cD2.err")" == *"일반 파일이 아님"* ]] || fail "crash D2: no line: $(cat "$T/cD2.err")"
[ "$before" = "$(sums)" ] || fail "crash D2: setup files changed"
stop_server; rm -f "$REC"
mkvictim "$REC"
start_server cD3 --port 0
[ "$(cat "$T/victim3")" = V ] && [ "$before" = "$(sums)" ] && [ ! -e "$REC" ] || fail "crash D3: foreign path"
[[ "$(cat "$T/cD3.err")" == *"$T/victim3"* ]] || fail "crash D3: no line naming the path: $(cat "$T/cD3.err")"
stop_server

# E: another server (live pid) or a running install (lock) owns the record -> nothing is touched, the record stays
reset_c0; cp "$PG" "$G"; cp "$G" "$T/g_prev"
sleep 300 & echo $! > "$T/sleeper2.pid"
$PY "$T/mkrec.py" "$REC" "$(cat "$T/sleeper2.pid")" "$G" "$T/g0" "$PG" "$PF" "$T/p0" "$PP"
start_server cE1 --port 0
cmp -s "$G" "$T/g_prev" && [ -f "$REC" ] || fail "crash E1: live server pid: touched"
stop_server
$PY "$T/mkrec.py" "$REC" "$DEAD" "$G" "$T/g0" "$PG" "$PF" "$T/p0" "$PP"
mkdir "$T/os/lock"; cp "$T/sleeper2.pid" "$T/os/lock/pid"
start_server cE2 --port 0
cmp -s "$G" "$T/g_prev" && [ -f "$REC" ] || fail "crash E2: lock held: touched"
stop_server
SL="$(cat "$T/sleeper2.pid")"; kill "$SL"; { wait "$SL"; } 2>/dev/null || true; rm -rf "$T/os/lock"
start_server cE3 --port 0   # lock gone, pid dead -> now it is restored
cmp -s "$G" "$T/g0" && [ ! -e "$REC" ] || fail "crash E3: not restored once the owner is gone"
stop_server

# F: one record per project. A dies, B (another project) starts -> only the global file goes back, A's project file waits for A
gen --tools Codex hallmark=전역 ponytail=전역 superpowers=전역 > "$T/c2.json"
mkdir -p "$T/projy7"
rec_paths() { $PY -c 'import json,sys; print(",".join(sorted(f["path"] for f in json.load(open(sys.argv[1]))["files"])))' "$1"; }
reset_c0
crash_plan cF1 "$(cat "$T/c1.json")"
[ -f "$REC" ] || fail "crash F1: no record for project x"
PROJ="$T/projy7" start_server cF2 --port 0
cmp -s "$G" "$T/g0" || fail "crash F1: the global file was not restored from the other project"
! cmp -s "$PF" "$T/p0" || fail "crash F1: another project's file was touched"
[ -f "$REC" ] && [ "$(rec_paths "$REC")" = "$PF" ] || fail "crash F1: the record should keep only x's project file: $(rec_paths "$REC" 2>&1)"
stop_server
start_server cF3 --port 0
cmp -s "$PF" "$T/p0" && cmp -s "$G" "$T/g0" || fail "crash F1: x's start did not restore x's file"
[ -z "$(ls "$T"/os/pending-plan-*.json 2>/dev/null)" ] || fail "crash F1: records left"
kill_orphans; stop_server

# G: two servers preview the global file one after the other and both die; either order must end at the original
TD=0
two_dead() { # <project of the first preview> <project of the second>
  local x="$1" y="$2" spx spy px py2 tx ty
  TD=$((TD + 1))
  reset_c0
  PROJ="$x" start_server cG1_$TD --port 0; spx=$SP; px=$PORT; tx=$TOK
  PROJ="$y" start_server cG2_$TD --port 0; spy=$SP; py2=$PORT; ty=$TOK
  PORT=$px; TOK=$tx; req POST /api/plan "$(cat "$T/c1.json")"; [ "$CODE" = 200 ] || fail "crash G: first plan: $CODE"
  PORT=$py2; TOK=$ty; req POST /api/plan "$(cat "$T/c2.json")"; [ "$CODE" = 200 ] || fail "crash G: second plan: $CODE"
  [ "$(ls "$T"/os/pending-plan-*.json | wc -l | tr -d ' ')" = 2 ] || fail "crash G: want 2 records"
  kill -9 "$spx" "$spy"; { wait "$spx"; } 2>/dev/null || true; { wait "$spy"; } 2>/dev/null || true
  ! cmp -s "$G" "$T/g0" || fail "crash G: nothing was left on disk"
  start_server cG3_$TD --port 0
  cmp -s "$G" "$T/g0" && cmp -s "$PF" "$T/p0" || fail "crash G ($x then $y): not back to the original"
  [ -z "$(ls "$T"/os/pending-plan-*.json 2>/dev/null)" ] || fail "crash G: records left"
  stop_server
}
two_dead "$T/projx9q" "$T/projy7"
two_dead "$T/projy7" "$T/projx9q"

# H: a setup file or the record being a FIFO must not hang the start
reset_c0
crash_plan cH "$(cat "$T/c1.json")"
rm -f "$PF"; mkfifo "$PF"
SECONDS=0; start_server cH2 --port 0
[ "$SECONDS" -lt 5 ] || fail "crash H: FIFO setup file held the start for ${SECONDS}s"
[ -p "$PF" ] && cmp -s "$G" "$T/g0" || fail "crash H: FIFO touched or global not restored"
[[ "$(cat "$T/cH2.err")" == *"건드리지 않음"* ]] || fail "crash H: no line: $(cat "$T/cH2.err")"
stop_server; rm -f "$PF"; kill_orphans
reset_c0
mkfifo "$REC"
SECONDS=0; start_server cH3 --port 0
[ "$SECONDS" -lt 5 ] && [ -p "$REC" ] || fail "crash H: FIFO record"
[[ "$(cat "$T/cH3.err")" == *"일반 파일이 아님"* ]] || fail "crash H: record line: $(cat "$T/cH3.err")"
stop_server; rm -f "$REC"

# ---- S: the global setup file is a symlink into a settings folder ---------------------------------------------------------------------
SDIR="$T/settings"
sym_reset() {
  rm -rf "$SDIR"; mkdir -p "$SDIR"; rm -f "$G" "$G.bak" "$PF" "$PF.bak" "$T"/os/pending-plan-*.json
  env "${ENVA[@]}" $PY "$SEL" apply "$T/a.json" --project "$T/projx9q" >/dev/null || fail "sym_reset apply"
  mv "$G" "$SDIR/setup.md"; ln -s "$SDIR/setup.md" "$G"; chmod 640 "$SDIR/setup.md"
  rm -f "$G.bak" "$PF" "$PF.bak"; cp "$SDIR/setup.md" "$T/s0"; ls -A "$SDIR" > "$T/sdir0"
}
sym_ok() { [ -L "$G" ] && [ "$(readlink "$G")" = "$SDIR/setup.md" ] && [ "$(mode_of "$SDIR/setup.md")" = 640 ] && [ "$(ls -A "$SDIR")" = "$(cat "$T/sdir0")" ] || fail "S $1: link, mode or target folder changed"; }
no_target_path() { ! grep -qF "$SDIR" "$T/body" || fail "S $1: the response names the target path: $(cut -c1-200 "$T/body")"; }
# S1/S2: preview -> cancel, preview -> install
sym_reset; start_server sS1 --port 0
req GET /api/state; [ "$CODE" = 200 ] || fail "S state: $CODE $(cat "$T/body")"; no_target_path state
req POST /api/plan "$(cat "$T/c1.json")"; [ "$CODE" = 200 ] || fail "S plan: $CODE $(cut -c1-300 "$T/body")"; no_target_path plan
! cmp -s "$SDIR/setup.md" "$T/s0" || fail "S: the preview did not reach the target file"
sym_ok preview; cmp -s "$G.bak" "$T/s0" && [ ! -L "$G.bak" ] || fail "S: .bak is not the original beside the link"
req POST /api/cancel "{\"plan\": \"$(J 'd["plan"]')\"}"; [ "$CODE" = 200 ] || fail "S cancel: $CODE"; no_target_path cancel
cmp -s "$SDIR/setup.md" "$T/s0" || fail "S: cancel did not restore the target"; sym_ok cancel
req POST /api/plan "$(cat "$T/c1.json")"; PL="$(J 'd["plan"]')"
req POST /api/install "{\"plan\": \"$PL\"}"; [ "$CODE" = 202 ] || fail "S install: $CODE"
JOB="$(J 'd["job"]')"; wait_job "$JOB"; no_target_path job
[ "$(J 'd["exit"]')" = 0 ] && [[ "$(J 'd["state"]')" == succeeded || "$(J 'd["state"]')" == needs_check ]] || fail "S install result: $(cut -c1-300 "$T/body")"
RUNS="$T/repo/$(J 'd["run"]')"
grep -q ponytail "$SDIR/setup.md" || fail "S: the install did not keep the previewed target"
cmp -s "$RUNS/manifest-setup.global.md" "$SDIR/setup.md" || fail "S: run folder copy of the global file"
sym_ok install; stop_server
# S3: kill -9 during a preview, restart
sym_reset; crash_plan cS3 "$(cat "$T/c1.json")"
! cmp -s "$SDIR/setup.md" "$T/s0" || fail "S crash: nothing was left on disk"; sym_ok crash
start_server cS4 --port 0
[[ "$(cat "$T/cS4.err")" == *"되돌렸다"* ]] || fail "S crash: no restore line: $(cat "$T/cS4.err")"
cmp -s "$SDIR/setup.md" "$T/s0" && [ -z "$(ls "$T"/os/pending-plan-*.json 2>/dev/null)" ] || fail "S crash: not restored"; sym_ok restore
kill_orphans; stop_server
# S4: only a regular file of ours behind the link is accepted; nothing changes otherwise
sym_reset; start_server sS5 --port 0
reject() {
  local before_ls; before_ls="$(ls -A "$SDIR" "$T/os" | grep -v '^open-' | sort)"
  req GET /api/state; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = bad_setup_file ] || fail "S $1 state: $CODE $(cut -c1-200 "$T/body")"; no_target_path "$1 state"
  req POST /api/plan "$(cat "$T/c1.json")"; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = bad_setup_file ] || fail "S $1 plan: $CODE $(cut -c1-200 "$T/body")"; no_target_path "$1 plan"
  [ "$before_ls" = "$(ls -A "$SDIR" "$T/os" | grep -v '^open-' | sort)" ] || fail "S $1: files appeared"
  [ -z "$(ls "$T"/os/pending-plan-*.json 2>/dev/null)" ] || fail "S $1: record written"
}
cp "$SDIR/setup.md" "$T/keep.md"
rm -f "$G"; ln -s "$SDIR/gone" "$G"; reject "missing target"
rm -f "$G"; mkdir "$SDIR/adir"; ln -s "$SDIR/adir" "$G"; reject "folder target"
rm -f "$G"; mkfifo "$SDIR/afifo"; ln -s "$SDIR/afifo" "$G"; reject "fifo target"
if [ "$(stat -f %u /etc/hosts 2>/dev/null || stat -c %u /etc/hosts)" != "$(id -u)" ]; then
  hs="$(shasum /etc/hosts)"; rm -f "$G"; ln -s /etc/hosts "$G"; reject "another user's file"; [ "$hs" = "$(shasum /etc/hosts)" ] || fail "S: /etc/hosts changed"
fi
rm -f "$G"; ln -s "$SDIR/setup.md" "$G"; echo victim > "$T/bakvictim"; ln -s "$T/bakvictim" "$G.bak"; reject ".bak symlink"; rm -f "$G.bak"
[ "$(cat "$T/bakvictim")" = victim ] && cmp -s "$SDIR/setup.md" "$T/keep.md" || fail "S: a rejected request changed a file"
echo pvictim > "$T/pvictim"; ln -s "$T/pvictim" "$PF"; reject "project file symlink"; rm -f "$PF"
[ "$(cat "$T/pvictim")" = pvictim ] || fail "S: project symlink target changed"
# a chain of links ends at the same regular file
ln -s "$SDIR/setup.md" "$SDIR/hop"; rm -f "$G"; ln -s "$SDIR/hop" "$G"
req POST /api/plan "$(cat "$T/c1.json")"; [ "$CODE" = 200 ] || fail "S chain plan: $CODE $(cut -c1-200 "$T/body")"
req POST /api/cancel "{\"plan\": \"$(J 'd["plan"]')\"}"; [ "$CODE" = 200 ] || fail "S chain cancel"
[ -L "$SDIR/hop" ] && [ -L "$G" ] && cmp -s "$SDIR/setup.md" "$T/keep.md" || fail "S chain: links or target changed"
stop_server

# ---- SF: the global and the project setup file are the same file -> 400 before anything is written ----------------------------------
same_reject() { # <label> <project> : state and plan refuse in plain words; nothing is written, no path in the text
  local label="$1" proj="$2" snap
  snap="$(cd "$proj" && ls -A | grep -v '^open-' | sort | tr '\n' ' ')|$(shasum "$proj/manifest-setup.local.md" 2>/dev/null)"
  req GET /api/state; [ "$CODE" = 400 ] && [ "$(J 'd["error"]')" = bad_setup_file ] || fail "SF $label state: $CODE $(cut -c1-200 "$T/body")"
  [ "$(J 'd["message"]')" = "$SFMSG" ] || fail "SF $label message: $(J 'd["message"]')"
  ! grep -qF "$T" "$T/body" || fail "SF $label: the message names a path: $(cut -c1-200 "$T/body")"
  req POST /api/plan "$(cat "$T/c1.json")"; [ "$CODE" = 400 ] && [ "$(J 'd["message"]')" = "$SFMSG" ] || fail "SF $label plan: $CODE $(cut -c1-200 "$T/body")"
  ! grep -qF "$T" "$T/body" || fail "SF $label plan: the message names a path"
  [ "$snap" = "$(cd "$proj" && ls -A | grep -v '^open-' | sort | tr '\n' ' ')|$(shasum "$proj/manifest-setup.local.md" 2>/dev/null)" ] || fail "SF $label: a file changed or appeared"
  [ ! -e "$proj/manifest-setup.local.md.bak" ] && [ ! -e "$T/os/manifest-setup.local.md.bak" ] || fail "SF $label: .bak written"
  [ -z "$(ls "$proj"/pending-plan-*.json "$T"/os/pending-plan-*.json 2>/dev/null)" ] || fail "SF $label: crash record written"
}
SFMSG="이 프로젝트 폴더의 설정 파일이 전역 설정 파일과 같은 파일이라 미리보기를 할 수 없다. 다른 프로젝트 폴더에서 서버를 띄운다."
# SFa: the global link ends inside the project folder
PL="$T/projL1"; rm -rf "$PL" "$G" "$G.bak"; mkdir -p "$PL"; env "${ENVA[@]}" $PY "$SEL" apply "$T/a.json" --project "$T/projx9q" >/dev/null || fail "SF seed"
mv "$G" "$PL/manifest-setup.local.md"; rm -f "$G.bak"; ln -s "$PL/manifest-setup.local.md" "$G"
PROJ="$PL" start_server sL1a --port 0; same_reject "link end in project" "$PL"; stop_server
# SFb: OPENSKILL_HOME is the project folder
PL2="$T/projL2"; rm -rf "$PL2"; mkdir -p "$PL2"; cp "$PL/manifest-setup.local.md" "$PL2/manifest-setup.local.md"
ENVA_KEEP=("${ENVA[@]}"); ENVA=(HOME="$T/home" OPENSKILL_HOME="$PL2" OPENSKILL_STORE="$T/store" PATH="$T/bin:$T/pybin:/usr/bin:/bin")
PROJ="$PL2" start_server sL1b --port 0; same_reject "home is the project" "$PL2"; stop_server
# one or both files missing: unchanged behavior (200)
rm -f "$PL2/manifest-setup.local.md"; PROJ="$PL2" start_server sL1c --port 0
req GET /api/state; [ "$CODE" = 200 ] || fail "SF both missing: $CODE $(cut -c1-200 "$T/body")"; stop_server
ENVA=("${ENVA_KEEP[@]}")
rm -f "$G"; cp "$PL/manifest-setup.local.md" "$G"; rm -f "$PL/manifest-setup.local.md"   # global is a plain file, the project has none
PROJ="$PL" start_server sL1d --port 0
req GET /api/state; [ "$CODE" = 200 ] || fail "SF project file missing: $CODE $(cut -c1-200 "$T/body")"; stop_server
PROJ="$T/projx9q" start_server sL1e --port 0; req GET /api/state; [ "$CODE" = 200 ] || fail "SF normal project: $CODE $(cut -c1-200 "$T/body")"; stop_server

echo "PASS web_install AC1-AC6 AC9-AC17 AC-P1 AC-P2 AC-P4 AC-L2 M1 M2 M3 N1 L2 S6 crash-restore global-symlink same-file"
