#!/usr/bin/env bash
# N23/N24: ensure_clone --update-clones with/without reply-language blocks.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_ROOT/lib/common.sh"
source "$REPO_ROOT/lib/targets.sh"
source "$REPO_ROOT/lib/repos.sh"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
HOME="$T/home"; STORE_DIR="$T/store"; STATE_FILE="$T/install-links"
SOURCES_FILE="$T/sources"; : > "$SOURCES_FILE"
mkdir -p "$HOME" "$STORE_DIR" "$T/remote.git" "$T/work/skills/s"

fail() { echo "FAIL: $*" >&2; exit 1; }

git -C "$T/remote.git" init --bare -b main >/dev/null 2>&1 \
  || { git -C "$T/remote.git" init --bare >/dev/null; git -C "$T/remote.git" symbolic-ref HEAD refs/heads/main; }
git -C "$T/work" init -b main >/dev/null 2>&1 || { git -C "$T/work" init >/dev/null; git -C "$T/work" checkout -b main; }
git -C "$T/work" config user.email t@t
git -C "$T/work" config user.name t
printf '%s\n' '---' 'name: s' '---' 'body' > "$T/work/skills/s/SKILL.md"
git -C "$T/work" add -A && git -C "$T/work" commit -m init >/dev/null
git -C "$T/work" remote add origin "$T/remote.git"
git -C "$T/work" push -u origin main >/dev/null
git clone -b main "$T/remote.git" "$STORE_DIR/demo" >/dev/null 2>&1
[ -f "$STORE_DIR/demo/skills/s/SKILL.md" ] || fail "fixture clone empty"

# --- N24 ---
printf '%s\n' '---' 'name: s' '---' 'upstream change' > "$T/work/skills/s/SKILL.md"
git -C "$T/work" add -A && git -C "$T/work" commit -m up1 >/dev/null
git -C "$T/work" push origin main >/dev/null
UPDATE_CLONES=1
set +e
ensure_clone demo unused/path
rc=$?
set -e
[ "$rc" = 0 ] || fail "N24 ensure_clone exited $rc (expected 0) with unmarked SKILL.md"
grep -q 'upstream change' "$STORE_DIR/demo/skills/s/SKILL.md" || fail "N24 pull did not apply"

# --- N23 success path ---
stamp_reply_language_file "$STORE_DIR/demo/skills/s/SKILL.md"
grep -q "$REPLY_LANG_BEGIN" "$STORE_DIR/demo/skills/s/SKILL.md" || fail "N23 stamp missing"
echo user-only > "$STORE_DIR/demo/user-local.txt"
printf '%s\n' '---' 'name: s' '---' 'upstream two' > "$T/work/skills/s/SKILL.md"
git -C "$T/work" add -A && git -C "$T/work" commit -m up2 >/dev/null
git -C "$T/work" push origin main >/dev/null
UPDATE_CLONES=1
set +e
ensure_clone demo unused/path
rc=$?
set -e
[ "$rc" = 0 ] || fail "N23 ensure_clone exited $rc after marked pull"
grep -q 'upstream two' "$STORE_DIR/demo/skills/s/SKILL.md" || fail "N23 pull blocked by reply-language"
[ -f "$STORE_DIR/demo/user-local.txt" ] || fail "N23 deleted user-local.txt"

# --- N23 restore on failed pull ---
printf '%s\n' '---' 'name: s' '---' 'local dirty' > "$STORE_DIR/demo/skills/s/SKILL.md"
stamp_reply_language_file "$STORE_DIR/demo/skills/s/SKILL.md"
printf '%s\n' '---' 'name: s' '---' 'upstream three' > "$T/work/skills/s/SKILL.md"
git -C "$T/work" add -A && git -C "$T/work" commit -m up3 >/dev/null
git -C "$T/work" push origin main >/dev/null
UPDATE_CLONES=1
set +e
out="$(ensure_clone demo unused/path 2>&1)"
rc=$?
set -e
[ "$rc" = 0 ] || fail "N23 ensure_clone exited $rc on failed pull"
[[ "$out" == *"clone 갱신 실패"* ]] || fail "N23 missing warn: $out"
grep -q "$REPLY_LANG_BEGIN" "$STORE_DIR/demo/skills/s/SKILL.md" || fail "N23 block not restored after failed pull"
[ -f "$STORE_DIR/demo/user-local.txt" ] || fail "N23 removed user-local on failed pull"

