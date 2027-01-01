# feature 목록 (feature_set)

이 문서는 openskill 설계 문서의 목록이다. feature마다 폴더 하나를 두고, 폴더 안에 `api_spec.md`(명령·옵션·환경변수·입출력 파일·종료 코드·함수 계약)와 `dataflow.md`(흐름도, 단계별 입력·처리·출력, 실패 경로, 승인 지점)를 둔다.

- 설계 문서는 **현재 코드의 동작**을 적는다. 새 기능은 설계하지 않는다. 예외: 상태가 "초안"인 feature와 다른 문서의 "구현 예정" 표시 부분은 아직 없는 계약을 적는다. 구현이 끝나면 코드 기준으로 다시 쓴다. 지금은 "초안"인 feature가 없다.
- 설치 원칙, 설치 요청 처리 절차, 초기화 절차, 도구별 경로 같은 규칙의 원본은 [AGENTS.md](../../AGENTS.md)다. 설계 문서는 규칙을 옮겨 적지 않고 AGENTS.md의 절 이름으로 링크한다.
- 코드는 줄 번호 대신 파일과 함수 이름으로 가리킨다.
- 코드와 AGENTS.md가 다르면 설계 문서에서 고치지 않는다. 차이는 "불일치"로 따로 보고한다.

## feature 표

| ID | 이름 | 폴더 | 목적 | 근거 코드 | 의존 feature | 상태 | 문서 |
|----|------|------|------|-----------|--------------|------|------|
| F01 | 전역 스킬 부트스트랩 | `bootstrap` | AGENTS.md에서 전역 스킬 `openskill`을 만들고 설치된 AI 툴의 전역 스킬 디렉토리에 링크하며, 스킬이 AGENTS.md보다 오래됐는지 알린다. 옛 이름 `openskill-install`의 링크·기록·폴더는 우리 것만 지우고 옮긴다 | `bootstrap.sh`(`tool_dirs`, `render_skill`), `install.sh`(AGENTS.md와 SKILL.md의 시각 비교), `tests/bootstrap_conflicts_test.sh`, `tests/bootstrap_rename_test.sh` | F06 | 확정 | [api_spec](bootstrap/api_spec.md) · [dataflow](bootstrap/dataflow.md) |
| F02 | 목록 문서(카탈로그) | `manifest-catalog` | 스킬·도구 목록 문서의 항목 형식, 번호·개수 규칙, 제외 목록과 이름 충돌 결정 문서의 형식을 정한다 | `manifest-skill-origin.md`, `manifest-tool-origin.md`, `manifest-by-purpose.md`, `manifest-setup.md`, `skill-excludes.md`, `skill-name-conflicts.md`, `tests/discrepancy2_test.sh`(문서 문구 검사) | 없음 | 확정 | [api_spec](manifest-catalog/api_spec.md) · [dataflow](manifest-catalog/dataflow.md) |
| F03 | 선택 화면 | `picker` | 목록 문서와 설정 파일의 체크로 `picker.html`을 만들고, 브라우저에서 고른 결과를 `picker-selection.json`으로 내보낸다 | `scripts/build-picker.py`, `picker.html`, `tests/picker_build_test.sh` | F02, F04, F05 | 확정 | [api_spec](picker/api_spec.md) · [dataflow](picker/dataflow.md) |
| F04 | 설정 파일 | `setup-config` | 전역·지역 설정 파일을 해석해 AI 툴 목록과 `저장소\|범위` 목록을 만들고, 파일별로 허용하는 범위를 검사한다 | `install.sh`(`parse_setup`, `parse_ai_tools`, `global_entries`, `project_entries`, `--project`), `scripts/selection.py`, `tests/selection_test.sh`, `tests/discrepancy2_test.sh` | F02, F03, F06 | 확정 | [api_spec](setup-config/api_spec.md) · [dataflow](setup-config/dataflow.md) |
| F05 | 저장소 설치 | `repo-install` | 저장소를 clone·갱신하고, 유형별(플러그인, 스킬 폴더, Claude 전용 설치 도구, 보류, 도구)로 설치한 뒤 링크할 스킬 폴더 목록을 넘긴다 | `lib/repos.sh`, `lib/common.sh`(`run_in`, `run`, `emit_source`), `install.sh`(항목 반복과 처리 수 검사), `tests/ensure_clone_test.sh`, `tests/plannotator_link_test.sh` | F02, F04, F06 | 확정 | [api_spec](repo-install/api_spec.md) · [dataflow](repo-install/dataflow.md) |
| F06 | 링크 관리 | `link-management` | 스킬 폴더를 툴 디렉토리에 링크하고 소유를 기록하며, 충돌·제외·STALE·prune·깨진 링크를 처리한다 | `lib/common.sh`(로그 함수, 링크 소유 함수), `lib/targets.sh`, `tests/stale_links_test.sh`, `tests/stale_links_nested_test.sh`, `tests/plannotator_link_test.sh`, `install.sh`(설치 잠금 `take_lock`, `cleanup`), `tests/lock_test.sh` | F02, F04, F05 | 확정 | [api_spec](link-management/api_spec.md) · [dataflow](link-management/dataflow.md) |
| F07 | 상태 기록과 보고 | `snapshot-report` | 설치 상태를 파일로 남겨 실행끼리 비교하고, 그 결과로 설치보고서를 쓴다 | `snapshot.sh`, `tests/discrepancy2_test.sh`, AGENTS.md "설치 요청 처리 절차" 6~7단계 | F05, F06 | 확정 | [api_spec](snapshot-report/api_spec.md) · [dataflow](snapshot-report/dataflow.md) |
| F08 | 초기화 | `uninstall` | 설치한 링크·플러그인·마켓플레이스를 지우고 실제 파일은 백업으로 옮기며, 되돌릴 기록을 남긴다 | `uninstall.sh`, `tests/uninstall_safety_test.sh`, `tests/plugin_names_test.sh`, `tests/lock_test.sh` | F05, F06, F07 | 확정 | [api_spec](uninstall/api_spec.md) · [dataflow](uninstall/dataflow.md) |
| F09 | 웹 설치 | `web-install` | 프로젝트 폴더에서 띄운 로컬 서버가 선택 화면을 내고, 화면에서 미리보기(`install.sh --dry-run`)·확인·설치·결과 확인까지 한다. 터미널 경로와 같은 설정 파일·`selection.py`·`install.sh`·잠금을 쓴다 | `scripts/serve-picker.py`, `tests/web_install_test.sh` | F03, F04, F05, F06, F07 | 확정 | [api_spec](web-install/api_spec.md) · [dataflow](web-install/dataflow.md) |
| F10 | 매일 자동 갱신 | `daily-update` | 설치된 스킬 저장소·Claude 플러그인·openskill 저장소를 매일 정한 시각에 갱신하고 바뀐 커밋을 기록한다. 새로 설치하지 않는다 | `schedule.sh`, `scripts/daily-update.sh`, `install.sh --update`, `tests/update_test.sh`, `tests/schedule_test.sh` | F01, F05, F06 | 확정 | [api_spec](daily-update/api_spec.md), [dataflow](daily-update/dataflow.md) |

