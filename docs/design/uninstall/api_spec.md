# F08 초기화 — api_spec

## 1. 개요

- **목적**: 설치한 링크·Claude 플러그인·마켓플레이스를 지우고, 실제 파일·폴더는 지우지 않고 백업으로 옮기며, 되돌릴 기록(`moved.tsv`, `removed-links.tsv`, 원본 사본)을 남긴다.
- **근거 코드**: `uninstall.sh`(전체: 함수 `log`·`kept`·`act`·`stash`·`bases`·`plugin_names`·`installed_plugins`, 단계 1~8과 after)
- **규칙 원본**: [AGENTS.md](../../../AGENTS.md)의 "초기화 절차"(범위 묻기, 미리 보기, 실행, 확인). 이 문서는 규칙을 옮기지 않고 코드가 실제로 하는 일을 적는다.
- **목록**: [feature_set.md](../feature_set.md)의 F08 행
- **흐름**: [dataflow.md](dataflow.md)

## 2. 명령과 옵션

`uninstall.sh [--dry-run] [--keep <repo>]... [--purge-store] [--purge-uv-tools] [--purge-outside] [--purge-setup]`

| 옵션 | 소유 | 하는 일 |
|------|------|---------|
| `--dry-run` | F08 | 아무것도 바꾸지 않는다. 백업 폴더도 만들지 않고, 로그 파일 대신 `/dev/null`에 쓰며, 스냅샷도 찍지 않는다. 각 단계가 할 일은 `[dry-run] ...`로 출력한다 |
| `--keep <repo>` (반복) | F08 | 그 저장소의 링크·폴더·플러그인과, `--purge-store`일 때 그 clone, `--purge-outside`일 때 `gstack`의 `~/.gstack`을 건드리지 않는다. `install_repo`의 분기 이름을 쓴다(예 `herdr`, 전역 스킬은 `openskill`. `--keep openskill`과 `--keep openskill-install`은 둘 다 새 이름과 옛 이름 기록을 함께 남긴다). 값이 없으면 `ERROR: --keep needs a repo name`, 종료 1 |
| `--purge-store` | F08(대상은 [F05](../repo-install/api_spec.md) 4.1절) | 단계 6: clone 폴더 `<STORE_DIR>`를 백업으로 옮긴다. `--keep`한 저장소의 clone이 있으면 폴더 전체 대신 나머지 항목(숨김 항목 포함)만 하나씩 옮긴다. `<STORE_DIR>` 자체가 symlink이면 `stash`가 건너뛴다 |
| `--purge-uv-tools` | F08(대상은 F05 4.4절) | 단계 5: `UV_TOOLS`의 uv 도구를 `uv tool uninstall` |
| `--purge-outside` | F08(대상은 F05 4.4절) | 단계 7: 툴 스킬 디렉토리 밖 파일(`~/.claude/CLAUDE.md`, `~/.gstack`, `<프로젝트>/CLAUDE.md`)을 옮긴다 |
| `--purge-setup` | F08(파일은 [F04](../setup-config/api_spec.md)) | 단계 8: 전역 설정 파일 `$OPENSKILL_HOME/manifest-setup.local.md`를 옮긴다. 프로젝트 설정 파일은 건드리지 않는다. 그 파일이 symlink이면(깨진 링크 포함) 링크도 끝 파일도 옮기지 않고 `symlink, not moved: <경로>` 줄을 낸다(`--dry-run`에서도, 종료 코드는 그대로) |
| 알 수 없는 옵션 | F08 | `ERROR: Unknown option: <arg>`, 종료 1 |

