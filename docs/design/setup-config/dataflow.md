# F04 설정 파일 — dataflow

## 1. 개요

- **범위**: `picker-selection.json`의 선택이 승인을 거쳐 두 설정 파일의 체크가 되고, `install.sh`가 그 파일을 해석해 AI 툴 목록(`LINK_TOOLS`)과 `저장소|범위` 목록(`entries`)을 만들어 F05·F06에 넘기기까지.
- **시작**: 에이전트가 `picker-selection.json`을 읽는다(앞 흐름은 [F03 dataflow](../picker/dataflow.md)). **끝**: `entries`가 `stale_links`와 항목 반복으로 넘어간다.
- 설정 파일의 원본 샘플은 [F02](../manifest-catalog/api_spec.md)가 정한다. 뒤 흐름: 항목 반복과 설치는 [F05 dataflow](../repo-install/dataflow.md), 링크와 STALE 처리는 [F06 dataflow](../link-management/dataflow.md).
- 계약(옵션, 형식, 문구)은 [api_spec.md](api_spec.md)에 있다. 이 문서는 순서와 분기만 적는다.

## 2. 흐름도

```mermaid
flowchart TD
  A["에이전트: picker-selection.json 읽기<br/>selections 의 choice"] --> B["3단계: 선택 확인 표와 승인"]
  B -->|승인 안 함| B1["설정 파일 만들지 않음"]
  B -->|승인| C["4단계: selection.py apply<br/>있는 파일은 .bak 백업, 샘플에서 새로 쓰고 체크 반영"]
  C --> D["diff 로 체크 줄만 바뀌었는지 확인"]
  D --> E["install.sh 시작: 옵션 해석, --project"]
  E --> F{"PROJECT_DIR 있음?"}
  F -->|아니오| F1["ERROR project directory does not exist"]
  F -->|예| G{"전역 설정 파일 있음?"}
  G -->|아니오| G1["ERROR 전역 설정 파일이 없음"]
  G -->|예| H["parse_ai_tools 전역 파일"]
  H --> I{"구역 있고 허용 툴 이름만?"}
  I -->|구역 없음| I1["ERROR AI 툴 선택 구역이 없음"]
  I -->|체크 없음| I2["ERROR 툴을 하나 이상 체크해야 함"]
  I -->|허용 밖 이름| I3["ERROR Unknown AI tool"]
  I -->|통과| J["LINK_TOOLS 확정"]
  J --> K["global_entries: parse_setup 전역 파일<br/>지역 체크는 WARN 후 무시"]
  J --> L["project_entries: parse_setup 지역 파일<br/>global, tool 체크와 AI 툴 체크는 WARN 후 무시"]
  K --> M["entries = 전역 줄 + 지역 줄"]
  L --> M
  M --> N{"entries 가 비었나?"}
  N -->|예| N1["ERROR Nothing selected"]
  N -->|아니오| O{"conflict 범위가 있나?"}
  O -->|예| O1["ERROR 미설치와 다른 옵션이 함께 체크됨"]
  O -->|아니오| P["F06 stale_links, F05 항목 반복으로 이어짐"]
```

## 3. 단계별 입력·처리·출력

