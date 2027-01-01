# openskill 안내

AI 코딩 툴 여러 개에 같은 스킬을 한 번에 설치하는 방법과, 그 안에서 일어나는 일을 설명합니다.

## 1. openskill이 하는 일

### 한 문장으로

스킬 원본을 한 곳에 받아 두고, 고른 AI 툴의 스킬 폴더마다 **바로가기(심볼릭 링크)** 를 만듭니다.

- **스킬**: AI가 읽고 따르는 작업 설명서입니다. `SKILL.md` 파일이 든 폴더 하나가 스킬 하나입니다.
- **링크**: 파일을 복사하지 않고 원본을 가리키는 바로가기입니다. 원본을 고치면 링크한 모든 툴에 바로 반영됩니다.
- 대상 툴은 Claude, Codex, Gemini, Antigravity, Cline, Cursor입니다.

### 먼저 알아 둘 말

| 말 | 뜻 |
|---|---|
| 전역 | 내 컴퓨터의 모든 프로젝트에서 씁니다 |
| 지역 | 설치를 실행한 프로젝트에서만 씁니다 |
| 미설치 | 설치하지 않습니다(기본값) |
| 도구 | 스킬이 아닌 별도 프로그램입니다. `install.sh`는 도구를 설치하지 않습니다 |
| STALE | 선택에서 뺐는데 아직 남아 있는 링크입니다 |

## 2. 준비

### 필요한 프로그램 확인하기

**왜 하나:** 하나라도 없으면 설치가 중간에 멈춥니다.

**할 일:** 터미널에서 실행합니다.

```bash
command -v bash git python3
```

**되면 보이는 것:** 경로 세 줄이 나옵니다. 일부 스킬은 `uv`나 Node.js도 필요합니다.

### 저장소 받기

**왜 하나:** 스킬 원본도 이 폴더 안의 `works/`에 저장됩니다. 나중에 옮기면 링크가 끊어지므로 오래 둘 자리를 고릅니다.

**할 일:**

```bash
git clone https://github.com/trhezilnuk-git/openskill.git
```

**되면 보이는 것:** `openskill` 폴더가 생깁니다.

## 3. 처음 한 번 설치

### 설치 도우미 넣기

**왜 하나:** `openskill`이라는 도우미 스킬이 있어야 어느 프로젝트에서든 AI에게 설치를 부탁할 수 있습니다.

**할 일:** 받은 폴더에서 AI 툴을 열고 `스킬 설치해줘`라고 말합니다. 직접 하려면 다음을 실행합니다.

```bash
cd openskill
./bootstrap.sh --dry-run
./bootstrap.sh
```

**되면 보이는 것:** 설치된 AI 툴마다 `linked .../skills/openskill` 줄이 나옵니다.

## 4. 프로젝트에 스킬 설치

### AI에게 부탁하기

**왜 하나:** 고르기, 미리보기, 확인까지 AI가 순서대로 안내합니다.

**할 일:** 스킬을 쓸 **프로젝트 폴더**에서 AI 툴을 열고 `/openskill` 또는 `스킬 설치해줘`라고 말합니다.

1. AI가 설치된 AI 툴을 확인합니다.
2. 고르는 화면이 열리면 항목마다 전역, 지역, 미설치를 고릅니다.
3. **이 선택으로 설치**를 누릅니다. 이 버튼은 `picker-selection.json`만 내려받습니다.
4. AI에게 내려받았다고 알리고, 선택 표와 미리보기를 확인한 뒤 승인합니다.

**되면 보이는 것:** `Broken links: 0`이 나오고, openskill 폴더의 `reports/`에 설치보고서가 생깁니다.

### 명령으로 직접 하기

**왜 하나:** AI 없이 설치하거나 자동화할 때 씁니다.

**할 일:** openskill 폴더가 아니라 **스킬을 쓸 프로젝트 폴더**에서 합니다. `R`에는 받은 저장소의 경로를 넣습니다.

