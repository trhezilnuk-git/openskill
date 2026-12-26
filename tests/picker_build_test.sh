#!/usr/bin/env bash
# N3/N4/N8/N9/N15: build-picker.py output and the picker screen logic (node).
# Runs the builder in a throwaway HOME/OPENSKILL_*; the output goes to a temp file.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/home" "$T/oh" "$T/proj" "$T/store"
fail() { echo "FAIL: $*" >&2; exit 1; }
command -v node >/dev/null 2>&1 || { echo "SKIP picker_build: node not found"; exit 0; }

# setbox <file> <item> <label> [only] : check <label> in <item>; "only" unchecks its other boxes.
setbox() {
  awk -v n="$2" -v l="$3" -v only="${4:-}" '
    /^## [0-9]+\. / { cur = $0; sub(/^## [0-9]+\. /, "", cur) }
    cur == n && /^- \[.*\] (미설치|전역|지역|설치)/ {
      lab = $0; sub(/^- \[[^]]*\] /, "", lab); sub(/[[:space:]].*/, "", lab)
      if (lab == l) sub(/^- \[[^]]*\]/, "- [x]"); else if (only == "only") sub(/^- \[[^]]*\]/, "- [ ]")
    }
    { print }' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# build <out.html> : runs build-picker.py main() with OUT redirected; prints its output, returns its code.
build() {
  env HOME="$T/home" OPENSKILL_HOME="$T/oh" OPENSKILL_PROJECT="$T/proj" OPENSKILL_STORE="$T/store" \
    python3 -I -B -c '
import importlib.util, pathlib, sys
spec = importlib.util.spec_from_file_location("bp", sys.argv[1] + "/scripts/build-picker.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
m.OUT = pathlib.Path(sys.argv[2])
sys.exit(m.main())' "$REPO_ROOT" "$1" 2>&1
}

# --- fixtures: global file (superpowers 전역 written as "[ x]", playwright 설치, Claude on,
# --- billion-context 전역 = held item), project file outside the repo (ponytail 지역 written
# --- as "[x ]", gstack 지역 = scope not allowed)
cp "$REPO_ROOT/manifest-setup.md" "$T/oh/manifest-setup.local.md"
setbox "$T/oh/manifest-setup.local.md" superpowers 전역 only
setbox "$T/oh/manifest-setup.local.md" playwright 설치 only
setbox "$T/oh/manifest-setup.local.md" billion-context 전역 only
sed -i '' 's/^- \[x\] 전역/- [ x] 전역/; s/^- \[ \] Claude$/- [x] Claude/' "$T/oh/manifest-setup.local.md"
cp "$REPO_ROOT/manifest-setup.md" "$T/proj/manifest-setup.local.md"
setbox "$T/proj/manifest-setup.local.md" ponytail 지역 only
setbox "$T/proj/manifest-setup.local.md" gstack 지역 only
sed -i '' 's/^- \[x\] 지역/- [x ] 지역/' "$T/proj/manifest-setup.local.md"

# --- N3: README excerpt comes from OPENSKILL_STORE ---
mkdir -p "$T/store/superpowers"
printf '%s\n' '# t' '' 'Unique store sentence that proves the README was read from the store folder.' > "$T/store/superpowers/README.md"
out="$(build "$T/picker.html")" || fail "build failed: $out"
grep -q "proves the README was read from the store folder" "$T/picker.html" || fail "N3 store README not used"

# --- N9: no setup file text, no paths, no user name ---
for bad in '/Users/' "$T" 'globalSetup' 'projectSetup' 'manifests' 'checksOf' 'applyStatus' 'GLOBAL_SETUP' '- \[x\]'; do
  if grep -qE -- "$bad" "$T/picker.html"; then fail "N9 picker.html contains: $bad"; fi
done

# --- N15 + N8 + N4 via the screen JavaScript (node) ---
cat > "$T/harness.js" <<'JS'
const fs = require("fs"), vm = require("vm");
const html = fs.readFileSync(process.argv[2], "utf8");
const want = JSON.parse(process.argv[3]);       // name -> expected choice
const dataText = /<script id="data" type="application\/json">([\s\S]*?)<\/script>/.exec(html)[1];
const code = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m => m[1]).join("\n");
const handlers = {}, els = {};
function mk(id) {
  const t = {dataset: {}, style: {}, textContent: id === "data" ? dataText : "", value: "", innerHTML: "", hidden: false};
  return new Proxy(t, {
    get(o, p) {
      if (p in o) return o[p];
      if (typeof p === "symbol") return undefined;
      if (p === "addEventListener") return (ty, f) => { handlers[id + ":" + ty] = f; };
      if (p === "querySelectorAll") return () => [];
      if (p === "querySelector" || p === "closest") return () => null;
      if (p === "classList") return {add() {}, remove() {}, toggle() {}, contains() { return false; }};
      return function () { return mk("anon"); };
    },
    set(o, p, v) { o[p] = v; return true; },
  });
}
let blob = null;
const document = {
  getElementById: id => els[id] || (els[id] = mk(id)),
  createElement: () => mk("anon"),
};
vm.runInNewContext(code, {document, console, JSON, URL: {createObjectURL: () => "x"},
  Blob: class { constructor(parts) { blob = parts.join(""); } }});
