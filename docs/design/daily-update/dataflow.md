# F10 매일 자동 갱신: 데이터 흐름 (dataflow)

계약은 [api_spec.md](api_spec.md)에 있다.

```mermaid
flowchart TD
  L[LaunchAgent 06:00, 07:00, 08:00, 로그인] --> A[openskill-update.app]
  A --> D{daily-update.sh --scheduled<br/>시각이 됐고 오늘 안 했나}
  D -- 아니오 --> Z[끝]
  D -- 예 --> N{네트워크}
  N -- 없음 --> F[deferred]
  N -- 있음 --> B[before.tsv 기록]
  B --> S[openskill 저장소 pull<br/>바뀌면 bootstrap 후 새 스크립트로 계속]
  S --> G[install.sh --update<br/>전역 선택]
  G --> P[install.sh --update --local-only<br/>프로젝트마다]
  P --> C[after.tsv, changes.tsv]
  C --> R[ok 또는 failed 기록, 알림]
  G -- 잠금 사용 중 --> F
```

## 저장소 하나의 갱신

```mermaid
flowchart TD
  H{update-hold에 있나} -- 예 --> X[건너뜀]
  H -- 아니오 --> I{설치 기록이 있나}
  I -- 아니오 --> X
  I -- 예 --> P[git pull --ff-only]
  P -- 실패 --> W[기존 clone 유지<br/>Update failed에 추가]
  P -- 성공 --> U[플러그인 갱신]
  U -- 실패 --> W
  U -- 성공 --> L[새 스킬 링크<br/>사라진 스킬의 링크 삭제]
```

## 읽고 쓰는 데이터

| 데이터 | 읽기 | 쓰기 |
|--------|------|------|
| `manifest-setup.local.md` (전역, 프로젝트) | 선택과 AI 툴 | 안 함 |
| `install-links` | 설치 여부, 프로젝트 목록 | 새 링크 추가, 사라진 링크 제거 |
| `install-plugins` | 설치 여부, 프로젝트 목록 | 안 함 |
| `update-hold` | 제외할 저장소 | 안 함 (사용자가 쓴다) |
| `updates/` | 오늘 결과 | 실행 기록 |
