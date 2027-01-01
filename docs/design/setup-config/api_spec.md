# F04 설정 파일 — api_spec

## 1. 개요

- **목적**: 전역·지역 설정 파일을 해석해 AI 툴 목록(`LINK_TOOLS`)과 `저장소|범위` 목록(`entries`)을 만들고, 파일마다 허용하는 범위를 검사한다. 프로젝트 위치(`--project`)도 정한다.
- **근거 코드**: `install.sh`의 `parse_setup`, `parse_ai_tools`, `global_entries`, `project_entries`, 옵션 `--project`와 그 앞뒤의 변수 설정(`OPENSKILL_HOME`, `GLOBAL_SETUP`, `PROJECT_DIR`, `PROJECT_SETUP`, `LINK_TOOLS`, `entries`)
- 공통 부품 `scripts/selection.py`. 선택 검증(`check`), 설정 파일 쓰기(`apply`), 멈춤 조건 줄 추출(`verdict`)을 한 곳에 둔다. 터미널 경로(에이전트)와 웹 경로([F09](../web-install/api_spec.md))가 함께 쓴다. 계약은 2.1·4.4·5.1절과 7절의 `selection.py` 행이다.
- **규칙 원본**: [AGENTS.md](../../../AGENTS.md)의 "설치 원칙" 1번(설정 그대로 설치, 설정 파일, AI 툴, 전역, 지역), "설치 요청 처리 절차" 3~4단계(선택 확인과 설정 파일 생성), "Flow" 1단계. 이 문서는 규칙을 옮기지 않고 코드가 읽는 형식과 실패를 적는다.
- **목록**: [feature_set.md](../feature_set.md)의 F04 행
- **흐름**: [dataflow.md](dataflow.md)

## 2. 명령과 옵션

| 옵션 | 소유 | 하는 일 |
|------|------|---------|
| `install.sh --project <DIR>` | F04 | `PROJECT_DIR`을 `<DIR>`의 절대 경로로 정한다. 기본은 실행한 현재 폴더(`$PWD`) |
| `install.sh --dry-run`, `--link-only`, `--update-clones` | [F05](../repo-install/api_spec.md) | F04에는 영향이 없다 |
| `install.sh --prune` | [F06](../link-management/api_spec.md) | F04가 만든 선택 목록이 `stale_links`의 입력이 된다 |

