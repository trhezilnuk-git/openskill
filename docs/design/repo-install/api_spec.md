# F05 저장소 설치 — api_spec

## 1. 개요

- **목적**: 선택한 저장소를 `<STORE_DIR>/<repo>`에 clone·갱신하고, 유형별(플러그인, 스킬 폴더, 플러그인+스킬 폴더, Claude 전용 설치 도구, 보류, 도구)로 설치한 뒤, 링크할 스킬 폴더 목록(`SOURCES_FILE`)을 F06에 넘긴다.
- **근거 코드**: `lib/repos.sh`(전체), `lib/common.sh`(`run_in`, `run`, `emit_source`와 `DRY_RUN`·`LINK_ONLY`·`UPDATE_CLONES` 초기값), `install.sh`(옵션 해석, 항목 반복, `processed`/`expected` 검사)
- **규칙 원본**: [AGENTS.md](../../../AGENTS.md)의 "설치 원칙" 1~3번(설정 그대로, 저장소가 정의한 폴더, 유형별 방식), "Flow" 2~3단계, "설치 요청 처리 절차" 5단계(도구 설치 규칙). 이 문서는 규칙을 옮기지 않고 코드가 실제로 하는 일을 적는다.
- **목록**: [feature_set.md](../feature_set.md)의 F05 행
- **흐름**: [dataflow.md](dataflow.md)

## 2. 명령과 옵션

F05는 `install.sh`의 옵션 해석을 소유한다. `--prune`은 [F06](../link-management/api_spec.md), `--project`는 [F04](../setup-config/api_spec.md)가 소유하고 같은 `case`문에서 해석된다.

| 옵션 | 소유 | 하는 일 |
|------|------|---------|
| `install.sh --dry-run` | F05 | `DRY_RUN=1`. `install_repo`는 그대로 부르되 `run_in`이 명령을 실행하지 않고 `  [dry-run] (cd <dir>) <cmd>`만 출력한다. `note`는 출력하지 않는다. `link_sources`와 `verify_links`는 실행하지 않고 `Dry run complete.`로 종료 0 |
| `install.sh --link-only` | F05 | `LINK_ONLY=1`. `run_in`이 아무것도 하지 않고 반환 0이라 clone·pull·플러그인 설치·설치 도구가 모두 건너뛰어진다. 이미 있는 clone에서 소스를 모으고 링크한다. reply-language 블록 넣기는 막지 않는다(4.3절) |
| `install.sh --update-clones` | F05 | `UPDATE_CLONES=1`. 이미 있는 clone에서 먼저 reply-language 블록을 지우고(dry-run이 아닐 때) `git -C <STORE_DIR>/<repo> pull --ff-only`를 실행한다. `pull`이 성공하면 `repo_*`의 `stamp_reply_language`가 블록을 다시 넣고, 실패하면 경고를 내고 지운 파일에 블록을 되돌려 기존 clone을 쓴다. 표식이 든 `SKILL.md`가 없는 clone도 멈추지 않는다(4.3절, 5.3절) |
| `install.sh --prune` | [F06](../link-management/api_spec.md) | 이 문서의 흐름 밖(링크 전에 `stale_links`) |
| `install.sh --project DIR` | [F04](../setup-config/api_spec.md) | `base`가 `PROJECT_DIR`인 `local` 항목의 기준 |
| 알 수 없는 옵션 | F05 | `ERROR: Unknown option: <arg>`, 종료 1 |

옵션을 함께 쓸 때:

| 조합 | 결과 |
|------|------|
| `--dry-run --link-only` | `run_in`이 `DRY_RUN`을 먼저 보므로 `--dry-run`처럼 동작한다 |
| `--link-only --update-clones` | `git pull`은 `run`을 거치므로 실행되지 않는다(성공으로 처리). clone이 없으면 clone도 하지 않는다. 그러나 `pull` 앞의 reply-language 블록 지우기는 `DRY_RUN`만 보므로 실행되고, 이어서 `stamp_reply_language`가 다시 넣는다. 갱신이 거부되는 경우는 4.3절 |

세 스크립트의 dry-run은 서로 다르다. `install.sh`는 명령만 출력하고 링크하지 않는다. `uninstall.sh`는 [F08](../uninstall/api_spec.md), `bootstrap.sh`는 [F01](../bootstrap/api_spec.md)을 본다.

## 3. 환경변수와 내부 변수

