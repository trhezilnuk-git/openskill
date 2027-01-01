#!/usr/bin/env python3
"""Selection contract shared by the picker, the terminal path and the web path.

  selection.py check   <json> [--tools A,B] [--list]
  selection.py apply   <json> [--tools A,B] [--project DIR]
  selection.py verdict <log>
  selection.py item    <name> [<name> ...]

Reads manifest-setup.md (the sample) and the global setup file. `apply` writes
the two setup files from the sample under the install lock. Standard library
only; build-picker.py and serve-picker.py load this file by path. Contract:
docs/design/setup-config/api_spec.md 2.1, 4.4, 5.1.
"""

import argparse
import hashlib
import json
import os
import re
import shutil
import stat
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SAMPLE = ROOT / "manifest-setup.md"
CONFLICTS_DOC = ROOT / "skill-name-conflicts.md"
SETUP_NAME = "manifest-setup.local.md"

HOLD = {"knowledge-work-plugins", "billion-context", "Continuous-Claude-v3"}
CLAUDE_ONLY = {"gstack", "spec-kit", "graphify", "claude-kit"}
SCOPE = {
    "gstack": ["미설치", "전역"],
    "agentmemory": ["미설치", "전역"],
    "spec-kit": ["미설치", "지역"],
}
TOOLS = ("Claude", "Codex", "Cline", "Gemini", "Antigravity", "Cursor")

HEADING = re.compile(r"^## (\d+)\. (.+)$")
# Same grammar as install.sh parse_setup: spaces inside the box are tolerated.
CHECKED = re.compile(r"^- \[\s*[xX]\s*\] (미설치|전역|지역|설치)")
CLAUDE_BOX = re.compile(r"^- \[[ xX]*[xX][ xX]*\] Claude\s*$", re.M)
TOOL_BOX = re.compile(r"^- \[\s*[xX]\s*\] (\S+)")
ITEM_BOX = re.compile(r"^- \[[^\]]*\] (미설치|전역|지역|설치)")
TOOL_LINE = re.compile(r"^- \[[^\]]*\] (\S+)")


class SelectionError(Exception):
    """Carries every message of a failed check (without the ERROR: prefix)."""

    def __init__(self, messages):
        super().__init__("; ".join(messages))
        self.messages = list(messages)


class NotRegular(Exception):
    """A setup file or its .bak is a symlink or not a regular file."""

    def __init__(self, name):
        super().__init__(name)
        self.name = name


class Busy(Exception):
    """The install lock is held; pid is None when it cannot be read."""

    def __init__(self, pid, lock_dir):
        super().__init__(pid)
        self.pid = pid
        self.lock_dir = lock_dir

    def message(self):
        if self.pid is None:
            return f"다른 설치가 실행 중 (pid ?) - 실행 중인 설치가 없으면 {self.lock_dir}를 지운다"
        return f"다른 설치가 실행 중 (pid {self.pid})"


def read(path):
    return Path(path).read_text(encoding="utf-8") if Path(path).is_file() else ""


def home():
    """OPENSKILL_HOME, else ~/.openskill. Same rule as lib/home.sh: ~/.openskill-install until bootstrap.sh moves it."""
    if os.environ.get("OPENSKILL_HOME"):
        return Path(os.environ["OPENSKILL_HOME"])
    new, old = Path.home() / ".openskill", Path.home() / ".openskill-install"
    return old if old.is_dir() and not (new / "repo").exists() else new


# --- sample and setup file parsing --------------------------------------------------------------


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


def tools_of(text):
    """Checked tool names under "# AI 툴", like install.sh parse_ai_tools."""
    found = []
    in_ai = False
    for line in text.splitlines():
        if line.startswith("# "):
            in_ai = line.startswith("# AI 툴")
        elif line.startswith("## "):
            in_ai = False
        elif in_ai:
            m = TOOL_BOX.match(line)
            if m:
                found.append(m.group(1))
    return found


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


# --- check ------------------------------------------------------------------------------------------


