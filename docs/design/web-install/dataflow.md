# F09 웹 설치 — dataflow

> 상태: **리뷰**. 아래 흐름은 구현된 `scripts/serve-picker.py`를 기준으로 쓴 것이다. 옛 정적 서버는 없어졌다([api_spec](api_spec.md) 2.4절).

## 1. 개요

- **범위**: 프로젝트 폴더에서 `serve-picker.py`를 시작해, 화면에서 고르고, 미리보기하고, 확인해 설치하고, 결과를 보고 서버를 끝내기까지. 두 경로(웹·터미널) 사이를 오가는 길도 이 문서가 적는다(3.1절).
- **시작**: 사용자나 에이전트가 프로젝트 폴더에서 `python3 <저장소>/scripts/serve-picker.py`를 실행한다. **끝**: 작업 결과(성공 / 확인 필요 / 실패)가 화면에 나오고 실행 폴더가 남는다. 또는 서버가 신호로 끝난다.
- 앞 흐름: 화면 데이터는 [F03 dataflow](../picker/dataflow.md), 선택 검증과 설정 파일 쓰기는 [F04 dataflow](../setup-config/dataflow.md). 뒤 흐름: `install.sh`가 하는 일은 [F05 dataflow](../repo-install/dataflow.md)·[F06 dataflow](../link-management/dataflow.md), snapshot은 [F07 dataflow](../snapshot-report/dataflow.md).
- 계약(옵션, 요청 형식, 오류 코드, 문구)은 [api_spec.md](api_spec.md)에 있다. 이 문서는 순서와 분기만 적는다.

## 2. 흐름도

```mermaid
flowchart TD
  A["프로젝트 폴더에서 serve-picker.py 시작"] --> B{"시작 검사<br/>폴더 있음, 저장소 아님, 포트 열림"}
  B -->|실패| X1["ERROR 한 줄, 종료 1"]
  B -->|통과| OF["열기 파일 open-port.html 씀(0600)<br/>stdout 시작 줄: 토큰 없는 주소 + 열기 파일 경로"]
  OF -->|"open 열기 파일 → #t=토큰 주소로 이동"| C["GET /: 공개 목록만, CSP nonce<br/>토큰·체크 없음"]
  C --> T{"#t= 또는 sessionStorage에 토큰?"}
  T -->|없음·낡음| T1["열기 파일을 다시 열라는 안내<br/>서버 기능·내려받기 꺼짐"]
  T -->|있음| ST["GET /api/state (X-Token)<br/>지금 설정 파일의 체크가 시작 선택"]
  ST --> D["사용자: AI 툴, 항목 선택"]
  D -->|내려받기| DL["picker-selection.json (tools 포함)<br/>= 터미널 경로로 이어 감"]
  D --> E["POST /api/plan"]
  E --> V{"check, 툴 설치됨,<br/>TERMINAL_ONLY 없음"}
  V -->|아니오| V1["400, message 표시"] --> D
  V -->|예| L{"BUSY, 파일 잠금 잡힘?"}
  L -->|아니오| X3["409 busy"] --> D
  L -->|예| P0["이전 미리보기 있으면 되돌림"]
  P0 --> P1["write_setup: .bak 백업 뒤 두 파일 쓰기"]
  P1 --> P2["install.sh --dry-run"]
  P2 -->|exit != 0 또는 시간 초과| P3["되돌림, 잠금 해제<br/>plan null, log, restored true"] --> D
  P2 -->|exit 0| G["잠금 해제, 200: plan, changes, log<br/>15분 타이머"]
  G -->|취소| H["/api/cancel: 잠금 안에서 되돌림"] --> D
  G -->|15분 지남| H2["expire: 되돌림"] --> D
  G -->|이대로 설치| I{"plan id 맞음, 해시가 미리보기 때와 같음?"}
  I -->|plan 없음| I1["400 no_plan"] --> D
  I -->|해시 다름| I2["409 setup_changed, plan 버림"] --> D
  I -->|같음| J["실행 폴더 만들기, plan 버림<br/>install.sh 시작, 202 job"]
  J --> J1{"install.sh가 잠금 잡음?"}
  J1 -->|아니오| J2["다른 설치가 실행 중, exit 1"] --> R
  J1 -->|예| K["설치, logs/install.log에 직접 씀<br/>화면은 1초마다 /api/job"]
  K --> K1["verdict, snapshot.sh, 설정 사본, 해시 다시 비교"]
  K1 --> R["state: succeeded / needs_check / failed"]
  S["SIGINT, SIGTERM, SIGHUP"] -.-> S1["새 요청 503, 작업 그룹 TERM 뒤 KILL<br/>남은 미리보기 되돌림, 종료 0"]
```

## 3. 단계별 입력·처리·출력

