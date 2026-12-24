# F03 선택 화면 — dataflow

## 1. 개요

- **범위**: 에이전트가 `build-picker.py`로 `picker.html`을 만들고 브라우저로 연 뒤, 사용자가 고른 선택이 `picker-selection.json`으로 내려와 에이전트가 읽기까지.
- **시작**: 에이전트가 설치 요청의 2단계에서 `scripts/build-picker.py`를 실행한다. **끝**: 에이전트가 `picker-selection.json`을 읽는 것(그 뒤 설정 파일에 옮기는 일은 F04).
- 앞 흐름: 목록 문서 갱신은 [F02 dataflow](../manifest-catalog/dataflow.md). 뒤 흐름: 설정 파일 쓰기와 `install.sh` 해석은 [F04 dataflow](../setup-config/dataflow.md).
- `serve-picker.py`는 이 흐름에 들어 있지 않다. 현재 화면이 서버를 부르지 않는다([api_spec](api_spec.md) 8절 N1).
- 계약(옵션, 형식, 문구)은 [api_spec.md](api_spec.md)에 있다. 이 문서는 순서와 분기만 적는다.

## 2. 흐름도

```mermaid
flowchart TD
  A["에이전트: build-picker.py 실행"] --> B["manifest-setup.md, manifest-by-purpose.md 읽기"]
  B --> C["전역·지역 설정 파일 읽기<br/>checks_of, claude_selected"]
  C --> C1{"미설치와 다른 값이<br/>함께 체크된 항목?"}
  C1 -->|있음| C2["항목 이름 출력, 종료 1<br/>picker.html 쓰지 않음"]
  C1 -->|없음| D["항목마다 status_for, allowed<br/>허용 밖 시작 값은 미설치"]
  D --> E{"용도별 문서에<br/>모든 항목이 있음?"}
  E -->|아니오| E1["purpose에 없는 항목, 종료 1<br/>picker.html 쓰지 않음"]
  E -->|예| G["render: picker.html 쓰기<br/>wrote N items 출력"]
  G --> H["에이전트: open picker.html<br/>file:// 로 열기"]
  H --> I["boot: 내장 items 의 current 로<br/>목록 그리기"]
  I --> J["사용자: 박스로 범위 선택"]
  J --> K["이 선택으로 설치 버튼"]
  K --> L["Blob 다운로드<br/>picker-selection.json"]
  L --> M{"에이전트: 다운로드 폴더와<br/>프로젝트의 같은 이름 파일 중 새것"}
  M -->|없음| M1["멈춤: 다시 내려받으라고 안내"]
  M -->|있음| N["selections 의 choice 만 선택으로 사용"]
  N --> O{"이름, 개수, 허용 값이 샘플과 같음?"}
  O -->|아니오| O1["멈춤: 원문을 보여 줌"]
  O -->|예| P["3단계 선택 확인 (F04로 이어짐)"]
```

## 3. 단계별 입력·처리·출력

