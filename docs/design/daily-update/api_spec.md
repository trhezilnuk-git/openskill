# F10 매일 자동 갱신: 계약 (api_spec)

설치된 스킬 저장소, Claude 플러그인, openskill 저장소를 매일 정한 시각에 사람의 승인 없이 최신으로 갱신한다. 새로 설치하지는 않는다. 흐름은 [dataflow.md](dataflow.md)에 있다.

## 1. 구성

| 파일 | 역할 |
|------|------|
| `install.sh --update` | 설치된 항목만 갱신한다. 직접 실행할 수도 있다 |
| `scripts/daily-update.sh` | openskill 저장소, 전역 선택, 지역 스킬이 있는 프로젝트 순서로 갱신하고 기록한다 |
| `schedule.sh` | macOS LaunchAgent `com.openskill.daily-update`를 등록·확인·해제한다 |

## 2. `install.sh --update [--local-only]`

`--update`는 `--update-clones`를 포함한다. `--local-only`는 프로젝트 설정 파일의 지역 스킬만 처리한다.

| 대상 | 하는 일 |
|------|---------|
| clone | `git pull --ff-only`. 강제로 덮어쓰지 않는다 |
| Claude 플러그인 | `claude plugin marketplace update <마켓>` 뒤 `claude plugin update <id> --scope <범위>`. 설치되어 있지 않으면 경고하고 건너뛴다 |
| gstack | `~/.claude/skills/gstack`에서 `git pull --ff-only` 뒤 `./setup` |
| spec-kit, graphify | `uv tool upgrade`만 실행한다. `specify init`은 프로젝트 파일을 덮어쓰므로 실행하지 않는다. CLI가 없으면 설치하지 않고 건너뛴다 |
| ECC rules | 사용자가 고쳤을 수 있어 덮어쓰지 않는다 |
| 도구(`설치` 체크) | 처리하지 않는다 |

- **설치된 저장소의 기준**: clone이 있고, 해당 범위의 링크가 `install-links`에 있거나 플러그인이 `install-plugins`에 있다. 초기화가 clone을 남겨도 지운 링크가 되살아나지 않는다. gstack, spec-kit, graphify는 설치 결과 폴더로 판단한다. 기준에 맞지 않으면 `아직 설치되지 않음`을 경고하고 건너뛴다.
- **갱신 제외**: `$OPENSKILL_HOME/update-hold`에 한 줄에 하나씩 적은 저장소는 건너뛴다.
- **실패 격리**: 저장소마다 따로 실행한다. 실패한 저장소는 경고하고 다음으로 간다. 끝에 `Update failed: <이름들>`을 출력하고 종료 1을 낸다. clone은 갱신됐고 플러그인만 실패했으면 링크는 새 clone에 맞추고 실패로 보고한다.
- **링크**: 새 스킬은 링크한다. 갱신에 성공한 저장소에서 없어진 스킬은, 이 저장소의 clone을 가리키는 깨진 링크만 지우고 기록에서 뺀다. 스킬을 하나도 찾지 못하면 지우지 않는다. `--link-only`도 같은 정리를 하므로 이전 커밋으로 되돌린 뒤에 쓸 수 있다.

## 3. `scripts/daily-update.sh [--scheduled]`

| 환경변수 | 기본값 | 뜻 |
|----------|--------|----|
| `OPENSKILL_UPDATE_AT` | `06:00` | `--scheduled`가 이 시각 전이면 아무것도 하지 않는다 |
| `OPENSKILL_UPDATE_PATH` | 현재 `PATH`와 Homebrew, `~/.local/bin` | 명령을 찾을 경로 |
| `OPENSKILL_UPDATE_TIMEOUT` | `1800` | `install.sh` 한 번의 제한 시간(초). 넘으면 하위 프로세스까지 끝내고 실패로 기록한다. 실행을 중단(Ctrl-C, TERM)해도 하위 프로세스를 함께 끝낸다 |
| `OPENSKILL_UPDATE_WAIT` | `15` | 네트워크 재시도 간격(초). 최대 10번 시도한다 |

