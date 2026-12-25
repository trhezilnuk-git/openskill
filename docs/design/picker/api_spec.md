# F03 선택 화면 — api_spec

## 1. 개요

- **목적**: 목록 문서와 설정 파일의 체크로 `picker.html`을 만들고, 브라우저에서 고른 결과를 `picker-selection.json`으로 내려받게 한다. 로컬 HTTP 서버 `scripts/serve-picker.py`는 [F09 웹 설치](../web-install/api_spec.md)로 옮겼다(CEO 결정 Q2=A).
- **근거 코드**: `scripts/build-picker.py`(전체), `picker.html`(생성 결과. 안의 JavaScript는 `build-picker.py`의 `render`가 만든다)
- 설정 해석·허용 값 함수(`sections`, `checks_of`, `conflicts_of`, `status_for`, `allowed`, `HOLD`, `CLAUDE_ONLY`, `SCOPE`, `CHECKED`, `CLAUDE_BOX`)는 `scripts/selection.py`에 있고 `build-picker.py`는 그것을 파일 경로로 불러 쓴다([F04 api_spec](../setup-config/api_spec.md) 5.1절). `main`은 `build_payload`와 쓰기로 나뉘어 있고, payload에는 `server`·`claudeOnly`가, 서버 화면의 내려받기 JSON에는 `tools`가 더 있다(4.2·4.3·5.1절).
- **규칙 원본**: [AGENTS.md](../../../AGENTS.md)의 "설치 요청 처리 절차" 2단계(picker를 열고 선택을 받음)와 3단계(선택 확인), "문서" 표의 `picker.html` 행. 이 문서는 규칙을 옮기지 않고 코드가 실제로 하는 일을 적는다.
- **목록**: [feature_set.md](../feature_set.md)의 F03 행
- **흐름**: [dataflow.md](dataflow.md)

## 2. 명령과 옵션

### 2.1 `scripts/build-picker.py`

- 옵션: 없음. 인자를 읽지 않는다.
- 하는 일: `picker.html`을 저장소 루트(`scripts/`의 상위 폴더)에 다시 만든다. 설정 파일은 읽기만 하고 쓰지 않으며 `install.sh`를 실행하지 않는다. 설정 파일의 내용·경로는 HTML에 넣지 않고 항목마다 시작 선택(`current`)만 넣는다.
- 부르는 곳: 에이전트가 2단계에서 실행한다. 다른 스크립트(`install.sh` 포함)는 부르지 않는다.
- 종료: 성공 0. 용도별 문서에 없는 항목이 있거나, 한 항목에 `미설치`와 다른 값이 함께 체크돼 있으면 1(6절). 파일이 없으면 오류 없이 빈 값으로 처리한다(4.1절).

### 2.2 `scripts/serve-picker.py`