| 이름 | 종류 | 기본값 | 소유 | F05에서의 쓰임 |
|------|------|--------|------|----------------|
| `OPENSKILL_STORE` | 환경변수 | `<저장소>/works` | F05 | `STORE_DIR`의 값. 바꾸면 clone 위치가 바뀐다. `build-picker.py`도 같은 값으로 README를 읽는다([F03](../picker/api_spec.md) 3절) |
| `STORE_DIR` | 내부 | `${OPENSKILL_STORE:-$REPO_ROOT/works}` (`install.sh`) | F05 | clone 위치 `<STORE_DIR>/<repo>`. F06이 링크 원본·prune 판정에, F07이 읽고 F08이 옮긴다 |
| `OPENSKILL_HOME` | 환경변수 | `~/.openskill` | [F04](../setup-config/api_spec.md) | F05는 쓰지 않는다. `install.sh`가 설정 파일과 `install-links` 위치를 정할 때 쓴다 |
| `DRY_RUN` | 내부 | `0` (`lib/common.sh`) | F05 | `--dry-run`이면 `1`. `run_in`, `note`, `stamp_reply_language_file`, `ensure_clone`, `repo_graphify`가 읽는다. F06도 읽는다 |
| `LINK_ONLY` | 내부 | `0` (`lib/common.sh`) | F05 | `--link-only`이면 `1`. `run_in`만 읽는다 |
| `UPDATE_CLONES` | 내부 | `0` (`lib/common.sh`) | F05 | `--update-clones`이면 `1`. `ensure_clone`만 읽는다 |
| `SOURCES_FILE` | 내부 | `mktemp` (`install.sh`) | F05 | `emit_source`가 한 줄씩 붙인다. 항목마다 `: > "$SOURCES_FILE"`로 비운다. 종료 때 `trap`이 지운다 |
| `GIT_HOST` | 내부 | `https://github.com` (`lib/repos.sh`) | F05 | clone 주소 `$GIT_HOST/<github-path>.git` |
| `CLONE_BRANCH` | 내부 | 없음 | F05 | `ensure_clone`을 부르는 함수가 `local`로 정하면 `git clone --branch <값>`. 쓰는 곳은 `repo_ffmpeg_skill`뿐(5.6절) |
| `REPLY_LANG_BEGIN`, `REPLY_LANG_END` | 내부 | `<!-- openskill-install:reply-language -->`, `<!-- /openskill-install:reply-language -->` | F05 | reply-language 블록의 시작·끝 표식(4.3절) |
| `LINK_TOOLS` | 내부 | | [F04](../setup-config/api_spec.md) | `tool_on`을 통해서만 읽는다. `repo_plannotator`는 바꾸지 않는다(Claude 쪽 중복은 `skill-nonclaude`로 막는다, 5.6절) |
| `PROJECT_DIR`, `HOME` | 내부, 환경변수 | cwd, 사용자 홈 | [F04](../setup-config/api_spec.md) | 항목 `base`: `global`·`tool`이면 `$HOME`, `local`이면 `PROJECT_DIR`. `repo_gstack`은 `$HOME`을 직접 쓴다 |
| `entries` | 내부 | | [F04](../setup-config/api_spec.md) | 한 줄에 `repo\|scope`. scope는 `global`·`local`·`tool`·`conflict`·`unset`. F05가 줄마다 처리한다 |
| `expected`, `processed` | 내부 | 줄 수, `0` | F05 | 처리한 항목 수 검사(5.7절) |
| `installed_bases` | 내부 | 빈 배열 | F05 | 링크한 `scope\|base`를 쌓기만 하고 읽는 곳이 없다|

## 4. 입력·출력 파일

### 4.1 clone `<STORE_DIR>/<repo>` (R/W)

- `ensure_clone`이 `git clone --depth 1 [--branch <CLONE_BRANCH>] https://github.com/<github-path>.git <STORE_DIR>/<repo>`로 만든다. 폴더 이름은 `install_repo`의 분기 이름(manifest의 저장소 이름)이다.
- 이미 있으면 그대로 쓴다. `--update-clones`이면 `git pull --ff-only`.
- 예외: gstack은 `<STORE_DIR>`가 아니라 `$HOME/.claude/skills/gstack`에 `git clone --single-branch --depth 1`로 받는다(5.6절).
- 쓰는 곳: F05. 읽는 곳: [F06](../link-management/api_spec.md)(링크 원본), [F07](../snapshot-report/api_spec.md)(`store-repos.tsv`), [F03](../picker/api_spec.md)(`works/<이름>/README.md`만). 지우는 곳: [F08](../uninstall/api_spec.md)(`--purge-store`).
- reply-language 블록(4.3절) 때문에 clone 안의 `SKILL.md`가 수정된다([AGENTS.md](../../../AGENTS.md) "설치 원칙" 2에 적혀 있다).

### 4.2 링크 대상 목록 `SOURCES_FILE` (W)

- 형식: 한 줄에 `kind<TAB>repo<TAB>path<TAB>link-name`. 쓰는 쪽은 `emit_source`(F05)이며, 읽는 쪽 [F06 api_spec](../link-management/api_spec.md) 4.2절과 설명이 같아야 한다. 형식의 원본은 이 문서다.
- `kind`: `skill`(Claude 포함 선택한 모든 툴), `skill-nonclaude`(Claude 제외. Claude는 플러그인이나 설치 명령으로 이미 받음), `cursor-rule`(Cursor `.mdc` 룰).
- `path`는 링크 원본(절대 경로), `link-name`이 비어 있으면 F06이 `path`의 basename을 링크 이름으로 쓴다.
- 저장소(항목)마다 `install.sh`가 비운 뒤 `install_repo`가 채우고, `link_sources`가 읽는다. 따라서 이 파일은 항목 하나분만 담는다. `tool` 범위 항목과 dry-run에서는 읽히지 않는다.

예: `skill<TAB>archify<TAB><STORE_DIR>/archify/archify<TAB>` (link-name 빈 값)

### 4.3 reply-language 블록 (W, clone 안 `SKILL.md`)

