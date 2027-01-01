# F01 전역 스킬 부트스트랩 — api_spec

## 1. 개요

- **목적**: [AGENTS.md](../../../AGENTS.md)의 절차 부분으로 전역 스킬 `openskill`의 `SKILL.md`를 만들고, 이 컴퓨터에서 찾은 AI 툴의 전역 스킬 디렉토리에 링크한다. `install.sh`는 이 스킬이 AGENTS.md보다 오래됐으면 경고한다.
- **근거 코드**: `bootstrap.sh`(`tool_dirs`, `render_skill`, 본문), `install.sh`(AGENTS.md와 SKILL.md의 시각 비교 부분)
- **규칙 원본**: [AGENTS.md](../../../AGENTS.md)의 "설치 요청 처리 절차" 0단계와 1단계(툴 확인 표), "문서" 표의 `bootstrap.sh` 행. 이 문서는 규칙을 옮기지 않고 코드가 실제로 하는 일을 적는다.
- **목록**: [feature_set.md](../feature_set.md)의 F01 행
- **흐름**: [dataflow.md](dataflow.md)

## 2. 명령과 옵션

| 명령 | 소유 | 하는 일 |
|------|------|---------|
| `bootstrap.sh` | F01 | 옵션 없이 실행하면 `SKILL.md`를 쓰고 `repo` 파일을 쓰고, 옛 이름(`openskill-install`) 링크를 지운 뒤 툴 디렉토리마다 링크한다 |
| `bootstrap.sh --dry-run` | F01 | `DRY_RUN=1`. 쓸 파일, 지울 옛 링크, 만들 링크를 `[dry-run]` 줄로만 출력하고 종료 0. 파일·링크·`install-links`를 바꾸지 않는다 |

- 첫 번째 인자(`$1`)만 검사한다. `--dry-run` 뒤에 붙은 인자는 읽지 않는다(규칙과 어긋나는 내용은 아니다).
- 다른 첫 인자는 `ERROR: Unknown option: <arg>`로 종료 1.
- `install.sh`의 `--dry-run`(F05)은 이 스크립트와 따로 해석된다. `install.sh`가 F01에 관여하는 곳은 시각 비교 경고 하나뿐이다(5.3절).

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | F01에서의 쓰임 |
|------|------|--------|------|----------------|
| `OPENSKILL_HOME` | 환경변수 | `~/.openskill` | [F04](../setup-config/api_spec.md) | `SKILL.md`, `repo`, `install-links`를 두는 위치 |
| `HOME` | 환경변수 | | [F04](../setup-config/api_spec.md) | `tool_dirs`가 내는 전역 스킬 디렉토리의 기준, 툴 감지 때 `~/.vscode/extensions`·`~/.cursor/extensions` 위치 |
| `PATH` | 환경변수 | | 시스템 | `tool_dirs`가 `command -v claude`처럼 CLI를 찾는다 |
| `REPO_ROOT` | 내부 | `bootstrap.sh`가 있는 폴더 | 각 스크립트 | `AGENTS.md`의 위치, `SKILL.md` 본문과 `repo` 파일에 적는 저장소 경로 |
| `STATE_FILE` | 내부 | `$OPENSKILL_HOME/install-links` | [F06](../link-management/api_spec.md) | `migrate_state`, `link_one`이 쓰는 링크 소유 기록 |
| `SKILL_DIR` | 내부 | `$OPENSKILL_HOME/skill/openskill` | F01 | `SKILL.md`를 쓰는 폴더이자 각 툴 디렉토리 링크의 대상 |
| `SKILL_NAME`, `OLD_SKILL_NAME`, `OLD_SKILL_DIR` | 내부 | `openskill`, `openskill-install`, `$OPENSKILL_HOME/skill/openskill-install` | F01 | 옛 이름에서 옮길 때 지울 링크·기록·폴더를 가리킨다(4.7절) |
| `DRY_RUN` | 내부 | `0` (`lib/common.sh`) | [F05](../repo-install/api_spec.md) | `--dry-run`이면 `1` |
| `CONFLICTS` | 내부 | `0` (`lib/common.sh`) | [F06](../link-management/api_spec.md) | `link_one`이 CONFLICT마다 1 더한다. 끝에서 0이 아니면 `die` |

## 4. 입력·출력 파일

### 4.1 `AGENTS.md` (R)