def _tool_names(arg_tools, data_tools):
    """--tools, then the JSON's tools, then the global setup file's boxes."""
    if arg_tools is not None:
        return list(arg_tools)
    if data_tools is not None:
        return data_tools if isinstance(data_tools, list) else None
    return tools_of(read(home() / SETUP_NAME))


def check(data, tools=None):
    """Validate a picker-selection.json object. Returns (tools, {name: choice})."""
    if not isinstance(data, dict):
        raise SelectionError(["JSON을 읽을 수 없음: 입력 (객체가 아님)"])
    selections = data.get("selections")
    if not isinstance(selections, list):
        raise SelectionError(["selections가 목록이 아님"])

    errors = []
    sample = {name: (kind, number) for kind, number, name, _ in sections(read(SAMPLE))}
    entries = []
    for entry in selections:
        if not (isinstance(entry, dict) and isinstance(entry.get("name"), str)
                and isinstance(entry.get("choice"), str)):
            errors.append(f"selections 항목에 name과 choice 문자열이 필요함: {entry!r}")
            continue
        entries.append(entry)

    names = [e["name"] for e in entries]
    unknown = [n for n in dict.fromkeys(names) if n not in sample]
    if unknown:
        errors.append("샘플에 없는 항목: " + ", ".join(unknown))
    missing = [n for n in sample if n not in names]
    if missing:
        errors.append("빠진 항목: " + ", ".join(missing))
    dup = [n for n in dict.fromkeys(names) if names.count(n) > 1]
    if dup:
        errors.append("중복 항목: " + ", ".join(dup))

    tool_names = _tool_names(tools, data.get("tools"))
    if tool_names is None:
        errors.append("tools가 목록이 아님")
        tool_names = []
    tool_names = list(dict.fromkeys(tool_names))
    for t in tool_names:
        if t not in TOOLS:
            errors.append(f"알 수 없는 AI 툴: {t}")
    if not tool_names:
        errors.append("AI 툴을 하나 이상 골라야 함")
    claude = "Claude" in tool_names

    choices = {}
    for e in entries:
        name = e["name"]
        if name not in sample:
            continue
        kind, number = sample[name]
        if ("kind" in e and e["kind"] != kind) or ("number" in e and e["number"] != number):
            errors.append(f"번호·종류가 샘플과 다름: {name}")
        ok = allowed(kind, name, claude) or ["미설치"]
        if e["choice"] not in ok:
            errors.append(f"허용되지 않은 값: {name}={e['choice']} (허용: {', '.join(ok)})")
        choices[name] = e["choice"]
    if errors:
        raise SelectionError(errors)
    return tool_names, choices


# --- setup file text --------------------------------------------------------------------------------


def _box(line, checked):
    return re.sub(r"^- \[[^\]]*\]", "- [x]" if checked else "- [ ]", line, count=1)


def setup_text(sample, choices, tools, which):
    """Copy of the sample with check boxes set for which = "global" or "project"."""
    own = ("전역", "설치") if which == "global" else ("지역",)
    lines = sample.split("\n")
    in_ai = False
    name = None
    for i, line in enumerate(lines):
        if line.startswith("# "):
            in_ai = line.startswith("# AI 툴")
            name = None
            continue
        m = HEADING.match(line)
        if m:
            in_ai = False
            name = m.group(2).strip()
            continue
        if in_ai:
            t = TOOL_LINE.match(line)
            if t and t.group(1) in TOOLS:
                lines[i] = _box(line, which == "global" and t.group(1) in tools)
        elif name:
            b = ITEM_BOX.match(line)
            if b:
                choice = choices.get(name, "미설치")
                label = choice if choice in own else "미설치"
                lines[i] = _box(line, b.group(1) == label)
    return "\n".join(lines)


def check_regular(paths):
    """lstat every existing path; a symlink or non-regular file stops before anything is written."""
    for p in paths:
        try:
            mode = os.lstat(p).st_mode
        except FileNotFoundError:
            continue
        if not stat.S_ISREG(mode):
            raise NotRegular(Path(p).name)