- openskill 저장소는 `main`이고 추적 파일에 변경이 없을 때만 `git pull --ff-only`한다. `picker.html`은 `/openskill`이 다시 만드는 파일이라 변경으로 보지 않고, 받기 전에 커밋된 내용으로 되돌린다. `AGENTS.md`가 설치 스킬보다 새로우면 `bootstrap.sh`를 실행한다. 설치 스킬이 지워졌으면 다시 만들지 않는다. 저장소가 바뀌었으면 새 스크립트로 이어서 실행한다.
- 직접 실행하면 성공은 종료 0, 그 밖은 1이다. `--scheduled`는 결과를 기록으로 남기고 항상 0이다.

| 결과 | 뜻 | 같은 날 다시 시도 |
|------|----|-------------------|
| `ok` | 모두 갱신했다 | 안 함 |
| `failed` | 일부가 실패했다. 나머지는 갱신했다 | 안 함 |
| `deferred` | 네트워크가 없거나 다른 설치가 실행 중이다 | 1시간 간격으로 2번 |

### 기록 (`$OPENSKILL_HOME/updates/`)

| 파일 | 형식 |
|------|------|
| `last` | `<YYYY-MM-DD> <결과> <실행 폴더>` |
| `<날짜-시각>/changes.tsv` | `이름<TAB>이전<TAB>이후`. 저장소는 커밋, 플러그인은 `plugin:<id>:<범위>`와 버전 |
| `<날짜-시각>/before.tsv`, `after.tsv` | 갱신 전후의 전체 버전 |
| `<날짜-시각>/log`, `summary.txt` | 전체 출력, 결과 한 줄 |

실행 폴더는 30일이 지나면 지운다.

## 4. `schedule.sh install [--at HH:MM] | status | run | remove`

| 명령 | 하는 일 |
|------|---------|
| `install` | 정한 시각(기본 06:00)과 그 뒤 1시간 간격 두 번을 등록한다. 시각이 이미 지났으면 바로 실행된다 |
| `status` | 등록 시각, 마지막 결과, 제외 목록을 보여 준다. 등록되지 않았으면 종료 1 |
| `run` | `daily-update.sh`를 바로 실행한다 |
| `remove` | LaunchAgent, 앱, 문서 폴더 권한을 지운다. 기록은 남긴다 |

- `$OPENSKILL_HOME/repo`가 가리키는 저장소에서만 등록한다.
- **전용 앱**: macOS는 백그라운드 `/bin/bash`의 `~/Documents` 접근을 막는다(2027-01-01 시험에서 `Operation not permitted`). 그래서 `$OPENSKILL_HOME/openskill-update.app`을 만들어 실행한다. 사용자는 이 앱에만 문서 폴더 접근을 허용한다. 앱을 다시 만들면 권한이 사라지므로 저장소 경로가 같으면 다시 만들지 않는다.
- 등록할 때 `OPENSKILL_HOME`, `OPENSKILL_STORE`가 설정되어 있으면 예약 작업에도 전달한다.
- `uninstall.sh`는 `--keep openskill`이 없으면 `schedule.sh remove`를 먼저 실행한다.
- 컴퓨터가 잠자기 중이면 깨어난 뒤, 꺼져 있으면 다음 로그인 때 실행된다.

## 5. 한계

- 외부 저장소의 새 내용을 검토 없이 적용한다. 스킬은 AI가 따르는 지시문이고 플러그인 훅은 명령을 실행한다. 기록, `update-hold`, 되돌리기로 대응하지만 미리 막지는 못한다.
- Claude 플러그인은 이전 버전으로 되돌리는 명령이 없다. `claude plugin disable`로 끈다.
- 원본이 이력을 다시 썼으면(force push) `--ff-only`가 실패한다. clone을 사람이 다시 받아야 한다.
- AI 툴이 Claude뿐이고 `install-plugins`에 기록이 없는 플러그인(직접 설치했거나 기록이 생기기 전에 설치)은 갱신하지 않고 `아직 설치되지 않음`을 경고한다.
- macOS만 지원한다.

## 6. 시험

`tests/update_test.sh`(U1~U9, D1~D7), `tests/schedule_test.sh`(S1~S4). 둘 다 임시 HOME과 가짜 `claude`·`launchctl`을 쓴다.
