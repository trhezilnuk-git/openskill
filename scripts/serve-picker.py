#!/usr/bin/env python3
"""Local web install server (F09). Serves the picker page and runs plan -> install on 127.0.0.1.

Contract: docs/design/web-install/api_spec.md. The token lives only in the 0600 open file
$OPENSKILL_HOME/open-<port>.html, never on stdout, stderr or the command line.
Setup parsing and validation are selection.py's; the page is build-picker.py's.
"""

import argparse
import base64
import hashlib
import importlib.util
import json
import os
import secrets
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
import traceback
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

ROOT = Path(__file__).resolve().parents[1]
MAX_BODY = 1048576
PLAN_TTL = 900
RETRY_SECONDS = 60
DRY_RUN_TIMEOUT = 300
SNAPSHOT_TIMEOUT = 120
KILL_GRACE = 10
DRAIN_LIMIT = 8 * MAX_BODY
TERMINAL_ONLY = ("gstack", "spec-kit", "graphify")
ENV_KEEP = ("PATH", "HOME", "USER", "LOGNAME", "LANG", "LC_ALL", "LC_CTYPE", "TMPDIR",
            "SSH_AUTH_SOCK", "OPENSKILL_HOME", "OPENSKILL_STORE")
SECURITY_HEADERS = (("Cache-Control", "no-store"), ("X-Frame-Options", "DENY"),
                    ("X-Content-Type-Options", "nosniff"), ("Referrer-Policy", "no-referrer"))
ROUTES = {"/": "GET", "/api/state": "GET", "/api/job": "GET",
          "/api/plan": "POST", "/api/cancel": "POST", "/api/install": "POST"}
PENDING_PREFIX = "pending-plan-"
PAGE_FAILED = "화면을 만들지 못함: 서버 터미널의 오류를 본다"


def _load(name, filename):
    spec = importlib.util.spec_from_file_location(name, Path(__file__).with_name(filename))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


sel = _load("selection", "selection.py")
bp = _load("build_picker", "build-picker.py")


class StateError(Exception):
    pass


class Reply(Exception):
    """An error response raised from inside a request handler."""

    def __init__(self, code, error, message, headers=()):
        super().__init__(error)
        self.code, self.error, self.message, self.headers = code, error, message, headers


class Server:
    """Everything the handlers share. BUSY guards PLAN and JOB; the job thread holds it to the end."""

    def __init__(self, project, token):
        self.project = project
        self.token = token
        self.port = 0
        self.httpd = None
        self.open_path = None
        self.stopping = threading.Event()
        self.stop_thread = None
        self.busy = threading.Lock()
        self.plan = None
        self.job = None
        self.job_thread = None
        self.child = None


S = None  # set in main()


# --- small helpers ------------------------------------------------------------------------------------------


def child_env():
    env = {k: os.environ[k] for k in ENV_KEEP if k in os.environ}
    env.update(TERM="dumb", GIT_TERMINAL_PROMPT="0")
    return env


def spawn(cmd, stdout):
    return subprocess.Popen(cmd, cwd=S.project, env=child_env(), stdin=subprocess.DEVNULL, stdout=stdout,
                            stderr=subprocess.STDOUT, start_new_session=True)


def kill_group(proc, signum):
    try:
        os.killpg(proc.pid, signum)
    except (ProcessLookupError, PermissionError):
        pass


SAME_SETUP_MESSAGE = ("이 프로젝트 폴더의 설정 파일이 전역 설정 파일과 같은 파일이라 미리보기를 할 수 없다. "
                      "다른 프로젝트 폴더에서 서버를 띄운다.")


def setup_paths():
    return str(sel.home() / sel.SETUP_NAME), str(Path(S.project) / sel.SETUP_NAME)