```bash
cd /path/to/project
R=/path/to/openskill
cp -n $R/manifest-setup.md ~/.openskill/manifest-setup.local.md
cp -n $R/manifest-setup.md manifest-setup.local.md
```

두 파일을 열어 고를 항목의 `[ ]`를 `[x]`로 바꾸고, 그 항목의 `미설치` 체크는 지웁니다. 전역 스킬과 AI 툴은 첫 번째 파일에, 지역 스킬은 두 번째 파일에 체크합니다. 저장한 뒤 설치합니다.

```bash
$R/install.sh --dry-run
$R/install.sh
```

**되면 보이는 것:** `Processed N/N entries.`와 `Broken links: 0 / Conflicts: 0`이 나옵니다.

## 5. 웹으로 설치

### 브라우저에서 고르고 설치하기

**왜 하나:** AI나 설정 파일 편집 없이, 바뀔 내용을 표로 보고 설치할 수 있습니다.

**할 일:** 프로젝트 폴더에서 서버를 켭니다.

```bash
python3 /path/to/openskill/scripts/serve-picker.py
```

1. 출력된 줄에서 `open:` 뒤의 파일을 `open <파일>`로 엽니다.
2. AI 툴과 스킬을 고르고 **미리보기**를 누릅니다.
3. 표가 맞으면 **이대로 설치**를 누릅니다.
4. 끝나면 터미널에서 `Ctrl-C`로 서버를 끕니다.

**되면 보이는 것:** 화면에 성공, 확인 필요, 실패 중 하나가 나옵니다. 서버는 내 컴퓨터(`127.0.0.1`)에서만 열립니다. 포트가 사용 중이면 `--port 8800`처럼 바꿉니다. 미리보기를 취소하면 설정 파일이 이전으로 돌아갑니다.

### 웹에서 할 수 없는 일

gstack, spec-kit, graphify 설치, 도구 설치, 원본 최신화(`--update-clones`), 남은 링크 지우기(`--prune`), 초기화는 AI나 명령으로 합니다.

## 6. 동작 원리

### 전체 구성

![전체 구성도: 선택이 설정 파일 두 개에 저장되고, install.sh가 원본을 받아 툴 폴더에 링크한다](fig-overview.ko.svg)

설정 파일이 두 개인 이유는 범위가 다르기 때문입니다. 전역 파일은 모든 프로젝트가 함께 쓰고, 지역 파일은 그 프로젝트에만 있습니다.

기능별 상세 설계는 [기능 목록](../design/feature_set.md)에서 찾을 수 있습니다.

### 설치할 때 데이터가 흐르는 순서

![데이터 흐름도: 선택, 설정 파일, 원본 받기, 링크, 기록, 검사 순서](fig-flow.ko.svg)

| 단계 | 읽는 것 | 만드는 것 | 상세 설계 |
|---|---|---|---|
| 선택 | `picker.html` | `picker-selection.json` | [선택 화면](../design/picker/dataflow.md) |
| 설정 | `picker-selection.json` | 설정 파일 두 개 | [설정 파일](../design/setup-config/dataflow.md) |
| 원본 받기 | 설정 파일 | `works/<저장소>` | [저장소 설치](../design/repo-install/dataflow.md) |
| 링크 | 스킬 폴더 목록 | 툴 폴더의 링크 | [링크 관리](../design/link-management/dataflow.md) |
| 기록과 검사 | 만든 링크 | `~/.openskill/install-links`, 깨진 링크 수 | [상태 기록](../design/snapshot-report/dataflow.md) |

### 전역과 지역 링크

![링크 구조: 원본 하나를 전역은 홈 폴더의 툴 폴더가, 지역은 프로젝트의 툴 폴더가 가리킨다](fig-links.ko.svg)

| 툴 | 전역 폴더 | 지역 폴더 |
|---|---|---|
| Claude | `~/.claude/skills` | `.claude/skills` |
| Codex, Cline, Gemini | `~/.agents/skills` | `.agents/skills` |
| Cursor | `~/.cursor/skills` | `.agents/skills` |
| Antigravity | `~/.gemini/antigravity/skills` | `.agents/skills` |

