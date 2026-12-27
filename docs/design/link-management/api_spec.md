# F06 링크 관리 — api_spec

## 1. 개요

- **목적**: F05가 모은 스킬 폴더를 선택한 AI 툴의 디렉토리에 symlink로 링크하고, 링크 소유를 기록한다. 충돌·제외·STALE·`--prune`·깨진 링크를 처리한다.
- **근거 코드**: `lib/common.sh`(로그 함수 `log`·`warn`·`note`·`die`, 링크 소유 함수 `link_owner`·`record_link`·`migrate_state`·`conflict_winner`·`skill_excluded`·`link_one`), `lib/targets.sh`(전체), `tests/stale_links_test.sh`, `tests/stale_links_nested_test.sh`, `tests/plannotator_link_test.sh`
- **규칙 원본**: [AGENTS.md](../../../AGENTS.md)의 "설치 원칙" 4번(symlink, 항목 단위), "Flow" 4~5단계, "도구별 경로". 이 문서는 규칙을 옮기지 않고 코드가 실제로 하는 일을 적는다.
- **목록**: [feature_set.md](../feature_set.md)의 F06 행
- **흐름**: [dataflow.md](dataflow.md)

## 2. 명령과 옵션

F06만의 실행 파일은 없다. `install.sh`의 옵션 하나를 소유하고, 다른 옵션은 영향만 받는다.

| 옵션 | 소유 | F06에서 하는 일 |
|------|------|-----------------|
| `install.sh --prune` | F06 | `PRUNE=1`. `stale_links`가 STALE 링크 중 이 도구가 만든 symlink를 지우고 기록에서 뺀다(5.4절) |
| `install.sh --dry-run` | [F05](../repo-install/api_spec.md) | `stale_links`는 보고만 하고 지우지 않는다. `link_sources`·`verify_links`는 실행되지 않는다. `migrate_state`는 병합하지 않고 `[dry-run] merge ...`만 출력한다. 잠금(4.5절)을 잡지 않는다 |
| `install.sh --link-only` | [F05](../repo-install/api_spec.md) | F06 동작은 바뀌지 않는다(설치 명령만 건너뛴다) |
| `install.sh --project DIR` | [F04](../setup-config/api_spec.md) | `PROJECT_DIR`이 지역 링크 디렉토리의 base이자 `stale_links`의 지역 범위 기준이 된다 |

시험(모두 인자 없음, 임시 폴더). 실패하면 `FAIL: <이유>`를 stderr에 쓰고 종료 1, 통과하면 `PASS ...`를 출력하고 종료 0.

| 파일 | 시험하는 것 | 통과 출력 |
|------|-------------|-----------|
| `tests/stale_links_test.sh` | `stale_links`의 보고·dry-run·prune | `PASS stale_links` |
| `tests/stale_links_nested_test.sh` | `PROJECT_DIR` 아래 다른 프로젝트의 링크는 STALE로 보지 않고 `--prune`도 지우지 않음(`PROJECT_DIR=$HOME`일 때 포함) | `PASS stale_links N11` |
| `tests/prune_test.sh` | 빈 선택의 `--prune`, 플러그인 기록과 제거, 저장소 폴더 거절, 첫 `bootstrap.sh`의 출력 | `PASS prune N26 N29 N30 N31` |
| `tests/plannotator_link_test.sh` | Claude 플러그인을 설치하면 plannotator 스킬을 `.claude/skills`에 다시 링크하지 않음, 폴더가 없으면 `note` | `PASS plannotator N10` |

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | F06에서의 쓰임 |
|------|------|--------|------|----------------|
| `OPENSKILL_HOME` | 환경변수 | `~/.openskill` | [F04](../setup-config/api_spec.md) | `STATE_FILE`의 위치 |
| `OPENSKILL_STORE` | 환경변수 | `<저장소>/works` | [F05](../repo-install/api_spec.md) | `STORE_DIR`. `--prune`이 지울 수 있는 링크 대상 판정에 쓴다 |
| `HOME` | 환경변수 | | [F04](../setup-config/api_spec.md) | 전역 base. `stale_links`의 전역 범위 판정 |
| `STATE_FILE` | 내부 | `$OPENSKILL_HOME/install-links` | F06 | 링크 소유 기록 파일(4.1절). `install.sh`·`bootstrap.sh`·`snapshot.sh`·`uninstall.sh`가 각자 같은 값으로 정한다 |
| `PLUGIN_FILE` | 내부 | `$OPENSKILL_HOME/install-plugins` | F06 | `install.sh`가 설치한 Claude 플러그인 기록(4.1절). `install.sh`·`uninstall.sh`가 각자 같은 값으로 정한다 |
| `PRUNE` | 내부 | `0` (`lib/common.sh`) | F06 | `--prune`이면 `1` |
| `CONFLICTS` | 내부 | `0` (`lib/common.sh`) | F06 | `link_one`이 CONFLICT마다 1 더한다. `verify_links`와 `bootstrap.sh`가 읽는다 |
| `REPO_ROOT` | 내부 | 각 스크립트 위치 | 각 스크립트 | `skill-excludes.md`, `skill-name-conflicts.md`, 옛 기록 `<저장소>/.install-links`의 위치 |
| `LINK_TOOLS` | 내부 | | [F04](../setup-config/api_spec.md) | 선택된 툴 이름을 공백으로 이은 값. `tool_on`이 읽는다 |
| `PROJECT_DIR` | 내부 | cwd | [F04](../setup-config/api_spec.md) | 지역 base, `stale_links`의 지역 범위 |
| `SOURCES_FILE` | 내부 | mktemp | [F05](../repo-install/api_spec.md) | `link_sources`가 읽는 링크 대상 목록(4.2절) |
| `DRY_RUN` | 내부 | `0` | [F05](../repo-install/api_spec.md) | `note`, `migrate_state`, `stale_links`가 읽는다 |