- 종료 코드: `FAILS`가 0이면 0, 아니면 1(`[ "$FAILS" = 0 ]`). 인자 오류는 1.
- 실행 위치와 상관없이 같은 동작이다. 대상은 `install-links`에 적힌 전역과 모든 프로젝트다.
- `--keep`은 링크 삭제(단계 1), 폴더 이동(2), 플러그인 해제(3), `--purge-store`(6), `--purge-outside`의 `~/.gstack`(7)에 모두 적용된다.
- **잠금**: `--dry-run`이 아니면 옵션 해석 바로 뒤, 백업 폴더(`B`)를 만들기 전에 `$OPENSKILL_HOME/lock/`을 잡는다(L1). 잡혀 있으면 `ERROR: 다른 설치가 실행 중 (pid <N>)`을 stderr에 쓰고 종료 1이며, 백업 폴더도 만들지 않는다. `--dry-run`은 잡지 않는다(L5, AC-L5). 형식, 죽은 잠금 정리, 놓는 규칙(`EXIT` trap, `INT`·`TERM`·`HUP`을 `exit`로 바꿈)은 [F06 api_spec](../link-management/api_spec.md) 4.5절과 같다. `uninstall.sh`는 `lib/common.sh`를 불러오지 않으므로 같은 함수를 이 파일 안에 둔다. 지금 `uninstall.sh`에는 trap이 없다.

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | F08에서의 쓰임 |
|------|------|--------|------|----------------|
| `OPENSKILL_BACKUP` | 환경변수 | `$HOME/.openskill-backup` | F08 | 백업 폴더의 부모. 실행마다 `<값>/<YYYYMMDD-HHMMSS>/` |
| `OPENSKILL_HOME` | 환경변수 | `~/.openskill` | [F04](../setup-config/api_spec.md) | `STATE_FILE`, 전역 설정 파일의 위치 |
| `OPENSKILL_STORE` | 환경변수 | `<저장소>/works` | [F05](../repo-install/api_spec.md) | `STORE_DIR`. `--purge-store`의 대상 |
| `HOME` | 환경변수 | | [F04](../setup-config/api_spec.md) | 전역 base, 옮길 경로의 기준 |
| `REPO_ROOT` | 내부 | 스크립트 폴더 | 각 스크립트 | `snapshot.sh`와 `lib/repos.sh` 위치, 프로젝트 범위 플러그인의 마지막 후보 폴더 |
| `STORE_DIR` | 내부 | `${OPENSKILL_STORE:-$REPO_ROOT/works}` | [F05](../repo-install/api_spec.md) | 단계 6 |
| `STATE_FILE` | 내부 | `$OPENSKILL_HOME/install-links` | [F06](../link-management/api_spec.md) | 단계 1이 읽고 다시 쓴다 |
| `KEEP_MARKETPLACE` | 상수 | `claude-plugins-official` | F08 | 이 마켓플레이스는 지우지 않는다 |
| `UV_TOOLS` | 상수 | `graphifyy specify-cli pr-agent` | F08 | `--purge-uv-tools`가 지우는 uv 도구 |
| `DRY_RUN`, `PURGE_STORE`, `PURGE_UV`, `PURGE_OUTSIDE`, `PURGE_SETUP` | 내부 | `0` | F08 | 옵션 값 |
| `KEEP` | 내부 | `" "` | F08 | `--keep`으로 받은 이름을 공백으로 이은 문자열(앞뒤 공백 포함). `kept`가 단어 단위로 찾는다 |
| `FAILS` | 내부 | `0` | F08 | 실패 수. 종료 코드를 정한다 |
| `B`, `LOG` | 내부 | `$OPENSKILL_BACKUP/<시각>`, `$B/uninstall.log`(dry-run이면 `/dev/null`) | F08 | 백업 폴더, 로그 파일 |
| `BASES` | 내부 | `$HOME`과 `install-links`에서 뽑은 프로젝트 루트 | F08 | 단계 1이 기록을 다시 쓰기 전에 한 번 읽는다. 로컬 설치가 쓰는 base 목록 |

## 4. 입력·출력 파일

### 4.1 백업 폴더 `$OPENSKILL_BACKUP/<YYYYMMDD-HHMMSS>/` (W)

