# F01 전역 스킬 부트스트랩 — dataflow

## 1. 개요

- **범위**: `bootstrap.sh` 실행 한 번의 흐름(툴 감지 → `SKILL.md` 생성 → 기록 → 링크)과, 그 결과가 오래됐는지 `install.sh`가 알리는 흐름.
- **시작**: `bootstrap.sh` 실행. **끝**: 링크 충돌이 없으면 종료 0, 있으면 종료 1(문구는 로캘에 따라 다르다. 5절).
- 링크 한 건의 처리(`link_one`)와 `install-links` 기록은 [F06 dataflow](../link-management/dataflow.md)의 6단계와 같다.
- 이 흐름의 다음은 프로젝트 폴더에서 하는 설치 요청이다. 선택은 [F03 dataflow](../picker/dataflow.md), 설정 파일은 [F04 dataflow](../setup-config/dataflow.md), 설치는 [F05 dataflow](../repo-install/dataflow.md)로 이어진다.
- 계약(인자, 형식, 문구)은 [api_spec.md](api_spec.md)에 있다. 이 문서는 순서와 분기만 적는다.

## 2. 흐름도

```mermaid
flowchart TD
  A["bootstrap.sh 시작<br/>첫 인자 해석"] --> A1{"첫 인자"}
  A1 -->|없음| B["log Repo 줄"]
  A1 -->|--dry-run| B
  A1 -->|그 밖의 값| A2["ERROR: Unknown option, 종료 1"]
  B --> C{"AGENTS.md에<br/>설치 요청 처리 절차 구역 있음?"}
  C -->|아니오| C1["ERROR: 구역이 없음, 종료 1"]
  C -->|예| D["tool_dirs<br/>CLI와 앱 감지"]
  D --> E{"툴 디렉토리 있음?"}
  E -->|아니오| E1["ERROR: 설치된 AI 툴을 찾지 못함, 종료 1"]
  E -->|예| F{"DRY_RUN=1?"}
  F -->|예| F1["dry-run 줄 출력<br/>render_skill로 줄 수만 계산"]
  F1 --> F2["종료 0, 파일 변경 없음"]
  F -->|아니오| G["mkdir SKILL_DIR<br/>migrate_state"]
  G --> H["OPENSKILL_HOME/repo 쓰기"]
  H --> I["render_skill 출력을 SKILL.md로 저장<br/>frontmatter, 안내, AGENTS.md 절차 부분"]
  I --> J["툴 디렉토리마다<br/>link_one, log linked"]
  J --> K{"CONFLICTS 가 0?"}
  K -->|예| K1["종료 0"]
  K -->|아니오| K2["링크 충돌 오류, 종료 1<br/>C 로캘은 ERROR 문구, UTF-8 로캘은 unbound variable"]
  K1 -.-> L["이후 install.sh 실행"]
  L --> M{"AGENTS.md가 SKILL.md보다 새로움?"}
  M -->|예| M1["WARN 스킬보다 새로움, 계속"]
  M -->|아니오| M2["경고 없음"]
  M1 -.->|사람이 bootstrap.sh 재실행| A
```

## 3. 단계별 입력·처리·출력

| 단계 | 입력 | 처리 (함수) | 출력 |
|------|------|-------------|------|
| 1. 인자 해석 | `$1` | `case` | `DRY_RUN`, 또는 `Unknown option` 종료 |
| 2. 선검사 | `AGENTS.md` | `grep -q '^## 설치 요청 처리 절차'` | 통과, 또는 `구역이 없음` 종료 |
| 3. 툴 감지 | PATH의 CLI, `~/.vscode/extensions`, `~/.cursor/extensions`, `/Applications` | `tool_dirs` | 전역 스킬 디렉토리 목록(최대 4개), 비면 종료 |
| 4. dry-run 분기 | `DRY_RUN` | 본문 | `[dry-run] write`·`[dry-run] link` 줄, 종료 0. 5~8단계는 실행하지 않는다 |
| 5. 기록 병합 | `<저장소>/.install-links`(있으면) | `migrate_state`([F06](../link-management/api_spec.md)) | 병합된 `install-links` |
| 6. 위치 기록 | `REPO_ROOT` | `printf` | `$OPENSKILL_HOME/repo` |
| 7. 스킬 생성 | AGENTS.md, `REPO_ROOT`, `OPENSKILL_HOME` | `render_skill` | `$OPENSKILL_HOME/skill/openskill-install/SKILL.md`, `wrote ...` 줄 |
| 8. 링크 | 툴 디렉토리 목록 | 디렉토리마다 `link_one $SKILL_DIR <dir>/openskill-install openskill-install` | symlink, `install-links` 줄, `linked ...` 줄, 충돌·건너뜀 경고 |
| 9. 충돌 검사 | `CONFLICTS` | 본문 마지막 줄 | 0이면 종료 0, 아니면 `die` |
| 10. 오래됨 알림 | `SKILL.md`와 `AGENTS.md`의 수정 시각 | `install.sh`의 `-nt` 비교 | `WARN` 한 줄. 종료 코드는 그대로 |

