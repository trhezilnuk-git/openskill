# F05 저장소 설치 — dataflow

## 1. 개요

- **범위**: `install.sh`가 F04의 `entries`와 F06의 `stale_links` 처리를 마친 뒤, 항목(저장소)마다 clone → 유형별 설치 → 링크 대상 수집까지. 링크는 F06 몫이다.
- **시작**: 항목 반복의 첫 줄(`entries`의 `repo|scope`). **끝**: `Processed <N>/<N> entries.` 검사. 그다음 dry-run이면 `Dry run complete.`, 아니면 F06의 `verify_links`로 이어진다.
- 앞 흐름: 설정 해석은 [F04 dataflow](../setup-config/dataflow.md). 뒤 흐름: 링크·STALE·깨진 링크 검사는 [F06 dataflow](../link-management/dataflow.md).
- 계약(옵션, 변수, 함수, 문구)은 [api_spec.md](api_spec.md)에 있다. 이 문서는 순서와 분기만 적는다.

## 2. 흐름도

```mermaid
flowchart TD
  A["entries 한 줄: repo와 scope (F04)"] --> B{"scope?"}
  B -->|unset| B1["WARN 미설치로 처리, 다음 줄"]
  B -->|conflict| B2["ERROR, 종료 1"]
  B -->|"global, tool, local"| C["base 결정<br/>global과 tool은 HOME, local은 PROJECT_DIR"]
  C --> D["SOURCES_FILE 비우기<br/>install_repo repo scope base"]
  D --> E{"install_repo case"}
  E -->|"보류 3개"| E1["repo_on_hold 경고"]
  E -->|"도구 30개"| E2["repo_tool_unsupported 경고"]
  E -->|"목록에 없음"| E3["ERROR Unknown repo, 종료 1"]
  E -->|"스킬 폴더 19개"| S["store_skills"]
  E -->|"플러그인 26개"| P["plugin_repo"]
  E -->|plannotator| PL["plugin_install 뒤 non-Claude 소스만 emit_source"]
  E -->|"gstack, spec-kit, graphify"| CO{"claude_required"}
  CO -->|Claude 미선택| CO1["WARN 건너뜀"]
  CO -->|Claude 선택| CO2["저장소 설치 명령 실행<br/>emit_claude_skills_named 또는 직접 emit_source"]
  S --> F["ensure_clone"]
  P --> F
  PL --> F
  F --> G{"clone 있음?"}
  G -->|아니오| G1["git clone, 실패하면 종료"]
  G -->|예, update-clones| G2["표식 든 SKILL.md에서 블록 지우기<br/>git pull ff-only"]
  G2 -->|성공| H
  G2 -->|실패| G3["WARN, 지운 파일에 블록 되돌림"]
  G3 --> H
  G -->|예| H
  G1 --> H
  H{"유형"} -->|플러그인| H1{"Claude 선택과 claude CLI?"}
  H1 -->|둘 다 있음| H2["plugin_install<br/>marketplace add, plugin install"]
  H1 -->|CLI 없음| H3["WARN, kind를 skill로"]
  H1 -->|Claude 미선택| H4["kind는 skill-nonclaude"]
  H2 -->|성공| I
  H2 -->|설치 실패| H5["WARN 플러그인 설치 실패, kind를 skill로"]
  H5 --> I["plugin_root, plugin_skill_dirs로 폴더 수집"]
  H3 --> I
  H4 --> I
  H -->|스킬 폴더| J["glob으로 SKILL.md 보유 폴더 수집"]
  I --> K["emit_source: SOURCES_FILE에 한 줄씩"]
  J --> K
  CO2 --> K
  K --> L["stamp_reply_language<br/>해당 12개 저장소만"]
  L --> M{"dry-run 또는 scope가 tool?"}
  M -->|예| N["링크 안 함, 다음 줄"]
  M -->|아니오| O["link_sources (F06)"]
  B1 --> N
  E1 --> N
  E2 --> N
  CO1 --> N
  O --> N
  N -->|다음 줄| A
  N -->|"모든 줄 끝"| Q{"processed와 expected 같음?"}
  Q -->|아니오| Q1["ERROR stopped early, 종료 1"]
  Q -->|예| R["Processed N/N entries."]
  R --> T{"dry-run?"}
  T -->|예| T1["Dry run complete., 종료 0"]
  T -->|아니오| T2["verify_links (F06)"]
```