dry-run에서는 만들지 않는다. 초 단위 이름이라 같은 초에 두 번 실행하면 같은 폴더를 쓴다.

| 경로 | 내용 | 만드는 단계 |
|------|------|-------------|
| `uninstall.log` | 실행 출력 전체(`log`가 `tee -a`) | 전부 |
| `before/`, `after/` | `snapshot.sh`의 출력 13개 | 시작 직후, 끝. 형식 원본은 [F07 api_spec](../snapshot-report/api_spec.md) 4.1절. 실패하면 `WARN: snapshot before failed`, `WARN: snapshot after failed`만 적고 계속 |
| `install-links.orig` | 지우기 전 `install-links` 복사본 | 시작 직후(파일이 있을 때) |
| `install-plugins.orig` | 지우기 전 `install-plugins` 복사본. 플러그인 제거에 성공하면 원본에서 그 줄을 뺀다(`forget_plugin`) | 시작 직후(파일이 있을 때) |
| `removed-links.tsv` | `dest<TAB>링크 대상(readlink)<TAB>repo`, 지운 링크마다 한 줄 | 단계 1 |
| `moved.tsv` | `원래 경로<TAB>백업 경로`, 옮긴 것마다 한 줄 | `stash`가 `mv`에 성공할 때마다 |
| `files/<원래 절대 경로>` | 옮긴 실제 파일·폴더 | `stash` |
| `claude-settings.json.orig` | 훅을 고치기 전 `~/.claude/settings.json` | 단계 2(gstack 훅이 있을 때만) |

### 4.2 지우는 것, 옮기는 것, 남기는 것

| 구분 | 대상 | 단계 | 조건 |
|------|------|------|------|
| **지운다** | `install-links`에 적힌 symlink | 1 | `--keep`한 저장소의 줄은 제외. symlink가 아니면 건드리지 않고 `not a symlink, left as is`, 경로가 없으면 `missing`. 지우지 못했거나 아직 남은 경로의 줄은 `install-links`에 남긴다 |
| **지운다** | `~/.claude/settings.json`의 gstack 훅(명령에 `/.claude/skills/gstack/`가 있는 것) | 2 | `--keep gstack`이면 안 함. 원본은 `claude-settings.json.orig` |
| **지운다** | `lib/repos.sh`에 적힌 Claude 플러그인(`plugin_repo` 줄, `claude-trading-skills`의 4개 팩, `plannotator`)(`claude plugin uninstall <id> --scope <s> --keep-data`) | 3 | 설치돼 있고 `--keep`하지 않은 것만 |
| **지운다** | 위 플러그인을 내려서 더 쓰는 플러그인이 없는 마켓플레이스(`claude plugin marketplace remove`) | 4 | `claude-plugins-official`은 늘 남김 |
| **지운다** | uv 도구 `graphifyy`, `specify-cli`, `pr-agent` | 5 | `--purge-uv-tools`이고 설치돼 있을 때 |
| **옮긴다** | `.gstack-owned`가 있는 `~/.claude/skills/*` 폴더와 `~/.claude/skills/gstack` | 2 | `--keep gstack`이면 안 함 |
| **옮긴다** | 각 base의 `.claude/skills/graphify` | 2 | `--keep graphify`이면 안 함 |
| **옮긴다** | `$HOME`이 아닌 base의 `.claude/skills/speckit*`와 `.specify` | 2 | `--keep spec-kit`이면 안 함 |
| **옮긴다** | 각 base의 `.claude/rules/ecc` | 2 | `--keep ECC`이면 안 함 |
| **옮긴다** | `<STORE_DIR>`(clone 전체. `--keep`한 clone이 있으면 그것만 빼고) | 6 | `--purge-store` |
| **옮긴다** | `~/.claude/CLAUDE.md`, `~/.gstack`, `$HOME`이 아닌 base의 `CLAUDE.md` | 7 | `--purge-outside`. `--keep gstack`이면 `~/.gstack`은 안 옮김 |
| **옮긴다** | `$OPENSKILL_HOME/manifest-setup.local.md` | 8 | `--purge-setup` |
| **남긴다** | `--keep`한 저장소의 링크·플러그인·폴더·clone | | |
| **남긴다** | symlink가 아닌 `install-links` 줄의 대상, symlink인 옮길 대상 | 1, `stash` | `stash`는 심볼릭 링크를 건너뛴다 |
| **남긴다** | 프로젝트 설정 파일, `install-links` 파일 자체(남긴 저장소의 줄만 남기고 다시 씀), `claude-plugins-official` 마켓플레이스, `reports/` | | |