- 경로: `<저장소>/AGENTS.md`. 규칙의 원본이며 사람이 고친다.
- `render_skill`이 `## 설치 요청 처리 절차` 줄부터 `## Flow` 줄 앞까지를 `awk`로 잘라 쓴다. 이 범위에는 "설치 요청 처리 절차"와 "초기화 절차"가 들어간다.
- 잘라 낸 줄 중 마크다운 링크의 대상이 `<이름>.md`뿐인 것(이름은 영문자·숫자·`_`·`.`·`-`)은 대상이 `<저장소 절대 경로>/<이름>.md`로 바뀐다. 하위 폴더나 `#앵커`가 붙은 링크는 바뀌지 않는다.
- `## 설치 요청 처리 절차` 줄이 없으면 `bootstrap.sh`가 멈춘다(6절).
- `install.sh`도 이 파일의 수정 시각을 읽는다(5.3절).

### 4.2 `$OPENSKILL_HOME/skill/openskill/SKILL.md` (W)

생성 순서와 구성은 아래와 같다. 매 실행마다 전체를 다시 쓴다(`>` 덮어쓰기).

| 순서 | 내용 | 출처 |
|------|------|------|
| 1 | frontmatter: `name: openskill`, `description: ...`(한 줄) | `render_skill` 안의 고정 문구 |
| 2 | 제목 `# openskill`과 안내 문단 | `render_skill` 안의 고정 문구. `REPO_ROOT`, `OPENSKILL_HOME` 값이 들어간다 |
| 3 | `## 설치 요청 처리 절차` ~ `## Flow` 앞 | AGENTS.md(4.1절) |

- 안내 문단은 저장소 경로, 프로젝트 루트가 cwd라는 말, 전역·지역 설정 파일 위치, AGENTS.md는 필요한 구역만 읽으라는 말을 담는다.
- 따라서 생성된 `SKILL.md`에는 이 컴퓨터의 절대 경로가 들어간다. 저장소에 올리는 파일이 아니다.
- 읽는 쪽: AI 툴이 스킬로 불러온다. `install.sh`가 수정 시각만 비교한다.

### 4.3 `$OPENSKILL_HOME/repo` (W)

- 형식: 한 줄. 저장소의 절대 경로(`REPO_ROOT`)와 줄바꿈 하나.
- 쓰는 곳: `bootstrap.sh`(`printf '%s\n' "$REPO_ROOT"`). 읽는 곳: 에이전트(저장소 위치를 모를 때). 코드의 다른 스크립트는 읽지 않는다.

### 4.4 `$OPENSKILL_HOME/install-links` (W)

- 형식과 원본: [F06 api_spec](../link-management/api_spec.md) 4.1절. 한 줄에 `dest<TAB>repo`.
- F01은 `link_one`을 통해 툴 디렉토리마다 한 줄을 남긴다. `dest`는 `<툴 디렉토리>/openskill`, `repo`는 `openskill`이다.
- `install.sh`는 선택 목록에 `global|openskill`과 옛 이름 `global|openskill-install`을 고정으로 더해 이 링크들을 STALE로 보지 않게 한다(F06이 적는다). 옛 이름 기록이 남아 있으면 `install.sh`가 `bootstrap.sh`를 다시 실행하라고 경고하고 `--prune`도 지우지 않는다.

### 4.5 툴 디렉토리의 링크 (W, symlink)

- 경로: `tool_dirs`가 내는 디렉토리 아래 `openskill`. 대상은 `$SKILL_DIR`.
- 만드는 규칙(같은 이름의 기존 링크·실제 폴더 처리)은 `link_one`의 4갈래이며 원본은 [F06 api_spec](../link-management/api_spec.md) 5.2절이다.

### 4.6 툴 감지 때 보는 것 (R)

| 디렉토리 | 이 줄을 내는 조건(하나라도 맞으면) |
|----------|-------------------------------------|
| `$HOME/.claude/skills` | `command -v claude` |
| `$HOME/.agents/skills` | `command -v codex`, `command -v gemini`, `command -v cline`, 또는 `$HOME/.vscode/extensions`·`$HOME/.cursor/extensions` 바로 아래에 `saoudrizwan.claude-dev*` 폴더가 있음 |
| `$HOME/.gemini/antigravity/skills` | `command -v agy`, 또는 `/Applications` 바로 아래에 `Antigravity*.app`이 있음 |
| `$HOME/.cursor/skills` | `command -v cursor-agent`, 또는 `/Applications/Cursor.app` 폴더가 있음 |

