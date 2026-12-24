# F03 선택 화면 — api_spec

## 1. 개요

- **목적**: 목록 문서와 설정 파일의 체크로 `picker.html`을 만들고, 브라우저에서 고른 결과를 `picker-selection.json`으로 내려받게 한다. 로컬 HTTP 서버(`serve-picker.py`)도 이 feature에 속한다.
- **근거 코드**: `scripts/build-picker.py`(전체), `scripts/serve-picker.py`(전체), `picker.html`(생성 결과. 안의 JavaScript는 `build-picker.py`의 `render`가 만든다)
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

| 옵션 | 소유 | 하는 일 |
|------|------|---------|
| `--port <정수>` | F03 | 대기 포트. 기본 `8765` |
| `--directory <경로>` | F03 | 서버가 파일을 내주는 루트. 기본은 저장소 루트. `resolve()`한 값을 쓴다 |

- 바인드 주소는 `127.0.0.1` 고정이다. 시작하면 `http://127.0.0.1:<port>/picker.html root=<루트>`를 stdout에 한 줄 쓰고 계속 실행한다(`serve_forever`).
- 값 검사는 `argparse`에 맡긴다. 정수가 아닌 `--port`는 `argparse`가 종료 2로 끝낸다.

### 2.3 HTTP 엔드포인트 (`serve-picker.py`)

모든 응답에 `Cache-Control: no-store`가 붙는다. `do_GET`만 정의하며 파일을 쓰지 않는다.

| 요청 | 처리 | 성공 응답 | 404 조건 |
|------|------|-----------|----------|
| `GET /openskill-manifest?path=<경로>` | `serve_named` | 200, `text/markdown; charset=utf-8`, 파일 내용 | `global_setup()`이 `None`이거나, `path`(`~` 확장 후)가 `global_setup()` 값과 같지 않거나, 그 파일이 없음 |
| `GET <경로>/manifest-setup.local.md` (경로 끝 이름이 이 파일 이름) | `serve_relative` | 200, `text/markdown; charset=utf-8`, 파일 내용 | `루트/경로`를 `resolve()`한 파일의 폴더가 루트도 루트 아래도 아님, 이름이 다름, 파일이 없음 |
| 그 밖의 `GET` | 표준 `SimpleHTTPRequestHandler`가 루트 아래 정적 파일을 내줌 | 200 | 파일 없음(표준 404) |

- `global_setup()`은 루트의 `picker.html`(없으면 `루트/openskill-install/picker.html`)에서 `"globalSetup": "`로 시작하는 문자열 값을 찾아 경로로 돌려준다. 파일이나 그 값이 없으면 `None`이다.
- `translate_path`는 이름이 `/manifest-setup.local.md`로 끝나는 경로를 `루트/missing-manifest`로 바꾼다. 위 두 번째 행의 `do_GET`이 먼저 가로채므로 정적 경로로는 이 파일이 나가지 않는다.
- 이 서버는 현재 `picker.html`이 부르지 않는다(8절 N1).

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | F03에서의 쓰임 |
|------|------|--------|------|----------------|
| `OPENSKILL_HOME` | 환경변수 | `~/.openskill-install` | [F04](../setup-config/api_spec.md) | `build-picker.py`가 전역 설정 파일 `<HOME>/manifest-setup.local.md`를 찾는 위치 |
| `OPENSKILL_PROJECT` | 환경변수 | 현재 폴더(`os.getcwd()`) | F03 | `build-picker.py`가 지역 설정 파일 `<프로젝트>/manifest-setup.local.md`를 찾는 위치. 이 스크립트만 읽는다([AGENTS.md](../../../AGENTS.md)에 적혀 있다) |
| `HOME` | 환경변수 | | [F04](../setup-config/api_spec.md) | `OPENSKILL_HOME` 기본값의 `~` 확장 |
| `OPENSKILL_STORE` | 환경변수 | `<저장소>/works` | [F05](../repo-install/api_spec.md) | `repo_copy`가 README 발췌를 `<OPENSKILL_STORE>/<이름>`에서 읽는 위치 |
| `ROOT` | 내부 | `scripts/`의 상위 폴더 | F03 | 두 스크립트의 파일 기준. `serve-picker.py`는 `--directory`로 바꾼다 |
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
- 화면 JavaScript는 `Google Fonts` 스타일시트 한 개를 네트워크에서 가져온다. 화면 데이터를 가져오는 `fetch(` 호출은 없다(8절 N1). 저장 위치 안내용 `SETUP_FILE`은 고정 표기(`~/.openskill-install/manifest-setup.local.md`, `<프로젝트>/manifest-setup.local.md`)다.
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
| `render(data)` | payload → HTML 문자열 | `picker.html` 전체를 만든다. 화면 JavaScript(`buildCats`, `matchesQuery`, `draw`, 저장 버튼)가 여기에 들어 있다. 설정 파일을 읽는 코드는 없다 |
| `main()` | 없음 → 종료 코드 | 환경변수 읽기 → 체크 충돌 검사 → 항목 만들기 → `purpose에 없는 항목` 검사 → payload 만들기 → 쓰기. 성공 0, 충돌·누락 1 |

### 5.2 `scripts/serve-picker.py`