def next_run_dir():
    base = ROOT / "reports"
    base.mkdir(exist_ok=True)
    prefix = f"{time.strftime('%Y%m%d')}-{Path(S.project).name}-run"
    n = 1
    while True:
        run = base / f"{prefix}{n}"
        try:
            os.mkdir(run)
        except FileExistsError:
            n += 1
            continue
        (run / "logs").mkdir()
        return run


def write_open_file(port):
    """Token file for the browser: 0600, temp file + rename so a planted symlink is replaced, not followed."""
    home = sel.home()
    home.mkdir(parents=True, exist_ok=True)
    path = home / f"open-{port}.html"
    url = f"http://127.0.0.1:{port}/#t={S.token}"
    page = ('<!doctype html><meta charset="utf-8"><meta name="referrer" content="no-referrer">'
            f'<meta http-equiv="refresh" content="0; url={url}"><a href="{url}">open</a>\n')
    fd, tmp = tempfile.mkstemp(dir=home, prefix=".open-")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(page)
        os.replace(tmp, path)
    except BaseException:
        if os.path.lexists(tmp):
            os.unlink(tmp)
        raise
    return path


def remove_open_file():
    if S.open_path:
        try:
            os.unlink(S.open_path)
        except FileNotFoundError:
            pass


# --- state ------------------------------------------------------------------------------------------------------------


def current_map(gtext, ptext):
    gchecks, pchecks = sel.checks_of(gtext), sel.checks_of(ptext)
    conflicts = sel.conflicts_of(gchecks, pchecks)
    if conflicts:
        raise StateError(" ".join(conflicts) + ": 미설치와 다른 옵션이 함께 체크됨")
    current = {}
    for kind, _, name, _ in sel.sections(sel.read(sel.SAMPLE)):
        status = sel.status_for(kind, name, gchecks, pchecks)
        current[name] = status if status in sel.allowed(kind, name, True) else "미설치"
    return current


def read_setup():
    g, p = setup_paths()
    try:
        sel.check_regular([g + ".bak", p, p + ".bak"])
        sel.setup_file(g)
    except sel.NotRegular as e:
        raise Reply(400, "bad_setup_file", f"설정 파일이 symlink이거나 일반 파일이 아님: {e.name}")
    try:
        same = os.path.samefile(g, p)  # one missing: OSError, nothing shared yet
    except OSError:
        same = False
    if same:
        raise Reply(400, "bad_setup_file", SAME_SETUP_MESSAGE)
    return sel.read(g), sel.read(p)


def api_state():
    gtext, ptext = read_setup()
    try:
        current = current_map(gtext, ptext)
    except StateError as e:
        raise Reply(500, "state_failed", str(e))
    installed = sel.installed_tools()
    return 200, {"project": Path(S.project).name,
                 "tools": [{"name": t, "installed": t in installed} for t in sel.TOOLS],
                 "selectedTools": sel.tools_of(gtext), "current": current,
                 "job": S.job["id"] if S.job else None}


def api_job(query):
    wanted = (parse_qs(query).get("id") or [""])[0]
    job = S.job
    if not job or job["id"] != wanted:
        raise Reply(404, "not_found", "지금 작업이 아님")
    view = {k: job[k] for k in ("id", "state", "exit", "verdict", "run", "started", "ended")}
    log = Path(job["log_path"])
    view["log"] = log.read_text(encoding="utf-8", errors="replace") if log.is_file() else ""
    return 200, view


# --- plan -------------------------------------------------------------------------------------------------------------


def sha_of(data):
    return "absent" if data is None else hashlib.sha256(data).hexdigest()


def restore_plan(plan):
    """Put the files back unless they changed since the plan wrote them. A file that already holds the
    original bytes (a crash before it was written) needs nothing. Returns (restored names, left alone names)."""
    restored, skipped = [], []
    for path, old in plan["before"].items():
        try:
            now = sel.digest(path)
            if now == plan["written"][path]:
                if old is None:
                    if os.path.lexists(path):
                        os.unlink(path)
                else:
                    sel.replace_setup(path, old)
                restored.append(Path(path).name)
            elif now != sha_of(old):
                skipped.append(Path(path).name)
        except (OSError, sel.NotRegular):
            skipped.append(Path(path).name)
    return restored, skipped