- 툴이 하나도 없으면 `tool_dirs`는 빈 출력이고 `bootstrap.sh`가 멈춘다(6절).
- 이 감지는 설정 파일의 "AI 툴 선택"을 읽지 않는다. 설치된 툴 전부에 링크한다.

### 4.7 옛 이름에서 옮기기 (W: 삭제)

스킬 이름이 `openskill-install`이던 컴퓨터에서 `bootstrap.sh`를 다시 실행하면 옛 것을 지운다. 지울 대상은 `<툴 디렉토리>/openskill-install` 링크와 `install-links`의 `repo=openskill-install` 줄이다. 후보는 지금 `tool_dirs`의 디렉토리와 `install-links`에 적힌 옛 이름 줄의 `dest` 전부다(`tool_dirs`에서 빠진 툴 폴더 포함).

- **링크를 지우는 조건(셋 다)**: 심볼릭 링크다, `install-links`에 `openskill-install` 소유로 적혀 있다, 대상이 `$OPENSKILL_HOME/skill/openskill-install`이다. 하나라도 다르면(실제 폴더, 다른 대상의 링크, 기록에 없는 링크) 건드리지 않고 `WARN: kept <경로>`를 쓴다.
- 기록 줄은 링크를 지울 때, 또는 `dest`가 디스크에 없을 때만 지운다. 남긴 링크의 기록은 그대로다.
- **새 이름이 남의 것이면 멈춘다**: `<툴 디렉토리>/openskill`이 우리 링크가 아닌 링크이거나 실제 파일·폴더이면 `CONFLICT` 경고 뒤 `die`(종료 1)하고, 옛 링크·기록·폴더를 모두 그대로 둔다. 이 검사는 `SKILL.md`를 쓰기 전에 하며, 설치 스킬이 하나도 없는 상태를 만들지 않는다.
- 옛 폴더 `$OPENSKILL_HOME/skill/openskill-install`은 `SKILL.md`만 지우고 `rmdir`로 비었을 때만 없앤다. 다른 파일이 있거나, 우리가 지우지 않은 링크가 아직 그 폴더를 가리키면 남기고 `WARN`을 쓴다.
- 순서: 새 `SKILL.md` 쓰기 → 옛 링크·기록 삭제 → 옛 폴더 삭제 → 새 링크 만들기. 두 번 실행해도 결과가 같다.

### 4.8 옛 상태 폴더에서 옮기기

`OPENSKILL_HOME`을 지정하지 않았을 때의 기본값은 `lib/home.sh`(파이썬은 `scripts/selection.py`의 `home()`)가 정한다. `~/.openskill-install`이 있고 `~/.openskill/repo`가 없으면 옛 폴더, 아니면 `~/.openskill`이다. 그래서 옮기기 전에도 모든 스크립트가 같은 기록을 읽는다.

`bootstrap.sh`의 `move_home`이 옛 폴더의 항목을 `~/.openskill`로 옮긴다.

- 같은 이름이 새 폴더에 이미 있거나 옛 폴더에 `lock`이 있으면 아무것도 옮기지 않고 멈춘다. 새 폴더의 다른 파일(예: 예전 `repos/`)은 건드리지 않는다.
- `install-links`에 기록된 링크 중 옛 폴더를 가리키는 것은 새 폴더를 가리키게 바꾼다.
- `repo`는 마지막에 옮긴다. 중간에 멈추면 다시 실행해 이어서 옮긴다.

## 5. 함수 계약

### 5.1 `bootstrap.sh`의 함수

| 함수 | 인자 | 출력 | 반환 | 부르는 곳 |
|------|------|------|------|-----------|
| `tool_dirs` | 없음 | 4.6절 조건에 맞는 전역 스킬 디렉토리를 한 줄에 하나씩 stdout에 쓴다. 순서는 Claude, `.agents`, Antigravity, Cursor | 항상 0(마지막 `return 0`) | `bootstrap.sh` 본문 |
| `old_candidates` | 없음 | 지울 후보 옛 링크 경로(툴 디렉토리의 `openskill-install`과 `install-links`의 옛 이름 `dest`)를 중복 없이 한 줄에 하나씩 쓴다 | 0 | `bootstrap.sh` 본문 |
| `is_our_old_link` | 경로 | 없음. 4.7절 세 조건이 모두 맞으면 0 | 0 또는 1 | `bootstrap.sh` 본문 |
| `new_link_blocked` | 경로 | 없음. 새 이름 자리가 남의 것이면 0 | 0 또는 1 | `bootstrap.sh` 본문 |
| `render_skill` | 없음 | 4.2절의 `SKILL.md` 전체를 stdout에 쓴다 | 0 | `bootstrap.sh` 본문(dry-run의 줄 수 계산, 실제 쓰기) |