의존 feature는 "이 feature가 읽거나 부르는 것을 가진 feature"다. F05와 F06은 서로 의존한다: F05가 `emit_source`로 링크할 폴더 목록 파일을 쓰고 F06이 그 파일을 읽어 링크한다. F05는 F06의 `tool_on`으로 선택된 툴을 확인한다. 각 옵션·환경변수·함수·파일은 한 feature의 `api_spec.md`에만 계약으로 적고, 그것을 쓰는 다른 feature는 링크한다.

- F03 ↔ F04는 파일 두 개가 반대 방향으로 간다. F03(`build-picker.py`)이 F04의 설정 파일을 읽고, F04(에이전트)가 F03의 `picker-selection.json`을 읽는다. 함수 호출은 없다.
- F03이 F05에 의존하는 이유는 `<OPENSKILL_STORE>/<이름>/README.md`(기본 `<저장소>/works/<이름>/`)를 읽기 때문이다(clone 읽기이며 함수 호출이 아니다).
- F09는 F03의 화면 생성(`build_payload`, `render`)과 F04의 `selection.py`를 불러 쓰고, F05의 `install.sh`와 F07의 `snapshot.sh`를 실행하며, F06이 형식을 정한 잠금을 잡는다. F04의 `selection.py apply`도 같은 잠금을 잡는다.
- F04가 F06에 의존하는 이유는 `parse_ai_tools` 검사와 `global_entries`·`project_entries`가 F06의 `die`·`warn`을 쓰기 때문이다.

## 불일치 목록

코드와 AGENTS.md, 문서끼리 다른 곳이다. 설계 문서에서는 고치지 않고 표시만 한다. 상태는 `남음`(아직 안 고쳐짐), `해결 (#8)`(1차 수정, main에 머지됨), `해결 (#9)`(2차 수정과 문서 정리), `해결 (#10)`(CRLF 수정), `해결 (#1)`(웹 설치 구현), `해결 (문서)`(코드 변경 없이 문서만 수정), `해결 (시험)`(`tests/prune_test.sh`가 확인)다. 해결된 항목은 상세 문서 8절에서 뺐고 이 표에만 남긴다. 남은 항목의 상세는 링크한 문서 8절에 있다. 새 불일치를 찾으면 다음 번호(N32부터)를 붙이고 이 표와 해당 문서 8절에 함께 적는다.