| 단계 | 입력 | 처리 (함수) | 출력 |
|------|------|-------------|------|
| 1. 시작 | `--port`, `--project`, `HOME`, `OPENSKILL_HOME`, `OPENSKILL_STORE`, 남은 `pending-plan-<해시>.json` | `main`, `selection.project_dir`, `recover_pending`(이전 서버가 강제로 죽어 남긴 미리보기 되돌리기. [api_spec](api_spec.md) 5.9절) | 열기 파일(0600, 토큰 주소), stdout 시작 줄(토큰 없음, 열기 파일 경로). 실패면 stderr 한 줄과 종료 1 |
| 2. 화면 | 샘플, 용도별 문서, clone README(설정 파일은 읽지 않음) | `page` → `build_payload(None, None, claude_selected=True)`, `render(payload, nonce)` | HTML(CSP 헤더). 데이터에 `server: true`. 토큰·체크·툴 감지·프로젝트 이름 없음 |
| 2a. 상태 | 주소의 `#t=` 또는 `sessionStorage`의 토큰, 두 설정 파일 | `api_state`: `selection.status_for`, `installed_tools`, `tools_of` | `{project, tools, selectedTools, current, job}`. 토큰이 없으면 부르지 않는다 |
| 3. 고르기 | 사용자 클릭 | 화면 JavaScript. Claude를 끄면 `claudeOnly` 항목 잠금 | 화면 상태. 내려받기를 누르면 `picker-selection.json` |
| 4. 검증 | 요청 본문 | `selection.check`, `installed_tools`, `TERMINAL_ONLY` | 통과 또는 400 |
| 5. 미리보기 | 검증된 선택, 툴 | `api_plan`: `busy` → 잠금 → 이전 미리보기 되돌림(`settle_plan`) → `write_pending`(이 프로젝트의 기록 파일) → `selection.write_setup` → `install.sh --dry-run` → 잠금 해제 | 두 설정 파일(+`.bak`), `PLAN`, `pending-plan-<해시>.json`, 응답(`plan`, `changes`, `log`) |
| 6. 확인 | 화면의 바뀌는 항목 표와 로그 | 사용자. **이대로 설치** 또는 **취소** | 승인(6절) |
| 7. 설치 시작 | `plan` id | `api_install`: id·해시 확인 → `next_run_dir` → `logs/dry-run.log` → `Popen(install.sh)` → `clear_pending` | 202 `job`, 실행 폴더 |
| 8. 설치 | 두 설정 파일 | `install.sh`(잠금을 스스로 잡음) | `logs/install.log`, 링크, `install-links` |
| 9. 판정 | `install.log`, 종료 코드, 해시 | `run_job`: `selection.verdict` → `snapshot.sh` → 설정 사본 → 해시 비교 | `logs/verdict.txt`, `snapshot/`, 사본 두 개, `JOB.state` |
| 10. 결과 보기 | `/api/job` | 화면 폴링(`POLL_MS`). 브라우저를 닫아도 작업은 계속되고, 다시 열면 `/api/state`의 `job`으로 이어 본다(새 탭이면 열기 파일로 연다) | 로그, 상태, 판정 줄, `run` 경로 |
| 11. 종료 | 신호 | `stop` | 503, 자식 정리, 미리보기 되돌림, 종료 0 |

### 3.1 두 경로 사이 이어 가기

두 경로가 주고받는 것은 두 설정 파일과 `picker-selection.json`뿐이다.

| 시작 | 이어 가기 | 방법 |
|------|-----------|------|
| 웹에서 고름 | 터미널에서 설치 | 화면의 내려받기 → 채팅의 `/openskill-install`이 그 파일로 선택 확인 단계부터 진행한다. JSON의 `tools`는 AI 툴 `유지`/`바꾸기` 질문의 기본값으로만 쓴다. 웹 미리보기를 걸어 둔 채 닫지 않는다(취소·만료·서버 종료 때 되돌려진다) |
| 웹에서 설치함 | 터미널에서 보고서 | 채팅이 같은 실행 폴더(`reports/<run>/`)에 로드 테스트와 `install-report.md`를 이어 쓴다. `logs/install.log`·`snapshot/`은 이미 있다 |
| 웹 결과가 STALE | 터미널에서 정리 | 채팅 경로가 STALE 목록을 보이고 승인 뒤 `install.sh --prune`을 실행한다 |
| 웹에서 도구 `설치`를 체크함 | 터미널에서 도구 설치 | 체크는 전역 파일에 남는다. 채팅 경로가 설치 방식 질문부터 진행한다 |
| 터미널에서 설정 파일을 만듦 | 웹에서 설치 | 서버 화면이 `/api/state`로 두 설정 파일의 체크를 받아 시작 선택으로 보여 준다(AC-P4). 그대로 미리보기 → 설치 |
| file://로 연 화면 | 어느 쪽이든 | 내려받기만 된다. 터미널 경로로 간다 |

