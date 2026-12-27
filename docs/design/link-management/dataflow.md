# F06 링크 관리 — dataflow

## 1. 개요

- **범위**: `install.sh`가 F04에서 선택 목록을 받은 뒤부터 끝까지의 링크 처리. 기록 병합 → STALE 처리 → 저장소마다 링크 → 깨진 링크 검사.
- **시작**: `install.sh` 본문의 `migrate_state` 호출. **끝**: `verify_links`의 반환값이 `install.sh`의 종료 코드가 된다.
- `bootstrap.sh`도 `migrate_state`와 `link_one`을 쓴다. 그 흐름은 [F01 dataflow](../bootstrap/dataflow.md)에 있다.
- 계약(인자, 형식, 문구)은 [api_spec.md](api_spec.md)에 있다. 이 문서는 순서와 분기만 적는다.

## 2. 흐름도

```mermaid
flowchart TD
  A["install.sh: 옵션·설정 해석 (F04)"] --> B["migrate_state<br/>옛 .install-links 병합"]
  B --> C["stale_links, stale_plugins selected<br/>기록의 링크·플러그인마다 범위 판정"]
  C -->|선택됨 또는 범위 밖| C1[줄 유지]
  C -->|선택 안 됨, 우리 symlink| C2{"PRUNE=1 이고<br/>DRY_RUN=0?"}
  C2 -->|예| C3["rm, pruned 출력, 줄 삭제"]
  C2 -->|아니오| C4["WARN: STALE 보고"]
  C -->|선택 안 됨, 남의 symlink| C5["WARN: STALE (kept, ...)"]
  C1 & C3 & C4 & C5 --> D["저장소마다: SOURCES_FILE 비우기<br/>install_repo (F05)가 emit_source"]
  D --> E{"DRY_RUN=1 또는<br/>scope=tool?"}
  E -->|예| D
  E -->|아니오| F["link_sources scope base"]
  F --> G{skill_excluded?}
  G -->|예| G1[excluded 셈, 건너뜀]
  G -->|아니오| H["kind별 디렉토리<br/>skill_link_dirs / cursor_rule_dirs"]
  H --> I["디렉토리마다 link_one"]
  I -->|새 링크·같은 대상·깨짐·자기 소유·충돌 승자| I1["ln, record_link"]
  I -->|남의 symlink| I2["WARN: CONFLICT, CONFLICTS+1"]
  I -->|실제 파일| I3["WARN: SKIP"]
  I1 & I2 & I3 & G1 --> J["linked N source(s)"]
  J --> D
  D -->|모든 저장소 끝| K{DRY_RUN=1?}
  K -->|예| K1["Dry run complete., 종료 0"]
  K -->|아니오| L["verify_links<br/>Broken links: B / Conflicts: C"]
  L -->|B=0| L1[종료 0]
  L -->|B 1 이상| L2[종료 1]
```

## 3. 단계별 입력·처리·출력

| 단계 | 입력 | 처리 (함수) | 출력 |
|------|------|-------------|------|
| 1. 기록 병합 | `<저장소>/.install-links`(있으면), `install-links` | `migrate_state`. dry-run이면 출력만 | 병합된 `install-links`, 옛 파일 삭제 |
| 2. STALE 처리 | `install-links`, 선택 목록(`global\|repo`, `local\|repo`, `global\|openskill`, `global\|openskill-install`), `HOME`, `PROJECT_DIR`, `STORE_DIR`, `PRUNE`, `DRY_RUN` | `stale_links` (api_spec 5.4절) | STALE 경고, `Stale links: S (pruned P)`. prune이면 링크 삭제와 `install-links` 재작성 |
| 3. 링크 대상 수집 | 저장소 하나, 범위, base | F05 `install_repo` → `emit_source` | `SOURCES_FILE` (`kind<TAB>repo<TAB>path<TAB>link-name`) |
| 4. 제외 | `SOURCES_FILE` 한 줄, `skill-excludes.md` | `skill_excluded` (`cursor-rule`은 보지 않음) | 건너뛸지 여부, 제외 수 |
| 5. 디렉토리 결정 | 범위, base, `kind`, `LINK_TOOLS` | `skill_link_dirs`(`skill`=1, `skill-nonclaude`=0), `cursor_rule_dirs` | 디렉토리 목록(없으면 그 줄은 세지 않음) |
| 6. 링크 | `path`, `<dir>/<link-name>`, repo, `install-links`, `skill-name-conflicts.md` | `link_one` → `link_owner`, `conflict_winner`, `record_link` | symlink, `install-links` 줄, CONFLICT·SKIP 경고, `CONFLICTS` |
| 7. 저장소 요약 | 4~6단계의 수 | `link_sources` 끝 | `linked N source(s)`, `excluded M skill(s)` |
| 8. 깨진 링크 검사 | `install-links`, `CONFLICTS` | `verify_links` (dry-run이면 실행 안 함) | `BROKEN` 경고, `Broken links: B / Conflicts: C`, 반환값 |

