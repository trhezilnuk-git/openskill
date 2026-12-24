# F07 상태 기록과 보고 — api_spec

## 1. 개요

- **목적**: 설치 상태(링크, Claude 플러그인, 툴 디렉토리, 훅 등)를 파일 13개로 남겨 실행끼리 `diff -r`로 비교하게 하고, 에이전트가 그 결과로 설치보고서를 쓴다.
- **근거 코드**: `snapshot.sh`(전체: 함수 `rel`, 출력 13개, 외부 명령 호출). 보고 절차는 코드가 아니라 [AGENTS.md](../../../AGENTS.md)의 "설치 요청 처리 절차" 공통 규칙(실행 기록)·6단계(테스트)·7단계(설치보고서)에 있다.
- **규칙 원본**: 위 절차. 이 문서는 규칙을 옮기지 않고 `snapshot.sh`가 실제로 하는 일과 보고 폴더 구성만 적는다.
- **목록**: [feature_set.md](../feature_set.md)의 F07 행
- **흐름**: [dataflow.md](dataflow.md)

## 2. 명령과 옵션

옵션은 없고 위치 인자 하나다.

| 명령 | 소유 | 하는 일 |
|------|------|---------|
| `snapshot.sh <out-dir>` | F07 | `<out-dir>`을 만들고(`mkdir -p`) 4.1절의 파일 13개를 쓴 뒤 `summary.txt` 내용을 stdout에 출력한다 |
| 인자 수가 1이 아님 | F07 | `Usage: <snapshot.sh 경로> <out-dir>`을 stderr에 쓰고 종료 1 |

- 종료 코드: 인자 오류만 1이다. 그 밖에는 외부 명령(`claude`, `uv`, `gemini`, `git`, `python3`)이 없거나 실패해도 종료 0이다(`set -uo pipefail`, `set -e` 없음). 없을 때의 동작은 5.2절.
- 부르는 곳: 에이전트("설치 요청 처리 절차" 6단계, `<저장소>/snapshot.sh <저장소>/reports/<run>/snapshot`)와 [F08](../uninstall/api_spec.md)(`uninstall.sh`가 `<백업>/before`, `<백업>/after`에서 프로세스로 호출, 출력은 버림).
- 읽기 전용이다. 링크·설정·툴 디렉토리를 바꾸지 않고 `<out-dir>`에만 쓴다.

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | F07에서의 쓰임 |
|------|------|--------|------|----------------|
| `OPENSKILL_HOME` | 환경변수 | `~/.openskill-install` | [F04](../setup-config/api_spec.md) | `STATE_FILE`의 위치 |
| `OPENSKILL_STORE` | 환경변수 | `<저장소>/works` | [F05](../repo-install/api_spec.md) | `store-repos.tsv`가 훑는 clone 폴더. 기본값의 `<저장소>`는 `snapshot.sh`가 있는 폴더다 |
| `HOME` | 환경변수 | | [F04](../setup-config/api_spec.md) | 훑는 툴 디렉토리의 기준, `rel`의 치환 대상 |
| `PATH` | 환경변수 | | | 외부 명령을 찾는다(5.2절) |
| `STATE_FILE` | 내부 | `$OPENSKILL_HOME/install-links` | [F06](../link-management/api_spec.md) | 링크 소유 기록. F07도 같은 값으로 정의한다 |
| `OUT`, `REPO` | 내부 | 인자 1, 스크립트 폴더 | F07 | 출력 폴더, 기본 clone 폴더 계산 |

## 4. 입력·출력 파일

### 4.1 출력 13개 (`<out-dir>/`, W)

경로는 `rel`로 `$HOME`을 `~`로 바꿔 쓰므로 실행 환경이 달라도 비교된다(5.1절). 열 구분은 TAB이다. 정렬(`sort`)해서 쓰므로 같은 상태면 파일이 같다.

