#!/usr/bin/env python3
"""Rebuild picker.html from manifest-setup.md and local setup files.

Reads checkboxes. Does not write setup files, does not run install.sh.
The HTML file embeds only each item's starting choice, never the setup files
or their paths. Regenerating this file picks up checkbox changes.

Called by the agent before showing the install picker (AGENTS.md step 2).
No other script calls it. install.sh does not.
"""

import html
import json
import os
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SAMPLE = ROOT / "manifest-setup.md"
PURPOSE = ROOT / "manifest-by-purpose.md"
OUT = ROOT / "picker.html"

HOLD = {"knowledge-work-plugins", "billion-context", "Continuous-Claude-v3"}
CLAUDE_ONLY = {"gstack", "spec-kit", "graphify", "claude-kit"}
RECOMMENDED = {"andrej-karpathy-skills", "superpowers", "graphify", "ponytail"}
SCOPE = {
    "gstack": ["미설치", "전역"],
    "agentmemory": ["미설치", "전역"],
    "spec-kit": ["미설치", "지역"],
}

HEADING = re.compile(r"^## (\d+)\. (.+)$")
FIELD = re.compile(r"^- \*\*(.+?)\*\*: ?(.*)$")
CHECKED = re.compile(r"^- \[\s*[xX]\s*\] (미설치|전역|지역|설치)")
PURPOSE_ROW = re.compile(r"^\| ([^|]+) \| (스킬|도구) #(\d+) \|")
PURPOSE_HEAD = re.compile(r"^## (\d+)\. ")
GH = re.compile(r"https://github\.com/([^/\s)]+)/([^/\s)]+)")
GIST = re.compile(r"https://gist\.github\.com/([^/\s)]+)/([0-9a-f]+)")
CLAUDE_BOX = re.compile(r"^- \[[ xX]*[xX][ xX]*\] Claude\s*$", re.M)


def read(path):
    return path.read_text(encoding="utf-8") if path.is_file() else ""


def sections(text):
    """Yield (kind, number, name, body) for ## items under # 스킬 and # 도구."""
    kind = None
    cur = None
    buf = []
    found = []

    def flush():
        if cur:
            found.append((*cur, "\n".join(buf)))

    for line in text.splitlines():
        if line.startswith("# ") and not line.startswith("## "):
            flush()
            cur = None
            buf = []
            if line.startswith("# 스킬"):
                kind = "skill"
            elif line.startswith("# 도구"):
                kind = "tool"
            else:
                kind = None
            continue
        m = HEADING.match(line)
        if m and kind:
            flush()
            cur = (kind, int(m.group(1)), m.group(2).strip())
            buf = []
            continue
        if cur:
            buf.append(line)
    flush()
    return found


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


def checks_of(text):
    """name -> set of checked labels, read like install.sh parse_setup."""
    out = {}
    name = None
    for line in text.splitlines():
        m = HEADING.match(line)
        if m:
            name = m.group(2).strip()
            out.setdefault(name, set())
            continue
        c = CHECKED.match(line)
        if c and name:
            out[name].add(c.group(1))
    return out


def conflicts_of(*checks):
    """Names with 미설치 checked together with another value (install.sh dies on these)."""
    names = []
    for found in checks:
        for name, labels in found.items():
            if "미설치" in labels and len(labels) > 1 and name not in names:
                names.append(name)
    return names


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


def status_for(kind, name, global_checks, project_checks):
    if kind == "tool":
        return "설치" if "설치" in global_checks.get(name, ()) else "미설치"
    if "전역" in global_checks.get(name, ()):
        return "전역"
    if "지역" in project_checks.get(name, ()):
        return "지역"
    return "미설치"


def allowed(kind, name, claude_selected):
    if name in HOLD or (name in CLAUDE_ONLY and not claude_selected):
        return []
    if kind == "tool":
        return ["미설치", "설치"]
    return SCOPE.get(name, ["미설치", "전역", "지역"])


def locked_reason(name, claude_selected):
    if name in HOLD:
        return "설치 보류. 선택해도 설치하지 않는다."
    if name in CLAUDE_ONLY and not claude_selected:
        return "Claude를 고르지 않아 선택 불가."
    if name in SCOPE:
        return "허용된 범위만 고를 수 있다: " + " / ".join(SCOPE[name])
    return ""


