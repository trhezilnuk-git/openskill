# 10 검증 결과 리포트: openskill 격리 설치 테스트와 가이드

- 작성: Opus 5.6(독립 재검증은 Sonnet 5.6) · 2026-12-27
- 상태: 완료 기준 통과
- 앞 산출물: 없음. 검증 방법은 [계획 파일](pctf-prompt-plan.md)의 최적화 프롬프트에 있다
- 태스크: S10-1, S10-2, S10-3

## 1. 판정

**PASS**

설치부터 초기화까지 정상 동작하고 실제 HOME은 바뀌지 않았다. 독립 검증이 문서에서 찾은 9건을 반영했고, 스크립트와 `AGENTS.md`의 문제 5건도 사용자 승인을 받아 수정했다.

| 구분 | 수 |
|---|---|
| 확인한 항목 | 14 |
| 통과 | 14 |
| 실패 | 0 |
| 확인하지 못함 | 5절 참고 |

## 2. 항목별 결과

환경: macOS, 커밋 `17ee294`(VER-014는 그 위에 수정한 스크립트), AI 툴 Claude·Codex·Gemini·Antigravity·Cursor(VER-012는 Codex만, VER-014는 Claude·Codex만). 모든 설치 명령은 `.venv/box*` 안의 가짜 `HOME`으로 실행했다. 로그는 `.venv/box*/logs/`에 있으며 git에는 올라가지 않는다.

| ID | 결과 | 실행한 것 | 증거 |
|---|---|---|---|
| VER-001 | 통과 | `bootstrap.sh`, `install.sh --dry-run` | 종료 0, 로그에 상자 밖 경로 0건 |
| VER-002 | 통과 | `selection.py check`, `apply` | `OK 82 items (스킬 52, 도구 30)`, 설정 파일 2개 생성 |
| VER-003 | 통과 | `install.sh`(archify·hallmark·superpowers 전역, diagram-design 지역) | `Processed 4/4 entries.`, `Broken links: 0 / Conflicts: 0` |
| VER-004 | 통과 | `install.sh` 재실행 뒤 `snapshot.sh` 비교 | `diff -r` 차이 없음 |
| VER-005 | 통과 | archify를 빼고 `install.sh` | `Stale links: 4 (pruned 0)` |
| VER-006 | 통과 | `install.sh --prune` | 링크 4개 삭제, 남은 STALE 없음 |
| VER-007 | 통과 | `uninstall.sh --purge-store --purge-setup` | `removed=55`, `done fails=0`, 남은 링크 0 |
| VER-008 | 통과 | `gemini skills list` | 전역 18개 표시. 지역 스킬은 폴더를 신뢰한 뒤 표시 |
| VER-009 | 통과 | `tests/*_test.sh` 14개 | 모두 종료 0 |
| VER-010 | 통과 | 실제 HOME의 스킬 링크, 플러그인, 설정 파일 해시 비교 | `diff -r` 차이 없음 |
| VER-011 | 통과 | 새 상자에서 전체 순서를 Sonnet 5.6이 다시 실행 | 16단계 모두 종료 0, 같은 결과 |
| VER-012 | 통과 | 독립 검증 뒤 고친 직접 설치 순서와 `uninstall.sh --keep openskill` | `Processed 2/2 entries.`, 도우미만 남음 |
| VER-013 | 통과 | `docs/guide/build.py --check`, 헤드리스 Chrome | `OK 9 files up to date`, 외부 요청 0건, Markdown은 버튼을 눌러야 표시 |
| VER-014 | 통과 | 결함 수정 뒤 `tests/*_test.sh` 15개(새 `prune_test.sh` 포함), 상자에서 실제 `claude` CLI로 `install.sh --prune` | 모두 종료 0. 링크 15개와 superpowers 플러그인 제거, 직접 설치해 둔 플러그인은 남음 |

## 3. 발견한 결함

상세와 재현 방법은 [기능 목록의 불일치 목록](../design/feature_set.md)과 `tests/prune_test.sh`에 있다.

| ID | 심각도 | 위치 | 재현 방법 | 조치 | 상태 |
|---|---|---|---|---|---|
| DEF-001 (N29) | 중 | `install.sh`의 `Nothing selected.` 검사 | 스킬을 전부 `미설치`로 바꾸고 `install.sh --prune` | `--prune`이면 빈 선택도 허용 | 수정됨 |
| DEF-002 (N31) | 중 | `install.sh`의 프로젝트 폴더 처리 | 저장소 폴더에서 지역 스킬을 체크하고 `./install.sh` | 저장소 폴더와 그 아래를 거절 | 수정됨 |
| DEF-003 (N30) | 중 | `install.sh --prune` | superpowers를 빼고 `--prune` 뒤 `claude plugin list` | 설치한 플러그인을 `install-plugins`에 기록하고 `--prune`이 제거 | 수정됨 |
| DEF-004 (N28) | 하 | `AGENTS.md` 설치 요청 처리 절차 6단계 | 신뢰하지 않은 폴더에서 `gemini skills list` | 신뢰하지 않은 폴더는 "모름"으로 판정하고 안내 | 수정됨 |
| DEF-005 (N26) | 하 | `bootstrap.sh`의 옛 이름 정리 반복문 | 빈 HOME에서 `bootstrap.sh` | 기록 파일이 있을 때만 읽음 | 수정됨 |
| DEF-006 (N27) | 하 | 설계 문서 F02, F04 | 문서와 `selection.py apply` 대조 | 문장 수정 | 수정됨 |

## 4. 재검증 이력

| 회차 | 날짜 | 판정 | 바뀐 것 |
|---|---|---|---|
| 1 | 2026-12-27 | CONDITIONAL | 독립 검증이 문서 지적 9건을 냄 |
| 2 | 2026-12-27 | CONDITIONAL | 9건을 반영하고, 바뀐 직접 설치 순서를 만든 쪽이 다시 실행함. 독립 검증을 다시 받지는 않음 |
| 3 | 2026-12-27 | PASS | 결함 5건을 수정함. 코드 리뷰 지적 2건(직접 설치한 플러그인 보호, 기록 보존)도 반영함 |

## 5. 확인하지 못한 것

- AI가 대화에서 스킬을 실제로 쓰는지: 토큰을 쓰는 테스트는 범위 밖이다.
- AI 대화형 설치와 웹 화면의 버튼 조작: 웹은 서버 시작과 기존 `web_install_test.sh`로만 확인했다.
- `--update-clones`, `claude` CLI가 없는 환경, macOS가 아닌 환경.

## 6. 완료 기준 점검

- [x] 모든 VER 항목이 2절 표에 있다(09 단계는 제외했고 승인된 프롬프트를 기준으로 했다)
- [x] 모든 결과에 실제로 실행한 것과 증거가 있다
- [x] 판정이 완료 기준과 맞는다
- [x] 최종 판정이 FAIL이 아니다
