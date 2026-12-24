# F07 상태 기록과 보고 — dataflow

## 1. 개요

- **범위**: 설치가 끝난 뒤 상태를 스냅샷으로 남기고, 로드를 확인하고, 이전 실행과 비교하고, 경고를 모아 설치보고서를 쓰는 데까지. 스크립트는 `snapshot.sh` 하나이고 나머지는 에이전트 절차다.
- **시작**: "설치 요청 처리 절차" 6단계(테스트)의 `snapshot.sh` 호출. **끝**: 7단계의 `install-report.md`와 사용자에게 요약·경로 알림.
- 앞 흐름: 설치와 링크는 [F05 dataflow](../repo-install/dataflow.md), [F06 dataflow](../link-management/dataflow.md). `snapshot.sh`는 [F08 dataflow](../uninstall/dataflow.md)에서도 `before/`, `after/`로 불린다.
- 계약(파일 13개, 열, 판정어)은 [api_spec.md](api_spec.md)에 있다. 이 문서는 순서와 분기만 적는다.

## 2. 흐름도

```mermaid
flowchart TD
  A["install.sh 끝 (F05, F06)"] --> B["snapshot.sh out-dir<br/>reports/run/snapshot"]
  B --> C["13개 파일, summary.txt를 stdout에 출력"]
  C --> D["파일 판정<br/>tool-dirs.tsv 설치 항목 모두 ok<br/>links-per-repo-dir.tsv 링크 수"]
  D --> E{"로드 확인 가능한 툴?"}
  E -->|"Gemini"| E1["gemini-locations.txt와 링크 대조"]
  E -->|"Claude 플러그인"| E2["claude-plugins.tsv의 enabled"]
  E -->|"CLI 있음, 토큰 사용 동의"| E3["확인 프롬프트<br/>실제 스킬 yes, 가짜 이름 no"]
  E -->|"CLI 없음 또는 동의 안 함"| E4["판정 모름"]
  E1 --> F["맞음 또는 틀림"]
  E2 --> F
  E3 --> G{"응답 결과"}
  G -->|"실제 yes, 가짜 no"| F
  G -->|"가짜에 yes 또는 한도, 인증, 네트워크 오류"| E4
  G -->|"Codex 스킬 예산 초과 메시지"| F
  E4 --> H
  F --> H{"이전 실행이 있음?"}
  H -->|예| H1["diff -r 이전 snapshot 이번 snapshot"]
  H -->|아니오| I
  H1 --> I["install.sh 출력에서<br/>Broken, Stale, CONFLICT, SKIP, WARN, linked 0 줄 수집"]
  I --> J{"STALE 있음?"}
  J -->|예| J1["목록을 보이고 승인 요청"]
  J1 -->|승인| J2["install.sh --prune"]
  J1 -->|미승인| K
  J2 --> K["install-report.md 작성<br/>맞음, 틀림, 모름"]
  J -->|아니오| K
  K --> L["사용자에게 요약과 경로 알림"]
```

## 3. 단계별 입력·처리·출력

| 단계 | 입력 | 처리 | 출력 |
|------|------|------|------|
| 1. 스냅샷 | `install-links`, 툴 디렉토리, clone, Claude·uv·gemini 상태, `HOME`, `OPENSKILL_*` | `<저장소>/snapshot.sh <저장소>/reports/<run>/snapshot` | 파일 13개와 stdout `summary.txt`([api_spec](api_spec.md) 4.1~4.2절) |
| 2. 파일 판정 | `tool-dirs.tsv`, `links-per-repo-dir.tsv` | 이번에 설치한 항목이 모두 `ok`인지, 저장소 × 디렉토리별 링크 수 확인 | 파일 열의 **맞음/틀림** |
| 3. 로드 확인 | `gemini-locations.txt`, `claude-plugins.tsv`, 툴 CLI(`claude -p`, `codex exec`, `cursor-agent -p`, `agy -p`, `gemini -p`) | Gemini는 링크가 모두 `Location`에 있는지, Claude 플러그인은 `enabled`로 설치만, 나머지는 같은 확인 프롬프트(실제 스킬과 가짜 이름 하나)를 한 번씩. 지역이 같은 이름의 전역을 덮는 경고는 정상으로 적는다 | 툴별 **맞음/틀림/모름**과 `logs/cli/`의 프롬프트·출력 |
| 4. 이전 실행과 비교 | `reports/<이전>/snapshot`, `reports/<이번>/snapshot` | `diff -r` | 차이 목록(보고서에 적는다) |
| 5. 경고 수집 | `logs/install.log` | `Broken links`, `Stale links`, `CONFLICT`, `SKIP`, `WARN`, `linked 0` 줄을 모은다 | 보고서의 경고 원문 |
| 6. STALE 처리 | STALE 목록 | 목록을 보이고 승인을 받은 뒤 `install.sh --prune` | 지운 링크, 승인 안 하면 보고서에만 기록 |
| 7. 보고서 | 위 전부, 두 설정 파일 사본 | `install-report.md` 작성(항목 × 툴 표, 비교 기준 표 `snapshot/summary.txt`, 이전 실행과의 차이, 툴 디렉토리 밖 변경, 건너뜀·충돌·경고 원문·결정 필요·수동 할 일) | `reports/<run>/install-report.md`, 사용자에게 요약과 경로 |