# --- N25: line endings (LF/CRLF) survive stamp + strip ---
# Source files are committed with core.autocrlf=false, so CRLF is in the blob.
R="$T/crlf"; mkdir -p "$R/work"
git -C "$R" init --bare -b main remote.git >/dev/null 2>&1 \
  || { git init --bare "$R/remote.git" >/dev/null; git -C "$R/remote.git" symbolic-ref HEAD refs/heads/main; }
git -C "$R/work" init -b main >/dev/null 2>&1 || { git -C "$R/work" init >/dev/null; git -C "$R/work" checkout -b main; }
for g in "$R/work"; do
  git -C "$g" config user.email t@t; git -C "$g" config user.name t; git -C "$g" config core.autocrlf false
done
crlf_files="fm_lf nofm_lf fm_crlf nofm_crlf"
for n in $crlf_files; do mkdir -p "$R/work/skills/$n"; done
printf '%s\n' '---' 'name: a' '---' 'body' > "$R/work/skills/fm_lf/SKILL.md"
printf '%s\n' '# title' 'body' > "$R/work/skills/nofm_lf/SKILL.md"
printf '%s\r\n' '---' 'name: a' '---' 'body' > "$R/work/skills/fm_crlf/SKILL.md"
printf '%s\r\n' '# title' 'body' > "$R/work/skills/nofm_crlf/SKILL.md"
git -C "$R/work" add -A && git -C "$R/work" commit -m init >/dev/null
git -C "$R/work" remote add origin "$R/remote.git"
git -C "$R/work" push -u origin main >/dev/null
git -c core.autocrlf=false clone -b main "$R/remote.git" "$STORE_DIR/crlf" >/dev/null 2>&1
git -C "$STORE_DIR/crlf" config core.autocrlf false
cl() { printf '%s' "$STORE_DIR/crlf/skills/$1/SKILL.md"; }

for n in $crlf_files; do
  cp "$(cl "$n")" "$T/orig.$n"
  stamp_reply_language_file "$(cl "$n")"
  grep -q "$REPLY_LANG_BEGIN" "$(cl "$n")" || fail "N25 $n stamp missing"
  python3 -I - "$(cl "$n")" "$T/orig.$n" "$REPLY_LANG_BEGIN" <<'PY' || fail "N25 $n stamped layout wrong"
import sys
stamped = open(sys.argv[1], "rb").read(); orig = open(sys.argv[2], "rb").read()
begin = sys.argv[3].encode()
eol = b"\r\n" if b"\r\n" in orig else b"\n"
assert stamped.count(b"\n") == stamped.count(eol) if eol == b"\r\n" else b"\r" not in stamped, "mixed line endings"
close = eol + b"---" + eol
if orig.startswith(b"---" + eol):
    cut = orig.find(close, 4) + len(close)
    assert stamped.startswith(orig[:cut]), "frontmatter moved"
    assert stamped.find(begin) > cut - 1, "block not after frontmatter"
    assert stamped.endswith(orig[cut:]), "body changed"
else:
    assert stamped.startswith(begin), "block not first"
    assert stamped.endswith(orig), "body changed"
PY
done
set +e; ensure_clone crlf unused/path; rc=$?; set -e
[ "$rc" = 0 ] || fail "N25 ensure_clone exited $rc"
for n in $crlf_files; do
  cmp -s "$(cl "$n")" "$T/orig.$n" || fail "N25 $n not byte-identical after stamp + strip"
done
git -C "$STORE_DIR/crlf" diff --quiet || fail "N25 strip left local changes"