| 단계 | 입력 | 처리 (함수) | 출력 |
|------|------|-------------|------|
| 1. 생성 시작 | `OPENSKILL_HOME`, `OPENSKILL_PROJECT`(없으면 cwd), `OPENSKILL_STORE` | `main`, `repo_copy` | 전역·지역 설정 파일 경로, README 읽을 위치 |
| 2. 목록 읽기 | `manifest-setup.md`, `manifest-by-purpose.md` | `read`, `sections`, `fields_of`, `purpose_of`, `note_of` | 항목 목록, 이름 → 카테고리 |
| 3. 체크 읽기 | 두 설정 파일 | `checks_of`, `conflicts_of`, `CLAUDE_BOX`, `status_for`, `allowed`, `locked_reason` | 항목마다 `choices`, `current`(허용 밖이면 `미설치`), `locked`. 충돌이면 종료 1 |
| 4. 설명 만들기 | `<OPENSKILL_STORE>/<이름>/` README | `readme_text`, `prose_bits`, `repo_copy`, `github`, `license_of` | `why`, `gain`, `github`, `slug`, `license` |
| 5. 누락 검사 | 용도별 문서의 이름 | `main` | 통과, 또는 `purpose에 없는 항목: ...` 종료 1 |
| 6. 화면 쓰기 | payload(`generated`, `claudeSelected`, 항목) | `render` | `picker.html`, `wrote ... (N items, claude=yes\|no)` |
| 7. 열기 | `picker.html` | 에이전트가 `open <저장소>/picker.html`을 실행([AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 2단계). 파일로 열리므로 브라우저는 내장된 항목 데이터만 본다 | 화면. 보류·Claude 전용(Claude 미선택) 항목은 선택 불가 |
| 8. 현재 선택 | 내장 `items[].current` | 화면 `boot` → `buildCats`, `draw` (다시 계산하지 않음) | 항목마다 시작 선택(`미설치`·`전역`·`지역`·`설치`) |
| 9. 고르기 | 사용자의 클릭 | 화면의 박스 클릭 처리. `선택 초기화`는 허용되면 모두 `미설치` | 화면의 `current` |
| 10. 내려받기 | `items[].current` | 저장 버튼 처리 | `picker-selection.json` (다운로드 폴더). 80개 모두 들어가고 선택 불가 항목은 `미설치`, `project`는 `""` |
| 11. 읽기 | 다운로드 폴더와 프로젝트의 `picker-selection.json` | 에이전트. 더 새로운 파일을 고르고 `selections[].choice`만 선택으로 씀 | 확정된 선택(승인은 3단계, [F04](../setup-config/dataflow.md)) |

## 4. 읽고 쓰는 파일

| 파일 | R/W/D | 단계 | 형식 원본 |
|------|-------|------|-----------|
| `manifest-setup.md` | R | 2 | [F02 api_spec](../manifest-catalog/api_spec.md) 4.2절 |
| `manifest-by-purpose.md` | R | 2, 5 | [F02 api_spec](../manifest-catalog/api_spec.md) 4.4절 |
| `$OPENSKILL_HOME/manifest-setup.local.md` | R | 3 | [F04 api_spec](../setup-config/api_spec.md) |
| `<프로젝트>/manifest-setup.local.md` | R | 3 | [F04 api_spec](../setup-config/api_spec.md) |
| `<OPENSKILL_STORE>/<이름>/README.md` 등 | R | 4 | [F05 api_spec](../repo-install/api_spec.md) |
| `<저장소>/picker.html` | W (생성), R (브라우저) | 6, 7 | [api_spec](api_spec.md) 4.2절 |
| `picker-selection.json` (다운로드 폴더) | W (브라우저), R (에이전트) | 10, 11 | [api_spec](api_spec.md) 4.3절 |

설정 파일 두 개는 쓰지 않는다. 설정 파일에 옮기는 일은 에이전트가 승인 뒤에 한다([F04 dataflow](../setup-config/dataflow.md)).

## 5. 실패 경로

| 조건 | 문구 | 결과 |
|------|------|------|
| 샘플의 항목이 용도별 문서에 없음 | `purpose에 없는 항목: <이름>, ...` | `build-picker.py` 종료 1. `picker.html`은 바뀌지 않음. [F02](../manifest-catalog/dataflow.md) 5절 |
| `manifest-setup.md`가 없음 | 문구 없음 | 항목 0개로 `picker.html`을 쓰고 종료 0(`wrote ... (0 items, ...)`). 빈 화면이 된다 |
| 설정 파일이 없음 | 문구 없음 | 체크 없음(전부 미설치)로 처리. `claude=no`라 Claude 전용 항목이 선택 불가 |
| 한 항목에 `미설치`와 다른 값이 함께 체크됨 | `<이름>: 미설치와 다른 옵션이 함께 체크됨` | `build-picker.py` 종료 1. `picker.html`은 바뀌지 않음. `install.sh`도 같은 경우에 멈춘다 |
| 저장소 밖 프로젝트의 `지역` 체크 | 문구 없음 | 파이썬이 읽은 값이 그대로 시작 선택이 된다 |
| `OPENSKILL_STORE` 아래에 clone이 없음 | 문구 없음 | 화면 설명에서 README 발췌가 빠지고 `공식 설명`·`선택 이유`만 쓴다 |
| 설정 파일에 허용 밖 범위가 체크됨(예: `spec-kit` `전역`, `gstack` `지역`) | 문구 없음 | `main`이 시작 선택을 `미설치`로 바꾸므로 JSON에는 허용 값만 나간다 |
| 체크 문법이 `[ x]`·`[x ]` | 문구 없음 | `install.sh`와 picker 모두 체크로 읽는다 |
| `picker-selection.json`이 없음 | 문구 없음(에이전트 절차) | 에이전트가 멈추고 다시 내려받으라고 안내한다([AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 2단계 4번) |
| JSON의 값·이름·개수가 샘플과 다름 | 문구 없음(에이전트 절차) | 에이전트가 멈추고 원문을 보인다. `selections`는 항상 80개이므로 개수가 다르면 샘플이 바뀐 것이다 |
| 서버 요청이 허용 밖(전역 설정 경로가 다름, 루트 밖 폴더) | HTTP 404 | 서버는 계속. 현재 화면은 서버를 부르지 않는다(N1) |

## 6. 사용자 승인 지점

- 코드에는 승인이 없다. `build-picker.py`는 묻지 않고 파일만 만든다. 화면은 설정 파일을 쓰지 않고 `install.sh`를 실행하지 않는다.
- 에이전트 절차의 2단계(picker로 선택을 받음)와 3단계(선택 확인 표를 보이고 승인을 받음)다. 규칙은 [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차"의 공통 규칙과 2·3단계. 3단계 이후는 [F04 dataflow](../setup-config/dataflow.md).
- 에이전트는 선택을 대신 고르거나 기본값을 정하지 않는다. 선택은 `picker-selection.json`의 `choice`만 쓴다.