| 번호 | 한 줄 요약 | 상태 | 상세 |
|------|-----------|------|------|
| N1 | `serve-picker.py`가 AGENTS.md·README.md에 없고 현재 `picker.html`이 부르지 않는다. docstring과 `near_root`도 다르다 | 해결 (#1) | [F09](web-install/api_spec.md) |
| N2 | 환경변수 `OPENSKILL_PROJECT`가 AGENTS.md에 없다 | 해결 (#9) | [F03](picker/api_spec.md) |
| N3 | `build-picker.py`가 clone README를 `works/<이름>`에서만 읽어 `OPENSKILL_STORE`를 무시한다 | 해결 (#9) | [F03](picker/api_spec.md) |
| N4 | 체크 문법의 구현이 세 곳에서 다르다(`[ x]` 처리, 마지막 체크 사용, 우선순위) | 해결 (#9) | [F03](picker/api_spec.md), [F04](setup-config/api_spec.md) |
| N5 | `lib/repos.sh`가 clone의 SKILL.md에 reply-language 블록을 넣고 지우는 동작이 문서에 없다 | 해결 (#9) | [F05](repo-install/api_spec.md) |
| N6 | `tests/stale_links_test.sh`가 AGENTS.md "문서" 표와 "구조"에 없다 | 해결 (#9) | [F06](link-management/api_spec.md) |
| N7 | `.gitignore` 설명과 AGENTS.md의 실행 기록 위치가 다르고 옛 `logs/`·`install-report.local.md`가 남아 있다 | 해결 (#9) | [F07](snapshot-report/api_spec.md) |
| N8 | AGENTS.md는 picker JSON에 AI 툴이 있고 개수가 샘플과 같다고 하지만, 선택 불가 항목이 빠진다 | 해결 (#9) | [F03](picker/api_spec.md) |
| N9 | picker가 `manifest-by-purpose.md`와 설정 파일 전문·절대 경로까지 읽어 추적 파일 `picker.html`에 넣는다 | 해결 (#9) | [F03](picker/api_spec.md) |
| N10 | `repo_plannotator`가 `LINK_TOOLS`에서 Claude를 빼도 효과가 없어 `.claude/skills`에도 링크된다 | 해결 (#8) | [F06](link-management/api_spec.md) |
| N11 | `stale_links`가 `PROJECT_DIR` 안 다른 프로젝트의 링크를 STALE로 보고 `--prune`이 지운다 | 해결 (#8) | [F06](link-management/api_spec.md) |
| N12 | `plugin_names`가 claude-trading-skills와 plannotator의 플러그인을 뽑지 못해 초기화가 지우지 않는다 | 해결 (#8) | [F05](repo-install/api_spec.md), [F08](uninstall/api_spec.md) |
| N13 | `--keep`이 `--purge-store`와 `~/.gstack`에는 적용되지 않는다 | 해결 (#8) | [F08](uninstall/api_spec.md) |
| N14 | uninstall 단계 1이 없는 경로를 `not a symlink`로 보고하고 `rm`이 실패해도 소유 기록을 지운다 | 해결 (#8) | [F08](uninstall/api_spec.md) |
| N15 | 화면의 시작 선택이 파이썬 계산과 달라 저장소 밖 프로젝트의 지역 체크가 사라지고 허용 밖 값을 거르지 않는다 | 해결 (#9) | [F03](picker/api_spec.md) |
| N16 | AI 툴 구역이 없으면 `install.sh`는 멈추는데 샘플 설명은 "모든 툴에 설치"라고 한다 | 해결 (#9) | [F04](setup-config/api_spec.md), [F02](manifest-catalog/api_spec.md) |
| N17 | `# ` 머리 없이 `## ` 항목이 AI 툴 구역 뒤에 오면 `Unknown AI tool in setup file: 전역`으로 멈춘다 | 해결 (#9) | [F04](setup-config/api_spec.md) |
| N18 | `tool_dirs`가 Cline의 `~/.cursor/extensions`를 보지 않는다 | 해결 (#9) | [F01](bootstrap/api_spec.md) |
| N19 | 옛 위치·이름(`~/.openskill/repos`, `.install-links`, 훅 필터 `/.openskill/`)이 남아 있다 | 해결 (#9) | [F02](manifest-catalog/api_spec.md), [F07](snapshot-report/api_spec.md) |
| N20 | `ponytail`이 `manifest-by-purpose.md`의 두 카테고리에 있어 행 82개, 항목 81개다 | 해결 (#9) | [F02](manifest-catalog/api_spec.md) |
| N21 | `links missing SKILL.md`가 링크가 아닌 실제 폴더도 센다 | 해결 (#9) | [F07](snapshot-report/api_spec.md) |
| N22 | UTF-8 로캘의 bash 3.2에서 링크 충돌 시 `$CONFLICTS건`이 unbound variable 오류가 되어 안내 문구가 나오지 않는다(종료 1은 같다) | 해결 (#8) | [F01](bootstrap/api_spec.md) |
| N23 | reply-language 블록이 든 SKILL.md를 업스트림이 바꾸면 `--update-clones`의 `git pull`이 거부되어 갱신되지 않는다(경고만 나온다) | 해결 (#8) | [F05](repo-install/api_spec.md) |
| N24 | `--update-clones`에서 clone에 reply-language 블록이 든 `SKILL.md`가 없으면 `ensure_clone`의 파이프가 1을 내 `install.sh`가 문구 없이 종료 1로 멈춘다(`pull`이 성공해도 같다) | 해결 (#8) | [F05](repo-install/api_spec.md) |
| N25 | reply-language 블록을 넣고 뺄 때 SKILL.md의 CRLF 줄바꿈이 LF로 바뀌어, 업스트림이 그 파일을 바꾸면 `--update-clones`의 `git pull`이 여전히 거부된다 | 해결 (#10) | [F05](repo-install/api_spec.md) |
| N26 | 기록 파일이 없는 첫 `bootstrap.sh` 실행에서 `awk: can't open file .../install-links`가 나온다(설치 결과는 정상, 종료 0) | 해결 (시험) | [F01](bootstrap/api_spec.md) |
| N27 | 설정 파일을 에이전트가 `cp -n`으로 만든다고 적혀 있지만 실제로는 `selection.py apply`가 쓴다 | 해결 (문서) | [F04](setup-config/api_spec.md), [F02](manifest-catalog/api_spec.md) |
| N28 | AGENTS.md의 Gemini 판정에 폴더 신뢰 조건이 없어, 신뢰하지 않은 프로젝트의 지역 스킬이 정상 설치되어도 목록에 나오지 않는다 | 해결 (문서) | [F07](snapshot-report/api_spec.md) |
| N29 | 남은 스킬을 전부 `미설치`로 바꾸면 `install.sh --prune`이 `Nothing selected.`로 멈춰 링크가 남는다 | 해결 (시험) | [F04](setup-config/api_spec.md) |
| N30 | `--prune`이 Claude 플러그인을 지우지 않아, 선택에서 뺀 플러그인형 스킬이 Claude에 남는다 | 해결 (시험) | [F05](repo-install/api_spec.md) |
| N31 | `install.sh`는 저장소 폴더 안의 프로젝트를 거절하지 않는다(`selection.py`와 웹 서버는 거절한다) | 해결 (시험) | [F04](setup-config/api_spec.md) |

## 상태값

| 상태 | 뜻 | 바꾸는 사람 |
|------|----|-------------|
| 초안 | 폴더와 문서를 만드는 중이거나 아직 리뷰하지 않았다 | 작성자 |
| 리뷰 | 두 문서가 모두 있고, 기술 리뷰와 판정을 받는 중이다 | 작성자(리뷰 요청 때) |
| 확정 | 판정을 통과하고 사용자가 최종 승인했다. 코드가 바뀌면 다시 "리뷰"로 내린다 | 사용자 승인 후 |

## 새 feature 추가 절차

1. 새 스크립트·옵션·환경변수·함수·파일이 기존 feature의 목적에 들어가는지 먼저 본다. 들어가면 그 feature의 `api_spec.md`와 `dataflow.md`를 고친다.
2. 들어갈 곳이 없으면 위 표의 끝에 다음 ID(`F09`, `F10` …)로 행을 추가한다. 폴더 이름은 영어 소문자와 하이픈으로 쓰고, 기존 폴더와 겹치지 않게 한다. 상태는 "초안"으로 둔다.
3. `docs/design/<폴더>/`에 `api_spec.md`와 `dataflow.md`를 만든다. 형식은 기존 feature 문서를 따른다.
4. 다른 feature의 문서에서 옮겨 오는 계약(옵션, 파일, 함수)이 있으면 그쪽 문서에서 지우고 새 문서로 링크한다. 한 계약은 한 feature 문서에만 적는다.
5. 확인: 이 표의 폴더 집합이 `ls -d docs/design/*/`와 같고, 모든 폴더에 두 문서가 있으며, 표의 링크가 모두 열린다.
6. 저장소에 스킬·도구 항목을 추가하는 일은 feature 추가가 아니다. [AGENTS.md](../../AGENTS.md)의 "저장소 추가 절차"를 따른다.
