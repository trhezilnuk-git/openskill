# F09 웹 설치 — api_spec

> 상태: **리뷰**. 이 문서는 구현된 코드(`scripts/serve-picker.py`, `scripts/selection.py`, `tests/web_install_test.sh`)를 기준으로 쓴 것이다. 계약이 모호해 구현이 가장 단순한 쪽을 고른 곳은 2.5절에 모았다. 사람 눈으로 보는 확인(9절의 "수동")은 verifier가 다시 한다.

## 1. 개요

- **목적**: 프로젝트 폴더에서 띄운 로컬 서버가 선택 화면을 내고, 그 화면에서 AI 툴·항목 선택 → 미리보기(`install.sh --dry-run`) → 확인 → 설치(`install.sh`) → 결과 확인까지 하게 한다. 터미널 경로(채팅의 `/openskill-install`, `install.sh` 직접 실행)는 그대로 정식 경로로 남는다. 두 경로는 같은 설정 파일, 같은 선택 검증·저장(`scripts/selection.py`), 같은 `install.sh`와 같은 잠금을 쓴다. 웹 쪽에 설치 로직을 따로 만들지 않는다.
- **근거 코드**: `scripts/serve-picker.py`(넓힘. 새 서버 파일은 만들지 않는다). 함께 쓰는 것: `scripts/selection.py`([F04 api_spec](../setup-config/api_spec.md) 2.1절), `scripts/build-picker.py`의 화면 생성([F03 api_spec](../picker/api_spec.md)), `install.sh`·`uninstall.sh`의 잠금([F06 api_spec](../link-management/api_spec.md) 4.5절, [F08 api_spec](../uninstall/api_spec.md)), `snapshot.sh`([F07 api_spec](../snapshot-report/api_spec.md)).
- **규칙 원본**: [AGENTS.md](../../../AGENTS.md)의 "설치 원칙", "설치 요청 처리 절차", "웹 설치 절차"(웹 경로의 승인 지점).
- **목록**: [feature_set.md](../feature_set.md)의 F09 행
- **흐름**: [dataflow.md](dataflow.md)

### 1.1 범위 (CEO 결정 Q1=A)

| 웹 경로에서 하는 것 | 웹 경로에서 하지 않는 것 (터미널 경로로 안내) |
|---------------------|-----------------------------------------------|
| 스킬 설치(전역·지역), AI 툴 선택 바꾸기, 설정 파일 백업·쓰기·되돌리기, `install.sh` 실행(옵션 없음, 미리보기는 `--dry-run`), 설치 로그와 snapshot | 도구 설치(화면은 `설치` 체크만 기록하고 "수동 필요"로 표시), `--update-clones`, `--prune`(STALE 줄만 보여 줌), 초기화, 토큰을 쓰는 로드 테스트, `install-report.md`, Claude 전용 설치 도구 3개(`gstack`, `spec-kit`, `graphify`) |

### 1.2 위협 모델

막는 대상: 다른 웹사이트(CSRF, DNS rebinding), **같은 컴퓨터의 다른 OS 사용자**, 잘못된 입력, 동시 실행, 중간 종료, 정보 노출. 다른 OS 사용자는 `127.0.0.1`에 접속할 수 있지만 피해자 권한으로 `install.sh`를 실행할 수는 없으므로 막는 대상이다. 같은 사용자의 다른 로컬 프로세스는 대상이 아니다. 그 프로세스는 이미 `install.sh`를 직접 실행할 수 있다. 요건별 대응은 5.6절이다.

## 2. 명령과 옵션

### 2.1 `scripts/serve-picker.py`

`python3 <저장소>/scripts/serve-picker.py [--port <정수>] [--project <폴더>]`

| 옵션 | 기본값 | 하는 일 |
|------|--------|---------|
| `--port <정수>` | `8765` | 대기 포트. 바인드 주소는 `127.0.0.1` 고정이며 바꾸는 옵션은 없다 |
| `--project <폴더>` | 현재 폴더 | 지역 설정 파일과 지역 링크의 프로젝트 루트. 서버가 시작할 때 한 번 정하고 요청으로는 받지 않는다 |

- 옛 `--directory`(저장소 폴더를 정적으로 내던 옵션)는 없다(2.4절). `--port 0`은 OS가 고른 빈 포트를 쓰고 시작 줄에 그 포트를 쓴다(시험용).
- 시작 검사는 순서대로 하고, 실패하면 stderr에 한 줄을 쓰고 종료 1이다. 검사 2번을 통과하면 포트를 열기 전에 `recover_pending()`이 이전 서버가 남긴 미리보기를 되돌린다(5.9절). 복구는 실패해도 서버를 막지 않는다.

  | 순서 | 검사 | 문구 |
  |------|------|------|
  | 1 | `--project` 폴더가 있음 | `ERROR: project directory does not exist: <폴더>` |
  | 2 | 프로젝트가 저장소 자신도 저장소 아래도 아님(`selection.project_dir`, [F04](../setup-config/api_spec.md) 5.1절) | `ERROR: 저장소 폴더에는 설치하지 않는다: 프로젝트 폴더에서 실행한다` |
  | 3 | 포트를 열 수 있음 | `ERROR: 포트를 열 수 없음: <port> (<OS 오류>)` |
  | 4 | 열기 파일을 쓸 수 있음(아래) | `ERROR: 열기 파일을 쓸 수 없음: <경로> (<OS 오류>)` |