| 파일 | 열·형식 | 만드는 방법 |
|------|---------|-------------|
| `install-links.tsv` | `dest<TAB>repo` | `install-links`에서 `herdr` 줄을 뺀 것. 형식 원본은 [F06 api_spec](../link-management/api_spec.md) 4.1절이고 F07은 이 두 열만 읽는다 |
| `links-per-repo-dir.tsv` | `repo<TAB>dest의 상위 폴더<TAB>링크 수` | `install-links.tsv`에서 dest의 마지막 경로 요소를 떼어 `repo`·폴더별로 센다 |
| `claude-plugins.tsv` | `플러그인 id<TAB>버전<TAB>scope<TAB>상태` (상태는 `Status:` 줄의 3번째 단어, 예 `enabled`) | `claude plugin list`의 `❯`, `Version:`, `Scope:`, `Status:` 줄. 내장 플러그인은 버전·scope가 빈 칸 |
| `claude-marketplaces.txt` | 마켓플레이스 이름 한 줄씩 | `claude plugin marketplace list`의 `❯` 줄 |
| `tool-dirs.tsv` | `경로<TAB>link -> <대상> 또는 dir<TAB>ok 또는 NO-SKILL.md` | 아래 디렉토리의 항목마다. 끝 열은 항목 안에 `SKILL.md` 파일이 있는지 |
| `store-repos.tsv` | `repo<TAB>짧은 해시 날짜` (예 `dd6d15a 2026-12-23`) | `<STORE>/*` 폴더마다 `git -C <폴더> log -1 --format='%h %cs'`. git 저장소가 아니면 둘째 열이 빈 칸 |
| `claude-rules.txt` | 파일 경로 한 줄씩 | `~/.claude/rules` 아래 모든 파일 |
| `claude-CLAUDE.md.txt` | `~/.claude/CLAUDE.md` 전문, 없으면 `(none)` | |
| `uv-tools.txt` | `uv tool list`에서 `-`로 시작하는 줄을 뺀 것 | |
| `claude-hooks.txt` | `이벤트<TAB>matcher<TAB>명령` | `~/.claude/settings.json`의 훅 중 명령에 `/.claude/skills/` 또는 `OPENSKILL_STORE` 경로(기본 `<저장소>/works`)가 있는 것 |
| `gstack-state.txt` | `~/.gstack`의 `ls` 결과, 폴더가 없으면 `(none)` | |
| `gemini-locations.txt` | 스킬 폴더 경로 한 줄씩 | `gemini skills list`의 `  Location:` 줄에서 끝의 `/SKILL.md`를 뗀 것 |
| `summary.txt` | 4.2절의 10줄 | 위 파일들의 개수 |

`tool-dirs.tsv`가 훑는 디렉토리: 전역 `~/.claude/skills`, `~/.agents/skills`, `~/.gemini/antigravity/skills`, `~/.cursor/skills`와, `install-links`의 dest가 `/.claude/skills/`, `/.agents/skills/`, `/.cursor/rules/` 아래인 프로젝트 루트(`$HOME` 제외)의 `.claude/skills`, `.agents/skills`. 지역 `.cursor/rules`와 프로젝트의 `.cursor/skills`는 훑지 않는다(지역 Cursor 룰 링크는 `install-links.tsv`에만 나온다).

### 4.2 `summary.txt`의 키

한 줄에 `<키>: <값>`. stdout에도 같은 10줄이 나간다.

| 키 | 값 |
|----|----|
| `links (non-herdr)` | `install-links.tsv` 줄 수 |
| `links missing SKILL.md` | `tool-dirs.tsv`에서 둘째 열이 `link -> `로 시작하고 셋째 열이 `NO-SKILL.md`인 줄 수. 링크만 세고 `SKILL.md` 없는 실제 폴더는 세지 않는다 |
| `claude plugins` | `claude-plugins.tsv` 줄 수 |
| `claude skills entries` | `tool-dirs.tsv`에서 `~/.claude/skills/`로 시작하는 줄 수 |
| `store repos` | `store-repos.tsv` 줄 수 |
| `gemini skills` | `gemini-locations.txt` 줄 수 |
| `claude rules files` | `claude-rules.txt` 줄 수 |
| `claude hooks into skills` | `claude-hooks.txt` 줄 수 |
| `uv tools` | `uv-tools.txt`의 비어 있지 않은 줄 수 |
| `~/.claude/CLAUDE.md` | `present` 또는 `none` |

### 4.3 읽는 입력 (R)