def render(data):
    blob = json.dumps(data, ensure_ascii=False).replace("<", "\\u003c")
    generated = html.escape(data["generated"])
    return f"""<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="description" content="스킬과 도구의 설치 범위를 고르고 JSON으로 내려받는 화면. 설정 파일은 쓰지 않는다.">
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
</style>
</head>
<body>
<header class="top">
  <p class="brand">설치 선택</p>
  <p>상태 {generated}. 이 화면은 설정 파일을 쓰지 않고 설치를 실행하지 않는다.</p>
</header>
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
      <button type="button" class="key key-primary" id="save">이 선택으로 설치</button>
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
<script id="data" type="application/json">{blob}</script>
<script>
const data = JSON.parse(document.getElementById("data").textContent);
const SETUP_FILE = {{"전역": "~/.openskill-install/manifest-setup.local.md", "설치": "~/.openskill-install/manifest-setup.local.md", "지역": "<프로젝트>/manifest-setup.local.md"}};
const cats = document.getElementById("cats");
const list = document.getElementById("list");
const detail = document.getElementById("detail");
const empty = document.getElementById("empty");
let catId = "";
let openKey = "";

function esc(s) {{
  return String(s || "").replace(/[&<>]/g, c => ({{"&":"&amp;","<":"&lt;",">":"&gt;"}}[c]));
}}
function keyOf(it) {{ return it.kind + ":" + it.number + ":" + it.name; }}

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
    + (it.locked ? "<p>" + esc(it.locked) + "</p>" : "")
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
    const boxes = it.choices.length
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
      if (box && box.dataset.choice && it.choices.includes(box.dataset.choice)) {{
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
}}

function wireBoxes(group) {{
  group.addEventListener("click", event => {{
    const box = event.target.closest(".box");
    if (!box || !group.contains(box)) return;
    group.querySelectorAll(".box").forEach(b => b.setAttribute("aria-pressed", b === box ? "true" : "false"));
    draw();
  }});
}}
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
document.getElementById("save").addEventListener("click", () => {{
  const body = {{
    generated: data.generated,
    project: "",
    selections: data.items.map(row => ({{
      kind: row.kind, number: row.number, name: row.name, choice: row.choices.length ? row.current : "미설치"
    }}))
  }};
  const a = document.createElement("a");
  a.href = URL.createObjectURL(new Blob([JSON.stringify(body, null, 2)], {{type: "application/json"}}));
  a.download = "picker-selection.json";
  a.click();
  document.getElementById("save-status").textContent = "picker-selection.json을 내려받았다. 채팅에 이 선택으로 설치해줘라고 하면 이 파일의 미설치·전역·지역·설치를 적용한다. 이 화면은 설치하지 않는다.";
}});

function boot() {{
  buildCats();
  draw();
}}
boot();
</script>
</body>
</html>
"""



def main():
    home = Path(os.environ.get("OPENSKILL_HOME", Path.home() / ".openskill-install"))
    project = Path(os.environ.get("OPENSKILL_PROJECT", os.getcwd()))
    global_path = home / "manifest-setup.local.md"
    project_path = project / "manifest-setup.local.md"

    sample = read(SAMPLE)
    gtext = read(global_path)
    ptext = read(project_path)
    gchecks = checks_of(gtext) if gtext else {}
    pchecks = checks_of(ptext) if ptext else {}
    purposes = purpose_of(read(PURPOSE))
    conflicts = conflicts_of(gchecks, pchecks)
    if conflicts:
        print(" ".join(conflicts) + ": 미설치와 다른 옵션이 함께 체크됨", file=sys.stderr)
        return 1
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
            "recommended": name in RECOMMENDED,
        })

    if missing_purpose:
        print("purpose에 없는 항목: " + ", ".join(missing_purpose), file=sys.stderr)
        return 1

    generated = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    payload = {
        "generated": generated,
        "claudeSelected": claude_selected,
        "items": items,
    }
    OUT.write_text(render(payload), encoding="utf-8")
    print(f"wrote {OUT} ({len(items)} items, claude={'yes' if claude_selected else 'no'})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
