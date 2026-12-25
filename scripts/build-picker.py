#!/usr/bin/env python3
"""Rebuild picker.html from manifest-setup.md and local setup files.

Reads checkboxes. Does not write setup files, does not run install.sh.
The HTML file embeds only each item's starting choice, never the setup files
or their paths. Regenerating this file picks up checkbox changes.

Called by the agent before showing the install picker (AGENTS.md step 2).
No other script calls it. install.sh does not.
"""

import html
import importlib.util
import json
import os
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PURPOSE = ROOT / "manifest-by-purpose.md"
OUT = ROOT / "picker.html"


def _load_selection():
    # By path: under python3 -I the script folder is not on sys.path.
    spec = importlib.util.spec_from_file_location("selection", Path(__file__).resolve().with_name("selection.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


# Setup parsing and choice rules live in selection.py only.
sel = _load_selection()
SAMPLE, read = sel.SAMPLE, sel.read
HOLD, CLAUDE_ONLY, SCOPE, CLAUDE_BOX = sel.HOLD, sel.CLAUDE_ONLY, sel.SCOPE, sel.CLAUDE_BOX
sections, checks_of, conflicts_of = sel.sections, sel.checks_of, sel.conflicts_of
status_for, allowed = sel.status_for, sel.allowed

RECOMMENDED = {"andrej-karpathy-skills", "superpowers", "graphify", "ponytail"}

FIELD = re.compile(r"^- \*\*(.+?)\*\*: ?(.*)$")
PURPOSE_ROW = re.compile(r"^\| ([^|]+) \| (스킬|도구) #(\d+) \|")
PURPOSE_HEAD = re.compile(r"^## (\d+)\. ")
GH = re.compile(r"https://github\.com/([^/\s)]+)/([^/\s)]+)")
GIST = re.compile(r"https://gist\.github\.com/([^/\s)]+)/([0-9a-f]+)")


def fields_of(body):
    fields = {}
    key = None
    for line in body.splitlines():
        m = FIELD.match(line)
        if m:
            key = m.group(1)
            fields[key] = m.group(2).strip()
            continue
        if key and line.startswith("  "):
            fields[key] += "\n" + line.strip()
        elif line.startswith("**설치 선택**") or line.startswith("---"):
            key = None
    return fields


def purpose_of(text):
    """name -> (category id, category title)."""
    cat = ("", "미분류")
    found = {}
    for line in text.splitlines():
        h = PURPOSE_HEAD.match(line)
        if h:
            title = re.sub(r"^## \d+\. ", "", line)
            cat = (h.group(1), title)
            continue
        row = PURPOSE_ROW.match(line)
        if row and row.group(1).strip() != "항목":
            found[row.group(1).strip()] = cat
    return found


README_NAMES = ("README.md", "readme.md", "README.ko.md", "README_KO.md", "SKILL.md")


def readme_text(folder, limit=24000):
    if not folder.is_dir():
        return ""
    for name in README_NAMES:
        path = folder / name
        if path.is_file():
            return path.read_text(encoding="utf-8", errors="replace")[:limit]
    return ""


def prose_bits(text):
    text = re.sub(r"(?s)^---\n.*?\n---\n", "", text or "")
    text = re.sub(r"(?is)<[^>]+>", " ", text)
    bits = []
    for line in text.splitlines():
        line = line.strip().strip("*").strip()
        if not line or line.startswith(("#", "|", "```", "!", "[", "<", "-", ">")):
            continue
        if len(line) < 40:
            continue
        bits.append(re.sub(r"\s+", " ", line))
        if len(bits) == 4:
            break
    return bits


def repo_copy(name, fields):
    store = Path(os.environ.get("OPENSKILL_STORE", ROOT / "works"))
    bits = prose_bits(readme_text(store / name))
    official = fields.get("공식 설명", "")
    reason = fields.get("선택 이유", "")
    benefit = fields.get("장점", "")
    why = " ".join(part for part in (official, bits[0] if bits else "") if part)
    gain = " ".join(part for part in (bits[1] if len(bits) > 1 else "", benefit) if part)
    if not why:
        why = reason
    if not gain:
        gain = reason
    return why, gain


def github(repo_field):
    text = repo_field or ""
    m = GH.search(text)
    if m:
        owner, repo = m.group(1), m.group(2)
        if repo.endswith(".git"):
            repo = repo[:-4]
        return f"https://github.com/{owner}/{repo}", f"{owner}/{repo}"
    g = GIST.search(text)
    if g:
        return f"https://gist.github.com/{g.group(1)}/{g.group(2)}", f"{g.group(1)}/gist"
    return "", ""


def license_of(*texts):
    blob = " ".join(texts)
    dual = re.search(r"라이선스는 ([A-Za-z0-9.+-]+)와 ([A-Za-z0-9.+-]+)", blob)
    if dual:
        return dual.group(1) + " / " + dual.group(2).rstrip(".")
    m = re.search(r"라이선스 ([A-Za-z0-9.+-]+)", blob)
    if m:
        return m.group(1).rstrip(".")
    if "LICENSE 파일이 없어" in blob or "라이선스는 확인하지 못했다" in blob:
        return "확인 못 함"
    return "문서에 없음"


def note_of(body):
    notes = []
    for line in body.splitlines():
        if line.startswith("> "):
            notes.append(line[2:].strip())
        elif notes and line.startswith(">"):
            notes.append(line[1:].strip())
        elif notes and not line.startswith(">"):
            break
    return " ".join(notes)


def locked_reason(name, claude_selected):
    if name in HOLD:
        return "설치 보류. 선택해도 설치하지 않는다."
    if name in CLAUDE_ONLY and not claude_selected:
        return "Claude를 고르지 않아 선택 불가."
    if name in SCOPE:
        return "허용된 범위만 고를 수 있다: " + " / ".join(SCOPE[name])
    return ""


# Server-mode pieces of the picker page (scripts/serve-picker.py). Plain strings, not f-strings.
SERVER_BAR = r"""<div class="srvbar" id="srv">
  <div class="tools" id="srv-tools" role="group" aria-labelledby="srv-tools-title"><span id="srv-tools-title">AI 툴</span></div>
  <p class="srv-proj" id="srv-proj"></p>
  <button type="button" class="key key-primary" id="srv-preview" disabled>미리보기</button>
  <button type="button" class="key" id="srv-last" hidden>마지막 작업 보기</button>
  <p class="srv-line" id="srv-warn" role="status"></p>
  <p class="srv-line" id="srv-status" role="status"></p>
  <p class="srv-line srv-err" id="srv-msg" role="alert"></p>
</div>"""

SERVER_DIALOG = r"""<dialog class="dlg" id="dlg" aria-labelledby="dlg-title">
  <h2 id="dlg-title" tabindex="-1">미리보기</h2>
  <div class="dlg-body">
    <p class="dlg-state" id="dlg-state" role="status"></p>
    <div id="dlg-detail"></div>
    <pre id="dlg-log" tabindex="0" aria-label="실행 로그" hidden></pre>
    <p class="srv-err" id="dlg-err" role="alert"></p>
  </div>
  <div class="dlg-foot" id="dlg-foot">
    <button type="button" class="key key-primary" id="dlg-install">이대로 설치</button>
    <button type="button" class="key" id="dlg-cancel">취소</button>
    <button type="button" class="key" id="dlg-close">닫기</button>
  </div>
</dialog>"""

SERVER_CSS = r"""
body.srv { display: flex; flex-direction: column; }
body.srv .top { height: auto; min-height: var(--bar-h); padding-block: var(--space-xs); }
body.srv .top { flex-wrap: wrap; }
body.srv .top p { white-space: normal; }
body.srv .top .brand { white-space: nowrap; }
body.srv .shell { flex: 1; height: auto; }
.srvbar {
  display: flex;
  flex-wrap: wrap;
  gap: var(--space-xs) var(--space-md);
  align-items: center;
  padding: var(--space-sm) var(--space-md);
  border-bottom: var(--rule-hair) solid var(--color-rule);
  background: var(--color-paper-2);
}
.tools { display: flex; flex-wrap: wrap; gap: var(--space-2xs) var(--space-md); align-items: center; min-width: 0; }
.tools > span { color: var(--color-ink-2); font: 500 var(--text-sm)/1.3 var(--font-display); }
.tool { display: inline-flex; align-items: center; gap: var(--space-2xs); min-height: 36px; font-size: var(--text-sm); cursor: pointer; }
.tool input { width: 18px; height: 18px; margin: 0; accent-color: var(--color-accent); }
.tool small { color: var(--color-muted); font-size: 0.8125rem; }
.tool.off { color: var(--color-muted); cursor: not-allowed; }
.srv-proj { margin: 0; color: var(--color-ink-2); font: 400 0.8125rem/1.4 var(--font-outlier); overflow-wrap: anywhere; }
.srv-line { margin: 0; flex-basis: 100%; color: var(--color-ink-2); font-size: var(--text-sm); }
.srv-line:empty, .srv-err:empty { display: none; }
.srv-err { margin: 0; color: var(--color-error); font-size: var(--text-sm); font-weight: 500; }
.key:disabled { opacity: 0.55; cursor: not-allowed; box-shadow: none; }
.dlg {
  width: min(56rem, calc(100% - 2 * var(--space-md)));
  max-height: calc(100vh - 2 * var(--space-md));
  max-height: calc(100dvh - 2 * var(--space-md));
  padding: 0;
  border: var(--rule-hair) solid var(--color-rule-2);
  border-radius: var(--radius-card);
  background: var(--color-paper);
  color: var(--color-ink);
}
.dlg[open] { display: flex; flex-direction: column; }
.dlg::backdrop { background: oklch(21% 0.028 262 / 0.45); }
.dlg h2 {
  margin: 0;
  padding: var(--space-sm) var(--space-md);
  background: var(--color-paper-2);
  border-bottom: var(--rule-hair) solid var(--color-rule);
  font: 500 var(--text-lg)/1.3 var(--font-display);
  letter-spacing: var(--tracking-display);
}
.dlg-body { flex: 1; min-height: 0; overflow: auto; padding: var(--space-md); }
.dlg-body > :first-child { margin-top: 0; }
.dlg-foot {
  display: flex;
  flex-wrap: wrap;
  gap: var(--space-xs);
  padding: var(--space-sm) var(--space-md);
  border-top: var(--rule-hair) solid var(--color-rule);
  background: var(--color-paper-2);
}
.dlg-foot [hidden], .dlg-foot[hidden] { display: none; }
.dlg-state { margin: 0; font: 500 var(--text-md)/1.4 var(--font-display); overflow-wrap: anywhere; }
.dlg-state.ok { color: var(--color-ok); }
.dlg-state.bad { color: var(--color-error); }
#dlg-detail p, #dlg-detail li { margin: var(--space-xs) 0 0; font-size: var(--text-sm); overflow-wrap: anywhere; }
#dlg-detail ul { margin: var(--space-xs) 0 0; padding-left: 1.25rem; }
.chg { width: 100%; margin-top: var(--space-sm); border-collapse: collapse; font-size: var(--text-sm); }
.chg th, .chg td { padding: 6px var(--space-xs); border-bottom: var(--rule-hair) solid var(--color-rule); text-align: left; vertical-align: top; word-break: keep-all; overflow-wrap: break-word; }
.chg td:nth-child(2) { white-space: nowrap; }
.chg th { color: var(--color-muted); font: 500 var(--text-sm)/1.3 var(--font-display); }
.dlg pre {
  margin: var(--space-sm) 0 0;
  max-height: 40vh;
  overflow: auto;
  padding: var(--space-sm);
  border-radius: var(--radius-input);
  background: var(--color-graphite);
  color: var(--color-graphite-ink);
  font: 400 0.8125rem/1.5 var(--font-outlier);
  white-space: pre-wrap;
  overflow-wrap: anywhere;
}
@media (max-width: 60rem) {
  body.srv { display: block; }
}
"""

SERVER_JS = r"""
// ---- server panel: preview, install, progress. Only the server page carries this. ----
const POLL_MS = 1000;
const TOKEN_KEY = "openskill-token";
const JOB_LABEL = {succeeded: "성공", needs_check: "확인 필요", failed: "실패", running: "설치 중"};
const srv = {token: "", loaded: false, busy: false, plan: "", job: "", timer: 0,
  tools: [], checked: new Set(), initialChecked: [], initial: {}, manual: []};
let dlgMode = "";
const $ = id => document.getElementById(id);
const dlg = $("dlg");
const GLOBAL_VALUES = ["전역", "설치"];

function el(tag, text, cls) {
  const e = document.createElement(tag);
  if (text !== undefined) e.textContent = text;
  if (cls) e.className = cls;
  return e;
}
function setText(id, text) {
  const node = $(id);
  if (node.textContent !== (text || "")) node.textContent = text || "";
}
function showErr(text) { setText(dlg.open ? "dlg-err" : "srv-msg", text); }
function clearErr() { setText("srv-msg", ""); setText("dlg-err", ""); }

function takeToken() {
  const m = /(?:^|[#&])t=([^&]+)/.exec(location.hash);
  if (m) {
    sessionStorage.setItem(TOKEN_KEY, decodeURIComponent(m[1]));
    history.replaceState(null, "", location.pathname + location.search);
  }
  return sessionStorage.getItem(TOKEN_KEY) || "";
}

async function api(path, body) {
  let res;
  try {
    res = await fetch(path, {
      method: body ? "POST" : "GET",
      headers: body ? {"X-Token": srv.token, "Content-Type": "application/json"} : {"X-Token": srv.token},
      body: body ? JSON.stringify(body) : undefined
    });
  } catch (e) {
    throw {offline: true, message: "서버 연결 끊김. 내려받기는 그대로 쓸 수 있다."};
  }
  let json = null;
  try { json = await res.json(); } catch (e) { json = null; }
  if (!res.ok) throw {status: res.status, error: json && json.error, message: (json && json.message) || ("HTTP " + res.status)};
  return json;
}

function fail(e) {
  if (e.status === 403) {
    sessionStorage.removeItem(TOKEN_KEY);
    srv.token = "";
    srv.loaded = false;
    showErr("토큰이 맞지 않는다. 서버를 띄운 터미널의 시작 줄에 있는 열기 파일을 다시 연다.");
  } else {
    showErr(e.message || "알 수 없는 오류");
  }
  refreshControls();
}

function refreshControls() {
  $("srv-preview").disabled = !(srv.loaded && srv.token) || srv.busy;
  $("save").disabled = !srv.loaded;
}
function setBusy(on, text) {
  srv.busy = on;
  setText("srv-status", text);
  refreshControls();
}

function toolsChecked() { return srv.tools.filter(t => srv.checked.has(t.name)).map(t => t.name); }
function sameList(a, b) { return a.length === b.length && a.every((x, i) => x === b[i]); }
function globalChanged() {
  return !sameList(toolsChecked(), srv.initialChecked)
    || data.items.some(it => srv.initial[keyOf(it)] !== it.current
      && (GLOBAL_VALUES.includes(it.current) || GLOBAL_VALUES.includes(srv.initial[keyOf(it)])));
}
function updateWarn() {
  setText("srv-warn", srv.loaded && globalChanged()
    ? "전역 스킬·도구·AI 툴을 바꾸면 모든 프로젝트에 영향이 있다." : "");
}

function applyClaudeLock() {
  const claude = srv.tools.find(t => t.name === "Claude");
  claudeOff = !!claude && !srv.checked.has("Claude");
  if (claudeOff) data.items.forEach(it => { if (it.claudeOnly && it.choices.includes("미설치")) it.current = "미설치"; });
}

function drawTools() {
  const box = $("srv-tools");
  box.replaceChildren(box.firstElementChild);
  srv.tools.forEach(t => {
    const label = el("label", undefined, t.installed ? "tool" : "tool off");
    const input = document.createElement("input");
    input.type = "checkbox";
    input.checked = srv.checked.has(t.name);
    input.disabled = !t.installed;
    input.addEventListener("change", () => {
      if (input.checked) srv.checked.add(t.name); else srv.checked.delete(t.name);
      if (t.name === "Claude") applyClaudeLock();
      draw();
    });
    label.append(input, el("span", t.name));
    if (!t.installed) label.append(el("small", "설치 안 됨"));
    box.append(label);
  });
}

async function loadState() {
  const s = await api("/api/state");
  srv.tools = s.tools;
  srv.checked = new Set(s.tools.filter(t => t.installed && s.selectedTools.includes(t.name)).map(t => t.name));
  srv.initialChecked = toolsChecked();
  data.items.forEach(it => {
    const v = s.current[it.name];
    if (v !== undefined && it.choices.includes(v)) it.current = v;
    srv.initial[keyOf(it)] = it.current;
  });
  applyClaudeLock();
  srv.loaded = true;
  setText("srv-proj", "프로젝트 " + s.project);
  drawTools();
  draw();
  refreshControls();
  return s;
}

// A new mode resets the dialog and puts focus on its title; the same mode only refreshes it.
function openDlg(title, mode) {
  $("dlg-detail").replaceChildren();
  if (dlg.open && dlgMode === mode) return;
  dlgMode = mode;
  setText("dlg-title", title);
  setText("dlg-state", "");
  setText("dlg-err", "");
  $("dlg-state").className = "dlg-state";
  $("dlg-log").hidden = true;
  if (!dlg.open) dlg.showModal();
  $("dlg-title").focus();
}
function setButtons(install, cancel, close) {
  $("dlg-install").hidden = !install;
  $("dlg-cancel").hidden = !cancel;
  $("dlg-close").hidden = !close;
  $("dlg-foot").hidden = !(install || cancel || close);
}
function closeDlg() { dlgMode = ""; if (dlg.open) dlg.close(); }
function setLog(text) {
  const log = $("dlg-log");
  const stick = log.hidden || log.scrollTop + log.clientHeight >= log.scrollHeight - 8;
  log.hidden = false;
  log.textContent = text;
  if (stick) log.scrollTop = log.scrollHeight;
}

function kindLabel(kind) { return kind === "skill" ? "스킬" : "도구"; }
function planTable(changes) {
  const table = el("table", undefined, "chg");
  const head = el("tr");
  ["항목", "바뀜", "비고"].forEach(h => head.append(el("th", h)));
  table.append(head);
  changes.forEach(c => {
    const row = el("tr");
    const notes = [];
    if (c.manual) notes.push("수동 필요");
    if (c.claudePlugin) notes.push("훅 포함 플러그인");
    row.append(el("td", kindLabel(c.kind) + " " + c.number + " " + c.name), el("td", c.from + " → " + c.to), el("td", notes.join(", ")));
    table.append(row);
  });
  return table;
}

function showPlan(r) {
  srv.plan = r.plan || "";
  srv.manual = r.changes.filter(c => c.manual).map(c => c.name);
  openDlg("미리보기", "plan");
  const detail = $("dlg-detail");
  const state = $("dlg-state");
  if (!r.plan) {
    state.textContent = "미리보기 실패 (install.sh --dry-run exit " + r.exit + ")." + (r.restored ? " 설정 파일을 원래대로 되돌렸다." : "");
    state.className = "dlg-state bad";
    setButtons(false, false, true);
  } else {
    const minutes = Math.max(1, Math.round(r.expiresIn / 60));
    state.textContent = "바뀌는 항목 " + r.changes.length + "개. 설정 파일은 이미 써 두었다. 이대로 설치를 누르지 않고 " + minutes + "분이 지나거나 취소하면 되돌린다.";
    setButtons(true, true, false);
  }
  detail.append(el("p", "AI 툴: " + (r.tools.from.join(", ") || "없음") + " → " + (r.tools.to.join(", ") || "없음")));
  const wide = !sameList(r.tools.from, r.tools.to)
    || r.changes.some(c => GLOBAL_VALUES.includes(c.from) || GLOBAL_VALUES.includes(c.to));
  if (wide) detail.append(el("p", "전역 설정이 바뀐다. 모든 프로젝트에 영향이 있다."));
  if (r.changes.length) detail.append(planTable(r.changes)); else detail.append(el("p", "바뀌는 항목이 없다."));
  setLog(r.log);
}

async function preview() {
  clearErr();
  $("srv-last").hidden = true;
  if (!srv.checked.size) { showErr("AI 툴을 하나 이상 고른다."); return; }
  setBusy(true, "미리보기를 만드는 중. 설정 파일을 쓰고 dry-run을 실행한다.");
  try {
    showPlan(await api("/api/plan", selectionBody()));
    setBusy(false, "");
  } catch (e) {
    setBusy(false, "");
    fail(e);
  }
}

async function cancelPlan() {
  $("dlg-cancel").disabled = true;
  try {
    const r = await api("/api/cancel", {plan: srv.plan});
    srv.plan = "";
    closeDlg();
    setText("srv-status", r.message || (r.restored ? "미리보기를 되돌렸다." : "되돌릴 것이 없었다."));
  } catch (e) {
    fail(e);
  } finally {
    $("dlg-cancel").disabled = false;
  }
}

function showJob(j) {
  openDlg("설치", "job");
  const state = $("dlg-state");
  state.textContent = JOB_LABEL[j.state] + (j.state === "running" ? "…" : " (exit " + j.exit + ")");
  state.className = "dlg-state" + (j.state === "succeeded" ? " ok" : j.state === "running" ? "" : " bad");
  setButtons(false, false, j.state !== "running");
  const detail = $("dlg-detail");
  if (j.state !== "running") {
    if (j.run) detail.append(el("p", "실행 기록: " + j.run));
    if (j.verdict.length) {
      const ul = el("ul");
      j.verdict.forEach(v => ul.append(el("li", (v.level === "stop" ? "멈춤: " : "경고: ") + v.line.trim())));
      detail.append(ul);
    }
    if (srv.manual.length && j.state !== "failed") detail.append(el("p", "수동 필요: " + srv.manual.join(", ")));
    if (j.log.includes("STALE")) detail.append(el("p", "STALE 링크가 남았다. 웹에서는 지우지 않는다. 터미널에서 install.sh --prune으로 지운다."));
  }
  setLog(j.log);
}

async function poll() {
  try {
    const j = await api("/api/job?id=" + encodeURIComponent(srv.job));
    clearErr();
    showJob(j);
    if (j.state === "running") { srv.timer = setTimeout(poll, POLL_MS); return; }
    setBusy(false, "");
    await loadState();
    setText("srv-status", "작업 " + JOB_LABEL[j.state] + ". 화면의 선택을 설정 파일에서 다시 읽었다.");
  } catch (e) {
    fail(e);
    if (e.offline || e.status >= 500) srv.timer = setTimeout(poll, POLL_MS);
  }
}

async function install() {
  const plan = srv.plan;
  srv.plan = "";
  setButtons(false, false, false);
  setText("dlg-err", "");
  setBusy(true, "설치를 시작하는 중.");
  try {
    const r = await api("/api/install", {plan});
    srv.job = r.job;
    setText("srv-status", "설치 중.");
    poll();
  } catch (e) {
    const gone = e.error === "no_plan" || e.error === "setup_changed";
    if (gone) {
      setText("dlg-state", "이 미리보기는 더 쓸 수 없다. 닫고 다시 미리보기를 한다.");
      $("dlg-state").className = "dlg-state bad";
    } else {
      srv.plan = plan;
    }
    setBusy(false, "");
    setButtons(!!srv.plan, !!srv.plan, !srv.plan);
    fail(e);
  }
}

async function resumeJob(id) {
  try {
    const j = await api("/api/job?id=" + encodeURIComponent(id));
    srv.job = id;
    if (j.state === "running") { setBusy(true, "설치 중."); showJob(j); srv.timer = setTimeout(poll, POLL_MS); return; }
    setText("srv-status", "마지막 작업: " + JOB_LABEL[j.state] + ".");
    $("srv-last").hidden = false;
  } catch (e) {
    if (e.status !== 404) fail(e);
  }
}

$("srv-preview").addEventListener("click", preview);
$("srv-last").addEventListener("click", () => poll());
$("dlg-install").addEventListener("click", install);
$("dlg-cancel").addEventListener("click", cancelPlan);
$("dlg-close").addEventListener("click", closeDlg);
// Esc cancels a preview. It never closes the dialog while a job runs.
dlg.addEventListener("cancel", event => {
  event.preventDefault();
  if ($("dlg-cancel").disabled || (srv.busy && !srv.plan)) return;
  if (srv.plan) cancelPlan(); else closeDlg();
});
afterDraw = updateWarn;
toolsForBody = toolsChecked;

(async function startServerPanel() {
  srv.token = takeToken();
  if (!srv.token) {
    showErr("토큰이 없다. 서버를 띄운 터미널의 시작 줄에 있는 열기 파일을 다시 연다.");
    return;
  }
  try {
    const s = await loadState();
    if (s.job) await resumeJob(s.job);
  } catch (e) {
    fail(e);
  }
})();
refreshControls();
"""


SAVE_BUTTON_FILE = '<button type="button" class="key key-primary" id="save">이 선택으로 설치</button>'
# The server page installs with 미리보기; this button only downloads the file for the terminal path.
SAVE_BUTTON_SERVER = '<button type="button" class="key" id="save" disabled>선택 파일 내려받기</button>'


def render(data, nonce=None):
    """The picker page. data["server"] truthy adds the server panel (scripts/serve-picker.py);
    nonce goes on the one executing <script> for that server's CSP."""
    blob = json.dumps(data, ensure_ascii=False).replace("<", "\\u003c")
    generated = html.escape(data["generated"])
    server = bool(data.get("server"))
    script_tag = f'<script nonce="{html.escape(nonce, quote=True)}">' if nonce else "<script>"
    if server:
        description = "스킬과 도구의 설치 범위를 고르고, 서버에서 미리보기를 거쳐 설치하는 화면."
        top_note = f"상태 {generated}. 미리보기는 설정 파일을 임시로 쓰고, 설치는 이대로 설치를 눌러야 시작한다."
    else:
        description = "스킬과 도구의 설치 범위를 고르고 JSON으로 내려받는 화면. 설정 파일은 쓰지 않는다."
        top_note = f"상태 {generated}. 이 화면은 설정 파일을 쓰지 않고 설치를 실행하지 않는다."
    return f"""<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="description" content="{description}">
<title>설치 선택</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Familjen+Grotesk:wght@500;600&family=IBM+Plex+Sans:wght@400;500&family=JetBrains+Mono:wght@400;500&display=swap">
<style>
/* Hallmark · shape: app screen · genre: modern-minimal · theme: Cobalt (2/3, seed install-picker-coding-agent-013a) · redesign: full · v2.0.0
 * critique: 20/50/30 panes, category rail, choice boxes, detail pane
 * waive 23: accent wash marks the open row
 * answered 4: one primary key
 */
:root {{
  --color-paper: oklch(98.6% 0.005 250);
  --color-paper-2: oklch(96.2% 0.008 252);
  --color-paper-3: oklch(93% 0.011 252);
  --color-ink: oklch(21% 0.028 262);
  --color-ink-2: oklch(36% 0.022 260);
  --color-muted: oklch(50% 0.018 258);
  --color-rule: oklch(90% 0.009 252);
  --color-rule-2: oklch(83% 0.012 252);
  --color-graphite: oklch(21% 0.024 262);
  --color-graphite-ink: oklch(93% 0.010 250);
  --color-graphite-muted: oklch(69% 0.022 256);
  --color-accent: oklch(52% 0.19 258);
  --color-accent-wash: oklch(95% 0.028 256);
  --color-accent-ink: oklch(98.6% 0.005 250);
  --color-focus: oklch(52% 0.19 258);
  --color-accent-edge: oklch(39% 0.16 260);
  --color-key-face: oklch(99.4% 0.003 250);
  --color-key-edge: oklch(80% 0.016 254);
  --color-error: oklch(48% 0.16 25);
  --color-ok: oklch(42% 0.09 155);
  --font-display: "Familjen Grotesk", system-ui, sans-serif;
  --font-body: "IBM Plex Sans", system-ui, sans-serif;
  --font-outlier: "JetBrains Mono", ui-monospace, monospace;
  --text-sm: 0.875rem;
  --text-md: 1rem;
  --text-lg: 1.125rem;
  --space-2xs: 4px;
  --space-xs: 8px;
  --space-sm: 12px;
  --space-md: 16px;
  --space-lg: 24px;
  --radius-card: 8px;
  --radius-input: 6px;
  --cut-l: 16px;
  --rule-hair: 1px;
  --shadow-key: 0 3px 0 0 var(--color-key-edge), inset 0 1px 0 oklch(100% 0 0 / 0.9);
  --shadow-key-accent: 0 3px 0 0 var(--color-accent-edge), inset 0 1px 0 oklch(100% 0 0 / 0.22);
  --shadow-key-press: inset 0 1px 2px oklch(21% 0.028 262 / 0.14);
  --tracking-display: -0.028em;
  --dur-micro: 120ms;
  --ease-out: cubic-bezier(0.2, 0, 0, 1);
  --bar-h: 52px;
}}
* {{ box-sizing: border-box; }}
html, body {{ height: 100%; overflow: hidden; }}
body {{
  margin: 0;
  color: var(--color-ink);
  background: var(--color-paper);
  font: 400 var(--text-md)/1.5 var(--font-body);
  font-synthesis: none;
}}
::selection {{ background: var(--color-accent-wash); color: var(--color-ink); }}
html {{ scrollbar-color: var(--color-rule-2) var(--color-paper); caret-color: var(--color-accent); }}
:focus-visible {{ outline: 2px solid var(--color-focus); outline-offset: 2px; }}
.top {{
  display: flex;
  align-items: center;
  gap: var(--space-md);
  height: var(--bar-h);
  padding: 0 var(--space-md);
  border-bottom: var(--rule-hair) solid var(--color-rule);
}}
.brand {{ margin: 0; font: 600 var(--text-lg)/1 var(--font-display); letter-spacing: var(--tracking-display); }}
.top p {{ margin: 0; color: var(--color-ink-2); font-size: var(--text-sm); min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }}
.shell {{
  display: grid;
  grid-template-columns: 1.5fr 6fr 4fr;
  height: calc(100% - var(--bar-h));
  min-height: 0;
}}
.pane {{
  min-width: 0;
  min-height: 0;
  overflow: auto;
  border-right: var(--rule-hair) solid var(--color-rule);
}}
.pane:last-child {{ border-right: 0; }}
.pane h2 {{
  position: sticky;
  top: 0;
  z-index: 1;
  margin: 0;
  padding: var(--space-sm) var(--space-md);
  background: var(--color-paper-2);
  border-bottom: var(--rule-hair) solid var(--color-rule);
  color: var(--color-muted);
  font: 500 var(--text-sm)/1.3 var(--font-display);
}}
#cats h2, #list-title {{ font: 500 var(--text-sm)/1.3 var(--font-display); }}
.cat {{
  display: block;
  width: 100%;
  text-align: left;
  border: 0;
  border-bottom: var(--rule-hair) solid var(--color-rule);
  background: var(--color-paper);
  color: var(--color-ink);
  font: 500 var(--text-sm)/1.35 var(--font-display);
  padding: var(--space-sm) var(--space-md);
  cursor: pointer;
}}
.cat[aria-current="true"] {{
  background: var(--color-accent-wash);
  color: var(--color-accent);
}}
.filters {{
  display: grid;
  gap: var(--space-xs);
  padding: var(--space-sm) var(--space-md);
  border-bottom: var(--rule-hair) solid var(--color-rule);
}}
.filter-row {{ display: flex; flex-wrap: wrap; gap: var(--space-2xs); align-items: center; }}
.filter-row span {{ color: var(--color-ink-2); font: 500 var(--text-sm)/1.3 var(--font-display); margin-right: var(--space-2xs); }}
.filter-row input[type="search"] {{
  flex: 1 1 12rem;
  min-width: 0;
  min-height: 36px;
  padding: 6px var(--space-xs);
  border: var(--rule-hair) solid var(--color-rule-2);
  border-radius: var(--radius-input);
  background: var(--color-paper);
  color: var(--color-ink);
  font: 400 var(--text-sm)/1.2 var(--font-body);
}}
.item {{
  width: 100%;
  display: block;
  text-align: left;
  border: 0;
  border-bottom: var(--rule-hair) solid var(--color-rule);
  background: var(--color-paper);
  color: inherit;
  font: inherit;
  padding: var(--space-sm) var(--space-md);
  cursor: pointer;
}}
.item[aria-current="true"] {{ background: var(--color-accent-wash); }}
.item-head {{ display: flex; justify-content: space-between; gap: var(--space-sm); align-items: baseline; }}
.item .name {{ font: 500 var(--text-md)/1.3 var(--font-display); letter-spacing: var(--tracking-display); overflow-wrap: anywhere; }}
.mark {{
  display: inline-block;
  margin-left: var(--space-2xs);
  padding: 1px 6px;
  border: var(--rule-hair) solid var(--color-accent);
  color: var(--color-accent);
  font: 500 0.75rem/1.4 var(--font-display);
  vertical-align: 1px;
}}
.slug {{ display: block; margin-top: 2px; color: var(--color-ink-2); font: 400 0.8125rem/1.4 var(--font-outlier); overflow-wrap: anywhere; }}
a {{ color: var(--color-accent); text-underline-offset: 0.2em; }}
.boxes {{ display: flex; flex-wrap: wrap; gap: var(--space-2xs); margin-top: var(--space-xs); }}
.box {{
  min-height: 36px;
  min-width: 4.5rem;
  padding: 6px var(--space-xs);
  border: var(--rule-hair) solid var(--color-rule-2);
  border-radius: var(--radius-input);
  background: var(--color-key-face);
  color: var(--color-ink);
  font: 500 var(--text-sm)/1.2 var(--font-display);
  cursor: pointer;
}}
.choice-path {{ margin: var(--space-2xs) 0 0; color: var(--color-muted); font: 400 0.8125rem/1.4 var(--font-outlier); overflow-wrap: anywhere; }}
.box[aria-pressed="true"] {{
  background: var(--color-accent);
  border-color: var(--color-accent-edge);
  color: var(--color-accent-ink);
}}
.box:disabled {{ opacity: 0.55; cursor: not-allowed; }}
.reason {{ margin: var(--space-xs) 0 0; color: var(--color-ink-2); font-size: var(--text-sm); }}
.list-pane {{ display: flex; flex-direction: column; overflow: hidden; }}
.list-scroll {{ flex: 1; min-height: 0; overflow: auto; }}
.list-foot {{
  display: flex;
  flex-wrap: wrap;
  gap: var(--space-xs);
  align-items: center;
  padding: var(--space-sm) var(--space-md);
  border-top: var(--rule-hair) solid var(--color-rule);
  background: var(--color-paper-2);
}}
.detail {{ padding: var(--space-md); }}
.detail h3 {{ margin: 0 0 var(--space-xs); font: 500 var(--text-md)/1.3 var(--font-display); letter-spacing: var(--tracking-display); }}
.detail h4 {{ margin: var(--space-sm) 0 0; font: 500 var(--text-md)/1.3 var(--font-display); color: var(--color-ink); }}
.detail .facts p, .detail p {{ margin: var(--space-2xs) 0 0; font: 400 var(--text-sm)/1.5 var(--font-body); white-space: pre-wrap; }}
.keys {{ display: flex; gap: var(--space-xs); margin-top: var(--space-md); }}
.key {{
  position: relative;
  min-height: 36px;
  padding: 0 var(--space-md);
  border: var(--rule-hair) solid var(--color-rule-2);
  border-radius: var(--radius-input);
  background: var(--color-key-face);
  color: var(--color-ink);
  font: 500 var(--text-sm)/1 var(--font-display);
  box-shadow: var(--shadow-key);
  cursor: pointer;
}}
.key::before {{ content: ""; position: absolute; inset: -4px; }}
.key-primary {{ background: var(--color-accent); border-color: var(--color-accent-edge); color: var(--color-accent-ink); box-shadow: var(--shadow-key-accent); }}
.key:active {{ box-shadow: var(--shadow-key-press); }}
.empty, .status {{ color: var(--color-ink-2); font-size: var(--text-sm); }}
.path-note {{ margin: 0; color: var(--color-muted); font-size: var(--text-md); }}
@media (max-width: 60rem) {{
  html, body {{ overflow: auto; }}
  .shell {{ grid-template-columns: 1fr; height: auto; }}
  .pane {{ border-right: 0; border-bottom: var(--rule-hair) solid var(--color-rule); overflow: visible; }}
}}
@media (prefers-reduced-motion: reduce) {{
  .key {{ transition: none; }}
}}
{SERVER_CSS if server else ""}
</style>
</head>
<body{' class="srv"' if server else ''}>
<header class="top">
  <p class="brand">설치 선택</p>
  <p>{top_note}</p>
</header>
{SERVER_BAR if server else ""}
<div class="shell">
  <nav class="pane" id="cats" aria-label="용도"></nav>
  <section class="pane list-pane" aria-labelledby="list-title">
    <h2 id="list-title">스킬 목록</h2>
    <form class="filters" role="search" id="filters">
      <div class="filter-row">
        <label for="q"><span>검색</span></label>
        <input type="search" id="q" placeholder="이름, 저장소, 용도, 설명" autocomplete="off">
      </div>
      <div class="filter-row" id="kind" role="group" aria-label="종류">
        <span>종류</span>
        <button type="button" class="box" data-value="" aria-pressed="true">전체</button>
        <button type="button" class="box" data-value="skill" aria-pressed="false">스킬</button>
        <button type="button" class="box" data-value="tool" aria-pressed="false">도구</button>
      </div>
      <div class="filter-row" id="st" role="group" aria-label="상태">
        <span>상태</span>
        <button type="button" class="box" data-value="" aria-pressed="true">전체</button>
        <button type="button" class="box" data-value="전역" aria-pressed="false">전역</button>
        <button type="button" class="box" data-value="지역" aria-pressed="false">지역</button>
        <button type="button" class="box" data-value="설치" aria-pressed="false">설치</button>
        <button type="button" class="box" data-value="미설치" aria-pressed="false">미설치</button>
        <button type="button" class="box" data-value="선택 불가" aria-pressed="false">선택 불가</button>
      </div>
      <div class="filter-row" id="rec" role="group" aria-label="추천">
        <span>추천</span>
        <button type="button" class="box" data-value="" aria-pressed="true">전체</button>
        <button type="button" class="box" data-value="yes" aria-pressed="false">필수 추천</button>
      </div>
    </form>
    <div class="list-scroll">
      <div id="list"></div>
      <p class="empty" id="empty" hidden>이 필터에 맞는 항목이 없다.</p>
    </div>
    <div class="list-foot">
      <button type="button" class="key" id="reset">모두 미설치로</button>
      {SAVE_BUTTON_SERVER if server else SAVE_BUTTON_FILE}
      <p class="status" id="save-status" role="status"></p>
    </div>
  </section>
  <aside class="pane" aria-labelledby="detail-title">
    <h2 id="detail-title">세부 설명</h2>
    <div class="detail" id="detail">
      <p class="empty">가운데 목록에서 항목을 고른다.</p>
    </div>
  </aside>
</div>
{SERVER_DIALOG if server else ""}
<script id="data" type="application/json">{blob}</script>
{script_tag}
const data = JSON.parse(document.getElementById("data").textContent);
const SETUP_FILE = {{"전역": "~/.openskill-install/manifest-setup.local.md", "설치": "~/.openskill-install/manifest-setup.local.md", "지역": "<프로젝트>/manifest-setup.local.md"}};
const cats = document.getElementById("cats");
const list = document.getElementById("list");
const detail = document.getElementById("detail");
const empty = document.getElementById("empty");
let catId = "";
let openKey = "";
// Hooks the server panel sets. Without it they stay inert (file:// page).
let claudeOff = false;
let afterDraw = () => {{}};
let toolsForBody = null;

function esc(s) {{
  return String(s || "").replace(/[&<>"']/g, c => ({{"&":"&amp;","<":"&lt;",">":"&gt;","\\"":"&quot;","'":"&#39;"}}[c]));
}}
function keyOf(it) {{ return it.kind + ":" + it.number + ":" + it.name; }}
function lockedNow(it) {{ return claudeOff && it.claudeOnly; }}
function lockedText(it) {{ return it.locked || (lockedNow(it) ? "Claude를 고르지 않아 선택 불가." : ""); }}

function addCat(id, title, count) {{
  const b = document.createElement("button");
  b.type = "button";
  b.className = "cat";
  b.dataset.id = id;
  b.textContent = title + " " + count;
  b.addEventListener("click", () => {{ catId = id; draw(); }});
  cats.appendChild(b);
}}

function buildCats() {{
  cats.replaceChildren();
  const h = document.createElement("h2");
  h.textContent = "용도";
  cats.appendChild(h);
  const seen = new Map();
  data.items.forEach(it => {{
    if (!seen.has(it.categoryId)) seen.set(it.categoryId, {{ title: it.category, n: 0 }});
    seen.get(it.categoryId).n += 1;
  }});
  addCat("", "전체", data.items.length);
  [...seen.entries()].sort((a, b) => Number(a[0]) - Number(b[0])).forEach(([id, row]) => {{
    addCat(id, id + ". " + row.title, row.n);
  }});
}}

function choiceLabel(it, choice) {{
  return choice;
}}

// Every space-separated word must appear somewhere in the item's text (case ignored).
function matchesQuery(it, q) {{
  const words = String(q || "").toLowerCase().split(/\\s+/).filter(Boolean);
  if (!words.length) return true;
  const hay = [it.name, it.slug, it.repo, it.category, it.reason, it.official, String(it.number)]
    .join(" ").toLowerCase();
  return words.every(w => hay.includes(w));
}}

function boxValue(group) {{
  const on = group.querySelector('[aria-pressed="true"]');
  return on ? on.dataset.value : "";
}}

function drawDetail(it) {{
  if (!it) {{
    detail.innerHTML = "<p class=\\"empty\\">가운데 목록에서 항목을 고른다.</p>";
    return;
  }}
  const gh = it.github
    ? "<p><a href=\\"" + esc(it.github) + "\\">" + esc(it.slug || it.name) + "</a></p>"
    : "<p>" + esc(it.repo || "링크 없음") + "</p>";
  detail.innerHTML = "<h3>" + esc(it.name) + "</h3>"
    + (it.recommended ? "<p class=\\"mark\\">필수 설치 추천</p>" : "")
    + "<p>" + (it.kind === "skill" ? "스킬" : "도구") + " " + it.number + " · " + esc(it.category) + " · " + esc(it.current) + "</p>"
    + gh
    + (lockedText(it) ? "<p>" + esc(lockedText(it)) + "</p>" : "")
    + (it.note ? "<p>" + esc(it.note) + "</p>" : "")
    + "<div class=\\"facts\\">"
    + "<h4>왜 설치하는가</h4><p>" + esc(it.why) + "</p>"
    + "<h4>설치하면</h4><p>" + esc(it.gain) + "</p>"
    + "<h4>장점</h4><p>" + esc(it.benefit) + "</p>"
    + "<h4>주의</h4><p>" + esc(it.caution) + "</p>"
    + "<h4>설치 방법</h4><p>" + esc(it.install) + "</p>"
    + "<h4>공식 설명</h4><p>" + esc(it.official) + "</p>"
    + "<h4>라이선스</h4><p>" + esc(it.license) + "</p>"
    + "</div>";
}}

function draw() {{
  const kk = boxValue(document.getElementById("kind"));
  const sk = boxValue(document.getElementById("st"));
  const rec = boxValue(document.getElementById("rec"));
  const q = document.getElementById("q").value;
  cats.querySelectorAll(".cat").forEach(b => b.setAttribute("aria-current", b.dataset.id === catId ? "true" : "false"));
  const rows = data.items.filter(it => {{
    if (catId && it.categoryId !== catId) return false;
    if (kk && it.kind !== kk) return false;
    if (sk && it.current !== sk) return false;
    if (rec === "yes" && !it.recommended) return false;
    return matchesQuery(it, q);
  }});
  if (!rows.some(it => keyOf(it) === openKey)) openKey = rows[0] ? keyOf(rows[0]) : "";
  list.replaceChildren();
  rows.forEach(it => {{
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "item";
    btn.setAttribute("aria-current", keyOf(it) === openKey ? "true" : "false");
    const boxes = it.choices.length && !lockedNow(it)
      ? it.choices.map(c => {{
          const on = c === it.current;
          return "<span class=\\"box\\" role=\\"button\\" tabindex=\\"0\\" data-choice=\\"" + esc(c) + "\\" aria-pressed=\\"" + (on ? "true" : "false") + "\\">"
            + esc(choiceLabel(it, c)) + "</span>";
        }}).join("")
      : "<span class=\\"box\\" aria-pressed=\\"true\\" disabled>선택 불가</span>";
    const mark = it.recommended ? "<span class=\\"mark\\">필수 설치 추천</span>" : "";
    btn.innerHTML = "<span class=\\"item-head\\"><span class=\\"name\\">" + esc(it.name) + mark + "</span><span>"
      + (it.kind === "skill" ? "스킬" : "도구") + " " + it.number + "</span></span>"
      + (it.github ? "<span class=\\"slug\\">" + esc(it.slug || it.name) + "</span>" : "")
      + "<span class=\\"boxes\\">" + boxes + "</span>"
      + (SETUP_FILE[it.current]
        ? "<p class=\\"choice-path\\">" + esc(it.current) + " " + esc(SETUP_FILE[it.current]) + "</p>" : "")
      + "<p class=\\"reason\\">" + esc(it.reason) + "</p>";
    btn.addEventListener("click", event => {{
      const box = event.target.closest(".box");
      if (box && box.dataset.choice && it.choices.includes(box.dataset.choice) && !lockedNow(it)) {{
        it.current = box.dataset.choice;
      }}
      openKey = keyOf(it);
      draw();
    }});
    list.appendChild(btn);
  }});
  empty.hidden = rows.length !== 0;
  document.getElementById("list-title").textContent = "스킬 목록 " + rows.length;
  drawDetail(rows.find(it => keyOf(it) === openKey));
  afterDraw();
}}

function wireBoxes(group) {{
  group.addEventListener("click", event => {{
    const box = event.target.closest(".box");
    if (!box || !group.contains(box)) return;
    group.querySelectorAll(".box").forEach(b => b.setAttribute("aria-pressed", b === box ? "true" : "false"));
    draw();
  }});
}}
// The choice boxes are focusable spans inside a button: Enter and Space press them.
list.addEventListener("keydown", event => {{
  const box = event.target.closest && event.target.closest(".box[role=button]");
  if (!box || (event.key !== "Enter" && event.key !== " ")) return;
  event.preventDefault();
  box.click();
}});
wireBoxes(document.getElementById("kind"));
wireBoxes(document.getElementById("st"));
wireBoxes(document.getElementById("rec"));
document.getElementById("q").addEventListener("input", draw);
// Enter in the search box would submit the form and reload the page.
document.getElementById("filters").addEventListener("submit", event => event.preventDefault());
document.getElementById("reset").addEventListener("click", () => {{
  data.items.forEach(row => {{ if (row.choices.includes("미설치")) row.current = "미설치"; }});
  draw();
  document.getElementById("save-status").textContent = "선택을 미설치로 되돌렸다. 파일은 아직 내려받지 않았다.";
}});
function selectionBody() {{
  const body = {{
    generated: data.generated,
    project: "",
    selections: data.items.map(row => ({{
      kind: row.kind, number: row.number, name: row.name,
      choice: row.choices.length && !lockedNow(row) ? row.current : "미설치"
    }}))
  }};
  if (toolsForBody) body.tools = toolsForBody();
  return body;
}}
document.getElementById("save").addEventListener("click", () => {{
  const body = selectionBody();
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([JSON.stringify(body, null, 2)], {{type: "application/json"}}));
  a.download = "picker-selection.json";
  a.click();
  document.getElementById("save-status").textContent = data.server
    ? "picker-selection.json을 내려받았다. 터미널 경로에서는 채팅에 이 선택으로 설치해줘라고 하면 이 파일을 적용한다."
    : "picker-selection.json을 내려받았다. 채팅에 이 선택으로 설치해줘라고 하면 이 파일의 미설치·전역·지역·설치를 적용한다. 이 화면은 설치하지 않는다.";
}});

function boot() {{
  buildCats();
  draw();
}}
boot();
{SERVER_JS if server else ""}
</script>
</body>
</html>
"""


class BuildError(Exception):
    """A setup conflict or a catalog gap; the message is what main prints."""


def build_payload(home, project, claude_selected=None):
    """The picker's data. home/project None reads no setup file: every current is 미설치."""
    sample = read(SAMPLE)
    gtext = read(home / "manifest-setup.local.md") if home else ""
    ptext = read(project / "manifest-setup.local.md") if project else ""
    gchecks = checks_of(gtext) if gtext else {}
    pchecks = checks_of(ptext) if ptext else {}
    purposes = purpose_of(read(PURPOSE))
    conflicts = conflicts_of(gchecks, pchecks)
    if conflicts:
        raise BuildError(" ".join(conflicts) + ": 미설치와 다른 옵션이 함께 체크됨")
    if claude_selected is None:
        claude_selected = bool(CLAUDE_BOX.search(gtext))

    items = []
    missing_purpose = []
    for kind, number, name, body in sections(sample):
        f = fields_of(body)
        url, slug = github(f.get("저장소", ""))
        why, gain = repo_copy(name, f)
        cat_id, cat_title = purposes.get(name, ("", "미분류"))
        if not cat_id:
            missing_purpose.append(name)
        choices = allowed(kind, name, claude_selected)
        current = status_for(kind, name, gchecks, pchecks)
        if choices and current not in choices:
            current = "미설치"
        items.append({
            "kind": kind,
            "number": number,
            "name": name,
            "categoryId": cat_id or "0",
            "category": cat_title,
            "reason": f.get("선택 이유", ""),
            "why": why,
            "gain": gain,
            "benefit": f.get("장점", ""),
            "caution": f.get("주의", ""),
            "install": f.get("설치 방법", ""),
            "official": f.get("공식 설명", ""),
            "repo": f.get("저장소", ""),
            "github": url,
            "slug": slug,
            "license": license_of(f.get("장점", ""), f.get("주의", ""), f.get("설치 방법", "")),
            "note": note_of(body),
            "current": current if choices else "선택 불가",
            "choices": choices,
            "locked": locked_reason(name, claude_selected),
            "claudeOnly": name in CLAUDE_ONLY,
            "recommended": name in RECOMMENDED,
        })

    if missing_purpose:
        raise BuildError("purpose에 없는 항목: " + ", ".join(missing_purpose))

    return {
        "generated": datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC"),
        "claudeSelected": claude_selected,
        "server": None,
        "items": items,
    }


def main():
    home = Path(os.environ.get("OPENSKILL_HOME") or Path.home() / ".openskill-install")
    project = Path(os.environ.get("OPENSKILL_PROJECT", os.getcwd()))
    try:
        payload = build_payload(home, project)
    except BuildError as e:
        print(e, file=sys.stderr)
        return 1
    OUT.write_text(render(payload), encoding="utf-8")
    print(f"wrote {OUT} ({len(payload['items'])} items, claude={'yes' if payload['claudeSelected'] else 'no'})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
