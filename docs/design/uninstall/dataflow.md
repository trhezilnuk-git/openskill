# F08 초기화 — dataflow

## 1. 개요

- **범위**: 사용자가 설치한 것을 지우려 할 때 `uninstall.sh`가 하는 일. 에이전트가 범위를 묻고 미리 보고 승인을 받는 절차부터, 단계 1~8과 `after` 확인, 되돌리기까지.
- **시작**: "초기화 절차" 1단계(범위 묻기). **끝**: `## done fails=<n> backup=<B>`와 4단계 확인 보고.
- 앞 흐름: 설치로 만들어진 것은 [F05 dataflow](../repo-install/dataflow.md)(clone, 플러그인, 툴 디렉토리 밖 파일), [F06 dataflow](../link-management/dataflow.md)(링크와 `install-links`). `snapshot.sh`는 [F07 dataflow](../snapshot-report/dataflow.md).
- 계약(옵션, 백업 폴더, tsv 열, 문구)은 [api_spec.md](api_spec.md)에 있다. 이 문서는 순서와 분기만 적는다.

## 2. 흐름도

```mermaid
flowchart TD
  A["에이전트: 범위 묻기<br/>남길 저장소, 4개 purge 옵션"] --> B["uninstall.sh --dry-run 미리 보기"]
  B --> C{"승인?"}
  C -->|아니오| C1["끝, 아무것도 안 바뀜"]
  C -->|예| D["uninstall.sh 같은 옵션"]
  D --> E["백업 폴더 만들기<br/>snapshot.sh before, install-links.orig"]
  E --> F["단계 1: install-links의 symlink 삭제<br/>removed-links.tsv, 남길 줄만 다시 쓰기"]
  F --> G["단계 2: 실제 폴더를 files로 이동<br/>gstack, graphify, speckit, ecc. gstack 훅 제거"]
  G --> H["단계 3: 이 저장소의 Claude 플러그인 해제<br/>keep-data"]
  H --> I["단계 4: 플러그인이 남지 않은 마켓플레이스 제거"]
  I --> J5{"PURGE_UV = 1?"}
  J5 -->|예| J5a["단계 5: uv 도구 삭제"]
  J5 -->|아니오| J6
  J5a --> J6{"PURGE_STORE = 1?"}
  J6 -->|예| J6a["단계 6: works 이동<br/>keep한 clone은 남김"]
  J6 -->|아니오| J7
  J6a --> J7{"PURGE_OUTSIDE = 1?"}
  J7 -->|예| J7a["단계 7: CLAUDE.md, gstack 상태 이동<br/>keep gstack이면 gstack 상태는 남김"]
  J7 -->|아니오| J8
  J7a --> J8{"PURGE_SETUP = 1?"}
  J8 -->|예| J8a["단계 8: 전역 설정 파일 이동"]
  J8 -->|아니오| K
  J8a --> K["snapshot.sh after, summary 출력"]
  K --> L{"FAILS가 0?"}
  L -->|예| L1["종료 0"]
  L -->|아니오| L2["종료 1"]
  L1 --> M["에이전트: after와 tool-dirs 확인 보고"]
  L2 --> M
  M --> N["되돌릴 때: moved.tsv, removed-links.tsv"]
```

## 3. 단계별 입력·처리·출력

| 단계 | 입력 | 처리 (함수) | 출력 |
|------|------|-------------|------|
| 0. 범위 묻기 | 사용자 | 에이전트가 남길 저장소와 4개 purge 옵션(`제거`/`유지`)을 묻는다 | 옵션 목록 |
| 1. 미리 보기 | 옵션 | `uninstall.sh --dry-run --keep <저장소> [옵션]` | 삭제할 링크 수, 옮길 폴더, 제거할 플러그인·마켓플레이스. 아무것도 바뀌지 않음 |
| 2. 시작 | `install-links`, 현재 상태 | `B` 만들기, `snapshot.sh <B>/before`, `install-links.orig` 복사. `BASES` 계산 | `before/`, `install-links.orig` |
| 3. 링크 삭제 (단계 1) | `install-links` | `kept` 아닌 줄의 symlink를 `rm`, `removed-links.tsv`에 기록. 끝에 남길 저장소의 줄만 `install-links`에 다시 쓴다 | 지운 링크, `removed-links.tsv`, 줄이 줄어든 `install-links` |
| 4. 실제 폴더 이동 (단계 2) | `~/.claude/skills`, 각 base | `stash`: `.gstack-owned` 폴더, `gstack`, `graphify`, `speckit*`, `.specify`, `.claude/rules/ecc`를 `files/`로 `mv`. gstack 훅은 JSON을 고쳐 다시 쓴다 | `files/<경로>`, `moved.tsv`, `claude-settings.json.orig` |
| 5. 플러그인 해제 (단계 3) | `plugin_names`, `installed_plugins` | 둘의 교집합을 `act claude plugin uninstall <id> --scope <s> --keep-data` | 해제된 플러그인(데이터 보존) |
| 6. 마켓플레이스 (단계 4) | 해제한 id의 마켓플레이스, 남은 플러그인 | 남은 플러그인이 없고 `claude-plugins-official`이 아니면 `act claude plugin marketplace remove` | 제거된 마켓플레이스 |
| 7. 선택 purge (단계 5~8) | `--purge-*` 옵션 | 옵션마다 따로 검사한다(5→6→7→8 순서, 여러 개를 함께 주면 모두 실행). uv 도구 삭제, `<STORE_DIR>`(`--keep`한 clone은 남기고 나머지만)·툴 디렉토리 밖 파일(`--keep gstack`이면 `~/.gstack` 제외)·전역 설정 파일 이동 | 삭제·이동 결과, `moved.tsv` |
| 8. 마무리 | | `snapshot.sh <B>/after`, `after/summary.txt` 출력, `## done` | `after/`, 종료 코드 |
| 9. 확인 | `after/summary.txt`, `tool-dirs.tsv` | 에이전트가 남긴 항목만 있는지 본다 | 사용자 보고 |