## 4. 입력·출력 파일

### 4.1 링크 소유 기록 `$OPENSKILL_HOME/install-links` (R/W)

- 형식: 한 줄에 `dest<TAB>repo`. `dest`는 링크의 절대 경로, `repo`는 저장소 이름(`install_repo`의 분기 이름. `bootstrap.sh`는 `openskill`. 옛 이름 `openskill-install` 줄은 `bootstrap.sh`가 다시 실행될 때 지운다).
- `dest`당 한 줄이다. `record_link`가 같은 `dest`의 옛 줄을 지우고 새 줄을 끝에 붙인다(mktemp에 쓴 뒤 `mv`).
- 전역과 모든 프로젝트의 링크가 한 파일에 있다. 프로젝트 구분은 `dest` 경로로만 한다.
- 쓰는 곳: `record_link`(F06. `link_one`에서 부름), `stale_links`(F06, `--prune` 때 다시 씀), `uninstall.sh`([F08](../uninstall/api_spec.md), 남긴 저장소의 줄만 남김). 읽는 곳: `snapshot.sh`([F07](../snapshot-report/api_spec.md), `herdr` 줄 제외), `uninstall.sh`.
- 옛 위치 `<저장소>/.install-links`: `migrate_state`가 한 번 병합하고 지운다. 같은 `dest`가 두 파일에 있으면 현재 파일의 줄이 이긴다.
- 플러그인 기록 `$OPENSKILL_HOME/install-plugins`: `plugin-id<TAB>claude 범위(user·project)<TAB>base<TAB>repo` 한 줄씩이다. `record_plugin`이 쓰고, `stale_plugins`가 지운 줄을 빼며, `uninstall.sh`가 제거에 성공한 줄을 뺀다(원본은 백업의 `install-plugins.orig`). 이 파일에 없는 플러그인은 `--prune`이 건드리지 않는다. 설치 전부터 있던 플러그인은 사용자의 것으로 보고 기록하지 않는다. 그래서 이 파일이 생기기 전에 `install.sh`로 설치한 플러그인도 기록되지 않으므로 직접 `claude plugin uninstall`로 지운다.

### 4.2 링크 대상 목록 `SOURCES_FILE` (R)