def setup_file(path):
    """The file behind a setup path, for every read, hash and write of it. Only the GLOBAL setup file
    may be a symlink, and only when the end of the chain is a regular file of this user; then the
    resolved target is returned. A missing path comes back as is. Anything else that is not a regular
    file raises NotRegular with the visible name (never the target path)."""
    try:
        mode = os.lstat(path).st_mode
    except FileNotFoundError:
        return str(path)
    if stat.S_ISLNK(mode) and Path(path) == home() / SETUP_NAME:
        real = os.path.realpath(path)
        try:
            st = os.stat(real)
        except OSError:
            raise NotRegular(Path(path).name)
        if not stat.S_ISREG(st.st_mode) or st.st_uid != os.getuid():
            raise NotRegular(Path(path).name)
        return real
    if not stat.S_ISREG(mode):
        raise NotRegular(Path(path).name)
    return str(path)


def replace_with(path, data, mode=0o644, verify=None):
    """Write data to a temp file in the same folder, then os.replace it over path.
    verify() runs just before the swap; if it is false nothing is written (NotRegular)."""
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".sel-")
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(data)
        os.chmod(tmp, mode)
        if verify is not None and not verify():
            raise NotRegular(Path(path).name)
        os.replace(tmp, path)
    except BaseException:
        if os.path.lexists(tmp):
            os.unlink(tmp)
        raise


def read_nofollow(path):
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW)
    except FileNotFoundError:
        return None
    with os.fdopen(fd, "rb") as f:
        return f.read()


def read_setup_file(path):
    """Bytes of a setup file (through the global symlink if any), or None if absent."""
    return read_nofollow(setup_file(path))


def replace_setup(path, data):
    """Replace the content of a setup file. A global symlink stays; its target is replaced in the
    target's own folder with the target's permissions, and only if the link still leads there."""
    target = setup_file(path)
    mode = stat.S_IMODE(os.stat(target).st_mode) if os.path.exists(target) else 0o644
    replace_with(target, data, mode, verify=lambda: setup_file(path) == target)


def setup_targets(choices, tools, project):
    """[(path, text)] that write_setup writes. The project file is left out when nothing is 지역
    and it does not exist."""
    sample = read(SAMPLE)
    gpath = str(home() / SETUP_NAME)
    ppath = str(Path(project) / SETUP_NAME)
    targets = [(gpath, setup_text(sample, choices, tools, "global"))]
    if "지역" in choices.values() or os.path.lexists(ppath):
        targets.append((ppath, setup_text(sample, choices, tools, "project")))
    return targets


def write_setup(choices, tools, project):
    """Back up and write both setup files. Returns {path: bytes before, or None if new}.

    The project file is left alone (absent from the result) when nothing is 지역
    and it does not exist. Does not take the lock: the caller does.
    """
    gpath = str(home() / SETUP_NAME)
    ppath = str(Path(project) / SETUP_NAME)
    check_regular([gpath + ".bak", ppath, ppath + ".bak"])
    setup_file(gpath)
    targets = setup_targets(choices, tools, project)
    os.makedirs(os.path.dirname(gpath), exist_ok=True)
    before = {}
    for path, text in targets:
        old = read_setup_file(path)
        if old is not None:
            replace_with(path + ".bak", old)
        replace_setup(path, text.encode("utf-8"))
        before[path] = old
    return before


def digest(path):
    """sha256 hex of a setup file, or "absent". NotRegular unless setup_file accepts it."""
    data = read_setup_file(path)
    return "absent" if data is None else hashlib.sha256(data).hexdigest()


# --- what this machine can do (F09) ----------------------------------------------------------------------