`bases`는 `$HOME`과, `install-links`의 dest 경로에서 `/.claude/skills/`, `/.agents/skills/`, `/.cursor/rules/`, `/.cursor/skills/`, `/.gemini/antigravity/skills/` 앞을 뗀 프로젝트 루트다(`$HOME` 중복 제거). 단계 1이 파일을 다시 쓰기 전에 한 번 계산한다.

### 4.3 `plugin_names`가 읽는 `lib/repos.sh` (R, 텍스트)

`plugin_names`는 `lib/repos.sh`를 불러오지 않고 줄 끝 `\`를 이은 텍스트에서 첫 단어가 `plugin_repo`이고 4번째 단어에 `$`가 없는 줄의 2번째(저장소)와 4번째(플러그인 이름) 단어를 `repo<TAB>name`으로 뽑는다. 거기에 `for pack in <이름…>; do` 줄의 팩마다 `claude-trading-skills<TAB>trading-skills-<팩>`을 더하고, `plannotator@plannotator`가 `lib/repos.sh`에 있으면 `plannotator<TAB>plannotator`를 더한다. 형식의 원본과 "바꾸면 F08이 깨진다"는 [F05 api_spec](../repo-install/api_spec.md) 4.5절이다. F08은 아래만 읽는다: 저장소 이름이 `--keep`에 없으면 `name`이 지울 플러그인 목록에 들어가고, 설치된 플러그인 id의 `@` 앞 부분과 같아야 지운다.

### 4.4 되돌리기

지운 것과 옮긴 것을 되돌리는 방법이다. 파일 되돌리기와 링크 다시 만들기는 임시 `HOME`에서 `moved.tsv`·`removed-links.tsv`·`install-links.orig`로 확인했다.

| 되돌릴 것 | 방법 |
|-----------|------|
| 옮긴 파일·폴더 | `moved.tsv`의 각 줄(`원래 경로<TAB>백업 경로`)에서 원래 경로의 부모 폴더를 만들고 `mv <백업 경로> <원래 경로>`. 원래 경로에 이미 있으면 덮지 않는다 |
| 지운 링크 | `removed-links.tsv`의 각 줄(`dest<TAB>대상<TAB>repo`)에서 `mkdir -p $(dirname dest)`, `ln -s <대상> <dest>`. 또는 각 프로젝트 폴더에서 `<저장소>/install.sh`를 다시 실행한다(clone이 있어야 한다) |
| 링크 소유 기록 | `install-links.orig`를 `$OPENSKILL_HOME/install-links`로 복사. `install.sh`를 다시 실행하면 새로 기록되므로 필요 없을 수 있다 |
| gstack 훅 | `claude-settings.json.orig`를 `~/.claude/settings.json`으로 복사(그 뒤 바뀐 설정은 사라진다) |
| 플러그인·마켓플레이스·uv 도구 | 되돌리는 명령이 없다. `install.sh`를 다시 실행하면 플러그인(`--keep-data`로 데이터는 남아 있다), 마켓플레이스 등록, `spec-kit`·`graphify`의 uv 도구가 다시 설치된다. `pr-agent`는 이 저장소 코드가 설치하지 않으므로 [AGENTS.md](../../../AGENTS.md)의 도구 설치 절차로 다시 설치한다 |
| `--purge-store`로 옮긴 clone | `moved.tsv`로 되돌리거나, `install.sh`가 다시 받는다 |
| 전역 설정 파일 | `moved.tsv`로 되돌린다 |

## 5. 함수 계약

`uninstall.sh`는 `lib/common.sh`를 불러오지 않는다. 자기 `log`를 쓴다.

### 5.1 함수

| 함수 | 인자 | 동작·출력 |
|------|------|-----------|
| `log` | `<msg...>` | stdout에 출력하고 `$LOG`에도 덧붙인다(`tee -a`). dry-run은 `$LOG=/dev/null`이라 화면에만 나온다. [F06](../link-management/api_spec.md)의 `log`와 다르다 |
| `kept` | `<repo>` | `KEEP`에 그 이름이 단어로 있으면 참 |
| `act` | `<cmd...>` | `${ACT_DIR:-.}`에서 명령을 실행하고 기록한다. dry-run이면 `  [dry-run] (cd <dir>) <cmd>`만 출력. 아니면 `  $ (cd <dir>) <cmd>`, 출력(4칸 들여씀), 실패하면 `    FAIL rc=<n>`과 `FAILS` 1 증가. 명령의 종료 코드를 반환 |
| `stash` | `<path>` | 실제 파일·폴더(심볼릭 링크 아님)가 있을 때만: dry-run이면 `  [dry-run] move <path>`. 아니면 `files/<경로>`로 `mv`하고(`act`) 성공하면 `moved.tsv`에 한 줄 |
| `bases` | 없음 | `BASES`를 한 줄씩 출력 |
| `plugin_names` | 없음 | 4.3절. `repo<TAB>name` 줄들 |
| `installed_plugins` | 없음 | `claude`가 없으면 아무것도 안 한다. 있으면 `claude plugin list`의 `❯` 줄(id)과 그 뒤 `Scope:` 줄(scope)을 `id<TAB>scope`로 출력 |

### 5.2 단계

| 단계 | 하는 일 |
|------|---------|
| 시작 | 헤더 `# uninstall ...`와 `backup: <B>`를 출력. dry-run이 아니면 `snapshot.sh <B>/before`와 `install-links.orig` 복사 |
| 1 | `install-links`의 줄마다: `--keep`한 repo는 건너뜀. dest가 symlink면 `removed-links.tsv`에 기록하고 `rm`(실패하면 `FAILS` 증가), 경로가 있는데 symlink가 아니면 `not a symlink, left as is: <dest>`, 경로가 없으면 `missing: <dest>`. 끝에 `--keep`한 repo의 줄과, 경로가 아직 남아 있는 줄(`rm` 실패, symlink 아님)만 모아 `install-links`를 다시 쓴다(dry-run이 아닐 때) |
| 2 | `gstack` 폴더와 훅, `graphify`, `speckit*`·`.specify`, `ecc` 규칙을 4.2절대로 옮기거나 지운다 |
| 3 | `plugin_names`와 `installed_plugins`의 교집합을 `--keep-data`로 해제한다. user scope는 `$HOME`에서, 그 밖의 scope는 그 플러그인을 `<base>/.claude/settings.json`에 적은 프로젝트 루트(`BASES`의 `$HOME` 아닌 것, 마지막에 `REPO_ROOT`)에서. 못 찾으면 경고와 `FAILS` 증가 |
| 4 | 3단계에서 내린 플러그인의 마켓플레이스 중, 남은 플러그인이 없고 `claude-plugins-official`이 아닌 것을 `claude plugin marketplace remove`. 아직 쓰는 것은 `kept <m> (still used)` |
| 5 | `--purge-uv-tools`일 때 `uv tool list`에 있는 `UV_TOOLS`를 `uv tool uninstall` |
| 6 | `--purge-store`일 때 `<STORE_DIR>`를 옮긴다. `--keep`한 항목이 있으면 `<STORE_DIR>` 아래 나머지(`*`, 숨김 항목 `.[!.]*`·`..?*` 포함)를 하나씩 옮긴다 |
| 7 | `--purge-outside`일 때 `~/.claude/CLAUDE.md`, `~/.gstack`(`--keep gstack`이면 빼고), `$HOME`이 아닌 base의 `CLAUDE.md`를 옮긴다 |
| 8 | `--purge-setup`일 때 전역 설정 파일을 옮긴다 |
| after | dry-run이 아니면 `snapshot.sh <B>/after`를 찍고 `## after` 아래에 `summary.txt`를 2칸 들여 출력 |
| 끝 | `## done fails=<n> backup=<B>`. `FAILS`가 0이 아니면 종료 1 |