- `--project`에 값이 없으면 `ERROR: --project needs a directory`, 폴더가 없으면 `ERROR: project directory does not exist: <DIR>`, 둘 다 종료 1.
- 프로젝트가 저장소 자신이거나 저장소 아래면(심볼릭 링크를 푼 실제 경로로 비교) `ERROR: 저장소 폴더에는 설치하지 않는다: 프로젝트 폴더에서 실행한다`, 종료 1. `--dry-run`도 같다. `selection.py`의 `project_dir`과 같은 규칙이다.
- 값은 `cd "$PROJECT_DIR" && pwd`로 절대 경로가 된다. 지역 스킬의 링크 base와 `PROJECT_SETUP`(`<PROJECT_DIR>/manifest-setup.local.md`)이 이 값을 따른다.
- 옵션 해석 루프 자체(`--dry-run` 등과 `Unknown option`)는 F05가 적는다.
- 설정 파일은 `selection.py apply`(2.1절)가 쓴다. 터미널 경로에서는 에이전트가 [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 4단계에서 실행한다. AI 없이 설치할 때는 사람이 샘플을 `cp -n`으로 복사해 직접 체크해도 된다([README.md](../../../README.md)).

### 2.1 `scripts/selection.py`

```text
python3 <저장소>/scripts/selection.py check   <json> [--tools <툴,툴>] [--list]
python3 <저장소>/scripts/selection.py apply   <json> [--tools <툴,툴>] [--project <폴더>]
python3 <저장소>/scripts/selection.py verdict <log>
python3 <저장소>/scripts/selection.py item    <이름> [<이름> ...]
```

| 명령 | 입력 | 하는 일 | stdout(성공) | 종료 |
|------|------|---------|--------------|------|
| `check` | `picker-selection.json` 모양의 파일(4.4절) | 선택을 검증한다. 파일을 쓰지 않는다 | `OK <N> items (스킬 <a>, 도구 <b>), tools=<툴,툴>` | 0 통과, 1 검증 실패(stderr에 `ERROR:` 줄 전부), 2 인자 오류·파일을 열 수 없음 |
| `apply` | 같음 | `check`와 같은 검증 → 프로젝트 확인 → 잠금(L4) → 두 설정 파일 백업·쓰기(4.4절) → 잠금 해제 | 파일마다 `wrote <파일> (backup: <파일>.bak)`, `wrote <파일> (new)`, `skip <파일> (지역 없음)` 중 하나 | 0 씀, 1 검증 실패·저장소 폴더·잠금 바쁨(아무것도 쓰지 않음), 2 인자 오류·파일을 열 수 없음 |
| `verdict` | `install.sh`의 stdout·stderr를 합친 로그 파일 | 멈춤 조건 줄을 뽑는다(4.4절) | 줄마다 `stop<TAB><원문 줄>` 또는 `warn<TAB><원문 줄>`(로그 순서) | 0 `stop` 줄 없음, 1 `stop` 줄 있음, 2 인자 오류·파일을 열 수 없음 |
| `item` | `manifest-setup.md`의 항목 이름 | 그 항목의 본문만 출력한다. 에이전트가 샘플 전체(약 170KB)를 읽지 않게 하려고 둔다 | 항목마다 `## <번호>. <이름>`과 본문 | 0 출력함, 1 샘플에 없는 이름이 있음(아무 항목도 출력하지 않음), 2 인자 오류 |

- `--list`: `check`에만 있다. 통과하면 `OK` 줄 뒤에 항목마다 `이름<TAB>선택`을 한 줄씩 더 쓴다. 선택 확인 표를 JSON을 열지 않고 만들 때 쓴다.
- `--tools`: 쉼표로 이은 툴 이름. 터미널 경로에서 1단계(AI 툴 `유지`/`바꾸기`)로 정한 값을 넘긴다. 툴 결정 순서는 `--tools` → JSON의 `tools` → 전역 설정 파일의 "AI 툴 선택" 체크다. 셋 다 없으면 검증 실패다.
- `--project`: 지역 설정 파일의 폴더. 기본은 현재 폴더. `apply`에만 있다. `check`는 전역 설정 파일만 본다.
- 환경변수: `OPENSKILL_HOME`(전역 설정 파일과 잠금 위치, 3절), `HOME`. 샘플은 스크립트의 상위 폴더의 `manifest-setup.md`다.
- `check`는 설치 여부(툴이 이 컴퓨터에 있는지)를 보지 않는다. 터미널 경로는 사용자가 "확인할 수 없음"인 툴을 확인해 줄 수 있기 때문이다([AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 1단계). 웹 경로는 `installed_tools()`로 따로 거부한다([F09](../web-install/api_spec.md) 2.3절).
- 검증 실패 문구(stderr, 모두 `ERROR: `로 시작):

  | 문구 | 조건 |
  |------|------|
  | `JSON을 읽을 수 없음: <파일> (<이유>)` | 파일이 JSON 객체가 아님(종료 1). 파일을 열 수 없으면 같은 문구로 종료 2 |
  | `selections가 목록이 아님` | `selections`가 없거나 목록이 아님 |
  | `샘플에 없는 항목: <이름>, ...` | 샘플 `manifest-setup.md`에 없는 이름 |
  | `빠진 항목: <이름>, ...` | 샘플 항목이 `selections`에 없음. 선택 불가 항목도 `미설치`로 있어야 한다(AC19) |
  | `중복 항목: <이름>, ...` | 같은 이름이 두 번 |
  | `번호·종류가 샘플과 다름: <이름>` | `kind`·`number`가 있는데 샘플과 다름 |
  | `허용되지 않은 값: <이름>=<값> (허용: <값>, ...)` | `choice`가 `allowed(kind, name, claude)`에 없음. 허용 값이 비면(보류, Claude를 고르지 않은 Claude 전용) `미설치`만 허용 |
  | `selections 항목에 name과 choice 문자열이 필요함: <항목>` | `selections`의 항목이 객체가 아니거나 `name`·`choice`가 문자열이 아님 |
  | `tools가 목록이 아님` | JSON의 `tools`가 목록이 아님 |
  | `AI 툴을 하나 이상 골라야 함` | 툴 결정 결과가 빔 |
  | `알 수 없는 AI 툴: <이름>` | `Claude`, `Codex`, `Cline`, `Gemini`, `Antigravity`, `Cursor`가 아님 |

- `apply`의 다른 실패 문구: `ERROR: 저장소 폴더에는 설치하지 않는다: 프로젝트 폴더에서 실행한다`(`--project`가 저장소 자신이거나 저장소 아래), `ERROR: project directory does not exist: <폴더>`, `ERROR: 설정 파일이 일반 파일이 아님: <파일 이름>`(4.4절. 종료 1, 아무것도 쓰지 않음), 잠금 문구([F06](../link-management/api_spec.md) 6절의 `다른 설치가 실행 중`).
- `generated`, `project` 등 그 밖의 키는 읽지 않는다.

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | 쓰임 |
|------|------|--------|------|------|
| `OPENSKILL_HOME` | 환경변수 | `$HOME/.openskill` | F04 | 전역 설정 파일과 소유 기록, 생성 스킬이 있는 폴더. `install.sh`, `bootstrap.sh`, `uninstall.sh`, `snapshot.sh`, `build-picker.py`가 모두 읽는다([F01](../bootstrap/api_spec.md), [F03](../picker/api_spec.md), [F06](../link-management/api_spec.md), [F07](../snapshot-report/api_spec.md), [F08](../uninstall/api_spec.md)) |
| `HOME` | 환경변수 | | F04 | 전역 범위의 base(`global`·`tool` 항목) |
| `PWD` | 환경변수 | 현재 폴더 | F04 | `PROJECT_DIR`의 기본값 |
| `GLOBAL_SETUP` | 내부 | `$OPENSKILL_HOME/manifest-setup.local.md` | F04 | 전역 설정 파일 경로 |
| `PROJECT_DIR` | 내부 | `$PWD`, `--project`가 있으면 그 절대 경로 | F04 | 프로젝트 루트. 지역 링크의 base. [F05](../repo-install/api_spec.md), [F06](../link-management/api_spec.md)이 읽는다 |
| `PROJECT_SETUP` | 내부 | `$PROJECT_DIR/manifest-setup.local.md` | F04 | 지역 설정 파일 경로. 없어도 된다 |
| `LINK_TOOLS` | 내부 | `parse_ai_tools "$GLOBAL_SETUP"`의 결과 | F04 | 툴 이름을 공백으로 이은 값. 형식은 4.3절. [F06](../link-management/api_spec.md)의 `tool_on`이 읽는다 |
| `entries` | 내부 | `global_entries`와 `project_entries`의 합 | F04 | 줄마다 `저장소\|범위`. 형식은 4.3절. [F05](../repo-install/api_spec.md)가 항목마다 반복하고 [F06](../link-management/api_spec.md)의 `stale_links`가 선택 목록으로 바꿔 쓴다 |
| `conflicted` | 내부 | `entries`에서 범위가 `conflict`인 저장소 | F04 | 멈춤 판정에만 쓰는 임시 값 |

## 4. 입력·출력 파일

### 4.1 두 설정 파일 (R. 만드는 것은 에이전트)

| 파일 | 경로 | 읽는 체크 | 만드는 때 |
|------|------|-----------|-----------|
| 전역 | `$OPENSKILL_HOME/manifest-setup.local.md` | "AI 툴 선택", 스킬의 `전역`, 도구의 `설치` | `selection.py apply`, 또는 사람이 `cp -n <저장소>/manifest-setup.md <파일>` 뒤 체크 |
| 지역 | `<프로젝트>/manifest-setup.local.md` | 스킬의 `지역` | 같음. 없으면 건너뛴다 |

- 두 파일은 [F02](../manifest-catalog/api_spec.md) 4.2절의 샘플 `manifest-setup.md`의 복사본이다. 항목 모양(`## N. <이름>`, `**설치 선택**`)은 F02가 원본이다.
- 전역 파일이 없으면 `install.sh`가 멈춘다(6절). 지역 파일은 없어도 `Project: ... (setup: none)`으로 계속한다.
- 코드는 설명 줄을 읽지 않는다. 읽는 줄은 `## N. <이름>`과 체크 줄, `# ` 머리 줄(AI 툴 구역 판정)뿐이다.
- 파일 위치가 다른 feature에도 쓰인다: [F03](../picker/api_spec.md)(`checks_of`로 읽음), [F08](../uninstall/api_spec.md)(`--purge-setup`이 전역 파일을 지운다. 지역 파일은 지우지 않는다).

### 4.2 체크 문법과 `parse_setup` 출력

체크 줄: `- [x] <라벨>`. 라벨은 `미설치`·`전역`·`지역`·`설치` 중 하나다. 괄호 안은 공백을 허용하는 정규식 `\[[[:space:]]*[xX][[:space:]]*\]`로 읽어서 `[x]`, `[X]`, `[ x]`, `[x ]`가 모두 체크다. `[ ]`, `[]`와 `]` 뒤 공백이 없는 `- [x]전역`은 체크가 아니다. 라벨 뒤에는 다른 글자가 와도 된다(줄 끝을 검사하지 않는다).

항목 머리는 `^## [0-9]+\. <이름>`이다. 머리 사이의 체크는 앞 머리 항목의 것이다.

`parse_setup <파일>`이 항목마다 내는 줄(stdout):

| 체크한 것 | 출력 |
|-----------|------|
| `전역` | `<이름>\|global` |
| `설치` | `<이름>\|tool` |
| `지역` | `<이름>\|local` |
| `미설치` 하나만 | **아무것도 출력하지 않음** |
| 아무것도 체크하지 않음 | `<이름>\|unset` |
| `미설치`와 다른 것이 함께 | `<이름>\|conflict` (다른 줄은 내지 않음) |

- 여러 범위를 함께 체크하면(예: `전역`과 `지역`) 줄이 여러 개 나온다. 순서는 `global`, `tool`, `local`.
- `미설치`만 체크한 항목은 `entries`에 나오지 않는다. `unset`(아무것도 체크하지 않음)과 다르다.

### 4.3 `LINK_TOOLS`와 `entries`의 형식

- `parse_ai_tools <파일>`: `^# `로 시작하는 줄이 구역을 바꾸고(`# AI 툴`이면 구역 안, 그 밖의 머리면 구역 밖), `^## ` 줄(항목 머리)은 구역을 끝낸다. `# AI 툴`로 시작하는 구역 안의 체크 줄에서 라벨의 첫 단어를 툴 이름으로 모아 공백으로 잇는다. 출력:

  | 상황 | 출력 |
  |------|------|
  | 구역이 있고 하나 이상 체크 | `Claude Codex`처럼 이름을 공백으로 이은 한 줄 |
  | 구역이 있고 아무것도 체크하지 않음 | `-` |
  | 구역이 없음 | 아무것도 출력하지 않음(빈 값) |

- 구역은 `# ` 머리 줄이나 `## ` 줄에서 끝난다. 그래서 AI 툴 구역 바로 뒤에 `# 스킬` 머리 없이 `## N.` 항목이 와도 항목의 `- [x] 전역`은 툴 이름으로 읽히지 않는다(`tests/discrepancy2_test.sh`).
- 허용 툴 이름은 `Claude`, `Codex`, `Cline`, `Gemini`, `Antigravity`, `Cursor` 6개다. 그 밖의 이름과 `-`는 멈춤이다(6절). 통과하면 `LINK_TOOLS`에는 체크한 이름만 남는다.
- `entries`: 줄마다 `<저장소>|<범위>`. 범위는 `global`(전역 파일의 `전역`), `tool`(전역 파일의 `설치`), `local`(지역 파일의 `지역`), `conflict`, `unset`이다. 전역 파일의 줄이 먼저, 지역 파일의 줄이 뒤에 온다. 같은 저장소가 두 번 나올 수 있다. 빈 줄은 지운다.
- 파일별 허용 범위(`global_entries`, `project_entries`):

  | 파일 | 통과시키는 범위 | 무시하고 경고하는 범위 |
  |------|-----------------|------------------------|
  | 전역 파일 | `global`, `tool`, `conflict`, `unset` | `local` |
  | 지역 파일 | `local`, `conflict` | `global`, `tool`. 그리고 AI 툴 구역에 체크가 있으면 경고 |

  지역 파일의 `unset`은 어떤 경고도 없이 버려진다.

### 4.4 `selection.py`의 입력과 쓰는 내용

**입력 JSON**: [F03 api_spec](../picker/api_spec.md) 4.3절의 `picker-selection.json` 모양이다. 읽는 키는 `selections`(필수. 항목마다 `name`, `choice` 필수, `kind`, `number`는 있으면 대조)와 `tools`(선택. 툴 이름 목록)뿐이다. `selections`는 샘플 항목 전부(지금 82개)를 담아야 한다.

**허용 값**: `allowed(kind, name, claude)`. `build-picker.py`에 있던 `allowed`·`HOLD`·`CLAUDE_ONLY`·`SCOPE`를 이 파일로 옮겼다. `claude`는 결정된 툴에 `Claude`가 있는지다.

**`apply`가 쓰는 두 파일**: 늘 샘플 `manifest-setup.md`에서 새로 만든다. 기존 파일의 설명 줄은 옮기지 않는다(설명 문구는 원래 샘플과 같아야 한다. [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 4단계). 샘플이 바뀌어도 이름으로 체크를 옮기므로 "기존 설정 유지" 절차가 따로 필요 없다.

| 줄 | 전역 파일 | 지역 파일 |
|----|-----------|-----------|
| `# AI 툴` 구역의 `- [ ] <툴>` | 결정된 툴이면 `[x]`, 아니면 `[ ]` | 모두 `[ ]` |
| 항목의 `- [ ] 미설치\|전역\|지역\|설치` | 선택이 `전역`·`설치`이면 그 줄만 `[x]`. `지역`·`미설치`이면 `미설치` 줄만 `[x]` | 선택이 `지역`이면 그 줄만 `[x]`. 그 밖이면 `미설치` 줄만 `[x]` |
| 그 밖의 줄 | 샘플 그대로 | 샘플 그대로 |

- 체크 줄은 괄호 안만 바꾸고 라벨 뒤 글자는 그대로 둔다. 줄바꿈은 `\n`, 끝 줄바꿈은 샘플과 같다. 같은 입력이면 같은 바이트를 쓴다(AC-P1). `unset`은 생기지 않는다.
- 결과는 `diff <저장소>/manifest-setup.md <파일>`에 체크 줄만 나온다.
- 쓰기 전 검사(두 파일을 모두 쓰기 전에 한 번): 두 설정 파일과 두 `<파일>.bak` 가운데 있는 것은 모두 `os.lstat`으로 보고, symlink이거나 일반 파일이 아니면(폴더, FIFO 등) 아무것도 쓰지 않고 `ERROR: 설정 파일이 일반 파일이 아님: <파일 이름>`으로 멈춘다. symlink를 따라가 다른 파일(예: 셸 시작 파일)을 덮어쓰지 않게 하기 위해서다. **예외는 하나다**: 전역 설정 파일(`$OPENSKILL_HOME/manifest-setup.local.md`)만 symlink일 수 있다(설정을 다른 설정 저장소에 두는 사용자용). 링크 끝(체인을 끝까지 따라간 `os.path.realpath`)이 현재 사용자 소유의 일반 파일이어야 하고, 없거나 폴더·FIFO이거나 다른 사용자 소유이면 위와 같이 거부한다. 이 규칙은 `selection.setup_file(path)` 한 곳에 있고 모든 읽기·해시·쓰기가 거친다. 지역 설정 파일, 두 `.bak`, 서버의 기록 파일과 잠금은 그대로 symlink를 거부한다.
- 쓰는 순서(파일마다): 있던 파일이면 `os.open(…, O_RDONLY | O_NOFOLLOW)`로 읽은 바이트를 같은 폴더의 임시 파일(`tempfile.mkstemp`)에 쓰고 `os.replace`로 `<파일>.bak`을 만든다(덮어씀) → 같은 폴더의 임시 파일에 새 내용 → `os.replace`로 `<파일>`. `.bak`에 직접 `open(…, "w")`하지 않는다. 전역 파일이 symlink이면 링크는 그대로 두고 링크 끝 파일만 바꾼다(`replace_setup`): 끝 파일의 폴더에 임시 파일을 만들어 `os.replace`하고 끝 파일의 기존 권한을 유지하며, 바꾸기 직전에 링크가 아직 같은 끝 파일로 가는지 다시 보고 아니면 쓰지 않는다. `.bak`은 링크가 아니라 `OPENSKILL_HOME` 쪽에 만든다(끝 파일의 폴더에 새로 남는 것은 없다). 전역 파일의 폴더(`OPENSKILL_HOME`)가 없으면 만든다. 검사와 쓰기 사이에 누가 symlink를 만들어도 `os.replace`는 링크를 따라가지 않고 그 이름을 바꾼다.
- 지역 파일: `지역` 선택이 하나도 없고 파일도 없으면 만들지 않는다(`skip`). 파일이 있으면 늘 다시 쓴다(지난 `지역` 체크를 지워 `STALE`로 보이게 한다).
- `write_setup`은 쓸 내용을 `setup_targets`로 정하고, 쓰기 전 바이트를 파일마다 돌려준다(없던 파일은 `None`). 웹 경로가 되돌리기에 쓴다([F09 api_spec](../web-install/api_spec.md) 5.4절). 되돌리기도 같은 규칙(`setup_file` 검사, `O_NOFOLLOW` 읽기, 임시 파일 + `os.replace`)을 쓴다.

**`verdict`가 뽑는 줄**: 멈춤 조건([AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차"의 공통 규칙)과 6단계에서 모으는 줄을 코드 문구로 옮긴 것이다. 문구 원본은 [F06 api_spec](../link-management/api_spec.md) 6절이다.

| 수준 | 줄 |
|------|----|
| `stop` | `ERROR: `가 든 줄, `linked 0 source(s)`가 든 줄, `CONFLICT (linked by another source): <dest>` 중 `<dest>`의 끝 이름이 `skill-name-conflicts.md`에 **없는** 줄, `STALE (`가 든 줄, `WARN: BROKEN: `가 든 줄, `Broken links: `뒤 숫자가 1 이상인 줄 |
| `warn` | 위에 들지 않는 `WARN: ` 줄(예: 결정이 기록된 이름의 `CONFLICT`, `SKIP (not a symlink)`, `체크된 옵션이 없어 미설치로 처리함`) |

- 결정이 기록된 이름인지는 `lib/common.sh`의 `conflict_winner`와 같은 규칙(표의 둘째 칸이 `` `<이름>` ``인 행)으로 `<저장소>/skill-name-conflicts.md`를 읽어 정한다. 결정에서 진 쪽도 `CONFLICT` 줄을 내기 때문이다([F06 api_spec](../link-management/api_spec.md) 5.2절 `link_one`).

- 종료 코드 ≠ 0과 툴 디렉토리 밖의 변경은 로그 줄로 알 수 없으므로 `verdict`가 보지 않는다. 앞의 것은 부르는 쪽이 종료 코드로, 뒤의 것은 snapshot 비교로 본다([F07](../snapshot-report/api_spec.md)).

## 5. 함수 계약

모두 `install.sh` 안에 정의되어 있고 다른 스크립트에서 부르지 않는다.

| 함수 | 인자 | 출력 | 반환·부수 효과 |
|------|------|------|----------------|
| `parse_setup <파일>` | 설정 파일 경로 | 4.2절의 `이름\|범위` 줄 | 항상 0(`awk`). 파일을 바꾸지 않는다 |
| `parse_ai_tools <파일>` | 설정 파일 경로 | 4.3절의 한 줄 또는 빈 값 | 항상 0 |
| `global_entries` | 없음(`GLOBAL_SETUP` 사용) | 통과시킨 `이름\|범위` 줄 | `local`이면 `warn`. `GLOBAL_SETUP`은 파일이 있다고 이미 확인됨 |
| `project_entries` | 없음(`PROJECT_SETUP`, `PROJECT_DIR` 사용) | 통과시킨 `이름\|범위` 줄 | `PROJECT_SETUP`이 없으면 아무것도 하지 않고 0. 무시하는 범위는 `warn` |

본문의 순서(옵션 해석 뒤):

1. `PROJECT_DIR` 존재 확인 → 절대 경로화 → `PROJECT_SETUP` 정함.
2. `GLOBAL_SETUP` 존재 확인.
3. `LINK_TOOLS="$(parse_ai_tools "$GLOBAL_SETUP")"`, 빈 값·`-`·허용 밖 이름 검사.
4. `entries="$(global_entries; project_entries)"`, 빈 줄 제거.
5. `log`로 `Global setup`, `Project`, `Link tools`(그 사이에 F05의 `dry-run=...` 줄) 출력.
6. `entries`가 비면 멈춤. `conflict`가 있으면 멈춤. 그다음에 F06의 `stale_links`로 넘어간다.

`log`·`warn`·`die`의 계약은 [F06 api_spec](../link-management/api_spec.md) 5.1절이다.

### 5.1 `scripts/selection.py` 함수

Python 표준 라이브러리만 쓴다. `build-picker.py`([F03](../picker/api_spec.md))와 `serve-picker.py`([F09](../web-install/api_spec.md))는 이 파일을 경로로 불러온다(`importlib.util.spec_from_file_location`. `python3 -I`에서는 스크립트 폴더가 `sys.path`에 없기 때문). 설정 해석과 선택 검증은 이 파일에만 둔다.

| 이름 | 인자 → 반환 | 하는 일 |
|------|-------------|---------|
| `HEADING`, `CHECKED`, `CLAUDE_BOX`, `HOLD`, `CLAUDE_ONLY`, `SCOPE`, `TOOLS` | 상수 | `build-picker.py`에서 옮겼다. `TOOLS`는 허용 툴 6개. `CHECKED`는 `install.sh`의 `parse_setup`과 같은 문법(4.2절, AC18) |
| `sections(text)` | 샘플 본문 → `[(kind, number, name, body)]` | `build-picker.py`에서 옮겼다 |
| `checks_of(text)`, `conflicts_of(*checks)`, `status_for(kind, name, g, p)`, `allowed(kind, name, claude)` | | `build-picker.py`에서 옮겼다. 동작은 바꾸지 않았다 |
| `tools_of(text)` | 전역 설정 본문 → 툴 이름 목록 | `parse_ai_tools`와 같은 규칙으로 "AI 툴 선택" 체크를 읽는다. 구역이 없거나 체크가 없으면 `[]` |
| `installed_tools()` | → 툴 이름 집합 | [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 1단계 표의 CLI·앱 확인을 한다(`shutil.which`, 경로를 하나씩 검사). `check`는 쓰지 않고 웹 경로만 쓴다 |
| `check(data, tools=None)` | JSON 객체 → `(tools, choices)` | 2.1절 검증. 실패면 `SelectionError(문구 목록)` |
| `setup_text(sample, choices, tools, which)` | → 문자열 | 4.4절 표. `which`는 `global` 또는 `project` |
| `check_regular(paths)`, `setup_file(path)`, `replace_with(path, data, mode=0o644, verify=None)`, `replace_setup(path, data)`, `read_nofollow(path)`, `read_setup_file(path)` | | 쓰기 전 검사(`setup_file`은 전역 설정 파일의 symlink만 끝 파일로 풀어 준다), 임시 파일 + `os.replace`(`mode`는 새 파일의 권한. 설정 파일은 기본 0644, 서버의 기록 파일은 0600. `verify`가 거짓이면 쓰지 않고 `NotRegular`), `O_NOFOLLOW` 읽기. 서버의 되돌리기와 기록 파일도 부른다([F09 api_spec](../web-install/api_spec.md) 5.4·5.9절) |
| `setup_targets(choices, tools, project)` | → `[(경로, 텍스트)]` | `write_setup`이 쓸 파일과 내용. 지역 파일은 `지역` 선택이 없고 파일도 없으면 빠진다. `write_setup`과 서버(미리보기가 쓸 해시 계산)가 같은 텍스트를 쓰도록 한 곳에 둔다 |
| `write_setup(choices, tools, project)` | → `{경로: 쓰기 전 바이트 또는 None}` | 4.4절 쓰기 전 검사와 쓰는 순서. 검사에 걸리면 `NotRegular(파일 이름)`. 잠금을 잡지 않는다(부르는 쪽이 잡는다) |
| `plugin_repos()` | → 저장소 이름 집합 | `lib/repos.sh`의 `plugin_repo <repo> …` 호출 줄([F05 api_spec](../repo-install/api_spec.md) 4.5절 형식)에서 `<repo>`(= `install_repo`의 분기 이름 = 항목 이름)를 모으고, `plannotator@plannotator` 문자열이 있으면 `plannotator`를 더한다. `$`로 시작하는 인자는 건너뛴다. 웹 미리보기의 "훅 포함 플러그인" 표시에만 쓴다([F09](../web-install/api_spec.md) 4.5절) |
| `digest(path)` | → sha256 hex 또는 `"absent"` | 웹 경로의 해시 비교 |
| `take_lock(home)`, `drop_lock(home)` | | [F06 api_spec](../link-management/api_spec.md) 4.5절 형식. 잡혀 있으면 `Busy(pid)` |
| `project_dir(path)` | → 절대 경로 | 폴더가 없거나 저장소 자신·저장소 아래이면 오류 |
| `verdict(text, conflicts_doc)` | 로그 본문 → `[(level, line)]` | 4.4절 표 |
| `main(argv)` | → 종료 코드 | 2.1절 명령 |

## 6. 출력 문구와 종료 코드

| 문구 (코드 그대로) | 스트림 | 함수·위치 | 종료 |
|--------------------|--------|-----------|------|
| `ERROR: --project needs a directory` | stderr | 옵션 루프 | 1 |
| `ERROR: project directory does not exist: <DIR>` | stderr | 본문 | 1 |
| `ERROR: 저장소 폴더에는 설치하지 않는다: 프로젝트 폴더에서 실행한다` | stderr | 본문 | 1 |
| `ERROR: 전역 설정 파일이 없음: <GLOBAL_SETUP> (AGENTS.md 설치 요청 처리 절차로 만든다)` | stderr | 본문 | 1 |
| `ERROR: 전역 설정 파일에 'AI 툴 선택' 구역이 없음: <GLOBAL_SETUP>` | stderr | 본문 | 1 |
| `ERROR: AI 툴 선택에서 툴을 하나 이상 체크해야 함` | stderr | 본문(`-`일 때) | 1 |
| `ERROR: Unknown AI tool in setup file: <이름>` | stderr | 본문 | 1 |
| `WARN: <이름>: 전역 설정 파일의 '지역' 체크는 무시함 (지역은 프로젝트 파일에 기록)` | stderr | `global_entries` | 계속 |
| `WARN: 프로젝트 설정 파일의 AI 툴 체크는 무시함 (전역 설정 파일 기준)` | stderr | `project_entries` | 계속 |
| `WARN: <이름>: 프로젝트 설정 파일의 '<global\|tool>' 체크는 무시함 (전역 설정 파일에 기록)` | stderr | `project_entries` | 계속 |
| `Global setup: <GLOBAL_SETUP>` | stdout | 본문 | |
| `Project: <PROJECT_DIR> (setup: <PROJECT_SETUP 또는 none>)` | stdout | 본문 | |
| `Link tools: <LINK_TOOLS>` | stdout | 본문 | |
| `ERROR: Nothing selected. (선택에서 뺀 항목을 지우려면 --prune)` | stderr | 본문(`entries`가 비고 `--prune`이 아님) | 1 |
| `Nothing selected: --prune only.` | stdout | 본문(`entries`가 비고 `--prune`). `stale_links`·`stale_plugins` 뒤에 끝낸다 | 0(깨진 링크가 있으면 1) |
| `ERROR: <이름> : 미설치와 다른 옵션이 함께 체크됨` | stderr | 본문(`conflict`) | 1 |
| `WARN: <이름>: 체크된 옵션이 없어 미설치로 처리함` | stderr | 항목 반복(`unset`, F05) | 계속. 그 항목은 건너뜀 |

- `미설치와 다른 옵션이 함께 체크됨`의 앞부분은 `$(printf '%s ' $conflicted)`로 만들어서 저장소 이름 뒤에 공백이 하나 붙은 채 `:`가 온다(예: `superpowers : 미설치와 다른 옵션이 함께 체크됨`). 이름이 여럿이면 공백으로 이어진다. 항목 반복 안의 같은 문구(`<이름>: 미설치와 ...`)는 앞의 검사에서 먼저 멈추므로 닿지 않는다.
- `warn`은 stderr에 `WARN: `을 붙이고 계속하고, `die`는 `ERROR: `를 붙여 종료 1이다.
- `Nothing selected.`는 `미설치`만 체크한 설정(항목이 `entries`에 없음)에서도, 전역 파일에 `지역`만 있거나 지역 파일에 `전역`·`설치`만 있어 모든 줄이 무시된 설정에서도 나온다.
- `unset` 항목은 건너뛰어도 처리 수에는 센다. `Processed N/N entries.` 검사는 F05다.
- `selection.py`의 문구와 종료 코드는 2.1절 표에 있다.

## 7. 다른 feature와의 경계

| 계약 | 종류 | 방향 | 원본 문서 |
|------|------|------|-----------|
| 설정 파일 두 개(체크 문법, `# AI 툴 선택`) | 파일 | 에이전트가 쓰고 F04가 읽음. F03이 `checks_of`로 읽음(`parse_setup`과 같은 규칙). F08이 전역 파일을 지움 | 이 문서 4절 |
| `manifest-setup.md`(샘플) | 파일 | F02가 정함. 에이전트가 복사 | [F02 api_spec](../manifest-catalog/api_spec.md) |
| `picker-selection.json` | 파일 | F03이 형식을 정함. 에이전트가 읽어 설정 파일에 옮김 | [F03 api_spec](../picker/api_spec.md) 4.3절, 옮기는 규칙은 [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 3~4단계 |
| `entries` | 변수 | F04가 만들고 F05가 반복, F06이 `stale_links`용으로 변환 | 이 문서 4.3절 |
| `LINK_TOOLS` | 변수 | F04가 정하고 F06의 `tool_on`이 읽음(F05는 `tool_on`을 통해) | 이 문서 4.3절 |
| `PROJECT_DIR`, `GLOBAL_SETUP`, `PROJECT_SETUP` | 변수 | F04가 정하고 F05·F06이 읽음 | 이 문서 3절 |
| `OPENSKILL_HOME` | 환경변수 | F04가 소유. F01·F03·F05·F06·F07·F08이 읽음 | 이 문서 3절 |
| `log`, `warn`, `die` | 함수 | F04가 F06 함수를 부름 | [F06 api_spec](../link-management/api_spec.md) 5.1절 |
| `selection.py`의 명령과 함수 | 명령·함수 | 에이전트(터미널 경로)가 명령을 실행. F03(`build-picker.py`)과 F09(`serve-picker.py`)가 함수를 부름 | 이 문서 2.1·4.4·5.1절 |
| `$OPENSKILL_HOME/lock/` | 파일 | `apply`가 쓰는 동안 잡음(L4) | [F06 api_spec](../link-management/api_spec.md) 4.5절 |

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 이 feature의 불일치(N4·N16·N17·N27·N29·N31)는 모두 해결되어 이 절에서 뺐다. 지금 이 feature에 남은 불일치는 없다.

## 9. 확인 방법

```sh
# 함수 목록 대조: 출력이 없으면 통과
for n in parse_setup parse_ai_tools global_entries project_entries; do
  grep -qw "$n" docs/design/setup-config/api_spec.md || echo "MISSING $n"; done
# 문구 대조: 출력이 없으면 통과
for s in "--project needs a directory" "project directory does not exist: " "전역 설정 파일이 없음: " \
         "전역 설정 파일에 'AI 툴 선택' 구역이 없음: " "AI 툴 선택에서 툴을 하나 이상 체크해야 함" \
         "Unknown AI tool in setup file: " "전역 설정 파일의 '지역' 체크는 무시함" \
         "프로젝트 설정 파일의 AI 툴 체크는 무시함" "체크는 무시함 (전역 설정 파일에 기록)" \
         "Nothing selected." "미설치와 다른 옵션이 함께 체크됨" "체크된 옵션이 없어 미설치로 처리함"; do
  grep -qF -- "$s" install.sh || echo "NOT IN CODE: $s"; done
```

동작은 임시 폴더에서만 본다. `install.sh --dry-run`은 clone도 링크도 하지 않는다. 변수는 서브셸 안에서만 정해서 현재 셸의 `HOME`을 바꾸지 않는다.

```sh
T=$(mktemp -d); mkdir -p $T/home $T/proj $T/oh
printf '# AI 툴 선택\n- [x] Codex\n# 스킬\n## 1. superpowers\n- [ ] 미설치\n' > $T/oh/manifest-setup.local.md
( export HOME=$T/home OPENSKILL_HOME=$T/oh OPENSKILL_STORE=$T/store
  cd $T/proj && <저장소>/install.sh --dry-run )   # WARN: superpowers: 체크된 옵션이 없어 미설치로 처리함 / Processed 1/1 entries.
# 구역을 지우면(첫 두 줄 삭제) ERROR: 전역 설정 파일에 'AI 툴 선택' 구역이 없음, 종료 1
```

시험: `bash tests/discrepancy2_test.sh`(`# 스킬` 머리 없는 `## N.` 항목 포함)가 `PASS discrepancy2 N16 N17 N18 N19 N20 N21`을 낸다.