폴더를 함께 쓰는 툴은 스킬도 함께 봅니다. 예를 들어 Codex만 골라도 Gemini에 같은 스킬이 보입니다.

### Claude 플러그인은 다르게 설치됩니다

superpowers 같은 플러그인형 저장소는 Claude에 `claude plugin install`로 들어갑니다. Claude가 따로 복사본을 만들기 때문에, `works/`의 원본을 고쳐도 Claude에는 반영되지 않습니다. 다른 툴은 원본을 링크합니다.

### 설치 상태가 바뀌는 과정

![상태 변화: 미설치에서 설치됨, 선택에서 빼면 STALE, prune으로 정리되고, 초기화하면 백업으로 옮겨진다](fig-states.ko.svg)

선택에서 빼도 링크가 바로 지워지지는 않습니다. STALE로 알려 주기만 하고, `--prune`을 실행해야 지웁니다.

## 7. 갱신과 삭제

### 스킬 원본 최신화

**왜 하나:** 원본은 처음 받은 상태로 남아 있습니다. 최신 내용은 직접 받아야 합니다.

**할 일:** 프로젝트 폴더에서 실행합니다.

```bash
$R/install.sh --dry-run --update-clones
$R/install.sh --update-clones
```

**되면 보이는 것:** `Broken links: 0`이 나옵니다.

### 매일 자동 갱신

![자동 갱신 흐름도: 매일 6시에 openskill 저장소, 스킬 원본과 플러그인을 차례로 갱신하고 결과를 기록해 알린다](fig-update.ko.svg)

**왜 하나:** 등록해 두면 매일 오전 6시에 openskill 저장소, 설치한 스킬의 원본, Claude 플러그인을 묻지 않고 최신으로 바꿉니다. macOS에서만 됩니다.

**할 일:** 한 번만 등록합니다. 시각은 `--at 07:30`처럼 바꿀 수 있습니다.

```bash
$R/schedule.sh install
$R/schedule.sh status
```

오늘 6시가 지났으면 바로 첫 갱신이 시작됩니다. `openskill-update`가 문서 폴더에 접근하려 한다는 창이 나오면 **허용**을 누릅니다.

**되면 보이는 것:** `등록됨: 매일 06:00`이 나오고, 갱신이 끝나면 `12개 갱신` 같은 알림이 뜹니다. 잠자기 중이었으면 깨어난 뒤, 꺼져 있었으면 다음 로그인 때 실행됩니다.

| 하고 싶은 일 | 명령 |
|---|---|
| 지금 바로 갱신 | `$R/schedule.sh run` |
| 마지막 결과 보기 | `$R/schedule.sh status` |
| 자동 갱신 끄기 | `$R/schedule.sh remove` |

새로 설치하지는 않습니다. 하나가 실패해도 나머지는 계속 갱신하고, 받지 못한 저장소는 이전 상태로 남습니다. 직접 고친 스킬 파일은 덮어쓰지 않습니다.

**주의:** 다른 사람이 바꾼 지시문과 자동 실행 훅이 검토 없이 들어옵니다. 걱정되는 저장소는 아래 방법으로 빼 두세요.

### 갱신 되돌리기

**왜 하나:** 갱신한 뒤 스킬이 이상해졌을 때 이전 내용으로 돌립니다.

**할 일:** 기록에서 이전 커밋(두 번째 칸)을 찾고, 그 저장소를 갱신에서 뺀 뒤 되돌립니다. 아래는 `impeccable`을 되돌리는 예입니다.

```bash
cat ~/.openskill/updates/*/changes.tsv
echo impeccable >> ~/.openskill/update-hold
git -C $R/works/impeccable reset --keep <이전 커밋>
$R/install.sh --link-only
```

지역으로 설치한 스킬이면 마지막 명령을 그 스킬을 쓰는 프로젝트 폴더마다 실행합니다.

**되면 보이는 것:** `Broken links: 0`이 나오고, 다음 갱신부터 `update-hold에 있어 건너뜀`으로 기록됩니다. 다시 갱신하려면 `update-hold`에서 그 줄을 지웁니다.