def pending_path():
    """One record per project, so servers on different projects never touch each other's."""
    return str(sel.home() / f"{PENDING_PREFIX}{hashlib.sha256(S.project.encode('utf-8')).hexdigest()[:16]}.json")


def write_record(path, pid, project, before, written):
    """Crash record: what to put back, and the hash the plan writes. A file the plan leaves absent
    (no project file, none written) has nothing to restore and is not listed."""
    files = [{"path": f, "before": None if old is None else base64.b64encode(old).decode("ascii"),
              "written": written[f]} for f, old in before.items() if old is not None or written[f] != "absent"]
    record = {"pid": pid, "project": project, "files": files}
    sel.replace_with(path, json.dumps(record).encode("utf-8"), mode=0o600)


def write_pending(plan):
    write_record(pending_path(), os.getpid(), S.project, plan["before"], plan["written"])


def clear_pending():
    try:
        os.unlink(pending_path())
    except OSError:
        pass


def settle_plan(plan, restore=True):
    """Restore (or give up on) a plan and delete its crash record. Returns (restored, message)."""
    _, skipped = restore_plan(plan) if restore else ([], [])
    clear_pending()
    if skipped:
        return False, "미리보기 뒤에 바뀐 설정 파일은 되돌리지 않음: " + ", ".join(skipped)
    return True, "미리보기를 되돌렸다"


def drop_plan():
    plan, S.plan = S.plan, None
    if plan:
        plan["timer"].cancel()
    return plan


def schedule_expire(plan, seconds):
    plan["timer"] = threading.Timer(seconds, expire, [plan["id"]])
    plan["timer"].daemon = True
    plan["timer"].start()


def expire(plan_id):
    if not S.busy.acquire(blocking=False):
        return retry_expire(plan_id)
    try:
        if not S.plan or S.plan["id"] != plan_id or S.stopping.is_set():
            return
        try:
            sel.take_lock(sel.home())
        except sel.Busy:
            return retry_expire(plan_id)
        try:
            settle_plan(drop_plan())
        finally:
            sel.drop_lock(sel.home())
    finally:
        S.busy.release()


def retry_expire(plan_id):
    if S.plan and S.plan["id"] == plan_id:
        schedule_expire(S.plan, RETRY_SECONDS)


def dry_run():
    proc = spawn([str(ROOT / "install.sh"), "--dry-run", "--project", S.project], subprocess.PIPE)
    S.child = proc
    try:
        out, _ = proc.communicate(timeout=DRY_RUN_TIMEOUT)
        code = proc.returncode
    except subprocess.TimeoutExpired:
        kill_group(proc, signal.SIGKILL)
        out, _ = proc.communicate()
        code = 124
    finally:
        S.child = None
    return code, out.decode("utf-8", errors="replace")


def build_changes(choices, current, tools):
    plugins = sel.plugin_repos() if "Claude" in tools else set()
    changes = []
    for kind, number, name, _ in sel.sections(sel.read(sel.SAMPLE)):
        frm, to = current[name], choices[name]
        if frm != to:
            changes.append({"kind": kind, "number": int(number), "name": name, "from": frm, "to": to,
                            "manual": kind == "tool" and to == "설치",
                            "claudePlugin": to != "미설치" and name in plugins})
    return changes