- 표식 `<!-- openskill-install:reply-language -->` … `<!-- /openskill-install:reply-language -->` 사이에 "사용자가 쓰는 언어로 답한다"는 영어 문단을 넣는다. frontmatter(`---` … `---`)가 있으면 그 바로 뒤에, 없으면 파일 맨 앞에 넣는다.
- 이미 표식이 있으면 건너뛴다. `--dry-run`이면 `note`만 한다.
- `--update-clones`는 `ensure_clone`에서 먼저(dry-run이 아니면) 표식이 있는 `SKILL.md`를 `find ... grep -l`로 모아 임시 목록 파일에 담고, 그 파일마다 블록과 앞쪽 빈 줄 한 줄을 지운다. 표식이 든 파일이 없으면 목록이 비어 지울 것이 없고 `grep -l`의 종료 1은 `|| true`로 받는다. 그 뒤 `git pull --ff-only`를 실행한다. 지우기와 넣기는 `DRY_RUN`만 보고 `LINK_ONLY`는 보지 않는다.
- `pull`이 성공하면 `repo_<이름>`의 `stamp_reply_language`가 블록을 다시 넣는다. 블록을 먼저 지우므로 원본이 같은 `SKILL.md`를 바꿔도 fast-forward가 된다.
- `pull`이 실패하면 `WARN: <repo>: clone 갱신 실패 - 기존 clone을 그대로 씀`을 내고, 지웠던 파일 목록에 `stamp_reply_language_file`로 블록을 되돌린다. 예전 clone을 그대로 쓰고 종료 코드는 0이다. `repo_plannotator`는 `ensure_clone`을 한 번만 부른다(Claude를 고르고 `claude`가 있을 때).
- 줄바꿈: 지우기와 넣기는 `open(..., newline="")`로 읽고 써서 파일의 줄바꿈을 바꾸지 않는다. 블록의 줄바꿈은 파일 첫 줄의 줄바꿈(`\r\n` 또는 `\n`)을 따르고, frontmatter 경계도 그 줄바꿈으로 찾는다. 그래서 CRLF `SKILL.md`도 넣은 뒤 지우면 바이트 단위로 원본과 같고, 원본이 그 파일을 바꿔도 `pull`이 된다(N25). 예전 코드가 이미 LF로 바꿔 놓은 clone은 저절로 고쳐지지 않는다. 그 파일이 로컬 변경으로 남아 `pull`이 거부되므로, 해당 clone에서 `git -C <STORE_DIR>/<repo> checkout -- <SKILL.md 경로>`를 한 번 실행한다.
- 넣는 저장소(12개): hallmark, astryx, 21st-dev, hairline, unslop, univer, modern-web-guidance, ag-ui, plannotator, chrome-devtools-mcp, claude-code-setup, openui. hallmark·univer는 지정한 `SKILL.md` 하나만, 나머지는 clone 안 모든 `SKILL.md`.

### 4.4 툴 디렉토리 밖에 생기는 것 (W)

[AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차"의 멈춤 조건("툴 스킬 디렉토리 밖에 생긴 파일")이 가리키는 목록이다. 지우는 법은 [F08](../uninstall/api_spec.md), 읽는 법은 [F07](../snapshot-report/api_spec.md).

| 대상 | 만드는 함수 | 비고 |
|------|-------------|------|
| Claude 플러그인과 마켓플레이스 등록 | `plugin_install` (`claude plugin marketplace add`, `claude plugin install`) | 범위는 `claude_scope`: `global`이면 `--scope user`, 그 밖에는 `--scope project`. 실행 위치는 `base` |
| `<base>/.claude/rules/ecc/common/` | `repo_ECC` (`cp -R <STORE_DIR>/ECC/rules/common`) | Claude를 골랐을 때만 |
| `$HOME/.claude/skills/gstack` | `repo_gstack` (git clone 뒤 `./setup`) | `setup`이 만드는 `.gstack-owned` 표식 폴더, `~/.claude/settings.json`의 훅, `~/.gstack`은 gstack 소관이다. 코드는 만들지 않고, F08이 그 이름으로 찾아 옮기거나 지운다 |
| `<base>/.specify`, `<base>/.claude/skills/speckit*` | `repo_spec_kit` (`specify init --here --force --integration claude`) | 지역 전용 |
| `<base>/.claude/skills/graphify` | `repo_graphify` (`graphify install [--project] --platform claude`) | |
| uv 도구 `specify-cli`, `graphifyy` | `repo_spec_kit`, `repo_graphify` (`uv tool install`) | CLI가 없을 때만 |
| `~/.claude/CLAUDE.md`, `<프로젝트>/CLAUDE.md` | 이 저장소 코드에는 만드는 곳이 없다 | F08 `--purge-outside`가 대상으로만 안다. 만드는 쪽은 위 설치 도구로 짐작될 뿐 확인하지 못했다 |

### 4.5 `lib/repos.sh`의 `plugin_repo` 호출 줄 (F08이 텍스트로 파싱)

[F08](../uninstall/api_spec.md)의 `plugin_names`가 `lib/repos.sh`를 소스로 불러오지 않고 텍스트로 읽는다. 줄 끝 `\`를 이어 붙인 뒤 첫 단어가 `plugin_repo`이고 4번째 단어에 `$`가 없는 줄에서 2번째(저장소 이름)와 4번째(플러그인 이름) 단어를 뽑는다. 이름 자리에 변수가 든 호출(`repo_claude_trading_skills`)은 `for pack in <이름…>; do` 줄의 목록으로 `trading-skills-<pack>`을 만들어 보충하고, `plannotator@plannotator` 문자열이 `lib/repos.sh`에 있으면 `plannotator` 플러그인을 더한다.

```text
plugin_repo <repo> <github-path> <plugin-name> <marketplace-source|""> <plugin-id> <scope> <base>
```

**이 줄 형식(단어 순서, 줄 시작이 `plugin_repo`, 줄 이음 `\`)과 `for pack in ...; do` 줄, `plannotator@plannotator` 문자열을 바꾸면 F08이 플러그인을 못 찾고, F04 `selection.plugin_repos()`(웹 미리보기의 "훅 포함 플러그인" 표시)도 틀린다.** 새 플러그인 호출을 만들 때는 F08의 `plugin_names`(F08 [api_spec](../uninstall/api_spec.md))가 읽을 수 있는 형태로 쓴다.

## 5. 함수 계약

### 5.1 `lib/common.sh`의 F05 함수

로그 함수 `log`·`warn`·`note`·`die`의 형식은 [F06 api_spec](../link-management/api_spec.md) 5.1절이 원본이다. F05는 아래만 쓴다: `note`는 `--dry-run`에서 출력하지 않는다.

| 함수 | 인자 | 동작·출력 | 부르는 곳 |
|------|------|-----------|-----------|
| `run_in` | `<dir> <cmd...>` | `DRY_RUN=1`이면 `  [dry-run] (cd <dir>) <cmd>`를 출력하고 0. `LINK_ONLY=1`이면 아무것도 안 하고 0. 아니면 `  $ (cd <dir>) <cmd>`를 출력하고 `(cd <dir> && <cmd>)`의 종료 코드를 그대로 반환 | `plugin_install`, `repo_*` |
| `run` | `<cmd...>` | `run_in . <cmd...>` | `ensure_clone`, `repo_*` |
| `emit_source` | `<kind> <repo> <path> [link-name]` | `SOURCES_FILE`에 `kind<TAB>repo<TAB>path<TAB>link-name`을 한 줄 붙인다. link-name 생략 시 빈 칸 | `plugin_repo`, `store_skills`, `emit_claude_skills_named`, `repo_gstack`, `repo_spec_kit`, `repo_andrej_karpathy_skills` |

`install.sh`는 `set -e`이므로, 함수 안에서 `||` 없이 부른 `run`·`run_in`이 실패하면 스크립트가 종료 1로 끝난다(6절).

### 5.2 Claude 플러그인 도우미

| 함수 | 인자 | 동작·출력 | 부르는 곳 |
|------|------|-----------|-----------|
| `claude_scope` | `<scope>` | `global`이면 `user`, 그 밖에는 `project`를 출력 | `plugin_install` |
| `plugin_installed` | `<plugin-id> <claude 범위> <base>` | `base`에서 `claude plugin list`에 그 범위로 있으면 0. 목록을 읽지 못해도 0 | `plugin_install`, `stale_plugins`(F06) |
| `plugin_install` | `<marketplace-source\|""> <plugin-id> <scope> <base> <repo>`. 설치 전에 없던 플러그인이면 성공 뒤 `record_plugin`([F06](../link-management/api_spec.md))으로 기록 | marketplace가 비어 있지 않으면 `claude plugin marketplace add <mkt> --scope <s>`(실패하면 `marketplace add failed for <mkt> (already added?)`로 경고하고 계속). 이어서 `claude plugin install <id> --scope <s>`. 둘 다 `run_in <base>`. 설치가 실패하면 `Claude 플러그인 설치 실패`를 경고하고 1을 돌려준다(기록하지 않음). 부른 쪽이 스킬 폴더 링크로 바꾸고 계속한다 | `plugin_repo`, `repo_plannotator` |
| `plugin_root` | `<clone-dir> <plugin-name>` | clone의 `.claude-plugin/marketplace.json`에서 이름이 같고 `source`가 문자열인 플러그인의 폴더를 출력. 없으면 clone 루트. JSON을 못 읽어도 clone 루트 | `plugin_repo` |
| `plugin_skill_dirs` | `<plugin-root>` | `.claude-plugin/plugin.json`의 `skills`(문자열 또는 목록)를 따라 스킬 폴더를 한 줄씩 출력. 항목이 `SKILL.md`를 가지면 그 폴더, 폴더이면 안의 `SKILL.md` 보유 하위 폴더. `skills`가 없으면 `skills/` | `plugin_repo` |
| `plugin_repo` | `<repo> <github-path> <plugin-name> <marketplace-source\|""> <plugin-id> <scope> <base>` | 5.6절 "플러그인형" | `repo_*` |

### 5.3 clone과 reply-language

| 함수 | 인자 | 동작·출력 | 부르는 곳 |
|------|------|-----------|-----------|
| `ensure_clone` | `<repo> <github-path>` | `<STORE_DIR>/<repo>`가 없으면 `run git clone --depth 1 [--branch $CLONE_BRANCH] $GIT_HOST/<path>.git <STORE_DIR>/<repo>`. 있고 `UPDATE_CLONES=1`이면 ① dry-run이 아니면 표식이 든 `SKILL.md`를 모아 블록을 지운다(표식이 든 파일이 없어도 멈추지 않는다) ② `run git -C <STORE_DIR>/<repo> pull --ff-only` ③ 성공이면 그대로 두고(블록은 `repo_*`의 `stamp_reply_language`가 다시 넣는다), 실패하면 `WARN: <repo>: clone 갱신 실패 - 기존 clone을 그대로 씀` 뒤 지운 파일에 `stamp_reply_language_file`로 블록을 되돌려 예전 clone을 계속 쓴다. clone 실패는 `set -e`로 종료한다 | `plugin_repo`, `store_skills`, `repo_plannotator` |
| `stamp_reply_language` | `<repo> [clone 안 상대 SKILL.md ...]` | clone이 없으면 `note`만 하고 반환. 파일을 지정하면 그 파일들, 아니면 clone 안 모든 `SKILL.md`에 `stamp_reply_language_file` | `repo_<이름>` 12개(4.3절) |
| `stamp_reply_language_file` | `<SKILL.md>` | 파일이 없거나 표식이 이미 있으면 반환. dry-run이면 `note "reply-language: <file>"`. 아니면 4.3절대로 쓴다 | `stamp_reply_language` |

### 5.4 `store_skills <repo> <github-path> <dir[:link-name]...>`

- `ensure_clone` 뒤 인자마다: `:` 앞은 clone 기준 상대 경로(glob 허용), `:` 뒤는 링크 이름(clone 루트 자체가 스킬일 때 필요).
- glob에 맞은 폴더 중 `SKILL.md`가 있는 것마다 `emit_source skill <repo> <폴더> [link-name]`. 폴더 끝의 `/.`는 뗀다.
- 하나도 못 찾으면 `note "<repo>: <STORE_DIR>/<repo> 에서 <인자들> 스킬을 찾지 못함"`. 반환값은 늘 0.

### 5.5 Claude 전용 도우미

| 함수 | 인자 | 동작·출력 |
|------|------|-----------|
| `claude_required` | `<repo>` | `tool_on Claude`이면 0. 아니면 `WARN: <repo>: Claude 전용 설치 도구라 AI 툴 선택에 Claude가 있어야 설치함 - 건너뜀`, 반환 1 |
| `emit_claude_skills_named` | `<repo> <base> <skill-name...>` | 이름마다 `<base>/.claude/skills/<name>/SKILL.md`가 있으면 `emit_source skill-nonclaude <repo> <그 폴더>`. 하나도 없으면 `note` |
| `repo_on_hold` | `<repo> <reason>` | `WARN: <repo>: 설치 보류 - <reason> (manifest-skill-origin.md 참고)` |
| `repo_tool_unsupported` | `<repo>` | `WARN: <repo>: 도구 설치는 아직 자동화되지 않음 - manifest-tool-origin.md의 설치 방법을 직접 실행` |

### 5.6 `install_repo <repo> <scope> <base>`와 유형

`install_repo`는 `repo` 이름(manifest의 `## N. <이름>`과 같아야 한다)으로 `case` 분기해 `repo_<이름> <scope> <base>`를 부른다. 분기는 52개(설치 함수 49 + 보류 3)이고 도구 30개는 한 분기에서 `repo_tool_unsupported`로 간다. 어느 분기에도 없으면 `ERROR: Unknown repo in setup file: <repo>`, 종료 1. `repo_<이름>` 함수 48개는 하나씩 설명하지 않고 유형으로 묶는다(저장소 목록은 [F02](../manifest-catalog/api_spec.md)).

| 유형 | 저장소 | 공통 동작 | 소스 kind |
|------|--------|-----------|-----------|
| 플러그인 (26) | andrej-karpathy-skills, superpowers, ECC, Understand-Anything, claude-mem, mattpocock-skills, caveman, ui-ux-pro-max-skill, taste-skill, astryx, 21st-dev, unslop, modern-web-guidance, ag-ui, chrome-devtools-mcp, claude-code-setup, skill-creator, claude-trading-skills, rust-anything, impeccable, frontend-design, pstack, ponytail, context-mode, last30days-skill, claude-kit | `plugin_repo`(아래) | Claude 플러그인이 설치됐으면 `skill-nonclaude`, `claude` CLI가 없으면 `skill` |
| 스킬 폴더 (19) | agentmemory, diagram-design, archify, emilkowalski-skills, web-design-guidelines, hallmark, hairline, univer, openui, openworker, orca, pptx, remotion-skills, ffmpeg-skill, pctf-prompt, find-skills, asd-ste100-skill, onyx, agent-harness | `store_skills`(5.4절) | `skill` |
| 플러그인 + 스킬 폴더 (1) | plannotator | 아래 | 아래 |
| Claude 전용 설치 도구 (3) | gstack, spec-kit, graphify | `claude_required` 뒤 저장소의 설치 명령 | `skill-nonclaude` |
| 보류 (3) | knowledge-work-plugins, billion-context, Continuous-Claude-v3 | `repo_on_hold` 경고만. clone도 안 한다 | 없음 |
| 도구 (30) | `install_repo`의 마지막 `case` 줄에 나열된 이름 30개([F02](../manifest-catalog/api_spec.md)의 도구 #1~30) | `repo_tool_unsupported` 경고만. 에이전트가 승인을 받고 설치 방법을 직접 실행한다([AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차" 5단계) | 없음 |

**플러그인형 `plugin_repo` 순서**: ① `ensure_clone` ② `tool_on Claude`이고 `claude`가 있으면 `plugin_install`. `tool_on Claude`인데 `claude`가 없으면 `WARN: <repo>: claude CLI가 없어 스킬 폴더만 .claude/skills에 링크함 - 훅·에이전트·명령은 저장소 README의 수동 설치 참고`를 내고 kind를 `skill`로 바꾼다. `plugin_install`이 실패해도 kind를 `skill`로 바꾸고 계속한다. 다음 실행에서 플러그인이 설치되면 `drop_claude_link`가 그때 만든 `.claude/skills` 링크를 지운다(기록상 이 저장소의 것이고 같은 폴더를 가리킬 때만). Claude를 고르지 않았으면 플러그인을 설치하지 않는다 ③ clone이 없으면(dry-run 첫 실행 등) `note`만 하고 반환 ④ `plugin_root` → `plugin_skill_dirs`가 낸 폴더 중 `SKILL.md`가 있는 것마다 `emit_source`. 하나도 없으면 `note`.

**유형에서 벗어나는 것**

| 저장소 | 벗어나는 점 |
|--------|-------------|
| ffmpeg-skill | `local CLONE_BRANCH=plugin`으로 `plugin` 브랜치를 clone한다(main의 폴더에는 `scripts/`가 없음). `ffmpeg`가 없으면 경고 |
| agentmemory | `global`만 처리. 그 밖이면 `WARN: agentmemory: 전역 전용 (지역 체크 무시)`, clone 전에 반환. 메모리 서버는 경고로 수동 안내 |
| gstack | `global`만. `$HOME/.claude/skills/gstack`에 clone하고 `run_in <dest> ./setup`. 이어 `~/.claude/skills/*` 중 `gstack/*`을 가리키는 symlink나 `.gstack-owned`가 있는 폴더를 `skill-nonclaude`로 낸다 |
| spec-kit | `local`만. `specify`가 없으면 `uv tool install specify-cli --from git+<GIT_HOST>/github/spec-kit.git`. `specify init --here --force --integration claude` 뒤 `<base>/.claude/skills/speckit*`를 낸다 |
| graphify | `graphify`가 없으면 `uv tool install graphifyy`(dry-run이 아니고 설치 뒤에도 PATH에 없으면 경고하고 반환). `global`이면 `graphify install --platform claude`, 아니면 `--project`를 더해 `base`에서 실행. `emit_claude_skills_named graphify` |
| plannotator | Claude를 고르지 않았으면 `store_skills plannotator backnotprop/plannotator 'apps/skills/core/*'`만. Claude를 골랐고 `claude`가 있으면 `ensure_clone` 한 번 뒤 `plugin_install`(`plannotator@plannotator`)을 하고, `apps/skills/core/*` 중 `SKILL.md`가 있는 폴더를 `emit_source skill-nonclaude`로 낸다(Claude는 플러그인이 가지므로 다시 링크하지 않는다. 플러그인 설치가 실패했으면 `skill`로 내어 Claude에도 링크한다. 폴더를 못 찾으면 `note`). `claude`가 없으면 경고 뒤 `store_skills`(Claude에도 링크). 늘 바이너리·훅 수동 경고. 끝에 `stamp_reply_language plannotator` |
| ECC | 플러그인 설치 뒤 Claude를 골랐으면 `run mkdir -p <base>/.claude/rules/ecc`, `run cp -R <STORE_DIR>/ECC/rules/common <base>/.claude/rules/ecc/` |
| andrej-karpathy-skills | 플러그인 뒤 `.cursor/rules/karpathy-guidelines.mdc`가 있으면 `emit_source cursor-rule` |
| claude-trading-skills | `analysis`·`screeners`·`backtesting`·`portfolio` 4개 팩을 `plugin_repo`로 차례로 부른다. marketplace 등록은 첫 팩에서만 |
| claude-kit | Claude 필수(`claude_required`). 플러그인 두 개(`savvy-flow`, `savvy-progress`). 두 번째는 marketplace 빈 값 |
| caveman, chrome-devtools-mcp, rust-anything, context-mode | 플러그인 설치는 같고, 수동 단계를 경고로 안내한다(context-mode는 Claude 외 선택 툴이 있을 때만) |
| onyx, asd-ste100-skill | `:link-name`으로 링크 이름을 정한다(`onyx-cli`, `asd-ste100`). 나머지 스킬 폴더형은 폴더 이름을 그대로 쓴다 |
| pptx, openworker, orca, openui, remotion-skills | 저장소의 일부 폴더만 받는 이유와 수동 단계를 경고로 안내한다 |

### 5.7 `install.sh` 본문의 항목 반복 (F05 몫)

1. 옵션 해석(2절)과 `STORE_DIR`·`SOURCES_FILE` 준비. 설정 해석·`entries`는 [F04](../setup-config/api_spec.md), `stale_links`는 [F06](../link-management/api_spec.md).
2. `entries`의 줄(`repo|scope`)마다 `processed`를 1 늘리고 scope로 분기:
   - `unset`: `WARN: <repo>: 체크된 옵션이 없어 미설치로 처리함`, 다음 줄
   - `conflict`: `ERROR: <repo>: 미설치와 다른 옵션이 함께 체크됨`, 종료 1 (앞선 검사가 먼저 걸러 보통 여기까지 오지 않는다)
   - `global`·`tool`: `base=$HOME`, `local`: `base=$PROJECT_DIR`
3. `== <repo> (<scope>: <base>)` 출력, `SOURCES_FILE` 비움, `install_repo <repo> <scope> <base> < /dev/null`(설치 명령이 `entries`를 stdin으로 먹지 않게).
4. dry-run이거나 `scope=tool`이면 링크하지 않고 다음 줄. 아니면 `link_sources <scope> <base>`(F06)와 `installed_bases` 추가.
5. 끝나면 `processed`와 `expected`(줄 수)가 같은지 검사한다. 다르면 `ERROR: processed <X> of <Y> entries; the run stopped early`, 종료 1. 같으면 `Processed <N>/<N> entries.`.

## 6. 출력 문구와 종료 코드

문구는 코드 그대로이고 `<이름>`이 변수 부분이다. `WARN: `은 stderr(`warn`), `note`는 `--dry-run`에서 출력하지 않는 `WARN: `, `ERROR: `는 stderr 후 종료 1(`die`). 그 밖은 stdout.

| 문구 | 함수 | 종료 |
|------|------|------|
| `ERROR: Unknown option: <arg>` | `install.sh` 옵션 해석 | 1 |
| `ERROR: Unknown repo in setup file: <repo>` | `install_repo` | 1 (그 앞 항목은 이미 처리됨) |
| `== <repo> (<scope>: <base>)` | 항목 반복 | |
| `WARN: <repo>: 체크된 옵션이 없어 미설치로 처리함` | 항목 반복 | 계속 |
| `Processed <N>/<N> entries.` | 항목 반복 | |
| `ERROR: processed <X> of <Y> entries; the run stopped early` | 항목 반복 | 1 |
| `Dry run complete.` | 항목 반복 | 0 |
| `  [dry-run] (cd <dir>) <cmd>` | `run_in` | |
| `  $ (cd <dir>) <cmd>` | `run_in` | 명령이 실패하면 `set -e`로 종료(`claude plugin` 명령은 경고하고 계속). 문구 없이 명령의 종료 코드(예: `git clone` 실패 128) |
| `WARN: marketplace add failed for <mkt> (already added?)` | `plugin_install` | 계속 |
| `WARN: <repo>: Claude 플러그인 설치 실패 (<plugin-id>) - 스킬 폴더만 .claude/skills에 링크함. 훅·에이전트·명령은 설치되지 않음` | `plugin_install` | 계속. `verdict`는 `stop`으로 뽑는다 |
| `WARN: <repo>: claude CLI가 없어 스킬 폴더만 .claude/skills에 링크함 - 훅·에이전트·명령은 저장소 README의 수동 설치 참고` | `plugin_repo` | 계속 |
| `WARN: <repo>: clone 갱신 실패 - 기존 clone을 그대로 씀` | `ensure_clone` | 계속 |
| `WARN: <repo>: Claude 전용 설치 도구라 AI 툴 선택에 Claude가 있어야 설치함 - 건너뜀` | `claude_required` | 계속 |
| `WARN: <repo>: 설치 보류 - <reason> (manifest-skill-origin.md 참고)` | `repo_on_hold` | 계속 |
| `WARN: <repo>: 도구 설치는 아직 자동화되지 않음 - manifest-tool-origin.md의 설치 방법을 직접 실행` | `repo_tool_unsupported` | 계속 |
| `WARN: gstack: 지역 설치 미지원 (프로젝트 적용은 './setup --team' 수동 실행)` | `repo_gstack` | 계속 |
| `WARN: spec-kit: 지역 전용 (전역 체크 무시)` | `repo_spec_kit` | 계속 |
| `WARN: agentmemory: 전역 전용 (지역 체크 무시)` | `repo_agentmemory` | 계속 |
| `WARN: graphify: CLI가 PATH에 없음 - 'uv tool update-shell' 후 다시 실행` | `repo_graphify` | 계속 |
| `WARN: plannotator: claude CLI가 없어 플러그인 훅은 설치하지 않음. 스킬 폴더만 링크함` | `repo_plannotator` | 계속 |
| `<repo>: clone not found in <STORE_DIR>` | `plugin_repo` (`note`) | 계속 |
| `<repo>: no skills found in <STORE_DIR>/<repo>` | `plugin_repo` (`note`) | 계속 |
| `<repo>: <STORE_DIR>/<repo> 에서 <인자들> 스킬을 찾지 못함` | `store_skills` (`note`) | 계속 |
| `<repo>: <base>/.claude/skills 에서 <이름들> 를 찾지 못함 (설치 결과 확인 필요)` | `emit_claude_skills_named` (`note`) | 계속 |
| `gstack: setup이 만든 스킬 링크를 찾지 못함 (구성 확인 필요)` | `repo_gstack` (`note`) | 계속 |
| `spec-kit: .claude/skills/speckit* 를 찾지 못함 (생성 구조 확인 필요)` | `repo_spec_kit` (`note`) | 계속 |
| `<repo>: reply-language는 clone 뒤에 SKILL.md에 넣음` | `stamp_reply_language` (`note`) | 계속 |
| `reply-language: <file>` | `stamp_reply_language_file` (`note`) | 계속 |

수동 단계를 알리는 경고(`agentmemory`·`caveman`·`context-mode`·`chrome-devtools-mcp`·`plannotator`·`openui`·`openworker`·`orca`·`pptx`·`remotion-skills`·`ffmpeg-skill`·`onyx`·`rust-anything`·`claude-trading-skills`)는 저장소마다 한두 문장이며 `lib/repos.sh`의 해당 `repo_<이름>`에 있다. 문구 전체는 코드가 원본이다.

[AGENTS.md](../../../AGENTS.md) "설치 요청 처리 절차"의 멈춤 조건(0이 아닌 종료 코드, `linked 0 source(s)`, `플러그인 설치 실패`)이 이 문구들로 판정한다. 링크 쪽 문구(`linked N source(s)`, `CONFLICT` 등)는 [F06 api_spec](../link-management/api_spec.md) 6절.

## 7. 다른 feature와의 경계

| 계약 | 종류 | 방향 | 원본 문서 |
|------|------|------|-----------|
| 저장소 이름 = `install_repo` 분기 이름 | 텍스트 | F02가 이름을 정하고 F05가 분기 | [F02 api_spec](../manifest-catalog/api_spec.md) |
| `entries`(`repo\|scope`), `LINK_TOOLS`, `PROJECT_DIR` | 변수 | F04가 정하고 F05가 읽음 | [F04 api_spec](../setup-config/api_spec.md) |
| `DRY_RUN`, `LINK_ONLY`, `UPDATE_CLONES` | 변수 | F05가 정하고 F06(`DRY_RUN`)·F01(`DRY_RUN`)이 읽음 | 이 문서 3절 |
| `SOURCES_FILE` | 파일 | F05가 쓰고 F06이 읽음 | 이 문서 4.2절 |
| `STORE_DIR`, clone `<STORE_DIR>/<repo>` | 변수·파일 | F05가 만들고 F06(링크 원본), F07(읽기), F08(옮기기), F03(README만)이 씀 | 이 문서 4.1절 |
| `tool_on` | 함수 | F05가 F06 함수를 부름 | [F06 api_spec](../link-management/api_spec.md) 5.3절 |
| `log`, `warn`, `note`, `die` | 함수 | F05가 F06 함수를 부름 | [F06 api_spec](../link-management/api_spec.md) 5.1절 |
| `plugin_repo` 호출 줄 | 텍스트 | F05가 쓰고 F08이 파싱 | 이 문서 4.5절 |
| Claude 플러그인·마켓플레이스, uv 도구, 툴 디렉토리 밖 파일 | 파일 | F05가 만들고 F07이 읽고 F08이 지움 | 이 문서 4.4절 |
| dry-run 뒤 설치 승인, 도구 설치 승인 | 절차 | 에이전트가 dry-run 결과를 보이고 승인을 받음 | [dataflow.md](dataflow.md) 6절 |

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 해결된 불일치(N5·N12·N23·N24·N25·N30)는 이 절에서 뺐다.

남은 불일치 없음.

## 9. 확인 방법

```sh
# 분기·함수 수 (기대: 설치 함수 49 + 헬퍼 2 = 51, 분기 52 = 49 + 보류 3, 도구 30)
grep -cE '^repo_[A-Za-z0-9_]+\(\)' lib/repos.sh
sed -n '/^install_repo/,/^}/p' lib/repos.sh | grep -cE '^\s+[A-Za-z0-9-]+\)\s+repo_'
sed -n '/^install_repo/,/^}/p' lib/repos.sh | grep -B1 'repo_tool_unsupported "\$1"' | head -1 | tr '|' '\n' | grep -c .
# 함수 목록 대조: 출력이 없으면 통과
for n in claude_scope plugin_installed plugin_install plugin_root plugin_repo plugin_skill_dirs stamp_reply_language_file stamp_reply_language \
         ensure_clone store_skills claude_required emit_claude_skills_named repo_on_hold repo_tool_unsupported install_repo \
         run_in run emit_source OPENSKILL_STORE STORE_DIR DRY_RUN LINK_ONLY UPDATE_CLONES SOURCES_FILE GIT_HOST CLONE_BRANCH \
         REPLY_LANG_BEGIN REPLY_LANG_END; do
  grep -qw "$n" docs/design/repo-install/api_spec.md || echo "MISSING $n"; done
# 시험(임시 HOME에서 돈다): PASS ensure_clone N23 N24 dry-run-update-clones / PASS plannotator N10
bash tests/ensure_clone_test.sh
bash tests/plannotator_link_test.sh
bash tests/plugin_install_fail_test.sh
# 개수 표기(manifest 항목 수)
grep -c '^## [0-9]' manifest-skill-origin.md manifest-tool-origin.md manifest-setup.md   # 52, 30, 82
```

dry-run과 링크를 실제로 보려면 `HOME`, `OPENSKILL_HOME`, `OPENSKILL_STORE`를 `mktemp -d` 아래로 지정하고, 전역 설정 파일에 `# AI 툴 선택`, `# 스킬`(구역 머리를 넣어야 `parse_ai_tools`가 항목을 툴로 읽지 않는다), 항목을 쓴 뒤 `install.sh --dry-run`을 실행한다. 링크는 가짜 clone(`<store>/<repo>/<폴더>/SKILL.md`)을 만들고 `--link-only`로 본다. `PATH` 앞에 `git`·`claude`를 흉내 내는 스크립트를 두면 clone·플러그인 설치 실패(종료 1)와 `--update-clones` 실패 경고를 안전하게 볼 수 있다. 실제 HOME에서는 실행하지 않는다.