## 3. 단계별 입력·처리·출력

| 단계 | 입력 | 처리 (함수) | 출력 |
|------|------|-------------|------|
| 1. 항목 분기 | `entries` 한 줄 `repo\|scope` | `install.sh` 항목 반복: `processed` 증가, scope별 분기 | `base`, 또는 `unset` 경고·`conflict` 종료 |
| 2. 준비 | repo, scope, base | `: > "$SOURCES_FILE"`, `install_repo <repo> <scope> <base> < /dev/null` | 빈 `SOURCES_FILE`, `== <repo> (<scope>: <base>)` |
| 3. 유형 분기 | repo 이름 | `install_repo`의 `case` | `repo_<이름>` 호출, 보류·도구는 경고만 |
| 4. clone | repo, github 경로, `UPDATE_CLONES`, `CLONE_BRANCH` | `ensure_clone` → `run git clone`, 또는 블록 지우기 → `run git pull --ff-only` → 실패하면 블록 되돌리기 | `<STORE_DIR>/<repo>`. dry-run이면 명령 출력만, link-only이면 아무것도 안 함 |
| 5. 설치 | 유형, `tool_on Claude`, `claude` 유무 | 플러그인: `plugin_install`. Claude 전용: `claude_required` 뒤 설치 명령(`./setup`, `specify init`, `graphify install`). 스킬 폴더: 설치 명령 없음 | Claude 플러그인·마켓플레이스 등록, 툴 디렉토리 밖 파일([api_spec](api_spec.md) 4.4절) |
| 6. 소스 수집 | clone, `plugin.json`·`marketplace.json`, glob 인자 | `plugin_root`·`plugin_skill_dirs`(플러그인), `store_skills`의 glob(스킬 폴더), `emit_claude_skills_named`(Claude 전용) | `SOURCES_FILE`의 `kind<TAB>repo<TAB>path<TAB>link-name` 줄들 |
| 7. reply-language | clone 안 `SKILL.md` | `stamp_reply_language` (해당 12개 저장소. `--update-clones`의 `pull`이 성공했을 때도 여기서 다시 넣는다) | 블록이 들어간 `SKILL.md`. dry-run이면 `note`만 |
| 8. 링크 넘김 | `SOURCES_FILE`, scope, base | dry-run이거나 `scope=tool`이면 건너뜀. 아니면 `link_sources` (F06) | `linked N source(s)` ([F06](../link-management/dataflow.md) 3절 7단계) |
| 9. 개수 검사 | `processed`, `expected` | `install.sh` 끝 | `Processed <N>/<N> entries.` 또는 종료 1 |

## 4. 읽고 쓰는 파일

| 파일 | R/W/D | 단계 | 형식 원본 |
|------|-------|------|-----------|
| `entries`(변수, 설정 파일에서 만든 목록) | R | 1 | [F04 api_spec](../setup-config/api_spec.md) |
| `<STORE_DIR>/<repo>` (clone) | W (git), R | 4, 6 | [api_spec](api_spec.md) 4.1절 |
| clone 안 `SKILL.md` | W (reply-language 블록) | 7, `--update-clones`는 4 앞(지우기)과 실패 때(되돌리기) | [api_spec](api_spec.md) 4.3절 |
| clone 안 `.claude-plugin/marketplace.json`, `plugin.json` | R | 6 | 각 저장소가 정함 |
| `SOURCES_FILE` (mktemp) | W | 2(비움), 6 | [api_spec](api_spec.md) 4.2절 |
| Claude 플러그인·마켓플레이스 등록, `<base>/.claude/rules/ecc`, `$HOME/.claude/skills/gstack`, `<base>/.specify`, `<base>/.claude/skills/speckit*`·`graphify`, uv 도구 | W | 5 | [api_spec](api_spec.md) 4.4절 |

## 5. 실패 경로