def api_plan(body):
    raw_tools = body.get("tools")
    try:
        tools, choices = sel.check(body, tools=raw_tools if isinstance(raw_tools, list) else [])
    except sel.SelectionError as e:
        raise Reply(400, "bad_selection", "\n".join(f"ERROR: {m}" for m in e.messages))
    installed = sel.installed_tools()
    missing = [t for t in tools if t not in installed]
    if missing:
        raise Reply(400, "tool_not_installed", "설치되지 않은 AI 툴: " + ", ".join(missing))
    for name in TERMINAL_ONLY:
        if choices.get(name, "미설치") != "미설치":
            raise Reply(400, "terminal_only", f"{name}: 웹에서는 설치하지 않는다. 내려받기로 터미널 경로를 쓴다")
    if not S.busy.acquire(blocking=False):
        raise Reply(409, "busy", "다른 요청이나 작업이 진행 중")
    try:
        return plan_locked(tools, choices)
    finally:
        S.busy.release()


def plan_locked(tools, choices):
    home = sel.home()
    try:
        sel.take_lock(home)
    except sel.Busy as e:
        raise Reply(409, "busy", e.message())
    try:
        old = drop_plan()
        if old:
            settle_plan(old)
        gtext, ptext = read_setup()
        try:
            current = current_map(gtext, ptext)
        except StateError as e:
            raise Reply(500, "state_failed", str(e))
        before_tools = sel.tools_of(gtext)
        paths = setup_paths()
        texts = dict(sel.setup_targets(choices, tools, S.project))
        plan = {"id": secrets.token_hex(8), "before": {p: sel.read_setup_file(p) for p in paths},
                "written": {p: sha_of(texts[p].encode("utf-8")) if p in texts else "absent" for p in paths}}
        write_pending(plan)
        try:
            try:
                sel.write_setup(choices, tools, S.project)
            except sel.NotRegular as e:
                raise Reply(400, "bad_setup_file", f"설정 파일이 symlink이거나 일반 파일이 아님: {e.name}")
            code, log = dry_run()
        except BaseException:
            settle_plan(plan)
            raise
        view = {"plan": None, "exit": code, "log": log, "changes": [], "restored": False,
                "tools": {"from": before_tools, "to": tools}, "expiresIn": PLAN_TTL}
        if code != 0:
            view["restored"] = settle_plan(plan)[0]
            return 200, view
        plan["log"] = log
        schedule_expire(plan, PLAN_TTL)
        S.plan = plan
        view.update(plan=plan["id"], changes=build_changes(choices, current, tools))
        return 200, view
    finally:
        sel.drop_lock(home)


def api_cancel(body):
    if not S.busy.acquire(blocking=False):
        raise Reply(409, "busy", "다른 요청이나 작업이 진행 중")
    try:
        if not S.plan or body.get("plan") != S.plan["id"]:
            raise Reply(400, "no_plan", "지금 미리보기가 아님")
        try:
            sel.take_lock(sel.home())
        except sel.Busy as e:
            raise Reply(409, "busy", e.message())
        try:
            restored, message = settle_plan(drop_plan())
        finally:
            sel.drop_lock(sel.home())
        return 200, {"restored": restored, "message": message}
    finally:
        S.busy.release()


# --- install --------------------------------------------------------------------------------------------------------------


def api_install(body):
    if not S.busy.acquire(blocking=False):
        raise Reply(409, "busy", "다른 요청이나 작업이 진행 중")
    handed_off = False
    try:
        plan = S.plan
        if not plan or body.get("plan") != plan["id"]:
            raise Reply(400, "no_plan", "지금 미리보기가 아님")
        try:
            unchanged = {p: sel.digest(p) for p in plan["written"]} == plan["written"]
        except (OSError, sel.NotRegular):
            unchanged = False
        if not unchanged:
            settle_plan(drop_plan(), restore=False)
            raise Reply(409, "setup_changed", "미리보기 뒤에 설정 파일이 바뀜: 미리보기를 다시 한다")
        run = next_run_dir()
        (run / "logs" / "dry-run.log").write_text(plan["log"], encoding="utf-8")
        with open(run / "logs" / "install.log", "wb") as out:
            proc = spawn([str(ROOT / "install.sh"), "--project", S.project], out)
        S.child = proc
        drop_plan()
        clear_pending()
        job = {"id": secrets.token_hex(8), "state": "running", "exit": None, "verdict": [],
               "run": f"reports/{run.name}", "started": int(time.time()), "ended": None,
               "log_path": str(run / "logs" / "install.log")}
        S.job = job
        S.job_thread = threading.Thread(target=run_job, args=(job, proc, run, plan["written"]))
        S.job_thread.start()
        handed_off = True
        return 202, {"job": job["id"]}
    finally:
        if not handed_off:
            S.busy.release()


