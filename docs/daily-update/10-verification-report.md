# 매일 자동 갱신 검증 보고서

- 날짜: 2027-01-01
- 판정: 독립 검증은 조건부 통과(CONDITIONAL). 조건이던 N1은 시험을 먼저 추가해 고쳤고, N2~N4는 안내서를 고쳤다. 고친 뒤의 독립 재검증은 하지 않았다.
- 검증한 쪽: 구현과 다른 에이전트(Sonnet). 두 번 검토했다.

## 확인한 것

| 항목 | 결과 | 근거 |
|---|---|---|
| 전체 시험 | 통과 | `tests/*_test.sh` 17개 모두 종료 0 |
| 실제 저장소 갱신 | 통과 | 격리한 HOME에서 `emilkowalski-skills`와 `impeccable`을 3개 이전 커밋으로 돌린 뒤 `install.sh --update`: 종료 0, 원격 최신 커밋과 일치, `Broken links: 0` |
| 안내서의 되돌리기 | 통과 | 같은 곳에서 `reset --keep`, `--link-only`: `Broken links: 0`, 다음 갱신에서 건너뜀 |
| macOS 문서 폴더 접근 | 전용 앱이 필요 | LaunchAgent의 `/bin/bash`는 `Operation not permitted`. 시험용 앱은 읽기·쓰기·`git`·`claude` 모두 종료 0 |

## 발견과 처리

| ID | 심각도 | 내용 | 처리 |
|---|---|---|---|
| 1 | CRITICAL | 갱신이 사용자가 고친 ECC 룰을 덮어씀 | 고침 (U7) |
| 2 | HIGH | `picker.html`이 바뀌어 있으면 openskill 저장소 갱신이 계속 실패 | 고침 (D1) |
| 3 | HIGH | 전역 스킬 선택이 없으면 매일 실패 | 고침 (U8) |
| 4 | HIGH | 초기화해도 예약이 남아 `openskill` 스킬이 되살아남 | 고침 (D6) |
| 5 | HIGH | 플러그인 갱신만 실패하면 링크가 중간 상태로 남음 | 고침 (U6) |
| 6 | MEDIUM | `OPENSKILL_HOME`, `OPENSKILL_STORE`가 예약 작업에 전달되지 않음 | 고침 (S2) |
| 7 | MEDIUM | 없는 CLI를 새로 설치할 수 있음 | 고침 (U7) |
| 8 | MEDIUM | Claude만 쓰고 설치 기록이 없는 플러그인은 갱신하지 않음 | 한계로 기록 |
| 9 | MEDIUM | 멈춘 명령에 시간 제한이 없음 | 고침 (D5) |
| N1 | HIGH | 실행을 중단해도 설치가 계속 돌고 잠금이 남음 | 고침 (D7) |
| N2 | MEDIUM | `hallmark` 같은 저장소는 안내서대로 되돌릴 수 없음 | 안내서 보완 |
| N3 | MEDIUM | 지역 스킬은 프로젝트마다 `--link-only`가 필요함 | 안내서 보완 |
| N4 | LOW | 실패와 덮어쓰기 설명이 동작과 다름 | 안내서 보완 |

## 확인하지 않은 것

- 플러그인 버전이 실제로 올라가는 경우(시험한 플러그인은 이미 최신이었다)
- gstack, spec-kit, graphify의 실제 갱신(선택되어 있지 않다)
- 오전 6시 정각의 실제 실행과 잠자기에서 깨어난 뒤의 실행