`reset`이 실패하면 그 폴더에 고친 파일이 있다는 뜻입니다. `git -C $R/works/impeccable diff`로 확인합니다. `hallmark` 같은 일부 저장소에는 openskill이 `reply-language` 문단을 넣어 둡니다. 바뀐 것이 그 문단뿐이면 `git -C $R/works/hallmark checkout -- .`로 지우고 `reset`부터 다시 합니다. 문단은 `--link-only`가 다시 넣습니다. Claude 플러그인은 이 방법으로 되돌아가지 않으므로 `claude plugin disable <이름>`으로 끕니다.

### 고른 스킬 빼기

**왜 하나:** 남은 링크도 툴에는 스킬로 보입니다.

**할 일:** 설정 파일에서 그 항목을 `미설치`로 바꾸고 실행합니다.

```bash
$R/install.sh
$R/install.sh --prune
```

**되면 보이는 것:** 첫 명령은 `STALE` 줄로 지울 링크를 알려 주고, 두 번째 명령은 `pruned` 줄로 지운 링크와 Claude 플러그인을 알려 줍니다. 남은 스킬을 전부 뺐다면 첫 번째 명령은 `Nothing selected.`로 멈추므로 `--prune`만 실행합니다.

`--prune`은 `install.sh`가 설치하고 기록한 플러그인만 지웁니다. 직접 설치한 플러그인이나 이 기능이 생기기 전에 설치한 플러그인은 `claude plugin uninstall <이름>`으로 지웁니다.

### 모두 지우기

**왜 하나:** 처음부터 다시 설치하거나 더 쓰지 않을 때 씁니다. **모든 프로젝트의 링크**가 대상입니다.

**할 일:** 미리보기로 지울 목록을 확인한 뒤 실행합니다.

```bash
$R/uninstall.sh --dry-run
$R/uninstall.sh
```

**되면 보이는 것:** `done fails=0 backup=...`이 나옵니다. 되돌릴 기록은 `~/.openskill-backup/`에 남습니다.

설치 도우미 `openskill`과 매일 자동 갱신 등록도 지워집니다. 남기려면 두 명령에 `--keep openskill`을 붙이고, 다시 넣으려면 `./bootstrap.sh`를 실행합니다(자동 갱신은 `./schedule.sh install`). 받은 원본과 전역 설정 파일은 남습니다. 함께 치우려면 `--purge-store --purge-setup`을 붙입니다.

## 8. 안전하게 시험하기

### .venv만으로는 격리되지 않습니다

Python 가상환경(`.venv`)은 Python 패키지만 분리합니다. openskill은 홈 폴더(`HOME`)에 설치하므로, `.venv` 안에 **가짜 홈 폴더**를 만들고 `HOME`을 그쪽으로 바꿔야 합니다.

### 시험 상자 만들기

**왜 하나:** 실제 AI 툴 설정을 건드리지 않고 설치부터 삭제까지 해 볼 수 있습니다.

**할 일:** openskill 저장소 **밖의** 빈 폴더에서 실행합니다.

```bash
python3 -m venv .venv
BOX="$PWD/.venv/box"
mkdir -p "$BOX/home" "$BOX/project"
git clone https://github.com/trhezilnuk-git/openskill.git "$BOX/repo"
cd "$BOX/project"
box() { env -i PATH="$PATH" LANG="$LANG" HOME="$BOX/home" "$@"; }
box "$BOX/repo/bootstrap.sh" --dry-run
```

**되면 보이는 것:** `link` 줄의 경로가 모두 `.venv/box/home` 아래입니다. 다른 경로가 보이면 멈춥니다. 맞으면 실제로 실행합니다.

```bash
box "$BOX/repo/bootstrap.sh"
```

### 상자 안에서 설치하고 지우기