`install-links`(소유와 형식: [F06](../link-management/api_spec.md)), 전역 툴 디렉토리와 프로젝트 `.claude/skills`·`.agents/skills`(만드는 쪽: F06), clone 폴더(F05), `~/.claude/rules`·`~/.claude/CLAUDE.md`·`~/.claude/settings.json`·`~/.gstack`(Claude 전용 설치 도구가 만든다. [F05 api_spec](../repo-install/api_spec.md) 4.4절). 어느 것도 바꾸지 않는다.

### 4.4 보고 폴더 `reports/<YYYYMMDD>-<프로젝트 폴더 이름>-run<N>/` (W, 에이전트)

만드는 쪽은 스크립트가 아니라 에이전트다. `<저장소>/reports/`는 `.gitignore`가 제외한다. 구성은 [AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차"의 공통 규칙(실행 기록)이다.

| 경로 | 내용 | 만드는 단계 |
|------|------|-------------|
| `logs/` | 모든 명령 출력. `install.log`(5단계 `install.sh`), `tools.log`(5단계 도구 설치), `cli/`(6단계 확인 프롬프트의 프롬프트와 출력) | 5, 6 |
| `snapshot/` | `<저장소>/snapshot.sh` 결과(4.1절의 13개) | 6 |
| 설정 파일 사본 두 개 | 전역 `manifest-setup.local.md`, 지역 `<프로젝트>/manifest-setup.local.md` | 4~7 |
| `install-report.md` | 설치보고서 | 7 |

### 4.5 설치보고서 `install-report.md`의 구성과 판정어 (W, 에이전트)

내용은 [AGENTS.md](../../../AGENTS.md) 7단계가 정한다: 작성 일시, 설정 파일, AI 툴 확인 결과(설치됨 / 미설치 → 설치할 수 없음 / 확인할 수 없음), 항목 × 툴 표, 비교 기준 표(`snapshot/summary.txt`), 이전 실행과의 차이, 툴 디렉토리 밖 변경, 건너뛴 항목·충돌·경고 원문·결정이 필요한 항목·수동으로 할 일.

판정은 세 가지뿐이다.

| 판정 | 뜻 | 적을 것 |
|------|----|---------|
| **맞음** | 6단계에서 실제로 확인했다 | 명령과 출력 요약 |
| **틀림** | 확인했는데 실패했다 | 오류나 출력 원문 |
| **모름** | 확인할 수단이 없거나 확인하지 않았다 | 이유 |

추정으로 **맞음**을 쓰지 않는다. 명령이 성공으로 끝났다는 것만으로 로드됐다고 쓰지 않는다.

## 5. 함수 계약

### 5.1 `rel`

| 함수 | 입력 | 출력 | 부르는 곳 |
|------|------|------|-----------|
| `rel` | stdin | stdin에서 `$HOME`을 모두 `~`로 바꾼 것(`sed "s#$HOME#~#g"`). 줄 전체에 적용되므로 `link -> <대상>`의 대상도 바뀐다 | `snapshot.sh` 안의 파이프 5곳(경로가 들어가는 `install-links.tsv`, `tool-dirs.tsv`, `claude-rules.txt`, `claude-hooks.txt`, `gemini-locations.txt`) |

### 5.2 외부 명령과 없을 때의 동작

| 명령 | 쓰는 파일 | 없거나 실패할 때 |
|------|-----------|------------------|
| `claude` | `claude-plugins.tsv`, `claude-marketplaces.txt` | `2>&1`로 받아 awk·grep이 거르므로 두 파일이 빈다. 종료 코드에 영향 없음 |
| `uv` | `uv-tools.txt` | stderr를 버려서 빈 파일 |
| `gemini` | `gemini-locations.txt` | stderr를 버려서 빈 파일 |
| `git` | `store-repos.tsv`의 둘째 열 | stderr를 버려서 빈 칸 |
| `python3` | `claude-hooks.txt` | `python3: command not found`가 stderr에 나오고 파일이 빈다. `settings.json`이 없거나 JSON이 아니면 훅 0개로 처리한다 |

## 6. 출력 문구와 종료 코드

| 문구 | 스트림 | 종료 |
|------|--------|------|
| `Usage: <snapshot.sh 경로> <out-dir>` | stderr | 1 |
| `summary.txt`의 10줄(4.2절) | stdout | 0 |

[AGENTS.md](../../../AGENTS.md) 6단계의 `tool-dirs.tsv`·`links-per-repo-dir.tsv`·`claude-plugins.tsv`·`gemini-locations.txt` 판정과, 보고서 비교 기준 표(`snapshot/summary.txt`)가 이 파일들을 읽는다.

## 7. 다른 feature와의 경계

| 계약 | 종류 | 방향 | 원본 문서 |
|------|------|------|-----------|
| `snapshot.sh <out-dir>`와 출력 13개 | 프로세스·파일 | F07이 만들고 F08이 `before/`, `after/`에서 부름 | 이 문서 2절·4.1절. 언제 부르는지는 [F08 api_spec](../uninstall/api_spec.md) |
| `install-links` | 파일 | F06이 정하고 F07이 읽음(herdr 제외) | [F06 api_spec](../link-management/api_spec.md) 4.1절 |
| clone 폴더 | 파일 | F05가 만들고 F07이 읽음 | [F05 api_spec](../repo-install/api_spec.md) 4.1절 |
| 툴 디렉토리 밖 파일(`claude-rules.txt` 등) | 파일 | F05의 설치 도구가 만들고 F07이 읽음 | [F05 api_spec](../repo-install/api_spec.md) 4.4절 |
| `OPENSKILL_HOME`, `HOME` | 변수 | F04가 정하고 F07이 읽음 | [F04 api_spec](../setup-config/api_spec.md) |
| `--prune` 승인과 보고 | 절차 | 에이전트가 STALE 목록을 보이고 승인을 받음 | [dataflow.md](dataflow.md) 6절 |

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 이 feature의 불일치(N7·N19·N21)는 모두 해결되어 이 절에서 뺐다. 지금 이 feature에 남은 불일치는 없다.

## 9. 확인 방법

```sh
# 출력 13개가 나오는지: 임시 폴더에서만 실행한다. 출력: 13
T=$(mktemp -d); HOME=$T/home OPENSKILL_HOME=$T/oh OPENSKILL_STORE=$T/store ./snapshot.sh $T/out >/dev/null; ls $T/out | wc -l
# 인자 오류: 종료 1과 Usage
./snapshot.sh; echo "rc=$?"
# 같은 상태에서 두 번 찍으면 같다
HOME=$T/home OPENSKILL_HOME=$T/oh OPENSKILL_STORE=$T/store ./snapshot.sh $T/out2 >/dev/null; diff -r $T/out $T/out2 && echo identical
# 함수·변수 대조: 출력이 없으면 통과
for n in rel OPENSKILL_HOME OPENSKILL_STORE STATE_FILE; do grep -qw "$n" docs/design/snapshot-report/api_spec.md || echo "MISSING $n"; done
# 출력 파일 13개 이름이 문서에 모두 있는지
for f in install-links.tsv links-per-repo-dir.tsv claude-plugins.tsv claude-marketplaces.txt tool-dirs.tsv store-repos.tsv \
         claude-rules.txt claude-CLAUDE.md.txt uv-tools.txt claude-hooks.txt gstack-state.txt gemini-locations.txt summary.txt; do
  grep -qF "$f" docs/design/snapshot-report/api_spec.md || echo "MISSING $f"; done
```

시험: `bash tests/discrepancy2_test.sh`가 `links missing SKILL.md`가 링크만 세는지, 훅 필터가 `OPENSKILL_STORE`를 따르는지 확인한다(`PASS discrepancy2 N16 N17 N18 N19 N20 N21`).

링크가 있는 상태를 보려면 임시 `HOME` 아래에 가짜 clone(`<store>/<repo>/<폴더>/SKILL.md`)과 symlink, 그리고 `install-links`(`dest<TAB>repo`)를 만들어 위 명령을 실행한다. 깨진 링크, `SKILL.md` 없는 실제 폴더, `herdr` 줄을 섞으면 `tool-dirs.tsv`의 `NO-SKILL.md`와 `links (non-herdr)`를 볼 수 있다. `snapshot.sh`는 읽기만 하므로 실제 HOME에서도 안전하지만, 재현은 임시 HOME에서 한다.