같은 선택이면 웹의 `plan`과 터미널의 `selection.py apply`가 바이트 단위로 같은 설정 파일을 쓴다(AC-P1). 그 뒤 `install.sh` 결과의 링크 기록도 같다(AC-P2).

## 4. 읽고 쓰는 파일

| 파일 | R/W/D | 단계 | 형식 원본 |
|------|-------|------|-----------|
| `manifest-setup.md`, `manifest-by-purpose.md`, clone README | R | 2, 4 | [F02](../manifest-catalog/api_spec.md), [F03](../picker/api_spec.md) |
| `$OPENSKILL_HOME/manifest-setup.local.md`, `<프로젝트>/manifest-setup.local.md` | R | 2, 5, 7, 9 | [F04](../setup-config/api_spec.md) 4.1절 |
| 같은 두 파일 | W(되돌리기는 W 또는 D) | 5, 취소·만료·종료 | [F04](../setup-config/api_spec.md) 4.4절 |
| `<파일>.bak` | W | 5 | [F04](../setup-config/api_spec.md) 4.4절 |
| `$OPENSKILL_HOME/open-<port>.html` | W, D | 1, 11 | [api_spec](api_spec.md) 2.1절 |
| `$OPENSKILL_HOME/pending-plan-<해시>.json` | W(5), D(7, 취소·만료·실패·종료, 1의 복구) | 1, 5, 7, 11 | [api_spec](api_spec.md) 5.9절 |
| `$OPENSKILL_HOME/lock/` | W, D | 5, 취소·만료, 8(`install.sh`), 11 | [F06](../link-management/api_spec.md) 4.5절 |
| `reports/<run>/logs/dry-run.log`, `install.log`, `verdict.txt` | W | 7, 8, 9 | [api_spec](api_spec.md) 4.2절 |
| `reports/<run>/snapshot/` | W | 9 | [F07](../snapshot-report/api_spec.md) 4.1절 |
| `reports/<run>/manifest-setup.global.md`, `manifest-setup.project.md` | W | 9 | [api_spec](api_spec.md) 4.2절 |
| 툴 디렉토리의 링크, `install-links`, clone | W(`install.sh`) | 8 | [F05](../repo-install/api_spec.md), [F06](../link-management/api_spec.md) |
| `picker.html` | 쓰지 않음 | | 화면은 메모리에서 만든다 |

## 5. 실패 경로