[F09 api_spec](../web-install/api_spec.md)로 옮겼다. 지금 코드의 옵션·엔드포인트는 그 문서 2.4절, N1은 그 문서 8절에 있다.

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | F03에서의 쓰임 |
|------|------|--------|------|----------------|
| `OPENSKILL_HOME` | 환경변수 | `~/.openskill-install` | [F04](../setup-config/api_spec.md) | `build-picker.py`가 전역 설정 파일 `<HOME>/manifest-setup.local.md`를 찾는 위치 |
| `OPENSKILL_PROJECT` | 환경변수 | 현재 폴더(`os.getcwd()`) | F03 | `build-picker.py`가 지역 설정 파일 `<프로젝트>/manifest-setup.local.md`를 찾는 위치. 이 스크립트만 읽는다([AGENTS.md](../../../AGENTS.md)에 적혀 있다) |
| `HOME` | 환경변수 | | [F04](../setup-config/api_spec.md) | `OPENSKILL_HOME` 기본값의 `~` 확장 |
| `OPENSKILL_STORE` | 환경변수 | `<저장소>/works` | [F05](../repo-install/api_spec.md) | `repo_copy`가 README 발췌를 `<OPENSKILL_STORE>/<이름>`에서 읽는 위치 |
| `ROOT` | 내부 | `scripts/`의 상위 폴더 | F03 | 파일 기준 |
| `SAMPLE`, `PURPOSE`, `OUT` | 내부 | `ROOT`의 `manifest-setup.md`, `manifest-by-purpose.md`, `picker.html` | F03 | 읽는 샘플, 읽는 용도별 문서, 쓰는 화면 |
| `CHECKED`, `CLAUDE_BOX` | 내부 | 정규식 | F03 | 체크 줄(`- [<공백·x>] <값>`)과 `- [x] Claude` 줄을 찾는다 |
| `HOLD` | 내부 | `knowledge-work-plugins`, `billion-context`, `Continuous-Claude-v3` | F03 | 설치 보류 3개. 선택 불가 |
| `CLAUDE_ONLY` | 내부 | `gstack`, `spec-kit`, `graphify`, `claude-kit` | F03 | Claude를 고르지 않았으면 선택 불가 |
| `RECOMMENDED` | 내부 | `andrej-karpathy-skills`, `superpowers`, `graphify`, `ponytail` | F03 | 화면의 "필수 설치 추천" 표시 |
| `SCOPE` | 내부 | `gstack`·`agentmemory`: 미설치·전역, `spec-kit`: 미설치·지역 | F03 | 범위 제한 항목의 허용 값 |
| `README_NAMES` | 내부 | `README.md`, `readme.md`, `README.ko.md`, `README_KO.md`, `SKILL.md` | F03 | clone에서 읽는 파일 이름(앞에서부터 첫 파일) |

## 4. 입력·출력 파일

### 4.1 읽는 파일 (R)

| 파일 | 읽는 곳 | 없을 때 | 형식 원본 |
|------|---------|---------|-----------|
| `<저장소>/manifest-setup.md` | `sections`, `fields_of`, `note_of` | 빈 문자열로 처리. 항목 0개(`0 items`)로 화면을 쓴다 | [F02 api_spec](../manifest-catalog/api_spec.md) 4.2절 |
| `<저장소>/manifest-by-purpose.md` | `purpose_of` | 모든 항목이 `purpose에 없는 항목`이 되어 종료 1 | [F02 api_spec](../manifest-catalog/api_spec.md) 4.4절 |
| `$OPENSKILL_HOME/manifest-setup.local.md` (전역) | `checks_of`, `CLAUDE_BOX` | 체크 없음(전부 미설치), `claudeSelected`가 `false` | [F04 api_spec](../setup-config/api_spec.md) |
| `<프로젝트>/manifest-setup.local.md` (지역) | `checks_of` | 위와 같음 | [F04 api_spec](../setup-config/api_spec.md) |
| `<OPENSKILL_STORE>/<이름>/`(기본 `<저장소>/works/<이름>/`)의 `README_NAMES` 첫 파일 | `readme_text` → `prose_bits`(앞 24000자) | 발췌 없이 `공식 설명`·`선택 이유`만 쓴다 | 저장소(clone) |

- 체크 읽기: `checks_of`는 `## N. 이름` 머리 아래에서 `- [<공백>x<공백>] <미설치\|전역\|지역\|설치>` 줄(괄호 안 공백 허용, `x` 대소문자 무관)을 읽어 항목마다 체크된 값의 **집합**을 만든다. `install.sh`의 `parse_setup`과 같은 규칙이다. `conflicts_of`가 `미설치`와 다른 값이 함께 체크된 항목을 모으면 `main`이 항목 이름을 stderr에 쓰고 종료 1이다. 형식 원본은 F04다.
- Claude 선택 판정: 전역 설정 파일 전체에서 `- [x] Claude` 줄(괄호 안에 공백과 `x`/`X`가 섞여도 `x`가 하나 이상)을 `CLAUDE_BOX`로 찾는다. 구역(`# AI 툴 선택`)은 따지지 않는다.

### 4.2 쓰는 파일 `<저장소>/picker.html` (W)