- 형식: 한 줄에 `kind<TAB>repo<TAB>path<TAB>link-name`. 쓰는 쪽은 F05의 `emit_source`이며 형식의 원본은 [F05 api_spec](../repo-install/api_spec.md)이다. 두 문서의 설명이 같아야 한다.
- `kind`: `skill`(Claude 포함 선택한 모든 툴), `skill-nonclaude`(Claude 제외. Claude는 플러그인이나 설치 명령으로 이미 받음), `cursor-rule`(Cursor `.mdc` 룰).
- `link-name`이 비어 있으면 `path`의 basename을 링크 이름으로 쓴다.
- `install.sh`가 저장소마다 비우고(`: > "$SOURCES_FILE"`) `install_repo` 뒤에 `link_sources`로 읽는다. 따라서 `tool_on`은 `install_repo`가 끝난 뒤의 `LINK_TOOLS`로 판정한다. 그 뒤에 `LINK_TOOLS`를 잠시 바꿔도 효과가 없으므로, Claude 쪽 중복은 `repo_plannotator`처럼 `kind=skill-nonclaude`로 기록해 막는다.

### 4.3 결정 문서 (R)

형식의 원본은 [F02 api_spec](../manifest-catalog/api_spec.md)이다. F06은 아래만 읽는다.

| 파일 | 읽는 함수 | 읽는 방법 |
|------|-----------|-----------|
| `skill-excludes.md` | `skill_excluded <repo> <name>` | 줄 전체가 `- <repo>/<name>`과 같은지(`grep -qxF`). 파일이 없으면 제외 없음 |
| `skill-name-conflicts.md` | `conflict_winner <name>` | 표를 `\|`로 나눈 2열(공백 제거)이 `` `<name>` ``인 첫 행의 4열에서 공백과 `*`를 뺀 값. 없으면 빈 값 |

제외는 링크를 새로 만들지 않을 뿐이다. 이미 있는 링크는 지우지 않고, 저장소가 선택돼 있으면 STALE로도 보고하지 않는다.

### 4.4 링크 디렉토리 (W)

경로 규칙의 원본은 [AGENTS.md](../../../AGENTS.md)의 "도구별 경로"다. 코드에서는 `skill_link_dirs`·`cursor_rule_dirs`가 정한다(5.3절). base는 전역이면 `$HOME`, 지역이면 `PROJECT_DIR`이다.

| 함수 | 범위 | 툴 조건 | 디렉토리 |
|------|------|---------|----------|
| `skill_link_dirs` | 전역·지역 | Claude (세 번째 인자가 1일 때만) | `<base>/.claude/skills` |
| `skill_link_dirs` | 전역 | Codex·Cline·Gemini 중 하나 | `<base>/.agents/skills` |
| `skill_link_dirs` | 전역 | Antigravity | `<base>/.gemini/antigravity/skills` |
| `skill_link_dirs` | 전역 | Cursor | `<base>/.cursor/skills` |
| `skill_link_dirs` | 지역 | Claude 외 다섯 툴 중 하나 | `<base>/.agents/skills` |
| `cursor_rule_dirs` | 지역만 | Cursor | `<base>/.cursor/rules` |

### 4.5 설치 잠금 `$OPENSKILL_HOME/lock/`

`install-links`를 두 프로세스가 동시에 다시 쓰면 한쪽 기록이 사라진다(`record_link`는 임시 파일을 만든 뒤 `mv`로 바꾼다). 웹 경로([F09](../web-install/api_spec.md))와 터미널 경로가 함께 있으므로 프로세스 사이 잠금을 둔다. 이 절이 잠금 형식의 원본이다.

- **형식**: 폴더 `$OPENSKILL_HOME/lock/`과 그 안의 파일 `pid`(잡은 프로세스의 pid, 10진수 한 줄). macOS 기본 bash 3.2와 `flock`이 없는 환경을 위해 `mkdir`의 원자성을 쓴다.
- **잡기**: `mkdir "$LOCK_DIR"`가 성공하면 `pid`를 쓰고 잡은 것으로 한다. 실패하면 `pid`를 읽는다.
  - pid가 숫자이고 `kill -0 <pid>`가 실패하면(프로세스 없음) `WARN: 죽은 잠금을 치움 (pid <N>)`을 내고 폴더를 지운 뒤 `mkdir`을 한 번 더 한다. 그것도 실패하면 아래 오류다(L2).
  - 그 밖(pid가 살아 있음, 또는 `pid` 파일이 없거나 숫자가 아님)이면 `ERROR: 다른 설치가 실행 중 (pid <N>)`로 종료 1이다. pid를 읽지 못하면 `<N>` 자리에 `?`를 쓰고 ` - 실행 중인 설치가 없으면 <LOCK_DIR>를 지운다`를 붙인다.
  - Python(`selection.take_lock`)은 `os.kill(pid, 0)`이 `ProcessLookupError`일 때만 죽은 것으로 본다. `PermissionError`는 살아 있는 것이다.