def installed_tools():
    """AI tools whose CLI, app or extension is present. Same checks as the install procedure step 1."""
    found = {
        "Claude": bool(shutil.which("claude")),
        "Codex": bool(shutil.which("codex")),
        "Gemini": bool(shutil.which("gemini")),
        "Cursor": bool(shutil.which("cursor-agent")) or Path("/Applications/Cursor.app").is_dir(),
        "Cline": bool(shutil.which("cline")),
        "Antigravity": bool(shutil.which("agy")) or bool(list(Path("/Applications").glob("Antigravity*.app"))),
    }
    if not found["Cline"]:
        for ext in (".vscode/extensions", ".cursor/extensions"):
            if list((Path.home() / ext).glob("saoudrizwan.claude-dev*")):
                found["Cline"] = True
    return [t for t in TOOLS if found[t]]


def plugin_repos():
    """Repo names that lib/repos.sh installs as Claude plugins (plugin_repo lines, plus plannotator)."""
    text = (ROOT / "lib" / "repos.sh").read_text(encoding="utf-8").replace("\\\n", " ")
    names = set(re.findall(r"^\s*plugin_repo\s+(\S+)", text, re.M))
    if "plannotator@plannotator" in text:
        names.add("plannotator")
    return names


# --- lock (F06 4.5) ------------------------------------------------------------------------------------


def _alive(pid):
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    return True


def _lock_pid(lock_dir):
    try:
        text = (lock_dir / "pid").read_text().strip()
    except OSError:
        return None
    return int(text) if re.fullmatch(r"[0-9]+", text) else None


def take_lock(home_dir):
    """mkdir <home>/lock and write our pid. A dead holder's lock is cleared once."""
    lock_dir = Path(home_dir) / "lock"
    lock_dir.parent.mkdir(parents=True, exist_ok=True)
    for attempt in (0, 1):
        try:
            lock_dir.mkdir()
        except FileExistsError:
            pid = _lock_pid(lock_dir)
            if attempt == 0 and pid is not None and not _alive(pid):
                print(f"WARN: 죽은 잠금을 치움 (pid {pid})", file=sys.stderr)
                shutil.rmtree(lock_dir, ignore_errors=True)
                continue
            raise Busy(pid, lock_dir)
        (lock_dir / "pid").write_text(f"{os.getpid()}\n")
        return


def drop_lock(home_dir):
    """Remove the lock only when its pid file holds our pid."""
    lock_dir = Path(home_dir) / "lock"
    if _lock_pid(lock_dir) == os.getpid():
        shutil.rmtree(lock_dir, ignore_errors=True)


def project_dir(path):
    """Absolute project folder; not the repository and nothing below it."""
    p = Path(path)
    if not p.is_dir():
        raise SelectionError([f"project directory does not exist: {path}"])
    real = p.resolve()
    if real == ROOT.resolve() or ROOT.resolve() in real.parents:
        raise SelectionError(["저장소 폴더에는 설치하지 않는다: 프로젝트 폴더에서 실행한다"])
    return Path(os.path.abspath(p))


# --- verdict ------------------------------------------------------------------------------------------------


def _decided_names(doc):
    """Skill names with a row in skill-name-conflicts.md, like common.sh conflict_winner."""
    names = set()
    for line in doc.splitlines():
        parts = line.split("|")
        if len(parts) > 3:
            key = parts[1].replace(" ", "")
            if len(key) > 2 and key[0] == key[-1] == "`":
                names.add(key[1:-1])
    return names


CONFLICT_LINE = re.compile(r"CONFLICT \(linked by another source\): (.+?)\s*$")
BROKEN_COUNT = re.compile(r"Broken links: (\d+)")


def verdict(text, conflicts_doc):
    """[(level, line)] for the stop and warn lines of an install.sh log."""
    decided = _decided_names(conflicts_doc)
    found = []
    for line in text.splitlines():
        conflict = CONFLICT_LINE.search(line)
        broken = BROKEN_COUNT.search(line)
        if ("ERROR: " in line or "linked 0 source(s)" in line or "STALE (" in line
                or "WARN: BROKEN: " in line or (broken and int(broken.group(1)) >= 1)
                or (conflict and os.path.basename(conflict.group(1)) not in decided)):
            found.append(("stop", line))
        elif "WARN: " in line:
            found.append(("warn", line))
    return found