## 4. 읽고 쓰는 파일

| 파일 | R/W/D | 단계 | 형식 원본 |
|------|-------|------|-----------|
| `$OPENSKILL_HOME/install-links` | R/W | 2, 3 | [F06 api_spec](../link-management/api_spec.md) 4.1절 |
| `install-links`의 symlink (툴 디렉토리 안) | D | 3 | [F06 api_spec](../link-management/api_spec.md) 4.4절 |
| `~/.claude/skills/gstack`, `.gstack-owned` 폴더, `<base>/.claude/skills/graphify`, `speckit*`, `<base>/.specify`, `<base>/.claude/rules/ecc` | 이동 | 4 | [F05 api_spec](../repo-install/api_spec.md) 4.4절 |
| `~/.claude/settings.json` | R/W (`.orig` 백업) | 4 | |
| `lib/repos.sh` | R (텍스트) | 5 | [F05 api_spec](../repo-install/api_spec.md) 4.5절 |
| Claude 플러그인·마켓플레이스 | D (`claude` CLI) | 5, 6 | [F05 api_spec](../repo-install/api_spec.md) 4.4절 |
| uv 도구 | D (`uv`) | 7 | 같음 |
| `<STORE_DIR>`, `~/.claude/CLAUDE.md`, `~/.gstack`, `<프로젝트>/CLAUDE.md`, 전역 설정 파일 | 이동 | 7 | 같음, [F04 api_spec](../setup-config/api_spec.md) |
| `$OPENSKILL_BACKUP/<시각>/*` | W | 2~8 | [api_spec](api_spec.md) 4.1절 |
| `before/`, `after/` | W (`snapshot.sh`) | 2, 8 | [F07 api_spec](../snapshot-report/api_spec.md) 4.1절 |

## 5. 실패 경로

| 조건 | 문구 | 결과 |
|------|------|------|
| `--keep` 값 없음, 알 수 없는 옵션 | `ERROR: --keep needs a repo name`, `ERROR: Unknown option: <arg>` | 종료 1, 아무것도 안 바뀜 |
| 스냅샷 실패 | `WARN: snapshot before failed`, `WARN: snapshot after failed` | 계속. 비교 자료가 빈다 |
| 링크 `rm` 실패 | | `FAILS` 증가. 계속. 링크가 남아 있으므로 `install-links`의 그 줄도 남긴다 |
| `install-links`의 dest가 symlink가 아님 | `  not a symlink, left as is: <dest>` | 건드리지 않고 기록 줄도 남긴다 |
| `install-links`의 dest가 없음 | `  missing: <dest>` | 할 일 없음. 기록 줄은 지운다 |
| gstack 훅 편집 실패 | `  FAIL: could not edit ~/.claude/settings.json` | `FAILS` 증가. 계속 |
| 프로젝트 범위 플러그인의 프로젝트를 못 찾음 | `  WARN: <id> (<scope>) project not found - run 'claude plugin uninstall <id> --scope <scope>' from its project root` | `FAILS` 증가. 그 프로젝트 루트에서 직접 실행 |
| `claude`·`uv` 명령 실패 | `    FAIL rc=<n>` | `FAILS` 증가. 계속 |
| 끝에 `FAILS`가 0이 아님 | `## done fails=<n> backup=<B>` | 종료 1. 에이전트는 `uninstall.log`의 `FAIL`·`WARN` 줄을 보인다 |
| dry-run | 로그는 화면뿐 | 백업 폴더 없음. 4단계(마켓플레이스)는 쓰는 중인 것도 후보로 나온다([api_spec](api_spec.md) 5.2절) |

되돌리는 방법은 [api_spec.md](api_spec.md) 4.4절: 옮긴 것은 `moved.tsv`, 지운 링크는 `removed-links.tsv`(또는 `install.sh` 재실행), gstack 훅은 `claude-settings.json.orig`. 플러그인·마켓플레이스·uv 도구는 `install.sh`를 다시 실행해야 돌아온다.

## 6. 사용자 승인 지점

코드에는 승인이 없다. `uninstall.sh`는 묻지 않고 실행한다. 승인은 에이전트 절차에 있다.

- 범위 묻기: 남길 저장소, clone(`--purge-store`)·uv 도구(`--purge-uv-tools`)·툴 디렉토리 밖 파일(`--purge-outside`)·전역 설정 파일(`--purge-setup`)을 각각 `제거`/`유지`로 묻는다. [AGENTS.md](../../../AGENTS.md) "초기화 절차" 1단계.
- 미리 보기 승인: `uninstall.sh --dry-run --keep <저장소> [옵션]` 결과를 보이고 승인을 받은 뒤 같은 옵션으로 실행한다. 같은 절차 2~3단계. 공통 규칙의 승인 지점 ⑤.
- 되돌릴 때의 확인(`moved.tsv`로 옮기기, `removed-links.tsv`로 링크 만들기)은 사용자가 요청할 때 에이전트가 수행한다. 같은 절차 4단계.
