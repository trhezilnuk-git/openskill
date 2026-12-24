# F04 설정 파일 — api_spec

## 1. 개요

- **목적**: 전역·지역 설정 파일을 해석해 AI 툴 목록(`LINK_TOOLS`)과 `저장소|범위` 목록(`entries`)을 만들고, 파일마다 허용하는 범위를 검사한다. 프로젝트 위치(`--project`)도 정한다.
- **근거 코드**: `install.sh`의 `parse_setup`, `parse_ai_tools`, `global_entries`, `project_entries`, 옵션 `--project`와 그 앞뒤의 변수 설정(`OPENSKILL_HOME`, `GLOBAL_SETUP`, `PROJECT_DIR`, `PROJECT_SETUP`, `LINK_TOOLS`, `entries`)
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
- 값은 `cd "$PROJECT_DIR" && pwd`로 절대 경로가 된다. 지역 스킬의 링크 base와 `PROJECT_SETUP`(`<PROJECT_DIR>/manifest-setup.local.md`)이 이 값을 따른다.
- 옵션 해석 루프 자체(`--dry-run` 등과 `Unknown option`)는 F05가 적는다.
- 설정 파일은 사람이 직접 쓰지 않고 에이전트가 만든다. 만드는 절차(`cp -n`, `.bak` 백업, 체크 반영, `diff` 확인)는 코드가 아니라 [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 4단계가 원본이다.

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | 쓰임 |
|------|------|--------|------|------|
| `OPENSKILL_HOME` | 환경변수 | `$HOME/.openskill-install` | F04 | 전역 설정 파일과 소유 기록, 생성 스킬이 있는 폴더. `install.sh`, `bootstrap.sh`, `uninstall.sh`, `snapshot.sh`, `build-picker.py`가 모두 읽는다([F01](../bootstrap/api_spec.md), [F03](../picker/api_spec.md), [F06](../link-management/api_spec.md), [F07](../snapshot-report/api_spec.md), [F08](../uninstall/api_spec.md)) |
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
| 전역 | `$OPENSKILL_HOME/manifest-setup.local.md` | "AI 툴 선택", 스킬의 `전역`, 도구의 `설치` | 에이전트가 `cp -n <저장소>/manifest-setup.md <파일>` 뒤 체크를 반영 |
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

## 6. 출력 문구와 종료 코드

| 문구 (코드 그대로) | 스트림 | 함수·위치 | 종료 |
|--------------------|--------|-----------|------|
| `ERROR: --project needs a directory` | stderr | 옵션 루프 | 1 |
| `ERROR: project directory does not exist: <DIR>` | stderr | 본문 | 1 |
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
| `ERROR: Nothing selected.` | stderr | 본문(`entries`가 빔) | 1 |
| `ERROR: <이름> : 미설치와 다른 옵션이 함께 체크됨` | stderr | 본문(`conflict`) | 1 |
| `WARN: <이름>: 체크된 옵션이 없어 미설치로 처리함` | stderr | 항목 반복(`unset`, F05) | 계속. 그 항목은 건너뜀 |

- `미설치와 다른 옵션이 함께 체크됨`의 앞부분은 `$(printf '%s ' $conflicted)`로 만들어서 저장소 이름 뒤에 공백이 하나 붙은 채 `:`가 온다(예: `superpowers : 미설치와 다른 옵션이 함께 체크됨`). 이름이 여럿이면 공백으로 이어진다. 항목 반복 안의 같은 문구(`<이름>: 미설치와 ...`)는 앞의 검사에서 먼저 멈추므로 닿지 않는다.
- `warn`은 stderr에 `WARN: `을 붙이고 계속하고, `die`는 `ERROR: `를 붙여 종료 1이다.
- `Nothing selected.`는 `미설치`만 체크한 설정(항목이 `entries`에 없음)에서도, 전역 파일에 `지역`만 있거나 지역 파일에 `전역`·`설치`만 있어 모든 줄이 무시된 설정에서도 나온다.
- `unset` 항목은 건너뛰어도 처리 수에는 센다. `Processed N/N entries.` 검사는 F05다.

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

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 이 feature의 불일치(N4·N16·N17)는 모두 해결되어 이 절에서 뺐다. 지금 이 feature에 남은 불일치는 없다.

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