- **놓기**: `pid` 파일의 값이 자기 pid일 때만 폴더를 지운다.
- **`install.sh`의 잡는 위치**: `--dry-run`이 아닐 때, 옵션 해석과 `GLOBAL_SETUP` 존재 확인, `mkdir -p "$OPENSKILL_HOME"` 뒤, `migrate_state` 앞(L1). `--dry-run`은 잡지 않는다(L5). 잠금 함수는 `lib/`가 아니라 `install.sh` 안에 둔다(요건이 바꿀 파일을 `install.sh`·`uninstall.sh`로 정했기 때문).
- **놓는 시점**: `EXIT` trap 하나(`cleanup`)가 `SOURCES_FILE`을 지우고 잠금을 놓는다. `install.sh`는 `trap 'rm -f "$SOURCES_FILE"' EXIT`를 따로 두지 않고 이 `cleanup`만 쓴다. 따로 두면 뒤의 trap이 앞의 것을 덮어 잠금이 남는다. `INT`·`TERM`·`HUP`은 각각 `exit 130`·`exit 143`·`exit 129`로 끝나 `EXIT` trap이 돈다. `kill -9`면 잠금이 남고, 다음 실행이 위의 죽은 잠금 정리로 치운다(AC-L3).
- **같은 잠금을 쓰는 곳**: `uninstall.sh`([F08 api_spec](../uninstall/api_spec.md) 2절), `selection.py apply`([F04 api_spec](../setup-config/api_spec.md) 2.1절), `serve-picker.py`의 미리보기·취소·만료([F09 api_spec](../web-install/api_spec.md) 5.3절). `bootstrap.sh`는 잠그지 않는다.
- 남는 위험: bash의 `kill -0`은 다른 OS 사용자의 pid에도 권한 오류로 실패하므로, `install.sh`·`uninstall.sh`는 그 잠금을 죽은 것으로 보고 치울 수 있다(Python은 살아 있는 것으로 본다). `uninstall.sh`는 잠금을 위해 `OPENSKILL_HOME`이 없으면 `mkdir -p`로 만든다. 죽은 pid가 다른 프로세스에 다시 쓰이면 살아 있는 잠금으로 보인다. 두 프로세스가 같은 죽은 잠금을 동시에 치우면 둘 다 잡을 수 있다. `mkdir`과 `pid` 쓰기 사이에 죽으면 pid 없는 잠금이 남는다(문구가 지우는 방법을 안내한다).

## 5. 함수 계약

### 5.1 로그 함수 (`lib/common.sh`, F01·F04·F05가 함께 씀)

| 함수 | 출력 | 반환 |
|------|------|------|
| `log <msg...>` | stdout에 `<msg>` | 0 |
| `warn <msg...>` | stderr에 `WARN: <msg>` | 0 |
| `note <msg...>` | `DRY_RUN=1`이면 아무것도 쓰지 않고, 아니면 `warn`과 같다 | 0 |
| `die <msg...>` | stderr에 `ERROR: <msg>` | 스크립트를 종료 1로 끝낸다 |

`uninstall.sh`는 이 파일을 불러오지 않고 자기 `log`(로그 파일에도 씀)를 쓴다([F08](../uninstall/api_spec.md)).

### 5.2 소유 기록 함수 (`lib/common.sh`)

| 함수 | 인자 | 동작·출력 | 부르는 곳 |
|------|------|-----------|-----------|
| `link_owner` | `<dest>` | 기록에서 `dest`의 `repo`를 stdout에 쓴다. 기록이 없으면 빈 값 | `link_one` |
| `record_link` | `<dest> <repo>` | `dest`의 줄을 `dest<TAB>repo`로 바꾸거나 추가한다 | `link_one` |
| `plugin_recorded` | `<plugin-id> <claude 범위> <base> <repo>` | 같은 줄이 `install-plugins`에 있으면 0 | `plugin_install`(F05) |
| `record_plugin` | `<plugin-id> <claude 범위> <base> <repo>` | `install-plugins`에 한 줄을 추가한다(같은 줄은 하나만). `--dry-run`·`--link-only`면 아무것도 안 한다 | `plugin_install`(F05) |
| `migrate_state` | 없음 | 4.1절의 옛 위치 병합. 옛 파일이 없으면 아무것도 하지 않는다 | `install.sh`, `bootstrap.sh`([F01](../bootstrap/api_spec.md)) |
| `conflict_winner` | `<skill-name>` | 4.3절. 결정한 저장소 이름 또는 빈 값 | `link_one` |
| `skill_excluded` | `<repo> <skill-name>` | 제외 목록에 있으면 참(0) | `link_sources` |
| `link_one` | `<src> <dest> <repo>` | 아래 표 | `link_sources`, `bootstrap.sh` |