| 단계 | 입력 | 처리 (함수) | 출력 |
|------|------|-------------|------|
| 1. 선택 읽기 | `picker-selection.json` | 에이전트([AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 2단계 4~5번) | `selections[].choice` |
| 2. 선택 확인 | 선택, 설정 파일 위치, clone 갱신 여부 | 에이전트가 표를 보이고 승인을 받음(3단계) | 승인 |
| 3. 설정 파일 쓰기 | 승인된 선택, `manifest-setup.md` | `selection.py apply`(에이전트가 4단계에서 실행): 스킬 `전역`·도구 `설치`와 AI 툴은 전역 파일에, 스킬 `지역`은 지역 파일에 체크. 기존 파일은 `.bak` 백업 | 전역 `$OPENSKILL_HOME/manifest-setup.local.md`, 지역 `<프로젝트>/manifest-setup.local.md` |
| 4. 프로젝트 정하기 | `--project`, `$PWD` | `install.sh` 옵션 루프, `cd ... && pwd` | `PROJECT_DIR`, `PROJECT_SETUP` |
| 5. AI 툴 해석 | 전역 파일 | `parse_ai_tools`, 허용 이름 검사 | `LINK_TOOLS` |
| 6. 전역 줄 | 전역 파일 | `global_entries` → `parse_setup` | `이름\|global`, `이름\|tool`, `이름\|conflict`, `이름\|unset`. `local`은 경고 뒤 버림 |
| 7. 지역 줄 | 지역 파일(있으면) | `project_entries` → `parse_setup`, `parse_ai_tools` | `이름\|local`, `이름\|conflict`. `global`·`tool`과 AI 툴 체크는 경고 뒤 버림 |
| 8. 합치기 | 6, 7단계 출력 | `entries="$(global_entries; project_entries)"` 뒤 빈 줄 제거 | `entries` |
| 9. 보고 | `GLOBAL_SETUP`, `PROJECT_DIR`, `LINK_TOOLS` | `log` | `Global setup`, `Project`, `Link tools` 줄 |
| 10. 선택 검사 | `entries` | 본문 | 비면 `Nothing selected.`(`--prune`이면 지우기만 하고 끝냄), `conflict`가 있으면 `미설치와 다른 옵션이 함께 체크됨` |
| 11. 넘기기 | `entries`, `LINK_TOOLS`, `PROJECT_DIR` | F06 `stale_links`(선택 목록으로 변환), F05 항목 반복 | 다음 흐름 |

## 4. 읽고 쓰는 파일

| 파일 | R/W/D | 단계 | 형식 원본 |
|------|-------|------|-----------|
| `picker-selection.json` | R (에이전트) | 1 | [F03 api_spec](../picker/api_spec.md) 4.3절 |
| `manifest-setup.md` | R (에이전트가 복사) | 3 | [F02 api_spec](../manifest-catalog/api_spec.md) 4.2절 |
| `$OPENSKILL_HOME/manifest-setup.local.md` | W (에이전트, `.bak`), R (`install.sh`) | 3, 5, 6 | [api_spec](api_spec.md) 4.1~4.3절 |
| `<프로젝트>/manifest-setup.local.md` | W (에이전트, `.bak`), R (`install.sh`) | 3, 7 | [api_spec](api_spec.md) 4.1~4.3절 |
| `$OPENSKILL_HOME/manifest-setup.local.md` | D (`uninstall.sh --purge-setup`) | 이 흐름 밖 | [F08 api_spec](../uninstall/api_spec.md) |

## 5. 실패 경로

| 조건 | 문구 | 결과 |
|------|------|------|
| `--project`에 값이 없음 | `ERROR: --project needs a directory` | 종료 1 |
| 프로젝트 폴더가 없음 | `ERROR: project directory does not exist: <DIR>` | 종료 1 |
| 전역 설정 파일이 없음 | `ERROR: 전역 설정 파일이 없음: <GLOBAL_SETUP> (AGENTS.md 설치 요청 처리 절차로 만든다)` | 종료 1. 에이전트가 설치 요청 절차로 파일을 만든다 |
| 전역 파일에 `# AI 툴` 구역이 없음 | `ERROR: 전역 설정 파일에 'AI 툴 선택' 구역이 없음: <GLOBAL_SETUP>` | 종료 1. 샘플도 "이 구역이 없으면 `install.sh`가 오류로 멈춘다"고 적는다 |
| AI 툴 구역에 체크가 없음 | `ERROR: AI 툴 선택에서 툴을 하나 이상 체크해야 함` | 종료 1 |
| 허용 밖 툴 이름 | `ERROR: Unknown AI tool in setup file: <이름>` | 종료 1. `## ` 항목 머리에서 구역이 끝나므로 항목의 체크는 툴 이름으로 읽히지 않는다 |
| 전역 파일에 `지역` 체크 | `WARN: <이름>: 전역 설정 파일의 '지역' 체크는 무시함 (지역은 프로젝트 파일에 기록)` | 그 체크만 버리고 계속 |
| 지역 파일에 `전역`·`설치` 체크 | `WARN: <이름>: 프로젝트 설정 파일의 '<global\|tool>' 체크는 무시함 (전역 설정 파일에 기록)` | 그 체크만 버리고 계속 |
| 지역 파일의 AI 툴 구역에 체크 | `WARN: 프로젝트 설정 파일의 AI 툴 체크는 무시함 (전역 설정 파일 기준)` | 계속. 툴은 전역 파일 기준 |
| 모든 선택이 `미설치`이거나 무시됨 | `ERROR: Nothing selected.` | 종료 1. `--prune`이면 선택에서 뺀 것만 지우고 종료 0 |
| 한 항목에 `미설치`와 다른 값이 함께 체크 | `ERROR: <이름> : 미설치와 다른 옵션이 함께 체크됨` | 종료 1. 에이전트는 이 상태로 두지 않는다 |
| 항목에 아무것도 체크하지 않음 | `WARN: <이름>: 체크된 옵션이 없어 미설치로 처리함` | 그 항목을 건너뛰고 계속(F05) |
| 체크를 `[ x]`로 씀 | 문구 없음 | `install.sh`와 picker 모두 체크로 읽는다 |

## 6. 사용자 승인 지점

- 코드에는 승인이 없다. `install.sh`는 설정 파일을 읽기만 하고 쓰지 않는다.
- 에이전트 절차: 3단계(선택 확인 표와 clone 갱신 여부 승인)가 끝나기 전에는 설정 파일을 만들지 않는다. 4단계에서 기존 설정 파일은 먼저 `.bak`으로 백업한다. 규칙은 [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차"의 공통 규칙과 3·4단계.
- 설치 실행(`install.sh --dry-run` 결과 확인과 승인)은 5단계이며 [F05 dataflow](../repo-install/dataflow.md)에서 다룬다.
