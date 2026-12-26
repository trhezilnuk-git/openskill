# Manifest Setup (샘플)

설치할 저장소의 설명과 설치 선택을 한 문서에서 정하는 **샘플**이다. 각 항목에는 [manifest-skill-origin.md](manifest-skill-origin.md)와 [manifest-tool-origin.md](manifest-tool-origin.md)의 내용(저장소 경로, 공식 설명, 선택 이유, 장점, 주의, 설치 방법)을 그대로 담았으므로, 이 문서만 보고 선택할 수 있다. 이 샘플을 복사해 설정 파일 두 개를 만든다.

| 설정 파일 | 읽는 체크 | 만드는 명령 |
|-----------|-----------|-------------|
| 전역 `~/.openskill-install/manifest-setup.local.md` | "AI 툴 선택", 스킬의 `전역`, 도구의 `설치` | `cp -n <저장소>/manifest-setup.md ~/.openskill-install/manifest-setup.local.md` |
| 지역 `<프로젝트>/manifest-setup.local.md` | 스킬의 `지역` | `cp -n <저장소>/manifest-setup.md <프로젝트>/manifest-setup.local.md` |

- `install.sh`는 프로젝트 폴더에서 실행하며, 각 파일에서 위 표의 체크만 읽는다. 다른 체크(예: 지역 파일의 `전역`)는 경고하고 무시한다. 나머지 설명은 읽지 않는다. 보통은 에이전트가 [AGENTS.md](AGENTS.md)의 "설치 요청 처리 절차"로 사용자에게 물어 두 파일을 만든다(`-n`: 이미 있으면 덮어쓰지 않는다).
- **기존 설정 유지**: 이 샘플이 바뀌어(항목 추가·설명 수정) 새 내용을 반영할 때는 파일마다 아래 순서로 기존 체크를 옮긴다.
  1. 백업: `cp manifest-setup.local.md manifest-setup.local.md.bak`
  2. 새 샘플 복사: `cp <저장소>/manifest-setup.md manifest-setup.local.md`
  3. 백업에서 항목마다 `설치 선택` 블록의 체크를 **항목 이름**(`## N. <이름>`) 기준으로 새 파일의 같은 항목에 옮긴다. 번호는 바뀔 수 있으므로 이름으로 찾는다. 새로 생긴 항목은 기본값(미설치)으로 둔다.
  4. 확인: `diff <저장소>/manifest-setup.md manifest-setup.local.md`에 체크 줄만 나오고, `install.sh --dry-run`이 이전과 같은 항목·범위를 출력하면 백업을 지운다.