`link_one` 판정 (위에서부터 처음 맞는 것):

| `dest` 상태 | 동작 | 출력 | 기록 |
|-------------|------|------|------|
| symlink이고 대상이 `src`와 같다 | 그대로 둔다 | 없음 | `record_link` |
| symlink이고 깨졌거나, 기록의 소유가 `repo`이거나, `conflict_winner <basename dest>`가 `repo` | `ln -sfn`으로 바꾼다 | 없음 | `record_link` |
| 그 밖의 symlink | 건드리지 않는다. `CONFLICTS`를 1 늘린다 | `WARN: CONFLICT (linked by another source): <dest>` | 안 함 |
| 실제 파일·폴더 | 건드리지 않는다 | `WARN: SKIP (not a symlink): <dest>` | 안 함 |
| 없음 | 상위 폴더를 만들고 `ln -s` | 없음 | `record_link` |

- 깨진 symlink는 누구의 것이든 바꾼다. 대상이 없는 외부 링크는 CONFLICT가 되지 않는다.
- `link_one`은 `DRY_RUN`을 보지 않는다. dry-run에서 링크하지 않는 것은 부르는 쪽(`install.sh`, `bootstrap.sh`)이 부르지 않기 때문이다.

### 5.3 링크 대상 함수 (`lib/targets.sh`)

| 함수 | 인자 | 동작·출력 | 부르는 곳 |
|------|------|-----------|-----------|
| `tool_on` | `<tool>` | `LINK_TOOLS`가 비었거나 `<tool>`을 단어로 가지면 참. 빈 값은 모든 툴을 뜻한다. `install.sh`에서는 F04가 빈 값을 막는다 | `lib/repos.sh`([F05](../repo-install/api_spec.md)), 이 파일 |
| `any_tool_on` | `<tool...>` | 하나라도 `tool_on`이면 참 | `skill_link_dirs` |
| `skill_link_dirs` | `<scope> <base> [with-claude 0\|1, 기본 1]` | 4.4절 표의 디렉토리를 한 줄씩 출력 | `link_sources` |
| `cursor_rule_dirs` | `<scope> <base>` | 4.4절 표. 조건이 아니면 출력 없음 | `link_sources` |
| `link_sources` | `<scope> <base>` | `SOURCES_FILE`의 줄마다: `cursor-rule`이 아니면 먼저 `skill_excluded`를 본다 → `kind`로 디렉토리를 정한다 → 디렉토리마다 `link_one <path> <dir>/<link-name> <repo>`. 끝에 `  linked <N> source(s) (<scope>: <base>)`, 제외가 있으면 `  excluded <M> skill(s) (skill-excludes.md)` | `install.sh` |
| `stale_links` | `<selected>` | 5.4절 | `install.sh`, `tests/stale_links_test.sh` |
| `stale_plugins` | `<selected>` | `install-plugins`의 줄을 `stale_links`와 같은 범위 기준으로 판정한다. `claude plugin list`에 이미 없으면 `--prune` 때 기록만 뺀다. `--prune`이면 `base`에서 `claude plugin uninstall <id> --scope <범위> --keep-data`를 실행하고, 실패하면 경고하고 기록을 남긴다. `--dry-run`·`--link-only`면 보고만 한다 | `install.sh`, `tests/prune_test.sh` |
| `verify_links` | 없음 | 기록의 `dest` 중 깨진 symlink마다 `WARN: BROKEN: <dest> (<repo>)`, 끝에 `Broken links: <B> / Conflicts: <CONFLICTS>`. B가 0이면 0, 아니면 1 반환 | `install.sh` |