# upstream edits a CRLF file the clone had stamped: pull must work, bytes = upstream
stamp_reply_language_file "$(cl fm_crlf)"
printf '%s\r\n' '---' 'name: a' '---' 'upstream crlf' > "$R/work/skills/fm_crlf/SKILL.md"
git -C "$R/work" add -A && git -C "$R/work" commit -m up >/dev/null
git -C "$R/work" push origin main >/dev/null
set +e; ensure_clone crlf unused/path; rc=$?; set -e
[ "$rc" = 0 ] || fail "N25 ensure_clone exited $rc after upstream CRLF edit"
cmp -s "$(cl fm_crlf)" "$R/work/skills/fm_crlf/SKILL.md" || fail "N25 pulled CRLF file is not the upstream bytes"

# failed pull: block comes back, every other byte stays
printf '%s\r\n' '---' 'name: a' '---' 'local dirty' > "$(cl fm_crlf)"
cp "$(cl fm_crlf)" "$T/dirty.crlf"
stamp_reply_language_file "$(cl fm_crlf)"
cp "$(cl fm_crlf)" "$T/dirty.crlf.stamped"
printf '%s\r\n' '---' 'name: a' '---' 'upstream again' > "$R/work/skills/fm_crlf/SKILL.md"
git -C "$R/work" add -A && git -C "$R/work" commit -m up2 >/dev/null
git -C "$R/work" push origin main >/dev/null
set +e; out="$(ensure_clone crlf unused/path 2>&1)"; rc=$?; set -e
[ "$rc" = 0 ] || fail "N25 ensure_clone exited $rc on failed pull"
[[ "$out" == *"clone 갱신 실패"* ]] || fail "N25 missing warn: $out"
cmp -s "$(cl fm_crlf)" "$T/dirty.crlf.stamped" || fail "N25 failed pull did not restore the exact stamped bytes"

# --- install.sh end to end: --dry-run --update-clones must not exit 1 ---
# ensure_clone's last command once returned 1 when no clone had a block (marked
# empty under DRY_RUN=1), and set -e ended install.sh silently.
E2E="$T/e2e"; mkdir -p "$E2E/work/skills/hallmark" "$E2E/proj" "$E2E/oh"
git -C "$E2E/work" init -b main >/dev/null 2>&1 || { git -C "$E2E/work" init >/dev/null; git -C "$E2E/work" checkout -b main; }
git -C "$E2E/work" config user.email t@t
git -C "$E2E/work" config user.name t
printf '%s\n' '---' 'name: hallmark' '---' 'body' > "$E2E/work/skills/hallmark/SKILL.md"
git -C "$E2E/work" add -A && git -C "$E2E/work" commit -m init >/dev/null
printf '%s\n' '# AI 툴 선택' '- [x] Codex' '' '# 스킬' '' '## 1. hallmark' '- [ ] 미설치' '- [x] 전역' '- [ ] 지역' > "$E2E/oh/manifest-setup.local.md"

run_install() { # <marked 0|1> <flags...> ; echoes install.sh output, returns its exit code
  local marked="$1"; shift
  rm -rf "$E2E/store" "$E2E/home"; mkdir -p "$E2E/home"
  git clone -b main "$E2E/work" "$E2E/store/hallmark" >/dev/null 2>&1
  [ "$marked" = 0 ] || stamp_reply_language_file "$E2E/store/hallmark/skills/hallmark/SKILL.md"
  env HOME="$E2E/home" OPENSKILL_HOME="$E2E/oh" OPENSKILL_STORE="$E2E/store" OPENSKILL_BACKUP="$E2E/bak" \
    /bin/bash "$REPO_ROOT/install.sh" --project "$E2E/proj" "$@" 2>&1
}
DRY_RUN=0
for marked in 0 1; do
  for flags in "--dry-run --update-clones" "--update-clones" "--link-only --update-clones" "--dry-run"; do
    set +e; out="$(run_install "$marked" $flags)"; rc=$?; set -e
    [ "$rc" = 0 ] || fail "e2e marked=$marked [$flags] exit $rc: $(printf '%s\n' "$out" | tail -n 2)"
    [[ "$out" == *"Processed 1/1 entries."* ]] || fail "e2e marked=$marked [$flags] no Processed line"
  done
done

echo "PASS ensure_clone N23 N24 N25 dry-run-update-clones"
