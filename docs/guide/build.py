#!/usr/bin/env python3
"""Build docs/guide.html and the fig-*.svg files from ko.md and en.md.

  python3 docs/guide/build.py           write the files
  python3 docs/guide/build.py --check   exit 1 if the files on disk are out of date

The converter supports only the Markdown these two files use: ##/### headings, paragraphs,
flat lists, tables, bash fences, images on their own line, **bold**, `code` and links.
"""
import html
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "guide.html"
LANGS = ("ko", "en")
WIDTH = 360  # figures are drawn at phone width so their text stays readable there

# --- figures: boxes (x, y, w, h, kind, title, sub), arrows (points, label, label x, label y) ---
# A title, sub or label is one string for both languages or a (ko, en) pair.
FIGS = {
    "update": (492, [
        (50, 8, 260, 52, "act", ("1. 매일 오전 6시", "1. Every day at 6:00"), "openskill-update.app"),
        (50, 114, 260, 52, "act", ("2. openskill 저장소 갱신", "2. Update openskill itself"), "git pull"),
        (50, 220, 260, 52, "act", ("3. 원본과 플러그인 갱신", "3. Update skills and plugins"), "install.sh --update"),
        (50, 326, 260, 52, "file", ("4. 바뀐 내용 기록", "4. Record the changes"), "~/.openskill/updates/"),
        (50, 432, 260, 52, "ok", ("5. 결과 알림", "5. Notify you"), ("갱신한 수, 실패한 이름", "count and failed names")),
    ], [
        ([(180, 60), (180, 114)], ("오늘 아직 안 했으면", "if not done today"), 192, 91),
        ([(180, 166), (180, 220)], ("새 스크립트로 계속", "goes on with the new scripts"), 192, 197),
        ([(180, 272), (180, 326)], ("이전과 이후 커밋", "old and new commits"), 192, 303),
        ([(180, 378), (180, 432)], None, 0, 0),
    ]),
    "overview": (424, [
        (90, 8, 180, 50, "act", ("고르기", "Choose"), ("선택 화면 또는 AI", "selection page or AI")),
        (8, 104, 166, 56, "file", ("전역 설정 파일", "Global setup file"), "~/.openskill/"),
        (186, 104, 166, 56, "file", ("지역 설정 파일", "Local setup file"), ("프로젝트 폴더", "project folder")),
        (90, 206, 180, 50, "act", "install.sh", ("받고, 링크하고, 검사", "download, link, check")),
        (8, 302, 166, 56, "file", ("스킬 원본", "Original skills"), "works/"),
        (186, 302, 166, 56, "file", ("AI 툴의 스킬 폴더", "AI tool folders"), ("원본을 가리키는 링크", "links to the originals")),
    ], [
        ([(140, 58), (91, 104)], None, 0, 0), ([(220, 58), (269, 104)], None, 0, 0),
        ([(91, 160), (140, 206)], None, 0, 0), ([(269, 160), (220, 206)], None, 0, 0),
        ([(140, 256), (91, 302)], ("받기", "download"), 70, 284), ([(220, 256), (269, 302)], ("링크 만들기", "create links"), 294, 284),
        ([(269, 358), (269, 390), (91, 390), (91, 358)], ("링크가 원본을 가리킴", "links point to the originals"), 180, 410),
    ]),
    "flow": (598, [
        (50, 8, 260, 52, "act", ("1. 고르기", "1. Select"), "picker.html"),
        (50, 114, 260, 52, "file", ("2. 설정 파일 쓰기", "2. Write setup files"), "manifest-setup.local.md"),
        (50, 220, 260, 52, "act", ("3. 원본 받기", "3. Download originals"), "git clone → works/"),
        (50, 326, 260, 52, "act", ("4. 툴 폴더에 링크", "4. Link into tool folders"), "~/.claude/skills …"),
        (50, 432, 260, 52, "file", ("5. 기록하기", "5. Record"), "~/.openskill/install-links"),
        (50, 538, 260, 52, "ok", ("6. 검사하기", "6. Check"), "Broken links: 0"),
    ], [
        ([(180, 60), (180, 114)], "picker-selection.json", 192, 91),
        ([(180, 166), (180, 220)], ("고른 저장소와 범위", "chosen repos and scopes"), 192, 197),
        ([(180, 272), (180, 326)], ("스킬 폴더 목록", "list of skill folders"), 192, 303),
        ([(180, 378), (180, 432)], ("만든 링크", "links created"), 192, 409),
        ([(180, 484), (180, 538)], ("링크마다 원본 확인", "each link's original"), 192, 515),
    ]),
    "links": (324, [
        (80, 8, 200, 52, "file", ("원본 하나", "One original"), "works/archify"),
        (8, 116, 166, 200, "zone", ("전역: 홈 폴더", "Global: home folder"), ""),
        (186, 116, 166, 200, "zone", ("지역: 프로젝트", "Local: project"), ""),
        (18, 150, 146, 32, "link", "~/.claude/skills", ""), (18, 190, 146, 32, "link", "~/.agents/skills", ""),
        (18, 230, 146, 32, "link", "~/.cursor/skills", ""), (18, 270, 146, 32, "link", "~/.gemini/…/skills", ""),
        (196, 150, 146, 32, "link", ".claude/skills", ""), (196, 190, 146, 32, "link", ".agents/skills", ""),
    ], [
        ([(91, 116), (140, 60)], ("링크", "links"), 86, 92), ([(269, 116), (220, 60)], ("링크", "links"), 274, 92),
    ]),
    "states": (424, [
        (90, 8, 180, 48, "file", ("미설치", "Not installed"), ""),
        (90, 118, 180, 48, "ok", ("설치됨", "Installed"), ""),
        (90, 228, 180, 48, "warn", "STALE", ("링크가 아직 남음", "links still there")),
        (90, 338, 180, 48, "file", ("링크 삭제됨", "Links removed"), ""),
    ], [
        ([(180, 56), (180, 118)], "install.sh", 192, 91),
        ([(180, 166), (180, 228)], ("선택에서 뺌", "deselect"), 192, 201),
        ([(180, 276), (180, 338)], "install.sh --prune", 192, 311),
        ([(90, 142), (40, 142), (40, 362), (90, 362)], ("uninstall.sh (기록은 백업에 남음)", "uninstall.sh (records kept in a backup)"), 40, 410),
    ]),
}
LEFT_LABEL_X = (192, 40)  # labels that start at the arrow instead of being centred on it
FILL = {"act": "--fa", "file": "--ff", "ok": "--fo", "warn": "--fw", "zone": "--fb", "link": "--ff"}
# Only the .svg files carry this; guide.html sets the same variables so its light/dark button works.
SVG_CSS = """svg.fig{--fb:#fff;--fi:#1b2230;--fm:#566074;--fl:#7a8598;--fa:#e6efff;--ff:#eef2f7;--fo:#e3f3ea;--fw:#fff4d6;font-family:-apple-system,"Apple SD Gothic Neo","Segoe UI","Malgun Gothic",sans-serif}
@media (prefers-color-scheme:dark){svg.fig{--fb:#131c30;--fi:#e2e8f0;--fm:#a3b1c4;--fl:#7487a0;--fa:#172a4a;--ff:#1c2740;--fo:#12301f;--fw:#3a2d0c}}"""


