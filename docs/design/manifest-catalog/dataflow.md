# F02 목록 문서(카탈로그) — dataflow

## 1. 개요

- **범위**: 저장소 항목 하나를 목록 문서에 더하거나 고치는 흐름과, 그 문서를 읽는 소비자(F03·F04·F05·F06)로 가는 흐름.
- **시작**: 사람 또는 에이전트가 "저장소 추가 절차"를 시작한다. **끝**: 소비자가 새 항목을 읽어 화면·설치·링크에 반영한다.
- 항목 추가 규칙은 [AGENTS.md](../../../AGENTS.md)의 "저장소 추가 절차"가 원본이다. 이 문서는 그 절차가 건드리는 파일과 어긋날 때의 실패를 적는다.
- 소비자 쪽 흐름은 [F03](../picker/dataflow.md)(화면), [F04](../setup-config/dataflow.md)(설정 해석), [F05](../repo-install/dataflow.md)(설치), [F06](../link-management/dataflow.md)(제외·충돌)에 있다.
- 계약(형식, 이름 규칙, 문구)은 [api_spec.md](api_spec.md)에 있다. 이 문서는 순서와 분기만 적는다.

## 2. 흐름도

```mermaid
flowchart TD
  A["저장소 추가 요청"] --> B{"스킬인가 도구인가"}
  B -->|스킬| C["manifest-skill-origin.md 끝에<br/>## N. 이름 항목 추가"]
  B -->|도구| D["manifest-tool-origin.md 끝에<br/>## N. 이름 항목 추가"]
  C --> E["manifest-setup.md에 같은 설명과<br/>설치 선택 블록 추가, 기본 미설치"]
  D --> E
  E --> F["manifest-by-purpose.md에<br/>카테고리 행 추가"]
  F --> G["lib/repos.sh install_repo 분기 추가<br/>도구는 repo_tool_unsupported 목록"]
  G --> H["개수 표기 맞춤<br/>AGENTS.md, README, manifest 머리글"]
  H --> I["scripts/build-picker.py<br/>picker.html 다시 만들기"]
  I --> J{"purpose 행 있음?"}
  J -->|아니오| J1["purpose에 없는 항목, 종료 1"]
  J -->|예| K["picker.html 갱신"]
  E --> L["설정 파일은 기존 설정 유지 절차로 갱신"]
  G --> M["install.sh --dry-run"]
  M --> N{"install_repo 분기 있음?"}
  N -->|아니오| N1["Unknown repo in setup file, 종료 1"]
  N -->|예| O["Processed N/N entries."]
  P["skill-excludes.md, skill-name-conflicts.md<br/>사용자 결정으로 수정"] --> Q["link_sources가 읽음<br/>skill_excluded, conflict_winner"]
```

## 3. 단계별 입력·처리·출력

| 단계 | 입력 | 처리 | 출력 |
|------|------|------|------|
| 1. 원본에 등록 | 저장소의 GitHub 설명, README, `plugin.json`, `SKILL.md` | 사람·에이전트가 `## N. <이름>`과 필드 6개를 씀 | `manifest-skill-origin.md` 또는 `manifest-tool-origin.md`의 새 항목 |
| 2. 샘플에 복사 | 1단계의 항목 | 같은 설명과 `설치 선택` 블록을 `# 스킬`의 끝(`# 도구` 앞) 또는 `# 도구`의 끝(파일 끝)에 넣음. 선택은 `[x] 미설치` | `manifest-setup.md`의 새 항목 |
| 3. 용도별 문서 | 새 이름 | 맞는 카테고리 표에 `\| 이름 \| 스킬 #N \|` 행을 추가. 카테고리가 없으면 새로 만들고 "한눈에 보기" 표에도 넣음 | `manifest-by-purpose.md`의 행 |
| 4. 스크립트 맞춤 | 새 이름 | `lib/repos.sh`에 설치 함수와 `install_repo` 분기(스킬), 또는 `repo_tool_unsupported` 목록에 이름(도구). F05 소유 | 분기 |
| 5. 개수 표기 | 새 개수 | 문서의 `#1~N`과 저장소 개수 표기를 고침 | 일치한 표기 |
| 6. 선택 화면 | 샘플, 용도별 문서, 설정 파일 | `scripts/build-picker.py` ([F03](../picker/dataflow.md)) | `picker.html`, 또는 `purpose에 없는 항목` 종료 1 |
| 7. 설치 시 해석 | 설정 파일(샘플의 복사본) | `parse_setup` → `install_repo` ([F04](../setup-config/dataflow.md), [F05](../repo-install/dataflow.md)) | 설치, 또는 `Unknown repo in setup file` 종료 1 |
| 8. 링크 시 제외·충돌 | `skill-excludes.md`, `skill-name-conflicts.md` | `link_sources` 안의 `skill_excluded`, `link_one` 안의 `conflict_winner` ([F06](../link-management/dataflow.md)) | 링크하지 않은 스킬, 충돌 승자 |