- 한 번에 `OUT.write_text`로 전체를 쓴다. 저장소가 추적하는 파일이므로 실행하면 git diff가 생긴다. 설정 파일의 전문·경로, 프로젝트 경로, 사용자 홈 경로는 넣지 않는다.
- 데이터는 `<script id="data" type="application/json">` 안에 JSON 하나로 들어간다(`<`는 `\u003c`로 바꿈). 화면의 JavaScript가 `JSON.parse`로 읽는다.
- payload 필드:

  | 필드 | 값 |
  |------|-----|
  | `generated` | 만든 시각 UTC `YYYY-MM-DD HH:MM UTC` |
  | `claudeSelected` | Claude 체크 여부 |
  | `items` | 항목 배열(아래) |

- `items[]` 필드: `kind`(`skill`/`tool`), `number`, `name`, `categoryId`, `category`, `reason`, `why`, `gain`, `benefit`, `caution`, `install`, `official`, `repo`, `github`, `slug`, `license`, `note`, `current`, `choices`, `locked`, `recommended`.
  - `choices`: 고를 수 있는 값. `allowed`가 정한다(5절). 빈 배열이면 선택 불가이며 `current`는 `선택 불가`다.
  - `current`: 파이썬이 `status_for`로 정한 시작 값이다. `choices`에 없는 값이면 `main`이 `미설치`로 바꾼다. 화면은 이 값을 그대로 쓰고 다시 계산하지 않는다.