`link_sources`의 N은 링크할 디렉토리가 하나 이상인 source의 수다. 그 source가 CONFLICT·SKIP이어도 센다. 제외된 것과 디렉토리가 없는 것(예: Claude만 고르고 `kind`가 `skill-nonclaude`)은 세지 않는다.

### 5.4 `stale_links <selected>`

- **입력**: `<selected>`는 `global|<repo>`, `local|<repo>` 줄이다. `install.sh`가 F04의 entries에서 만든다: `global`·`tool` 범위 → `global|<repo>`, `local` → `local|<repo>`. 그리고 `global|openskill`과 `global|openskill-install`을 늘 더한다(전역 스킬은 선택이 아니라 `bootstrap.sh`가 만든다. 옛 이름 줄은 STALE로 보고하지도 `--prune`으로 지우지도 않는다. 옛 줄이 남아 있으면 `install.sh`가 `bootstrap.sh`를 다시 실행하라고 경고한다).
- **범위 판정** (`dest` 경로로):
  - `$HOME/.claude/skills/*`, `$HOME/.agents/skills/*`, `$HOME/.gemini/antigravity/skills/*`, `$HOME/.cursor/skills/*` → 전역
  - `$PROJECT_DIR/.claude/skills/*`, `$PROJECT_DIR/.agents/skills/*`, `$PROJECT_DIR/.cursor/skills/*`, `$PROJECT_DIR/.cursor/rules/*` → 지역 (이 프로젝트 루트 바로 아래만. `$PROJECT_DIR/sub/.agents/skills/*`처럼 하위 폴더는 다른 프로젝트로 보고 판정하지 않는다)
  - 나머지(다른 프로젝트 등) → 판정하지 않고 그대로 둔다
- **줄마다 처리** (위에서부터 처음 맞는 것):

| 조건 | 보고 | `PRUNE=1`이고 `DRY_RUN=0`일 때 |
|------|------|-------------------------------|
| 범위 없음, 또는 `<scope>\|<repo>`가 `<selected>`에 있음 | 없음 | 줄 유지 |
| 링크가 이미 없음 | 없음(STALE로 세지 않음) | 줄 삭제 |
| 링크 대상이 `$STORE_DIR/*`, `$HOME/.claude/skills/*`, `$PROJECT_DIR/.claude/skills/*`가 아님 | `WARN: STALE (kept, not our symlink): <dest> (<repo>)` (STALE로 셈) | 지우지 않음, 줄 유지 |
| 그 밖 | `WARN: STALE (<repo> not selected for <scope>): <dest>` (STALE로 셈) | `rm`, `  pruned <dest> -> <target>`, 줄 삭제 |

- **끝 출력**: `Stale links: <S> (pruned <P>)`. S가 0이 아니고 `PRUNE=0`이면 `  remove with --prune (see AGENTS.md)`를 더 쓴다.
- **기록 파일**: `PRUNE=1`이고 `DRY_RUN=0`일 때만 다시 쓴다. 그 밖에는 바꾸지 않는다.
- **순서**: `install.sh`는 링크를 만들기 전에 부른다. 그래서 같은 실행에서 `skill-name-conflicts.md`의 승자가 지워진 이름을 받는다.
- 반환값은 늘 0이다. STALE이 있어도 `install.sh`는 멈추지 않는다.

## 6. 출력 문구와 종료 코드