def pick(value, lang):
    return value if isinstance(value, str) else value[LANGS.index(lang)]


def label_svg(x, y, text, size, color, weight=400, anchor="middle"):
    return f'<text x="{x:g}" y="{y:g}" text-anchor="{anchor}" font-size="{size}" font-weight="{weight}" fill="var({color})">{html.escape(text)}</text>'


def figure(name, lang, alt, inline):
    height, boxes, arrows = FIGS[name]
    mark = f"arr-{name}-{lang}"  # unique: a marker inside a hidden language pane does not draw
    out = [f'<svg class="fig" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {height}" role="img" aria-label="{html.escape(alt)}">']
    if not inline:
        out.append(f'<style>{SVG_CSS}</style><rect width="{WIDTH}" height="{height}" fill="var(--fb)"/>')
    out.append(f'<defs><marker id="{mark}" viewBox="0 0 8 8" refX="7" refY="4" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L8 4L0 8z" fill="var(--fl)"/></marker></defs>')
    for x, y, w, h, kind, title, sub in boxes:
        dash = ' stroke-dasharray="5 4"' if kind == "zone" else ""
        out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="var({FILL[kind]})" stroke="var(--fl)"{dash}/>')
        top = y + 22 if (sub or kind == "zone") else y + h / 2 + 5
        size, weight = (12, 400) if kind == "link" else (14, 600)
        out.append(label_svg(x + w / 2, top, pick(title, lang), size, "--fi", weight))
        if sub:
            out.append(label_svg(x + w / 2, y + 40, pick(sub, lang), 12, "--fm"))
    for points, label, lx, ly in arrows:
        path = "M" + "L".join(f"{x} {y}" for x, y in points)
        out.append(f'<path d="{path}" fill="none" stroke="var(--fl)" stroke-width="1.5" marker-end="url(#{mark})"/>')
        if label:
            out.append(label_svg(lx, ly, pick(label, lang), 12, "--fm", anchor="start" if lx in LEFT_LABEL_X else "middle"))
    return "\n".join(out) + "\n</svg>\n"