- payload 필드 `server`(파일로 쓸 때는 `null`, 서버 화면은 `true`. [F09 api_spec](../web-install/api_spec.md) 4.3절)와 항목 필드 `claudeOnly`(`CLAUDE_ONLY`에 드는지)가 있다. `server`가 `null`이면 화면은 지금처럼 내려받기만 한다(AC-P5). 토큰·툴 감지·작업 id는 payload에 넣지 않는다. 서버 화면은 그 값을 토큰이 필요한 `GET /api/state`로 받는다.
- (보안) `render(data, nonce=None)`. `nonce`가 있으면 두 `<script>` 태그(데이터 JSON, 화면 코드)에 `nonce="<값>"`을 넣는다. 서버는 CSP 헤더의 `script-src 'nonce-<값>'`과 같은 값을 준다. 파일로 쓸 때(`main`)는 `nonce`가 없어 속성을 넣지 않고, file://에는 CSP 헤더가 없으므로 화면은 지금처럼 돈다. 인라인 이벤트 속성(`onclick=` 등)을 템플릿에 더하지 않는다(CSP가 막는다). `style=` 속성은 CSP의 `style-src 'unsafe-inline'`이 허용하므로 막히지 않는다.
- (보안) 화면 JavaScript의 `esc`가 `&`·`<`·`>`에 더해 `"`·`'`도 바꾼다. 따옴표를 바꿔 두면 `innerHTML`의 속성 자리(`href`, `data-choice`)에 나중에 다른 값을 넣어도 속성을 벗어나지 못한다(지금은 추적 파일의 값만 들어간다). 서버에서 온 문자열(로그 등)은 `esc`+`innerHTML`이 아니라 `textContent`로 넣는다([F09](../web-install/api_spec.md) 4.3절).
- 화면 JavaScript는 `Google Fonts` 스타일시트 한 개를 네트워크에서 가져온다. 화면 데이터를 가져오는 `fetch(` 호출은 없다([F09](../web-install/api_spec.md) 8절 N1). 저장 위치 안내용 `SETUP_FILE`은 고정 표기(`~/.openskill-install/manifest-setup.local.md`, `<프로젝트>/manifest-setup.local.md`)다.
- 읽는 곳: 브라우저(file:// 또는 서버).

### 4.3 `picker-selection.json` (W, 브라우저)

- 만드는 곳: 화면의 **이 선택으로 설치** 버튼. `Blob`을 만들어 파일 이름 `picker-selection.json`으로 내려받게 한다. 저장 위치는 브라우저의 다운로드 폴더다. 코드가 파일을 직접 쓰지 않는다.
- 형식(`JSON.stringify(body, null, 2)`):

  ```json
  {
    "generated": "<payload의 generated>",
    "project": "",
    "selections": [
      {"kind": "skill", "number": 1, "name": "andrej-karpathy-skills", "choice": "미설치"}
    ]
  }
  ```

- `project`는 키만 있고 값은 항상 `""`이다(경로를 넣지 않는다).
- `selections[]`는 항목 80개(스킬 50, 도구 30)를 모두 담는다. `choices`가 비어 있는 항목(보류 3개와, Claude를 고르지 않았을 때의 Claude 전용 4개)은 `choice`가 `미설치`다. AI 툴은 JSON에 없다. 에이전트가 1단계에서 정한 값을 확인 표에 넣는다.
- `choice` 값: 스킬 `미설치`·`전역`·`지역`, 도구 `미설치`·`설치`. 시작 값은 `main`이 `choices`로 거른 `current`이므로 허용 밖 값은 나가지 않는다.
- 읽는 곳: 에이전트(F04의 3~4단계). 다운로드 폴더와 프로젝트 폴더의 같은 이름 파일 중 새것을 쓰고, 설정 파일에 옮기는 규칙은 [F04 api_spec](../setup-config/api_spec.md)가 원본이다. 이 파일을 읽는 스크립트는 없다.
- 서버 화면에서 내려받으면 화면에서 체크한 AI 툴 목록 `tools`를 더한다(파일로 연 화면은 넣지 않는다. [F09 api_spec](../web-install/api_spec.md) 4.4절). 이 파일을 `scripts/selection.py check`·`apply`가 읽는다([F04 api_spec](../setup-config/api_spec.md) 2.1절).

## 5. 함수 계약

### 5.1 `scripts/build-picker.py`

| 함수 | 인자 → 반환 | 하는 일 |
|------|-------------|---------|
| `read(path)` | 경로 → 문자열 | 파일이 있으면 UTF-8로 읽고, 없으면 `""` |
| `sections(text)` | 샘플 본문 → `[(kind, number, name, body)]` | `# 스킬`·`# 도구` 구역 아래 `## N. 이름` 항목을 나눈다. 다른 `# ` 구역(예: `# AI 툴 선택`)의 항목은 `kind=None`이라 담지 않는다. 안의 `flush`는 항목 하나를 모아 담는 내부 함수 |
| `fields_of(body)` | 항목 본문 → `{필드: 값}` | `- **필드**: 값` 줄을 읽고, 두 칸 들여쓴 이어지는 줄을 붙인다. `**설치 선택**` 줄이나 `---`에서 이어 붙이기를 멈춘다 |
| `checks_of(text)` | 설정 파일 본문 → `{이름: 체크한 값의 집합}` | 4.1절 |
| `conflicts_of(*checks)` | `checks_of` 결과들 → 이름 목록 | `미설치`와 다른 값이 함께 체크된 항목 이름. `install.sh`가 멈추는 경우와 같다 |
| `purpose_of(text)` | 용도별 문서 → `{이름: (카테고리 번호, 제목)}` | 같은 이름은 나중 행이 이긴다([F02](../manifest-catalog/api_spec.md) 4.4절) |
| `readme_text(folder, limit=24000)` | 폴더 → 문자열 | `README_NAMES` 순서로 첫 파일을 `limit`자까지 읽는다. 폴더가 없으면 `""` |
| `prose_bits(text)` | README → 문장 목록(최대 4개) | frontmatter·HTML·표·코드·링크·목록·인용 줄, 40자 미만 줄을 건너뛴다 |
| `repo_copy(name, fields)` | 이름, 필드 → `(why, gain)` | `OPENSKILL_STORE`(기본 `works`) 아래 `<이름>`의 README 발췌와 `공식 설명`·`장점`을 합친다 |
| `github(repo_field)` | `저장소` 필드 → `(URL, owner/repo)` | GitHub 주소를 찾는다. gist면 `<owner>/gist`. 없으면 두 값 모두 `""` |
| `license_of(*texts)` | 장점·주의·설치 방법 → 문자열 | `라이선스 <이름>` 문구를 찾는다. 없으면 `문서에 없음`, 확인 못 했다는 문구면 `확인 못 함` |
| `note_of(body)` | 항목 본문 → 문자열 | `> ` 줄들을 하나로 합친다 |
| `status_for(kind, name, global_checks, project_checks)` | → `설치`·`전역`·`지역`·`미설치` | 도구는 전역 `설치`만. 스킬은 전역의 `전역`이 먼저, 그다음 지역의 `지역` |
| `allowed(kind, name, claude_selected)` | → 고를 수 있는 값 목록 | `HOLD`이거나 `CLAUDE_ONLY`인데 Claude 미선택이면 `[]`. 도구는 `[미설치, 설치]`. 스킬은 `SCOPE`에 있으면 그 값, 없으면 `[미설치, 전역, 지역]` |
| `locked_reason(name, claude_selected)` | → 문자열 | 보류·Claude 미선택·범위 제한 항목의 안내 문구. 일반 항목은 `""` |
| `render(data, nonce=None)` | payload → HTML 문자열 | `picker.html` 전체를 만든다. `nonce`는 4.2절. 화면 JavaScript(`buildCats`, `matchesQuery`, `draw`, 저장 버튼)가 여기에 들어 있다. 설정 파일을 읽는 코드는 없다 |
| `build_payload(home, project, claude_selected=None)` | → payload | `main`의 체크 읽기·항목 만들기·누락 검사를 떼어 낸 것. `claude_selected`가 `None`이면 전역 설정 파일의 `CLAUDE_BOX`로 정한다. `home`·`project`가 `None`이면 설정 파일을 읽지 않고 모든 `current`가 `미설치`(선택 불가는 `선택 불가`)다. 충돌·누락이면 예외(문구는 6절과 같다). [F09](../web-install/api_spec.md)가 `build_payload(None, None, claude_selected=True)`로 부른다 |
| `main()` | 없음 → 종료 코드 | 환경변수 읽기 → 체크 충돌 검사 → 항목 만들기 → `purpose에 없는 항목` 검사 → payload 만들기 → 쓰기. 성공 0, 충돌·누락 1 |

### 5.2 `scripts/serve-picker.py`

[F09 api_spec](../web-install/api_spec.md) 2.4·5.1절로 옮겼다.

## 6. 출력 문구와 종료 코드

| 문구 (코드 그대로) | 스트림 | 함수 | 종료 |
|--------------------|--------|------|------|
| `wrote <OUT> (<N> items, claude=<yes\|no>)` | stdout | `main` (`build-picker.py`) | 0 |
| `<이름> <이름>: 미설치와 다른 옵션이 함께 체크됨` | stderr | `main` (`build-picker.py`) | 1. `picker.html`은 쓰지 않음 |
| `purpose에 없는 항목: <이름>, <이름>` | stderr | `main` (`build-picker.py`) | 1. `picker.html`은 쓰지 않음 |

- 화면 안의 안내 문구(예: `picker-selection.json을 내려받았다. ...`, `선택을 미설치로 되돌렸다. 파일은 아직 내려받지 않았다.`)는 JavaScript가 화면에 쓰며 종료 코드와 무관하다.
- 읽을 수 없는 파일이나 쓰기 권한 오류는 따로 처리하지 않는다. 파이썬이 예외를 내고 종료 1이다.

## 7. 다른 feature와의 경계

| 계약 | 종류 | 방향 | 원본 문서 |
|------|------|------|-----------|
| `manifest-setup.md`(샘플), `manifest-by-purpose.md` | 파일 | F02가 쓰고 F03이 읽음(용도별 문서에 없는 항목이면 종료 1) | [F02 api_spec](../manifest-catalog/api_spec.md) 4.2·4.4절 |
| 전역·지역 `manifest-setup.local.md`의 체크 | 파일 | F04(에이전트)가 쓰고 F03이 읽음(`checks_of`. `install.sh`와 같은 규칙으로 읽는다) | [F04 api_spec](../setup-config/api_spec.md) |
| `picker-selection.json` | 파일 | F03(브라우저)이 씀. F04의 에이전트가 읽어 설정 파일에 옮김 | 이 문서 4.3절(형식), [F04 api_spec](../setup-config/api_spec.md)(옮기는 규칙) |
| `<OPENSKILL_STORE>/<이름>/README.md` | 파일 | F05가 clone한 것을 F03이 읽음(함수 호출 아님) | [F05 api_spec](../repo-install/api_spec.md) |
| `OPENSKILL_HOME`, `OPENSKILL_STORE` | 환경변수 | F04·F05가 정함. F03이 읽음 | [F04 api_spec](../setup-config/api_spec.md) |
| `picker.html` | 파일 | F03(`build-picker.py`)이 씀. 브라우저가 읽음 | 이 문서 4.2절 |
| `build_payload`, `render`, `selection.py` 함수 | 함수 | F09(`serve-picker.py`)가 F03의 `build_payload`·`render`를 불러 서버 화면을 메모리에서 만듦. F03은 F04의 `selection.py` 함수를 부름 | [F09 api_spec](../web-install/api_spec.md) 4.3절, [F04 api_spec](../setup-config/api_spec.md) 5.1절 |
| picker를 열고 선택을 받는 절차 | 절차 | 에이전트 | [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 2·3단계 |

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 해결된 불일치(N2·N3·N4·N8·N9·N15)는 이 절에서 뺐고 목록에 상태만 남겼다. N1은 `serve-picker.py`와 함께 [F09](../web-install/api_spec.md) 8절로 옮겼다. 지금 이 feature에 남은 불일치는 없다.

| ID | 내용 | 근거 |
|----|------|------|

## 9. 확인 방법

```sh
# 함수 목록 대조: 출력이 없으면 통과
for n in read sections flush fields_of checks_of conflicts_of purpose_of readme_text prose_bits repo_copy github license_of note_of \
         status_for allowed locked_reason render main; do
  grep -qw "$n" docs/design/picker/api_spec.md || echo "MISSING $n"; done
# 옵션·환경변수·문구가 코드에 있는지: 출력이 없으면 통과
for s in "OPENSKILL_HOME" "OPENSKILL_PROJECT" "OPENSKILL_STORE" "purpose에 없는 항목: " "미설치와 다른 옵션이 함께 체크됨" "wrote "; do
  grep -qF -- "$s" scripts/build-picker.py || echo "NOT IN CODE: $s"; done
# 해결 항목(N9)과 F09 N1의 근거: 모두 0
grep -c 'fetch(' picker.html
grep -c 'globalSetup' picker.html
grep -c "$HOME" picker.html
# 화면·빌더 시험: PASS picker_build ... 가 나오면 통과(node가 없으면 SKIP)
bash tests/picker_build_test.sh
```

실제 실행은 저장소 사본에서만 한다. `build-picker.py`는 `picker.html`을 덮어쓴다.

```sh
T=$(mktemp -d); mkdir -p $T/repo/scripts $T/proj $T/oh
cp manifest-*.md picker.html $T/repo/; cp scripts/*.py $T/repo/scripts/
printf '# AI 툴 선택\n- [x] Claude\n# 스킬\n## 1. superpowers\n- [x] 전역\n' > $T/oh/manifest-setup.local.md
OPENSKILL_HOME=$T/oh OPENSKILL_PROJECT=$T/proj python3 -I $T/repo/scripts/build-picker.py   # wrote ... (80 items, claude=yes)
printf '# AI 툴 선택\n- [x] Claude\n# 스킬\n## 1. superpowers\n- [x] 미설치\n- [x] 전역\n' > $T/oh/manifest-setup.local.md
OPENSKILL_HOME=$T/oh OPENSKILL_PROJECT=$T/proj python3 -I $T/repo/scripts/build-picker.py   # superpowers: 미설치와 다른 옵션이 함께 체크됨, 종료 1
```
