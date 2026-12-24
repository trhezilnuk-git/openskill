#!/usr/bin/env python3
"""Serve picker.html and manifest-setup.local.md next to it and in parents.

file:// cannot read parent directories. This server answers
manifest-setup.local.md when the resolved path is the served folder or a
parent of it, and the global setup file named in picker.html. It does not
write files.
"""

import argparse
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlparse

ROOT = Path(__file__).resolve().parents[1]
NAME = "manifest-setup.local.md"


def global_setup():
    picker = ROOT / "picker.html"
    if not picker.is_file():
        picker = ROOT / "openskill-install" / "picker.html"
    if not picker.is_file():
        return None
    text = picker.read_text(encoding="utf-8")
    marker = '"globalSetup": "'
    start = text.find(marker)
    if start < 0:
        return None
    start += len(marker)
    end = text.find('"', start)
    return Path(text[start:end].encode("utf-8").decode("unicode_escape"))


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def translate_path(self, path):
        if urlparse(path).path.endswith("/" + NAME):
            return str(self.root() / "missing-manifest")
        return super().translate_path(path)

    def root(self):
        return ROOT

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_GET(self):
        parsed = urlparse(self.path)
        if parsed.path == "/openskill-manifest":
            return self.serve_named(parse_qs(parsed.query).get("path", [""])[0])
        if parsed.path.endswith("/" + NAME):
            return self.serve_relative(unquote(parsed.path))
        return super().do_GET()

    def serve_relative(self, url_path):
        raw = unquote(url_path)
        root = self.root()
        target = (root / raw.lstrip("/")).resolve()
        if target.name != NAME or not self.near_root(target.parent):
            self.send_error(404)
            return
        if not target.is_file():
            self.send_error(404)
            return
        body = target.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", "text/markdown; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def near_root(self, folder):
        root = self.root()
        folder = folder.resolve()
        return folder == root or root in folder.parents

    def serve_named(self, raw):
        allowed = global_setup()
        target = Path(raw).expanduser()
        if allowed is None or target != allowed or not target.is_file():
            self.send_error(404)
            return
        body = target.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", "text/markdown; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def main():
    global ROOT
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--directory", type=Path, default=ROOT)
    args = parser.parse_args()
    ROOT = args.directory.resolve()
    server = ThreadingHTTPServer(("127.0.0.1", args.port), Handler)
    print(f"http://127.0.0.1:{args.port}/picker.html root={ROOT}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