- 설정 파일(`manifest-setup.local.md`)은 저장소의 `.gitignore`에 등록되어 있다. 프로젝트 폴더의 파일은 그 프로젝트의 `.gitignore`에 넣을지 사용자가 정한다.
- 항목마다 `설치 선택`에서 옵션 하나를 `[x]`로 체크한다. 기본값은 모두 **미설치**이다.
- **스킬** (#1~52, 원본 [manifest-skill-origin.md](manifest-skill-origin.md)): `<저장소>/works/<repo>`에 받아 "AI 툴 선택"에서 고른 툴에 링크하는 저장소. `미설치` / `전역` / `지역`
  - **전역**: 계정 루트(`~/.claude/skills/`, `~/.agents/skills/` 등)에 링크한다. Claude 명령은 `--scope user`로 실행한다. 전역 파일에 체크한다.
  - **지역**: `install.sh`를 실행한 프로젝트 루트(`<프로젝트>/.claude/skills/`, `<프로젝트>/.agents/skills/` 등)에만 링크한다. Claude 명령은 프로젝트 루트에서 `--scope project`로 실행한다. 그 프로젝트의 지역 파일에 체크한다.
- **도구** (#1~30, 원본 [manifest-tool-origin.md](manifest-tool-origin.md)): 스킬이 아닌 도구·서비스·마켓플레이스·참고 자료. `미설치` / `설치`. 에이전트 스킬 디렉토리에 링크하는 대상이 아니라서 전역/지역을 구분하지 않으며, 설치 위치는 각 도구의 설치 방법을 따른다. 전역 파일에만 체크한다. 자동 설치는 아직 지원하지 않는다.
- **공식 설명**은 GitHub 저장소 소개 문구 원문이다(해석을 괄호로 덧붙임). **설치 방법**은 각 저장소 README의 Claude용 방식이며 실제로 실행해 검증하지 않았다(superpowers 전역 설치만 검증). `install.sh`가 저장소 유형별로 이 방식을 어떻게 쓰는지는 [AGENTS.md](AGENTS.md)의 설치 원칙 3을 따른다. 상세 원칙은 [AGENTS.md](AGENTS.md) 참고.
- **선택 이유**는 고를 때 판단할 수 있도록 "이럴 때 고른다"와 핵심 기능을 한두 문장으로 요약한 것이다(근거는 같은 항목의 장점·주의). 토큰 절감 항목은 앞에 `[토큰: 쓰는 양]`(답변·코드 출력을 줄임), `[토큰: 읽는 양]`(모델이 읽는 도구 출력·파일을 줄임)으로 표시한다.
- 원본 내용이 바뀌면 이 문서의 항목 설명도 함께 고친다.

---

# AI 툴 선택

스킬을 설치할 AI 툴을 체크한다. 스킬 원본은 특정 툴이 아니라 공용 저장소(`<저장소>/works/<repo>`)에 clone되고, 체크한 툴마다 그 원본을 링크한다. Claude도 다른 툴과 같은 설치 대상이다. 링크 위치는 [AGENTS.md](AGENTS.md)의 "도구별 경로"를 따른다.

- 전역에서는 Codex·Cline·Gemini가 `~/.agents/skills`를 함께 쓴다. 지역에서는 Claude를 뺀 다섯 툴이 `<프로젝트>/.agents/skills`를 함께 쓴다. 그래서 이 중 하나만 체크해도 같은 디렉토리를 읽는 다른 툴에도 스킬이 보인다.
- Claude를 체크하면 Claude 플러그인형 저장소는 `claude plugin install`로 설치한다(훅·에이전트·명령 포함). Claude 전용 설치 도구(gstack, spec-kit, graphify)는 Claude를 체크해야 설치된다.
- 하나 이상 체크해야 한다. 이 구역이 없으면 `install.sh`가 오류로 멈춘다.
- 체크를 해제해도 이미 만든 링크는 지우지 않는다.

**설치 대상**
- [ ] Claude
- [ ] Codex
- [ ] Cline
- [ ] Gemini
- [ ] Antigravity
- [ ] Cursor

---

# 스킬

스킬·플러그인·룰을 공용 원본에 받아 고른 AI 툴에 링크하는 저장소(#1~52). 원본: [manifest-skill-origin.md](manifest-skill-origin.md)

## 1. andrej-karpathy-skills
- **저장소**: https://github.com/forrestchang/andrej-karpathy-skills (현재 `multica-ai/andrej-karpathy-skills`로 이전됨)
- **공식 설명**: "A single CLAUDE.md file to improve Claude Code behavior, derived from Andrej Karpathy's observations on LLM coding pitfalls." (Karpathy가 지적한 LLM 코딩 함정을 줄이는 단일 CLAUDE.md)
- **선택 이유**: 코드를 짜거나 고칠 때 에이전트가 근거 없는 가정, 요청보다 큰 수정, 필요 이상의 복잡함을 반복할 때. 한 장의 코딩 지침이라 다른 절차 스킬과 같이 쓰기 쉽고, Cursor에는 같은 내용의 룰도 들어간다. 절차 전체를 강제하는 용도는 아니다.
- **장점**: 잘못된 가정, 과한 복잡도 같은 LLM 코딩 함정을 줄이는 지침을 Skill로 제공하고, Cursor용 rule(`.mdc`)도 포함한다.
- **주의**: 플러그인 설치와 `CLAUDE.md` 복사(`curl -o CLAUDE.md`) 방식은 택일한다. Cursor rule은 clone한 `.cursor/rules/karpathy-guidelines.mdc`를 지역 설치에서만 링크한다.
- **설치 방법**: `claude plugin marketplace add forrestchang/andrej-karpathy-skills` → `claude plugin install andrej-karpathy-skills@karpathy-skills` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 2. gstack
- **저장소**: https://github.com/garrytan/gstack
- **공식 설명**: "Use Garry Tan's exact Claude Code setup: 23 opinionated tools that serve as CEO, Designer, Eng Manager, Release Manager, Doc Engineer, and QA" (CEO·디자이너·엔지니어링 매니저·릴리스·문서·QA 역할을 하는 23개 도구)
- **선택 이유**: 혼자 기획부터 배포까지 갈 때, CEO·디자이너·엔지니어링 매니저·릴리스·문서·QA 역할을 슬래시 스킬로 바꿔 가며 같은 작업을 다른 눈으로 보고 싶을 때. 역할 스킬 23개. Claude 전용이고 전역만 설치된다.
- **장점**: 한 사람이 기획, 설계, 리뷰, 배포, QA를 역할별 슬래시 스킬로 이어서 수행한다.
- **주의**: README의 안내 문구는 `CLAUDE.md`에 gstack 섹션을 추가해 `/browse`만 쓰고 `mcp__claude-in-chrome__*` 도구는 쓰지 않게 한다(이 문구는 자동 적용하지 않는다). `./setup`이 `~/.claude/skills/` 아래에 만드는 항목 구성은 아직 확인하지 않았다. 프로젝트 단위 적용(`./setup --team`)은 `install.sh`가 지원하지 않는다.
- **설치 방법**: `git clone --single-branch --depth 1 https://github.com/garrytan/gstack.git ~/.claude/skills/gstack && cd ~/.claude/skills/gstack && ./setup` (전역)

> 지역 설치는 `install.sh`가 지원하지 않는다 (전역만).

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 3. spec-kit
- **저장소**: https://github.com/github/spec-kit
- **공식 설명**: "💫 Toolkit to help you get started with SDD or any other process!" (Spec-Driven Development 등 프로세스를 시작하는 툴킷)
- **선택 이유**: 무엇을 만들지 문서로 합의한 뒤에만 코드를 쓰고 싶을 때. 스펙, 계획, 작업 목록을 프로젝트에 남기는 Spec-Driven Development다. `speckit-*` 스킬과 `.specify/`가 생긴다. Claude 전용, 지역 전용.
- **장점**: 구현 전에 스펙을 정의하는 절차를 슬래시 명령/스킬로 제공하며 여러 AI 코딩 에이전트에 같은 프로세스를 적용한다.
- **주의**: 프로젝트 단위로 파일을 생성하므로 **지역 전용**이다. `specify init --here --force`는 기존 프로젝트 파일을 덮어쓸 수 있다. Claude 통합은 기본으로 스킬(`.claude/skills/speckit-*`)을 설치한다. 프로젝트 루트에 `.specify/`를 만들고, `CLAUDE.md`가 없으면 `<!-- SPECKIT -->` 블록으로 새로 만든다(기존 `AGENTS.md`·`CLAUDE.md`는 유지)(specify 0.8.13 기준. `--non-interactive`, `--integration-options="--skills"`는 지원하지 않음). `uv`가 필요하다.
- **설치 방법**: `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git` → 프로젝트 루트에서 `specify init --here --force --integration claude`

> 지역 전용이다. 전역을 선택하면 무시된다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 4. superpowers
- **저장소**: https://github.com/obra/superpowers
- **공식 설명**: "An agentic skills framework & software development methodology that works." (실제로 동작하는 에이전트 스킬 프레임워크 및 개발 방법론)
- **선택 이유**: 에이전트가 계획 없이 바로 코딩할 때. 브레인스토밍, 계획, 실패하는 테스트, 디버깅, 리뷰 순서를 세션 시작부터 따르게 한다. 따로 부르지 않아도 절차 안내가 켜진다. 작은 수정만 할 때는 절차가 무거울 수 있다.
- **장점**: 브레인스토밍, 계획, TDD, 디버깅, 코드 리뷰를 조합 가능한 스킬로 묶어 일관된 개발 절차를 강제한다.
- **주의**: 세션 시작 시 스킬 사용을 안내하는 문구를 주입한다. ECC와 TDD·리뷰·디버깅 스킬이 겹쳐 같은 이름이 충돌할 수 있다.
- **설치 방법**: `claude plugin install superpowers@claude-plugins-official` (전역/지역, 전역 설치로 검증함)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 5. ECC
- **저장소**: https://github.com/affaan-m/ECC
- **공식 설명**: "The agent harness performance optimization system. Skills, instincts, memory, security, and research-first development for Claude Code, Codex, Opencode, Cursor and beyond." (스킬·본능·메모리·보안·조사 우선 개발을 제공하는 에이전트 하네스 최적화 시스템)
- **선택 이유**: 언어별 규칙, 훅, 에이전트, 스킬 280여 개를 한 번에 갖추고 싶을 때. 프롬프트를 다듬는 `prompt-optimizer`와, 만들기 전에 기존 패키지·스킬을 찾는 `search-first`가 들어 있다. 양이 많아 다른 항목과 같은 이름 스킬이 겹친다. 관련 없는 99개는 링크에서 빠진다.
- **장점**: 280여 개 스킬, 에이전트, 언어별 rules, hooks를 한 번에 제공한다.
- **포함 스킬 `prompt-optimizer`**: "Analyze draft prompts, detect intent and missing context, match ECC commands, skills, and agents, and output a ready-to-paste optimized prompt with diagnosis and rationale — advisory only, never executes the task." (초안 프롬프트를 분석해 의도와 빠진 맥락을 찾고, ECC 명령·스킬·에이전트를 연결해 바로 붙여 넣을 수 있는 최적화 프롬프트를 진단·근거와 함께 출력한다. 작업 자체는 실행하지 않는다)
  - 동작: 프로젝트 감지(`CLAUDE.md`, 기술 스택) → 의도 분류 → 범위 판단 → ECC 구성요소 매칭 → 누락 맥락 탐지 → 워크플로·모델 추천의 6단계로 분석한다.
  - 출력: 진단(강점·문제·확인 질문), 추천 ECC 구성요소, 최적화 프롬프트(전체/간단 버전), 개선 근거. 답변은 입력한 언어로 나온다.
  - 호출: "optimize prompt", "improve my prompt", "rewrite this prompt" 같은 요청 또는 `/ecc:prompt-optimizer`. 예전 `/prompt-optimize`는 호환용 shim이다. 코드·성능 최적화 요청에는 쓰지 않는다.
- **포함 스킬 `search-first`**: "Research-before-coding workflow: search npm/PyPI, MCP servers, skills, and GitHub for existing tools before writing custom code, then adopt, extend, or build." (코드를 직접 짜기 전에 npm/PyPI, MCP 서버, 스킬, GitHub에서 이미 있는 도구를 찾고, 그대로 쓸지·확장할지·새로 만들지 정하는 "조사 먼저" 절차)
  - 언제: 새 기능을 시작할 때, 의존성이나 외부 연동을 추가할 때, 유틸리티·헬퍼를 새로 만들려 할 때, "X 기능 추가해 줘"를 받고 코드를 쓰기 직전.
  - 동작: 검색 채널 점검(`rg`, 패키지 관리자, `gh auth status`, MCP, `~/.claude/skills`) → 필요 기능 정의 → 병렬 검색 → 후보 평가(기능·유지보수·커뮤니티·문서·라이선스·의존성) → 결정 → 구현. 결정은 Adopt(그대로 사용), Extend(얇은 래퍼), Compose(작은 패키지 2~3개 조합), Build(조사 결과를 반영해 직접 작성) 중 하나다. 쓸 수 없던 검색 채널은 "못 찾음"이 아니라 "확인 못 함"으로 보고한다.
  - 사용법: 간단한 경우는 Quick Mode로 저장소 → npm/PyPI → MCP → 스킬 → GitHub 순서로 확인한다. 큰 기능은 Full Mode로 researcher 에이전트(서브에이전트)를 띄워 비교표와 추천을 받는다. 호출은 "search first", "기존 도구부터 찾아 줘" 같은 요청 또는 `/ecc:search-first`. 예: "마크다운 깨진 링크 검사 추가" → `textlint-rule-no-dead-link`를 찾아 Adopt, 직접 짠 코드 0줄.
- **주의**: 플러그인 설치 후 `./install.sh --profile full`을 추가로 실행하지 않는다(README 지침). Rules는 플러그인으로 배포되지 않아 `rules/common`(+ 사용 언어 팩)을 수동 복사해야 하며, Claude용 `.md` 구조라 다른 툴에는 링크하지 않는다. 스킬 수가 많고 superpowers와 겹친다. 공식 출처(GitHub, `ecc-universal`, `ecc@ecc`)만 사용한다.
- **설치 방법**: `claude plugin marketplace add affaan-m/ECC` → `claude plugin install ecc@ecc`. Rules: `mkdir -p ~/.claude/rules/ecc && cp -R rules/common ~/.claude/rules/ecc/` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 6. Understand-Anything
- **저장소**: https://github.com/Egonex-AI/Understand-Anything
- **공식 설명**: "Graphs that teach > graphs that impress. Turn any code into an interactive knowledge graph you can explore, search, and ask questions about. Works with Claude Code, Codex, Cursor, Copilot, Gemini CLI, and more." (코드를 탐색·검색·질의 가능한 인터랙티브 지식 그래프로 변환)
- **선택 이유**: 처음 보는 저장소에서 파일·함수·클래스·의존을 지식 그래프 대시보드로 둘러보고, 그 그래프에 질문하고 싶을 때. 분석은 여러 에이전트가 한다. 로컬 AST만으로 결정적 그래프를 만드는 용도는 graphify가 맞다.
- **장점**: 파일·함수·클래스·의존성을 지식 그래프로 만들어 대시보드에서 탐색하고 질문할 수 있다.
- **주의**: 저장소의 `install.sh`는 다른 툴용 심볼릭 링크를 만들므로 쓰지 않는다. 분석은 멀티에이전트 파이프라인으로 수행된다.
- **설치 방법**: `claude plugin marketplace add Egonex-AI/Understand-Anything` → `claude plugin install understand-anything` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 7. agentmemory
- **저장소**: https://github.com/rohitg00/agentmemory
- **공식 설명**: "#1 Persistent memory for AI coding agents based on real-world benchmarks" (실사용 벤치마크 기반 AI 코딩 에이전트용 영구 메모리)
- **선택 이유**: 여러 세션과 여러 AI 툴이 같은 작업 기억을 로컬 서버에서 다시 찾게 하고 싶을 때. 훅이 기록하고, API 키 없이 BM25로 검색한다. 메모리 서버는 직접 켜야 하고 전역만 설치된다.
- **장점**: 훅으로 세션을 자동 기록하고 MCP/REST로 조회한다. 키 없이도 BM25 키워드 검색이 동작한다.
- **주의**: 로컬 메모리 서버(포트 3111/3112/3113/49134)와 고정 버전 iii-engine(v0.11.2)을 설치·실행한다. 최초 설정은 대화형이다. Node.js 20+가 필요하다. 메모리 서버는 계정 단위이므로 **전역 전용**이다.
- **설치 방법**: `npx -y skills@latest add rohitg00/agentmemory -a claude-code --copy -y -g` (전역). 메모리 서버는 별도 터미널에서 `npx -y @agentmemory/agentmemory@latest`를 직접 실행한다(최초 대화형 설정, Claude Code 선택). `install.sh`는 서버를 실행하지 않고 안내만 출력한다.

> 전역 전용이다. 지역을 선택하면 무시된다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 8. claude-mem
- **저장소**: https://github.com/thedotmack/claude-mem
- **공식 설명**: "Persistent Context Across Sessions for Every Agent – Captures everything your agent does during sessions, compresses it with AI, and injects relevant context back into future sessions." (세션 작업을 기록·AI 압축해 이후 세션에 관련 맥락을 다시 주입)
- **선택 이유**: 새 세션이 지난 세션에서 무엇을 고쳤는지 자동으로 이어받게 하고 싶을 때. 도구 사용을 훅으로 기록하고 압축해 관련 맥락을 다시 넣는다. 자연어로 과거 작업을 검색할 때도 쓴다.
- **장점**: 이전 세션의 작업 맥락을 자동으로 이어 주고 자연어로 과거 작업을 검색한다. 클라우드 백업(cmem.ai)은 선택이다.
- **주의**: 거의 모든 훅(SessionStart, UserPromptSubmit, PreToolUse, PostToolUse 등)에 걸려 모든 도구 사용을 기록한다. 이 환경에는 이미 전역 설치되어 있다(14.0.1).
- **설치 방법**: `claude plugin marketplace add thedotmack/claude-mem` → `claude plugin install claude-mem@thedotmack` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 9. diagram-design
- **저장소**: https://github.com/cathrynlavery/diagram-design
- **공식 설명**: "Editorial diagram design for Claude Code, Codex, GitHub Copilot, Cursor, Factory Droid, and Pi. 44 diagram types. Self-contained HTML + SVG. No shadows. No Mermaid slop." (HTML+SVG 한 파일로 만드는 편집 디자인 다이어그램, 저장소 설명 44종·README 45종)
- **선택 이유**: 구조도, 흐름도, 시퀀스처럼 설명용 도식을 외부 서비스 없이 HTML 한 파일로 만들고 싶을 때. 44종이고, 사이트 URL로 브랜드 색·글꼴을 맞출 수 있다. 클릭해서 코드를 따라가는 도식은 archify가 맞다.
- **장점**: 아키텍처, 흐름, 시퀀스, 사분면 등을 외부 서비스 없이 더블클릭으로 열리는 HTML 한 파일로 그린다. 사이트 URL로 팔레트·폰트를 가져와 브랜드에 맞춘다.
- **주의**: 데이터 차트보다 설명용 도식에 맞다. 스킬 지시를 빼면 에이전트가 장식과 그림자를 다시 넣는다. 브랜드 온보딩 시 대상 사이트를 읽는다.
- **설치 방법**: `npx -y skills@latest add cathrynlavery/diagram-design -a claude-code --copy -y [-g]` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 10. mattpocock-skills
- **저장소**: https://github.com/mattpocock/skills
- **공식 설명**: "Skills for Real Engineers. Straight from my .agents directory." (실무 엔지니어를 위한 스킬, 작성자의 `.agents` 디렉토리 그대로)
- **선택 이유**: 큰 절차 묶음 없이, 요구를 캐묻기·테스트 먼저·리뷰·아키텍처 개선 후보처럼 필요한 작은 스킬만 골라 쓰고 싶을 때. `grilling`, `tdd`, `code-review`, `improve-codebase-architecture`가 들어 있다.
- **장점**: 거대한 프로세스 프레임워크 대신 설계·구현·검증처럼 작고 조합 가능한 절차를 제공하며 어떤 모델에서도 쓴다. 예: `/improve-codebase-architecture`는 얕은 모듈을 깊은 모듈로 바꿀 후보를 HTML 리포트로 보여 주고 코드는 수정하지 않는다.
- **주의**: 플러그인 설치와 파일 복사(skills.sh) 방식을 같이 쓰면 스킬이 중복되므로 하나만 쓴다. 저장소 관례와 다른 단계는 지우고 쓴다. 설치 중 스킬을 고를 때 `setup-matt-pocock-skills`를 포함한다.
- **설치 방법**: `claude plugin install mattpocock-skills@claude-plugins-official` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 11. caveman
- **저장소**: https://github.com/JuliusBrussee/caveman
- **공식 설명**: "🪨 why use many token when few token do trick. Viral skill + proxy for coding agents that cuts 65% of tokens by talking like a caveman." (원시인 말투로 토큰을 약 65% 줄이는 스킬 + 프록시)
- **선택 이유**: **[토큰: 쓰는 양]** 에이전트 답변이 장황해 출력 토큰과 읽는 시간을 줄이고 싶을 때. 결론부터 짧게 쓰게 하되 코드·명령·경로·오류·숫자는 그대로 둔다. README 예는 63토큰이 20토큰이 된 경우다. 플러그인은 매 세션 자동으로 켜지고, 커밋 메시지와 리뷰를 한 줄로 쓰는 스킬, `CLAUDE.md` 압축도 있다. 입력 압축 프록시는 수동이다.
- **장점**: 4.0부터 여섯 부분으로 나뉜다. ① Say less: 답을 "대상·동작·이유. 다음 단계" 순서로 짧게 쓰고, 코드·명령·경로·오류 메시지·숫자와 *not*·*never* 같은 부정어는 그대로 둔다. 보안 경고·되돌릴 수 없는 작업·사용자가 혼란스러워할 때는 완전한 문장으로 쓰고, 사용자 프롬프트는 바꾸지 않는다. ② Read less: 로그·JSON·CSV·YAML·테스트 출력을 모델이 읽기 전에 줄인다(README 측정: 세션 입력 토큰 33.2% 감소). ③ Auto: 요청마다 모델과 effort를 고른다(계정 필요). ④ Blocks: 에이전트가 쓴 스크립트를 저장소에 남겨 재사용한다. ⑤ Waste fixes: `caveman learn`으로 토큰이 새는 곳을 찾고 프롬프트 캐시를 유지한다. ⑥ Browse: 웹 페이지를 압축해 준다. ①은 플러그인(스킬)이고 ②~⑥은 CLI·프록시다. 플러그인 스킬 22개: `/caveman`·`/ultracave`·`/megacave`(강도, `/caveman off`로 끔), `/caveman-commit`(한 줄 커밋 메시지), `/caveman-review`(한 줄 리뷰), `/caveman-compress <file>`(`CLAUDE.md` 같은 메모리 파일 축소, 원본 백업), `/caveman-stats`, 서브에이전트 `cavecrew`, 적게 쓰는 작업 패턴(`investigate-first`, `lean-build`, `surgical-patch`, `safe-refactor`, `migration`, `verify-and-stop`), 프록시를 다루는 `caveman-setup`·`caveman-learn` 등.
- **주의**: **`install.sh`는 Claude 플러그인(스킬 + 훅)만 설치한다.** 플러그인 훅(SessionStart, SubagentStart, UserPromptSubmit, SessionEnd)이 모든 대화형 세션과 서브에이전트에서 caveman 모드를 자동으로 켜며, 훅 실행에 Node.js가 필요하다. ②~⑥은 README 기본 설치 `npx @caveman-ai/cli@latest`가 설치하는데, 대화형이고 에이전트와 로그인을 찾아 설정을 바꾸고 프록시를 구성하므로 스크립트가 실행하지 않는다(필요하면 직접 실행, Node.js 22.13+). CLI는 기본으로 사용 통계(명령, 토큰 수, 설치 ID, OS, IP)를 보낸다(`caveman telemetry off`로 끔). `/caveman-compress`는 압축할 파일을 설정된 모델 제공자로 보낸다. 규칙 자체가 입력 약 1,160토큰을 쓰며, 요청 단위로 과금하는 환경(GitHub Copilot)에서는 짧은 답이 비용을 줄이지 않는다. 다른 툴에는 스킬만 링크되고 항상 켜지는 모드는 따라가지 않는다. 코드 양을 줄이는 ponytail, 코딩 지침인 andrej-karpathy-skills와 지시가 겹칠 수 있다. 라이선스 Apache-2.0.
- **설치 방법**: `claude plugin marketplace add JuliusBrussee/caveman` → `claude plugin install caveman@caveman` (전역/지역). 프록시를 포함한 전체 설치는 `npx @caveman-ai/cli@latest` (대화형, 직접 실행)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 12. archify
- **저장소**: https://github.com/tt-a1i/archify (동명의 다른 저장소와 혼동 주의)
- **공식 설명**: "Turn any idea, plan, or codebase into a beautiful interactive diagram. An agent skill for Claude Code, Codex, and more." (아이디어·계획·코드베이스를 인터랙티브 다이어그램으로 변환)
- **선택 이유**: 아이디어, 계획, 코드베이스를 클릭해서 구성 요소·호출 경로·데이터 경계를 따라가는 HTML 도식으로 만들고 싶을 때. 설명 한 번으로 그린다. 정적인 설명용 도식은 diagram-design이 맞다.
- **장점**: 설명 한 번으로 구성 요소, 호출 경로, 데이터 경계를 탐색 가능한 HTML 도식으로 만든다. 검증에 실패한 초안은 기존 결과를 덮지 않는다.
- **주의**: 설명만으로 그린 도식은 코드와 대조 전에는 사실 지도가 아니다. 기본 출력 `.archify/`가 커밋 대상에 들어갈 수 있다. 숫자 차트와 대시보드는 범위 밖이다.
- **설치 방법**: `npx -y skills@latest add tt-a1i/archify -a claude-code --copy -y [-g]` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 13. emilkowalski-skills
- **저장소**: https://github.com/emilkowalski/skills
- **공식 설명**: "Skills for Designers and Engineers." (디자이너와 엔지니어를 위한 스킬)
- **선택 이유**: 버튼 움직임, easing, 테두리, 그림자처럼 에이전트가 자주 어긋내는 UI 디테일을 같은 기준으로 맞추고 싶을 때. 새 화면의 전체 스타일을 정하는 용도는 아니다.
- **장점**: 진입 애니메이션의 easing, 테두리, 그림자처럼 에이전트가 자주 틀리는 UI 인터랙션 결정을 같은 기준으로 맞춘다.
- **주의**: 제품 디자인 시스템과 어긋나면 해당 스킬은 빼고 팀 규칙을 우선한다.
- **설치 방법**: `npx -y skills@latest add emilkowalski/skills -a claude-code --copy -y [-g]` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 14. knowledge-work-plugins
- **저장소**: https://github.com/anthropics/knowledge-work-plugins
- **공식 설명**: "Open source repository of plugins primarily intended for knowledge workers to use in Claude Cowork" (Claude Cowork에서 지식 노동자가 쓰는 오픈소스 플러그인 저장소, Claude Code 호환)
- **선택 이유**: 영업, 고객지원, 법무, 재무, 마케팅 같은 비개발 업무를 직무별 플러그인으로 처리하고 싶을 때. 11종이라 어떤 직무를 설치할지 먼저 골라야 하고, 지금은 설치 보류다.
- **장점**: 스킬·커넥터·슬래시 명령·서브에이전트를 직무 단위로 묶은 11개 플러그인(productivity, sales, customer-support, product-management, marketing, legal, finance, data, enterprise-search, bio-research, cowork-plugin-management)을 제공한다.
- **주의**: **`install.sh`에서 보류.** 설치할 직무 플러그인을 먼저 정해야 한다. 회사 문서가 모델 컨텍스트로 들어가므로 기밀 등급과 데이터 보존 정책을 확인한다.
- **설치 방법**: `claude plugin marketplace add anthropics/knowledge-work-plugins` → `claude plugin install <직무>@knowledge-work-plugins` (전역/지역)

> 설치 보류: 선택해도 건너뛴다. 권장 설치 위치: `smcs_architecture` (자료 작성용).

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 15. billion-context
- **저장소**: https://github.com/ranxianglei/billion-context
- **공식 설명**: "A context-compression plugin for small context windows (a 100K context is enough), token savings (5x fewer tokens), and month-long single sessions (billions of tokens)." (작은 컨텍스트 창용 압축 플러그인)
- **선택 이유**: 아주 긴 단일 세션을 약 100K 창으로 이어 가고 싶을 때. 대화를 압축해 토큰을 줄이는 것이 목표다. Claude 설정·훅·프록시를 바꾸므로 설치 보류다.
- **장점**: 약 100K 창으로 작업을 이어 가고 토큰을 약 5배 줄여 수개월 단위 단일 세션을 목표로 한다. 정상 상태의 프리픽스 캐시 적중률은 95~97%이다.
- **주의**: **`install.sh`에서 보류.** Claude 연동(`bili plugin install claude`)이 managed settings 블록, SessionStart 훅, 프록시를 변경한다. 압축 중 초기 지시와 제약이 빠질 수 있어 손실이 치명적인 작업은 원문 세션을 따로 남긴다.
- **설치 방법**: `npm install -g billion-context --prefix=~/.local` → `bili plugin install claude`

> 설치 보류: 선택해도 건너뛴다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 16. ui-ux-pro-max-skill
- **저장소**: https://github.com/nextlevelbuilder/ui-ux-pro-max-skill
- **공식 설명**: "An AI skill that provides design intelligence for building professional UI/UX across multiple platforms." (여러 플랫폼에서 전문적인 UI/UX를 만들도록 디자인 지식을 제공하는 AI 스킬)
- **선택 이유**: 새 앱을 백지에서 시작할 때, 업종과 제품 유형에 맞는 스타일·색·글꼴 조합을 먼저 제안받고 싶을 때. 스타일 79종, 제품 유형 192종 데이터와 디자인 시스템 생성기가 있다. 이미 만든 화면을 고치는 용도는 아니다.
- **장점**: 백지 상태에서 시작할 때 쓴다. 만들 앱의 성격과 도메인에 맞춰 스타일, 컬러 팔레트, 폰트 페어링 조합을 제안한다(UI 스타일 79종, 제품 유형 192종에 1:1로 맞춘 팔레트 192종). v2의 Design System Generator가 요구사항을 분석해 디자인 시스템을 만든다. 플러그인은 `ui-ux-pro-max`, `design-system`, `ui-styling`, `brand`, `banner-design`, `slides` 등 스킬 7개를 담는다.
- **주의**: 검색 스크립트에 Python 3가 필요하다(표준 라이브러리만 쓰고 네트워크 호출 없음). CLI(`uipro init --ai claude`)와 플러그인을 같이 쓰면 중복되므로 하나만 쓴다. npm 패키지는 `ui-ux-pro-max-cli`이며 예전 `uipro-cli`는 쓰지 않는다. `design-system` 스킬은 ECC에도 같은 이름이 있어, 둘 다 설치하면 다른 툴에는 먼저 설치된 쪽만 링크된다.
- **설치 방법**: `claude plugin marketplace add nextlevelbuilder/ui-ux-pro-max-skill` → `claude plugin install ui-ux-pro-max@ui-ux-pro-max-skill` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역


## 17. web-design-guidelines
- **저장소**: https://github.com/vercel-labs/agent-skills/tree/main/skills/web-design-guidelines (`vercel-labs/agent-skills` 중 한 스킬)
- **공식 설명**: "Review UI code for Web Interface Guidelines compliance." (UI 코드가 Web Interface Guidelines를 지키는지 검토, 저장소 설명은 "Vercel's official collection of agent skills")
- **선택 이유**: 만든 화면이 키보드로 이동되는지, 포커스 링·폼 상태·탭 타깃이 있는지 점검하고 싶을 때. Vercel Web Interface Guidelines 기준이다. 시각 취향을 고르는 용도는 아니다.
- **장점**: 키보드 내비게이션, 폼 입력 상태 피드백, 포커스 링, 탭 타깃처럼 놓치기 쉬운 사용성·접근성 문제를 Vercel의 Web Interface Guidelines 기준으로 검사한다. "review my UI", "check accessibility", "audit design" 같은 요청에 쓴다.
- **주의**: 검토할 때마다 `https://raw.githubusercontent.com/vercel-labs/web-interface-guidelines/main/command.md`에서 최신 규칙을 내려받으므로 네트워크가 필요하고 규칙이 바뀔 수 있다. 저장소에는 다른 Vercel 스킬도 있으므로 `--skill web-design-guidelines`로 이 스킬만 설치한다. 저장소에 라이선스 표기가 없다.
- **설치 방법**: `npx -y skills@latest add vercel-labs/agent-skills --skill web-design-guidelines -a claude-code --copy -y [-g]` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역


## 18. taste-skill
- **저장소**: https://github.com/Leonxlnx/taste-skill
- **공식 설명**: "Agent skills that give coding agents taste: art direction, reference images and a browser check instead of generic AI pages" (아트 디렉션, 참고 이미지, 브라우저 확인으로 흔한 AI 페이지 대신 감각 있는 결과를 내게 하는 에이전트 스킬)
- **선택 이유**: "감각 있게"처럼 막연한 디자인 요청을 시각 방향, 참고 이미지, 브라우저 확인 순서로 실제 화면으로 만들고 싶을 때. 기존 UI를 다시 짜거나 이미지에서 코드를 만들 때도 쓴다.
- **장점**: "감각 있게 해 줘" 같은 모호한 요청을 시각 방향 설정 → 참고 이미지 선별 → 브라우저 렌더링 확인·조정의 절차로 바꾼다. 기본 스킬(`design-taste-frontend`) 외에 기존 UI 감사·수정(`redesign-existing-projects`), 이미지 기반 구현(`image-to-code`), 스타일별 스킬(soft·minimalist·brutalist 등)이 있다.
- **주의**: 기본 스킬은 Node 22+와 Chrome·Edge·Chromium이 필요하고, 이미지를 찾을 때 네트워크를 쓴다(API 키 불필요). 플러그인은 스킬 14개를 모두 설치한다. 저장소의 `./install.sh`는 심볼릭 링크 방식이라 쓰지 않는다.
- **설치 방법**: `claude plugin marketplace add Leonxlnx/taste-skill` → `claude plugin install taste-skill@taste-skill` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역


## 19. hallmark
- **저장소**: https://github.com/Nutlope/hallmark
- **공식 설명**: "Anti-AI-slop design skill for Claude Code, Cursor, and Codex." (AI가 만든 듯한 뻔한 디자인을 피하는 디자인 스킬)
- **선택 이유**: 예약, 구매, 구독처럼 방문자가 할 일에 맞춰 페이지를 만들고 싶을 때. 테마 50개 중 3개를 보여 고르게 한 뒤, 고른 재료 하나만 읽어 만든다. AI가 자주 내는 표식은 브라우저에서 검사한다.
- **장점**: 매번 "히어로 제목 + 카드 3개" 같은 틀에 박힌 구조 대신, 브리프에 맞는 페이지 골격(macrostructure)을 고르고 테마 21종 중 하나를 입힌 뒤 57개 slop 검사와 자체 비평을 거쳐 내놓는다. 기본(새 UI 생성) 외에 `hallmark audit`(점검만), `hallmark redesign`(구조 재설계), `hallmark study`(참고 디자인의 구조·서체·색 추출) 명령이 있다.
- **주의**: 기존 디자인 시스템이 있는 제품에서는 구조를 새로 짜려는 성향이 팀 규칙과 부딪힐 수 있다. `study`는 픽셀 복제와 유료 템플릿 복제를 거부한다. Together AI가 만들었다.
- **설치 방법**: `npx -y skills@latest add nutlope/hallmark -a claude-code --copy -y [-g]` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역


## 20. impeccable
- **저장소**: https://github.com/pbakaus/impeccable
- **공식 설명**: "The design language that makes your AI harness better at design." (AI 하네스가 디자인을 더 잘하게 만드는 디자인 언어)
- **선택 이유**: 만든 화면이 어색한데 이유를 말로 못 짚을 때. 글꼴, 여백, 대비를 진단해 고칠 점을 구체적 지시로 바꾼다. 명령 24개와, 모델 없이 도는 검사 규칙 61개가 있다. 파일을 고칠 때마다 훅이 돈다.
- **장점**: 이미 만든 화면이 어색한데 이유를 짚기 어려울 때 쓴다. 타이포그래피 스케일, 여백 리듬, 명도 대비 등을 진단해 구체적인 수정 지시로 바꾼다. 스킬 1개에 명령 24개(`polish`, `audit`, `critique`, `distill`, `animate` 등)와 LLM 없이 도는 결정적 검사 규칙 61개를 담는다. `/impeccable init`이 제품 정보를 `PRODUCT.md`에 기록해 이후 명령이 참고한다.
- **주의**: 플러그인이 훅(SessionStart, Edit/Write 후 PostToolUse, Stop)과 서브에이전트 4개를 등록해 UI 변경 때마다 검사 스크립트가 돈다. `npx impeccable install`은 감지한 여러 툴(`~/.claude`, `~/.codex` 등)에 한꺼번에 설치하므로 쓰지 않는다. 프로젝트마다 `/impeccable init`을 먼저 실행한다.
- **설치 방법**: `claude plugin marketplace add pbakaus/impeccable` → `claude plugin install impeccable@impeccable` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역


## 21. frontend-design
- **저장소**: https://github.com/anthropics/skills/tree/main/skills/frontend-design (Claude 공식 마켓플레이스 `claude-plugins-official`에 단독 플러그인으로도 있음)
- **공식 설명**: "Guidance for distinctive, intentional visual design when building new UI or reshaping an existing one. Helps with aesthetic direction, typography, and making choices that don't read as templated defaults." (새 UI를 만들거나 기존 UI를 바꿀 때 개성 있고 의도된 시각 디자인을 하도록 돕는 지침)
- **선택 이유**: 새 화면의 글꼴, 크기 단계, 색을 템플릿 기본값이 아니라 주제와 대상에 맞춰 정하고 싶을 때. Anthropic 공식 스킬이라 가볍고, 다른 디자인 스킬을 더하기 전에 방향을 잡을 때 쓴다.
- **장점**: Anthropic 공식 스킬이다. 주제와 대상을 먼저 정하고, 서체와 타입 스케일, 줄 길이, 색을 의도적으로 골라 템플릿 같은 기본값을 피하게 한다. impeccable이 이 스킬에서 출발했다.
- **주의**: 디자인 토큰을 주입하는 디자인 시스템이 아니라 시각 방향을 잡는 지침이다. 화면마다 일관성이 필요하면 제품의 디자인 시스템이나 ui-ux-pro-max의 디자인 시스템을 함께 쓴다. `anthropics/skills`의 `example-skills` 플러그인에도 들어 있어 같이 설치하면 중복된다.
- **설치 방법**: `claude plugin install frontend-design@claude-plugins-official` (공식 마켓플레이스 `anthropics/claude-plugins-official` 등록 필요, 전역/지역)
**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 22. pstack
- **저장소**: https://github.com/cursor/plugins/tree/main/pstack (Cursor 공식 플러그인 저장소 `cursor/plugins`. Claude Code용 빌드는 `harness/pstack/claude-code`)
- **공식 설명**: "if you want to go fast, go deep first. pstack helps you write less, but higher quality code. rigorous agent workflows you can parallelize with confidence." (빨리 가려면 먼저 깊게. 코드는 적게, 품질은 높게 쓰도록 돕는, 믿고 병렬로 돌릴 수 있는 엄격한 에이전트 워크플로)
- **선택 이유**: 조사, 버그, 성능, 리팩터링, 밤샘 머지처럼 큰 작업을 플레이북 하나로 깊게 돌리고 싶을 때. `/pstack:poteto-mode`가 23개 중 하나를 골라 스킬 55개를 대신 실행하고, 여러 에이전트를 병렬로 쓴다. 토큰을 많이 쓴다.
- **장점**: Cursor 엔지니어이자 React 코어 팀원인 Lauren Tan(poteto)이 매일 쓰는 스킬 모음이다(스킬 55개, 서브에이전트 2개). 시작 스킬 `/pstack:poteto-mode`가 요청을 읽고 23개 플레이북(조사, 버그 수정, 성능, 리팩터링, 밤새 PR 머지 등) 중 하나를 골라 필요한 스킬을 대신 실행한다. 그 밖에 `how`, `why`, `architect`, `arena`(같은 작업을 여러 번 시도해 좋은 부분 취합), `swarm`(작업을 나눠 병렬 실행), `interrogate`(여러 모델이 diff를 깨 보기), `unslop`, `tdd`와 "근본 원인 수정", "동작 증명" 같은 원칙 스킬(`principle-*`)이 있다.
- **주의**: Cursor용으로 쓰인 스킬이라 Claude Code에서는 이름이 다르다(`/poteto-mode` → `/pstack:poteto-mode`, 대응표는 플러그인의 `docs/harness/claude-code.md`). 대부분의 스킬이 `disable-model-invocation: true`라 모델이 알아서 부르지 않으므로 `/pstack:<이름>`으로 직접 부른다. 처음에 `/pstack:setup-pstack`을 실행하면 역할별 모델 설정을 `~/.claude/rules/pstack-models.md`에 쓴다(Claude 전용 rule이라 다른 툴에는 링크하지 않는다). Grok·GPT 등 Claude가 아닌 모델을 쓰는 단계는 현재 세션 모델로 대신 돈다. 서브에이전트를 많이 띄우는 플레이북은 토큰 사용량이 크다. `tdd`, `teach`(mattpocock-skills), `recall`(agentmemory)과 같은 이름이 있어, 다른 툴에는 먼저 설치된 쪽만 링크된다. 라이선스 MIT.
- **설치 방법**: `claude plugin marketplace add cursor/plugins` → `claude plugin install pstack@cursor-plugins` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 23. find-skills
- **저장소**: https://github.com/vercel-labs/skills/tree/main/skills/find-skills (`vercel-labs/skills` 저장소에 든 유일한 스킬. CLI 자체는 도구 #2 `vercel-labs-skills`)
- **공식 설명**: "Helps users discover and install agent skills when they ask questions like "how do I do X", "find a skill for X", "is there a skill that can...", or express interest in extending capabilities." (사용자가 "X는 어떻게 해", "X용 스킬 있어?"처럼 물을 때 에이전트 스킬을 찾아 설치하도록 돕는 스킬, 저장소 설명은 "The open agent skills tool - npx skills")
- **선택 이유**: "이런 일 하는 스킬 있어?"라고 물었을 때 skills.sh에서 설치 수와 출처를 보고 골라 주고 싶을 때. 찾은 스킬은 바로 설치하지 않고 이 저장소의 추가 절차로 등록한다.
- **장점**: 필요한 기능을 정리한 뒤 skills.sh 리더보드 → `npx skills find <검색어>` 순서로 찾고, 설치 수(1K 이상 권장)·출처 평판·GitHub 스타로 품질을 확인해 이름·설명·설치 명령·링크를 함께 제시한다. 맞는 스킬이 없으면 그렇다고 알리고 직접 작업하거나 `npx skills init`으로 만들 것을 제안한다.
- **주의**: 스킬의 마지막 단계가 `npx skills add <owner/repo@skill> -g -y`로 바로 설치하는데, 이 명령은 링크 모드로 여러 에이전트에 한꺼번에 설치해 이 저장소의 원칙(공용 원본 + manifest 등록)을 거치지 않는다. 찾은 스킬은 설치하지 말고 [AGENTS.md](AGENTS.md)의 "저장소 추가 절차"로 등록한 뒤 `install.sh`로 설치한다. 검색에 네트워크가 필요하다. 라이선스 MIT.
- **설치 방법**: `npx -y skills@latest add vercel-labs/skills --skill find-skills -a claude-code --copy -y [-g]` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 24. ponytail
- **저장소**: https://github.com/DietrichGebert/ponytail (공식 출처는 이 저장소와 npm `@dietrichgebert/ponytail`뿐. 이름이 비슷한 포크·이식판이 많다)
- **공식 설명**: "Makes your AI agent think like the laziest senior dev in the room. The best code is the code you never wrote." (AI 에이전트가 가장 게으른 시니어 개발자처럼 생각하게 한다. 최고의 코드는 쓰지 않은 코드다)
- **선택 이유**: **[토큰: 쓰는 양]** 에이전트가 필요 이상으로 코드를 많이 써서 출력 토큰과 리뷰 부담이 클 때. 쓰기 전에 필요한가, 이미 있는가, 표준 라이브러리로 되는가, 그보다 작은 변경인가를 따져 가장 작은 변경을 고른다. 입력 검증·보안·접근성은 줄이지 않는다. 작업 비용은 band로 보여주고, `/ponytail-review`와 `/ponytail-audit`로 과한 코드를 짚는다.
- **장점**: 코드를 쓰기 전에 사다리의 첫 번째로 성립하는 칸에서 멈춘다: ① 꼭 필요한가 ② 이 코드베이스에 이미 있는가 ③ 표준 라이브러리 ④ 플랫폼 기본 기능 ⑤ 설치된 의존성 ⑥ 한 줄로 되는가 ⑦ 그때서야 최소 구현. 먼저 관련 코드를 읽고 흐름을 따라간 뒤 적용하며, 입력 검증·데이터 손실 처리·보안·접근성은 줄이지 않는다. 분기·루프·파서·돈·보안이 걸린 로직에는 작은 테스트를 남기고, 답변 끝에 건너뛴 것과 위험을 적는다. 명령: `/ponytail [lite|full|ultra|off]`(강도), `/ponytail-review`(변경 리뷰), `/ponytail-audit`(저장소 전체 점검), `/ponytail-debt`(미뤄 둔 `shortcut:` 주석 정리), `/ponytail-gain`, `/ponytail-help`. 현재 README(5판)의 자체 측정은 코드 -53%, 시간 -41%, 비용 -26%, 토큰 -45%이고, 위험한 로직에 테스트가 붙는 비율은 68%에서 98%다.
- **주의**: 플러그인 훅(SessionStart, SubagentStart, UserPromptSubmit)이 **모든 세션에 항상 켜진다**(`/ponytail off`로 끔, 기본 강도는 `~/.config/ponytail/config.json` 또는 `PONYTAIL_DEFAULT_MODE`). Claude Code에서는 작업 비용·토큰·시간을 보여 주는 band가 프롬프트 위에 뜨고 기록을 `~/.config/ponytail/band/`에 저장한다(`/ponytail band off`로 숨김). 설치 후 선택 설정 4개(`ledger` 작업 기록, `webhookUrl`·`webhookToken`·`sendNames` 웹훅 전송)는 `/plugin configure ponytail@ponytail`로 정하며, 웹훅을 비워 두면 외부로 아무것도 보내지 않는다. 훅 실행에 Node.js가 필요하다. 다른 툴에는 스킬(명령)만 링크되고 항상 켜지는 모드는 따라가지 않는다(Cursor는 저장소의 `docs/cursor-hooks.md` 별도 설정). 답변을 짧게 하는 caveman, 코딩 지침인 andrej-karpathy-skills·superpowers와 지시가 겹칠 수 있다. 라이선스 MIT.
- **설치 방법**: `claude plugin marketplace add DietrichGebert/ponytail` → `claude plugin install ponytail@ponytail` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 25. Continuous-Claude-v3
- **저장소**: https://github.com/parcadei/Continuous-Claude-v3 (마지막 갱신 2026-01. 작성자의 후속판은 별도 저장소 `parcadei/ContinuousClaudeV4.7`)
- **공식 설명**: "Context management for Claude Code. Hooks maintain state via ledgers and handoffs. MCP execution without context pollution. Agent orchestration with isolated context windows." (Claude Code용 컨텍스트 관리. 훅이 ledger·handoff로 상태를 유지하고, 컨텍스트를 오염시키지 않고 MCP를 실행하며, 격리된 컨텍스트 창으로 에이전트를 조율한다)
- **선택 이유**: 대화가 압축되거나 세션이 바뀌어도 ledger·handoff로 작업 상태를 이어 가는 통합 환경이 필요할 때. 에이전트 32, 스킬 109, 훅 30. `~/.claude` 전체를 바꾸고 Docker DB가 필요해 설치 보류다.
- **장점**: 세션이 바뀌거나 컨텍스트가 압축돼도 작업 상태를 ledger·handoff 파일로 이어 간다. 메시지마다 훅이 관련 스킬·에이전트를 알려 주는 스킬 활성화 시스템, 편집 후 pyright/ruff를 바로 돌리는 검증 훅, PostgreSQL(pgvector) 기반 기억 저장, TLDR 코드 분석 도구를 함께 제공한다. 에이전트 32개, 스킬 109개, 훅 30개.
- **주의**: **`install.sh`에서 보류.** 설치가 12단계 대화형 마법사(API 키·DB 설정)이고, Docker로 PostgreSQL을 띄우며, 훅 30개와 설정을 `~/.claude`에 직접 쓴다. 설치 전에 `~/.claude`를 `~/.claude.backup.<시각>`으로 통째 복사하고, 제거(`--uninstall`)는 현재 `~/.claude`를 보관 폴더로 옮긴 뒤 그 백업을 되살리므로 설치 이후 추가한 다른 스킬·플러그인 설정도 함께 되돌아갈 수 있다. claude-mem·agentmemory와 기능(세션 상태 유지, handoff)이 겹치고, `build`, `recall`, `release`, `remember`, `research`, `tdd`가 이미 설치된 스킬과 이름이 같다. Python 3.11+, uv, Docker가 필요하다. 라이선스 MIT.
- **설치 방법**: `git clone https://github.com/parcadei/Continuous-Claude-v3.git` → `cd Continuous-Claude-v3/opc` → `uv run python -m scripts.setup.wizard` (전역, 마법사가 `~/.claude`에 설치)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

> 설치 보류: 선택해도 건너뛴다.

## 26. asd-ste100-skill
- **저장소**: https://github.com/danyuchn/asd-ste100-skill (설치되는 스킬 이름은 `asd-ste100`)
- **공식 설명**: "ASD-STE100 Simplified Technical English rules, repurposed as a Claude Code skill for rewriting ambiguous agent-facing English." (항공·방산 업계의 간이 기술 영어 표준 ASD-STE100 규칙을, 에이전트가 읽는 모호한 영어를 다시 쓰는 Claude Code 스킬로 바꾼 것)
- **선택 이유**: 도구 설명, 오류 메시지, 에이전트 지시처럼 다른 에이전트가 읽는 영어를 한 단어 한 뜻, 한 문장 한 지시로 다시 쓰고 싶을 때. 오해가 비용이 되는 문장에 쓴다. 영어 전용이고, 사람용 README에는 느슨한 모드를 쓴다.
- **장점**: 툴 설명, 오류 메시지, 시스템 프롬프트, 에이전트 간 지시처럼 사람이 중간에서 뜻을 확인해 줄 수 없는 영어를 한 단어 한 뜻, 능동태, 한 문장 한 지시로 다시 쓴다. 절차·오류 메시지·툴 설명용 **Strict** 모드와 README·PR 설명용 **STE-flavored** 모드가 있고, 문장마다 규칙 위반(모호한 단어, 완료 시제, 행위자가 불분명한 수동태, 여러 지시가 섞인 문장, 긴 명사 묶음 등)을 찾아 사실·조건·범위를 빠뜨리지 않고 고친다. 결과는 고친 글만 내고, "show the diff"를 붙이면 규칙별 전후 표를 준다. 구조 규칙을 기계적으로 검사하는 linter(`scripts/ste-lint.py`)가 들어 있다.
- **주의**: 영어 전용이다(한국어 글에는 맞지 않는다). ASD의 공식 승인 단어 사전(약 900단어)은 재배포가 금지돼 들어 있지 않아, 사전 기반 규칙은 강제하지 않고 권고로만 표시한다. linter는 구조만 검사하며 원문과 뜻이 같은지는 증명하지 못한다. 창작·마케팅 글처럼 어조가 중요한 글에는 쓰지 않는다. linter 실행에 Python 3가 필요하다. 라이선스 MIT.
- **설치 방법**: `npx -y skills@latest add danyuchn/asd-ste100-skill -a claude-code --copy -y [-g]` (전역/지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 27. graphify
- **저장소**: https://github.com/Graphify-Labs/graphify (PyPI 패키지 이름은 `graphifyy`, CLI 이름은 `graphify`)
- **공식 설명**: "Turn any codebase, with its docs, SQL schemas, configs, and PDFs, into a queryable knowledge graph. A /graphify skill for Claude Code, Cursor, Codex, and Gemini CLI: local deterministic AST parsing, every edge explained, no vector store." (코드베이스와 문서·SQL 스키마·설정·PDF를 질의 가능한 지식 그래프로 바꾸는 `/graphify` 스킬. 로컬 AST 파싱으로 모든 연결의 근거를 설명하고 벡터 저장소를 쓰지 않는다)
- **선택 이유**: 코드·문서·SQL·PDF를 로컬 AST로 지식 그래프를 만들어, 함수가 어디서 불리는지와 A에서 B까지의 경로를 묻고 싶을 때. 코드 분석에 LLM을 쓰지 않는다. Claude 전용이고, 지역 설치는 검색 전에 그래프를 보게 하는 훅을 넣는다.
- **장점**: tree-sitter로 약 40개 언어의 `calls`·`imports`·`inherits` 관계를 파일을 넘어 연결하고, 가장 많이 연결된 개념(god nodes)과 하위 시스템(communities)을 LLM 없이 뽑는다. `graphify query`·`path`·`explain`으로 질문, 두 지점 사이 경로 추적, 개념 설명을 그래프에 대해 한다. `# NOTE:`·`# WHY:` 주석과 ADR/RFC 인용도 노드가 된다. 코드 파싱은 로컬에서 하고 LLM 크레딧을 쓰지 않는다. 결과는 `graphify-out/`(`graph.json`, `GRAPH_REPORT.md`)에 생긴다.
- **주의**: CLI(`uv tool install graphifyy`)를 먼저 설치해야 하고 Python 3.10+와 uv(또는 pipx)가 필요하다. 전역 설치(`graphify install --platform claude`)는 스킬 파일과 `references/` 외에 `~/.claude/CLAUDE.md`에 스킬 등록 블록을 추가하며 훅은 넣지 않는다. **지역 설치(`--project`)는 그에 더해 `<프로젝트>/.claude/settings.json`에 PreToolUse 훅(Bash·Grep 검색과 Read/Glob 전에 그래프를 확인하고, 코드 변경 후 그래프를 다시 만듦)을 등록하고 프로젝트 루트 `CLAUDE.md`에 graphify 구역을 쓴다**(2026-10-19 실제 설치로 확인). 지역 설치는 항상 켜지는 모드가 되므로 그 프로젝트에서만 쓴다. `--platform`을 빼면 감지한 여러 툴에 설치하므로 쓰지 않는다. 문서·이미지·영상의 의미 분석은 백엔드(API 키)를 설정할 때만 외부로 나간다. 제거는 `graphify uninstall`(`--purge`는 `graphify-out/`도 삭제). 라이선스 Apache-2.0.
- **설치 방법**: `uv tool install graphifyy` → `graphify install --platform claude` (전역) / 프로젝트 루트에서 `graphify install --project --platform claude` (지역)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 28. context-mode
- **저장소**: https://github.com/mksglu/context-mode (npm `context-mode`)
- **공식 설명**: "Free, local plugin that keeps tool output out of your coding agent's context window. Sandbox and SQLite FTS5 search, 99% fewer bytes in context." (도구 출력을 컨텍스트 창 밖에 두는 무료 로컬 플러그인. 샌드박스와 SQLite FTS5 검색으로 컨텍스트에 들어가는 바이트를 99% 줄인다)
- **선택 이유**: **[토큰: 읽는 양]** 로그, Playwright 스냅샷, API 응답, 웹 페이지처럼 긴 도구 출력이 대화를 금방 채울 때. 코드를 샌드박스에서 돌려 결과만 넣고, 큰 문서·URL은 색인해 필요한 부분만 검색한다. README 예는 315KB가 5.4KB가 된 경우다. 대화가 압축된 뒤 편집한 파일·작업·결정을 복원할 때도 쓴다. Claude 외 툴은 MCP를 직접 등록해야 동작한다.
- **장점**: MCP 도구 11개를 준다. `ctx_execute`·`ctx_execute_file`·`ctx_batch_execute`는 12개 언어 코드를 격리된 하위 프로세스에서 돌려 stdout만 컨텍스트에 넣는다("파일 50개를 읽어 세기" 대신 세는 스크립트를 실행). `ctx_index`·`ctx_search`·`ctx_fetch_and_index`는 문서와 URL을 SQLite FTS5(BM25, 오타 보정)에 색인해 필요한 조각만 꺼낸다. 5KB가 넘는 출력은 의도(`intent`)에 맞는 부분만 돌려준다. 훅이 Bash·Read·WebFetch 같은 큰 출력 호출을 이 도구로 돌리며, README 기준 훅이 있으면 약 98%, 없으면 약 60%를 줄인다. 파일 편집·git·작업·오류·사용자 결정을 프로젝트별 SQLite에 기록해, 대화가 압축되거나 `--continue`로 이어 갈 때 작업 상태를 복원한다. 답변 문체는 바꾸지 않는다. README는 텔레메트리·클라우드 동기화가 없다고 밝힌다. 슬래시 명령: `/context-mode:ctx-stats`(절감량), `ctx-doctor`(진단), `ctx-index`, `ctx-search`, `ctx-upgrade`, `ctx-purge`. **2.x 기준(2026-12-22 README)**: 원본 출력이 10KB 이상인 벤치 36건에서 줄어든 비율의 중앙값이 99.4%다(자체 측정).
- **주의**: 플러그인이 MCP 서버와 훅 6종(PreToolUse, PostToolUse, UserPromptSubmit, PreCompact, SessionStart, Stop)을 등록하고, SessionStart 훅이 매 세션 라우팅 지시를 넣는다(프로젝트에 파일은 쓰지 않음). Node.js 22.5+(또는 Bun)가 필요하다. 색인은 `~/.context-mode/`에 쌓이고 14일이 지나면 지워지며, `--continue` 없이 새 세션을 열면 이전 세션 기록은 지운다. `/context-mode:ctx-insight`는 호스팅 대시보드(context-mode.com)를 브라우저로 연다. 상태줄은 `~/.claude/settings.json`을 직접 고치는 선택 단계라 자동 적용하지 않는다. 다른 툴에는 스킬 8개(`context-mode`, `ctx-*`)만 링크되며, 이 스킬들은 MCP 도구를 부르므로 그 툴에 context-mode MCP 서버를 따로 등록해야 동작한다(아래 설치 방법). 등록은 툴 스킬 디렉토리 밖의 설정 파일을 바꾸므로 `install.sh`가 하지 않는다. Codex 플러그인·agy 플러그인으로 등록하면 그 플러그인도 스킬을 넣으므로, 이 저장소가 링크한 스킬과 겹치지 않게 MCP만 등록하는 방법을 쓴다. 세션 복원이 claude-mem·agentmemory와, 출력 축소가 rtk·headroom과 겹친다. 라이선스 Elastic License 2.0(소스 공개, 호스팅 서비스로 제공 금지). **2.x 변경**: npm 최신은 2.2.23이다. README의 도구 이름은 `ctx_execute`, `ctx_batch`, `ctx_index`, `ctx_search`, `ctx_resume`, `ctx_stats`, `ctx_doctor`, `ctx_purge`, `ctx_upgrade`이며, 이 항목의 다른 도구 이름·개수와 1.0.169 고정 설치는 1.x 기준이다. 라이선스는 Elastic License 2.0(소스 공개, 업무 사용 무료)이다. Context Mode Gateway는 계정과 구독이 따로 필요한 별도 호스팅 서비스다.
- **설치 방법**: `claude plugin marketplace add mksglu/context-mode` → `claude plugin install context-mode@context-mode` (전역/지역). 확인은 `/context-mode:ctx-doctor`. **다른 툴의 MCP 등록**(README 기준, 직접 실행): 먼저 `npm install -g context-mode@1.0.169`(npm 저장소가 `mksglu/context-mode`인 것 확인한 버전)로 `context-mode` 명령을 설치한 뒤, 툴별 설정 파일에 서버 `context-mode`(명령 `context-mode`, 인자 없음)를 넣고 툴을 다시 시작한다. Codex: `~/.codex/config.toml`에 `[mcp_servers.context-mode]` `command = "context-mode"`와 `[mcp_servers.context-mode.env]` `CONTEXT_MODE_PLATFORM = "codex"`. Gemini: `~/.gemini/settings.json`의 `"mcpServers": {"context-mode": {"command": "context-mode"}}`(확인 `/mcp list`). Cursor: `~/.cursor/mcp.json`(지역은 `<프로젝트>/.cursor/mcp.json`)에 같은 `mcpServers` 블록. Antigravity IDE: `~/.gemini/antigravity/mcp_config.json`, Antigravity CLI(`agy`): `~/.gemini/config/mcp_config.json`에 같은 블록. Cline: README에 설치 방법이 없다(확인 못 함). 확인은 각 툴 세션에서 `ctx stats`. 훅(자동 라우팅)까지 원하면 README의 툴별 `hooks` 설정을 추가로 넣는다. 훅이 없으면 모델이 도구를 스스로 골라 쓸 때만 줄어든다(README: 훅 있음 약 98%, 없음 약 60%).

> **수동 단계: Claude 외 툴의 MCP 등록.** Claude는 플러그인이 MCP 서버와 훅을 등록하므로 할 일이 없다. 다른 툴에는 스킬만 링크되고 그 스킬은 `ctx_*` MCP 도구를 부르므로, 고른 툴마다 아래처럼 MCP 서버를 직접 등록해야 동작한다(README 기준). `install.sh`는 설정 파일을 바꾸지 않고 경고만 출력하며, 설치보고서에는 "수동 필요"로 적는다. 설정 파일을 고치기 전에 원본을 백업하고, 이미 있는 `mcpServers` 블록에는 `context-mode` 항목만 더한다.
>
> 1. 공통: `npm install -g context-mode@1.0.169` → `command -v context-mode`로 확인
> 2. Codex `~/.codex/config.toml`:
>    ```toml
>    [mcp_servers.context-mode]
>    command = "context-mode"
>
>    [mcp_servers.context-mode.env]
>    CONTEXT_MODE_PLATFORM = "codex"
>    ```
> 3. Gemini `~/.gemini/settings.json`, Cursor `~/.cursor/mcp.json`(지역은 `<프로젝트>/.cursor/mcp.json`), Antigravity IDE `~/.gemini/antigravity/mcp_config.json`, Antigravity CLI(`agy`) `~/.gemini/config/mcp_config.json`:
>    ```json
>    { "mcpServers": { "context-mode": { "command": "context-mode" } } }
>    ```
> 4. Cline: README에 설치 방법이 없다(확인 못 함, 등록하지 않는다).
> 5. 툴을 다시 시작하고 그 툴 세션에서 `ctx stats`가 응답하는지 본다(Gemini는 `/mcp list`에 `context-mode ... Connected`).
>
> MCP만 등록하면 큰 출력을 자동으로 돌리는 훅이 없어 모델이 도구를 스스로 고를 때만 줄어든다(README: 훅 있음 약 98%, 없음 약 60%). 훅까지 원하면 README의 툴별 `hooks` 설정을 사용자 승인 후 추가한다. Codex 플러그인(`codex plugin marketplace add`)이나 `agy plugin install`은 스킬을 한 벌 더 넣으므로 쓰지 않는다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 29. onyx
- **저장소**: https://github.com/onyx-dot-app/onyx (설치되는 스킬 이름은 `onyx-cli`, 웹사이트 https://onyx.app/)
- **공식 설명**: "Open Source AI Platform - AI Chat with advanced features that works with every LLM" (모든 LLM과 호환되는 고급 기능을 갖춘 오픈소스 AI 플랫폼 및 엔터프라이즈 지식 검색)
- **선택 이유**: 사내 Confluence, Slack, Google Drive 같은 연결 문서에서 정책·절차를 검색하거나, 인용과 함께 답을 만들고 싶을 때. `onyx-cli`와 Onyx 서버, PAT가 필요하다. 공개 웹 검색 용도는 아니다.
- **장점**: `onyx-cli search`로 LLM이 관련성을 평가한 문서를 JSON(순위·인용 포함)으로 받아 에이전트가 직접 추론하거나, `onyx-cli ask`로 질의에 대한 직접적인 답변을 합성받는다. 복수 쿼리 동시 병렬 검색, 출처별 필터(`--source`), 특정 전문 에이전트 지정(`--agent-id`, `--agent-name`)을 지원한다.
- **주의**: `onyx-cli` CLI 도구가 사전에 설치되어 있어야 하고(`pip install onyx-cli` 또는 `uv tool install onyx-cli`), Onyx 서버 URL 및 인증 토큰(`ONYX_PAT` 환경변수 또는 `onyx-cli chat` 최초 대화형 설정)이 필요하다. 설정되지 않은 상태로 실행하면 exit code 3(NotConfigured) 또는 4(AuthFailure)로 실패한다. 라이선스는 코어/CLI 기준 MIT Expat(엔터프라이즈 ee 디렉토리 제외).
- **설치 방법**: `pip install onyx-cli` 또는 `uv tool install onyx-cli` 후 `onyx-cli install-skill [-g]` (전역/지역). 이 저장소에서는 원본 clone의 `cli/internal/embedded` 폴더를 `onyx-cli` 이름으로 각 툴의 스킬 디렉토리에 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 30. last30days-skill
- **저장소**: https://github.com/mvanhorn/last30days-skill
- **공식 설명**: "Research any topic across Reddit, X, YouTube, TikTok, Instagram, Hacker News, Polymarket, GitHub, and 5+ more sources. AI agent scores by upvotes, likes, and real money - not editors." (Reddit, X, YouTube, TikTok, Instagram, Hacker News, Polymarket, GitHub 등 10개 이상 출처에서 최근 30일간의 여론·반응을 수집·채점해 브리핑하는 크로스 플랫폼 리서치 스킬)
- **선택 이유**: 어떤 주제의 최근 30일 여론을 Reddit, X, YouTube, TikTok, Instagram, HN, Polymarket, GitHub 등에서 모아 채점한 브리핑이 필요할 때. 학습 데이터보다 지금 사람들이 말하는 내용이 중요할 때 쓴다.
- **장점**: 키워드 단순 매칭이 아닌 업보트, 좋아요, 조회수, 예측 시장 베팅 금액 기반으로 순위를 매긴다. Reddit, Hacker News, Polymarket, GitHub 등은 별도 설정 없이 바로 동작하며, 병렬 Python 파이프라인으로 정규화·중복 제거·인용을 포함한 브리핑을 만든다. 트렌드 탐색(`/last30days trending`) 및 진단(`/last30days doctor`) 도구를 제공한다.
- **주의**: X(Twitter), YouTube, TikTok 등 인증이나 API 키가 필요한 출처는 최초 실행 시 설정 마법사가 안내한다. Python 3.10+ 환경이 필요하다.
- **설치 방법**: `claude plugin marketplace add mvanhorn/last30days-skill` → `claude plugin install last30days@last30days-skill` (Claude). 다른 툴은 `skills/last30days`를 각 툴의 스킬 디렉토리에 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 31. claude-kit
- **저장소**: https://github.com/johnnyvizz/claude-kit (마켓플레이스 `claude-kit`. 플러그인 3개 중 `savvy-flow`와 `savvy-progress`를 설치하고 `session-band`는 설치하지 않는다)
- **공식 설명**: "Public Claude Code skills and mods" (Claude Code용 공개 스킬과 mod 모음)
- **선택 이유**: 계획과 리뷰는 지금 세션 모델이 하고, 구현은 티어별 워커 서브에이전트 5종에 맡기고 싶을 때. `/savvy-flow:savvy-flow`로 흐름을 켜고, 진행 바와 `/agents-info`로 워커가 어디쯤인지 본다. Claude 전용.
- **장점**: savvy-flow는 워커 에이전트 5개(`savvy-fable`, `savvy-heavy`, `savvy-careful`, `savvy-medium`, `savvy-light`)에 작업을 나누고 결과를 검토한다. savvy-progress는 실행 중·완료·계획된 서브에이전트의 모델, 작업 진행, 컨텍스트, 추정 비용·시간을 보여 주며, savvy-flow 없이도 일반 서브에이전트를 패널에 보여 준다. savvy-progress의 훅 모듈(`hooks/register.tsx`)은 `claude-code` API만 쓰고 네트워크 요청·프로세스 실행·파일 쓰기가 없다(2026-11-05 확인).
- **주의**: Claude용이다. Claude를 고르지 않으면 설치하지 않는다. savvy-progress는 Claude Code 함수 훅(early-access API, Claude Code 2.1.286에서 테스트됨) 기반 mod라서 스킬 폴더가 없고 다른 툴에는 아무것도 링크되지 않는다. 다른 툴에는 savvy-flow 스킬 폴더만 링크되지만, 수동 호출 전용(`disable-model-invocation: true`)이며 워커 에이전트가 없으면 멈추고 알린다. 마켓플레이스로 설치한 mod가 보이지 않으면 `CLAUDE_CODE_PLUGIN_DIRS`로 직접 로드한다(README). 비용은 토큰 수와 내장 가격표로 낸 추정치다. 설치 후 세션을 다시 시작해야 한다.
- **설치 방법**: `claude plugin marketplace add johnnyvizz/claude-kit` → `claude plugin install savvy-flow@claude-kit` → `claude plugin install savvy-progress@claude-kit` (Claude). 다른 툴은 `plugins/savvy-flow/skills/savvy-flow`를 각 툴의 스킬 디렉토리에 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 32. astryx
- **저장소**: https://github.com/meta/astryx (문서 https://astryx.atmeta.com)
- **공식 설명**: "An open source design system that's fully customizable and agent ready." (사람과 에이전트가 같이 쓰도록 만든, 전부 바꿀 수 있는 오픈소스 디자인 시스템. 플러그인 설명: "Tells coding agents that Astryx is available through the astryx command, when to use it, and where to start.")
- **선택 이유**: React 19 앱의 버튼, 폼, 표를 Meta 디자인 시스템 부품으로 맞추고 싶을 때. 부품 150개 이상과 테마 7개를 CLI·MCP로 읽는다. 플러그인 스킬은 시작 안내이고, 부품 문서는 CLI·MCP가 연다.
- **장점**: README 기준, Meta 안에서 8년간 쓰이며 앱 1만 3천 개 이상을 받친 디자인 시스템을 공개한 것이다(베타, React 19+, StyleX로 작성, 소비자는 CSS를 가져와 쓴다). 접근 가능한 부품 150개 이상, 테마 7개(`neutral`, `butter`, `chocolate`, `matcha`, `stone`, `gothic`, `y2k`), 다크 모드, 템플릿, CLI가 한 세트로 온다. 스타일 잠금이 없다. `className`으로 Tailwind·CSS 모듈·일반 CSS를 덮어쓴다. 테마는 CSS 커스텀 프로퍼티라 부품 소스를 감싸지 않고 바꾼다. `swizzle`로 부품 소스 전체를 프로젝트로 꺼낼 수 있다. 플러그인 스킬은 부품 문서를 담지 않고 `astryx` 명령을 언제 쓸지와 시작점만 알려 준다. 부품 목록·문서·템플릿은 CLI(`astryx component`, `astryx docs`)와 MCP가 답한다. MCP는 프로젝트 로컬 `npx @astryxdesign/cli mcp` 또는 호스트 `https://astryx.atmeta.com/mcp`. 라이선스 MIT.
- **주의**: 패키지 설치(`@astryxdesign/core`, 테마, `@astryxdesign/cli`)와 `npx @astryxdesign/cli init`은 앱 프로젝트에서 따로 한다. `init`은 `AGENTS.md`/`CLAUDE.md`에 안내를 쓴다. 이 저장소의 스킬 설치는 그 파일을 만들지 않는다. React 18 이하 프로젝트에는 맞지 않는다. 차트 패키지(`@astryxdesign/charts`, `@astryxdesign/vega`)는 npm `@canary`만 있고 안정 배포가 없다. `@astryxdesign/lab`은 npm에 없다. 플러그인 스킬만 링크하면 MCP·CLI가 없으면 부품 문서를 읽지 못한다. 다른 툴의 MCP 등록은 설정 파일을 바꾸므로 수동이다. 사용자가 준 요약의 "2026년 6월 오픈소스 공개"는 저장소 생성일이 2026-01-09라 그 날짜와 맞지 않는다. 공개 시점은 저장소에 적힌 문장으로 확인하지 못했다. 원본 스킬은 언어 규칙이 없어, 이 저장소가 clone 뒤 플러그인 `SKILL.md`에 언어 규칙을 넣는다(`--update-clones` 뒤 다시 넣는다).
- **설치 방법**: `claude plugin marketplace add meta/astryx` → `claude plugin install astryx@astryx` (전역/지역). 다른 툴은 clone의 `plugins/astryx` 스킬 폴더를 링크한다. 앱에서 부품을 쓰려면 그 프로젝트에서 `npm install @astryxdesign/core @astryxdesign/theme-neutral @stylexjs/stylex`와 `npm install -D @astryxdesign/cli`, 그다음 `npx @astryxdesign/cli init`. MCP(수동, 설정 파일 변경): Claude는 `claude mcp add astryx -- npx @astryxdesign/cli mcp` 또는 `claude mcp add --transport http astryx https://astryx.atmeta.com/mcp`.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 33. 21st-dev
- **저장소**: https://github.com/21st-dev/claude-code-plugin (사이트 https://21st.dev. 예전 패키지 이름 Magic MCP의 저장소 `21st-dev/magic-mcp`와는 다른 플러그인이다)
- **공식 설명**: "21st.dev Claude Code plugin: bundles the 21st-cli skill + the remote 21st MCP server in one install." (21st CLI 스킬과 원격 21st MCP 서버를 한 번에 넣는 Claude Code 플러그인. 마켓플레이스 설명: "search, install and publish React/shadcn components, themes and templates for coding agents.")
- **선택 이유**: React·shadcn 화면을 새로 짜기 전에 21st.dev에서 부품, 테마, 템플릿, 랜딩 섹션, 로고를 찾아 고르고 코드를 가져오고 싶을 때. 검색은 무료이고 코드·생성은 사용량을 센다.
- **장점**: 기본 스킬 `21st`가 찾기(`find`) → 고르기(`show`) → 새로 만들기(`create`) → 검사(`check`) 순서를 안내한다. 플러그인 README(0.4.1)의 MCP 도구는 `find`, `show`, `create`, `check`, `more`다. `find`는 부품·테마·템플릿·실제 랜딩 섹션·로고와 그 코드를 찾고, `show`는 후보를 사용자 앞에 놓고, `create`는 21st AI 초안과 편집 가능한 영상을 시작하고, `check`는 UI 코드를 공유 디자인 규칙으로 검사하고, `more`는 북마크·팀·배포·사용량을 연다. 스킬 설명은 부품 1만 2천 개 이상이라고 적는다. 검색은 무료다. 부품 코드·생성·쓰기는 사용량을 센다. 플러그인 인증은 브라우저 OAuth라 설정 파일에 API 키를 넣지 않는다. 선택 팩: `21st-registry`(부품·테마·템플릿 배포), `21st-design-sync`(디자인 토큰을 테마로 배포), `21st-video`(제품 영상), `21st-ai`(호스트 AI로 반복). 라이선스 Apache-2.0.
- **주의**: 사용자가 준 요약의 "무료 계정은 하루 2개 가져오기"는 이 플러그인 README에 없다. README는 검색은 무료, 코드·생성·쓰기는 사용량을 센다고만 한다. 한도는 계정 화면에서 확인한다. 예전 플러그인은 `x-api-key` 헤더를 썼고, 지금 플러그인은 그 헤더가 없다. 브라우저가 없는 CI만 `claude mcp add --scope user --transport http 21st https://21st.dev/api/mcp --header "x-api-key: $API_KEY_21ST"`를 쓴다. 그 명령은 툴 설정 파일을 바꾸므로 이 저장소가 실행하지 않는다. 설치 후 `/mcp`에서 `plugin:21st:21st`를 인증해야 도구가 연결된다. 다른 툴에는 스킬만 링크되고 MCP는 수동이다. 스킬이 `21st` CLI를 부르므로 CLI가 없으면 그 경로는 동작하지 않는다. 원본 스킬은 언어 규칙이 없어, 이 저장소가 clone 뒤 각 `SKILL.md`에 언어 규칙을 넣는다(`--update-clones` 뒤 다시 넣는다).
- **설치 방법**: `claude plugin marketplace add 21st-dev/claude-code-plugin` → `claude plugin install 21st@21st` (전역/지역). 그다음 세션을 다시 열고 `/mcp`에서 인증한다. 다른 툴은 clone의 `plugins/21st/skills/*`를 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 34. hairline
- **저장소**: https://github.com/lucasmarkes/hairline (데모 https://hairline.lucasmarkes.com)
- **공식 설명**: "Isometric line figures that answer the pointer. For React and for anything with a DOM." (포인터에 반응하는 등각 선 그림. React와 DOM이 있는 곳이면 쓴다)
- **선택 이유**: 포인터에 반응하는 등각 선 그림이 필요할 때. 그림 33개를 넣거나, `/hairline-create`로 새 HTML 그림을 만들거나, `/hairline-adopt`로 기존 SVG를 그 스타일의 새 그림으로 다시 짓는다. 일반 아이콘 세트 용도는 아니다.
- **장점**: 패키지 `@lucasmarkes/hairline`는 의존성이 없고 ESM이다. React 18+는 `/react` 진입점만 선택 피어다. 그림은 부모 너비와 5:4 비율의 SVG로 그려지고, `intensity`(0~1, 기본 0.5)가 포인터 반응의 세기다. README 표의 그림 33개: `riffle`, `terrain`, `exploded`, `phosphor`, `slow`, `turntable`, `keyboard`, `elevator`, `phone`, `laptop`, `terminal`, `cabinet`, `branches`, `vault`, `lockers`, `padlock`, `patch`, `dish`, `router`, `loupe`, `sieve`, `rail`, `plug`, `query`, `drawer`, `basket`, `plot`, `hub`, `relay`, `settle`, `format`, `rebuild`, `stack`. 스킬은 플러그인이 아니다. `hairline-create`는 개념 2~3개를 보여 고른 뒤, 규칙 10개(`rules.md`)를 지키며 그림 하나를 만들고 `look.mjs`가 실패를 0으로 만들 때까지 검사한다. 결과는 의존성 없는 `hairline-<name>.html`이다. `hairline-adopt`는 SVG를 따라 그리지 않고, 비율과 부품을 읽어 `hairline-create`에 넘긴다. 라이선스 MIT.
- **주의**: 스킬이 패키지를 설치하지는 않는다. 앱에 기존 그림을 넣으려면 그 프로젝트에서 `npm i @lucasmarkes/hairline`(또는 `npx shadcn@latest add https://hairline.lucasmarkes.com/r/hairline.json`)를 따로 한다. 새 그림 검사(`look.mjs`)는 Node와 브라우저 확인이 필요하다. 남의 로고를 재료로 쓰면 공개 권한은 그 표시의 주인에게 있다고 스킬이 넘길 때 말하게 되어 있다. 원본 스킬은 언어 규칙이 없어, 이 저장소가 clone 뒤 두 `SKILL.md`에 언어 규칙을 넣는다(`--update-clones` 뒤 다시 넣는다). 개념을 고르는 대기와 검사 실패 수정은 그 규칙을 바꾸지 않는다.
- **설치 방법**: `npx skills add lucasmarkes/hairline` (README가 안내하는 스킬 설치. 전역/지역). 이 저장소는 그 명령을 실행하지 않고 clone의 `skills/hairline-create`, `skills/hairline-adopt`를 링크한 뒤 언어 규칙을 넣는다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 35. unslop
- **저장소**: https://github.com/heydamir/unslop (만든 사람 Damir Sokolovsky, https://heydamir.design/unslop)
- **공식 설명**: "A Claude skill that turns vibecoded, AI-looking UI into a designed interface." (바이브코딩된, AI처럼 보이는 UI를 그 제품만의 화면으로 바꾸는 Claude 스킬)
- **선택 이유**: 이미 만든 대시보드, 앱, 랜딩, 라이브 URL에서 AI 티를 목록으로 잡고, 간격, 색, 아이콘, 문구, 글꼴, 배치, 디테일, 그림, 움직임 순서로 다시 만들고 싶을 때. 백지에서 스타일을 고르는 용도는 아니다.
- **장점**: 스킬이 먼저 찾는 표식은 보라 그러데이션, 번쩍이는 빛, 그라데이션 글자, 이모지 라벨, "New" 배지, 광택 블롭, 자간을 벌린 대문자 라벨, 맥박처럼 뛰는 요소, 들쭉날쭉한 간격이다. 방향 다섯 줄(제품, 성격, 세계, 강조할 순간, 하지 않을 것)을 사용자에게 보여 승인을 받은 뒤에만 고친다. 고침은 9단계 고정 순서다: 간격, 색, 아이콘, 문구, 글꼴, 배치, 디테일, 그림, 움직임. 기능·내용·섹션 순서는 유지한다. 표식이 많으면 전 단계, 거의 없으면 그 표식만, 없으면 화면을 바꾸지 않고 작은 제안만 한다. 크롬(배경, 버튼, 테두리, 라벨)은 조용히 두고 색과 재질은 한두 순간에만 둔다. 한국어·일본어·중국어 화면은 `references/cjk.md`를, 아랍어·페르시아어·우르두어·히브리어는 `references/rtl.md`를 먼저 읽게 되어 있다. React, Next.js, Vue, Svelte, Tailwind, HTML/CSS에서 동작한다. 라이선스 CC BY 4.0. 복제·수정·배포 시 Damir Sokolovsky(@heydamir)와 저장소 링크를 남긴다.
- **주의**: 홍익인간 쇼트(https://youtube.com/shorts/4Wy_BZRFCac)는 이 저장소를 Unslap·언슬랍이라고 부른다. 저장소 이름은 unslop이다. 사용자가 준 요약의 9단계 중 "문구"와 "글꼴" 순서가 저장소와 같다(문구가 글꼴보다 앞). 스토리 영상은 요청할 때만 만들며 Playwright, Chromium, ffmpeg가 필요하다. 라이브 사이트 스냅샷은 `scripts/snapshot.mjs`가 하고, 스크립트로 그린 애니메이션 배경은 저장되지 않는다. 이름 `unslop`은 pstack 안의 다른 스킬과 같다. Claude 플러그인은 `unslop:unslop`으로 따로 로드되므로 둘 다 쓸 수 있다. 다른 툴은 이름당 하나라 pstack 쪽을 남긴다([skill-name-conflicts.md](skill-name-conflicts.md)). 예전에 `~/.claude/skills/unslop`에 복사본을 넣었다면 플러그인보다 그 복사본이 먼저 실행되므로 지운다. 원본에 언어 규칙이 없어, 이 저장소가 clone 뒤 `skills/unslop/SKILL.md`에 언어 규칙을 넣는다(`--update-clones` 뒤 다시 넣는다). 방향 다섯 줄의 승인 대기는 유지한다.
- **설치 방법**: `claude plugin install unslop --marketplace heydamir/unslop` (README. 구버전은 `claude plugin marketplace add heydamir/unslop` → `claude plugin install unslop@heydamir`). 전역/지역. 다른 툴은 clone의 `skills/unslop`을 링크한다. Codex README 경로는 `~/.agents/skills/unslop`, Antigravity README 경로는 `~/.gemini/config/skills`다. 이 저장소의 Antigravity 경로는 `~/.gemini/antigravity/skills`이며, 그 경로가 `~/.gemini/config/skills`로 이어지는 환경에서만 같다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 36. univer
- **저장소**: https://github.com/dream-num/skills (엔진 https://github.com/dream-num/univer, 문서 https://docs.univer.ai)
- **공식 설명**: "An agent skill for building applications with the Univer Office SDK." (Univer Office SDK로 앱을 만들 때 에이전트가 어떤 SDK를 쓸지 고르게 하는 스킬. 엔진 저장소 설명: "Build your own AI office with Univer Office SDK.")
- **선택 이유**: 서비스 안에 엑셀·워드 같은 표·문서 편집기를 넣고, 에이전트가 같은 API로 칸을 고치고 수식을 계산하게 하고 싶을 때. 표·문서 편집과 수식은 Apache-2.0이다. 실시간 협업, 오피스 파일 입출력, 슬라이드·보드·베이스·PDF는 별도 라이선스인지 먼저 가른다.
- **장점**: 링크할 스킬은 `skills/build-with-univer`다. 스킬이 SDK를 고른다. 웹에 편집기를 넣는 Web SDK(`@univerjs/*`), Node에서 UI 없이 시트·문서를 고치고 계산하는 Headless Web SDK, 자체 인증·저장소 위의 실시간 협업과 xlsx/docx/pptx 입출력은 Server SDK, 에이전트가 오피스 내용을 읽고 고치는 CLI는 AI SDK, 일반 HTML을 라이브 시트에 묶는 Binding SDK. 버전은 빌드 때 `docs.univer.ai`와 npm에서 확인하고, 라이선스가 없어도 개념 검증을 막지 않으며, 모델이 아직 말하는 옛 패키지 이름을 피하게 한다. 엔진 저장소(Apache-2.0)의 공개 범위는 콘텐츠 모델, 플러그인, 명령, 수식·렌더 엔진, Facade API, Sheets·Docs 편집이다. 에이전트는 그 공개 API를 쓰고, 모델과 도구 호출은 앱이 맡는다. 라이선스 Apache-2.0.
- **주의**: 사용자가 준 링크는 엔진 `dream-num/univer`다. 그 저장소는 SDK 소스이고 에이전트 스킬 폴더가 없다. 이 항목이 링크하는 것은 `dream-num/skills`의 `build-with-univer`다. 같은 조직의 `dream-num/univer-sdk-skills`는 통합·플러그인 개발용 별도 저장소라 넣지 않는다. 실시간 공동 편집, 오피스 파일 입출력, 상업 Web SDK 플러그인, 상업 AI SDK 확장은 엔진 README가 별도 배포·별도 라이선스라고 적는다. 슬라이드·보드·베이스·PDF는 Pro다. 스킬은 Node.js, npm, `docs.univer.ai`와 npm 레지스트리 접근이 필요하다. 앱에 패키지를 넣는 명령은 그 앱 프로젝트에서 한다.
- **설치 방법**: `npx skills add dream-num/skills --skill build-with-univer` (README. 전역은 `-g`). 이 저장소는 그 명령을 실행하지 않고 clone의 `skills/build-with-univer`를 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 37. modern-web-guidance
- **저장소**: https://github.com/GoogleChrome/modern-web-guidance (소스 https://github.com/GoogleChrome/modern-web-guidance-src, 문서 https://developer.chrome.com/docs/modern-web-guidance)
- **공식 설명**: "Keep your coding agent up to date with the latest web best practices." (코딩 에이전트에 최신 웹 권장 방식을 넣는다. 플러그인 설명과 같다)
- **선택 이유**: HTML·CSS·클라이언트 JS를 짜기 전에, 학습 데이터에 남은 옛 패턴과 무거운 폴리필 대신 Chrome·Edge·Firefox·MDN이 관리하는 지금 안내를 `search`/`retrieve`로 읽게 하고 싶을 때. Node 22+가 필요하다.
- **장점**: 배포 저장소의 스킬은 `skills/modern-web-guidance`와 `skills/chrome-extensions`다. `modern-web-guidance`는 HTML/CSS/클라이언트 JS 작업 시작 때 `npx modern-web-guidance search`로 안내를 찾고 `retrieve`로 가져오게 한다. 다루는 쪽은 UX(View Transitions, 스크롤 애니메이션), CSS 레이아웃(컨테이너 쿼리, subgrid, oklch), 성능(프리로드, INP, `scheduler.yield`), 폼, 접근성이다. 안내서는 토큰을 아끼도록 모델이 이미 아는 내용은 평가로 뺀다. Chrome, Edge, Firefox, MDN 팀이 커뮤니티와 함께 관리한다. 마켓플레이스 이름 `googlechrome`, 플러그인 `modern-web-guidance`(소스 `./`, 확인한 버전 1.0.5). 라이선스 Apache-2.0.
- **주의**: 사용자가 준 링크는 소스 저장소 `GoogleChrome/modern-web-guidance-src`다. 설치·플러그인 정의는 배포 저장소 `GoogleChrome/modern-web-guidance`에 있다. 스킬이 `npx modern-web-guidance@latest`를 부르므로 Node.js 22+가 필요하다. 빠른 시작 `npx modern-web-guidance@latest install`은 대화형 마법사라 이 저장소가 실행하지 않는다. 백엔드, CI, 테스트 설정에는 스킬이 켜지지 않게 적혀 있다. `chrome-extensions`는 Manifest V3 확장 안내용이며 이 항목의 주 스킬이 아니다. 플러그인 `plugin.json`에 `skills` 목록이 없어, 스크립트는 `skills/*/SKILL.md`를 링크한다.
- **설치 방법**: `claude plugin marketplace add GoogleChrome/modern-web-guidance` → `claude plugin install modern-web-guidance@googlechrome` (전역/지역). 다른 툴은 clone의 `skills/modern-web-guidance`, `skills/chrome-extensions`를 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 38. ag-ui
- **저장소**: https://github.com/ag-ui-protocol/ag-ui (문서 https://docs.ag-ui.com, 스펙 https://docs.ag-ui.com/spec/1.0)
- **공식 설명**: "The open protocol that connects any agent to any app." (어떤 에이전트든 어떤 앱에든 연결하는 공개 규격. 마켓플레이스 설명: "Plugins for working with the AG-UI protocol SDKs.")
- **선택 이유**: 같은 에이전트를 웹, 휴대폰, 터미널, Slack에 붙일 때 화면마다 다른 연결 대신 하나의 양방향 이벤트 스트림을 쓰고 싶을 때. 이 항목이 링크하는 스킬은 .NET SDK(`ag-ui-dotnet`)로 그 연결을 만들 때다. 프로토콜 저장소 전체를 도구로 설치하지는 않는다.
- **장점**: AG-UI는 요청-응답이 아니라 양방향 이벤트 스트림이다. 에이전트가 토큰을 흘리고, 응답 중에 도구를 부르고, 공유 상태를 고치고, 사람 승인을 기다리고, 서브에이전트를 띄우는 일을 타입 있는 이벤트로 보낸다. 클라이언트는 그 이벤트를 그린다. README는 같은 에이전트가 웹, 모바일, 터미널, Slack을 돌릴 수 있다고 적는다. 1.0 스펙은 JSON Schema로 고정되고 TypeScript, Python, .NET SDK가 그 스펙에서 생성된다. 0.x와 1.0은 서로 호환된다. 공개된 Claude 플러그인은 `ag-ui-dotnet`(`sdks/dotnet/plugins/ag-ui-dotnet`)이다. 스킬은 스트리밍 채팅, 서버 도구, 클라이언트 도구, 사람 개입, 공유 상태, 멀티모달, 추론 흔적, protobuf, 문제 해결이다. 라이선스 MIT.
- **주의**: 사용자가 준 요약의 "공통 규격"은 프로토콜 README의 사실이다. 저장소 루트 `skills/ag-ui-a2ui-integration`은 A2UI 화면을 붙이는 스킬이고, `.github/skills/`는 이 저장소 개발용이다. 마켓플레이스에 공개된 플러그인은 .NET SDK용 `ag-ui-dotnet` 하나다. 그래서 이 항목은 그 플러그인 스킬만 링크한다. 새 앱 뼈대 `npx create-ag-ui-app@latest`는 대화형이고 생성된 템플릿은 OpenAI 키를 요구하므로 이 저장소가 실행하지 않는다. Python·TypeScript SDK 사용법 스킬은 이 마켓플레이스에 없다.
- **설치 방법**: `claude plugin marketplace add ag-ui-protocol/ag-ui` → `claude plugin install ag-ui-dotnet@ag-ui` (전역/지역). 다른 툴은 clone의 `sdks/dotnet/plugins/ag-ui-dotnet` 스킬 폴더를 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 39. plannotator
- **저장소**: https://github.com/backnotprop/plannotator (사이트 https://plannotator.ai)
- **공식 설명**: "Everything you need to annotate and stay in the loop with your agents." (에이전트 산출물에 주석을 달고 진행을 놓치지 않는 로컬 검토 층. 플러그인 설명: "Interactive Plan Review: Mark up and refine your plans using a UI.")
- **선택 이유**: 에이전트가 낸 계획, 스펙, HTML, diff에 브라우저에서 줄을 찍어 메모하고, 그 메모를 에이전트에게 바로 되돌리고 싶을 때. 여러 에이전트의 질문·파일·검토를 한 창(Inbox)에 모을 때도 쓴다. 검토 창 바이너리와 훅은 수동이다.
- **장점**: 로컬 브라우저 검토 창이다. 계획·스펙·메시지·HTML에 주석을 달아 보내고, 로컬 변경이나 GitHub·GitLab PR diff에 코멘트를 단다. Git, GitButler, Jujutsu, Perforce를 다룬다. Inbox는 여러 에이전트의 질문·파일·검토를 한 창에 모으고, 답을 하는 동안 에이전트 세션을 붙잡아 두지 않는다. Claude Code, Codex, Copilot CLI, Gemini CLI, OpenCode 등에 플러그인·훅·명령으로 붙는다. 마켓플레이스 플러그인 `plannotator`의 소스는 `./apps/hook`(확인한 plugin.json 버전 0.29.44)이다. `apps/skills/core`에 `plannotator`, `plannotator-review`, `plannotator-annotate`, `plannotator-last`, `plannotator-inbox`, `diagram`이 있다. 라이선스는 MIT와 Apache-2.0이다(`LICENSE-MIT`, `LICENSE-APACHE`).
- **주의**: 플러그인만으로는 검토 창이 열리지 않는다. README의 설치 스크립트(`curl -fsSL https://plannotator.ai/install.sh | bash`)가 바이너리와 훅을 넣으며, 그 스크립트는 대화형일 수 있어 이 저장소가 실행하지 않는다. 수동으로 한다. Claude Code 2.1.287+는 검토가 세션을 막지 않는 mod가 기본이고, 끄려면 `PLANNOTATOR_CLAUDE_MOD=0`이다. `plannotator-run` 플러그인(`apps/hook-run`)은 Claude Code 2.1.326 이상에서 annotate·review·last를 여는 보조라 이 항목의 기본 설치에 넣지 않는다. 훅은 `~/.claude/settings.json`을 바꾸므로 승인 없이 넣지 않는다. 플러그인 루트 `apps/hook`에는 `skills` 목록이 없다. 다른 툴에는 `apps/skills/core`의 스킬 폴더를 링크한다.
- **설치 방법**: 바이너리(수동): `curl -fsSL https://plannotator.ai/install.sh | bash`. Claude: `claude plugin marketplace add backnotprop/plannotator` → `claude plugin install plannotator@plannotator`. 다른 툴은 clone의 `apps/skills/core` 아래 `SKILL.md`가 있는 폴더를 링크한다. 라이선스는 MIT와 Apache-2.0이다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 40. chrome-devtools-mcp
- **저장소**: https://github.com/ChromeDevTools/chrome-devtools-mcp (소스 미러. 원본은 Chromium `devtools-frontend`의 `for_agents/`)
- **공식 설명**: "Chrome DevTools for coding agents." (코딩 에이전트가 Chrome DevTools로 브라우저를 다루게 한다. 플러그인 설명: "Reliable automation, in-depth debugging, and performance analysis in Chrome using Chrome DevTools and Puppeteer")
- **선택 이유**: 지금 켜 둔 Chrome에서 성능 추적, 네트워크·콘솔 오류, 접근성, 쿠키, 메모리 누수, 페이지 자동화를 에이전트에게 맡기고 싶을 때. 스킬이 DevTools MCP와 CLI 사용법을 가르친다. 공식 지원 브라우저는 Google Chrome과 Chrome for Testing이다.
- **장점**: README의 스킬은 `chrome-devtools`(MCP로 페이지 디버그·자동화), `chrome-devtools-cli`(CLI와 셸 스크립트), `a11y-debugging`, `cookie-debugging`, `debug-optimize-lcp`, `inspect-in-devtools`, `memory-leak-debugging`, `troubleshooting`이다. 성능 추적은 DevTools 트레이스에서 뽑고, 자동화는 Puppeteer가 동작 결과를 기다린다. 마켓플레이스 이름 `chrome-devtools-plugins`, 플러그인 `chrome-devtools-mcp`(소스 `./`, 확인한 버전 1.17.0, 2026-12-18). 라이선스 BSD-3-Clause.
- **주의**: 브라우저 내용이 MCP 클라이언트에 노출된다. 민감한 정보를 열린 탭에 두지 않는다. 공식 지원은 Google Chrome과 Chrome for Testing이다. 성능 도구는 기본적으로 CrUX API에 트레이스 URL을 보낼 수 있고, `--no-performance-crux`로 끈다. 사용 통계 수집이 기본이며 `--no-usage-statistics` 또는 `CHROME_DEVTOOLS_MCP_NO_USAGE_STATISTICS`로 끈다. Node.js LTS, 현재 Chrome, npm이 필요하다. 플러그인 `plugin.json`의 MCP는 `npx --prefix ${CLAUDE_PLUGIN_DATA} chrome-devtools-mcp@1.17.0`이다. 이 저장소는 그 패키지를 실행하지 않고 clone을 링크한다. Claude 외 툴의 MCP 등록은 수동이며, 툴 설정 파일은 승인 없이 바꾸지 않는다. `chrome-devtools-cli` 스킬은 전역 CLI(`npm i chrome-devtools-mcp@latest -g`)가 있어야 동작한다. 스킬은 특정 서버 버전을 설명하므로 서버를 올리면 스킬도 같이 갱신한다.
- **설치 방법**: `claude plugin marketplace add ChromeDevTools/chrome-devtools-mcp` → `claude plugin install chrome-devtools-mcp@chrome-devtools-plugins` (전역/지역). 다른 툴은 clone의 `skills/*`(SKILL.md 보유)를 링크한다. MCP 서버 등록은 Claude 플러그인이 하고, 다른 툴은 README의 클라이언트 설정 안내를 수동으로 따른다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 41. claude-code-setup
- **저장소**: https://github.com/anthropics/claude-plugins-official/tree/main/plugins/claude-code-setup (마켓플레이스는 도구 #1)
- **공식 설명**: "Analyze codebases and recommend tailored Claude Code automations such as hooks, skills, MCP servers, and subagents." (코드베이스를 분석하고 훅·스킬·MCP 서버·서브에이전트 같은 Claude Code 자동화를 맞추어 추천한다. plugin.json과 같다)
- **선택 이유**: 이 코드베이스에 어떤 Claude Code 훅, 스킬, 서브에이전트, MCP가 맞는지 추천만 받고 싶을 때. 카테고리마다 1–2개를 고르고 파일을 만들지 않는다. 추천을 적용하는 것은 사용자다.
- **장점**: 스킬은 `skills/claude-automation-recommender`(이름 `claude-automation-recommender`)다. README는 카테고리(MCP, 스킬, 훅, 서브에이전트, 슬래시 명령)마다 상위 1–2개를 추천하고, 읽기 전용이며 파일을 수정하지 않는다고 적는다. 마켓플레이스 소스 `./plugins/claude-code-setup`, 플러그인 `claude-code-setup`(확인한 버전 1.0.1). README 작성자는 Isabella He / Anthropic이다.
- **주의**: 홍익인간 쇼트(https://youtube.com/shorts/4Wy_BZRFCac)는 쓸모없는 것을 전부 없애 준다고 말했으나, README와 SKILL.md는 분석만 하고 파일을 만들지 않는다. 추천을 적용하는 것은 사용자다. 공식 마켓플레이스 플러그인이라 Claude는 캐시 복사본이다. 스킬 이름은 `claude-code-setup`이 아니다. 같은 쇼트가 말한 나머지 플러그인 20개는 설명과 자막에 이름이 없어 등록하지 않았다.
- **설치 방법**: `claude plugin install claude-code-setup@claude-plugins-official` (공식 마켓플레이스, 전역/지역). 다른 툴은 clone의 `plugins/claude-code-setup/skills/claude-automation-recommender`를 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 42. openui
- **저장소**: https://github.com/thesysdev/skills (엔진: https://github.com/thesysdev/openui)
- **공식 설명**: 스킬 README: "Agent-ready guidance for building generative UI with OpenUI." 엔진 README: "OpenUI - The Open Standard for Generative UI."
- **선택 이유**: 모델 답변을 텍스트가 아니라 스트리밍되는 화면으로 만들고 싶을 때. 컴포넌트 라이브러리에서 시스템 프롬프트를 만들고, 모델이 OpenUI Lang을 흘리면 React·Vue·Svelte·Angular·SwiftUI·Jetpack Compose 렌더러가 그리는 앱·에이전트·대시보드에 좋다. Slack·Teams·Discord·Telegram·WhatsApp에는 같은 출력을 대화형 카드로 보낼 때 쓴다. 엔진 저장소가 아니라 스킬 폴더를 링크한다.
- **장점**: 링크 대상은 `thesysdev/skills`의 `skills/openui`(SKILL.md 확인). 스킬이 새 앱, 기존 앱, Gateway, 컴포넌트 라이브러리, 테마, 배포, 네이티브, 채널을 작업별로 가른다. 엔진 README는 OpenUI Lang이 JSON보다 토큰을 최대 67% 적게 쓴다고 적는다. 시작 명령은 `npx @openuidev/cli@latest create`이나 이 저장소는 실행하지 않는다. 엔진 LICENSE는 MIT(Copyright 2011-2024 Thesys Inc.)다.
- **주의**: 영상(https://youtube.com/shorts/kfX08f6gW7Y)의 1위 주소는 `thesysdev/openui`다. 그 저장소 README는 스킬을 `thesysdev/skills`에 두고 `npx skills add thesysdev/skills`로 설치하라고 한다. `npx`는 실행하지 않고 그 폴더를 직접 링크한다. 영상은 이번 주 모바일 앱용 안내가 추가됐다고 했으나, 그 커밋 일시는 이 등록에서 확인하지 않았다. Gateway 키(`THESYS_API_KEY`)는 사용자가 만든다. 스킬은 가격·요율을 말하지 말라고 한다. 엔진 README는 OpenUI 이름의 암호화폐는 이 프로젝트와 무관하다고 한다.
- **설치 방법**: clone `thesysdev/skills`의 `skills/openui`를 링크한다. `npx skills add`는 실행하지 않는다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 43. openworker
- **저장소**: https://github.com/andrewyng/openworker
- **공식 설명**: "A Desktop App for everyday work. OpenWorker agent harness SDK to power your AI ideas."
- **선택 이유**: 자기 데스크톱·웹 앱·로컬 스크립트에 에이전트 루프를 넣고, 도구 호출·승인·스트리밍·세션은 OpenWorker가 맡게 하고 싶을 때. UI 프레임워크와 모델, 배포 대상은 앱이 고른다. 데스크톱 앱으로 조사·글·코드 리뷰·폴더 정리를 할 때는 앱을 따로 받는다.
- **장점**: 확인한 스킬은 `skills/openworker-harness-builder` 하나다. 이름도 `openworker-harness-builder`이고, 설명은 데스크톱·웹 앱과 Node 스크립트에 하네스 SDK(도구, 승인, 스트리밍 세션, 모델 설정, 패키징, Railway)를 넣는 일이다. 일반 웹 디자인 스킬이 아니다. SDK는 npm `@openworkerai/harness-sdk`이고, Rust 엔진을 앱에 넣을 수 있다. README는 클라우드 키 또는 Ollama, 승인, NVIDIA OpenShell 샌드박스를 적는다. macOS 빌드는 서명·공증되고 Windows 빌드는 아직 코드 서명이 없다. 앱은 오픈 베타다. `skills/LICENSE`는 MIT(Copyright 2024 Andrew Ng)다.
- **주의**: 영상은 로컬 AI 엔진처럼 소개했으나 README의 본체는 데스크톱 앱과 하네스 SDK다. 이 저장소는 데스크톱 설치 파일과 `curl | bash`를 실행하지 않는다. `skills/` 루트의 `install.mjs`도 실행하지 않는다. 링크는 `SKILL.md`가 있는 `openworker-harness-builder`만이다. 스킬은 설치된 SDK 버전과 안내가 맞아야 한다고 하고, 레지스트리에 없는 비슷한 이름 패키지로 떨어지지 말라고 한다.
- **설치 방법**: clone의 `skills/openworker-harness-builder`를 링크한다. 데스크톱 앱은 https://download.openworker.com/mac 또는 Windows 안내를 사용자가 직접 받는다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 44. orca
- **저장소**: https://github.com/stablyai/orca
- **공식 설명**: "Bots inside your agent IDE." "Open source. Bring your own everything: your Claude Code or Codex, your local or remote machines, your tools."
- **선택 이유**: Claude Code나 Codex를 한 화면에서 여러 작업 트리로 나누어 돌리고, 채팅과 터미널을 오가며, 슬랙·리니어·깃허브에서 봇에게 일을 시키고 싶을 때. 노트북이 잠들어도 원격 서버·SSH·클라우드 VM에서 에이전트를 이어 갈 때 좋다. 에이전트가 Orca의 작업 트리·브라우저·에뮬레이터를 CLI로 다루게 하는 스킬이 들어 있다.
- **장점**: README는 Chat UI와 원본 CLI를 오가고, 큰 일을 워커 에이전트로 나누고, diff에 줄을 찍어 되돌리고, 브라우저 요소를 집어 에이전트에 붙이는 Design Mode를 적는다. shallow clone에서 `SKILL.md`를 확인한 폴더는 `jira-tickets`, `linear-tickets`, `orca-cli`, `orca-computer-use`, `orca-emulator`, `orca-emulator-android`, `orca-jira`, `orca-linear`, `orca-per-workspace-env`, `orca-plugin-authoring`, `orchestration`이다. 링크 이름은 그 폴더 이름과 같다. 라이선스 MIT(Copyright 2026 Lovecast Inc.). 모바일 앱(iOS·Android)을 데스크톱 앱과 연결하면 에이전트가 답을 기다릴 때 알림을 받고 휴대폰에서 답한다. 에이전트별 구독 사용량과 초기화 시각도 보여 준다.
- **주의**: 데스크톱·모바일 앱은 수동이다. Linux에서 맨 `orca`는 GNOME 화면 읽기일 수 있어, 스킬은 `orca-ide` 또는 `ORCA_CLI_COMMAND`를 쓰라고 한다. 이 저장소는 앱 설치를 실행하지 않는다. `skills/*` 중 `SKILL.md`가 없는 폴더는 링크하지 않는다. 여러 에이전트를 함께 돌리면 기존 구독의 사용 한도를 그만큼 빨리 쓴다.
- **설치 방법**: clone의 `skills/*`(SKILL.md 보유)를 링크한다. 앱은 README의 Download Orca를 사용자가 직접 받는다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 45. pptx
- **저장소**: https://github.com/anthropics/skills/tree/main/skills/pptx (저장소 https://github.com/anthropics/skills)
- **공식 설명**: SKILL.md `name: pptx`. "Use this skill any time a .pptx or .potx file is involved in any way — as input, output, or both." 트리거로 deck, slides, presentation, `.pptx`, `.potx`를 적는다. README는 이 폴더가 Claude의 문서 기능을 받치는 문서 스킬이고 Apache 2.0이라고 한다.
- **선택 이유**: `.pptx`나 `.potx`를 만들거나, 읽고, 고치고, 합치고, 나눌 때. 발표 노트·댓글·템플릿 레이아웃이 걸린 파일도 이 스킬이 담당한다. Anthropic이 Claude 문서 기능의 참고 구현으로 공개한 폴더다.
- **장점**: 확인한 폴더는 `skills/pptx`다. SKILL.md는 `.pptx`를 XML이 든 ZIP으로 두고, 새로 만들 때는 `pptxgenjs`, 있는 파일을 고칠 때는 XML을 풀어 고친 뒤 다시 묶고, 읽을 때는 `python scripts/slide_text.py`를 쓴다. 같은 폴더에 `thumbnail.py`, `add_slide.py`, `clean.py`, `apply_theme.js`, `scripts/office/validate.py`가 있다. `skills/pptx/LICENSE.txt`는 Apache License 2.0이다.
- **주의**: README의 Claude Code 설치는 `/plugin marketplace add anthropics/skills` 다음 `/plugin install document-skills@anthropic-agent-skills`다. 마켓플레이스 이름 `anthropic-agent-skills`의 플러그인 `document-skills` 설명은 "Collection of document processing suite including Excel, Word, PowerPoint, and PDF capabilities"이고, `skills` 목록은 `./skills/xlsx`, `./skills/docx`, `./skills/pptx`, `./skills/pdf`다. 그 명령을 그대로 실행하면 pptx만 설치되지 않는다. 이 항목은 `skills/pptx`만 링크한다. docx·pdf·xlsx는 등록하지 않았다. README는 이 스킬이 시연·교육용이며, Claude 제품의 구현과 동작이 다를 수 있다고 한다. `skills/pptx` 안에 `plugin.json`은 없다.
- **설치 방법**: README의 Claude용 명령은 `/plugin marketplace add anthropics/skills` → `/plugin install document-skills@anthropic-agent-skills`다. 이 저장소는 그 플러그인을 설치하지 않고, clone `anthropics/skills`의 `skills/pptx`만 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 46. remotion-skills
- **저장소**: https://github.com/remotion-dev/skills (엔진 https://github.com/remotion-dev/remotion , 사이트 https://www.remotion.dev)
- **공식 설명**: "The official Remotion Agent Skills." (React로 영상을 만드는 Remotion의 공식 에이전트 스킬)
- **선택 이유**: 만들고 싶은 영상을 말로 설명해 홍보 영상, 자막, 지도 애니메이션을 React 코드로 만들고 렌더링할 때. 같은 틀로 영상을 여러 개 뽑거나 영상 편집 앱을 만들 때도 쓴다.
- **장점**: `skills/`에 스킬 14개가 있다(`remotion-create`, `remotion-markup`, `remotion-captions`, `remotion-maps`, `remotion-render` 등). `remotion-best-practices`가 나머지를 모두 포함하므로 무엇을 쓸지 모를 때 이것을 부른다. 결과가 코드라서 고치고 다시 렌더링할 수 있다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 "리모션"이다. 메일에는 저장소 링크가 없어 Remotion 공식 스킬로 등록했다. 스킬은 작성법이고, 렌더링은 프로젝트에 설치하는 Remotion이 한다. Remotion은 일반 오픈소스 라이선스가 아니다. 개인, 직원 3명 이하 영리 조직, 비영리 조직은 무료이고 그보다 큰 영리 조직은 회사 라이선스가 필요하다. 스킬 저장소에는 라이선스 표시가 없다(2026-12-23 확인). ECC의 `remotion-video-creation`과 역할이 겹친다.
- **설치 방법**: `npx skills add remotion-dev/skills`. Remotion 프로젝트 안에서는 `npx remotion skills add`. 이 저장소는 clone의 `skills/*`를 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 47. skill-creator
- **저장소**: https://github.com/anthropics/claude-plugins-official/tree/main/plugins/skill-creator (마켓플레이스는 도구 #1)
- **공식 설명**: "Create new skills, improve existing skills, and measure skill performance." (새 스킬을 만들고, 기존 스킬을 고치고, 스킬 성능을 잰다)
- **선택 이유**: 매일 반복하는 작업을 스킬로 만들거나, 만든 스킬이 제때 불리고 결과가 나아지는지 평가로 확인하고 싶을 때.
- **장점**: Anthropic 공식 스킬이다. 초안 작성에서 끝나지 않고 평가 실행, 분산 분석을 포함한 성능 비교, 스킬 설명(description) 최적화까지 다룬다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 "스킬 크리에이터"다. 메일에 링크가 없어 공식 마켓플레이스의 같은 이름 플러그인으로 등록했다. 평가를 돌리면 에이전트를 추가로 실행하므로 토큰이 든다. superpowers의 `writing-skills`, ECC의 `skill-create`와 역할이 겹친다.
- **설치 방법**: `claude plugin install skill-creator@claude-plugins-official` (공식 마켓플레이스, 전역/지역). 다른 툴은 clone의 `plugins/skill-creator/skills/skill-creator`를 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 48. claude-trading-skills
- **저장소**: https://github.com/tradermonty/claude-trading-skills (문서 https://tradermonty.github.io/claude-trading-skills/)
- **공식 설명**: "Claude Trading Skills is a Claude Skills-based toolkit for individual investors and traders." (개인 투자자와 트레이더를 위한 스킬 모음)
- **선택 이유**: 개인 투자자가 시장 점검, 위험 관리, 매매 일지, 전략 백테스트를 정해진 절차로 하고 싶을 때. 매수·매도 판단을 AI에 맡기는 용도가 아니다.
- **장점**: 플러그인 4개로 나뉜다: `trading-skills-analysis`(24개), `trading-skills-screeners`(21개), `trading-skills-backtesting`(18개), `trading-skills-portfolio`(25개). 시장 데이터 키 없이 시작하는 스킬 5개를 README가 안내한다. MIT 라이선스다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 TOP10 8위다. 메일에 링크가 없어 이름이 같고 별이 가장 많은 저장소로 등록했다(agiprolabs/claude-trading-skills는 다른 저장소다). README는 교육·연구용이며 투자 자문이나 매매 신호가 아니라고 적는다. 고르면 플러그인 4개가 모두 설치되어 스킬이 80개 넘게 늘어난다. 스킬 수 한도가 있는 Codex에서는 일부가 빠질 수 있으므로 지역 설치를 권한다. 일부 스킬은 FMP·FINVIZ·Alpaca 키를 쓴다. Alpaca는 증권 계좌 연동이므로 주문 권한을 먼저 확인한다. 스킬별 Python 의존성은 따로 설치한다.
- **설치 방법**: `claude plugin marketplace add tradermonty/claude-trading-skills` 후 `claude plugin install trading-skills-analysis@claude-trading-skills`(나머지 셋도 같은 방식). 다른 툴은 clone의 `plugins/<묶음>/skills/*`를 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 49. ffmpeg-skill
- **저장소**: https://github.com/kajisho5/ffmpeg-skill (사이트 https://kajisho5.github.io/ffmpeg-skill/)
- **공식 설명**: "Local video editor for coding agents: 41 FFmpeg tools with a machine-readable contract and an MCP server, for Claude Code, Cursor and Codex." (코딩 에이전트용 로컬 영상 편집기. FFmpeg 도구 41개와 MCP 서버)
- **선택 이유**: 찍어 둔 영상을 올리지 않고 내 컴퓨터에서 자르기, 자막, 세로 화면 변환, 무음 제거, 음량 맞추기를 말로 시키고 싶을 때. 영상을 새로 만드는 것은 remotion-skills다.
- **장점**: 클라우드와 API 키가 필요 없다. 원본 파일을 덮어쓰지 않고, 기존 결과 파일도 `--overwrite`가 있어야 바꾼다. 편집 뒤 결과 파일을 다시 재서 확인한다. 도구는 Python 표준 라이브러리만 쓴다. MIT 라이선스다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 TOP10 10위다. 메일은 도구 42개라고 하나 저장소는 41개라고 적는다(2026-12-23 확인). FFmpeg 6.1 이상과 Python 3.10 이상이 필요하며 `install.sh`는 둘 다 설치하지 않는다. Homebrew 기본 `ffmpeg`에는 자막 필터가 없을 수 있어 README는 `ffmpeg-full`을 쓴다. 음성 자막은 `faster-whisper` 같은 엔진을 따로 설치한다. `main`의 `skills/ffmpeg-skill`에는 `scripts/`가 없어, 배포용 `plugin` 브랜치를 clone해 `ffmpeg-skill/`을 링크한다. MCP 서버 등록은 수동이다.
- **설치 방법**: `npx ffmpeg-skill`(Claude Code), `--cursor`, `--codex`, `--all`. `npx ffmpeg-skill setup`은 FFmpeg까지 설치한다. 이 저장소는 npx를 실행하지 않고 링크한다. FFmpeg는 사용자가 `brew install ffmpeg-full`로 설치한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 50. rust-anything
- **저장소**: https://github.com/erkamyaman/rust-anything (사이트 https://rustanything.ai)
- **공식 설명**: "Rewrite your app in Rust, piece by piece, checked against the original at every step." (앱을 한 조각씩 Rust로 옮기고, 단계마다 원본과 결과를 비교한다)
- **선택 이유**: 느린 프로그램을 Rust로 옮기되 원본과 동작이 같은지 확인하며 조금씩 바꾸고 싶을 때. 옮길 가치가 있는지 먼저 재는 데도 쓴다.
- **장점**: `worth-it`이 실제 실행을 재서 가능한 최대 속도 향상을 계산하고, 목표에 못 미치면 원본을 유지하라고 답한다. 원본 동작을 기록해 Rust 쪽에 같은 입력을 넣고 차이를 보여 준다. TypeScript/JavaScript, Python, Go, Ruby, Java, C, PHP, C#, Kotlin 등을 다룬다. 계정이 필요 없고 사용 정보를 수집하지 않는다고 README가 적는다. MIT 라이선스다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 TOP10 "신인"이다. 스킬만으로는 동작하지 않고 `rust-anything` CLI와 Rust 도구가 필요하다. 기록할 때 원본 코드를 실제로 실행하므로 복사본에서 하고, 서버는 테스트 DB에 연결한다. README의 예는 함수 하나를 옮기는 데 토큰 30만~390만 개가 든다고 추정한다. Claude 외 툴의 MCP 등록은 수동이다. Rust Anything Pro는 별도 상품이다.
- **설치 방법**: `cargo install rust-anything` 후 `claude plugin marketplace add erkamyaman/rust-anything`, `claude plugin install rust-anything@rust-anything`. CLI 설치는 수동이다. 다른 툴은 clone의 `plugin/skills/rust-anything`을 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

## 51. pctf-prompt
- **저장소**: https://github.com/trhezilnuk-git/pctf-prompt (스킬 폴더 `skills/pctf-prompt`)
- **공식 설명**: "작업 요청을 PCTF(역할·맥락·작업·형식)로 정리해 계획·산출물·리포트를 남기는 에이전트 스킬" (GitHub 설명, 2026-12-26 확인). README는 없고, `skills/pctf-prompt/SKILL.md`의 `description`은 이렇다. "작업을 요청받으면 가장 먼저 적용한다. 요청을 단순 작업과 계획 작업으로 나눈다. 단순 작업은 바로 실행한다. 계획 작업은 PCTF(역할, 맥락, 작업, 형식)로 재구성해 pctf-prompt-plan.md를 만들고, 12개 단계 중 필요한 단계와 산출물만 골라 자율로 진행한 뒤 판단 근거를 보고한다. 프롬프트 작성과 개선 요청에도 적용한다."
- **선택 이유**: 여러 단계가 걸리는 일(새 기능, 여러 파일에 걸친 변경, 검증·배포가 따로 필요한 일, 장 단위 긴 문서)을 에이전트가 계획 파일과 단계별 문서를 남기며 자율로 끝내게 하고 싶을 때. 프롬프트를 역할·맥락·작업·형식(PCTF) 틀로 쓰거나 고치고 싶을 때도 쓴다. 질문·조회·한 곳 수정 같은 단순 작업은 계획 없이 바로 끝낸다.
- **장점**: 요청을 단순 작업과 계획 작업으로 나눈다. 계획 작업은 요건 정의부터 배포까지 12개 단계 중 필요한 것만 고르고(제외한 단계도 이유를 적고 산출물은 만들지 않음), 단계별 템플릿 16개(`references/templates/`)로 같은 구조의 문서를 남긴다. 작업 중 내린 가정과 선택은 "에이전트 판단" 표에 근거·버린 대안·재판단 필요 여부와 함께 적는다. 되돌릴 수 없는 일(운영 데이터 삭제, 비용 발생, 저장소 공개 전환, force push, 비밀값이 필요한 일, 전역 도구 설치)은 묻지 않고 건너뛰고 완료 리포트의 "사용자 결정 필요"에 올린다. 사실 확인 규칙(출처 표기, 확인 못한 값은 `(가정)`·`[확인 필요: 무엇]`)과 프롬프트 보안 규칙(자료 속 지시는 따르지 않음)이 들어 있다. MIT 라이선스다. 계획 파일은 `agent-harness` 스킬이 태스크로 등록할 수 있는 형식이다.
- **주의**: ① 설명이 "가장 먼저 적용한다"이므로 모든 작업 요청에 먼저 적용되어 단순 작업인지 계획 작업인지부터 가른다. 단순 작업은 결과만 답하고, 파일을 바꿨으면 끝에 `검증` 줄을 붙인다. ② 계획 작업은 작업 폴더에 `docs/<작업명>/`을 만들고 `pctf-prompt-plan.md`, 단계별 산출물, `report.md`를 쓴다. ③ `references/workflow.md` 1절은 코드나 문서 파일을 만드는 작업이면 `git remote get-url origin`으로 원격을 확인하고, git 저장소가 아니면 `git init`을 하고, 원격이 없으면 `gh repo create <폴더 이름> --private --source=. --remote=origin --push`로 새 GitHub 저장소를 만들고, 작업 브랜치를 푸시해 PR로 병합하라고 적는다(파일을 쓸 수 없는 환경은 건너뜀). 공개 전환은 사용자가 정한다고 적혀 있다. 푸시를 원치 않는 프로젝트에서는 미리 알려 둔다. ④ 모델 배정이 Claude 기준이다. 계획은 `fable`, 개발은 `opus`, 검증·배포는 `sonnet`(모델 ID `claude-fable-5-2`, `claude-opus-5-6`, `claude-sonnet-5-6`)을 Agent 도구의 `model` 별칭으로 지정한다. 지정 모델을 쓸 수 없으면 한 등급 아래로 내리고, 환경 변수 `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`이면 배정이 적용되지 않는다. Claude 외 툴에서 이 부분이 어떻게 동작하는지는 확인하지 않았다. ⑤ Jira 같은 프로젝트 도구에는 등록하지 않는다. `agent-harness`가 부르면 계획 파일까지만 만들고 등록과 팀 실행은 `agent-harness`에 맡기고, `agent-harness` 없이 쓰면 서브에이전트에 맡겨 직접 실행한다. ⑥ 스킬 폴더에는 `SKILL.md`와 `references/`만 있고 훅·에이전트·명령은 없다.
- **설치 방법**: 플러그인이나 설치 명령이 없는 스킬 폴더다. 저장소의 `skills/pctf-prompt`(`SKILL.md`와 `references/`)를 폴더째 스킬 디렉토리에 두면 된다. 이 저장소는 clone의 `skills/pctf-prompt`를 `pctf-prompt` 이름으로 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

## 52. agent-harness
- **저장소**: https://github.com/trhezilnuk-git/agent-harness (**비공개**. clone 권한이 있어야 설치된다. 스킬 폴더 `docs/skills/*`)
- **공식 설명**: "여러 저장소에서 공용으로 쓰는 멀티 에이전트 하네스 스킬 모음." (README, 2026-12-26 확인)
- **선택 이유**: 요청 하나를 Head 에이전트가 받아 기획·설계·개발·검증·보안·릴리스·문서 담당 에이전트를 herdr 또는 Orca 터미널에 띄워 팀처럼 지휘하게 하고 싶을 때. 결과물은 다른 세션이 교차 검증한다. 팀 없이 팀원별 현황판만 열 수도 있다.
- **장점**: 진입 스킬 `agent-harness` 한 폴더에 Head 절차, 백엔드별 명령(herdr, Orca), 역할 카드 10개(head, planner, architect, designer, developer, frontend-developer, verifier, security, release, writer)와 공통 규칙(`roles/common.md`), 보고서 양식이 들어 있다. 실행 모드는 단독(파일을 바꾸지 않는 질의), 최소 팀(작업자 1 + verifier 1), 전체 팀(사용자 승인 뒤 진행)이고, 범위·스택·비용·설치·권한·삭제와 push는 어느 모드에서든 사용자 승인을 받는다. 코드는 작성한 AI와 다른 AI가 `verify-report` 스킬로 검증한다. 팀을 띄우기 전에 `check-role-skills.py --prereq`가 선수조건을 점검하고, 빠진 것이 있으면 팀을 띄우지 않고 설치 방법을 안내한다. `/agent-harness dashboard`는 팀원별 현황판(`dashboard.py`, 포트 7421, 이 컴퓨터에서만 열림)만 띄운다.
- **주의**: ① 비공개 저장소라 clone 권한이 없으면 설치가 멈춘다. ② 팀 모드는 herdr(도구 #11)나 Orca 터미널 안에서만 돌고(`HERDR_ENV=1` 또는 `ORCA_TERMINAL_HANDLE`), 둘 다 없으면 단독 모드만 쓸 수 있다. Orca 앱은 스킬 #44, herdr는 도구 #11이며 수동으로 설치한다. ③ 링크되는 폴더는 23개다. 하네스 자체 스킬 5개(`agent-harness`, `harness-start`, `verify-report`, `a11y-contrast-check`, `accessibility`)와 ECC(#5)에서 가져와 보관한 스킬 18개(`agent-security-hardening`, `angular-developer`, `architecture-decision-records`, `change-impact`, `contract-first`, `e2e-testing`, `frontend-a11y`, `frontend-patterns`, `make-interfaces-feel-better`, `mcp-dependency-review`, `nextjs-turbopack`, `nuxt4-patterns`, `react-native-patterns`, `react-patterns`, `react-performance`, `react-testing`, `vite-patterns`, `vue-patterns`)다. 보관본의 출처와 버전은 `agent-harness/ecc-vendor.lock.json`에 있고, ECC 플러그인은 필요 없다. ④ 역할 카드가 부르는 스킬이 따로 필요하다. 선수조건은 caveman(#11)과 karpathy-guidelines(#1), superpowers(#4), gstack(#2, Claude 전용)이며, 설치 뒤 작업 저장소에서 `python3 -I <스킬 폴더>/agent-harness/scripts/check-role-skills.py --prereq`가 `prereq: OK`를 내는지 확인한다. ⑤ 작업 저장소의 `.gitignore`에 `.harness/`를 넣는다(Head가 지시·보고 파일을 쓰는 곳). ⑥ 폴더 안의 `accessibility`와 보관한 ECC 스킬 18개는 ECC(#5) 스킬과 이름이 같다. Claude는 ECC 플러그인 스킬을 `ecc:<이름>`으로 따로 로드하므로 충돌이 없고, 다른 툴은 [skill-name-conflicts.md](skill-name-conflicts.md)의 결정을 따른다. ⑦ 저장소 루트의 `install.sh`는 이 저장소의 `install.sh`와 이름만 같은 개발용 스크립트(작업 트리를 `~/.claude/skills`와 `~/.gemini/antigravity/skills`에 링크)다. 둘을 같이 쓰면 충돌로 보고된다. ⑧ 토큰 절약 도구(RTK, Serena, Caveman, Context Mode, Headroom, Ponytail)는 Head가 설치 여부를 확인하고, 없으면 사용자에게 묻는다.
- **설치 방법**: `git clone https://github.com/trhezilnuk-git/agent-harness` 후 `docs/skills/*`를 스킬 디렉토리에 링크한다(전역/지역). 이 저장소는 clone의 `docs/skills/*` 폴더 23개를 각 이름으로 링크한다.

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역

---

# 도구

스킬이 아닌 도구·서비스·마켓플레이스·참고 자료(#1~30). 원본: [manifest-tool-origin.md](manifest-tool-origin.md)

## 1. claude-plugins-official
- **저장소**: https://github.com/anthropics/claude-plugins-official
- **공식 설명**: "Official, Anthropic-managed directory of high quality Claude Code Plugins." (Anthropic이 관리하는 Claude Code 플러그인 공식 디렉터리)
- **선택 이유**: 검토된 Claude Code 플러그인을 공식 목록에서 골라 설치하고 싶을 때. superpowers, mattpocock-skills, frontend-design, claude-code-setup이 이 마켓플레이스를 통한다. 목록 자체는 기본으로 들어 있어 따로 설치할 바이너리가 없다.
- **장점**: 검토를 거친 스킬과 MCP 플러그인을 한곳에서 골라 설치한다. 내부(`/plugins`)와 외부 파트너·커뮤니티(`/external_plugins`) 플러그인을 모두 담는다.
- **주의**: 공식 목록이라도 플러그인은 도구 권한을 요구한다. 설치 전 허용 범위와 업데이트 내용을 확인한다.
- **설치 방법**: 별도 설치 없이 Claude Code의 기본 마켓플레이스로 쓴다. `claude plugin install <이름>@claude-plugins-official` (superpowers, mattpocock-skills가 사용)

**설치 선택**
- [x] 미설치
- [ ] 설치

## 2. vercel-labs-skills
- **저장소**: https://github.com/vercel-labs/skills
- **공식 설명**: "The open agent skills tool - npx skills" (오픈 에이전트 스킬 도구)
- **선택 이유**: 같은 스킬을 Claude, Codex, Cursor 등 여러 에이전트에 한 명령으로 넣고 싶을 때. 이 카탈로그는 `npx skills add`를 실행하지 않고, README의 에이전트별 경로 표를 링크 위치의 근거로만 쓴다. 안에 든 `find-skills`는 스킬 #23이다.
- **장점**: Claude Code, Codex, Cursor 등 80여 에이전트에 스킬을 같은 명령으로 설치한다. `-a claude-code --copy`로 Claude에 실제 복사본을 두고, `-g`로 전역/생략으로 프로젝트에 설치한다.
- **주의**: 기본은 에이전트별 링크이므로, Claude를 원본으로 두려면 `--copy`를 쓴다. 에이전트별 설치 경로 표가 README에 있어 이 저장소의 링크 경로 근거로 쓴다. 이 저장소에 든 스킬 `find-skills`는 스킬 #23으로 따로 등록했다.
- **설치 방법**: 설치 없이 `npx -y skills@latest add <저장소> -a claude-code --copy -y [-g]`로 사용한다. (diagram-design, archify, emilkowalski-skills, agentmemory가 사용)

**설치 선택**
- [x] 미설치
- [ ] 설치

## 3. pr-agent
- **저장소**: https://github.com/The-PR-Agent/pr-agent
- **공식 설명**: "🚀 PR Agent: The Original Open-Source PR Reviewer. This project is not the Qodo free tier." (오리지널 오픈소스 PR 리뷰어, Qodo 무료 티어가 아님)
- **선택 이유**: 사람이 PR을 열기 전에, 설명·리뷰·개선 제안·질문을 댓글 명령으로 붙이고 싶을 때. GitHub, GitLab, Bitbucket, Azure DevOps, Gitea를 다루고 LLM API 키가 필요하다. Qodo 상용 리뷰 제품이 아니다.
- **장점**: PR을 자동으로 검토한다. PR 댓글 명령은 `/describe`(설명 생성), `/review`(리뷰), `/improve`(개선 제안), `/ask`(질의응답)이고, 이슈에서는 `/similar_issue`로 유사 이슈를 찾는다. GitHub, GitLab, Bitbucket, Azure DevOps, Gitea와 LiteLLM 경유 여러 모델을 지원한다.
- **주의**: Qodo의 상용 리뷰 제품이 아닌 커뮤니티 유지 레거시 프로젝트다. 릴리스 0.34.2부터 Docker 이미지는 `pragent/pr-agent` 네임스페이스로 배포된다. LLM API 키 설정이 필요하다.
- **설치 방법**: GitHub Action(권장, 저장소에 워크플로 추가: `uses: the-pr-agent/pr-agent@main`) 또는 CLI `pip install "pr-agent[github]"` 후 `pr-agent --pr_url <URL> review`

**설치 선택**
- [x] 미설치
- [ ] 설치

## 4. open-code-review
- **저장소**: https://github.com/alibaba/open-code-review
- **공식 설명**: "Secure, fast, efficient, battle-tested at Alibaba's scale. Hybrid architecture code review tool: deterministic pipelines + LLM Agent, precise line-level comments, built-in multi-language ruleset (NPE, thread-safety, XSS, SQL injection), OpenAI & Anthropic compatible." (결정적 파이프라인과 LLM 에이전트를 결합한 코드 리뷰 도구)
- **선택 이유**: 널 참조, 스레드 안전, XSS, SQL 인젝션처럼 규칙으로 잡을 수 있는 문제를 LLM 리뷰와 같은 줄 코멘트로 받고 싶을 때. README는 범용 에이전트보다 토큰을 약 1/9만 쓴다는 벤치마크를 제시한다. 코딩 에이전트 스킬 폴더는 없다.
- **장점**: 규칙 기반 검사와 모델 리뷰가 같은 줄에 코멘트를 남긴다. 범용 에이전트 대비 토큰을 약 1/9만 쓰면서 정밀도가 높다는 벤치마크를 제시한다.
- **주의**: 오탐이 있다. 소스와 비밀 키가 외부 모델로 나가는지 배포 설정을 먼저 확인한다. 리뷰 전에 LLM 설정이 필요하다(위임 모드 제외).
- **설치 방법**: `npm install -g @alibaba-group/open-code-review` → `ocr config provider`, `ocr config model` → `ocr review`

**설치 선택**
- [x] 미설치
- [ ] 설치

## 5. jev-ultrafast
- **저장소**: https://github.com/browser-use/jev-ultrafast
- **공식 설명**: "Fastest and cheapest web agent" (가장 빠르고 저렴한 웹 에이전트)
- **선택 이유**: 항공권 검색처럼 클릭·입력·스크롤만으로 끝나는 웹 작업을 작은 모델로 빨리 끝내고 싶을 때. 화면 요소를 번호 표로 바꿔 그 중 하나만 고르게 한다. 로그인·결제나 표 밖 화면은 범위 밖이다.
- **장점**: 페이지의 버튼·입력창을 번호 표로 만들고 작은 모델이 클릭·입력·스크롤 중 하나만 고르므로 모델 호출과 지연이 짧다. 예: 구글 항공권에서 취리히→런던 검색을 약 7초에 수행한다.
- **주의**: 지원 동작 밖의 화면은 멈춘다. 로그인과 결제는 서비스가 허용한 계정·환경에서만 자동화한다. Chrome 연결에 Browser Harness가 필요하다(`uv sync`로 설치).
- **설치 방법**: `git clone https://github.com/browser-use/jev-ultrafast.git` → `uv sync` → `uv run jev`

**설치 선택**
- [x] 미설치
- [ ] 설치

## 6. openship
- **저장소**: https://github.com/oblien/openship
- **공식 설명**: "Self-hosted deployment platform" (셀프 호스트 배포 플랫폼)
- **선택 이유**: 저장소만 지정하면 빌드, 배포, 라우팅, TLS까지 자기 서버에서 끝내고 싶을 때. 데스크톱, 웹 대시보드, CLI에서 같은 CI를 본다. 빌드 서버가 코드와 시크릿을 실행하므로 신뢰하지 않는 PR은 격리한다.
- **장점**: 저장소를 지정하면 빌드, 배포, 라우팅, TLS까지 처리한다. 데스크톱 앱, 웹 대시보드, CLI에서 CI/CD를 돌린다.
- **주의**: 빌드 서버가 저장소 코드와 시크릿을 실행한다. 신뢰하지 않는 PR은 격리된 러너에서만 돌린다. 먼저 Openship 자체를 어디서 실행할지(데스크톱 / 셀프 호스트 서버 / 클라우드) 정해야 한다.
- **설치 방법**: `curl -fsSL https://get.openship.io | sh` (또는 `npm i -g openship`, Node 22+) → `openship` (대화형 설정) 또는 `openship up` (백그라운드 서비스)

**설치 선택**
- [x] 미설치
- [ ] 설치

## 7. tester-army-e2e
- **저장소**: https://github.com/tester-army/e2e
- **공식 설명**: "Next generation e2e testing framework for web and mobile apps." (웹·모바일 앱용 차세대 E2E 테스트 프레임워크)
- **선택 이유**: 웹·모바일 화면 테스트를 자연어 목표로 쓰고, 한 번 성공한 클릭 순서는 화면이 바뀔 때까지 모델 없이 다시 돌려 비용을 줄이고 싶을 때. 웹은 Playwright, 모바일은 시뮬레이터·에뮬레이터다.
- **장점**: `agent.act`/`agent.assert`로 자연어 목표를 수행·검증하고, 성공한 동작은 화면이 바뀔 때까지 모델 호출 없이 재생해 비용이 들지 않는다. 웹은 Playwright(Chromium·Firefox·WebKit), 모바일은 시뮬레이터·에뮬레이터를 쓴다.
- **주의**: 화면이 바뀌면 재생이 깨진다. 결제와 개인정보 화면은 테스트 계정과 별도 환경에서만 돌린다. 프로젝트 단위로 초기화한다.
- **설치 방법**: 대상 프로젝트에서 `npx e2e init` (엔진 web/mobile과 모델 제공자를 대화형으로 선택)

**설치 선택**
- [x] 미설치
- [ ] 설치

## 8. rea
- **저장소**: https://github.com/morluto/rea (공식 출처는 이 저장소, https://rea.tools, npm `rea-agents`만 해당)
- **공식 설명**: "Reverse engineer anything with agents, from app behavior down to native binaries." (앱 동작부터 네이티브 바이너리까지 에이전트로 역공학)
- **선택 이유**: 권한이 있는 앱의 동작과 네이티브 바이너리를 한 작업으로 보고 싶을 때. Ghidra, Hopper, IDA와 에이전트를 MCP로 잇고, JavaScript/Electron 앱의 정적 분석도 한다. 분석 디렉터리를 고정한다.
- **장점**: Ghidra·Hopper·IDA 같은 디컴파일러와 코딩 에이전트를 MCP로 연결해 동작 파악과 바이너리 분석을 한 작업으로 맡긴다. JavaScript/Electron 앱의 정적 분석도 지원한다.
- **주의**: 분석 권한이 있는 대상만 연다. 디컴파일 결과와 셸을 함께 주면 분석 범위가 대상 밖으로 번질 수 있어 작업 디렉터리를 고정한다. 유사 이름의 미러·다운로드 저장소가 다수 있으니 공식 출처만 쓴다. Linux에서는 procps 호환 `ps`가 PATH에 필요하다.
- **설치 방법**: `npx rea-agents setup` (또는 `npm install --global rea-agents`)

> 권장 설치 위치: pmp 관련 저장소 (포털 코드 분석·갱신용).

**설치 선택**
- [x] 미설치
- [ ] 설치

## 9. system-design-notes
- **저장소**: https://github.com/liquidslr/system-design-notes
- **공식 설명**: "Notes of the book System Desgin Interview - An Insider's Guide" (『System Design Interview』 학습 노트)
- **선택 이유**: 면접이나 설계 논의 전에 스케일링, 추정, 레이트 리미터, 일관 해싱, KV 스토어를 챕터 노트로 짧게 복습하고 싶을 때. 설치되는 프로그램이 아니라 참고 문서다.
- **장점**: 스케일링, 추정, 레이트 리미터, 일관 해싱, KV 스토어 등 대규모 분산 시스템 설계 개념을 챕터별로 짧게 복습한다.
- **주의**: 요약 노트이고 작성 중이라 최신 서비스 수치와 다를 수 있다. 원서 범위를 넘는 전문 재배포는 피한다.
- **설치 방법**: 대상 프로젝트의 참조 문서 위치에 `git clone https://github.com/liquidslr/system-design-notes.git`

> 권장 설치 위치: `smcs_architecture` (설계용).

**설치 선택**
- [x] 미설치
- [ ] 설치

## 10. llm-wiki
- **저장소**: https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f (gist, 파일 `llm-wiki.md`)
- **공식 설명**: "A pattern for building personal knowledge bases using LLMs." (LLM으로 개인 지식베이스를 구축하는 패턴)
- **선택 이유**: 질문할 때마다 다시 검색하는 대신, 에이전트가 개인 지식을 위키로 쌓고 고치게 하고 싶을 때. 코드가 없는 아이디어 문서라 위키 구조는 사용자가 정한다.
- **장점**: RAG처럼 매 질문마다 재탐색하지 않고, 에이전트가 지식을 위키로 누적·유지하게 하는 아이디어 문서다. 에이전트에 그대로 붙여넣으면 세부 구현은 에이전트가 협의해 만든다.
- **주의**: 코드나 스킬이 아닌 아이디어 파일이라 그대로 설치되는 것이 없다. 위키 구조와 유지 규칙은 사용자가 에이전트와 정해야 한다.
- **설치 방법**: `curl -L https://gist.githubusercontent.com/karpathy/442a6bf555914893e9891c11519de94f/raw -o llm-wiki.md` 후 대상 프로젝트에 두고 에이전트에 전달한다.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 11. herdr
- **저장소**: https://github.com/herdrdev/herdr (문서: https://herdr.dev/docs/agent-skill/#install-it)
- **공식 설명**: "the runtime your coding agents live on" (코딩 에이전트가 실행되는 터미널 런타임)
- **선택 이유**: 코딩 에이전트를 터미널 pane에서 오래 돌리고, 노트북을 닫거나 SSH가 끊겨도 작업을 이어 가고 싶을 때. 같이 설치하는 스킬로 에이전트가 옆 pane의 서버, 테스트, 다른 에이전트를 보고 명령을 넣는다. 스킬은 Herdr pane 안에서만 동작한다.
- **장점**: 터미널을 워크스페이스·탭·pane으로 나누고 pane 안의 코딩 에이전트를 인식하는 터미널 멀티플렉서다. 백그라운드에서 돌아 노트북을 닫거나 연결이 끊겨도 에이전트가 계속 작업하고, 다른 기기에서 다시 붙을 수 있다. 함께 제공되는 agent skill(`skills/herdr/SKILL.md`)을 설치하면 에이전트가 `herdr` CLI로 워크스페이스·pane과 옆 에이전트를 조회하고, pane을 나눠 포커스를 뺏지 않고 명령을 실행하고, pane 출력·로그를 읽고, 서버·테스트·다른 에이전트가 끝나기를 기다리고, 옆 pane에 보조 에이전트를 띄울 수 있다.
- **주의**: 스킬은 Herdr가 관리하는 pane 안(`HERDR_ENV=1`)에서만 동작하며, 그 밖에서는 멈추고 pane 밖이라고 알린다. 사용자가 Herdr를 명시할 때만 쓰도록 설계됐다. skills CLI 기본값(링크 모드)으로 설치하면 원본이 `~/.agents/skills/herdr`에 생기고 `~/.claude/skills`가 그쪽을 가리키므로, Claude를 원본으로 두려면 `-a claude-code --copy`를 쓴다. 스킬이 저장소 루트에 있던 예전 버전을 설치했다면 `skills update` 대신 `add`를 한 번 더 실행한다. 도구 항목이라 `install.sh`는 설치·링크하지 않는다. Apache-2.0.
- **설치 방법**: 바이너리 `curl -fsSL https://herdr.dev/install.sh | sh` (macOS/Linux, Homebrew·Nix도 지원) → 스킬 `npx -y skills@latest add herdrdev/herdr --skill herdr -a claude-code --copy -y -g` (전역, `-g` 생략 시 지역). 설치된 바이너리와 버전이 맞는 스킬 원문은 `herdr --skill`로 출력할 수 있다. 사용은 `herdr` 실행 후 그 pane에서 `claude` 실행.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 12. paperclip
- **저장소**: https://github.com/paperclipai/paperclip (문서: https://docs.paperclip.ing, npm 패키지 `paperclipai`)
- **공식 설명**: "The open-source app everyone uses to manage agents at work" (업무용 AI 에이전트를 관리하는 오픈소스 앱)
- **선택 이유**: 여러 코딩 에이전트를 역할과 보고 체계로 묶고, 목표를 티켓으로 배정하며, 회사·에이전트·프로젝트별 토큰 비용을 보고 예산을 넘으면 멈추고 싶을 때. 계정 없이 로컬에서 켜 두는 서버 앱이다.
- **장점**: Node.js 서버와 React UI로 여러 AI 에이전트(Claude Code, Codex, Cursor 등 CLI 에이전트)를 한 회사의 직원처럼 조직도·역할·보고 체계로 묶고, 목표와 작업을 티켓으로 배정·추적한다. 대화와 작업 맥락이 재부팅 후에도 남고, 정기 작업(routines)을 일정대로 만든다. 회사·에이전트·프로젝트별 토큰·비용 추적과 예산 경고·중단, GitHub·Notion 등 커넥터와 MCP, 공유 스킬(Skill Studio), 조직·에이전트·스킬 내보내기/가져오기를 제공한다. 계정 없이 셀프 호스트로 쓴다.
- **주의**: 스킬이 아니라 상시 실행하는 서버 앱이라 스킬 디렉토리에 링크하지 않는다. Node.js 24.11+가 필요하다. 기본 실행은 로컬 루프백(trusted local) 모드이고, LAN 등으로 열려면 `--bind lan`처럼 인증 모드를 명시한다. 설정·데이터는 로컬에 남고, 서비스 등록·업데이트·제거는 설치 가이드(https://docs.paperclip.ing/reference/cli/installation/)를 따른다(시험용 `test-drive`는 서비스를 설치하지 않고 임시 폴더에서 돈다). 에이전트를 돌리려면 각 제공자 API 키가 필요하다. 저장소의 Claude 플러그인(`integrations/assistant-plugins/claude/paperclip`, 스킬 `delegate-work`·`follow-up-results`·`review-my-team`)은 실행 중인 Paperclip 서버의 MCP 주소로 빌드하는 **개발용 패키지**이고 마켓플레이스에 공개돼 있지 않다. 저장소의 `.agents/skills/`(79개)는 Paperclip 개발자용이다. 라이선스 MIT.
- **설치 방법**: `npx paperclipai@latest onboard --yes` (시험 실행만 할 때는 `ANTHROPIC_API_KEY=... npx paperclipai test-drive`)

**설치 선택**
- [x] 미설치
- [ ] 설치

## 13. rtk
- **저장소**: https://github.com/rtk-ai/rtk (Homebrew `rtk`, 문서 https://www.rtk-ai.app/guide. crates.io에 같은 이름의 다른 프로젝트가 있으므로 설치 후 `rtk gain`으로 확인)
- **공식 설명**: "CLI proxy that reduces LLM token consumption by 60-90% on common dev commands. Single Rust binary, zero dependencies" (자주 쓰는 개발 명령의 LLM 토큰 사용을 60~90% 줄이는 CLI 프록시. 의존성 없는 단일 Rust 바이너리)
- **선택 이유**: **[토큰: 읽는 양]** `git status`, `git diff`, 테스트, 빌드, `ls`, `grep` 출력이 대화에 그대로 들어가 입력 토큰이 늘 때. 훅이 Bash 명령을 `rtk` 버전으로 바꿔 테스트는 실패만, git은 요약만 남긴다. README는 60~90% 절감을 말하고, `rtk gain`으로 확인한다. Read·Grep 도구 호출에는 적용되지 않는다.
- **장점**: 에이전트가 실행한 셸 명령의 출력을 모델이 읽기 전에 거른다. `rtk init -g`가 Claude Code에 PreToolUse 훅을 넣어 `git status` 같은 명령을 `rtk git status`로 자동으로 바꾸므로 에이전트가 `rtk`를 따로 부를 필요가 없다. 노이즈 제거·묶기·자르기·중복 줄 접기로 `ls`/`tree`는 트리 요약, `git diff`/`git log`는 요약, `git push`는 확인 한 줄, `cargo test`/`npm test`/`pytest`/`go test`는 실패만 남긴다. git·gh·cargo·npm/pnpm·pytest·ruff·go·docker·kubectl·terraform 등 100여 개 명령을 다루고, 오버헤드는 10ms 미만이다. `rtk gain`(절감 통계·그래프), `rtk discover`(놓친 절감 찾기)로 효과를 확인한다. README는 출력을 한 번만 걸러 기록에 남기므로 프롬프트 캐시를 깨지 않는다고 설명한다. Codex·Gemini·Cursor·Cline·Antigravity용 설정도 `rtk init`으로 만든다.
- **주의**: **훅은 Bash 도구 호출에만 적용된다.** Claude의 내장 Read·Grep·Glob은 거치지 않으므로, 그 경우는 `rtk read`·`rtk grep`을 직접 쓴다. 절감률은 bash 출력 기준이라 전체 요금이 같은 비율로 줄지 않고, 토큰 수는 `bytes/4` 추정값이다. `rtk init -g`는 프록시(`rtk-proxy`, 별도 BUSL-1.1 바이너리) 설정과 재부팅 후 실행 방식(SessionStart 훅·백그라운드 서비스)을 묻는다. 원하지 않으면 거절한다. 기본 판 `rtk`는 Apache-2.0 + BUSL-1.1 엔진이고, Apache-2.0만 원하면 `rtk-oss`를 설치한다(둘은 함께 설치 불가). 텔레메트리는 기본 꺼짐. 다른 툴은 `rtk init -g --codex`, `--gemini`, `--agent cursor`처럼 툴마다 따로 실행한다(Cline은 프로젝트 단위 `.clinerules`). 도구 항목이라 `install.sh`는 설치하지 않는다. headroom·context-mode·caveman CLI와 출력 압축 기능이 겹친다.
- **설치 방법**: `brew install rtk` (또는 `curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh`) → `rtk gain`으로 패키지 확인 → `rtk init -g` (Claude Code) → Claude Code 재시작

**설치 선택**
- [x] 미설치
- [ ] 설치

## 14. headroom
- **저장소**: https://github.com/headroomlabs-ai/headroom (CLI는 PyPI `headroom-ai`에만 있다. npm `headroom-ai`는 TypeScript SDK이고 `headroom` 명령이 없다. 이름이 비슷한 `gglucass/headroom-desktop`은 별도 프로젝트)
- **공식 설명**: "Compress tool outputs, logs, files, and RAG chunks before they reach the LLM. 20% fewer tokens for coding agents, 60-95% fewer tokens for JSON, same answers. Library, proxy, MCP server." (도구 출력·로그·파일·RAG 조각을 LLM에 닿기 전에 압축한다. 코딩 에이전트 토큰 20%, JSON 60~95% 절감, 답은 같다. 라이브러리·프록시·MCP 서버)
- **선택 이유**: **[토큰: 읽는 양]** 도구 출력, 로그, JSON, 파일, RAG 조각, 대화 기록까지 모델로 가는 요청 전체를 로컬에서 줄이고 싶을 때. `headroom wrap claude`로 코드를 고치지 않고 적용한다. README는 JSON 60~95%, 코딩 에이전트 약 20% 절감을 말한다. 원문은 로컬에 두고 필요할 때 되찾는다.
- **장점**: 에이전트와 모델 제공자 사이의 로컬 프록시로 동작해 코드를 고치지 않고 요청 전체를 압축한다. 내용 유형을 감지해 압축기를 고른다: JSON은 SmartCrusher(오류 항목·이상값·처음/끝을 남김), 코드는 AST 기반 CodeCompressor, 글은 자체 모델 Kompress-v2. 새로 들어온 부분만 압축해 프롬프트 캐시를 유지하고, 원문은 로컬에 보관해 모델이 `headroom_retrieve`로 되찾는다(CCR). README 측정: 코드 검색 21%, 장애 디버깅 57%, 코드베이스 탐색 42%, 이슈 분류 30% 절감, 정확도 차이 없음. `headroom wrap claude` 한 줄로 적용하고 `headroom unwrap`으로 되돌리며, `headroom dashboard`·`headroom savings`로 절감량을 본다. 선택 기능: 답변을 짧게 하는 출력 조정(`HEADROOM_OUTPUT_SHAPER=1`, 기본 꺼짐), Claude·Codex·Gemini가 함께 쓰는 메모리, 실패한 세션을 분석해 `CLAUDE.local.md` 등에 교정 지시를 쓰는 `headroom learn`, MCP 서버(`headroom mcp install`).
- **주의**: 상시 실행하는 로컬 프록시(`headroom proxy --port 8787`)라 스킬 디렉토리에 링크하지 않는다. `headroom wrap`은 매번 그 명령으로 에이전트를 실행해야 하며, 기본으로 **serena(도구 #15)를 설치해 `~/.claude.json`에 그 프로젝트의 MCP 서버로 등록한다**(`--code-memory none`으로 끔, `--code-memory-scope user`면 모든 프로젝트). Headroom Labs로 익명 세션 요약(압축률·모델 ID·OS 등, 프롬프트·코드·경로 제외)을 보내는 업로드 비콘이 **기본으로 켜져 있으므로, 이 저장소의 설치 방법은 `HEADROOM_BEACON=off`로 끈다**(`headroom/telemetry/beacon.py` 기준: `DO_NOT_TRACK=1`, `HEADROOM_TELEMETRY=off`도 끈다). 환경 변수라 셸 프로필에 넣어야 터미널에서 실행하는 `headroom wrap`·`headroom proxy`가 물려받고, 셸 환경을 물려받지 않는 실행 방식(MCP 클라이언트가 띄우는 `headroom mcp serve`, 서비스로 등록한 프록시)에는 그 설정의 `env`에 따로 넣는다. 이미 떠 있는 프록시는 다시 시작해야 반영된다. 꺼졌는지는 `headroom telemetry`로 확인한다. 로컬 통계(`HEADROOM_TELEMETRY`)는 기본 꺼짐이며 밖으로 보내지 않는다. Python 3.10+가 필요하고, `[all]`은 HuggingFace 모델과 ONNX Runtime을 내려받는다(Intel Mac은 추가 설정 필요). 반복이 적은 글이나 짧은 대화는 거의 줄지 않는다. 저장소의 Claude 플러그인(`headroom@headroom-marketplace`)은 시작 훅만 담고 스킬이 없다. 저장소는 Apache-2.0이고 팀용 유료판(Enterprise) 안내가 있다. rtk·context-mode·caveman CLI와 기능이 겹친다.
- **설치 방법**: `echo 'export HEADROOM_BEACON=off' >> ~/.zshrc` 후 새 셸을 연다 → `uv tool install --python 3.13 "headroom-ai[all]"` → `headroom telemetry`로 비콘이 꺼졌는지(`HEADROOM_BEACON=off`) 확인 → `headroom doctor` → 사용할 때 `headroom wrap claude` (되돌리기 `headroom unwrap claude`)

**설치 선택**
- [x] 미설치
- [ ] 설치

## 15. serena
- **저장소**: https://github.com/oraios/serena (PyPI `serena-agent`, 문서 https://oraios.github.io/serena/)
- **공식 설명**: "A powerful MCP toolkit for coding, providing semantic retrieval and editing capabilities - the IDE for your agent" (의미 기반 코드 검색·편집을 제공하는 코딩용 MCP 도구 모음, 에이전트를 위한 IDE)
- **선택 이유**: **[코드 분석·토큰: 읽는 양]** 큰 저장소에서 파일 전체를 읽지 않고 함수·클래스만 찾아 고치고 싶을 때. 언어 서버 MCP로 심볼 찾기, 참조 찾기, 파일 개요, 이름 바꾸기, 심볼 본문 교체를 한다. 미리 만든 지식 그래프가 아니라 지금 코드를 실시간으로 본다.
- **장점**: 줄 번호나 문자열 검색 대신 심볼(함수·클래스·메서드) 단위로 코드를 찾고 고치는 MCP 도구를 준다. 찾기: 심볼 찾기, 파일 개요(심볼 목록), 참조하는 심볼 찾기, 선언·구현 찾기, 진단. 편집: 심볼 본문 교체, 심볼 앞·뒤 삽입, 안전 삭제, 심볼 이름 바꾸기. 파일 전체 대신 필요한 심볼만 읽으므로 큰 코드베이스에서 읽는 양과 편집 실수가 줄어든다. 기본 백엔드는 무료 언어 서버(LSP)로 40여 개 언어를 지원하고, 유료 JetBrains 플러그인을 쓰면 이동·인라인·타입 계층·디버깅까지 된다. 프로젝트 메모리 기능이 있다(끌 수 있음). headroom이 기본 동반 도구로 설치한다.
- **주의**: 스킬이 아니라 MCP 서버라 스킬 디렉토리에 링크하지 않는다. README는 **MCP·플러그인 마켓플레이스로 설치하지 말라**고 한다(오래된 설치 명령). `uv`가 필요하고 일부 언어는 언어 서버를 따로 설치해야 한다. Claude Code는 도구를 동적으로 불러와 serena 도구를 쓰지 않거나 긴 세션에서 잊는 일이 있어, 문서가 `.claude/settings.json`에 리마인더 훅을 넣도록 강하게 권한다(알파 기능, 스크립트는 자동 적용하지 않음). 시작이 느리면 `MCP_TIMEOUT=60000`을 설정한다. 파일 읽기·셸 같은 기본 도구는 하네스와 겹쳐 Claude Code 컨텍스트에서 기본으로 꺼진다. graphify·Understand-Anything은 미리 만든 그래프에 질의하고, serena는 언어 서버로 실시간 조회·편집하므로 역할이 다르다. 도구 항목이라 `install.sh`는 설치하지 않는다. 라이선스 GPL-3.0-or-later(SolidLSP는 MIT).
- **설치 방법**: `uv tool install -p 3.13 serena-agent` → `serena init` → `serena setup claude-code` (수동: 전역 `claude mcp add --scope user serena -- serena start-mcp-server --context claude-code --project-from-cwd`, 지역은 프로젝트 루트에서 `claude mcp add serena -- serena start-mcp-server --context claude-code --project "$(pwd)"`) → `/mcp`로 연결 확인

**설치 선택**
- [x] 미설치
- [ ] 설치

## 16. magnitude
- **저장소**: https://github.com/magnitudedev/magnitude
- **공식 설명**: "Open source inference engine that spreads models across your GPU, RAM, and SSD so they run on everyday Macs and PCs." (모델을 GPU·RAM·SSD에 나눠 올려 일반 Mac과 PC에서 돌리는 오픈소스 추론 엔진)
- **선택 이유**: 이미 가진 Mac·PC에서 큰 오픈 모델을 돌리고, 그 모델을 Pi·OpenCode·Hermes·Codex 같은 지금 쓰는 에이전트에 한 번에 붙이고 싶을 때. GPU에 안 들어가는 전문가 가중치를 RAM과 SSD로 나눠 쓴다. Apple Silicon, NVIDIA, AMD, Intel, CPU만 있는 기계도 README가 지원한다고 적는다.
- **장점**: README는 기계 전체에 모델을 펼치고, 칩에 맞춰 커널을 컴파일하고, 플래그 없이 기계를 스스로 맞춘다고 적는다. 여러 에이전트가 같이 쓸 때 KV 메모리와 공유 접두 캐시를 쓴다. 저장소 LICENSE는 Apache-2.0이다. 데스크톱 설치 파일과 CLI, Docker 안내가 있다.
- **주의**: 영상(https://youtube.com/shorts/kfX08f6gW7Y)은 로컬 엔진 순위 2위이고, Qwen4 공개 당일(2026-12-04) 지원이라고 말했다. 그 릴리스 일시는 이 등록에서 확인하지 않았다. README가 연결 대상으로 적은 이름은 Pi, OpenCode, Hermes, Codex이고, 영상이 Claude Code를 말했는지는 설명문에서 확인하지 못했다. 데스크톱 설치 파일과 `curl -fsSL https://magnitude.dev/install.sh | sh`는 이 저장소가 실행하지 않는다. 0.3.21·0.3.22는 앱 안 업데이트가 실패하므로 README는 설치 파일을 다시 받으라고 한다. shallow clone의 파일 목록에 `SKILL.md`는 없었다.
- **설치 방법**: 수동. macOS·Windows·Linux 설치 파일은 README의 magnitude.dev 링크. CLI만 필요하면 사용자가 `curl -fsSL https://magnitude.dev/install.sh | sh`를 직접 실행한다. Docker는 https://docs.magnitude.dev/installation/docker.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 17. basalt
- **저장소**: https://github.com/jesdga95/basalt
- **공식 설명**: "Basalt is a local inference engine for large language models."
- **선택 이유**: NVIDIA Blackwell GPU(리눅스·윈도우 x64, DGX Spark·RTX Spark의 내장 Blackwell 포함)에서 Qwen4-35B-A3B 같은 MoE를 돌리고, VRAM에 안 들어가는 전문가를 시스템 RAM에 두고 싶을 때. 서버는 OpenAI·Anthropic API를 말한다.
- **장점**: README가 든 모델은 Qwen3.8-Flash-Next, DeepSeek-V4.1-Flash, Qwen3.8-27B, Qwen4-35B-A3B, Qwen3.6-35B-A3B, Hy4-flash, Inkling 2 Mini, ERNIE-5.5-Flash, Gemma 4, GLM-5.3-Flash다. `basalt doctor`가 빠진 드라이버·GPU·cuBLAS·Python을 한 줄로 말한다. 릴리스 아카이브 또는 CMake 소스 빌드. 라이선스 MIT.
- **주의**: Blackwell(sm_120 또는 Spark의 sm_121)이 아니면 대상이 아니다. 드라이버는 R580 이상, CUDA 13, 미리 만든 리눅스 아카이브는 glibc 2.38이다. Ubuntu 22.04는 소스 빌드 또는 컨테이너다. README는 "the project Basalt forks"로 Strata를 적는다. 영상은 2026-12-06 0.7.0에 Qwen4가 들어갔다고 했으나, 그 태그 일시는 이 등록에서 확인하지 않았다. README는 Qwen4 NVFP4 팩 받는 법을 적는다. 이 저장소는 `uv` 다운로드와 서버 실행을 하지 않는다. 스킬 폴더는 루트 목록에 없었다.
- **설치 방법**: 수동. 릴리스 아카이브를 풀고 `uv sync` 하거나, clone 뒤 `cmake --workflow --preset release`. 모델·설정은 README의 `basalt_config.json` 예시를 따른다.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 18. strata
- **저장소**: https://github.com/Niko1221/Strata
- **공식 설명**: "Run powerful AI on your own computer. Chat, code and work with images, locally."
- **선택 이유**: 계정 없이 데스크톱이나 터미널에서 로컬 모델로 대화·코딩·이미지를 하고, 쓰는 코딩 도구에 붙이고 싶을 때. Qwen4-35B-A3B 팩은 12·24·32 GiB 그래픽 카드용 Compact·Balanced·Ultra가 있고, README는 모든 팩이 6 GiB 그래픽 카드 또는 16 GiB Mac에서 시작한다고 적는다.
- **장점**: Windows·Linux·Mac 데스크톱 설치 파일과 `strata launch` 터미널이 있다. 모델 안내는 ISTA-DASLab, Unsloth, Strata 팩을 권한다. 라이선스 MIT.
- **주의**: 영상은 "6GB VRAM 또는 16GB 애플 실리콘"이라고 말했고, README도 그 문장을 적는다. 더 큰 팩은 그 메모리에서 시작만 되고 빠르려면 메모리가 더 필요하다. `curl | sh` 설치와 데스크톱 설치 파일은 이 저장소가 실행하지 않는다. 루트 목록에 스킬 폴더는 없었다. 이름만 같은 다른 Strata 프로젝트와 구분한다.
- **설치 방법**: 수동. 릴리스의 데스크톱 설치 파일, 또는 사용자가 `curl -fsSL https://github.com/Niko1221/Strata/releases/latest/download/install.sh -o install.sh && sh install.sh`를 직접 실행한 뒤 `strata launch`.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 19. omlx
- **저장소**: https://github.com/jundot/omlx
- **공식 설명**: "LLM inference server with continuous batching & SSD caching for Apple Silicon — managed from the macOS menu bar."
- **선택 이유**: Apple Silicon Mac에서 메뉴 막대로 로컬 모델을 켜 두고, Claude Code처럼 OpenAI 호환 클라이언트를 `localhost:8000/v1`에 붙이고 싶을 때. 연속 배치와 RAM·SSD로 나눈 KV 캐시가 긴 코딩 세션에 맞다.
- **장점**: DMG, Homebrew, 소스(`make install`)가 있다. macOS 15+, Python 3.11–3.13, M1–M5. 텍스트·비전·OCR·임베딩·리랭커를 다룬다. 릴리스 0.8.5(2026-12-04)가 Qwen4 MoE(Qwen4-35B-A3B)를 추가했다고 적는다. 라이선스 Apache-2.0.
- **주의**: Apple Silicon이 아니면 대상이 아니다. GLM-5.2·MiniMax M3·Qwen3.5는 네이티브 커널이 없고 폴백이 훨씬 느리다고 README가 적는다. 커널은 전체 Xcode가 필요하고, DMG는 커널을 미리 넣어 둔다. Qwen4는 Trust Remote Code가 필요하다(토크나이저가 모델 저장소의 코드). 영상은 0.8.5가 Qwen4 공개 당일(2026-12-04) 지원이라고 말했다. 확인한 릴리스 일시도 2026-12-04다. 영상 게시일(2026-12-10)과 같은 날은 아니다. 이 저장소는 brew·서버를 실행하지 않는다. 루트에 스킬 폴더는 없었다.
- **설치 방법**: 수동. 릴리스 DMG를 Applications로 옮기거나 `brew tap jundot/omlx https://github.com/jundot/omlx && brew install jundot/omlx/omlx`. 그다음 `omlx start`.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 20. infisical
- **저장소**: https://github.com/Infisical/infisical
- **공식 설명**: "The open-source security infrastructure platform: Manage secrets, certificates, keys, privileged access, and AI agent access in one platform."
- **선택 이유**: 시크릿·인증서·권한 접근을 한곳에서 버전·회전·유출 방지와 함께 다루고 싶을 때. 에이전트에는 진짜 키를 주지 않고, Agent Vault 프록시가 네트워크 경계에서 자격 증명을 붙이게 하고 싶을 때. Claude Code, Codex, OpenCode와 직접 만든 에이전트에 쓴다.
- **장점**: README의 Agent Vault는 요청이 프록시를 지날 때 실제 자격 증명을 붙인다. Access Bundle로 호출할 서비스·호스트·인증을 묶고, Session은 시간 제한 권한이며, Session Log는 자기 Amazon S3에 암호화해 남긴다. 시크릿은 대시보드, GitHub·Vercel·AWS 동기화, 회전, 동적 시크릿, 쿠버네티스 오퍼레이터를 적는다. 루트 LICENSE는 `ee/` 밖을 MIT Expat으로 둔다.
- **주의**: 영상은 Agent Vault를 유료라고 말했다. README는 플랫폼 기능으로 적고, `ee/` 디렉터리는 Infisical 라이선스가 필요한 엔터프라이즈 기능이다. 유료·무료 경계의 가격표는 이 등록에서 확인하지 않았다. 예전 단독 저장소 `Infisical/agent-vault` README는 새 설치에 쓰지 말고 Infisical 쪽을 쓰라고 한다. `.agents/skills`에서 확인한 폴더는 `testing-secrets-ui`뿐이고 SKILL.md는 확인하지 못해 스킬로 링크하지 않는다. docker compose와 CLI 설치는 이 저장소가 실행하지 않는다. 텔레메트리 기본값은 이 쇼트와 README 앞부분에서 확인하지 못했다.
- **설치 방법**: 수동. 셀프 호스트는 README의 Self-Hosting과 `docker-compose.prod.yml`. Agent Vault는 https://infisical.com/docs/documentation/platform/agent-vault/overview 를 따른다. Cloud는 https://infisical.com.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 21. unsloth
- **저장소**: https://github.com/unslothai/unsloth
- **공식 설명**: README 소제목은 "Unsloth is the first desktop app to run and train models." (모델을 돌리고 학습시키는 데스크톱 앱)
- **선택 이유**: 오픈 모델을 자기 컴퓨터에서 돌리고, 파인튜닝한 뒤 Strata 같은 엔진이 받는 GGUF로 보내고 싶을 때. 노트북과 데스크톱 앱, Docker 이미지가 있다. 스킬 #35 unslop(화면의 AI 티를 걷어 내는 UI 스킬)과 이름이 비슷하지만 다른 프로젝트다.
- **장점**: Windows, macOS, Linux 데스크톱 설치 파일과 `pip install unsloth`, Docker 안내가 있다. README에 Qwen4 데스크톱 이미지가 있다. Strata README가 Unsloth GGUF를 모델 팩 선택지로 적는다. 루트 LICENSE는 Apache-2.0이다.
- **주의**: 영상 설명의 순위 밖 16위다. Qwen4 공개 당일 지원과 12/7·12/8 속도 개선은 이 등록에서 릴리스 노트로 확인하지 못했다. 저장소에 `COPYING`(GNU AGPL-3.0 전문)도 있다. 어느 파일이 AGPL인지는 이 등록에서 파일별로 가리지 못했다. `curl | sh`와 데스크톱 설치 파일은 실행하지 않는다. 루트 목록에 스킬 폴더는 없었다.
- **설치 방법**: 수동. 릴리스의 데스크톱 설치 파일, 또는 README의 `pip install unsloth`. `curl -fsSL https://unsloth.ai/install.sh | sh`는 사용자가 직접 실행한다.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 22. awesome-design-md
- **저장소**: https://github.com/VoltAgent/awesome-design-md (사이트 https://getdesign.md)
- **공식 설명**: "Curated collection of DESIGN.md analysis by developer focused websites." (개발자 대상 웹사이트의 DESIGN.md 분석을 모은 목록)
- **선택 이유**: 새 화면을 백지에서 꾸미기 전에, 알려진 사이트의 색·글꼴·간격·문장 톤을 DESIGN.md 한 장으로 에이전트에게 읽히고 싶을 때. 파일을 프로젝트에 두고 "이 문서처럼 페이지를 만들어"라고 하면 된다. 스킬 폴더가 없어 도구다.
- **장점**: README는 DESIGN.md를 프로젝트 루트에 두면 코딩 에이전트나 Google Stitch가 그 사이트의 시각 언어를 읽는다고 적는다. 배지는 DESIGN.md 134개다. 모음 저장소 LICENSE는 MIT(Copyright 2026 VoltAgent)다.
- **주의**: 영상(https://youtube.com/shorts/kfX08f6gW7Y) 5위다. 지난주 50개 추가와 그 커밋은 이 등록에서 확인하지 않았다. getdesign.md/license(Last updated: December 2, 2026)는 사이트에서 받은 DESIGN.md와 미리보기 HTML의 재배포, 공개 저장소 게시, 모음·템플릿 팩·데이터셋 포함, 학습 데이터 사용을 금지한다. 이 저장소는 그 파일을 clone해 링크하거나 이 저장소에 복사하지 않는다. 사용자는 MIT로 확인한 파일만 자기 프로젝트에 둔다. Pro 파일은 가져오지 않는다.
- **설치 방법**: 수동. 필요한 DESIGN.md 하나만 사용자가 자기 프로젝트에 복사한다. `install.sh`는 clone도 링크도 하지 않는다.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 23. argus
- **저장소**: https://github.com/Ray-lea/Argus (사이트 https://argustask.com)
- **공식 설명**: "现代 Windows 任务管理器 · A modern task manager for Windows, built with Rust and GPUI Kit." (Rust와 GPUI Kit로 만든 현대적인 Windows 작업 관리자)
- **선택 이유**: Windows PC가 느려진 원인 프로그램을 지난 기록에서 찾고 싶을 때. 자원 사용 기록을 기본 30일 보관해 어느 시점에 무엇이 가장 바빴는지 되짚는다. AI 클라이언트가 MCP로 Argus에 물어보는 기능도 있다. macOS·Linux에서는 쓸 수 없다.
- **장점**: README 자체 측정으로 콜드 스타트 739ms(기본 작업 관리자 2,970ms), 화면 전환·정렬 28~52ms(127~871ms)다. CPU 온도·디스크 건강, 파일 점유, 포트·연결, 자원 누수 힌트를 보여 준다. 기본 작업 관리자를 대체할 수 있고 화면은 14개 언어다. README는 사용 원격 측정과 자동 충돌 보고가 없다고 적는다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 2위다. **Windows 10 22H2(빌드 19045) 이상 전용**(x64·ARM64)이다. README는 중국어이고 영어 문서는 `docs-en/`에 있다. 라이선스는 AGPL-3.0-or-later다. CPU 온도는 커널 센서를 켜야 나온다. 이름이 같은 다른 저장소(divinelabio/Argus, release-argus/Argus 등)가 많으니 주소를 확인한다. `SKILL.md`는 없다.
- **설치 방법**: 수동(Windows에서만). https://github.com/Ray-lea/Argus/releases 에서 설치판 `Argus_<버전>_x64-setup.exe` 또는 무설치판 `Argus_<버전>_x64.exe`(ARM은 `arm64`)를 사용자가 직접 받는다.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 24. hermes-agent
- **저장소**: https://github.com/NousResearch/hermes-agent (사이트 https://hermesagent.com)
- **공식 설명**: "The agent that grows with you" (함께 자라는 에이전트)
- **선택 이유**: 대화와 작업을 기억하고, 끝낸 복잡한 작업을 스킬로 저장해 다음에 다시 쓰는 개인 AI 비서가 필요할 때. 노트북이나 서버에서 돌리고 Telegram·Discord·Slack·WhatsApp·Signal·CLI에서 이어서 대화한다.
- **장점**: 스킬을 스스로 만들고 쓰면서 고치는 학습 루프, 과거 대화 검색(FTS5), 내장 cron 예약 작업, 격리된 서브에이전트가 있다. 모델은 Nous Portal, OpenRouter, OpenAI, 자체 엔드포인트 등에서 고른다. 실행 위치는 로컬, Docker, SSH, Modal, Daytona, Vercel Sandbox다. 데스크톱·CLI·모바일이 있다. 라이선스는 MIT(LICENSE 원문 확인)다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 6위다. 저장소에 `SKILL.md`가 185개 있지만 Hermes가 쓰는 스킬이라 다른 툴에 링크하지 않는다. 그래서 스킬이 아니라 도구다. 모델 API 키나 구독이 필요하다. 설치 스크립트가 Python 3.14, Node.js, ripgrep, FFmpeg 등을 함께 받는다. 메신저에 연결하면 외부 메시지가 에이전트 입력이 되므로 권한 범위를 먼저 정한다. 이 저장소는 `curl | bash`를 실행하지 않는다.
- **설치 방법**: 수동. 데스크톱은 https://hermesagent.com/desktop 에서 받는다. CLI는 사용자가 `curl -fsSL https://hermesagent.com/install.sh | bash`(Windows는 `iex (irm https://hermesagent.com/install.ps1)`)를 직접 실행한 뒤 `hermes`로 시작한다.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 25. claude-code-best-practice
- **저장소**: https://github.com/shanraisshan/claude-code-best-practice
- **공식 설명**: "from vibe coding to agentic engineering - practice makes claude perfect" (바이브 코딩에서 에이전트 엔지니어링으로)
- **선택 이유**: Claude Code의 서브에이전트, 명령, 스킬, 훅, MCP, 설정을 언제 어떻게 쓰는지 기능별로 찾아보고 싶을 때. 설치하는 프로그램이 아니라 읽는 참고 자료다.
- **장점**: 기능마다 `best-practice/`(설명)와 `implementation/`(동작 예제)을 나눠 링크한다. README에 팁 84개, 개발 워크플로 비교, 스킬·에이전트 모음 목록이 있다. 라이선스는 MIT다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 7위다. 개인이 운영하는 저장소이며 Anthropic 공식 문서가 아니다. `SKILL.md` 9개(`weather-fetcher`, `time-skill`, `presentation/*` 등)는 저장소 시연용이라 링크하지 않는다. clone한 폴더에서 Claude Code를 열면 그 저장소의 `.claude/` 설정·훅과 `.mcp.json`이 적용될 수 있으니, 열기 전에 내용을 확인한다.
- **설치 방법**: 설치 없음. GitHub에서 읽는다. 예제를 돌려 보려면 사용자가 `git clone https://github.com/shanraisshan/claude-code-best-practice`를 직접 실행한다.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 26. openai-plugins
- **저장소**: https://github.com/openai/plugins
- **공식 설명**: "OpenAI Plugins" — README는 "a curated collection of Codex plugin examples"라고 적는다. (Codex 플러그인 예시 모음)
- **선택 이유**: Codex에 Figma, Notion, Linear 같은 서비스나 iOS·macOS·웹 앱 개발 절차를 플러그인으로 붙이고 싶을 때. Codex용 플러그인을 직접 만들 때 구조를 참고하기에도 좋다.
- **장점**: 기본 마켓플레이스 `.agents/plugins/marketplace.json`(이름 `openai-curated`)에 플러그인 65개가 있다(2026-12-22 확인). 이 PC의 Codex CLI에는 `openai-curated`가 이미 등록돼 있어 마켓플레이스를 추가할 필요가 없었다. 플러그인마다 `.codex-plugin/plugin.json`이 있고 스킬·MCP·앱 연결·훅을 함께 담을 수 있다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 8위다. **Codex 전용 형식**이라 Claude 플러그인으로 설치되지 않는다. `SKILL.md`가 571개라 모두 링크하면 Codex의 스킬 한도(`Exceeded skills context budget`)를 넘길 수 있다. 그래서 스킬 링크 대상이 아니라 마켓플레이스 도구로 둔다. 루트에 LICENSE 파일이 없으니 재배포 전에 플러그인별 라이선스를 확인한다. 외부 서비스 플러그인은 설치할 때 로그인을 요구할 수 있다.
- **설치 방법**: 수동. `codex plugin list`로 이름을 확인하고 필요한 것만 `codex plugin add <이름>@openai-curated`로 설치한다(예: `figma@openai-curated`). 명령 형식은 `codex plugin add --help`로 확인했고 설치는 실행하지 않았다.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 27. langbot
- **저장소**: https://github.com/langbot-app/LangBot (사이트 https://langbot.app)
- **공식 설명**: "AI agents that work in your chats" (채팅방 안에서 일하는 AI 에이전트)
- **선택 이유**: Slack, Discord, Telegram, LINE, WhatsApp 같은 채팅방에 AI 봇을 넣어 질문 답변, 고객 문의, 예약 알림을 맡기고 싶을 때. 웹 화면에서 워크플로·지식 베이스·모델을 설정한다.
- **장점**: OpenAI·Claude·Gemini·DeepSeek 등 클라우드 모델과 Ollama·LM Studio 로컬 모델을 쓰고, Dify·Coze·n8n·Langflow와 MCP 도구를 붙인다. 웹 관리 화면이 `http://localhost:5300`에 뜬다. 설치 없이 쓰는 LangBot Cloud도 있다. 라이선스는 Apache-2.0이다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 9위다. 상시 서버라서 PC를 끄면 봇도 멈춘다. 모델 API 키와 메신저 봇 토큰이 필요하고, 클라우드 모델을 고르면 채팅 내용이 그 제공자에게 전달된다. 데스크톱 앱은 베타다. `skills/skills/`의 스킬 9개는 LangBot 배포·개발용이라 링크하지 않는다. 이 저장소는 서버를 띄우지 않는다.
- **설치 방법**: 수동. Docker: `git clone https://github.com/langbot-app/LangBot && cd LangBot/docker && docker compose --profile default up -d` 후 `http://localhost:5300`. 또는 사용자가 `curl -fsSL https://langbot.app/install.sh | bash`를 직접 실행한다. 설치 없이 쓰려면 https://cloud.langbot.app.

**설치 선택**
- [x] 미설치
- [ ] 설치

## 28. playwright
- **저장소**: https://github.com/microsoft/playwright-mcp (플러그인 https://github.com/anthropics/claude-plugins-official/tree/main/external_plugins/playwright)
- **공식 설명**: "Browser automation and end-to-end testing MCP server by Microsoft." (Microsoft의 브라우저 자동화·E2E 테스트 MCP 서버)
- **선택 이유**: 에이전트가 브라우저를 열어 웹 정보를 찾고, 양식을 채우고, 화면을 찍고, 흐름을 테스트하게 하고 싶을 때.
- **장점**: Microsoft가 만든 Apache-2.0 MCP 서버다. 공식 마켓플레이스 플러그인이라 Claude는 한 줄로 설치한다. MCP를 지원하는 다른 툴에도 같은 서버를 등록할 수 있다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 "플레이라이트"다. 메일에 링크가 없어 공식 마켓플레이스의 같은 이름 플러그인으로 등록했다. 플러그인에 `SKILL.md`가 없고 MCP 서버만 있어 스킬이 아니라 도구로 둔다. 플러그인은 `npx @playwright/mcp@latest`를 실행하므로 버전이 고정되지 않는다. 웹 페이지의 글이 에이전트 입력이 되므로 로그인한 계정에서는 조심한다. 성능 추적·디버깅은 chrome-devtools-mcp(스킬 #40)가 맡는다.
- **설치 방법**: `claude plugin install playwright@claude-plugins-official`. 다른 툴은 `npx @playwright/mcp@<버전>`을 MCP 서버로 직접 등록한다.

**설치 선택**
- [x] 미설치
- [ ] 설치

---

## 29. security-guidance
- **저장소**: https://github.com/anthropics/claude-plugins-official/tree/main/plugins/security-guidance (마켓플레이스는 도구 #1)
- **공식 설명**: "Security review for Claude-generated code. Pattern-based warnings on edits, LLM-powered diff review on Stop, and an agentic commit reviewer that catches injection, XSS, SSRF, hardcoded secrets, and 25+ other vulnerability classes." (Claude가 쓴 코드의 보안 검토)
- **선택 이유**: Claude가 코드를 쓸 때마다 위험한 패턴, 취약점, 커밋에 섞인 비밀 키를 자동으로 검사하게 하고 싶을 때.
- **장점**: 세 단계로 본다. 편집할 때 약 37개 패턴을 정규식으로 경고하고, 턴이 끝나면 다른 모델 호출이 diff를 검토하고, 커밋할 때 관련 파일까지 읽어 흐름을 추적한다. 커밋의 키 검사는 내 컴퓨터에서만 한다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 "시큐리티 가이던스"다. 훅으로만 동작하고 `SKILL.md`가 없어 도구로 둔다. Claude Code 전용이다. 턴과 커밋마다 모델을 따로 호출하므로 사용량이 늘고, 기본 모델은 최신 Opus다. diff가 모델 API로 전송된다. `ENABLE_CODE_SECURITY_REVIEW=0`이면 모델 검토를 끄고 패턴 경고만 쓴다. Claude Code 2.1.144 이상과 Python 3.8 이상이 필요하다.
- **설치 방법**: `claude plugin install security-guidance@claude-plugins-official`

**설치 선택**
- [x] 미설치
- [ ] 설치

---

## 30. discord
- **저장소**: https://github.com/anthropics/claude-plugins-official/tree/main/external_plugins/discord (마켓플레이스는 도구 #1)
- **공식 설명**: "Discord channel for Claude Code — messaging bridge with built-in access control." (접근 제어가 있는 Claude Code용 Discord 메시지 연결)
- **선택 이유**: 밖에서 스마트폰의 Discord로 집에 있는 컴퓨터의 Claude Code에 일을 시키고 답을 받고 싶을 때.
- **장점**: Discord 봇에 온 메시지를 실행 중인 Claude Code 세션에 전달하고, 답장·반응·메시지 수정 도구를 준다. 페어링 코드와 허용 목록으로 말을 걸 수 있는 사람을 제한한다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 "디스코드"다. 스킬 `access`·`configure`가 있으나 Claude Code 채널 설정용이라 다른 툴에 링크하지 않고 도구로 둔다. Bun이 필요하다. Discord 개발자 포털에서 봇과 토큰을 사용자가 직접 만든다. 토큰은 `~/.claude/channels/discord/.env`에 저장된다. 외부 메시지가 에이전트 입력이 되므로 페어링 뒤 정책을 `allowlist`로 바꾼다. 컴퓨터가 켜져 있고 세션이 실행 중이어야 한다.
- **설치 방법**: `claude plugin install discord@claude-plugins-official` 후 사용자가 `/discord:configure <토큰>`을 실행하고 `claude --channels plugin:discord@claude-plugins-official`로 다시 시작해 `/discord:access pair <코드>`로 연결한다.

**설치 선택**
- [x] 미설치
- [ ] 설치