def snapshot(run):
    """snapshot.sh into <run>/snapshot. Returns the stop line to add, or None."""
    try:
        done = subprocess.run([str(ROOT / "snapshot.sh"), str(run / "snapshot")], cwd=S.project, env=child_env(),
                              stdin=subprocess.DEVNULL, capture_output=True, timeout=SNAPSHOT_TIMEOUT)
    except subprocess.TimeoutExpired:
        return "snapshot.sh 실패 (exit 124)"
    (run / "logs" / "snapshot.log").write_bytes(done.stdout + done.stderr)
    return None if done.returncode == 0 else f"snapshot.sh 실패 (exit {done.returncode})"


def finish_lines(run, written):
    """Server-added stop lines after a normal end: snapshot, setup copies, setup hash check."""
    extra = []
    line = snapshot(run)
    if line:
        extra.append(line)
    g, p = setup_paths()
    for src, dst in ((g, "manifest-setup.global.md"), (p, "manifest-setup.project.md")):
        try:
            data = sel.read_setup_file(src)
        except (OSError, sel.NotRegular):
            continue
        if data is not None:
            (run / dst).write_bytes(data)
    try:
        changed = {path: sel.digest(path) for path in written} != written
    except (OSError, sel.NotRegular):
        changed = True
    if changed:
        extra.append("설정 파일이 설치 중에 바뀜")
    return extra


def run_job(job, proc, run, written):
    try:
        code = proc.wait()
        signum = job.get("stop_signal")
        log_path = Path(job["log_path"])
        if signum:
            with open(log_path, "a", encoding="utf-8") as f:
                f.write(f"\n== 서버 종료로 중단 (signal {signum})\n")
            extra = [f"서버 종료로 중단 (signal {signum})"]
        else:
            extra = finish_lines(run, written)
        text = log_path.read_text(encoding="utf-8", errors="replace")
        verdict = [{"level": lv, "line": ln} for lv, ln in sel.verdict(text, sel.read(sel.CONFLICTS_DOC))]
        verdict += [{"level": "stop", "line": ln} for ln in extra]
        body = "".join(f"{v['level']}\t{v['line']}\n" for v in verdict)
        (run / "logs" / "verdict.txt").write_text(body, encoding="utf-8")
        stops = any(v["level"] == "stop" for v in verdict)
        job.update(exit=code, verdict=verdict, ended=int(time.time()),
                   state="failed" if code != 0 or signum else "needs_check" if stops else "succeeded")
    except Exception:
        traceback.print_exc()
        job.update(state="failed", ended=int(time.time()))
    finally:
        S.child = None
        S.busy.release()


# --- shutdown ----------------------------------------------------------------------------------------------------------


def stop_child(child):
    kill_group(child, signal.SIGTERM)
    deadline = time.time() + KILL_GRACE
    while child.poll() is None and time.time() < deadline:
        time.sleep(0.1)
    if child.poll() is None:
        kill_group(child, signal.SIGKILL)
        child.wait()
    lock = sel.home() / "lock"
    if sel._lock_pid(lock) == child.pid:
        shutil.rmtree(lock, ignore_errors=True)


def restore_pending_plan():
    plan = drop_plan()
    if not plan:
        return
    home = sel.home()
    try:
        sel.take_lock(home)
    except sel.Busy as e:
        print(f"WARN: 미리보기를 되돌리지 못함: {e.message()}", file=sys.stderr, flush=True)
        return
    try:
        settle_plan(plan)
    finally:
        sel.drop_lock(home)