| 조건 | 문구 | 결과 |
|------|------|------|
| `install_repo` 분기에 없는 저장소 이름 | `ERROR: Unknown repo in setup file: <repo>` | 종료 1. 앞 항목은 이미 설치됨 |
| 한 항목에 `미설치`와 다른 체크가 함께 있음 | `ERROR: <repo>: 미설치와 다른 옵션이 함께 체크됨` | 종료 1. 보통 F04의 앞선 검사가 먼저 멈춘다 |
| 아무것도 체크하지 않음 | `WARN: <repo>: 체크된 옵션이 없어 미설치로 처리함` | 계속. `processed`에는 센다 |
| `git clone` 등 설치 명령이 0이 아님 | 명령의 stderr. `ERROR:` 문구는 없다 | `set -e`로 종료(예: clone 실패 128). 에이전트는 멈춤 조건(0이 아닌 코드)으로 원문을 보이고 묻는다 |
| `claude plugin install`이 0이 아님(원본 manifest 오류, 네트워크) | `WARN: <repo>: Claude 플러그인 설치 실패 (<plugin-id>) - 스킬 폴더만 .claude/skills에 링크함. 훅·에이전트·명령은 설치되지 않음` | 계속. 스킬 폴더를 링크하고 다음 항목으로 간다. 에이전트는 이 줄을 멈춤 조건으로 보인다 |
| `claude plugin marketplace add`가 실패 | `WARN: marketplace add failed for <mkt> (already added?)` | 계속(이미 등록된 경우가 있음) |
| `--update-clones`의 `git pull --ff-only` 실패 | `WARN: <repo>: clone 갱신 실패 - 기존 clone을 그대로 씀` | 계속. 지웠던 reply-language 블록은 같은 파일에 되돌린다 |
| `--update-clones`이고 clone의 `SKILL.md`가 CRLF이며 원본이 같은 파일을 바꿈 | 없음. 지우기·넣기가 줄바꿈을 그대로 두므로 `pull`이 된다 | 계속. 새 내용이 들어오고 블록은 파일의 줄바꿈으로 다시 들어간다. 예전 코드가 LF로 바꿔 놓은 clone만 `WARN` 뒤 예전 clone을 쓴다([api_spec](api_spec.md) 4.3절) |
| Claude 전용 설치 도구인데 Claude를 고르지 않음 | `WARN: <repo>: Claude 전용 설치 도구라 AI 툴 선택에 Claude가 있어야 설치함 - 건너뜀` | 계속. 소스 없음 |
| Claude를 골랐는데 `claude` CLI가 없음 | `WARN: <repo>: claude CLI가 없어 스킬 폴더만 .claude/skills에 링크함 - 훅·에이전트·명령은 저장소 README의 수동 설치 참고` | 계속. 훅·에이전트·명령은 설치되지 않음 |
| 소스를 하나도 못 찾음 | `<repo>: <STORE_DIR>/<repo> 에서 <인자들> 스킬을 찾지 못함` 등 `note`, 이어서 F06의 `  linked 0 source(s) ...` | 계속. 에이전트는 `linked 0 source(s)`를 멈춤 조건으로 보인다 |
| dry-run 첫 실행(clone 없음) | 위 `note`는 출력되지 않는다 | `Dry run complete.`, 종료 0. clone이 없어서 소스를 못 모으는 것은 dry-run에서 안 보인다 |
| `processed`와 `expected`가 다름 | `ERROR: processed <X> of <Y> entries; the run stopped early` | 종료 1 |
| `--link-only`인데 clone이 없음 | 위 `note` | 계속. `linked 0 source(s)` |

## 6. 사용자 승인 지점

코드에는 승인이 없다. `install.sh`는 묻지 않고 실행한다. 승인은 에이전트 절차에 있다.

- dry-run 결과를 보이고 승인을 받은 뒤 같은 옵션으로 `install.sh` 실행: [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 5단계.
- `--update-clones` 여부(`갱신` / `그대로`): 같은 절차 2단계 4번.
- 도구 설치(`repo_tool_unsupported`가 가리키는 것)의 방식 선택과 실행 승인, `npx`·`npm` 패키지의 저장소 확인과 버전 고정: 같은 절차 2단계 3번과 5단계.
- 툴 설정 파일을 바꾸는 수동 단계(context-mode의 Claude 외 MCP 등록 등)는 승인과 백업 뒤에 실행: 같은 절차 5단계.