| 조건 | 응답·문구 | 결과 |
|------|-----------|------|
| 프로젝트 폴더가 없음 / 저장소 자신 / 포트 사용 중 / 열기 파일을 쓸 수 없음 | `ERROR:` 한 줄 | 종료 1. 서버를 띄우지 않는다(AC17) |
| 화면 생성 실패(용도별 문서에 없는 항목 등) | 500 `page_failed`(고정 문구, 원문은 서버 stderr) | 서버는 계속. 오류를 고친 뒤 다시 연다 |
| 상태 생성 실패(설정 파일의 체크 충돌 등) | 500 `state_failed`(원문) | 서버는 계속. 오류를 고친 뒤 새로 고친다 |
| 설정 파일·`.bak`이 symlink이거나 일반 파일이 아님(전역 설정 파일이 내 소유의 일반 파일로 가는 symlink인 경우는 제외) | 400 `bad_setup_file` | 아무것도 쓰지 않는다. 그 파일을 사용자가 정리한다 |
| 화면에 토큰이 없음(새 탭, 탭 닫음) 또는 낡음(서버를 다시 띄움, 403) | 서버에 요청하지 않음 | 열기 파일을 다시 연다 |
| Host·Origin·토큰이 틀림, 토큰이 없거나 ASCII가 아님 | 403 | 아무것도 바꾸지 않는다(AC9~AC11) |
| 정적 파일·옛 엔드포인트 요청 | 404 | 아무것도 내지 않는다(AC15) |
| `OPTIONS` 등, 또는 경로에 안 맞는 메서드(예: `GET /api/plan`) | 405 | (AC11) |
| 본문 1 MiB 초과 / JSON 아님 / 선택 오류 / 설치 안 된 툴 | 413 / 400 | 파일을 쓰지 않는다(AC12) |
| `gstack`·`spec-kit`·`graphify`가 `미설치`가 아님(파일에 이미 체크된 경우 포함) | 400 `terminal_only` | 파일을 쓰지 않는다. 화면은 내려받기를 안내한다 |
| 다른 설치·초기화·`apply`가 잠금을 가짐, 또는 서버 안 요청이 진행 중 | 409 `busy` | 파일을 쓰지 않는다(AC-L2, AC13) |
| dry-run 종료 코드 ≠ 0 또는 시간 초과 | 200, `plan: null`, `restored: true` | 두 파일을 미리보기 전으로 되돌린다(AC3) |
| 취소 / 15분 지남 | 200 `restored` | 되돌린다. 그 사이 파일이 바뀌었으면 되돌리지 않고 알린다 |
| 만료·이미 쓴 plan으로 설치 | 400 `no_plan` | 다시 미리보기 |
| 미리보기 뒤 설정 파일이 바뀜 | 409 `setup_changed` | 설치하지 않는다. 되돌리지도 않는다(AC6) |
| 설치 직전에 터미널이 잠금을 잡음 | `ERROR: 다른 설치가 실행 중 (pid <N>)`이 `install.log`에 | `failed`. 설정 파일은 승인한 선택 그대로 남는다 |
| 설치 종료 0이지만 `linked 0`, `CONFLICT`, `STALE`, `Broken links` ≥ 1 | `verdict`의 `stop` 줄 | `needs_check`(AC4) |
| 설치 종료 코드 ≠ 0 | `install.log` 원문 | `failed` |
| `snapshot.sh` 실패·시간 초과 | `snapshot.sh 실패 (exit <N>)` | `needs_check` |
| 설치 중 설정 파일이 바뀜 | `설정 파일이 설치 중에 바뀜` | `needs_check` |
| 브라우저를 닫음 | 없음 | 설치는 계속된다. 열기 파일로 다시 열면 같은 작업을 본다 |
| 서버가 죽어 화면 요청이 실패함 | 화면에 "서버 연결 끊김" | 내려받기는 그대로 동작한다(AC-P6) |
| 작업 조회(`/api/job`)가 5xx를 받음 | 화면은 멈추지 않고 계속 확인 | 403·404일 때만 멈춘다 |
| 설치 중 SIGINT·SIGTERM·SIGHUP | `== 서버 종료로 중단 (signal <N>)` | 자식 그룹 TERM, 10초 뒤 KILL, `failed`, 잠금·포트·자식이 남지 않는다(AC14) |
| 전역·지역 설정 파일이 같은 파일(프로젝트 폴더가 곧 `OPENSKILL_HOME`이거나 링크 끝이 프로젝트 안) | 400 `bad_setup_file`, 화면에 "다른 프로젝트 폴더에서 서버를 띄운다" 안내 | 아무것도 쓰지 않는다. 다른 프로젝트 폴더에서 서버를 다시 띄운다 |
| 미리보기 중 서버가 SIGKILL로 죽음 | 다음 시작의 `recover_pending`이 stderr에 한 줄(`이전 서버가 남긴 미리보기: 되돌렸다 (...)`) | 설정 파일이 미리보기 전으로 돌아간다. 기록이 깨졌거나 symlink이면 지우기만 하고(전역 설정 파일이 symlink여도 링크는 두고 링크 끝 파일만 되돌린다), 주인 pid·잠금이 살아 있으면 건드리지 않는다. 다른 프로젝트의 프로젝트 파일은 되돌리지 않는다([api_spec](api_spec.md) 5.9절). 서버 둘이 동시에 미리보기하면 뒤의 기록만 남는다 |
| 서버가 SIGKILL로 죽음(설치 중) | 없음 | `install.sh`는 끝까지 돌고 잠금을 놓는다. 판정·snapshot은 남지 않으므로 터미널에서 `selection.py verdict <run>/logs/install.log`와 `snapshot.sh`를 실행한다 |

## 6. 사용자 승인 지점

- **웹 경로의 승인은 한 번이다.** 미리보기 결과(바뀌는 항목 표와 dry-run 로그)를 본 뒤 **이대로 설치** 버튼을 누르는 것이 터미널 경로의 ① 선택 확인, ② 기존 설정 파일 처리, ③ dry-run 뒤 설치를 대신한다. 설정 파일 처리 방식은 늘 "샘플에서 새로 만들고 `.bak` 백업"이다([F04](../setup-config/api_spec.md) 4.4절).
- 미리보기 요청 자체는 승인이 아니다. 설정 파일을 쓰지만, 설치하지 않으면 취소·만료·서버 종료 때 되돌린다.
- 웹 경로에 없는 승인 지점: ④ 도구 설치, `--prune`, ⑤ 초기화, ⑥ 토큰을 쓰는 실행 테스트, `--update-clones`. 이 승인은 터미널 경로에만 있다(3.1절).
- 전역 설정(AI 툴, 전역 스킬, 도구)은 모든 프로젝트에 영향을 준다. 화면이 경고를 보이지만 따로 승인을 받지는 않는다. 바뀌는 항목 표에 나오므로 **이대로 설치**가 그 승인이다.
- 서버 없이 연 화면(file://)은 설정 파일을 쓰지 않고 설치하지 않는다. 그때는 터미널 경로의 승인 지점을 그대로 따른다([AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차").