def stop(signum):
    print(f"stopping (signal {signum})", file=sys.stderr, flush=True)
    child = S.child
    if S.job and S.job["state"] == "running":
        S.job["stop_signal"] = signum
    if child and child.poll() is None:
        stop_child(child)
    if S.job_thread:
        S.job_thread.join()
    restore_pending_plan()
    S.httpd.shutdown()
    remove_open_file()
    print("stopped", file=sys.stderr, flush=True)


def on_signal(signum, _frame):
    if S.stopping.is_set():
        return
    S.stopping.set()
    S.stop_thread = threading.Thread(target=stop, args=(signum,))
    S.stop_thread.start()


# --- HTTP -------------------------------------------------------------------------------------------------------------------


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_args):
        pass

    def end_headers(self):
        for key, value in SECURITY_HEADERS:
            self.send_header(key, value)
        super().end_headers()

    def reply(self, code, payload, ctype="application/json; charset=utf-8", headers=()):
        data = payload if isinstance(payload, bytes) else json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        for key, value in headers:
            self.send_header(key, value)
        self.end_headers()
        self.wfile.write(data)

    def fail(self, code, error, message, headers=()):
        self.reply(code, {"error": error, "message": message}, headers=headers)

    def refused(self):
        """Checks 1-3 of the contract. True when a reply was sent."""
        if S.stopping.is_set():
            self.fail(503, "shutting_down", "서버가 종료 중")
            return True
        port = S.port
        origin = self.headers.get("Origin")
        if (self.headers.get("Host") not in (f"127.0.0.1:{port}", f"localhost:{port}")
                or (origin is not None and origin not in (f"http://127.0.0.1:{port}", f"http://localhost:{port}"))):
            self.fail(403, "forbidden", "허용되지 않은 요청")
            return True
        return False

    def token_ok(self):
        token = self.headers.get("X-Token")
        if not token or not token.isascii():
            return False
        return secrets.compare_digest(token.encode("ascii"), S.token.encode("ascii"))

    def json_body(self):
        length = self.headers.get("Content-Length", "0")
        if not (length.isascii() and length.isdigit()):
            raise Reply(400, "bad_json", "Content-Length가 정수가 아님")
        length = int(length)
        if length > MAX_BODY:
            raise Reply(413, "too_large", "본문이 1 MiB를 넘음")
        try:
            data = json.loads(self.rfile.read(length).decode("utf-8"))
        except ValueError:
            data = None
        if not isinstance(data, dict):
            raise Reply(400, "bad_json", "본문이 JSON 객체가 아님")
        return data

    def drain(self):
        """Read and drop a refused body (bounded) so the client sees our reply, not a reset."""
        try:
            left = min(int(self.headers.get("Content-Length", "0")), DRAIN_LIMIT)
            self.connection.settimeout(2)
            while left > 0:
                chunk = self.rfile.read(min(65536, left))
                if not chunk:
                    break
                left -= len(chunk)
        except (ValueError, OSError):
            pass

    def handle_request(self, method):
        if self.refused():
            return
        if method not in ("GET", "POST"):
            return self.fail(405, "method_not_allowed", "GET과 POST만 받는다", headers=(("Allow", "GET, POST"),))
        parts = urlsplit(self.path)
        allowed = ROUTES.get(parts.path)
        if allowed is None:
            return self.fail(404, "not_found", "없는 경로")
        if allowed != method:
            return self.fail(405, "method_not_allowed", f"{parts.path}는 {allowed}만 받는다",
                             headers=(("Allow", allowed),))
        if parts.path != "/" and not self.token_ok():
            return self.fail(403, "forbidden", "허용되지 않은 요청")
        try:
            if parts.path == "/":
                return self.page()
            body = self.json_body() if method == "POST" else None
            handlers = {"/api/state": api_state, "/api/job": lambda: api_job(parts.query),
                        "/api/plan": lambda: api_plan(body), "/api/cancel": lambda: api_cancel(body),
                        "/api/install": lambda: api_install(body)}
            self.reply(*handlers[parts.path]())
        except Reply as r:
            self.fail(r.code, r.error, r.message, r.headers)
            if r.code == 413:
                self.drain()
        except Exception:
            traceback.print_exc()
            self.fail(500, "internal", "서버 오류: 서버 터미널의 오류를 본다")

    def page(self):
        nonce = secrets.token_urlsafe(16)
        try:
            payload = bp.build_payload(None, None, claude_selected=True)
            payload["server"] = True
            data = bp.render(payload, nonce).encode("utf-8")
        except Exception:
            traceback.print_exc()
            return self.fail(500, "page_failed", PAGE_FAILED)
        csp = (f"default-src 'none'; script-src 'nonce-{nonce}'; style-src 'unsafe-inline' https://fonts.googleapis.com; "
               "font-src https://fonts.gstatic.com; connect-src 'self'; img-src 'self' data:; base-uri 'none'; "
               "form-action 'none'; frame-ancestors 'none'")
        self.reply(200, data, "text/html; charset=utf-8", headers=(("Content-Security-Policy", csp),))

    def do_GET(self):
        self.handle_request("GET")

    def do_POST(self):
        self.handle_request("POST")

    def do_other(self):
        self.handle_request(self.command)

    do_HEAD = do_OPTIONS = do_PUT = do_DELETE = do_PATCH = do_other