- **토큰이 든 주소는 명령 인자로 넘기지 않는다**(N1). macOS `ps`는 다른 OS 사용자의 명령 인자도 보여 주므로 `open "http://…#t=<TOKEN>"`은 토큰을 내준다. 그래서 토큰은 **열기 파일**에만 쓴다.
- 열기 파일 `$OPENSKILL_HOME/open-<port>.html`: 포트를 연 뒤, 시작 줄을 쓰기 전에 만든다.
  - 내용: `<meta name="referrer" content="no-referrer">`, `<meta http-equiv="refresh" content="0;url=http://127.0.0.1:<port>/#t=<TOKEN>">`, 같은 주소의 링크 하나(자동 이동이 안 될 때 누름). 브라우저가 이 파일(file://)을 열면 서버 주소로 옮겨 가며, fragment는 서버 요청에 실리지 않는다.
  - 쓰기: 같은 폴더의 임시 파일(`tempfile.mkstemp`, 권한 0600)에 쓰고 `os.replace`로 그 이름에 놓는다. `os.replace`는 그 이름이 symlink여도 링크를 따라가지 않고 이름을 바꾼다. 그 이름이 폴더 등이라 바꿀 수 없으면 시작 검사 4번으로 종료 1(포트를 닫는다).
  - 비정상 종료(SIGKILL 등)로 남은 같은 포트의 옛 파일은 다음 시작 때 이 방법으로 덮어쓴다.
  - 지우기: 서버가 끝날 때(5.5절 5번, 시작 줄 뒤 예외로 끝날 때도) `os.lstat`으로 일반 파일이면 지운다. 없으면 넘어간다.
- 시작하면 stdout에 `http://127.0.0.1:<port>/ (project: <프로젝트 폴더 이름>) open: <열기 파일>` 한 줄을 쓴다. 이 줄에는 토큰이 없다. `<열기 파일>`은 `HOME` 아래면 `~`로 줄여 쓴다(예: `~/.openskill-install/open-8765.html`). `OPENSKILL_HOME`이 `HOME` 밖이면 절대 경로를 그대로 쓴다. 이것은 "시작 줄에 절대 경로를 쓰지 않는다"의 유일한 예외이며, 사용자가 직접 정한 경로라서 허용한다. 서버는 브라우저를 열지 않는다. 사용자나 에이전트가 `open <열기 파일>`로 연다(인자는 파일 경로뿐이다). `http://127.0.0.1:<port>/`만 열면 토큰이 없는 화면이 된다.
- 토큰을 다시 얻는 방법: 화면은 처음 열 때 `location.hash`의 토큰을 탭의 `sessionStorage`에 옮기고 `history.replaceState`로 주소에서 지운다. 같은 탭에서 새로 고치면 `sessionStorage`의 토큰을 쓴다. 새 탭이나 다른 브라우저에서 열었거나 탭을 닫았다가 다시 열면 토큰이 없다. 그때 화면은 "토큰이 없다. 서버를 띄운 터미널의 시작 줄에 있는 열기 파일을 다시 연다"를 보이고 서버 기능과 내려받기를 끈다. 서버를 다시 띄워 저장된 토큰이 낡았으면(요청이 403) 저장된 토큰을 지우고 "토큰이 맞지 않는다. 열기 파일을 다시 연다"를 보인다. 열기 파일을 다시 열면 된다(토큰은 서버가 끝날 때까지 같다).
- 끝내기: SIGINT·SIGTERM·SIGHUP(5.5절). 정상 종료는 0이다.
- `argparse`가 인자 오류를 종료 2로 끝낸다.

### 2.2 HTTP 요청

모든 요청에 다음 검사를 순서대로 한다. 먼저 걸린 것의 응답을 낸다.

| 순서 | 검사 | 실패 응답 | 요건 |
|------|------|-----------|------|
| 1 | 서버가 종료 중이 아님 | 503 `shutting_down` | S6 |
| 2 | `Host`가 `127.0.0.1:<port>` 또는 `localhost:<port>` | 403 `forbidden` | S2 |
| 3 | `Origin`이 없거나, `http://127.0.0.1:<port>` 또는 `http://localhost:<port>`(`Origin: null` 포함 그 밖은 거부) | 403 `forbidden` | S3 |
| 4 | 메서드가 `GET` 또는 `POST`. `OPTIONS`·`HEAD`·`PUT`·`DELETE`·`PATCH`는 처리기를 두고 거부한다(`Allow: GET, POST`). 다른 메서드는 표준 501 | 405 `method_not_allowed` | S4 |
| 5 | 경로가 아래 표에 있음 | 404 `not_found` | S11 |
| 6 | `GET /`가 아니면 `X-Token`이 있고, ASCII이고, 서버 토큰과 같음. 비교는 `secrets.compare_digest(받은 값.encode("ascii"), TOKEN.encode("ascii"))`. 없거나 ASCII가 아니면 비교하지 않고 403(비ASCII `str`을 `compare_digest`에 넣으면 `TypeError`로 500이 되기 때문) | 403 `forbidden` | S4, S9 |
| 7 | `POST`이면 `Content-Length`가 정수이고 1 MiB(1048576) 이하. 넘으면 본문을 읽지 않는다 | 413 `too_large`, 정수가 아니면 400 `bad_json` | S5 |
| 8 | `POST` 본문이 JSON 객체 | 400 `bad_json` | S5 |

| 요청 | 토큰 | 본문 | 성공 | 실패(2.3절 코드) |
|------|------|------|------|------------------|
| `GET /` | 아니오 | | 200 `text/html`. 화면(4.3절). 토큰·현재 체크·툴 감지·프로젝트 이름·오류 원문을 넣지 않는다 | 500 `page_failed`(고정 문구. 원문은 서버 stderr에만) |
| `GET /api/state` | 예 | | 200 지금 상태(4.3절) | 400 `bad_setup_file`, 500 `state_failed` |
| `POST /api/plan` | 예 | `{"tools": [...], "selections": [...]}`(4.4절. 그 밖의 키는 무시) | 200 미리보기 결과(4.5절) | 400 `bad_selection`·`tool_not_installed`·`terminal_only`·`bad_setup_file`, 409 `busy` |
| `POST /api/cancel` | 예 | `{"plan": "<id>"}` | 200 `{"restored": true\|false, "message": "..."}` | 400 `no_plan`, 409 `busy` |
| `POST /api/install` | 예 | `{"plan": "<id>"}` | 202 `{"job": "<id>"}` | 400 `no_plan`, 409 `busy`·`setup_changed` |
| `GET /api/job?id=<id>` | 예 | | 200 작업 객체(4.6절) | 404 `not_found`(지금 작업의 id가 아님) |

- 정적 파일을 내지 않는다. 위 표에 없는 경로(`/picker.html`, `/AGENTS.md`, `/works/`, `/openskill-manifest`, `*/manifest-setup.local.md` 포함)는 모두 404다.
- 표에 있는 경로라도 메서드가 다르면(예: `GET /api/plan`) 405 `method_not_allowed`이고 `Allow`는 그 경로의 메서드다. 이 검사는 토큰 검사(6번)보다 앞서므로 토큰 없이도 405가 나온다. 413은 응답을 보낸 뒤 남은 본문을 최대 8 MiB까지 읽어 버린다(안 그러면 클라이언트가 응답 대신 연결 끊김을 본다).
- 모든 응답 헤더: `Cache-Control: no-store`, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`. JSON은 `application/json; charset=utf-8`.
- `GET /`에만 더하는 헤더(S11, M3): `Content-Security-Policy: default-src 'none'; script-src 'nonce-<NONCE>'; style-src 'unsafe-inline' https://fonts.googleapis.com; font-src https://fonts.gstatic.com; connect-src 'self'; img-src 'self' data:; base-uri 'none'; form-action 'none'; frame-ancestors 'none'`. `<NONCE>`는 요청마다 `secrets.token_urlsafe(16)`로 새로 만들고, 같은 값을 `render(payload, nonce)`가 실행되는 `<script>` 태그의 `nonce` 속성에 넣는다(4.3절). 화면은 `<style>` 블록 하나와 Google Fonts 스타일시트를 쓰고 인라인 이벤트 속성(`onclick=` 등)이 없어서 이 정책으로 돈다(지금 `build-picker.py` 템플릿 기준).
- 접근 로그(`log_message`)는 쓰지 않는다. 토큰이 로그에 남지 않게 하기 위해서다.

### 2.3 오류 응답

형식: `{"error": "<코드>", "message": "<사람이 읽는 문장>"}`.

| HTTP | 코드 | 뜻 |
|------|------|-----|
| 400 | `bad_json` | 본문이 JSON 객체가 아니거나 `Content-Length`가 잘못됨 |
| 400 | `bad_selection` | `selection.check`가 거부함. `message`는 그 `ERROR:` 줄들을 줄바꿈으로 이은 것 |
| 400 | `tool_not_installed` | 설치되지 않은 AI 툴을 고름(`selection.installed_tools`에 없음) |
| 400 | `terminal_only` | `gstack`·`spec-kit`·`graphify` 중 하나가 `미설치`가 아님. `message`: `<이름>: 웹에서는 설치하지 않는다. 내려받기로 터미널 경로를 쓴다` |
| 400 | `bad_setup_file` | 두 설정 파일이나 `.bak` 중 하나가 symlink이거나 일반 파일이 아님. 전역 설정 파일만 예외로, 링크 끝이 현재 사용자 소유의 일반 파일이면 받는다([F04](../setup-config/api_spec.md) 4.4절). 전역과 지역 설정 파일이 같은 파일이면(프로젝트 폴더가 곧 `OPENSKILL_HOME`이거나 링크 끝이 프로젝트 안) 둘 다 있을 때 `os.path.samefile`로 알아내 `read_setup`에서 같은 코드로 거부한다. 한쪽이나 둘 다 없으면 거부하지 않는다. 어느 경우든 아무것도 쓰지 않는다. 메시지에는 이유와 할 일(같은 파일이면 다른 프로젝트 폴더에서 서버를 띄운다)을 쉬운 말로 쓰고, 파일은 보이는 이름만 넣을 뿐 경로(링크 끝 경로 포함)는 넣지 않는다. 화면은 응답의 `message`를 그대로 보여 준다 |
| 400 | `no_plan` | plan id가 지금 미리보기가 아님(없음, 이미 씀, 취소됨, 만료됨, 성공하지 않은 미리보기) |
| 403 | `forbidden` | Host·Origin·토큰 검사 실패 |
| 404 | `not_found` | 없는 경로, 지금 작업이 아닌 job id |
| 405 | `method_not_allowed` | 2.2절 4번 |
| 409 | `busy` | 잠금을 다른 프로세스가 가짐(`message`: `다른 설치가 실행 중 (pid <N>)`), 또는 서버 안의 다른 요청·작업이 진행 중 |
| 409 | `setup_changed` | 미리보기 뒤에 설정 파일이 바뀜(S8). 미리보기는 버리고 되돌리지 않는다 |
| 413 | `too_large` | 본문이 1 MiB를 넘음 |
| 500 | `page_failed` | 화면을 만들지 못함(예: 용도별 문서에 없는 항목). `message`는 고정 문구 `화면을 만들지 못함: 서버 터미널의 오류를 본다`. 원문은 서버 stderr에만 쓴다(토큰 없는 응답이므로) |
| 500 | `state_failed` | 상태를 만들지 못함(예: 설정 파일에 `미설치`와 다른 값이 함께 체크됨). `message`에 원문(토큰이 있는 응답) |
| 500 | `internal` | 처리기에서 예상 못 한 예외. `message`는 고정 문구 `서버 오류: 서버 터미널의 오류를 본다`. 원문은 서버 stderr에만 쓴다 |
| 503 | `shutting_down` | 서버가 종료 중 |

### 2.3.1 계약 소유와 변경 규칙

- **원본**: 이 문서의 2.2·2.3절(요청·오류)과 4.3~4.6절(화면 데이터·`/api/state`·응답 필드)이 HTTP 경계의 유일한 원본이다. 화면 코드·시험·목업은 이 표를 따르고 따로 모양을 정하지 않는다.
- **제공자**: `serve-picker.py`(developer). **소비자**: `build-picker.py`의 `render`가 만드는 화면 JavaScript(frontend-developer), `tests/web_install_test.sh`. 예시는 미리보기, 작업, 상태, 오류 순서다.
- **변경**: 필드·코드·상태 값을 바꾸려면 이 문서를 먼저 고치고 Head 검토를 받은 뒤 두 쪽을 고친다. 구현에서 먼저 바꾸지 않는다.
- **확인**: `tests/web_install_test.sh`가 실제 응답마다 키 집합이 4.5·4.6절 표와 같은지, `state`·`error`·`level` 값이 표의 값 안에 있는지 검사한다. 화면 쪽은 아래 예시를 목업으로 쓰고, 통합 때 같은 시험이 도는 서버에 붙여 본다.
- 예시(값은 보기):

  ```json
  {"plan": "3f9c0a1b2c3d4e5f", "exit": 0, "log": "...\nProcessed 1/1 entries.\nDry run complete.\n",
   "changes": [{"kind": "skill", "number": 35, "name": "hairline", "from": "미설치", "to": "전역", "manual": false, "claudePlugin": false}],
   "tools": {"from": [], "to": ["Codex"]}, "expiresIn": 900, "restored": false}
  ```

  ```json
  {"id": "a1b2c3d4e5f60718", "state": "needs_check", "exit": 0, "log": "...",
   "verdict": [{"level": "stop", "line": "  linked 0 source(s) (global: ...)"}],
   "run": "reports/20261225-proj-run1", "started": 1798150000, "ended": 1798150042}
  ```

  ```json
  {"project": "proj", "tools": [{"name": "Codex", "installed": true}, {"name": "Claude", "installed": false}],
   "selectedTools": ["Codex"], "current": {"hairline": "전역", "superpowers": "미설치"}, "job": null}
  ```

  ```json
  {"error": "busy", "message": "다른 설치가 실행 중 (pid 4242)"}
  ```

### 2.4 옛 정적 서버 (없어짐)

이전 `serve-picker.py`는 저장소 폴더를 정적으로 냈다(`--directory`, `/openskill-manifest`, `*/manifest-setup.local.md`, 루트 아래 모든 파일, Host 검사 없음). 지금은 이것이 모두 없고 2.2절 표의 경로만 낸다(AC15). 함수 `global_setup`, `Handler.translate_path`, `Handler.root`, `Handler.serve_relative`, `Handler.near_root`, `Handler.serve_named`도 없다. 남은 이름은 `Handler.end_headers`(헤더 추가), `Handler.do_GET`, `main`이다.

### 2.5 구현에서 정한 것

계약이 모호해 구현이 가장 단순한 쪽을 고른 곳이다. 바꾸려면 이 문서를 먼저 고친다.

- 저장소 폴더 거부 문구는 `selection.project_dir`의 것을 그대로 쓴다: `저장소 폴더에는 설치하지 않는다: ...`(서버와 `selection.py`가 같은 문구).
- 새 미리보기가 오면 옛 미리보기를 먼저 되돌리고, 그 뒤의 `from`을 계산한다(5.3절).
- 미리보기 응답과 상태의 `before`·`written`에는 설정 파일 두 개가 모두 든다. 쓰지 않은 지역 파일은 `written`이 `absent`다.
- 종료와 시작 복구에서 서버가 `selection._alive`·`selection._lock_pid`(공개 이름이 아님)로 pid가 살아 있는지와 잠금 주인을 읽는다. 공개 이름으로 바꿀지는 정하지 않았다.
- 복구 기록은 프로젝트마다 하나다(`pending-plan-<해시>.json`). 다른 프로젝트의 프로젝트 설정 파일은 그 프로젝트의 서버가 시작할 때 되돌린다(5.9절).

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | 쓰임 |
|------|------|--------|------|------|
| `HOME` | 환경변수 | | [F04](../setup-config/api_spec.md) | 전역 base, 툴 감지, 자식 환경에 넘김 |
| `OPENSKILL_HOME` | 환경변수 | `$HOME/.openskill-install` | [F04](../setup-config/api_spec.md) | 전역 설정 파일, 잠금 위치. 있으면 자식에 넘김 |
| `OPENSKILL_STORE` | 환경변수 | `<저장소>/works` | [F05](../repo-install/api_spec.md) | 화면의 README 발췌. 있으면 자식에 넘김 |
| `Server.token` | 내부 | 시작 때 `secrets.token_urlsafe(32)`(ASCII) | F09 | 2.2절 6번. 열기 파일의 주소 fragment에만 쓴다(2.1절). stdout·명령 인자·화면 HTML·응답 본문·로그에 넣지 않는다 |
| `NONCE` | 내부 | `GET /` 요청마다 `secrets.token_urlsafe(16)` | F09 | CSP `script-src`와 `<script nonce>`(2.2절) |
| Host·Origin 허용 값 | 내부 | `127.0.0.1:<port>`, `localhost:<port>`(Origin은 앞에 `http://`) | F09 | `Handler.refused`가 요청마다 비교한다 |
| `MAX_BODY` | 상수 | `1048576` | F09 | 2.2절 7번 |
| `PLAN_TTL` | 상수 | `900`(초) | F09 | 미리보기 만료. 지나면 되돌린다(5.4절) |
| `DRY_RUN_TIMEOUT` | 상수 | `300`(초) | F09 | 미리보기의 `install.sh --dry-run` 시간 한도. 넘으면 실패로 처리 |
| `SNAPSHOT_TIMEOUT` | 상수 | `120`(초) | F09 | 설치 뒤 `snapshot.sh` 시간 한도 |
| `KILL_GRACE` | 상수 | `10`(초) | F09 | 종료 신호 뒤 SIGKILL까지 기다리는 시간(5.5절) |
| `RETRY_SECONDS` | 상수 | `60`(초) | F09 | 만료 때 잠금이 바쁘면 다시 하기까지의 간격 |
| `DRAIN_LIMIT` | 상수 | `8 * MAX_BODY` | F09 | 413 뒤 버리는 본문의 상한 |
| `ROUTES` | 상수 | 2.2절 표의 경로와 메서드 | F09 | 404·405 판정 |
| `POLL_MS` | 상수(화면) | `1000` | F09 | 화면이 작업을 조회하는 간격 |
| `TERMINAL_ONLY` | 상수 | `gstack`, `spec-kit`, `graphify` | F09 | 웹에서 거부하는 항목(Q1=A) |
| `ENV_KEEP` | 상수 | 아래 | F09 | 자식 프로세스에 넘기는 환경변수 허용 목록(S10) |
| `Server.plan`, `Server.job` | 내부 | `None` | F09 | 지금 미리보기 1개와 지금(또는 마지막) 작업 1개(4.5·4.6절) |
| `Server.busy` | 내부 | `threading.Lock()` | F09 | 서버 안의 상태 변경 요청을 하나만 들인다. `acquire(blocking=False)`가 실패하면 409 `busy`(L3) |

이 문서의 `PLAN`·`JOB`·`BUSY`·`TOKEN`은 코드의 `Server` 필드 `plan`·`job`·`busy`·`token`을 가리킨다.

`ENV_KEEP`: 서버 환경에 있을 때만 그대로 넘기는 것 `PATH`, `HOME`, `USER`, `LOGNAME`, `LANG`, `LC_ALL`, `LC_CTYPE`, `TMPDIR`, `SSH_AUTH_SOCK`, `OPENSKILL_HOME`, `OPENSKILL_STORE`. 고정값 `TERM=dumb`, `GIT_TERMINAL_PROMPT=0`. 그 밖은 넘기지 않는다. `SSH_AUTH_SOCK`은 `claude plugin marketplace add`의 SSH clone 때문에 넘긴다. 실제 HOME에서 필요한지는 첫 실행(구현 계획의 마지막 단계)에서 확인한다.

## 4. 입력·출력 파일

### 4.1 읽는 파일 (R)

| 파일 | 읽는 곳 | 형식 원본 |
|------|---------|-----------|
| `<저장소>/manifest-setup.md`, `manifest-by-purpose.md`, clone README | 화면 생성(`build-picker.py`의 `build_payload`), 선택 검증 | [F02](../manifest-catalog/api_spec.md), [F03](../picker/api_spec.md) |
| 전역 `$OPENSKILL_HOME/manifest-setup.local.md`, 지역 `<프로젝트>/manifest-setup.local.md` | 화면의 시작 선택, 미리보기의 바뀌는 항목, S8 해시 | [F04](../setup-config/api_spec.md) 4.1절 |
| `$OPENSKILL_HOME/lock/pid` | 잠금 확인 | [F06](../link-management/api_spec.md) 4.5절 |

### 4.2 쓰는 파일 (W)

| 파일 | 쓰는 때 | 방법 |
|------|---------|------|
| 두 설정 파일과 `<파일>.bak` | 미리보기 | `selection.write_setup`([F04](../setup-config/api_spec.md) 4.4절). 되돌리기는 5.4절 |
| `$OPENSKILL_HOME/lock/` | 미리보기·취소·만료 처리 동안 | [F06](../link-management/api_spec.md) 4.5절 |
| `$OPENSKILL_HOME/open-<port>.html` | 시작 때 쓰고 끝날 때 지운다 | 2.1절(0600, 임시 파일 + `os.replace`) |
| `$OPENSKILL_HOME/pending-plan-<해시>.json` | 미리보기가 설정 파일을 쓰기 전에 쓰고, 미리보기를 되돌리거나 설치를 시작하면 지운다. 프로젝트마다 하나 | 5.9절(0600, 임시 파일 + `os.replace`). 서버가 강제로 죽었을 때 다음 시작이 읽는다 |
| `<저장소>/reports/<YYYYMMDD>-<프로젝트 폴더 이름>-run<N>/` | 설치 시작 때 만든다. `N`은 같은 날짜·이름의 가장 큰 번호 + 1. `os.mkdir`이 실패하면 다음 번호로 다시 한다 | 아래 표 |

실행 폴더 안(형식은 [F07 api_spec](../snapshot-report/api_spec.md) 4.4절):

| 경로 | 내용 |
|------|------|
| `logs/dry-run.log` | 이 설치를 승인한 미리보기의 출력 |
| `logs/install.log` | `install.sh`의 stdout·stderr. 자식이 이 파일에 직접 쓴다(파이프를 쓰지 않는다. 5.5절) |
| `logs/verdict.txt` | `selection.py verdict`의 출력과 서버가 더한 판정 줄(4.6절) |
| `snapshot/` | `snapshot.sh <run>/snapshot` 결과 |
| `manifest-setup.global.md`, `manifest-setup.project.md` | 설치 뒤 두 설정 파일 사본. 지역 파일이 없으면 뒤의 것은 없다 |

`install-report.md`는 쓰지 않는다. 필요하면 채팅의 터미널 경로가 같은 폴더에 이어 쓴다([dataflow.md](dataflow.md) 3.1절). `picker.html`은 쓰지 않는다. 화면은 요청마다 메모리에서 만든다.

### 4.3 화면 (`GET /`)과 상태 (`GET /api/state`)

**`GET /`(토큰 없음)**: 누구에게 보여도 되는 목록만 담는다.

- `build-picker.py`의 `build_payload(None, None, claude_selected=True)`로 payload를 만들고 `render(payload, nonce)`로 HTML을 만든다([F03 api_spec](../picker/api_spec.md) 5.1절). `home`·`project`가 `None`이면 설정 파일을 읽지 않고 모든 항목의 `current`가 `미설치`(선택 불가는 `선택 불가`)다. 목록 데이터는 추적 파일(`manifest-setup.md`, `manifest-by-purpose.md`)과 clone README 발췌뿐이다.
- payload 필드 `server`: 서버 화면은 `true`, `build-picker.py`가 파일로 쓰는 `picker.html`은 `null`(5.8절).
- `claude_selected=True`로 만들어서 Claude 전용 4개(`CLAUDE_ONLY`)도 `choices`를 가진다. 항목 필드 `claudeOnly`(참/거짓)를 보고 화면이 Claude 체크를 끈 동안 그 항목을 잠그고 `미설치`로 보낸다. 서버는 `selection.check`로 다시 검사한다.
- 넣지 않는 것: 토큰, 현재 체크, 툴 감지 결과, 프로젝트 이름, 작업 id, 설정 파일 전문, 절대 경로, 오류 원문(S4, S9, AC16).

**`GET /api/state`(토큰 필요)**: 화면이 토큰을 얻은 뒤 처음에 한 번, 설치가 끝난 뒤 한 번 부른다.

| 필드 | 값 |
|------|-----|
| `project` | 프로젝트 폴더 **이름**(경로 아님) |
| `tools` | 6개 툴마다 `{"name": "Codex", "installed": true}`. `selection.installed_tools()` 결과 |
| `selectedTools` | 전역 설정 파일의 "AI 툴 선택" 체크(`selection.tools_of`). 화면의 툴 체크 시작 값 |
| `current` | `{"<이름>": "<값>"}` 81개. `selection.status_for`로 두 설정 파일에서 읽고 `allowed(…, claude=True)`에 없으면 `미설치`. 화면의 시작 선택이다(AC-P4) |
| `job` | 지금(또는 마지막) 작업 id, 없으면 `null`. 화면을 다시 열면 이 작업을 조회한다 |

- 설정 파일이 symlink 등이면 400 `bad_setup_file`, 체크 충돌이면 500 `state_failed`(원문은 `message`).

**화면 JavaScript가 지킬 것**(배치는 frontend-developer가 정한다):

- 토큰은 2.1절대로 `location.hash` → `sessionStorage`로 옮기고 주소에서 지운다. 토큰이 없거나 낡았으면(403) 서버 기능과 내려받기를 끄고 열기 파일을 다시 열라고 안내한다. 작업 조회(`poll`)는 서버가 5xx를 내거나 연결이 끊겨도 계속 확인하고(작업이 끝난 뒤 일시 오류로 멈추지 않게), 403·404면 멈춘다. 서버 모드에서 `/api/state`를 받기 전에는 내려받기를 끈다(받기 전의 `current`는 모두 `미설치`라 그대로 내려받으면 지금 설정과 다른 파일이 된다).
- 서버에서 온 문자열(`log`, `changes[].name`, `verdict[].line`, `message`, `project`, `tools[].name`, `run`)은 `textContent`로만 넣는다. `innerHTML`·`insertAdjacentHTML`·속성 문자열 이어 붙이기에 넣지 않는다(M3). 로그에는 clone의 폴더 이름과 `git`·`claude` 출력이 그대로 들어오기 때문이다.
- 지금 템플릿의 `innerHTML`(`render`의 상세 칸과 목록 칸)은 payload 값만 쓴다. 그 가운데 속성 자리(`href`, `data-choice`)에는 추적 파일에서 온 값(`github`·`slug`는 `manifest-setup.md`의 `저장소`, `data-choice`는 허용 값 상수)만 들어간다. 글자 자리에는 clone README 발췌(`why`, `gain`)도 들어가지만 `esc`로 `&`·`<`·`>`를 바꿔 요소가 생기지 않는다. `esc`는 따옴표(`"`·`'`)도 바꾼다([F03](../picker/api_spec.md) 5.1절).
- 보여야 하는 것: AI 툴 체크(설치 안 된 툴은 꺼짐과 이유), 전역 선택·툴 선택을 바꾸면 "모든 프로젝트에 영향" 경고, **미리보기** 버튼, 바뀌는 항목 표와 dry-run 로그, **이대로 설치**·**취소** 버튼, 진행 로그, 결과(성공 / 확인 필요 / 실패)와 판정 줄, `STALE`이면 터미널의 `--prune` 안내, 도구 `설치`는 "수동 필요", Claude 플러그인형 항목은 "훅 포함 플러그인"(4.5절 `claudePlugin`), 오류 `message`, 서버 연결이 끊기면 "서버 연결 끊김". 내려받기 버튼은 서버 모드에도 남는다. 모든 버튼은 키보드로 누를 수 있어야 한다.

### 4.4 요청 본문과 `picker-selection.json`의 `tools`

- `/api/plan` 본문은 `picker-selection.json`과 같은 모양에 `tools`를 더한 것이다. `selections`는 샘플 항목 81개를 모두 담는다(선택 불가 항목은 `미설치`). 형식 원본은 [F03 api_spec](../picker/api_spec.md) 4.3절이다.
- `tools`: 화면에서 체크한 툴 이름 목록. 웹 경로에서는 필수이고 비면 400 `bad_selection`이다.
- 서버 모드 화면의 내려받기는 `tools`를 담는다(AC-P3). 파일로 연 화면은 툴을 고르지 않으므로 `tools`를 담지 않는다. 터미널 경로는 `tools`를 1단계 `유지`/`바꾸기` 질문의 기본값으로만 쓴다.

### 4.5 미리보기 (`/api/plan` 응답과 서버 안의 `PLAN`)

응답:

| 필드 | 값 |
|------|-----|
| `plan` | 성공하면 16자리 hex id, dry-run이 실패하면 `null` |
| `exit` | `install.sh --dry-run`의 종료 코드. 시간 초과는 `124` |
| `log` | dry-run 출력 전체 |
| `changes` | 바뀌는 항목 `[{"kind", "number", "name", "from", "to", "manual", "claudePlugin"}]`. `from`은 미리보기 전 파일의 체크(`selection.status_for`), `to`는 이번 선택. 같은 항목은 넣지 않는다. `manual`은 도구가 `설치`로 바뀔 때 참("수동 필요"). `claudePlugin`은 `to`가 `미설치`가 아니고 툴에 Claude가 있으며 그 저장소가 Claude 플러그인형일 때 참이다. 화면은 "훅 포함 플러그인"으로 표시한다(`claude plugin install`은 훅·에이전트·명령을 함께 설치하고, Q1=A에서도 일어난다). 플러그인형 판정은 `selection.plugin_repos()`([F04](../setup-config/api_spec.md) 5.1절) |
| `tools` | `{"from": [...], "to": [...]}` |
| `expiresIn` | `PLAN_TTL` |
| `restored` | dry-run이 실패해 되돌렸으면 `true` |

서버 안의 `PLAN`(최대 1개): `id`, `before`(파일마다 미리보기 전 바이트, 없던 파일은 `None`), `written`(쓴 뒤 파일마다 sha256, 없으면 `"absent"`), `log`, `timer`(만료 타이머). 새 미리보기가 오면 이전 `PLAN`을 먼저 되돌리고(5.4절) 버린다. 설치에 쓰면 버린다(한 번만 쓴다).

### 4.6 작업 (`/api/job` 응답과 서버 안의 `JOB`)

| 필드 | 값 |
|------|-----|
| `id` | 16자리 hex |
| `state` | `running`, `succeeded`, `needs_check`, `failed`(5.2절) |
| `exit` | `install.sh` 종료 코드. 실행 중이면 `null` |
| `log` | `logs/install.log`의 지금까지 내용 |
| `verdict` | `[{"level": "stop"\|"warn", "line": "..."}]`. `selection.verdict` 결과와 서버가 더한 줄 |
| `run` | `reports/<run>`(저장소 기준 상대 경로) |
| `started`, `ended` | epoch 초. 실행 중이면 `ended`는 `null` |

서버가 `verdict`에 더하는 `stop` 줄: `설정 파일이 설치 중에 바뀜`(설치 뒤 해시가 `written`과 다름), `snapshot.sh 실패 (exit <N>)`, `서버 종료로 중단 (signal <N>)`.

`JOB`은 하나만 둔다. 실행 중이 아니면 다음 설치가 덮어쓴다(S12).

## 5. 함수 계약

### 5.1 `scripts/serve-picker.py` 함수

| 함수·메서드 | 하는 일 |
|-------------|---------|
| `main(argv)` | 옵션, 2.1절 시작 검사, 토큰 생성, 신호 처리기 등록, `ThreadingHTTPServer(("127.0.0.1", port), Handler)`, 열기 파일 쓰기, 시작 줄(토큰 없음) 출력, `serve_forever`. `finally`에서 열기 파일을 지운다 |
| `write_open_file(port)`, `remove_open_file()` | 2.1절 열기 파일 |
| `child_env()` | `ENV_KEEP`로 자식 환경을 만든다 |
| `spawn(cmd, stdout)`, `kill_group(proc, signum)`, `stop_child(child)` | 자식 실행(아래)과 종료 때 자식 프로세스 그룹 정리 |
| `Handler.refused()` | 2.2절 1~3번(종료 중, Host, Origin). 응답을 보냈으면 참 |
| `Handler.token_ok()` | 2.2절 6번(토큰이 없거나 ASCII가 아니면 비교 없이 거부) |
| `Handler.handle_request(method)` | 2.2절 순서대로 검사하고 경로 표로 나눈다. `do_GET`·`do_POST`·`do_other`(`OPTIONS`·`HEAD`·`PUT`·`DELETE`·`PATCH`, 405)가 부른다 |
| `Handler.json_body()`, `Handler.drain()` | 2.2절 7·8번. 413이면 남은 본문을 버린다 |
| `Handler.reply(...)`, `Handler.fail(...)`, `Handler.end_headers()` | 응답. `end_headers`가 `Cache-Control: no-store`, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`를 붙인다 |
| `Handler.page()` | 4.3절 `GET /`. 설정 파일을 읽지 않는다. CSP 헤더(2.2절)를 더한다. 실패하면 원문을 stderr에 쓰고 고정 문구 500 |
| `Handler.log_message()` | 아무것도 하지 않는다 |
| `api_state()`, `api_job(query)` | 4.3절 `GET /api/state`, 4.6절 `GET /api/job` |
| `api_plan(body)` → `plan_locked(tools, choices)` | 5.3·5.4절. 순서: `selection.check` → 툴 설치 확인 → `TERMINAL_ONLY` → `busy` → 잠금 → 이전 미리보기 되돌리기 → `write_setup` → `dry_run()` → 실패면 되돌리기 → 잠금 해제 |
| `build_changes(choices, current, tools)` | 4.5절 `changes` |
| `api_cancel(body)` | `busy` → 잠금 → `restore_plan` → 잠금 해제 |
| `api_install(body)` | `busy` → plan id 확인 → 해시 비교(S8) → 실행 폴더 → 미리보기 버림 → 작업 스레드 시작 → 202. 잠금은 `install.sh`가 스스로 잡는다 |
| `run_job(job, proc, run, written)` | 작업 스레드(데몬 아님). `proc.wait()` → `selection.verdict` → `snapshot(run)` → `finish_lines(run, written)`(설정 사본, 해시 비교) → 상태 |
| `restore_plan(plan)`, `drop_plan()`, `restore_pending_plan()` | 5.4절. 종료 때는 `restore_pending_plan` |
| `write_pending(plan)`, `clear_pending()`, `pending_path()` | 5.9절. 기록 파일을 쓰고 지운다. `write_pending`은 설정 파일을 쓰기 전에 부른다 |
| `settle_plan(plan, restore=True)` | 되돌리기(`restore_plan`)와 기록 삭제를 한 곳에서 한다. 취소·만료·dry-run 실패·종료·새 미리보기가 모두 이 함수를 쓴다. `(되돌렸는지, 메시지)`를 돌려준다 |
| `recover_pending()`, `parse_record(raw)`, `say(text)` | 5.9절. 시작 때 남은 기록을 읽어 되돌린다. 안내는 `say`가 stderr에 쓴다 |
| `schedule_expire(plan, seconds)`, `expire(plan_id)`, `retry_expire(plan_id)` | 만료 타이머(900초). `expire`는 `api_cancel`과 같고, 잠금이 바쁘면 `retry_expire`가 60초 뒤 다시 한다 |
| `stop(signum)`, `on_signal(signum, frame)` | 5.5절. 신호 처리기는 `stop`을 새 스레드에서 돌린다(`serve_forever`를 도는 스레드에서 `shutdown()`을 부르면 멈추기 때문) |
| `next_run_dir()` | 4.2절의 실행 폴더 |
| `read_setup()`, `current_map(gtext, ptext)`, `setup_paths()` | 설정 파일 읽기와 현재 체크 맵 |

자식 실행은 모두 `subprocess.Popen([<저장소>/install.sh, "--project", <프로젝트>, ...], cwd=<프로젝트>, env=child_env(), stdin=DEVNULL, start_new_session=True)`이다. 셸을 쓰지 않는다. 미리보기는 stdout·stderr를 합쳐 메모리로 받고, 설치는 `logs/install.log`에 바로 쓴다.

### 5.2 작업 상태

```text
(없음) --install 202--> running --exit 0, stop 줄 없음--> succeeded
                                --exit 0, stop 줄 있음--> needs_check
                                --exit != 0 또는 종료 신호--> failed
```

- `stop` 줄의 기준은 `selection.verdict`([F04](../setup-config/api_spec.md) 2.1절)와 4.6절의 서버 줄이다. 시제품에서 `linked 0 source(s)`인데 종료 0인 경우를 재현했으므로 종료 코드만으로 성공을 정하지 않는다(AC4).
- 화면 문구: `succeeded` = "성공", `needs_check` = "확인 필요", `failed` = "실패".
- 웹 경로는 툴 디렉토리 밖 변경(멈춤 조건의 마지막 항목)을 판정하지 않는다. `snapshot/`은 남기며, 이전 실행과의 비교는 터미널 경로가 한다.

### 5.3 잠금 (L1~L5)

잠금의 형식과 잡고 놓는 규칙은 [F06 api_spec](../link-management/api_spec.md) 4.5절이 원본이다. F09는 누가 언제 잡는지만 적는다.

| 주체 | 잡는 때 | 잡혀 있으면 |
|------|---------|-------------|
| `install.sh`(`--dry-run` 제외) | 시작부터 끝까지(L1). 서버가 띄운 설치도 같다 | `ERROR: 다른 설치가 실행 중 (pid <N>)`, 종료 1(L2) |
| `uninstall.sh`(`--dry-run` 제외) | 시작부터 끝까지(L1, [F08](../uninstall/api_spec.md)) | 같음 |
| `selection.py apply` | 설정 파일을 쓰는 동안(L4, [F04](../setup-config/api_spec.md)) | 같은 문구, 종료 1 |
| 서버 `plan`·`cancel`·`expire` | 설정 파일 쓰기·되돌리기와 dry-run 동안(L3). 잠금 pid는 서버 pid | 409 `busy` |
| `install.sh --dry-run`, `uninstall.sh --dry-run` | 잡지 않는다(L5) | 영향 없음 |

- 서버 안에서는 `BUSY`가 요청끼리를 막는다. 시제품의 `with LOCK` 대기는 쓰지 않고 409를 낸다(L3, AC13).
- 서버는 `install`에서 잠금을 잡지 않는다. 해시 비교 뒤 `install.sh`가 잠금을 잡기 전까지 짧은 틈이 있다(5.6절 남는 위험).

### 5.4 설정 파일 백업·쓰기·되돌리기

- 쓰기: `selection.write_setup(choices, tools, project)`([F04](../setup-config/api_spec.md) 4.4절). 두 설정 파일과 두 `.bak`이 symlink이거나 일반 파일이 아니면 아무것도 쓰지 않고 400 `bad_setup_file`(M2). 전역 설정 파일이 symlink이면(링크 끝이 내 소유의 일반 파일일 때만) 링크는 두고 링크 끝 파일의 내용만 바꾼다. `.bak`은 `OPENSKILL_HOME` 쪽에 둔다. 있던 파일은 `<파일>.bak`으로 복사한 뒤 임시 파일 + `os.replace`로 바꾼다. `.bak`도 같은 방식으로 쓴다. 돌려받은 `before`(쓰기 전 바이트)를 `PLAN`에 둔다.
- 되돌리기(`restore_plan`, 보통 `settle_plan`을 거친다): 취소, 만료, dry-run 실패, 새 미리보기, 서버 종료 때 한다. 파일마다 지금 sha256이 `PLAN.written`과 같을 때만 `before`로 되돌린다(없던 파일은 지운다). 이미 `before`와 같으면(쓰기 전에 죽음) 할 일이 없고, 그 밖의 값이면 건드리지 않는다. 쓰기와 같은 규칙(`selection.setup_file`)을 쓴다: `os.lstat`으로 일반 파일인지 보고(전역 파일의 symlink는 링크 끝을 보고, 그 밖의 symlink이면 건드리지 않고 알림), 해시는 같은 끝 파일을 `O_NOFOLLOW`로 열어 읽고, 링크는 그대로 두고 끝 파일만 같은 폴더의 임시 파일(`tempfile.mkstemp`) + `os.replace`로 바꾼다([F04](../setup-config/api_spec.md) 4.4절). 다르면 그 파일은 건드리지 않고 `restored: false`와 `미리보기 뒤에 바뀐 설정 파일은 되돌리지 않음: <파일 이름>`을 낸다. `.bak`은 지우지 않는다(AC3).
- 설치: `/api/install` 때 지금 해시가 `PLAN.written`과 다르면 409 `setup_changed`(S8, AC6).
- 바뀐 내용은 `<파일>.bak`과 실행 폴더의 사본으로 다시 볼 수 있다.

### 5.5 종료 처리 (S6)

1. SIGINT·SIGTERM·SIGHUP을 받으면 종료 중으로 바꾼다. 이후 요청은 503이다. 두 번째 신호는 무시한다.
2. 작업이 실행 중이면 `os.killpg(<자식 그룹>, SIGTERM)`. `KILL_GRACE` 안에 끝나지 않으면 `SIGKILL`. `install.sh`는 TERM에서 잠금을 놓는다([F06](../link-management/api_spec.md) 4.5절). SIGKILL로 끝났고 잠금 pid가 그 자식이면 서버가 잠금 폴더를 지운다.
3. `install.log`에 `== 서버 종료로 중단 (signal <N>)`을 더하고 `verdict.txt`를 쓰고 `state`를 `failed`로 한다.
4. 남은 `PLAN`은 `settle_plan`으로 되돌리고 기록 파일을 지운다(잠금을 잡을 수 없으면 stderr에 `WARN:`을 쓰고 둔다. 기록 파일도 남으므로 다음 시작이 되돌린다. 5.9절).
5. `server.shutdown()`, 작업 스레드 `join`, 열기 파일 지우기(2.1절), 종료 0.

- 자식은 새 세션(`start_new_session=True`)이라 터미널의 Ctrl-C가 `install.sh`에 바로 가지 않는다. 서버가 2번으로 정리한다.
- 서버가 SIGKILL로 죽으면 미리보기 중이었던 설정 파일도 미리보기 상태로 남는다. 다음 시작이 기록 파일로 되돌린다(5.9절).
- 서버가 SIGKILL로 죽으면 열기 파일이 남는다(0600이라 다른 OS 사용자는 못 읽고, 토큰은 그 서버와 함께 끝났다). 같은 포트로 다시 시작하면 덮어쓴다.
- 자식 출력은 파일로 가므로, 서버가 SIGKILL로 죽어도 `install.sh`는 SIGPIPE 없이 끝까지 돌고 잠금을 놓는다. 이때 `verdict.txt`·`snapshot/`은 남지 않는다(5.6절).

### 5.6 요건 대응표 (S1~S12, L1~L5)

| ID | 막는 설계 | 남는 위험 |
|----|-----------|-----------|
| S1 | 2.1절: `127.0.0.1` 고정 바인드, 주소 옵션 없음 | 없음 |
| S2 | 2.2절 2번: 모든 요청의 `Host` 검사. 정적 파일 제공 삭제(2.4절) | 없음 |
| S3 | 2.2절 3번: `Origin`이 있으면 같은 출처만, `null` 거부 | `Origin`을 보내지 않는 오래된 브라우저의 폼 POST는 S4 토큰이 막는다 |
| S4 | 2.2절 6번: `GET /` 밖의 모든 요청에 `X-Token`(없거나 ASCII가 아니면 403). 토큰은 0600 열기 파일 안 주소의 fragment에만 있고 stdout·명령 인자(`ps`)·화면 HTML·응답 본문·URL의 path·query·로그에 없다(2.1절, N1). 그래서 다른 OS 사용자가 `GET /`를 받거나 `ps`를 봐도 토큰을 얻지 못한다. `OPTIONS` 등 405(2.2절 4번) | 같은 사용자의 프로세스는 열기 파일을 읽어 토큰을 얻는다(위협 모델 밖). fragment가 든 주소는 브라우저 기록·동기화에 남을 수 있다(서버가 끝나면 쓸모없음). SIGKILL로 남은 열기 파일은 다른 포트로 띄우면 지워지지 않는다(0600, 토큰은 이미 끝남). 서버가 끝난 뒤 다른 OS 사용자가 같은 포트를 잡으면 남은 탭·열기 파일이 그 페이지를 연다. 넘어가는 것은 끝난 토큰뿐이다 |
| S5 | 2.2절 7·8번, `selection.check` 허용 목록, `installed_tools`, `TERMINAL_ONLY`. 경로·옵션·프로젝트는 요청으로 받지 않는다(2.1절). 설정 파일·`.bak`이 symlink이면 쓰지 않는다(전역 설정 파일은 링크 끝이 내 소유의 일반 파일일 때만 예외. 5.4절, M2) | 없음 |
| S6 | 5.5절: 신호 처리, 새 세션, `killpg`, 데몬이 아닌 작업 스레드, 잠금 정리 | TERM으로 끊긴 `git clone`이 `works/<repo>`에 덜 받은 폴더를 남기면 다음 실행의 `ensure_clone`이 그대로 쓴다([F05](../repo-install/api_spec.md)). 서버가 SIGKILL로 죽으면 판정·snapshot이 남지 않는다 |
| S7 | 5.3절: L1~L5 | 아래 L 행 |
| S8 | 5.4절: 설치 직전 해시 비교, 설치 뒤 다시 비교해 `needs_check` | 해시 비교와 `install.sh`의 잠금 사이 수 밀리초 동안 바뀐 것은 설치된다. 설치 뒤 비교가 `needs_check`로 알린다. 미리보기 상태(최대 15분)에 터미널에서 `install.sh`를 실행하면 아직 승인하지 않은 미리보기 선택이 설치된다(보안 검토 L1). 받아들이는 이유: 같은 사용자가 직접 한 행동이고, 막으려고 서버가 15분 동안 잠금을 쥐면 그동안 터미널 설치가 모두 막힌다 |
| S9 | 2.2절 6번(조회·상태에 토큰), 토큰 없는 `GET /`에는 현재 체크·툴 감지·프로젝트 이름·오류 원문이 없음(4.3절), 접근 로그 없음, 로그는 `reports/<run>/`(git 제외)에만 | 토큰을 가진 화면에는 로그의 절대 경로가 보인다(같은 사용자). 다른 OS 사용자는 공개 목록(추적 파일과 clone README 발췌)을 볼 수 있다 |
| S10 | 3절 `ENV_KEEP`, 인자 목록 실행, `stdin=DEVNULL` | `SSH_AUTH_SOCK`이 꼭 필요한지는 실제 HOME 첫 실행에서 확인한다 |
| S11 | 2.2절 헤더 `X-Frame-Options: DENY`, `GET /`의 CSP(nonce, `frame-ancestors 'none'`), 정적 파일 없음. 서버 문자열은 `textContent`로만(4.3절, M3) | CSP가 `style-src 'unsafe-inline'`을 허용하므로 스타일 주입은 막지 못한다(스크립트는 막힘) |
| S12 | 4.5·4.6절: `PLAN` 1개, `JOB` 1개 | 작업 로그가 크면 조회마다 전체를 보낸다(수백 KB 수준) |
| L1 | [F06](../link-management/api_spec.md) 4.5절(`install.sh`), [F08](../uninstall/api_spec.md)(`uninstall.sh`) | `bootstrap.sh`도 `install-links`를 쓰지만 L1 대상이 아니라 잠그지 않는다 |
| L2 | F06 4.5절: pid가 살아 있지 않으면 `WARN` 뒤 치움 | 죽은 pid를 다른 프로세스가 다시 쓰면 잠금이 살아 있는 것으로 보인다. 두 프로세스가 동시에 같은 죽은 잠금을 치우면 둘 다 잡을 수 있다(보안 검토 L3). 받아들이는 이유: 죽은 잠금(`kill -9`·전원 끊김)과 두 설치의 동시 시작이 함께 일어나야 해서 드물다. 고칠 때는 `mv`로 옮기는 데 성공한 쪽만 다시 잡게 한다. `mkdir`과 pid 쓰기 사이에 죽으면 pid 없는 잠금이 남고, 사람이 지워야 한다(문구가 안내) |
| L3 | 5.3절: 서버 미리보기·취소·만료가 파일 잠금 안에서, 서버 안은 `BUSY`로 409 | 없음 |
| L4 | [F04](../setup-config/api_spec.md) 2.1절: `apply`가 쓰기 동안 잠금 | 에이전트가 `apply`를 쓰지 않고 손으로 고치면 막지 못한다 |
| L5 | `--dry-run`은 잠그지 않음. 서버 미리보기는 L3 | dry-run이 다른 설치 도중의 `install-links`를 읽을 수 있다. 쓰기가 `mv`로 바뀌므로 깨진 내용은 읽지 않는다 |

### 5.7 두 경로 사이 이어 가기

순서는 [dataflow.md](dataflow.md) 3.1절. 두 경로가 주고받는 것은 두 설정 파일과 `picker-selection.json`뿐이다. 둘 다 `selection.py`가 읽고 쓰므로, 같은 선택이면 두 경로가 만든 설정 파일은 바이트 단위로 같다(AC-P1).

### 5.8 file://로 연 화면

`build-picker.py`가 쓴 `picker.html`은 `server: null`이다. 화면은 AI 툴 체크, 미리보기·설치·취소 버튼, 진행 로그를 그리지 않고 지금처럼 내려받기만 한다(AC-P5). `fetch` 호출도 하지 않고 `location.hash`도 읽지 않는다. 파일로 쓸 때 `render(payload)`는 `nonce`가 없어 `<script>`에 `nonce` 속성을 넣지 않는다. file://에는 CSP 헤더가 없으므로 화면은 지금처럼 돈다. 시작 선택(`current`)은 지금처럼 `build-picker.py`가 설정 파일에서 읽어 넣는다.

### 5.9 강제 종료 뒤 복구 (`pending-plan-<해시>.json`)

서버가 SIGKILL이나 정전으로 죽으면 5.5절의 되돌리기가 돌지 않아 설정 파일이 미리보기 상태로 남는다. 그래서 설정 파일을 쓰기 **전에** 기록 파일을 남기고, 다음 시작이 그것으로 되돌린다.

- **기록 파일**: `$OPENSKILL_HOME/pending-plan-<해시>.json`. `<해시>`는 프로젝트 절대 경로(`S.project`)의 sha256 앞 16자라서 프로젝트마다 하나이고, 서버는 자기 파일만 쓰고 지운다. 권한 0600, 같은 폴더의 임시 파일 + `os.replace`(`selection.replace_with(..., mode=0o600)`).
- **형식**: JSON 객체 `{"pid": <서버 pid>, "project": "<프로젝트 절대 경로>", "files": [{"path": "<설정 파일 경로>", "before": "<쓰기 전 바이트의 base64, 없던 파일은 null>", "written": "<미리보기가 쓰는 내용의 sha256 또는 absent>"}, ...]}`. 쓰지 않는 파일(없던 지역 파일을 만들지 않는 경우)은 되돌릴 것이 없어 `files`에 넣지 않는다.
- **만드는 때**: `/api/plan`이 잠금을 잡은 뒤 `write_setup` 전에 `write_pending`. 같은 프로젝트의 새 미리보기는 옛 것을 먼저 되돌려 지운 뒤 새로 쓴다.
- **지우는 때**: `settle_plan`이 되돌리기와 함께 지운다(취소, 만료, dry-run 실패, 서버 종료, 새 미리보기가 옛 것을 되돌릴 때). `/api/install`은 `install.sh` 프로세스를 띄운 직후 지운다(그 뒤에는 되돌릴 미리보기가 없다).
- **시작 때 복구**(`recover_pending`): `pending-plan-*.json`이 없으면 아무것도 하지 않는다. 있으면 잠금을 한 번 잡고 모든 기록을 본다. 기록 파일과 설정 파일은 먼저 `lstat`으로 일반 파일인지 본다(`selection.check_regular`). FIFO나 symlink는 열지 않아 멈추지 않는다. 안내는 stderr에 쓰고 서버는 계속 뜬다.

  | 조건 | 처리 | stderr 문구 |
  |------|------|-------------|
  | 기록 파일이 일반 파일이 아님(symlink, FIFO 등) | 열지도 지우지도 않는다 | `미리보기 기록이 일반 파일이 아님: 건드리지 않음: <경로>` |
  | 깨진 JSON, 잘못된 항목, 읽을 수 없음 | 아무것도 쓰지 않고 기록을 지운다 | `미리보기 기록이 깨짐: 아무것도 쓰지 않고 지운다: <경로>` |
  | 기록의 pid가 살아 있음(이 프로세스는 제외) | 건드리지 않고 기록을 둔다 | `미리보기 기록의 서버(pid <N>)가 살아 있음: 건드리지 않음: <경로>` |
  | 설치 잠금이 잡혀 있음 | 건드리지 않고 기록을 둔다. 주인이 사라진 뒤 다음 시작이 복구한다 | `미리보기 기록이 있으나 다른 설치가 실행 중 (pid <N>): 건드리지 않음: <경로>` |
  | 기록의 파일 경로가 이 서버의 두 설정 파일(전역, 이 프로젝트)이 아님 | 그 경로에는 쓰지 않는다. 이름이 `manifest-setup.local.md`인 절대 경로(다른 프로젝트의 지역 파일)는 그 항목만 남긴 기록으로 다시 써 두어, 그 프로젝트에서 서버를 켤 때 되돌린다. 남은 항목이 없으면 기록을 지운다. 그 밖의 경로는 버린다 | `다른 프로젝트 기록의 파일은 건드리지 않음: <파일> (그 프로젝트에서 서버를 켜면 되돌린다. 원래 내용은 <파일>.bak)`, 버리면 `기록의 알 수 없는 경로는 쓰지 않음: <경로>` |
  | 그 밖 | `restore_plan`으로 이 서버의 두 파일을 되돌리고, 처리한 기록을 지우거나 남의 항목만 남겨 다시 쓰고, 잠금을 놓는다 | `이전 서버가 남긴 미리보기: 되돌렸다 (<파일>), 그 뒤 바뀐 파일은 건드리지 않음 (<파일>)`. 되돌릴 것이 없으면 `... 되돌릴 내용이 없었다` |

- **되돌리는 규칙**은 5.4절 `restore_plan`과 같다(두 벌 없음). 파일이 일반 파일이 아니면 열지 않고 건드리지 않는다. 현재 해시가 `written`이면 되돌리고, `before`와 같으면 쓰기 전에 죽은 것이라 그대로 두며, 그 밖이면(사용자가 그 뒤 고침) 건드리지 않는다. 복구 뒤 `.bak`은 다음 미리보기 뒤에도 원본이다.
- **여러 기록이 같은 파일을 담을 때**: 서버 둘이 전역 파일을 차례로 미리보기하면 뒤 기록의 `before`가 앞 기록의 `written`이다. 해시 검사가 맞는 기록부터 되돌리므로 순서와 상관없이 원본으로 간다. 기록 하나를 훑어 바뀐 것이 있으면 바뀐 것이 없을 때까지(최대 기록 수 + 1번) 다시 훑는다. 끝까지 안 맞는 파일은 사용자가 고친 것으로 보고 건드리지 않는다.
- **고아 dry-run**: 서버가 SIGKILL로 죽어도 자식 `install.sh --dry-run`은 새 세션(`start_new_session`)이라 계속 돌다가 스스로 끝난다. dry-run은 파일을 쓰지 않고 잠금도 잡지 않아 복구와 부딪치지 않는다. 재시작은 이 고아를 건드리지 않는다.
- **한계**:
  - 죽은 서버의 pid를 다른 프로세스가 쓰면 그 프로세스가 끝날 때까지 복구하지 않는다.
  - 다른 프로젝트의 지역 파일은 그 프로젝트에서 서버를 켜야 되돌아온다(전역 파일은 어느 프로젝트에서 켜도 된다).
  - 시험: `tests/web_install_test.sh`가 dry-run 중 `kill -9` 뒤 재시작(원래 바이트로 복구), 그 사이 사용자 수정(수정한 파일은 그대로), 파일 하나만 쓰고 죽음, 깨진·symlink·FIFO·다른 경로 기록, 살아 있는 pid·잠금(건드리지 않음), 프로젝트 A가 죽고 B에서 시작(전역만 복구, A의 지역 파일과 기록은 남고 A에서 시작하면 복구), 서버 둘이 차례로 미리보기하고 둘 다 죽음(두 순서 모두 원본), 설정 파일이 FIFO여도 5초 안에 뜸을 확인한다.

## 6. 출력 문구와 종료 코드

| 문구 | 스트림 | 때 | 종료 |
|------|--------|----|------|
| `http://127.0.0.1:<port>/ (project: <이름>) open: <열기 파일>` | stdout | 시작 | 계속 |
| `ERROR: project directory does not exist: <폴더>` | stderr | 시작 검사 | 1 |
| `ERROR: 저장소 폴더에는 설치하지 않는다: 프로젝트 폴더에서 실행한다` | stderr | 시작 검사 | 1 |
| `ERROR: 포트를 열 수 없음: <port> (<OS 오류>)` | stderr | 시작 검사 | 1 |
| `ERROR: 열기 파일을 쓸 수 없음: <경로> (<OS 오류>)` | stderr | 시작 검사 4번 | 1 |
| `미리보기 기록이 깨짐: 아무것도 쓰지 않고 지운다: <경로>` | stderr | 시작 복구(5.9절) | 계속 |
| `미리보기 기록의 서버(pid <N>)가 살아 있음: 건드리지 않음: <경로>` | stderr | 시작 복구 | 계속 |
| `미리보기 기록이 있으나 다른 설치가 실행 중 (pid <N>): 건드리지 않음: <경로>` | stderr | 시작 복구 | 계속 |
| `다른 프로젝트 기록의 파일은 건드리지 않음: <파일> (원래 내용은 <파일>.bak)` | stderr | 시작 복구 | 계속 |
| `이전 서버가 남긴 미리보기: 되돌렸다 (<파일>), 그 뒤 바뀐 파일은 건드리지 않음 (<파일>)` 또는 `... 되돌릴 내용이 없었다` | stderr | 시작 복구 | 계속 |
| `stopping (signal <N>)` | stderr | 5.5절 1번 | |
| `WARN: 미리보기를 되돌리지 못함: <이유>` | stderr | 5.5절 4번 | |
| `stopped` | stderr | 5.5절 5번 | 0 |

HTTP 응답 코드는 2.2·2.3절. 잠금 문구는 [F06](../link-management/api_spec.md) 6절.

## 7. 다른 feature와의 경계

| 계약 | 종류 | 방향 | 원본 문서 |
|------|------|------|-----------|
| `build_payload`, `render`, payload, `picker-selection.json` | 함수·파일 | F09가 F03 함수를 부름(파일 경로로 불러온다. 5.1절 참고). `server`(참/`null`)·`claudeOnly`·`tools`는 F09가 값을 정함. `render`의 `nonce` 인자 | [F03 api_spec](../picker/api_spec.md) 4.2·4.3·5.1절 |
| `check`, `write_setup`, `status_for`, `tools_of`, `installed_tools`, `plugin_repos`, `project_dir`, `verdict`, 잠금 함수 | 함수 | F09가 F04 함수를 부름 | [F04 api_spec](../setup-config/api_spec.md) 2.1·4.4·5.1절 |
| `install.sh`(`--project`, `--dry-run`) | 명령 | F09가 실행 | [F05 api_spec](../repo-install/api_spec.md) 2절 |
| `$OPENSKILL_HOME/lock/` | 파일 | F06이 형식을 정함. F04·F08·F09가 씀 | [F06 api_spec](../link-management/api_spec.md) 4.5절 |
| `snapshot.sh`, 실행 폴더 | 명령·폴더 | F09가 실행하고 씀 | [F07 api_spec](../snapshot-report/api_spec.md) 4.4절 |
| 터미널 경로의 승인 지점 | 절차 | 에이전트 | [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" |

`build-picker.py`와 `selection.py`는 같은 `scripts/` 폴더에 있지만 `python3 -I`로 실행하면 스크립트 폴더가 `sys.path`에 없다. 그래서 두 스크립트는 `importlib.util.spec_from_file_location`으로 자기 폴더의 파일을 불러온다. 이름에 하이픈이 있는 `build-picker.py`도 같은 방법으로 불러온다.

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 지금 남은 불일치는 없다. N1(`serve-picker.py`가 AGENTS.md·README.md에 없고, 옛 정적 서버의 엔드포인트를 쓰는 쪽이 없으며 Host 검사가 없던 것)은 이 feature를 구현하고 AGENTS.md·README.md에 적어 풀렸다. 풀린 항목은 feature_set.md의 표에만 남긴다.

## 9. 확인 방법

문서 확인:

```sh
# 요건·수용 기준 ID가 설계 문서에 모두 있는지: 출력이 없으면 통과
for id in S1 S2 S3 S4 S5 S6 S7 S8 S9 S10 S11 S12 L1 L2 L3 L4 L5 \
          AC1 AC2 AC3 AC4 AC5 AC6 AC-P1 AC-P2 AC-P3 AC-P4 AC-P5 AC-P6 AC-L1 AC-L2 AC-L3 AC-L4 AC-L5 \
          AC9 AC10 AC11 AC12 AC13 AC14 AC15 AC16 AC17 AC18 AC19 AC20 AC21; do
  grep -qw -- "$id" docs/design/web-install/*.md || echo "MISSING $id"; done
# N1 해결 근거: 둘 다 결과가 있어야 한다
grep -n 'serve-picker' AGENTS.md README.md | head -3
```

수용 기준(요건 문서 10절)과 시험. 모든 시험은 임시 `HOME`·`OPENSKILL_HOME`·`OPENSKILL_STORE`에서 돈다. 툴 감지는 임시 `PATH`의 가짜 `codex` 실행 파일로 맞추고, clone은 `OPENSKILL_STORE`에 미리 만든 가짜 clone을 써서 네트워크 없이 돈다. "자동"은 `tests/*_test.sh`가 `PASS ...`를 내는 것, "수동"은 verifier가 명령을 돌려 눈으로 보는 것이다.

| 수용 기준 | 확인 | 시험 파일 |
|-----------|------|----------------------|
| AC1 설치 완료, SKILL.md 생김 | 자동 | `tests/web_install_test.sh` |
| AC2 미리보기 `log`·`changes` | 자동(응답 필드) + 수동(화면 스크린샷, `click.mjs`) | `tests/web_install_test.sh` |
| AC3 취소·dry-run 실패 뒤 두 파일 원래대로, `.bak` 있음 | 자동 | `tests/web_install_test.sh` |
| AC4 `linked 0`이면 `needs_check`, `verdict`가 같은 줄 | 자동 | `tests/web_install_test.sh`, `tests/selection_test.sh` |
| AC5 `logs/install.log`, `snapshot/summary.txt` | 자동 | `tests/web_install_test.sh` |
| AC6 미리보기 뒤 파일 바뀜 → 409 | 자동 | `tests/web_install_test.sh` |
| AC-P1 두 경로 설정 파일 동일 | 자동 | `tests/web_install_test.sh`(같은 JSON으로 `apply`와 서버 `plan`) |
| AC-P2 두 경로 링크 기록 동일 | 자동 | `tests/web_install_test.sh` |
| AC-P3 서버 화면 내려받기 → `check` 통과, `tools` 있음 | 수동(`click.mjs` 내려받기) + 자동(같은 모양 JSON으로 `check`) | `tests/selection_test.sh` |
| AC-P4 화면 시작 선택 = 파일 체크 | 자동(`GET /api/state`의 `current`와 `status_for` 비교) | `tests/web_install_test.sh` |
| AC-P5 file:// 화면에 설치 버튼 없음, 내려받기 동작 | 수동(헤드리스 Chrome `--dump-dom`, `click.mjs`) + 자동(데이터의 `server: null`) | `tests/picker_build_test.sh` |
| AC-P6 서버 끊김 표시 | 수동(`click.mjs`) | |
| AC-L1 잠금 중 두 번째 `install.sh` 거부 | 자동 | `tests/lock_test.sh` |
| AC-L2 잠금 중 `/api/plan` 409, `apply` 종료 ≠ 0 | 자동 | `tests/lock_test.sh`, `tests/web_install_test.sh` |
| AC-L3 `kill -9` 뒤 `WARN`과 정상 진행 | 자동(죽은 pid로 잠금을 만든다) | `tests/lock_test.sh` |
| AC-L4 잠금 중 `--dry-run` 종료 0 | 자동 | `tests/lock_test.sh` |
| AC-L5 `uninstall.sh --dry-run`은 잠금 무관, 실제 실행은 거부 | 자동 | `tests/lock_test.sh` |
| AC9 Host 거부 403 | 자동 | `tests/web_install_test.sh` |
| AC10 Origin 거부 403 | 자동 | 같음 |
| AC11 토큰 없음·틀림·비ASCII 403(500 아님), `OPTIONS` 2xx 아님 | 자동 | 같음 |
| AC12 잘못된 선택·툴·1MB 초과 400/413, plan 없는 install 400 | 자동 | 같음 |
| AC13 설치 중 미리보기·설치 409 | 자동 | 같음 |
| AC14 설치 중 `kill -INT` 뒤 자식·잠금·포트 없음, 로그에 결과 줄 | 자동 | 같음 |
| AC15 `/AGENTS.md`, `/works/`, `/openskill-manifest` 404 | 자동 | 같음 |
| AC16 화면에 실제 HOME 경로 없음, `picker.html` 안 바뀜. 토큰 없는 `GET /` 본문에 토큰(열기 파일에서 읽은 값)·체크가 없음(`hairline=전역`으로 둔 설정에서 `id="data"`의 `current`가 모두 `미설치`) | 자동 | 같음 |
| AC17 저장소 자신을 `--project`로 주면 종료 ≠ 0 | 자동 | 같음 |
| AC18 `[ x]`·`[x ]`·`[X]` 세 해석 같음 | 자동 | `tests/selection_test.sh` |
| AC19 실제 내려받기 형식으로 `check` 0, 항목 하나 빼면 ≠ 0 | 자동 | `tests/selection_test.sh` |
| AC20 기존 시험과 dry-run | 자동 | `tests/stale_links_test.sh` 등 기존 시험 |
| AC21 바뀐 파일 목록 | 수동(`git status --short`) | |

보안 검토 반영분의 시험(요건 문서에 없는 추가 시험):

| 대상 | 확인 | 시험 파일 |
|------|------|----------------------|
| M1 토큰 없는 `GET /`에 토큰·체크 없음, `GET /api/state`는 토큰 없으면 403 | 자동 | `tests/web_install_test.sh` |
| M1 시작 줄의 `open:` 파일 안 `#t=` 토큰으로 `/api/state`가 200 | 자동(시험은 열기 파일에서 토큰을 읽는다. 요건 시험의 `const T=` 추출은 쓰지 않는다) | 같음 |
| N1 시작 줄과 stdout·stderr 전체에 `#t=`·토큰이 없음, 서버 실행 중 `ps -axo args`에 `#t=`가 없음(시험이 `open` 대신 열기 파일을 읽어도 서버 자신의 인자를 확인) | 자동 | 같음 |
| N1 열기 파일 권한이 0600(`stat -f %Lp`, Linux `stat -c %a`), 미리 둔 symlink `open-<port>.html`을 따라가지 않고 링크 대상 파일이 그대로, 같은 포트의 옛 파일을 덮어씀 | 자동 | 같음 |
| N1 SIGTERM·SIGINT로 끝난 뒤 열기 파일이 없음 | 자동 | 같음 |
| SF1 전역·지역 설정 파일이 같은 파일이면(링크 끝이 프로젝트 안, `OPENSKILL_HOME`이 프로젝트) state·plan 400, 파일 내용 불변·`.bak`·새 파일 없음, 응답에 경로 없음. 한쪽이나 둘 다 없으면 200 | 자동 | `tests/web_install_test.sh` |
| M2 `.bak` 또는 설정 파일이 symlink이면 `apply` 종료 1·서버 400 `bad_setup_file`, 대상 파일이 안 바뀜. 예외: 전역 설정 파일이 내 소유의 일반 파일로 가는 symlink이면 링크·끝 파일 권한을 두고 내용만 바뀌고(미리보기→취소·설치, `kill -9` 뒤 복구, 링크 끝 폴더에 남는 파일 없음), 링크 끝이 없거나 폴더·FIFO·남의 파일이면 거부 | 자동 | `tests/selection_test.sh`, `tests/web_install_test.sh` |
| M3 가짜 clone의 폴더 이름 `<b>x</b>`가 로그·판정 줄에 나와도 화면 DOM에 `b` 요소가 생기지 않음, CSP 위반 0건 | 수동(`click.mjs`로 미리보기·설치 뒤 문서 전체 `document.querySelectorAll("b").length` = 0, `securitypolicyviolation` 이벤트 0건) | |
| M3 `GET /` 응답에 CSP 헤더와 `<script nonce=…>`의 값이 같음, 요청마다 다름 | 자동 | `tests/web_install_test.sh` |
| L2 `X-Token: 한글`(비ASCII)·빈 값 → 403(500 아님) | 자동 | 같음 |
| L4 `esc`가 `"`·`'`를 바꿈 | 자동(node가 있으면 템플릿의 `esc`를 떼어 돌림) | `tests/picker_build_test.sh` |