**할 일:** 같은 터미널에서 이어서 실행합니다. 서버가 켜지면 2초 뒤 [웹으로 설치](#5-웹으로-설치)와 같은 화면이 열립니다.

```bash
(sleep 2; open "$BOX/home/.openskill/open-8765.html") &
box python3 "$BOX/repo/scripts/serve-picker.py"
```

출력되는 `open: ~/.openskill/...`의 `~`는 상자 안의 홈을 뜻합니다. 그대로 복사하면 실제 홈 폴더를 찾으므로, 다시 열 때도 위의 `$BOX/home/...` 경로를 씁니다.

설치한 뒤 `Ctrl-C`로 서버를 끄고, 상자 안의 설치를 지웁니다.

```bash
box "$BOX/repo/uninstall.sh" --dry-run
box "$BOX/repo/uninstall.sh"
```

**되면 보이는 것:** 실제 `~/.claude/skills`는 그대로입니다. 다 쓴 상자는 `.venv` 폴더째 휴지통으로 옮기면 됩니다.

### 이 방법으로 확인한 결과

2026-12-27, macOS에서 커밋 `17ee294`로 시험했습니다. AI 툴은 Claude, Codex, Gemini, Antigravity, Cursor를 골랐습니다.

| 확인한 것 | 결과 |
|---|---|
| 저장소 4개 설치(전역 3, 지역 1) | 4/4 처리, 깨진 링크 0, 충돌 0 |
| 같은 설치를 한 번 더 | 설치 상태 차이 없음 |
| archify를 선택에서 뺌 | STALE 4개 보고, `--prune`으로 4개 삭제 |
| 초기화 | 링크 55개 삭제, 실패 0 |
| 실제 홈 폴더의 스킬 링크와 설정 | 시험 전후 같음 |

AI 툴이 대화에서 스킬을 실제로 쓰는지는 확인하지 않았습니다. Gemini만 `gemini skills list`로 목록에 나오는 것을 확인했습니다. 지역 스킬은 폴더를 신뢰한 뒤에만 나왔습니다.

## 9. 주의사항

### 저장소를 옮기거나 지우지 않습니다

링크가 `works/`를 가리키므로 모두 끊어집니다. 옮겼다면 `./bootstrap.sh`를 실행하고, 스킬을 설치한 프로젝트마다 `install.sh --link-only`를 실행합니다.

### 전역 선택은 모든 프로젝트에 영향을 줍니다

한 프로젝트에서 전역 스킬을 빼면 다른 프로젝트에서도 빠집니다. 한 곳에서만 쓸 스킬은 지역으로 고릅니다.

### 스킬은 남이 쓴 지시문입니다

AI가 그대로 읽고 따르며, Claude 플러그인은 명령을 자동 실행하는 훅을 포함할 수 있습니다. 설치하기 전에 저장소를 확인합니다.

### AGENTS.md를 고쳤다면 다시 실행합니다

설치 도우미는 `AGENTS.md`에서 만들어집니다. 고친 뒤 `./bootstrap.sh`를 실행해야 반영됩니다.

## 10. 자주 겪는 문제

### "저장소 폴더에는 설치하지 않는다"가 나옴

openskill 저장소나 그 아래 폴더에서 실행했습니다. 스킬을 쓸 프로젝트 폴더로 이동해 다시 실행합니다.

### "전역 설정 파일이 없음"이 나옴

아직 스킬을 고르지 않았습니다. [프로젝트에 스킬 설치](#4-프로젝트에-스킬-설치)부터 합니다.

### "다른 설치가 실행 중"이 나옴

터미널과 웹에서 동시에 설치했습니다. 먼저 시작한 쪽이 끝난 뒤 다시 실행합니다.

### CONFLICT 줄이 나옴

이름이 같은 스킬이 이미 있어 덮어쓰지 않았습니다. 어느 쪽을 쓸지는 [이름 충돌 결정](../../skill-name-conflicts.md)에 적혀 있습니다.

### Gemini에 지역 스킬이 안 보임

Gemini는 신뢰한 폴더에서만 지역 스킬을 읽습니다. 그 프로젝트 폴더에서 `gemini`를 실행해 폴더를 신뢰하도록 고른 뒤, `gemini skills list`로 확인합니다.