- 기존 설정 파일(전역·지역)은 새 항목을 모른다. 샘플이 바뀌면 `manifest-setup.md` 머리글의 "기존 설정 유지" 절차(백업 → 새 샘플 복사 → 이름 기준으로 체크 옮김 → `diff`)로 갱신한다. 새 항목은 미설치다.
- 제외·충돌 결정(8단계의 두 파일)은 사용자 결정이다. 에이전트가 임의로 더하거나 빼지 않는다. 바꾼 뒤 `install.sh --link-only`로 다시 링크한다.

## 4. 읽고 쓰는 파일

| 파일 | R/W/D | 단계 | 형식 원본 |
|------|-------|------|-----------|
| `manifest-skill-origin.md`, `manifest-tool-origin.md` | W (사람) | 1 | [api_spec](api_spec.md) 4.1절 |
| `manifest-setup.md` | W (사람), R (F03·에이전트) | 2, 6 | [api_spec](api_spec.md) 4.2절 |
| `manifest-by-purpose.md` | W (사람), R (F03) | 3, 6 | [api_spec](api_spec.md) 4.4절 |
| `lib/repos.sh`의 `install_repo` | W (사람) | 4 | [F05 api_spec](../repo-install/api_spec.md) |
| `skill-excludes.md` | W (사용자 결정), R (F06) | 8 | [api_spec](api_spec.md) 4.5절 |
| `skill-name-conflicts.md` | W (사용자 결정), R (F06) | 8 | [api_spec](api_spec.md) 4.6절 |
| `picker.html` | W (F03) | 6 | [F03 api_spec](../picker/api_spec.md) |
| 설정 파일(`manifest-setup.local.md`) | R (F04) | 7 | [F04 api_spec](../setup-config/api_spec.md) |

## 5. 실패 경로

| 조건 | 문구 | 결과 |
|------|------|------|
| 샘플에 있는데 `manifest-by-purpose.md`에 행이 없음 | `purpose에 없는 항목: <이름>` | `build-picker.py` 종료 1. `picker.html`은 쓰지 않음 |
| 설정 파일에 있는데 `install_repo` 분기가 없음 | `ERROR: Unknown repo in setup file: <이름>` | `install.sh` 종료 1. 앞선 항목은 이미 처리됐을 수 있다 |
| 항목 이름이 파일마다 다름(오타, 번호만 다름) | 위 두 문구 중 하나 | 위와 같음. 이름은 글자 그대로 같아야 한다([api_spec](api_spec.md) 4.3절) |
| 도구 항목을 `설치`로 체크 | `WARN: <이름>: 도구 설치는 아직 자동화되지 않음 - manifest-tool-origin.md의 설치 방법을 직접 실행` | 스크립트는 건너뜀. 에이전트가 [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 5단계로 설치 |
| 보류 항목을 체크 | `WARN: <이름>: 설치 보류 - <이유> (manifest-skill-origin.md 참고)` | 건너뜀 |
| 충돌 결정에 없는 이름이 겹침 | `WARN: CONFLICT (linked by another source): <dest>` | 링크 안 함. 에이전트가 멈추고 사용자에게 고르게 한 뒤 `skill-name-conflicts.md`에 더한다 |
| 개수·번호 표기가 어긋남 | 문구 없음 | 코드는 검사하지 않는다. [api_spec](api_spec.md) 9절 명령으로 센다 |

## 6. 사용자 승인 지점

- 코드에는 승인이 없다.
- 제외 목록과 충돌 결정을 바꾸는 것은 사용자 결정이다. 에이전트는 임의로 더하거나 빼지 않는다. 근거는 [AGENTS.md](../../../AGENTS.md) "설치 원칙" 3번(제외 스킬)과 "설치 요청 처리 절차"의 공통 규칙(멈춤 조건의 새 이름 충돌).
- 항목 추가는 사용자의 요청으로 시작한다. 절차는 [AGENTS.md](../../../AGENTS.md) "저장소 추가 절차"에 있고 그 안에 별도 승인 지점은 없다. 실제 설치 검증은 그 절차의 5번이 임시 `HOME`에서 하라고 한다.