## 4. 읽고 쓰는 파일

| 파일 | R/W/D | 단계 | 형식 원본 |
|------|-------|------|-----------|
| `<저장소>/AGENTS.md` | R | 2, 7, 10 | [AGENTS.md](../../../AGENTS.md) ("설치 요청 처리 절차"~"Flow" 앞) |
| `$OPENSKILL_HOME/skill/openskill-install/SKILL.md` | W (10단계는 R) | 7, 10 | [api_spec](api_spec.md) 4.2절 |
| `$OPENSKILL_HOME/repo` | W | 6 | [api_spec](api_spec.md) 4.3절 |
| `$OPENSKILL_HOME/install-links` | R/W | 5, 8 | [F06 api_spec](../link-management/api_spec.md) 4.1절 |
| `<저장소>/.install-links`(옛 위치) | R/D | 5 | [F06 api_spec](../link-management/api_spec.md) 4.1절 |
| `~/.claude/skills`, `~/.agents/skills`, `~/.gemini/antigravity/skills`, `~/.cursor/skills` 아래 `openskill-install` | W (symlink) | 8 | [api_spec](api_spec.md) 4.5절 |

## 5. 실패 경로

| 조건 | 문구 | 결과 |
|------|------|------|
| 첫 인자가 `--dry-run`도 빈 값도 아님 | `ERROR: Unknown option: <arg>` | 종료 1. 아무것도 쓰지 않음 |
| AGENTS.md에 `## 설치 요청 처리 절차` 줄이 없음 | `ERROR: AGENTS.md에 '## 설치 요청 처리 절차' 구역이 없음` | 종료 1. 아무것도 쓰지 않음 |
| 감지된 AI 툴이 없음 | `ERROR: 설치된 AI 툴을 찾지 못함` | 종료 1. 아무것도 쓰지 않음 |
| 같은 이름에 다른 저장소·외부의 링크가 있음 | `WARN: CONFLICT (linked by another source): <dest>` 뒤 `ERROR: openskill-install 링크 충돌 <N>건 - 위 CONFLICT 줄 확인`(UTF-8 로캘에서도 같다) | 나머지 툴은 링크한 뒤 종료 1. 에이전트가 멈추고 원문을 보인다([AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 멈춤 조건) |
| 같은 이름의 실제 파일·폴더 | `WARN: SKIP (not a symlink): <dest>` | 건드리지 않고 계속. `linked` 줄은 그래도 나온다 |
| 감지 조건과 설정 파일의 툴 선택이 다름 | 문구 없음 | 설정 파일을 읽지 않으므로 설치된 툴 전부에 링크한다 |
| AGENTS.md를 고친 뒤 재실행하지 않음 | `WARN: AGENTS.md가 openskill-install 스킬보다 새로움 - <REPO_ROOT>/bootstrap.sh 재실행` | `install.sh`가 계속 진행. 에이전트는 `bootstrap.sh`를 다시 실행한다 |
| 저장소를 옮김 | 문구 없음(`bootstrap.sh`에서) | `SKILL.md`·`repo`는 옛 경로를 적고 있다. 새 위치에서 `bootstrap.sh`를 다시 실행한다. 다른 저장소 링크의 `BROKEN` 복구는 [F06 dataflow](../link-management/dataflow.md) 5절을 따른다 |

## 6. 사용자 승인 지점

- 코드에는 승인이 없다. `bootstrap.sh`는 묻지 않고 실행된다.
- 에이전트 절차의 0단계: 전역 스킬이 없거나 AGENTS.md보다 오래됐으면 `./bootstrap.sh --dry-run` 결과를 보이고 승인을 받은 뒤 `./bootstrap.sh`를 실행한다. 규칙은 [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 0단계.
- 다시 실행하는 조건은 두 가지다. AGENTS.md를 고쳤을 때(10단계 경고)와 저장소를 옮겼을 때. AGENTS.md "문서" 표의 `bootstrap.sh` 행과 "설치 원칙" 4번이 같은 말을 한다.
