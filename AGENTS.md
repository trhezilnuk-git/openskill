# openskill

외부 AI Skill/Rule 저장소를 `<저장소>/works/<repo>`에 받고, 사용자가 고른 AI 툴(Claude, Codex, Gemini, Antigravity, Cline, Cursor)에 심볼릭 링크(`ln -s`)로 적용한다. 이 저장소는 어디에 clone해도 된다. clone한 저장소 폴더에서 처음 설치를 요청하면 `bootstrap.sh`가 전역 스킬 `openskill`을 설치하고 사용법을 안내한다. 스킬 설치는 **각 프로젝트 폴더에서** 그 스킬로 설치한다. 전역은 `$HOME` 아래 각 툴의 디렉토리에, 지역은 그 프로젝트에만 설치한다. 원본을 수정하면 링크된 모든 툴에 즉시 반영된다. Claude는 플러그인 저장소를 `claude plugin`으로 설치하므로 예외다(설치 원칙 3).

## 문서

| 파일 | 역할 |
|------|------|
| [README.md](README.md) | 저장소 소개와 사용 방법 (사람용 요약) |
| `AGENTS.md` | 저장소 목적, 설치 원칙, 플로우 (본 문서) |
| [docs/design/feature_set.md](docs/design/feature_set.md) | feature 목록과 feature별 설계 문서(`api_spec.md`, `dataflow.md`)의 시작점 |
| [manifest-skill-origin.md](manifest-skill-origin.md) | 설치할 스킬/플러그인 저장소(#1~52): 저장소 경로, 공식 설명, 선택 이유, 설치 시 장점·주의사항, 설치 방법 |
| [manifest-tool-origin.md](manifest-tool-origin.md) | 스킬이 아닌 도구·마켓플레이스·참고 자료(#1~30): 같은 항목 구성. 스킬 링크 대상 아님 |
| [manifest-by-purpose.md](manifest-by-purpose.md) | 위 두 파일의 82개 저장소를 용도별(개발 방법론, 메모리, 다이어그램, 코드 리뷰 등 17개)로 묶은 요약 안내. 고를 때 먼저 보고, 상세는 원본 항목을 본다 |
| [picker.html](picker.html) | `/openskill`과 설치 요청이 여는 선택 화면. `scripts/build-picker.py`가 [manifest-setup.md](manifest-setup.md)와 두 설정 파일의 체크를 읽어 다시 만든다(지역 설정 파일 위치는 `OPENSKILL_PROJECT`, 기본값은 현재 폴더). 읽은 체크는 항목별 시작 선택으로만 넣고 설정 파일의 내용·경로는 HTML에 넣지 않는다. 파일로 열면 `이 선택으로 설치`가 `picker-selection.json`만 내려받는다(터미널 경로). `scripts/serve-picker.py`로 열면 화면에서 미리보기·설치까지 한다(웹 경로, [F09](docs/design/web-install/api_spec.md)). 내려받은 `picker-selection.json`은 git 제외 |
| `scripts/serve-picker.py` | 웹 경로 서버. 프로젝트 폴더에서 `python3 <저장소>/scripts/serve-picker.py [--port N] [--project <폴더>]`로 띄우고, 시작 줄의 `open:` 뒤 열기 파일을 `open <파일>`로 연다. 토큰이 든 주소는 명령 인자로 넘기지 않는다. `127.0.0.1`에만 연다 |
| `scripts/selection.py` | 선택 검증·설정 파일 쓰기·멈춤 조건 줄 추출: `check`/`apply`/`verdict`. 터미널 경로와 웹 경로가 함께 쓴다 |
| [manifest-setup.md](manifest-setup.md) | 저장소 설명(경로·공식 설명·선택 이유·장점·주의·설치 방법)을 모두 담은 설치 선택 샘플. 설치할 AI 툴 선택(Claude 포함), 스킬은 미설치/전역/지역, 도구는 미설치/설치. 에이전트가 "설치 요청 처리 절차"로 이 샘플을 복사해 설정 파일 두 개를 만든다: 전역 `~/.openskill/manifest-setup.local.md`(AI 툴, 전역 스킬, 도구), 지역 `<프로젝트>/manifest-setup.local.md`(지역 스킬) |
| `reports/<날짜>-<프로젝트>-run<N>/install-report.md` | 설치 후 에이전트가 작성하는 설치보고서 (git 제외) |
| [skill-name-conflicts.md](skill-name-conflicts.md) | 같은 이름의 스킬을 여러 저장소가 제공할 때 다른 툴에 링크할 쪽의 현재 결정과 바꾸는 방법 |
| [skill-excludes.md](skill-excludes.md) | 설치하는 저장소 안에서도 링크하지 않을 스킬 목록(현재 ECC 99개: Django, 기타 언어, 네트워크/홈랩, ML/벤치마크/리서치, 콘텐츠/마케팅/비즈니스, 산업 운영/의료/과학). `install.sh`가 읽는다 |
| `bootstrap.sh` | 이 문서의 "설치 요청 처리 절차"·"초기화 절차"로 전역 스킬 `openskill`(`~/.openskill/skill/openskill/SKILL.md`)을 만들고, 설치된 AI 툴의 전역 스킬 디렉토리에 링크한다. 옛 이름 `openskill-install`의 링크·기록·폴더가 있으면 우리 것만 지우고 옮긴다. 옛 상태 폴더 `~/.openskill-install`이 있으면 `~/.openskill`로 옮긴다(옮기기 전에는 모든 스크립트가 옛 폴더를 계속 쓴다). 이 문서를 고치면 다시 실행한다 |
| `install.sh`, `lib/` | 위 문서를 따라 설치·링크하는 스크립트. 프로젝트 폴더에서 `<저장소>/install.sh`로 실행한다(저장소 폴더와 그 아래는 거절한다). 옵션: `--dry-run`(명령만 출력), `--link-only`(설치 생략, 링크 재생성), `--update-clones`(기존 clone을 `git pull --ff-only`), `--update`(설치된 clone·Claude 플러그인·CLI만 갱신, 실패한 저장소는 건너뛰고 끝에 종료 1), `--local-only`(지역 스킬만 처리), `--prune`(선택에서 빠진 저장소의 링크와 Claude 플러그인 삭제, 없으면 `STALE`로 보고만 함. 선택이 하나도 없어도 된다), `--project <폴더>`(기본값 현재 폴더). `--dry-run`이 아니면 `$OPENSKILL_HOME/lock`을 잡고, 잡혀 있으면 `다른 설치가 실행 중`으로 멈춘다 |
| `schedule.sh`, `scripts/daily-update.sh` | 매일 자동 갱신(macOS, 기본 06:00). `schedule.sh install [--at HH:MM]`·`status`·`run`·`remove`. openskill 저장소, 전역 선택, 지역 스킬이 있는 프로젝트를 `install.sh --update`로 갱신하고 `~/.openskill/updates/`에 기록한다. 계약은 [F10](docs/design/daily-update/api_spec.md) |
| `uninstall.sh` | 설치한 것을 지우는 스크립트("초기화 절차"). 링크·플러그인만 삭제하고 실제 파일은 백업으로 옮긴다. `--dry-run`이 아니면 `install.sh`와 같은 잠금을 잡는다 |
| `snapshot.sh` | 설치 상태(링크, 플러그인, 툴 디렉토리, 훅 등)를 파일로 남긴다. 실행끼리 `diff -r`로 비교한다 |
| `tests/` | 스크립트 동작을 임시 HOME에서 확인하는 시험(`tests/*_test.sh`). 파일마다 통과하면 `PASS ...`를 출력하고 종료 0이다. 실제 HOME을 건드리지 않는다. 선택 계약은 `selection_test.sh`, 잠금은 `lock_test.sh`, 웹 서버는 `web_install_test.sh`가 확인한다 |
| `reports/` | 실행 기록(보고서, 로그, 스냅샷). git 제외 |

## 설치 원칙

1. **설정 그대로 설치한다.** 설정 파일 두 개의 체크를 그대로 따르고, `미설치`(기본값)인 항목은 건드리지 않는다. 설정은 에이전트가 임의로 정하지 않고 사용자가 고른 대로 만든다. 고르는 경로는 터미널("설치 요청 처리 절차")과 웹("웹 설치 절차") 두 가지이며, 둘 다 `scripts/selection.py`로 검증·저장한다. `install.sh`는 도구를 설치하지 않으므로, 도구는 에이전트가 사용자 승인을 받고 설치 방법을 직접 실행한다.
   - **실행 위치**: 설치는 프로젝트 폴더(cwd)에서 한다. 저장소 위치는 상관없으며, 전역 스킬 `openskill`이 저장소 경로를 알려 준다.
   - **설정 파일**: 전역 `~/.openskill/manifest-setup.local.md`(`OPENSKILL_HOME`으로 변경 가능)는 AI 툴, 스킬의 `전역`, 도구의 `설치`를 기록한다. 지역 `<프로젝트>/manifest-setup.local.md`는 스킬의 `지역`만 기록한다. 각 파일의 다른 체크는 경고하고 무시한다.
   - **AI 툴**: 전역 파일의 "AI 툴 선택"에 체크한 툴에만 설치한다(모든 프로젝트가 같은 선택을 쓴다). Claude도 다른 툴과 같은 선택 대상이며, 하나 이상 골라야 한다. 설치되지 않은 툴은 선택할 수 없다.
   - **전역**: 계정 루트(`$HOME`)에 있는 각 툴의 디렉토리에 바로 링크한다. 예: `~/.claude/skills/`, `~/.agents/skills/`. Claude 명령은 `--scope user`로 실행한다.
   - **지역**: 설치를 실행한 프로젝트 루트 아래 각 툴의 디렉토리에만 링크한다. 예: `<프로젝트>/.claude/skills/`, `<프로젝트>/.agents/skills/`. Claude 명령은 프로젝트 루트에서 `--scope project`로 실행한다.
   - **예외**: 설치 보류 항목(knowledge-work-plugins, billion-context, Continuous-Claude-v3)과 범위 제한(gstack·agentmemory 전역 전용, spec-kit 지역 전용), 수동 단계(agentmemory 메모리 서버 실행, caveman 프록시·CLI, context-mode의 Claude 외 툴 MCP 등록)은 [manifest-setup.md](manifest-setup.md)의 항목별 `>` 안내를 따른다. 스크립트는 건너뛸 때 경고를 출력한다.
2. **스킬은 저장소가 정의한 폴더를 그대로 쓴다.** 방법은 [manifest-skill-origin.md](manifest-skill-origin.md)와 [manifest-tool-origin.md](manifest-tool-origin.md)의 항목별 "설치 방법"에 기록한다. 스크립트는 저장소를 `<저장소>/works/<repo>`에 clone하고, 그 설치 방법이 설치하는 스킬 폴더(`plugin.json`의 `skills` 목록, `skills` CLI가 복사하는 폴더)를 링크한다. `npx skills add`는 실행하지 않는다. 같은 폴더를 원본에서 직접 링크하기 때문이다. 일부 저장소(hallmark, astryx, 21st-dev, hairline, unslop, univer, modern-web-guidance, ag-ui, plannotator, chrome-devtools-mcp, claude-code-setup, openui)는 `lib/repos.sh`가 clone 안 `SKILL.md`에 "사용자가 쓰는 언어로 답한다"는 reply-language 블록(표식 주석으로 감싼 문단)을 넣는다. `--update-clones`는 `git pull` 전에 이 블록을 지우고, pull이 성공하면 다시 넣으며, 실패하면 지운 파일에 되돌린다.
3. **설치 방식은 저장소 유형에 따라 다르다.** 유형별 처리는 아래 표와 같다. 다른 툴용 설치 옵션(`--host codex` 등)은 쓰지 않는다.

   | 유형 | 저장소 | Claude를 선택했을 때 | 다른 툴 |
   |------|--------|----------------------|---------|
   | 스킬 폴더형 | agentmemory, diagram-design, archify, emilkowalski-skills, web-design-guidelines, hallmark, find-skills, asd-ste100-skill, onyx, hairline, univer, openui, openworker, orca, pptx, remotion-skills, ffmpeg-skill, pctf-prompt, agent-harness | 원본을 `.claude/skills/`에 링크 | 원본을 링크 |
   | Claude 플러그인형 | andrej-karpathy-skills, superpowers, ECC, Understand-Anything, claude-mem, mattpocock-skills, caveman, ui-ux-pro-max-skill, taste-skill, impeccable, frontend-design, pstack, ponytail, context-mode, last30days-skill, claude-kit(Claude를 고를 때만), astryx, 21st-dev, unslop, modern-web-guidance, ag-ui, chrome-devtools-mcp, claude-code-setup, skill-creator, claude-trading-skills, rust-anything | `claude plugin install`(훅·에이전트·명령 포함, Claude 플러그인 캐시에 별도 복사됨) | 원본 clone의 플러그인 스킬 폴더를 링크 |
   | 플러그인 + 스킬 폴더 | plannotator | `claude plugin install`. 플러그인 루트에 스킬 목록이 없어 Claude에는 다시 링크하지 않음 | clone의 `apps/skills/core`를 링크. 바이너리·훅은 수동 |
   | Claude 전용 설치 도구 | gstack, spec-kit, graphify | 저장소의 Claude용 설치 명령을 실행 | Claude 설치 결과를 링크. Claude를 선택하지 않으면 설치하지 않는다 |

   - Claude 플러그인형은 Claude 쪽이 플러그인 캐시 복사본이므로, 원본을 수정해도 Claude에는 반영되지 않는다.
   - **제외 스킬**: [skill-excludes.md](skill-excludes.md)에 적힌 스킬은 저장소를 설치해도 링크하지 않는다. Claude 플러그인 안의 스킬은 빠지지 않는다. 목록을 바꾸는 것은 사용자 결정이며, 에이전트가 임의로 더하거나 빼지 않는다.
4. **각 툴에는 원본을 symlink 한다.** 링크는 항목(스킬 폴더) 단위이며, 각 툴의 기존 내용은 건드리지 않는다. 원본 위치(`<저장소>/works`)는 `OPENSKILL_STORE` 환경변수로 바꿀 수 있고, 저장소나 원본을 옮기거나 지우면 링크가 깨진다(옮기면 `bootstrap.sh`와 `install.sh --link-only`를 다시 실행한다).
   - **symlink를 쓰고 junction은 쓰지 않는다.** junction은 Windows NTFS 전용(디렉토리만, 로컬 볼륨만, 절대 경로만)이라 macOS/Linux에는 없다. symlink는 파일·디렉토리 모두 되고 `readlink`로 링크 소유를 판정할 수 있다. Windows는 지원 대상이 아니며, 지원하게 되면 `mklink /J`를 대안으로 검토한다.
   - **플러그인을 쓸 수 없는 환경**: Claude를 골랐는데 `claude` CLI가 없으면, 플러그인형 저장소는 저장소 설치 가이드의 수동 방식처럼 스킬 폴더를 `.claude/skills/`에 링크한다. 훅·에이전트·명령은 설치되지 않으며 스크립트가 경고한다.
5. **확인되지 않은 것은 확정하지 않는다.** 근거가 없는 경로에는 링크하지 않고, 충돌과 건너뜀은 항상 출력한다. 보고할 때는 확인한 것은 맞다, 실패한 것은 틀리다, 확인하지 못한 것은 모른다고 구분해 쓴다.

## 설치 요청 처리 절차

사용자가 `/openskill`, "스킬 설치해줘", "스킬 골라서 설치해줘"처럼 설치를 요청하면 이 순서를 따른다. `/openskill`은 질문으로 범위를 다시 묻지 않고 바로 picker를 연다.

**공통 규칙**
- 항목 선택(2단계)은 `picker.html`에서만 받는다. 에이전트가 기본값을 정하거나 대신 고르지 않는다. 자유 입력은 받지 않는다(지역은 지금 프로젝트로 정해진다). AI 툴 유지/바꾸기, clone 갱신, 설치 승인은 질문 도구로 받는다.
- 승인 지점: ① 선택 확인(3단계) ② 기존 설정 파일 처리(4단계) ③ dry-run 뒤 설치(5단계) ④ 도구 설치(5단계) ⑤ 초기화("초기화 절차") ⑥ 토큰을 쓰는 실행 테스트. 승인 없이 다음으로 넘어가지 않는다. 경로마다 승인 지점이 있다. 터미널 경로는 질문 도구로 ①~⑥을 받는다. 웹 경로는 미리보기 확인 뒤 **이대로 설치** 버튼 1번이 ①②③을 대신하고, ④ 도구 설치·`--prune`·⑤ 초기화·⑥ 토큰 테스트는 하지 않는다. 파일로 연 `picker.html`은 설정 파일을 쓰지 않고 `install.sh`를 실행하지 않는다. 그때 설치는 에이전트가 `picker-selection.json`을 `selection.py apply`로 반영한 뒤에만 한다.
- 멈춤 조건: 명령이 0이 아닌 코드로 끝남, `Broken links`가 0이 아님, 선택한 스킬의 `linked 0 source(s)`, [skill-name-conflicts.md](skill-name-conflicts.md)에 없는 이름 충돌, 툴 스킬 디렉토리 밖에 생긴 파일(예: `~/.claude/CLAUDE.md`, `~/.claude/settings.json`의 훅). 원문을 보여 주고 계속할지 묻는다. `selection.py verdict <log>`가 이 줄들을 뽑는다. 종료 코드와 툴 디렉토리 밖 변경은 따로 본다.
- 실행 기록은 `<저장소>/reports/<YYYYMMDD>-<프로젝트 폴더 이름>-run<N>/`(git 제외)에 남긴다: `logs/`(모든 명령 출력), `snapshot/`(`<저장소>/snapshot.sh` 결과), 두 설정 파일 사본, `install-report.md`. 세션 임시 폴더에만 두지 않는다.

0. **전역 스킬과 위치 확인.**
   - **`/openskill`이면** cwd가 저장소 폴더여도 스킬 설치를 하지 않고 끝내지 않는다. 전역 스킬이 없거나 AGENTS.md보다 오래됐으면 `./bootstrap.sh --dry-run` 결과를 보여 주고 승인을 받아 `./bootstrap.sh`를 실행한 뒤 1단계로 간다.
   - **저장소 폴더에서 `스킬 설치해줘`처럼 말했으면** 스킬 설치는 하지 않는다. `~/.openskill/skill/openskill/SKILL.md`가 없거나 AGENTS.md보다 오래됐으면 `./bootstrap.sh --dry-run` 결과를 보여 주고 승인을 받아 `./bootstrap.sh`를 실행한다. 그다음 사용법을 안내하고 끝낸다. 안내 내용: 링크된 툴 디렉토리 목록, "스킬을 설치할 프로젝트 폴더로 이동해 AI 툴을 열고 `/openskill` 또는 `스킬 설치해줘`라고 요청", 그때 진행되는 순서(1~7단계 요약), 전역/지역/미설치의 뜻, 초기화는 `스킬 초기화해줘`.
   - **프로젝트 폴더에서 요청했으면** 1단계부터 진행한다. 이때 전역 스킬이 없으면(저장소 경로를 알려 주고 요청한 경우) 위처럼 저장소에서 `bootstrap.sh`를 먼저 실행한 뒤 이어 간다.
   - `install.sh`가 `AGENTS.md가 openskill 스킬보다 새로움` 경고나 `옛 이름 openskill-install 링크가 남아 있음` 경고를 내면 `bootstrap.sh`를 다시 실행한다. 옛 이름(`openskill-install`) 링크는 `bootstrap.sh`가 우리 링크일 때만 지우고 새 이름으로 옮긴다.
1. **AI 툴 확인 (CLI 모드 포함).** 툴마다 CLI와 앱/확장을 따로 확인하고 결과를 표로 보여 준다. CLI 모드는 반드시 확인한다. CLI로만 로드 테스트(6단계)를 할 수 있기 때문이다. 전역 설정 파일에 "AI 툴 선택"이 이미 있으면 확인 결과와 함께 현재 선택을 보여 주고 `유지` / `바꾸기`만 묻는다.

   | 툴 | CLI 확인 | 앱/확장 확인 | 스킬 경로(CLI도 같음) | 로드 테스트 (6단계) |
   |----|----------|--------------|------------------------|---------------------|
   | Claude | `command -v claude` | - | `~/.claude/skills` + 플러그인 | `claude plugin list`, `claude -p` 확인 프롬프트 |
   | Codex | `command -v codex` | - | `~/.agents/skills` | `codex exec` 확인 프롬프트 (`</dev/null` 필수) |
   | Gemini | `command -v gemini` | - | `~/.agents/skills` | `gemini skills list`의 `Location` 대조 (토큰 없음) |
   | Cursor | `command -v cursor-agent` | `test -d /Applications/Cursor.app` | `~/.cursor/skills` | `cursor-agent -p` 확인 프롬프트 (`agent login` 필요) |
   | Cline | `command -v cline` | `find ~/.vscode/extensions ~/.cursor/extensions -maxdepth 1 -name 'saoudrizwan.claude-dev*'` | `~/.agents/skills` | CLI가 있으면 확인 프롬프트, 없으면 파일 검사만 |
   | Antigravity | `command -v agy` (`antigravity`는 IDE 실행기) | `ls -d /Applications/Antigravity*.app` | `~/.gemini/antigravity/skills`(= `~/.gemini/config/skills`) | `agy -p` 확인 프롬프트 |

   - 경로는 하나씩 검사한다. 여러 glob을 한 명령에 넣지 않는다. zsh는 맞는 파일이 없는 glob을 오류로 처리해서 설치된 툴을 "없음"으로 오판한다(2차 실행에서 Cline).
   - Claude도 다른 툴과 같은 선택지다. 지금 이 절차를 실행하는 툴이 무엇이든 상관없이, 설치된 툴만 선택지로 보여 준다. 사용자가 설치되지 않은 툴을 요청하면 "<툴>이 설치되어 있지 않아 설치할 수 없습니다"라고 안내하고 그 툴은 선택에서 뺀다. CLI가 없고 앱/확장만 있으면 "<툴> CLI가 설치되어 있지 않아 CLI 모드로는 설치·테스트할 수 없습니다"라고 안내한다. 선택은 받되 로드는 "모름"이 된다.
   - 확인 결과가 분명하지 않으면(예: 다른 위치에 설치됨) "확인할 수 없음"이라고 알리고, 사용자가 설치를 확인해 준 경우에만 선택지에 넣는다.
   - 같은 디렉토리를 함께 쓰는 툴이 있음을 알린다(전역 `~/.agents/skills` = Codex·Cline·Gemini, 지역 `.agents/skills` = Claude를 뺀 다섯 툴). 그래서 하나만 골라도 같은 디렉토리를 읽는 다른 툴에도 스킬이 보인다.
2. **항목 선택.** `/openskill`은 1단계 표를 보여 준 뒤 질문 없이 이 단계로 와 picker를 연다. 설치 요청도 여기서 picker를 연다. 질문 도구로 스킬·도구 범위를 묻지 않는다.
   1. `<저장소>/scripts/build-picker.py`를 실행한다. 생성기는 [manifest-setup.md](manifest-setup.md)와 두 설정 파일의 체크를 읽고, 설정 파일은 쓰지 않는다. 파일이 없거나 체크가 없으면 미설치다.
   2. 이 단계에서 `open <저장소>/picker.html`을 실행해 브라우저로 연다. 파일을 채팅에만 적고 열지 않으면 이 단계는 끝난 것이 아니다. 사용자가 웹 경로를 요청했으면 이 단계부터 5단계 대신 "웹 설치 절차"를 따른다. 화면은 용도, 이름, 설치 상태 박스(`미설치` / `전역` / `지역` / `설치`), 세부 설명을 보여 준다. 보류 3개와, Claude를 고르지 않았을 때의 gstack·spec-kit·graphify·claude-kit는 선택 불가다. gstack·agentmemory는 전역/미설치, spec-kit은 지역/미설치만 고를 수 있다.
   3. 사용자에게 박스에서 범위를 고른 뒤 **이 선택으로 설치**를 누르라고 한다. 파일로 연 화면에서 그 버튼은 `picker-selection.json`만 내려받는다. 전역을 바꾸면 모든 프로젝트에 영향이 있다. 지역은 지금 프로젝트다. `미설치`는 그 항목을 설치하지 않고, 이미 링크가 있으면 5단계 뒤 `STALE`로 보고 `--prune` 승인을 따로 받는다.
   4. 내려받은 파일을 읽는다. 다운로드 폴더의 `picker-selection.json`과 프로젝트의 같은 이름 파일 중 더 새로운 것을 쓴다. 파일이 없으면 멈추고, 다시 내려받으라고 한다. 에이전트가 선택을 채우지 않는다.
   5. JSON의 `selections[].choice`만 선택으로 쓴다. 허용 값은 스킬 `미설치`·`전역`·`지역`, 도구 `미설치`·`설치`다. `python3 <저장소>/scripts/selection.py check <json> --tools <1단계 툴>`이 종료 0이면 진행한다. 0이 아니면 멈추고 `ERROR:` 줄을 보여 준다. JSON의 `tools`는 1단계 질문의 기본값으로만 쓴다.
   3. **도구 설치 방식.** `설치`를 고른 도구의 방식이 여러 가지면(예: pip / uv / GitHub Action) 3단계 확인 전에 질문 도구로 묻는다. 설치 방법이 대화형이거나 상시 서버를 띄우면(예: `npx e2e init`, `paperclipai onboard`) 그 사실과 "수동 필요"가 될 수 있음을 함께 알린다.
   4. **clone 갱신.** 고른 저장소 중 `<저장소>/works/<repo>`에 이미 받은 것이 있으면 목록을 보여 주고 `갱신`(`--update-clones`, `git pull --ff-only`) / `그대로`를 묻는다. 없는 것은 새로 clone한다.
3. **선택 확인.** picker JSON의 스킬 52·도구 30(`selections` 82개 전부. 선택 불가 항목은 `미설치`)과 1단계에서 정한 AI 툴을 하나의 표(항목 | 선택 | 기록할 파일 | 방식)로 보여 주고, clone 갱신 여부도 함께 승인을 받는다. 승인 전에는 설정 파일을 만들지 않는다. 선택 파일이 없거나 항목이 샘플과 다르면 멈춘다.
4. **설정 파일 생성.** 승인한 picker JSON을 프로젝트 폴더에서 `python3 <저장소>/scripts/selection.py apply <json> --tools <툴>`로 반영한다. 스킬 `전역`과 도구 `설치`는 `~/.openskill/manifest-setup.local.md`에, 스킬 `지역`은 `<프로젝트>/manifest-setup.local.md`에 체크하고, `미설치`는 그 파일에서 미설치로 둔다. 한 파일에서 `전역`인 스킬은 다른 파일에서 `미설치`로 둔다. 스크립트가 잠금 안에서 이미 있는 파일을 `<파일>.bak`으로 백업하고 샘플에서 두 파일을 새로 만든다(체크는 JSON 기준이라 일부 수정과 처음부터 다시 선택의 결과가 같다).
   - 바꾸는 줄은 "AI 툴 선택"의 체크(전역 파일만)와 항목별 `설치 선택`의 체크뿐이다. 설명 문구는 바꾸지 않는다.
   - 확인: `diff <저장소>/manifest-setup.md <파일>`에 이 줄들만 나와야 한다.
5. **설치.** 프로젝트 폴더에서 `<저장소>/install.sh --dry-run [--update-clones]` 결과(대상 항목, 범위, `Link tools`)를 보여 주고 승인을 받은 뒤 같은 옵션으로 `<저장소>/install.sh`를 실행한다. 출력은 `logs/install.log`에 저장한다. `설치`로 고른 도구는 승인한 방식으로 [manifest-tool-origin.md](manifest-tool-origin.md)의 설치 방법을 실행하고 출력은 `logs/tools.log`에 저장한다. 수동 단계(예: agentmemory 메모리 서버, context-mode의 Claude 외 툴 MCP 등록)는 manifest-setup.md 항목의 `>` 안내대로 실행 방법을 보여 주고, 툴 설정 파일을 바꾸는 단계는 사용자 승인을 받고 백업한 뒤 실행한다. 하지 않았으면 보고서에 "수동 필요"로 적는다.
   - `npx`/`npm`으로 받는 패키지는 먼저 `npm view <패키지> repository.url`로 manifest의 저장소와 같은지 확인하고, 확인한 버전을 고정해(`<패키지>@<버전>`) 실행한다. `e2e`처럼 이름이 흔한 패키지가 있기 때문이다.
   - 도구 명령은 `</dev/null`과 `timeout`을 붙여 실행한다. 대화형 입력을 요구하면 실패로 기록하고 "수동 필요"로 둔다. 기본값을 받는 플래그(`--yes` 등)는 사용자가 그 기본값을 고른 경우에만 쓴다.
   - 상시 서버를 띄우는 명령(예: `paperclipai onboard`)은 시간이 초과되면 남은 프로세스(`pgrep`, `lsof -iTCP -sTCP:LISTEN`)를 확인해 보고한다.
   - 프로젝트가 git 저장소이고 설치 명령이 파일을 만들면(예: `specify init --here --force`), 실행 전에 `git status --porcelain`과 작업 파일 백업을 남기고 실행 뒤 비교한다. 추적 파일이 바뀌었으면 멈춘다.
6. **테스트.** 보고서를 쓰기 전에 `<저장소>/snapshot.sh <저장소>/reports/<run>/snapshot`을 실행하고, 그 결과로 판정한다.
   - 파일: `tool-dirs.tsv`에서 이번에 설치한 항목은 모두 `ok`여야 한다. 저장소 × 디렉토리별 링크 수는 `links-per-repo-dir.tsv`로 확인한다.
   - 로드 (CLI 모드, 지역 항목이 있으면 그 프로젝트 루트에서 실행):
     - Gemini: `~/.agents/skills`(지역이면 `<프로젝트>/.agents/skills`)의 링크가 모두 `gemini-locations.txt`에 있으면 **맞음**. Gemini는 신뢰한 폴더의 지역 스킬만 보여 준다. 지역 링크가 목록에 없고 출력에 `untrusted folder`가 있으면 틀림이 아니라 **모름**으로 두고, 사용자에게 그 폴더에서 `gemini`를 열어 신뢰하도록 안내한 뒤 다시 확인한다. 에이전트가 신뢰 설정을 바꾸지 않는다. 지역이 같은 이름의 전역을 덮는 것(`Skill conflict detected: ... is overriding`)은 정상이며 보고서에 적는다.
     - Claude 플러그인: `claude-plugins.tsv`의 `enabled`로 설치만 **맞음**으로 판정한다.
     - 확인 프롬프트(사용자가 토큰 사용에 동의했을 때): `claude -p`, `codex exec`, `cursor-agent -p`, `agy -p`, `gemini -p`에 같은 프롬프트를 한 번씩 보낸다. 프롬프트는 "도구를 쓰지 말고, 지금 쓸 수 있는 스킬 목록만 보고 각 이름에 `name=yes|no`로 답하라"는 내용이다. 이름은 툴마다 전역·지역 대표 스킬과 **존재하지 않는 가짜 이름 하나**로 한다. 가짜 이름에 yes라고 하면 그 응답은 믿지 않는다(모름). 프롬프트와 출력은 `logs/cli/`에 저장한다. `codex exec`는 `</dev/null`이 없으면 stdin을 기다리며 멈춘다. `disable-model-invocation: true`인 스킬은 모델 목록에 나오지 않으므로 대표 스킬로 쓰지 않는다.
     - 판정: 실제 스킬은 yes, 가짜 이름은 no이면 **맞음**. 사용 한도·인증·네트워크 오류(429, `usage limit`, `login`, 503)는 **모름**으로 두고 오류 원문과 다시 시도할 시각을 적는다.
     - Codex가 `Exceeded skills context budget`을 출력하면 일부 스킬이 모델에 전달되지 않는 것이므로 **틀림**으로 적고, 누락 수와 전역 스킬 수를 보고해 줄일지 묻는다.
     - context-mode를 Claude 외 툴에 링크했으면, 그 툴에 MCP 서버가 등록됐는지(`codex mcp list`, `gemini mcp list` 등 또는 세션의 `ctx stats`) 확인한다. 등록하지 않았으면 그 툴의 context-mode는 **틀림**(스킬만 있고 도구 없음)으로 적는다.
     - 명령이 없거나 동의하지 않은 툴은 **모름**.
   - 이전 실행이 있으면 `diff -r reports/<이전>/snapshot reports/<이번>/snapshot`을 실행하고, 차이를 보고서에 적는다.
   - `install.sh` 출력에서 `Broken links`, `Stale links`, `CONFLICT`, `SKIP`, `WARN`, `linked 0` 줄을 모은다.
   - `STALE`은 설정에서 `미설치`로 바꾼 저장소의 링크가 남아 있다는 뜻이다. 남은 링크도 그 툴에 스킬로 보이고, 스킬 수 한도(Codex 등)를 넘기거나 이름 충돌을 만든다. 목록을 보여 주고 승인을 받은 뒤 `<저장소>/install.sh --prune`으로 지운다. `claude plugin <이름>`이 붙은 `STALE`은 Claude 플러그인이며 `--prune`이 함께 제거한다. 승인하지 않으면 보고서에 적는다.
   - 토큰을 쓰는 실행 테스트(`claude -p`, `codex exec` 등)는 사용자가 동의할 때만 한다.
7. **설치보고서.** `<저장소>/reports/<run>/install-report.md`에 쓰고, 요약과 경로를 사용자에게 알린다.
   - 작성 일시, 설정 파일, AI 툴 확인 결과(설치됨 / 미설치 → 설치할 수 없음 / 확인할 수 없음)
   - 항목 × 툴 표. 판정은 세 가지로만 쓴다.
     - **맞음**: 6단계에서 실제로 확인했다. 근거로 명령과 출력 요약을 적는다.
     - **틀림**: 확인했는데 실패했다. 오류나 출력 원문을 적는다.
     - **모름**: 확인할 수단이 없거나 확인하지 않았다. 이유를 적는다.
   - 추정으로 **맞음**을 쓰지 않는다. 명령이 성공으로 끝났다는 것만으로 로드됐다고 쓰지 않는다.
   - 비교 기준 표(`snapshot/summary.txt`), 이전 실행과의 차이, 툴 디렉토리 밖에 생긴 변경
   - 건너뛴 항목, 충돌, 경고 원문, 결정이 필요한 항목(새 이름 충돌 등), 수동으로 할 일

## 웹 설치 절차

사용자가 웹으로 설치하겠다고 하면 쓴다. "설치 요청 처리 절차"의 0~1단계(전역 스킬, AI 툴 확인)는 먼저 거치고, 2~5단계는 화면이 대신한다. 멈춤 조건과 실행 기록은 그 절의 공통 규칙을 따른다. 상세 계약은 [F09](docs/design/web-install/api_spec.md)다.

1. **서버 시작.** 프로젝트 폴더에서 `python3 <저장소>/scripts/serve-picker.py [--port N] [--project <폴더>]`를 실행한다(기본 포트 8765, `127.0.0.1`에만 연다). 시작 줄 `http://127.0.0.1:<port>/ (project: <폴더 이름>) open: <열기 파일>`이 나온다.
2. **화면 열기.** `open <열기 파일>`로 연다. 열기 파일(`$OPENSKILL_HOME/open-<port>.html`, 권한 0600)에만 토큰이 있고, 서버가 끝나면 지워진다. 토큰이 든 `http://…#t=` 주소는 명령 인자로 넘기지 않는다(다른 OS 사용자가 `ps`로 읽는다). 새 탭이거나 "토큰이 맞지 않는다" 안내가 나오면 같은 파일을 다시 연다.
3. **선택과 미리보기.** 화면에서 AI 툴과 항목을 고르고 **미리보기**를 누른다. 서버가 설정 파일을 백업하고 쓴 뒤 `install.sh --dry-run`을 실행해 바뀌는 항목 표를 보여 준다. 취소, 15분 만료, 서버 종료는 설정 파일을 미리보기 전으로 되돌린다.
4. **설치.** 표를 확인하고 **이대로 설치**를 누른다. 서버가 `install.sh`와 `snapshot.sh`를 실행하고 `reports/` 아래에 기록한 뒤 결과(성공 / 확인 필요 / 실패)를 보여 준다.
5. **끝내기.** 서버를 띄운 터미널에서 Ctrl-C를 누른다.

- **승인**: 3단계의 미리보기 확인과 4단계의 **이대로 설치** 버튼이 승인이며, 사용자가 직접 누른다. 에이전트는 브라우저 자동화로도 화면의 선택, 미리보기, 설치 버튼을 대신 누르지 않는다.
- **강제 종료**: 서버가 강제로 꺼졌으면(SIGKILL, 정전) 다시 켤 때 설정 파일이 미리보기 전으로 돌아간다.
- **웹에서 하지 않는 것**(터미널 경로로 넘긴다): Claude 전용 설치 도구 gstack·spec-kit·graphify(서버가 `terminal_only`로 거절), 도구 설치(`설치` 체크는 기록하고 "수동 필요"로 표시), `--update-clones`, `--prune`(`STALE` 줄만 보여 줌), 초기화, 토큰을 쓰는 로드 테스트, `install-report.md`.
- **동시 실행**: 웹과 터미널 어느 쪽이든 설치 중이면 잠금 때문에 다른 쪽은 `다른 설치가 실행 중`으로 멈춘다.

## 자동 갱신 절차

사용자가 매일 자동 갱신을 켜거나 끄라고 하면 쓴다. 상세 계약은 [F10](docs/design/daily-update/api_spec.md)이다.

1. **등록.** `<저장소>/schedule.sh install [--at HH:MM]`을 실행한다. 사용자가 요청했을 때만 등록하고, 설치 절차에서 임의로 켜지 않는다. 시각이 이미 지났으면 첫 갱신이 바로 시작되고, 모든 프로젝트의 스킬이 바뀔 수 있음을 먼저 알린다.
2. **권한.** macOS가 `openskill-update`의 문서 폴더 접근을 물으면 사용자가 직접 허용한다. 에이전트가 대신 누르지 않는다.
3. **확인.** `<저장소>/schedule.sh status`와 `~/.openskill/updates/<실행>/log`로 결과를 확인한다. `failed`이면 실패한 저장소와 원문을 보여 준다.
4. **제외와 되돌리기.** `~/.openskill/update-hold`에 저장소 이름을 한 줄씩 적으면 갱신하지 않는다. 이전 커밋은 `changes.tsv`에 있다. 되돌리기는 사용자가 요청할 때만 한다.
5. **해제.** `<저장소>/schedule.sh remove`. 저장소를 옮기면 `bootstrap.sh`를 실행한 뒤 다시 등록한다.

## 초기화 절차

사용자가 설치한 스킬을 모두 지우거나 처음부터 다시 설치하려고 하면 이 순서를 따른다. `<저장소>/uninstall.sh`가 실행하며, 지우기 전에 반드시 승인을 받는다. 전역과 모든 프로젝트의 링크가 대상이다(`~/.openskill/install-links` 기준).

1. **범위를 묻는다.** 남길 저장소(예: herdr, 전역 스킬 `openskill`)를 묻는다. 다음 네 가지도 각각 `제거` / `유지`로 묻는다.
   - clone `<저장소>/works` (`--purge-store`): 유지하면 다음 설치에서 clone을 다시 받지 않는다(갱신은 `--update-clones`). 남길 저장소로 고른 clone은 `제거`를 골라도 옮기지 않는다.
   - 설치 도구가 추가한 uv 도구 graphifyy, specify-cli, pr-agent (`--purge-uv-tools`)
   - 툴 스킬 디렉토리 밖에 생긴 파일 `~/.claude/CLAUDE.md`, `~/.gstack`, `<프로젝트>/CLAUDE.md` (`--purge-outside`). gstack을 남길 저장소로 고르면 `~/.gstack`은 옮기지 않는다.
   - 전역 설정 파일 `~/.openskill/manifest-setup.local.md` (`--purge-setup`). 프로젝트 설정 파일은 지우지 않는다. `picker.html`은 설정 파일의 내용을 담지 않으므로 설정 파일을 지워도 `picker.html`에는 영향이 없다.
2. **미리 본다.** `<저장소>/uninstall.sh --dry-run --keep <저장소> [옵션]` 결과(삭제할 링크 수, 옮길 폴더, 제거할 플러그인·마켓플레이스)를 보여 주고 승인을 받는다.
3. **실행한다.** 같은 옵션으로 `<저장소>/uninstall.sh`를 실행한다. 스크립트는 다음을 한다.
   - 해제: 매일 자동 갱신 등록(`schedule.sh remove`). `--keep openskill`이면 남긴다
   - 삭제: `install-links`에 적힌 링크, 이 저장소의 Claude 플러그인(`--keep-data`), 플러그인이 남지 않은 마켓플레이스(`claude-plugins-official` 제외), gstack이 `~/.claude/settings.json`에 넣은 훅(원본은 백업)
   - 이동(`~/.openskill-backup/<시각>/files/`): gstack 폴더(`.gstack-owned`), graphify, spec-kit 산출물, ECC rules, 옵션으로 고른 항목
   - 기록: `before/`·`after/` 스냅샷, `uninstall.log`, `removed-links.tsv`(링크 대상), `moved.tsv`(원래 위치)
4. **확인한다.** `after/summary.txt`와 `tool-dirs.tsv`에 남긴 항목만 있는지 확인해 보고한다. 되돌릴 때는 `moved.tsv`로 옮긴 것을 되돌리고, `removed-links.tsv`로 링크를 다시 만든다(또는 각 프로젝트에서 `<저장소>/install.sh` 재실행).

## Flow

설치 요청 처리 절차 4~6단계에서 `install.sh`가 하는 일이다.

1. **설정**: 전역 설정 파일에서 AI 툴, `전역` 스킬, `설치` 도구를 읽고, `<프로젝트>/manifest-setup.local.md`(없으면 건너뜀)에서 `지역` 스킬을 읽는다. 전역 파일이 없거나 "AI 툴 선택" 구역이 없거나 체크가 없으면 오류로 멈춘다.
2. **원본 받기**: 저장소를 `<저장소>/works/<repo>`에 clone한다(이미 있으면 그대로 쓰고, `--update-clones`이면 `git pull --ff-only`). Claude를 골랐으면 플러그인형은 `claude plugin install`(CLI가 없으면 스킬 폴더 링크), Claude 전용 설치 도구는 그 설치 명령도 실행한다.
3. **링크 대상 수집**: 설치 원칙 3의 유형별로 스킬/룰 항목을 찾는다.
   - 스킬 폴더형: clone 안에서 항목별로 정한 폴더(`lib/repos.sh`의 `store_skills` 인자)
   - 플러그인형: clone의 플러그인 루트(`.claude-plugin/marketplace.json`의 `source`, 없으면 clone 루트). 그 안의 `.claude-plugin/plugin.json`에 `skills` 목록이 있으면 그 목록(하위 분류 폴더 포함)을, 없으면 `skills/*/`(`SKILL.md` 보유)를 쓴다.
   - Claude 전용 설치 도구: 설치 명령이 만든 `<scope>/.claude/skills/*`
   - 룰: Karpathy `.mdc`(clone), ECC rules(Claude를 골랐을 때만 `<scope>/.claude/rules/ecc/`에 복사)
4. **링크**: 수집한 항목을 아래 경로 표에서 선택한 AI 툴의 디렉토리에만 항목 단위로 링크한다. Claude에 이미 플러그인이나 설치 명령으로 들어간 항목은 Claude 디렉토리에 다시 링크하지 않는다.
   - 기존 심볼릭 링크는 교체하고, 실제 파일/폴더는 건드리지 않고 건너뛴다.
   - 링크 소유 정보는 `~/.openskill/install-links`(전역·모든 프로젝트, 절대 경로)에 기록한다. 같은 이름이 다른 저장소의 링크이거나 외부 링크이면 덮어쓰지 않고 건너뛰며, 충돌 목록을 출력한다. 어느 쪽을 링크할지의 결정은 [skill-name-conflicts.md](skill-name-conflicts.md)에 기록한다.
   - 기록된 링크의 저장소가 더 이상 선택되지 않았으면 `STALE`로 보고한다. 전역 디렉토리는 전역 파일, 이 프로젝트의 디렉토리는 프로젝트 파일로 판단하고, 다른 프로젝트의 링크는 건드리지 않는다. `--prune`이면 `works/` 또는 `.claude/skills/` 설치본을 가리키는 심볼릭 링크만 지우고 기록에서 뺀다. 지우는 일은 링크를 만들기 전에 해서, 같은 실행에서 충돌 결정의 승자가 그 이름을 받는다.
   - `install.sh`가 설치한 Claude 플러그인은 `~/.openskill/install-plugins`에 기록하고 같은 기준으로 `STALE` 보고와 `--prune`을 한다(`claude plugin uninstall --keep-data`). 기록에 없는 플러그인(사용자가 직접 설치했거나 이 기록이 생기기 전에 설치한 것)은 건드리지 않는다.
   - 선택을 해제한 툴의 기존 링크는 지우지 않는다.
   - 예전 방식(Claude 원본)으로 설치한 환경에서는 `~/.claude/skills/`에 `skills add`가 복사한 실제 폴더가 남아 있다. 이 폴더는 `SKIP (not a symlink)`로 건너뛰므로 그대로 Claude가 쓴다. 원본 링크로 바꾸려면 사용자 확인 후 그 폴더를 옮기고 다시 실행한다.
5. **검증**: 깨진 링크가 없는지 스크립트가 확인한다. 툴별 로드 확인은 설치 요청 처리 절차 6단계에서 에이전트가 한다.

## 저장소 추가 절차

사용자가 스킬이나 툴 추가를 요청하면 아래 순서로 등록한다. 내용은 사용자가 준 설명이 아니라 저장소(GitHub 설명, README, `plugin.json`, `SKILL.md`)에서 확인한 사실로 쓰고, 다르면 저장소 기준으로 쓴 뒤 차이를 알린다. 이미 있는 항목이면 새로 만들지 않고 기존 항목을 보완한다.

1. **스킬인지 툴인지 구분해 원본에 등록한다.**
   - **스킬**: 스킬·플러그인·룰로 설치되어 각 툴의 스킬 디렉토리에 링크할 수 있는 것 → [manifest-skill-origin.md](manifest-skill-origin.md)
   - **툴**: 바이너리·서비스·마켓플레이스·참고 자료처럼 스킬 디렉토리에 링크하지 않는 것 → [manifest-tool-origin.md](manifest-tool-origin.md)
   - 파일 끝에 다음 번호(`## N. <이름>`)로 추가하고, 저장소·공식 설명·선택 이유·장점·주의·설치 방법 항목을 채운다. `선택 이유`는 "이럴 때 고른다"와 핵심 기능을 한두 문장으로 쓰고(근거는 장점·주의), 토큰 절감 항목은 `[토큰: 쓰는 양/읽는 양]`을 앞에 붙인다. 설치 방법은 저장소 README의 Claude용 방식을 적는다. 스크립트는 이 방식으로 어떤 스킬 폴더가 설치되는지를 기준으로 링크한다(설치 원칙 2, 3).
2. **선택 항목을 추가한다.** [manifest-setup.md](manifest-setup.md)의 같은 구역(스킬은 `# 도구` 앞, 툴은 파일 끝)에 원본과 같은 설명과 `설치 선택` 블록을 넣는다. 기본값은 **미설치**다. 이미 만든 설정 파일(전역·프로젝트)은 다음 설치 요청 때 "기존 설정 유지" 절차로 옮기며, 기존 체크는 건드리지 않는다.
   - 스킬: `미설치` / `전역` / `지역` · 툴: `미설치` / `설치` (경로 줄 없음)
3. **용도별 문서에 넣는다.** [manifest-by-purpose.md](manifest-by-purpose.md)에서 맞는 카테고리의 표에 행을 추가하고, 맞는 카테고리가 없으면 새로 만들어 "한눈에 보기" 표에도 넣는다.
4. **스크립트와 범위를 맞춘다.**
   - 스킬은 `lib/repos.sh`에 설치 함수(유형에 따라 `store_skills`, `plugin_repo`, 또는 `claude_required`로 시작하는 Claude 전용 함수)와 `install_repo`의 분기를, 툴은 `repo_tool_unsupported` 목록에 이름을 추가한다. 빠뜨리면 체크했을 때 `Unknown repo`로 설치가 멈춘다.
   - 항목 수가 바뀌면 이 문서와 manifest 파일들의 범위 표기(`#1~N`, 저장소 개수)를 함께 고친다.
5. **검증한다.** 프로젝트 폴더에서 `<저장소>/install.sh --dry-run`이 `Processed N/N`으로 끝나는지, 새 항목을 체크한 임시 설정으로 dry-run 했을 때 기대한 명령이 나오는지, manifest-by-purpose.md의 항목·번호가 원본과 일치하는지 확인한다. 실제 설치 검증은 임시 `HOME`(`OPENSKILL_HOME`, `OPENSKILL_STORE`도 임시 경로)에서 한다.

## 도구별 경로

근거 표기: **확인** = `vercel-labs/skills` README의 에이전트 경로 표(해당 CLI가 실제로 쓰는 경로) 또는 저장소 문서, **미확인** = 근거 없음. 미확인 경로에는 링크하지 않는다.

### 전역 (`$HOME` 기준)

| 도구 | Skills | 근거 | Rules | 근거 |
|------|--------|------|-------|------|
| Claude | `~/.claude/skills/` | 확인 | `~/.claude/rules/` | 확인 |
| Codex, Cline, Gemini | `~/.agents/skills/` | 확인 | - | 미확인 (링크 안 함) |
| Antigravity | `~/.gemini/antigravity/skills/` | 확인 | - | 미확인 |
| Cursor | `~/.cursor/skills/` | 확인 | - | 미확인 |

이전 설치에서 쓰던 `~/.codex/skills`, `~/.cline/skills`, `~/.gemini/config/{skills,rules}`, `~/.gemini/antigravity/builtin/skills`, `~/.codex/rules`, `~/Documents/Cline/*`는 위 표와 맞지 않거나 근거가 없어 제외했다. Gemini는 `~/.gemini/skills`도 읽지만 `~/.agents/skills`와 함께 링크하면 같은 스킬이 중복 인식되어 `Skill conflict detected` 경고가 나므로 링크하지 않는다(`gemini skills list`로 확인). `~/.gemini/antigravity/skills`는 환경에 따라 `~/.gemini/config/skills`로의 심볼릭 링크일 수 있다.

### 지역 (프로젝트 루트 기준)

| 도구 | Skills | Rules | 근거 |
|------|--------|-------|------|
| Claude | `.claude/skills/` | `.claude/rules/` | 확인 |
| Codex, Cline, Cursor, Gemini, Antigravity | `.agents/skills/` (공유) | Cursor만 `.cursor/rules/` (`.mdc`) | 확인 (Cursor rules는 Karpathy 저장소 기준) |

### Rules 링크 규칙

형식이 맞는 툴에만 설치한다: Karpathy의 `.mdc` 룰 → Cursor(지역), ECC rules(Claude용 `.md` 디렉토리) → Claude만.

## 구조

```text
<어디든>/openskill/                 # 저장소 (위치 무관)
 ├── README.md, AGENTS.md, .gitignore
 ├── manifest-skill-origin.md, manifest-tool-origin.md
 ├── manifest-by-purpose.md       # 용도별 요약 (원본 변경 시 함께 수정)
 ├── manifest-setup.md             # 샘플 (git 포함)
 ├── skill-name-conflicts.md      # 이름 충돌 결정 기록
 ├── skill-excludes.md            # 링크하지 않을 스킬 목록
 ├── bootstrap.sh                  # 전역 스킬 openskill 생성·설치
 ├── install.sh                    # 프로젝트 폴더에서 실행
 ├── scripts/build-picker.py       # manifest-setup.md로 picker.html을 다시 만든다
 ├── scripts/selection.py          # 선택 검증·설정 파일 쓰기·멈춤 조건 줄 추출 (두 경로 공용)
 ├── scripts/serve-picker.py       # 웹 경로 서버
 ├── picker.html                   # 설치 요청 2단계 선택 화면 (생성 결과)
 ├── schedule.sh                   # 매일 자동 갱신 등록·확인·해제 (macOS)
 ├── scripts/daily-update.sh       # 매일 실행되는 갱신
 ├── uninstall.sh                  # 초기화 (백업 후 제거)
 ├── snapshot.sh                   # 설치 상태 기록
 ├── tests/                        # 임시 HOME에서 도는 시험 (*_test.sh)
 ├── lib/                          # common.sh, targets.sh, repos.sh
 ├── works/<repo>                  # clone (git 제외, OPENSKILL_STORE로 변경 가능)
 └── reports/<날짜>-<프로젝트>-run<N>/  # 실행 기록 (git 제외)

~/.openskill/                      # OPENSKILL_HOME으로 변경 가능
 ├── manifest-setup.local.md       # 전역 설정: AI 툴, 전역 스킬, 도구
 ├── install-links                 # 링크 소유 정보 (전역·모든 프로젝트)
 ├── install-plugins               # install.sh가 설치한 Claude 플러그인
 ├── lock/                         # 설치 잠금 (install.sh, uninstall.sh, selection.py apply, 서버. 실행 중만)
 ├── open-<port>.html              # 웹 경로 열기 파일 (서버 실행 중만, 0600)
 ├── updates/                      # 자동 갱신 기록 (30일)
 ├── update-hold                   # 갱신하지 않을 저장소 이름 (사용자가 만든다)
 ├── openskill-update.app          # 자동 갱신 전용 앱 (schedule.sh install)
 ├── repo                          # 저장소 절대 경로 (bootstrap.sh 기록)
 └── skill/openskill/SKILL.md  # bootstrap.sh가 이 문서로 생성
<프로젝트>/manifest-setup.local.md # 지역 설정: 지역 스킬
~/.openskill-backup/<시각>/        # uninstall.sh 백업 (OPENSKILL_BACKUP로 변경 가능)
```