# --- Markdown to HTML ---
def slug(text):
    """Heading anchor, the way GitHub makes it."""
    return re.sub(r"[^\w\- ]", "", text.lower()).replace(" ", "-")


def spans(text, lang):
    def link(m):
        href = m[2]
        if href.startswith("#"):
            href = f"#{lang}-{href[1:]}"
        elif not href.startswith("http"):  # relative to docs/guide/, but the page is in docs/
            href = re.sub(r"^\.\./", "", href)
        return f'<a href="{href}">{m[1]}</a>'
    parts = re.split(r"(`[^`]+`)", html.escape(text, quote=False))
    out = [f"<code>{p[1:-1]}</code>" if p.startswith("`") else re.sub(r"\[([^\]]+)\]\(([^)]+)\)", link, p) for p in parts]
    return re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", "".join(out))


def table(rows, lang):
    cells = [[spans(c.strip(), lang) for c in r.strip("|").split("|")] for r in rows]
    head = "".join(f"<th>{c}</th>" for c in cells[0])
    body = "".join("<tr>" + "".join(f"<td>{c}</td>" for c in r) + "</tr>" for r in cells[2:])
    return f'<div class="scroll" tabindex="0"><table><thead><tr>{head}</tr></thead><tbody>{body}</tbody></table></div>'


def block_html(block, lang):
    """One block that is not a heading."""
    lines = block.split("\n")
    if block.startswith("```"):
        code = html.escape("\n".join(lines[1:-1]), quote=False)
        return f'<pre tabindex="0"><code>{code}</code></pre>'
    image = re.fullmatch(r"!\[(.+)\]\(fig-(\w+)\.\w+\.svg\)", block)
    if image:
        return f"<figure>{figure(image[2], lang, image[1], True)}</figure>"
    if block.startswith("|"):
        return table(lines, lang)
    if re.match(r"- |\d+\. ", block):
        tag = "ul" if block.startswith("- ") else "ol"
        items = "".join(f"<li>{spans(re.sub(r'^(?:-|[0-9]+[.]) ', '', i), lang)}</li>" for i in lines)
        return f"<{tag}>{items}</{tag}>"
    return f"<p>{spans(' '.join(lines), lang)}</p>"


def convert(md, lang):
    """Return the table of contents and the page body for one language."""
    toc, body, in_card = [], [], False
    for block in re.findall(r"```bash\n.*?\n```|(?:(?!```)[^\n]+\n?)+", md, re.S):
        block = block.strip("\n")
        level, _, text = block.partition(" ")
        if level not in ("#", "##", "###"):
            body.append(block_html(block, lang))
            continue
        if in_card:
            body.append("</article>")
        in_card = level == "###"
        anchor = f"{lang}-{slug(text)}"
        if level == "#":
            body.append(f"<h1>{spans(text, lang)}</h1>")
        elif level == "##":
            toc.append(f'<li><a href="#{anchor}">{spans(text, lang)}</a></li>')
            body.append(f'<h2 id="{anchor}">{spans(text, lang)}</h2>')
        else:
            body.append(f'<article class="card"><h3 id="{anchor}">{spans(text, lang)}</h3>')
    if in_card:
        body.append("</article>")
    return "".join(toc), "\n".join(body)


def page(sources):
    parts = {"TOC": [], "MARKDOWN": [], "CONTENT": []}
    for lang in LANGS:
        toc, body = convert(sources[lang], lang)
        parts["TOC"].append(f'<ol lang="{lang}">{toc}</ol>')
        parts["MARKDOWN"].append(f'<pre lang="{lang}" tabindex="0">{html.escape(sources[lang], quote=False)}</pre>')
        parts["CONTENT"].append(f'<div lang="{lang}">{body}</div>')
    text = (HERE / "template.html").read_text(encoding="utf-8")
    for key, value in parts.items():
        text = text.replace(f"<!--{key}-->", "\n".join(value))
    return text


def main():
    sources = {lang: (HERE / f"{lang}.md").read_text(encoding="utf-8") for lang in LANGS}
    files = {OUT: page(sources)}
    for lang in LANGS:
        for alt, name in re.findall(rf"!\[(.+)\]\(fig-(\w+)\.{lang}\.svg\)", sources[lang]):
            files[HERE / f"fig-{name}.{lang}.svg"] = figure(name, lang, alt, False)
    if "--check" in sys.argv[1:]:
        old = [p.name for p, text in files.items() if not p.exists() or p.read_text(encoding="utf-8") != text]
        if old:
            sys.exit(f"out of date: {', '.join(old)} (run python3 docs/guide/build.py)")
        print(f"OK {len(files)} files up to date")
        return
    for path, text in files.items():
        path.write_text(text, encoding="utf-8")
    print(f"wrote {len(files)} files")


if __name__ == "__main__":
    main()