dry-run에서 4단계는 남은 플러그인을 조회하지 않으므로(`remaining`이 비어 있음) 쓰는 중인 마켓플레이스도 `remove` 후보로 출력한다. 실제 실행은 `kept <m> (still used)`로 남긴다.

## 6. 출력 문구와 종료 코드

별도 표시가 없으면 stdout이다(`log`). `WARN:`도 stdout에 나간다.

| 문구 | 함수·단계 | 종료 |
|------|-----------|------|
| `ERROR: --keep needs a repo name` (stderr) | 옵션 해석 | 1 |
| `ERROR: Unknown option: <arg>` (stderr) | 옵션 해석 | 1 |
| `ERROR: 다른 설치가 실행 중 (pid <N>)` (stderr) | 잠금(2절) | 1 |
| `WARN: 죽은 잠금을 치움 (pid <N>)` (stderr) | 잠금(2절) | 계속 |
| `# uninstall <시각> dry-run=<0\|1> keep=[<repo들>] store=<0\|1> uv=<0\|1> outside=<0\|1> setup=<0\|1>` | 시작 | |
| `backup: <B>` | 시작 | |
| `WARN: snapshot before failed`, `WARN: snapshot after failed` | 시작, after | 계속 |
| `## 1. symlinks recorded in <STATE_FILE>` | 1 | |
| `  not a symlink, left as is: <dest>` | 1 | 계속. 경로가 있는데 symlink가 아닐 때만 나온다 |
| `  missing: <dest>` | 1 | 계속. 경로가 없을 때. `not-symlink` 수에는 센다 |
| `  removed=<n> not-symlink=<m>` | 1 | |
| `## 2. folders made by Claude-only installers and copied rules` | 2 | |
| `  [dry-run] move <path>` | `stash` | |
| `  [dry-run] remove gstack hooks from ~/.claude/settings.json` | 2 | |
| `  removed <n> gstack hook(s) from ~/.claude/settings.json (original: claude-settings.json.orig)` | 2 | |
| `  FAIL: could not edit ~/.claude/settings.json` | 2 | `FAILS` 증가 |
| `## 3. Claude plugins (--keep-data)` | 3 | |
| `  WARN: <id> (<scope>) project not found - run 'claude plugin uninstall <id> --scope <scope>' from its project root` | 3 | `FAILS` 증가 |
| `## 4. marketplaces left without plugins (claude-plugins-official kept)` | 4 | |
| `  kept <m> (still used)` | 4 | |
| `## 5. uv tools`, `## 6. shared origin store`, `## 7. files written outside skill dirs`, `## 8. global setup file` | 5~8 | |
| `  [dry-run] (cd <dir>) <cmd>`, `  $ (cd <dir>) <cmd>`, `    FAIL rc=<n>` | `act` | 실패 시 `FAILS` 증가 |
| `## after` | after | |
| `## done fails=<n> backup=<B>` | 끝 | n이 0이면 0, 아니면 1 |