### 5.2 `bootstrap.sh` 본문의 순서

1. `source lib/common.sh`, 첫 인자 해석(2절).
2. `log "Repo: ..."` 출력.
3. AGENTS.md에 `## 설치 요청 처리 절차` 줄이 있는지, `tool_dirs`가 비어 있지 않은지 검사한다(6절).
4. `new_link_blocked`로 새 이름 자리를 검사해 `CONFLICT` 경고를 낸다.
5. `--dry-run`이면 `[dry-run]` 줄(지울 옛 링크 포함)을 쓰고 `exit 0`(4번에서 막혔으면 `die`). 이때 `migrate_state`도 부르지 않는다.
6. 막혔으면 `die`. 아니면 옛 상태 폴더 옮기기(4.8절) → `mkdir -p $SKILL_DIR` → `migrate_state` → `repo` 파일 쓰기 → `SKILL.md` 쓰기 → 옛 이름 정리(4.7절) → 툴 디렉토리마다 `link_one` + `log "linked ..."`.
7. `CONFLICTS`가 0이 아니면 `die`.

`link_one`이 CONFLICT나 SKIP으로 링크를 만들지 않아도 `linked <dir>/openskill` 줄은 그대로 출력된다. 판단은 stderr의 `WARN:` 줄과 마지막 종료 코드로 한다.

### 5.3 `install.sh`의 시각 비교 (F01 소유 부분)

- 위치: `install.sh` 본문에서 `migrate_state` 호출 바로 뒤.
- 조건: `$OPENSKILL_HOME/skill/openskill/SKILL.md`가 있고 `AGENTS.md`가 그 파일보다 **수정 시각이 더 새로울 때**(`-nt`).
- 동작: `WARN: AGENTS.md가 openskill 스킬보다 새로움 - <저장소>/bootstrap.sh 재실행`을 stderr에 쓰고 계속한다. 종료 코드에 영향이 없다.
- `SKILL.md`가 없으면 경고도 없다. 이 줄에 닿기 전에 전역 설정 파일 검사(`전역 설정 파일이 없음`)에서 멈출 수 있다([F04](../setup-config/api_spec.md)). `--dry-run`에서도 같은 경고가 나온다.
- 공용 함수 `log`·`die`·`warn`, `migrate_state`, `link_one`의 계약은 [F06 api_spec](../link-management/api_spec.md) 5.1·5.2절이 원본이다.

## 6. 출력 문구와 종료 코드

| 문구 (코드 그대로) | 스트림 | 함수 | 종료 |
|--------------------|--------|------|------|
| `Repo: <REPO_ROOT>  Home: <OPENSKILL_HOME>  dry-run=<0\|1>` | stdout | `log` | 계속 |
| `ERROR: Unknown option: <arg>` | stderr | `die` | 1 |
| `ERROR: AGENTS.md에 '## 설치 요청 처리 절차' 구역이 없음` | stderr | `die` | 1 |
| `ERROR: 설치된 AI 툴을 찾지 못함` | stderr | `die` | 1 |
| `  [dry-run] write <OPENSKILL_HOME>/repo, <SKILL_DIR>/SKILL.md (<N> lines)` | stdout | `log` | 계속 |
| `  [dry-run] remove old link <경로>` / `  [dry-run] keep <경로> (not ours: ...)` | stdout | `log` | 계속 |
| `  [dry-run] link <디렉토리>/openskill -> <SKILL_DIR>` | stdout | `log` | 이어서 `exit 0` |
| `removed old link <경로>` / `removed old skill folder <경로>` | stdout | `log` | 계속 |
| `WARN: kept <경로>: ...` | stderr | `warn` | 계속 |
| `wrote <SKILL_DIR>/SKILL.md` | stdout | `log` | 계속 |
| `linked <디렉토리>/openskill` | stdout | `log` | 계속 |
| `ERROR: openskill 링크 충돌 <N>건 - 위 CONFLICT 줄 확인` | stderr | `die` | 1 (새 이름 자리가 남의 것이면 옛 링크를 지우기 전에도 같은 문구, 끝에 `(옛 링크는 그대로 둠)`) |
| `WARN: AGENTS.md가 openskill 스킬보다 새로움 - <REPO_ROOT>/bootstrap.sh 재실행` | stderr | `warn` (`install.sh`) | 계속 |
| `WARN: 옛 이름 openskill-install 링크가 남아 있음 - <REPO_ROOT>/bootstrap.sh 를 다시 실행해 openskill 로 옮김 ...` | stderr | `warn` (`install.sh`) | 계속 |