# --- start ------------------------------------------------------------------------------------------------------------------


def parse_record(raw):
    """The crash record as {pid, plan}; ValueError when it is not a record this server wrote."""
    if raw is None:
        raise ValueError("no record")
    rec = json.loads(raw.decode("utf-8"))
    pid, files = rec["pid"], rec["files"]
    if not isinstance(rec, dict) or type(pid) is not int or pid < 1 or not isinstance(files, list):
        raise ValueError("bad record")
    before, written = {}, {}
    for f in files:
        path, old, digest = f["path"], f["before"], f["written"]
        if not (isinstance(path, str) and isinstance(digest, str) and (old is None or isinstance(old, str))):
            raise ValueError("bad file entry")
        before[path] = None if old is None else base64.b64decode(old, validate=True)
        written[path] = digest
    project = rec.get("project")
    return pid, project if isinstance(project, str) else "", {"before": before, "written": written}


def say(text):
    print(text, file=sys.stderr, flush=True)


def load_records():
    """[{path, pid, project, before, written}] of every pending-plan-*.json; anything unusable is
    reported and left (not a regular file) or removed (not a record)."""
    records = []
    for name in sorted(n for n in os.listdir(sel.home()) if n.startswith(PENDING_PREFIX) and n.endswith(".json")):
        path = str(sel.home() / name)
        try:
            sel.check_regular([path])
        except sel.NotRegular:
            say(f"미리보기 기록이 일반 파일이 아님: 건드리지 않음: {path}")
            continue
        try:
            pid, project, plan = parse_record(sel.read_nofollow(path))
        except (OSError, ValueError, KeyError, TypeError):
            say(f"미리보기 기록이 깨짐: 아무것도 쓰지 않고 지운다: {path}")
            os.unlink(path)
            continue
        if pid != os.getpid() and sel._alive(pid):
            say(f"미리보기 기록의 서버(pid {pid})가 살아 있음: 건드리지 않음: {path}")
            continue
        records.append({"path": path, "pid": pid, "project": project, **plan})
    return records


def label(path):
    return "전역" if path == setup_paths()[0] else "지역"