# --- commands -----------------------------------------------------------------------------------------------------


def _load_json(path):
    """Parsed JSON object. Exit 2 if unreadable as a file, 1 if not a JSON object."""
    try:
        raw = Path(path).read_text(encoding="utf-8")
    except OSError as e:
        print(f"ERROR: 파일을 열 수 없음: {path} ({e.strerror})", file=sys.stderr)
        sys.exit(2)
    try:
        data = json.loads(raw)
    except ValueError as e:
        raise SelectionError([f"JSON을 읽을 수 없음: {path} ({e})"])
    if not isinstance(data, dict):
        raise SelectionError([f"JSON을 읽을 수 없음: {path} (객체가 아님)"])
    return data


def _fail(messages):
    for m in messages:
        print(f"ERROR: {m}", file=sys.stderr)
    return 1


def _cmd_check(args):
    tools, choices = check(_load_json(args.json), args.tools)
    kinds = {name: kind for kind, _, name, _ in sections(read(SAMPLE))}
    skills = sum(1 for n in choices if kinds[n] == "skill")
    print(f"OK {len(choices)} items (스킬 {skills}, 도구 {len(choices) - skills}), tools={','.join(tools)}")
    if args.list:
        for name, choice in choices.items():
            print(f"{name}\t{choice}")
    return 0


def _cmd_item(args):
    """Print only the named items of the sample, so an agent need not read the whole file."""
    found = {name: (number, body) for _, number, name, body in sections(read(SAMPLE))}
    unknown = [n for n in args.name if n not in found]
    if unknown:
        return _fail(["샘플에 없는 항목: " + ", ".join(unknown)])
    for name in args.name:
        number, body = found[name]
        print(f"## {number}. {name}\n{body.strip()}\n")
    return 0


def _cmd_apply(args):
    tools, choices = check(_load_json(args.json), args.tools)
    project = project_dir(args.project or os.getcwd())
    try:
        take_lock(home())
    except Busy as e:
        return _fail([e.message()])
    try:
        before = write_setup(choices, tools, project)
    except NotRegular as e:
        return _fail([f"설정 파일이 일반 파일이 아님: {e.name}"])
    finally:
        drop_lock(home())
    for path in (str(home() / SETUP_NAME), str(project / SETUP_NAME)):
        if path not in before:
            print(f"skip {path} (지역 없음)")
        elif before[path] is None:
            print(f"wrote {path} (new)")
        else:
            print(f"wrote {path} (backup: {path}.bak)")
    return 0


def _cmd_verdict(args):
    try:
        text = Path(args.log).read_text(encoding="utf-8", errors="replace")
    except OSError as e:
        print(f"ERROR: 파일을 열 수 없음: {args.log} ({e.strerror})", file=sys.stderr)
        return 2
    lines = verdict(text, read(CONFLICTS_DOC))
    for level, line in lines:
        print(f"{level}\t{line}")
    return 1 if any(level == "stop" for level, _ in lines) else 0


def main(argv=None):
    parser = argparse.ArgumentParser(prog="selection.py")
    sub = parser.add_subparsers(dest="command", required=True)
    for name in ("check", "apply"):
        p = sub.add_parser(name)
        p.add_argument("json")
        p.add_argument("--tools", type=lambda s: [t for t in s.split(",") if t])
        if name == "apply":
            p.add_argument("--project")
        else:
            p.add_argument("--list", action="store_true")
    sub.add_parser("verdict").add_argument("log")
    sub.add_parser("item").add_argument("name", nargs="+")
    args = parser.parse_args(argv)
    handler = {"check": _cmd_check, "apply": _cmd_apply, "verdict": _cmd_verdict,
               "item": _cmd_item}[args.command]
    try:
        return handler(args)
    except SelectionError as e:
        return _fail(e.messages)


if __name__ == "__main__":
    sys.exit(main())