handlers["save:click"]();
const out = JSON.parse(blob);
const sel = out.selections;
const fails = [];
if (sel.length !== 82) fails.push("selections " + sel.length + " != 82");
const okSkill = ["미설치", "전역", "지역"], okTool = ["미설치", "설치"];
for (const s of sel) {
  if (!(s.kind === "skill" ? okSkill : okTool).includes(s.choice)) fails.push("bad value " + s.name + "=" + s.choice);
  if (want[s.name] !== undefined && want[s.name] !== s.choice) fails.push(s.name + "=" + s.choice + " want " + want[s.name]);
}
if (Object.keys(out).sort().join() !== "generated,project,selections") fails.push("keys " + Object.keys(out));
if (JSON.stringify(out).includes("/Users/")) fails.push("/Users/ in selection json");
fs.writeFileSync(process.argv[4], JSON.stringify(sel.map(s => [s.kind, s.number, s.name])));
if (fails.length) { console.error(fails.join("\n")); process.exit(1); }
console.log("OK " + sel.length);
JS
WANT='{"superpowers":"전역","ponytail":"지역","playwright":"설치","gstack":"미설치","billion-context":"미설치","knowledge-work-plugins":"미설치"}'
out="$(node "$T/harness.js" "$T/picker.html" "$WANT" "$T/sel.json" 2>&1)" || fail "N8/N15/N4 screen: $out"

# names and numbers match manifest-setup.md
python3 -I -B - "$REPO_ROOT/manifest-setup.md" "$T/sel.json" <<'PY' || fail "N8 selections differ from manifest-setup.md headings"
import json, re, sys
kind, want = None, []
for line in open(sys.argv[1], encoding="utf-8"):
    if line.startswith("# 스킬"): kind = "skill"
    elif line.startswith("# 도구"): kind = "tool"
    elif line.startswith("# "): kind = None
    m = re.match(r"^## (\d+)\. (.+?)\s*$", line)
    if m and kind: want.append([kind, int(m.group(1)), m.group(2)])
sys.exit(0 if want == json.load(open(sys.argv[2])) else 1)
PY

# --- N4: "미설치" checked together with another value stops the build and names the item ---
setbox "$T/oh/manifest-setup.local.md" caveman 전역
set +e; out="$(build "$T/conflict.html")"; rc=$?; set -e
[ "$rc" != 0 ] || fail "N4 conflict: build exited 0"
[[ "$out" == *caveman* ]] || fail "N4 conflict: item name missing: $out"

# --- L4: esc() escapes quotes too (node runs the template's own esc) ---
node -e '
const html = require("fs").readFileSync(process.argv[1], "utf8");
const m = /function esc\(s\) \{[\s\S]*?\n\}/.exec(html);
if (!m) { console.error("esc not found"); process.exit(1); }
const esc = new Function(m[0] + "; return esc;")();
const got = esc("<b a=\"x\" b=\x27y\x27>&");
if (got !== "&lt;b a=&quot;x&quot; b=&#39;y&#39;&gt;&amp;") { console.error("esc gave " + got); process.exit(1); }
' "$T/picker.html" || fail "L4 esc does not escape quotes"

# --- file page has no server panel; server page has it and puts the nonce on the one executing script ---
python3 -I -B - "$REPO_ROOT" <<'PY' || fail "server panel render"
import importlib.util, sys
spec = importlib.util.spec_from_file_location("bp", sys.argv[1] + "/scripts/build-picker.py")
bp = importlib.util.module_from_spec(spec); spec.loader.exec_module(bp)
payload = bp.build_payload(None, None, claude_selected=True)
page = bp.render(payload)
for bad in ('id="srv"', 'id="dlg"', "fetch(", "location.hash", "sessionStorage", "nonce="):
    assert bad not in page, "file page has " + bad
payload["server"] = True
srv = bp.render(payload, "N0nce_-x")
assert srv.count('<script nonce="N0nce_-x">') == 1 and srv.count("<script>") == 0, "nonce script tag"
for need in ('id="srv"', 'id="dlg"', "textContent", 'role="alert"', 'role="status"'):
    assert need in srv, "server page lacks " + need
assert "innerHTML" not in srv.split("// ---- server panel")[1], "server panel uses innerHTML"
assert "onclick=" not in srv, "inline handler (CSP)"
PY

echo "PASS picker_build N3 N4 N8 N9 N15 L4 panel"