def recover_pending():
    """A server that died (SIGKILL, power) can leave a preview on disk. Put this server's two setup files
    back from every dead server's record, only where the file still holds what that preview wrote, and
    pass again until nothing changes (two previews of the global file undo in reverse order). Entries of
    other projects stay in their record until that project's server starts."""
    sel.home().mkdir(parents=True, exist_ok=True)
    if not any(n.startswith(PENDING_PREFIX) for n in os.listdir(sel.home())):
        return
    try:
        sel.take_lock(sel.home())
    except sel.Busy as e:
        say(f"미리보기 기록이 있으나 {e.message()}: 건드리지 않음")
        return
    try:
        mine = set(setup_paths())
        records = load_records()
        for rec in records:
            rec["todo"], rec["done"] = [p for p in rec["before"] if p in mine], []
        for _ in range(len(records) + 1):
            moved = False
            for rec in records:
                for path in list(rec["todo"]):
                    one = {"before": {path: rec["before"][path]}, "written": {path: rec["written"][path]}}
                    restored, skipped = restore_plan(one)
                    if not skipped:
                        rec["todo"].remove(path)
                        if restored:
                            rec["done"].append(label(path))
                            moved = True
            if not moved:
                break
        for rec in records:
            settle_record(rec, mine)
    finally:
        sel.drop_lock(sel.home())


def settle_record(rec, mine):
    """Report what happened to one record, keep the entries only another project's server can restore."""
    keep = {}
    for path in rec["before"]:
        if path in mine:
            continue
        if os.path.isabs(path) and os.path.basename(path) == sel.SETUP_NAME:
            keep[path] = rec["before"][path]
            say(f"다른 프로젝트 기록의 파일은 건드리지 않음: {path} (그 프로젝트에서 서버를 켜면 되돌린다. 원래 내용은 {path}.bak)")
        else:
            say(f"기록의 알 수 없는 경로는 쓰지 않음: {path}")
    parts = ([f"되돌렸다 ({', '.join(rec['done'])})"] if rec["done"] else []) + \
            ([f"그 뒤 바뀐 파일은 건드리지 않음 ({', '.join(label(p) for p in rec['todo'])})"] if rec["todo"] else [])
    if parts or not keep:
        say("이전 서버가 남긴 미리보기: " + ", ".join(parts or ["되돌릴 내용이 없었다"]))
    if keep:
        write_record(rec["path"], rec["pid"], rec["project"], keep, {p: rec["written"][p] for p in keep})
    else:
        os.unlink(rec["path"])


def shown(path):
    home, text = str(Path.home()), str(path)
    return "~" + text[len(home):] if text.startswith(home + os.sep) else text


def main(argv=None):
    global S
    parser = argparse.ArgumentParser(prog="serve-picker.py")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--project", default=".")
    args = parser.parse_args(argv)
    try:
        project = str(sel.project_dir(args.project))
    except sel.SelectionError as e:
        print(f"ERROR: {e.messages[0]}", file=sys.stderr)
        return 1
    S = Server(project, secrets.token_urlsafe(32))
    recover_pending()
    try:
        S.httpd = ThreadingHTTPServer(("127.0.0.1", args.port), Handler)
    except OSError as e:
        print(f"ERROR: 포트를 열 수 없음: {args.port} ({e.strerror})", file=sys.stderr)
        return 1
    S.port = S.httpd.server_address[1]
    try:
        S.open_path = write_open_file(S.port)
    except OSError as e:
        S.httpd.server_close()
        print(f"ERROR: 열기 파일을 쓸 수 없음: {sel.home() / f'open-{S.port}.html'} ({e.strerror})", file=sys.stderr)
        return 1
    for signum in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
        signal.signal(signum, on_signal)
    print(f"http://127.0.0.1:{S.port}/ (project: {Path(project).name}) open: {shown(S.open_path)}", flush=True)
    try:
        S.httpd.serve_forever(poll_interval=0.2)
    finally:
        if S.stop_thread:
            S.stop_thread.join()
        S.httpd.server_close()
        remove_open_file()
    return 0


if __name__ == "__main__":
    sys.exit(main())