## 4. 읽고 쓰는 파일

| 파일 | R/W/D | 단계 | 형식 원본 |
|------|-------|------|-----------|
| `$OPENSKILL_HOME/install-links` | R/W | 1, 2, 6, 8 | [api_spec](api_spec.md) 4.1절 |
| `<저장소>/.install-links` | R/D | 1 | [api_spec](api_spec.md) 4.1절 |
| `SOURCES_FILE` (mktemp) | R | 4~7 | [F05 api_spec](../repo-install/api_spec.md) |
| `skill-excludes.md` | R | 4 | [F02 api_spec](../manifest-catalog/api_spec.md) |
| `skill-name-conflicts.md` | R | 6 | [F02 api_spec](../manifest-catalog/api_spec.md) |
| `<base>/.claude/skills/*`, `<base>/.agents/skills/*`, `~/.gemini/antigravity/skills/*`, `~/.cursor/skills/*`, `<프로젝트>/.cursor/rules/*` | W (symlink) | 6 | [api_spec](api_spec.md) 4.4절 |
| 위 디렉토리의 STALE symlink | D | 2 (`--prune`) | [api_spec](api_spec.md) 5.4절 |

## 5. 실패 경로

| 조건 | 문구 | 결과 |
|------|------|------|
| 같은 이름에 다른 저장소·외부의 살아 있는 symlink가 있고, 충돌 결정이 이 저장소가 아님 | `WARN: CONFLICT (linked by another source): <dest>` | 링크·기록 안 함. 계속 진행, `install.sh` 종료 코드는 바뀌지 않음. [skill-name-conflicts.md](../../../skill-name-conflicts.md)에 없는 이름이면 에이전트가 멈추고 묻는다 |
| 같은 이름의 실제 파일·폴더 | `WARN: SKIP (not a symlink): <dest>` | 건드리지 않음. 계속 |
| 선택하지 않은 저장소의 링크가 남음 | `WARN: STALE (<repo> not selected for <scope>): <dest>` | `--prune` 없으면 보고만. 링크는 툴에 계속 보인다 |
| STALE 링크가 이 도구가 만든 것이 아님 | `WARN: STALE (kept, not our symlink): <dest> (<repo>)` | `--prune`이어도 지우지 않음 |
| 선택한 스킬이 모두 제외됐거나 디렉토리가 없음 | `  linked 0 source(s) ...` | 계속. 에이전트 멈춤 조건에 걸린다 |
| 기록된 링크의 원본이 사라짐(clone 이동·삭제) | `WARN: BROKEN: <dest> (<repo>)`, `Broken links: <B> / ...` | `install.sh` 종료 1. 복구는 [AGENTS.md](../../../AGENTS.md) "설치 원칙" 4번(옮기면 `install.sh --link-only` 재실행) |
| 다른 프로젝트가 `PROJECT_DIR` 안에 있음 | 없음 | 하위 폴더의 링크는 범위가 없어 판정하지 않고 `--prune`도 지우지 않는다. `PROJECT_DIR` 바로 아래 `.claude/skills`·`.agents/skills`·`.cursor/skills`·`.cursor/rules`만 지역으로 본다([api_spec](api_spec.md) 5.4절) |

## 6. 사용자 승인 지점

- `--prune`: STALE 목록을 보여 주고 승인을 받은 뒤에만 `install.sh --prune`을 실행한다. 규칙은 [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 6단계, 보고 흐름은 [F07 dataflow](../snapshot-report/dataflow.md).
- 링크 자체(6단계)는 "설치 요청 처리 절차" 5단계의 dry-run 뒤 설치 승인에 포함된다. 그 흐름은 [F05 dataflow](../repo-install/dataflow.md).
- 새 이름 충돌(`CONFLICT`가 결정 문서에 없는 이름): "설치 요청 처리 절차" 공통 규칙의 멈춤 조건. 어느 쪽을 링크할지는 사용자가 정하고 [skill-name-conflicts.md](../../../skill-name-conflicts.md)에 기록한다.