[AGENTS.md](../../../AGENTS.md) "초기화 절차" 4단계(확인)는 `after/summary.txt`와 `tool-dirs.tsv`에 남긴 항목만 있는지 본다.

## 7. 다른 feature와의 경계

| 계약 | 종류 | 방향 | 원본 문서 |
|------|------|------|-----------|
| `snapshot.sh <out-dir>`와 출력 13개 | 프로세스·파일 | F08이 `before/`, `after/`에서 부름 | 형식은 [F07 api_spec](../snapshot-report/api_spec.md), 호출 시점은 이 문서 5.2절 |
| `install-links` | 파일 | F06이 정하고 F08이 읽고 다시 씀(`install-links.orig` 백업) | [F06 api_spec](../link-management/api_spec.md) 4.1절 |
| `lib/repos.sh`의 `plugin_repo` 호출 줄 | 텍스트 | F05가 쓰고 F08의 `plugin_names`가 파싱 | [F05 api_spec](../repo-install/api_spec.md) 4.5절 |
| clone `<STORE_DIR>`, Claude 플러그인·마켓플레이스, uv 도구, 툴 디렉토리 밖 파일 | 파일 | F05가 만들고 F08이 지움·옮김 | [F05 api_spec](../repo-install/api_spec.md) 4.1절·4.4절 |
| 전역 설정 파일 | 파일 | F04의 에이전트가 쓰고 F08이 `--purge-setup`으로 옮김 | [F04 api_spec](../setup-config/api_spec.md) |
| `OPENSKILL_HOME`, `OPENSKILL_STORE` | 변수 | F04·F05가 정하고 F08이 읽음 | [F04](../setup-config/api_spec.md), [F05](../repo-install/api_spec.md) |
| `$OPENSKILL_BACKUP/<시각>/` | 파일 | F08이 만들고 사람이 되돌릴 때 읽음 | 이 문서 4.1·4.4절 |
| 범위 묻기와 승인 | 절차 | 에이전트가 범위를 묻고 dry-run 뒤 승인을 받음 | [dataflow.md](dataflow.md) 6절 |

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 이 feature의 불일치(N12·N13·N14)는 모두 해결되어 이 절에서 뺐다. 지금 이 feature에 남은 불일치는 없다.