| 문구 (코드 그대로) | 스트림 | 함수 | 종료 |
|--------------------|--------|------|------|
| `WARN: CONFLICT (linked by another source): <dest>` | stderr | `link_one` | 계속. `install.sh`는 종료 코드에 반영하지 않는다. `bootstrap.sh`는 `CONFLICTS`가 0이 아니면 die([F01](../bootstrap/api_spec.md)) |
| `WARN: SKIP (not a symlink): <dest>` | stderr | `link_one` | 계속 |
| `  linked <N> source(s) (<scope>: <base>)` | stdout | `link_sources` | |
| `  excluded <M> skill(s) (skill-excludes.md)` | stdout | `link_sources` | |
| `WARN: STALE (<repo> not selected for <scope>): <dest>` | stderr | `stale_links` | 계속 |
| `WARN: STALE (kept, not our symlink): <dest> (<repo>)` | stderr | `stale_links` | 계속 |
| `  pruned <dest> -> <target>` | stdout | `stale_links` | |
| `Stale links: <S> (pruned <P>)` | stdout | `stale_links` | |
| `WARN: STALE (<repo> not selected for <scope>): claude plugin <id>` | stderr | `stale_plugins` | 계속 |
| `WARN: STALE (kept, claude plugin uninstall failed): claude plugin <id> (<repo>)` | stderr | `stale_plugins` | 계속 |
| `  pruned claude plugin <id> (<범위>)` | stdout | `stale_plugins` | |
| `Stale plugins: <S> (pruned <P>)` | stdout | `stale_plugins`(기록 파일이 있을 때) | |
| `  remove with --prune (see AGENTS.md)` | stdout | `stale_links` | |
| `WARN: BROKEN: <dest> (<repo>)` | stderr | `verify_links` | |
| `Broken links: <B> / Conflicts: <C>` | stdout | `verify_links` | B가 1 이상이면 `install.sh` 종료 1(`set -e`) |
| `  [dry-run] merge <저장소>/.install-links into <STATE_FILE>` | stdout | `migrate_state` | |
| `ERROR: 다른 설치가 실행 중 (pid <N>)` | stderr | 잠금 잡기(4.5절) | 1 |
| `WARN: 죽은 잠금을 치움 (pid <N>)` | stderr | 잠금 잡기(4.5절) | 계속 |

[AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차"의 공통 규칙(멈춤 조건)과 6단계가 이 문구들(`Broken links`, `linked 0 source(s)`, `CONFLICT`, `SKIP`, `STALE`)로 판정한다.

## 7. 다른 feature와의 경계

| 계약 | 종류 | 방향 | 원본 문서 |
|------|------|------|-----------|
| `SOURCES_FILE` | 파일 | F05가 쓰고 F06이 읽음 | [F05 api_spec](../repo-install/api_spec.md) |
| `tool_on` | 함수 | F05가 F06 함수를 부름 | 이 문서 5.3절 |
| `LINK_TOOLS`, `PROJECT_DIR`, entries | 변수 | F04가 정하고 F06이 읽음 | [F04 api_spec](../setup-config/api_spec.md) |
| `link_one`, `migrate_state`, 로그 함수 | 함수 | F01·F04·F05가 F06 함수를 부름 | 이 문서 5.1·5.2절 |
| `install-links` | 파일 | F06이 씀(F01도 `link_one`으로 씀). F07이 읽고, F08이 읽고 다시 씀 | 이 문서 4.1절 |
| `$OPENSKILL_HOME/lock/` | 파일 | F06이 형식을 정함. `install.sh`(F06)·`uninstall.sh`(F08)·`selection.py apply`(F04)·`serve-picker.py`(F09)가 잡음 | 이 문서 4.5절 |
| `skill-excludes.md`, `skill-name-conflicts.md` | 파일 | F02가 형식을 정하고 F06이 읽음 | [F02 api_spec](../manifest-catalog/api_spec.md) |
| `--prune` 승인 | 절차 | 에이전트가 STALE 목록을 보이고 승인을 받음 | [F07 dataflow](../snapshot-report/dataflow.md) |

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 이 feature의 불일치(N6·N10·N11)는 모두 해결되어 이 절에서 뺐다. 지금 이 feature에 남은 불일치는 없다.

## 9. 확인 방법

```sh
tests/stale_links_test.sh                       # PASS stale_links, 종료 0
tests/stale_links_nested_test.sh                # PASS stale_links N11
tests/prune_test.sh                             # PASS prune N26 N29 N30 N31
tests/plannotator_link_test.sh                  # PASS plannotator N10
# 함수 목록 대조: 출력이 없으면 통과
for n in log warn note die link_owner record_link plugin_recorded record_plugin migrate_state conflict_winner skill_excluded link_one \
         tool_on any_tool_on skill_link_dirs cursor_rule_dirs link_sources stale_links stale_plugins verify_links; do
  grep -qw "$n" docs/design/link-management/api_spec.md || echo "MISSING $n"; done
```

충돌·제외·STALE·`--prune`·깨진 링크를 실제로 보려면 `HOME`, `OPENSKILL_HOME`, `OPENSKILL_STORE`를 `mktemp -d` 아래로 지정하고, 가짜 clone(`<store>/<repo>/skills/<name>/SKILL.md`)과 최소 설정 파일로 `install.sh --link-only`를 실행한다. 실제 HOME에서는 실행하지 않는다.