- 링크 충돌·건너뜀 문구(`WARN: CONFLICT ...`, `WARN: SKIP ...`)는 `link_one`이 쓰며 원본은 [F06 api_spec](../link-management/api_spec.md) 6절이다. `install.sh`는 CONFLICT가 있어도 종료 코드가 바뀌지 않지만 `bootstrap.sh`는 마지막 줄에서 실패시킨다.
- 문구는 `${CONFLICTS}건`으로 쓰므로 UTF-8 로캘(예: `ko_KR.UTF-8`)의 bash 3.2에서도 위 `ERROR:` 줄이 그대로 나온다(`tests/bootstrap_conflicts_test.sh`).
- `bootstrap.sh`는 `set -euo pipefail`이다. 위 `die` 밖의 명령 실패(예: 쓰기 권한 없음)도 종료 코드가 0이 아니다.

## 7. 다른 feature와의 경계

| 계약 | 종류 | 방향 | 원본 문서 |
|------|------|------|-----------|
| `link_one`, `migrate_state`, `log`, `die` | 함수 | F01이 F06 함수를 부름 | [F06 api_spec](../link-management/api_spec.md) 5.1·5.2절 |
| `$OPENSKILL_HOME/install-links` | 파일 | F01이 `link_one`으로 씀(repo 이름 `openskill`) | [F06 api_spec](../link-management/api_spec.md) 4.1절 |
| `OPENSKILL_HOME` | 환경변수 | F04가 정함. F01이 읽음 | [F04 api_spec](../setup-config/api_spec.md) |
| `CONFLICTS`, `DRY_RUN` | 변수 | `lib/common.sh`가 초기화. F01이 읽음 | [F06](../link-management/api_spec.md), [F05](../repo-install/api_spec.md) |
| `AGENTS.md` | 파일 | 사람이 씀. F01이 읽음 | 이 문서 4.1절 |
| `SKILL.md`, `repo` | 파일 | F01이 씀. `install.sh`(시각)와 에이전트가 읽음 | 이 문서 4.2·4.3절 |
| 설치 요청 0단계 승인 | 절차 | 에이전트가 dry-run 결과를 보이고 승인을 받음 | [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 0단계 |

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 이 feature의 불일치(N18·N22·N26)는 모두 해결되어 이 절에서 뺐다. 지금 이 feature에 남은 불일치는 없다.

## 9. 확인 방법

```sh
# 함수 목록 대조: 출력이 없으면 통과
for n in tool_dirs render_skill; do grep -qw "$n" docs/design/bootstrap/api_spec.md || echo "MISSING $n"; done
# 문구 대조: 출력이 없으면 통과
for s in "Unknown option: " "구역이 없음" "설치된 AI 툴을 찾지 못함" "[dry-run] write " "[dry-run] link " \
         "링크 충돌 " "위 CONFLICT 줄 확인" "스킬보다 새로움 - " "옛 이름 openskill-install"; do
  grep -qF -- "$s" bootstrap.sh install.sh || echo "NOT IN CODE: $s"; done
# 시험(임시 HOME): PASS bootstrap N22, PASS bootstrap_rename R1 R2 R3 R4 R5 R6
bash tests/bootstrap_conflicts_test.sh
bash tests/bootstrap_rename_test.sh
# Cline 확장 감지 문구
grep -c 'cursor/extensions' bootstrap.sh   # 1
```

실제 동작은 임시 HOME에서 본다. `bootstrap.sh`는 `HOME`과 `OPENSKILL_HOME`을 읽으므로 실제 HOME을 건드리지 않는다.

```sh
T=$(mktemp -d); HOME=$T/home OPENSKILL_HOME=$T/oh ./bootstrap.sh --dry-run   # [dry-run] 줄만, 파일 없음
HOME=$T/home OPENSKILL_HOME=$T/oh ./bootstrap.sh                             # SKILL.md, repo, install-links, 링크
```

감지된 툴 디렉토리는 PATH의 CLI에 따라 달라진다. 링크 4개가 모두 나오지 않아도 오류가 아니다.