## 4. 읽고 쓰는 파일

| 파일 | R/W/D | 단계 | 형식 원본 |
|------|-------|------|-----------|
| `$OPENSKILL_HOME/install-links` | R | 1 | [F06 api_spec](../link-management/api_spec.md) 4.1절 |
| 툴 디렉토리, clone, `~/.claude/*`, `~/.gstack` | R | 1 | [api_spec](api_spec.md) 4.3절 |
| `reports/<run>/snapshot/*` (13개) | W | 1 | [api_spec](api_spec.md) 4.1절 |
| `reports/<이전>/snapshot/*` | R | 4 | 같음 |
| `reports/<run>/logs/install.log`, `logs/tools.log`, `logs/cli/*` | R(단계 5), W(`cli/`는 3) | 3, 5 | [api_spec](api_spec.md) 4.4절 |
| 두 설정 파일 사본 | R | 7 | [F04 api_spec](../setup-config/api_spec.md) |
| `reports/<run>/install-report.md` | W | 7 | [api_spec](api_spec.md) 4.5절 |
| 링크 (`--prune` 승인 시) | D | 6 | [F06 api_spec](../link-management/api_spec.md) 5.4절 |

## 5. 실패 경로

| 조건 | 문구 | 결과 |
|------|------|------|
| `snapshot.sh`에 인자가 없거나 둘 이상 | `Usage: <snapshot.sh 경로> <out-dir>` | 종료 1. 스냅샷 없음 |
| `claude`·`uv`·`gemini`·`git`·`python3`가 없음 | 없음(`python3`만 `command not found`를 stderr에) | 종료 0. 해당 파일이 빈다([api_spec](api_spec.md) 5.2절). 빈 파일을 "없음"으로 읽지 않는다 |
| `tool-dirs.tsv`에 설치한 항목의 `NO-SKILL.md` | | 그 항목은 **틀림**. `summary.txt`의 `links missing SKILL.md`는 링크만 센다. 실제 폴더의 `NO-SKILL.md`는 `tool-dirs.tsv`에서 직접 본다 |
| 확인 프롬프트에서 가짜 이름에 `yes` | | 그 응답은 믿지 않는다: **모름** |
| 사용 한도·인증·네트워크 오류(`429`, `usage limit`, `login`, `503`) | 오류 원문 | **모름**. 원문과 다시 시도할 시각을 적는다 |
| Codex가 `Exceeded skills context budget`을 출력 | 그 문구 | **틀림**. 누락 수와 전역 스킬 수를 보고하고 줄일지 묻는다 |
| context-mode를 Claude 외 툴에 링크했는데 MCP 서버가 등록되지 않음 | | 그 툴의 context-mode는 **틀림**(스킬만 있고 도구 없음) |
| 명령이 없거나 토큰 사용에 동의하지 않음 | | **모름** |
| `codex exec`를 `</dev/null` 없이 실행 | 출력 없이 멈춤 | 절차 규칙 위반. `</dev/null`을 붙인다 |
| `Broken links`가 0이 아니거나 `linked 0 source(s)`, 새 이름 충돌 | [F06 api_spec](../link-management/api_spec.md) 6절 | 에이전트 멈춤 조건. 원문을 보이고 계속할지 묻는다 |
| 이전 실행 폴더가 없음 | | 4단계 건너뜀. 보고서에 "이전 실행 없음" |

## 6. 사용자 승인 지점

코드에는 승인이 없다. `snapshot.sh`는 읽기만 한다. 승인은 에이전트 절차에 있다.

- 토큰을 쓰는 실행 테스트(`claude -p`, `codex exec` 등): 사용자가 동의할 때만. [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 6단계와 공통 규칙의 승인 지점 ⑥.
- `--prune`: STALE 목록을 보이고 승인을 받은 뒤 `install.sh --prune`. 같은 절차 6단계. 지우는 범위의 조건은 [F06 api_spec](../link-management/api_spec.md) 5.4절.
- 설치보고서 작성(7단계)은 승인이 필요 없고, 끝나면 요약과 경로를 사용자에게 알린다.