## 9. 확인 방법

```sh
# 옵션·변수·함수 대조: 출력이 없으면 통과
for n in --dry-run --keep --purge-store --purge-uv-tools --purge-outside --purge-setup OPENSKILL_BACKUP OPENSKILL_HOME OPENSKILL_STORE \
         KEEP_MARKETPLACE UV_TOOLS FAILS KEEP BASES log kept act stash bases plugin_names installed_plugins; do
  grep -qF -- "$n" docs/design/uninstall/api_spec.md || echo "MISSING $n"; done
# 옵션 수 (기대: 6)
grep -cE '^\s+--[a-z-]+\)' uninstall.sh
# 문구 확인 (대표)
grep -nF 'not a symlink, left as is' uninstall.sh; grep -nF '## done fails=' uninstall.sh; grep -nF 'kept $m (still used)' uninstall.sh
# 시험(임시 HOME): PASS uninstall N13 N14 / PASS plugin_names N12
bash tests/uninstall_safety_test.sh
bash tests/plugin_names_test.sh
```

실제 동작은 반드시 임시 환경에서 본다: `HOME`, `OPENSKILL_HOME`, `OPENSKILL_STORE`, `OPENSKILL_BACKUP`을 `mktemp -d` 아래로 지정하고, 가짜 symlink와 `install-links`, `~/.claude/skills/gstack`, `~/.claude/CLAUDE.md` 등을 만든 뒤 `uninstall.sh --dry-run`, 이어서 같은 옵션으로 실행해 백업 폴더(4.1절)를 확인한다. 플러그인 단계는 `PATH` 앞에 `plugin list`를 흉내 내는 가짜 `claude`를 두고 본다. 실제 `HOME`에서는 실행하지 않는다. 실제 실행 승인은 [AGENTS.md](../../../AGENTS.md) "초기화 절차" 1~2단계를 따른다.