| 함수·메서드 | 하는 일 |
|-------------|---------|
| `global_setup()` | 2.3절. `picker.html`에 박힌 전역 설정 경로를 `Path`로 돌려주고, 못 찾으면 `None`. 지금 `picker.html`에는 `globalSetup`이 없어 항상 `None`이다(8절 N1) |
| `Handler.__init__` | `directory=str(ROOT)`로 표준 핸들러를 초기화 |
| `Handler.translate_path(path)` | 2.3절. 설정 파일 이름으로 끝나는 경로를 `루트/missing-manifest`로 바꿈 |
| `Handler.root()` | 현재 `ROOT`를 돌려줌 |
| `Handler.end_headers()` | `Cache-Control: no-store`를 더한다 |
| `Handler.do_GET()` | `/openskill-manifest` → `serve_named`, 설정 파일 이름으로 끝남 → `serve_relative`, 그 밖 → 표준 정적 처리 |
| `Handler.serve_relative(url_path)` | 2.3절 두 번째 행 |
| `Handler.near_root(folder)` | `folder`가 루트이거나 루트 아래이면 참(8절 N1) |
| `Handler.serve_named(raw)` | 2.3절 첫 번째 행 |
| `main()` | 옵션을 읽고 `ROOT`를 정하고 `127.0.0.1`에서 대기 |

## 6. 출력 문구와 종료 코드

| 문구 (코드 그대로) | 스트림 | 함수 | 종료 |
|--------------------|--------|------|------|
| `wrote <OUT> (<N> items, claude=<yes\|no>)` | stdout | `main` (`build-picker.py`) | 0 |
| `<이름> <이름>: 미설치와 다른 옵션이 함께 체크됨` | stderr | `main` (`build-picker.py`) | 1. `picker.html`은 쓰지 않음 |
| `purpose에 없는 항목: <이름>, <이름>` | stderr | `main` (`build-picker.py`) | 1. `picker.html`은 쓰지 않음 |
| `http://127.0.0.1:<port>/picker.html root=<루트>` | stdout | `main` (`serve-picker.py`) | 계속(서버 실행 중) |
| HTTP 404 | 응답 | `serve_relative`, `serve_named`, 표준 핸들러 | 서버는 계속 |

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
| `picker.html` | 파일 | F03(`build-picker.py`)이 씀. `serve-picker.py`와 브라우저가 읽음 | 이 문서 4.2절 |
| picker를 열고 선택을 받는 절차 | 절차 | 에이전트 | [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 2·3단계 |

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 해결된 불일치(N2·N3·N4·N8·N9·N15)는 이 절에서 뺐고 목록에 상태만 남겼다.

| ID | 내용 | 근거 |
|----|------|------|
| N1 | `scripts/serve-picker.py`가 AGENTS.md·README.md에 없다. 게다가 현재 `picker.html`에는 `fetch(` 호출이 0개라 서버의 두 엔드포인트(`*/manifest-setup.local.md`, `/openskill-manifest`)를 쓰는 쪽이 없다. 화면은 데이터를 HTML에 넣어 file://로 동작한다. `picker.html`에 `globalSetup`이 없어져 `global_setup()`은 항상 `None`이고 `/openskill-manifest`는 늘 404다. 이 서버의 `serve-picker.py` 머리 주석(docstring)은 설정 파일을 "served folder or a parent of it"에서 답한다고 쓰지만, `near_root`는 폴더가 루트이거나 **루트 아래**일 때만 참이다(루트의 상위 폴더는 404) | `grep -c 'fetch(' picker.html` = 0, `grep -n 'serve-picker' AGENTS.md README.md` 결과 없음, `build-picker.py` 머리 주석, `grep -c globalSetup picker.html` = 0, `near_root`의 `root in folder.parents`. 임시 폴더에서 `--directory`를 하위 폴더로 정하고 `curl --path-as-is http://127.0.0.1:<port>/../manifest-setup.local.md`를 요청하면 404

## 9. 확인 방법

```sh
# 함수 목록 대조: 출력이 없으면 통과
for n in read sections flush fields_of checks_of conflicts_of purpose_of readme_text prose_bits repo_copy github license_of note_of \
         status_for allowed locked_reason render main global_setup Handler translate_path root \
         end_headers do_GET serve_relative near_root serve_named; do
  grep -qw "$n" docs/design/picker/api_spec.md || echo "MISSING $n"; done
# 옵션·환경변수·문구가 코드에 있는지: 출력이 없으면 통과
for s in '"--port"' '"--directory"' "OPENSKILL_HOME" "OPENSKILL_PROJECT" "OPENSKILL_STORE" "purpose에 없는 항목: " "미설치와 다른 옵션이 함께 체크됨" "wrote " "root=" "no-store"; do
  grep -qF -- "$s" scripts/build-picker.py scripts/serve-picker.py || echo "NOT IN CODE: $s"; done
# N1·해결 항목의 근거: 모두 0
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
python3 -I $T/repo/scripts/serve-picker.py --port 18765 &                                      # 확인 뒤 kill
curl -si http://127.0.0.1:18765/manifest-setup.local.md | head -1                              # 404 (사본 루트에 설정 파일이 없음)
```
