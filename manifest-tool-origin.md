# Manifest Tool Origin

스킬이 아닌 도구·서비스·마켓플레이스·참고 자료(#1~30). 항목마다 저장소 경로, 공식 설명, 선택 이유, 설치 시 장점, 설치 시 주의사항, 설치 방법만 적는다. 스킬/플러그인은 [manifest-skill-origin.md](manifest-skill-origin.md), 설치 선택(설치/미설치)은 [manifest-setup.md](manifest-setup.md), 설치 원칙은 [AGENTS.md](AGENTS.md)를 따른다.

- **공식 설명**은 GitHub 저장소 소개 문구 원문이다(해석을 괄호로 덧붙임).
- **선택 이유**는 고를 때 판단할 수 있도록 "이럴 때 고른다"와 핵심 기능을 한두 문장으로 요약한 것이다(근거는 같은 항목의 장점·주의). 토큰 절감 항목은 앞에 `[토큰: 쓰는 양]`(답변·코드 출력을 줄임), `[토큰: 읽는 양]`(모델이 읽는 도구 출력·파일을 줄임)으로 표시한다.
- **설치 방법**은 각 저장소 README 기준이며 실제로 실행해 검증하지 않았다. 이 항목들은 에이전트 스킬 디렉토리에 링크하는 대상이 아니다.

---

## 1. claude-plugins-official
- **저장소**: https://github.com/anthropics/claude-plugins-official
- **공식 설명**: "Official, Anthropic-managed directory of high quality Claude Code Plugins." (Anthropic이 관리하는 Claude Code 플러그인 공식 디렉터리)
- **선택 이유**: 검토된 Claude Code 플러그인을 공식 목록에서 골라 설치하고 싶을 때. superpowers, mattpocock-skills, frontend-design, claude-code-setup이 이 마켓플레이스를 통한다. 목록 자체는 기본으로 들어 있어 따로 설치할 바이너리가 없다.
- **장점**: 검토를 거친 스킬과 MCP 플러그인을 한곳에서 골라 설치한다. 내부(`/plugins`)와 외부 파트너·커뮤니티(`/external_plugins`) 플러그인을 모두 담는다.
- **주의**: 공식 목록이라도 플러그인은 도구 권한을 요구한다. 설치 전 허용 범위와 업데이트 내용을 확인한다.
- **설치 방법**: 별도 설치 없이 Claude Code의 기본 마켓플레이스로 쓴다. `claude plugin install <이름>@claude-plugins-official` (superpowers, mattpocock-skills가 사용)

## 2. vercel-labs-skills
- **저장소**: https://github.com/vercel-labs/skills
- **공식 설명**: "The open agent skills tool - npx skills" (오픈 에이전트 스킬 도구)
- **선택 이유**: 같은 스킬을 Claude, Codex, Cursor 등 여러 에이전트에 한 명령으로 넣고 싶을 때. 이 카탈로그는 `npx skills add`를 실행하지 않고, README의 에이전트별 경로 표를 링크 위치의 근거로만 쓴다. 안에 든 `find-skills`는 스킬 #23이다.
- **장점**: Claude Code, Codex, Cursor 등 80여 에이전트에 스킬을 같은 명령으로 설치한다. `-a claude-code --copy`로 Claude에 실제 복사본을 두고, `-g`로 전역/생략으로 프로젝트에 설치한다.
- **주의**: 기본은 에이전트별 링크이므로, Claude를 원본으로 두려면 `--copy`를 쓴다. 에이전트별 설치 경로 표가 README에 있어 이 저장소의 링크 경로 근거로 쓴다. 이 저장소에 든 스킬 `find-skills`는 스킬 #23으로 따로 등록했다.
- **설치 방법**: 설치 없이 `npx -y skills@latest add <저장소> -a claude-code --copy -y [-g]`로 사용한다. (diagram-design, archify, emilkowalski-skills, agentmemory가 사용)

## 3. pr-agent
- **저장소**: https://github.com/The-PR-Agent/pr-agent
- **공식 설명**: "🚀 PR Agent: The Original Open-Source PR Reviewer. This project is not the Qodo free tier." (오리지널 오픈소스 PR 리뷰어, Qodo 무료 티어가 아님)
- **선택 이유**: 사람이 PR을 열기 전에, 설명·리뷰·개선 제안·질문을 댓글 명령으로 붙이고 싶을 때. GitHub, GitLab, Bitbucket, Azure DevOps, Gitea를 다루고 LLM API 키가 필요하다. Qodo 상용 리뷰 제품이 아니다.
- **장점**: PR을 자동으로 검토한다. PR 댓글 명령은 `/describe`(설명 생성), `/review`(리뷰), `/improve`(개선 제안), `/ask`(질의응답)이고, 이슈에서는 `/similar_issue`로 유사 이슈를 찾는다. GitHub, GitLab, Bitbucket, Azure DevOps, Gitea와 LiteLLM 경유 여러 모델을 지원한다.
- **주의**: Qodo의 상용 리뷰 제품이 아닌 커뮤니티 유지 레거시 프로젝트다. 릴리스 0.34.2부터 Docker 이미지는 `pragent/pr-agent` 네임스페이스로 배포된다. LLM API 키 설정이 필요하다.
- **설치 방법**: GitHub Action(권장, 저장소에 워크플로 추가: `uses: the-pr-agent/pr-agent@main`) 또는 CLI `pip install "pr-agent[github]"` 후 `pr-agent --pr_url <URL> review`

## 4. open-code-review
- **저장소**: https://github.com/alibaba/open-code-review
- **공식 설명**: "Secure, fast, efficient, battle-tested at Alibaba's scale. Hybrid architecture code review tool: deterministic pipelines + LLM Agent, precise line-level comments, built-in multi-language ruleset (NPE, thread-safety, XSS, SQL injection), OpenAI & Anthropic compatible." (결정적 파이프라인과 LLM 에이전트를 결합한 코드 리뷰 도구)
- **선택 이유**: 널 참조, 스레드 안전, XSS, SQL 인젝션처럼 규칙으로 잡을 수 있는 문제를 LLM 리뷰와 같은 줄 코멘트로 받고 싶을 때. README는 범용 에이전트보다 토큰을 약 1/9만 쓴다는 벤치마크를 제시한다. 코딩 에이전트 스킬 폴더는 없다.
- **장점**: 규칙 기반 검사와 모델 리뷰가 같은 줄에 코멘트를 남긴다. 범용 에이전트 대비 토큰을 약 1/9만 쓰면서 정밀도가 높다는 벤치마크를 제시한다.
- **주의**: 사용자가 준 요약은 "알리바바 사내에서 2년간 쓴 AI 코드 검사"다. 저장소 소개는 알리바바 규모에서 검증된 하이브리드 리뷰(결정적 파이프라인 + LLM, 줄 단위 코멘트)라고 적고, 사용 연한은 이 문장에서 확인하지 못했다. 오탐이 있다. 소스와 비밀 키가 외부 모델로 나가는지 배포 설정을 먼저 확인한다. 리뷰 전에 LLM 설정이 필요하다(위임 모드 제외). 스킬 폴더가 없어 도구로 둔다.
- **설치 방법**: `npm install -g @alibaba-group/open-code-review` → `ocr config provider`, `ocr config model` → `ocr review`

## 5. jev-ultrafast
- **저장소**: https://github.com/browser-use/jev-ultrafast
- **공식 설명**: "Fastest and cheapest web agent" (가장 빠르고 저렴한 웹 에이전트)
- **선택 이유**: 항공권 검색처럼 클릭·입력·스크롤만으로 끝나는 웹 작업을 작은 모델로 빨리 끝내고 싶을 때. 화면 요소를 번호 표로 바꿔 그 중 하나만 고르게 한다. 로그인·결제나 표 밖 화면은 범위 밖이다.
- **장점**: 페이지의 버튼·입력창을 번호 표로 만들고 작은 모델이 클릭·입력·스크롤 중 하나만 고르므로 모델 호출과 지연이 짧다. 예: 구글 항공권에서 취리히→런던 검색을 약 7초에 수행한다.
- **주의**: 지원 동작 밖의 화면은 멈춘다. 로그인과 결제는 서비스가 허용한 계정·환경에서만 자동화한다. Chrome 연결에 Browser Harness가 필요하다(`uv sync`로 설치).
- **설치 방법**: `git clone https://github.com/browser-use/jev-ultrafast.git` → `uv sync` → `uv run jev`

## 6. openship
- **저장소**: https://github.com/oblien/openship
- **공식 설명**: "Self-hosted deployment platform" (셀프 호스트 배포 플랫폼)
- **선택 이유**: 저장소만 지정하면 빌드, 배포, 라우팅, TLS까지 자기 서버에서 끝내고 싶을 때. 데스크톱, 웹 대시보드, CLI에서 같은 CI를 본다. 빌드 서버가 코드와 시크릿을 실행하므로 신뢰하지 않는 PR은 격리한다.
- **장점**: 저장소를 지정하면 빌드, 배포, 라우팅, TLS까지 처리한다. 데스크톱 앱, 웹 대시보드, CLI에서 CI/CD를 돌린다.
- **주의**: 빌드 서버가 저장소 코드와 시크릿을 실행한다. 신뢰하지 않는 PR은 격리된 러너에서만 돌린다. 먼저 Openship 자체를 어디서 실행할지(데스크톱 / 셀프 호스트 서버 / 클라우드) 정해야 한다.
- **설치 방법**: `curl -fsSL https://get.openship.io | sh` (또는 `npm i -g openship`, Node 22+) → `openship` (대화형 설정) 또는 `openship up` (백그라운드 서비스)

## 7. tester-army-e2e
- **저장소**: https://github.com/tester-army/e2e
- **공식 설명**: "Next generation e2e testing framework for web and mobile apps." (웹·모바일 앱용 차세대 E2E 테스트 프레임워크)
- **선택 이유**: 웹·모바일 화면 테스트를 자연어 목표로 쓰고, 한 번 성공한 클릭 순서는 화면이 바뀔 때까지 모델 없이 다시 돌려 비용을 줄이고 싶을 때. 웹은 Playwright, 모바일은 시뮬레이터·에뮬레이터다.
- **장점**: `agent.act`/`agent.assert`로 자연어 목표를 수행·검증하고, 성공한 동작은 화면이 바뀔 때까지 모델 호출 없이 재생해 비용이 들지 않는다. 웹은 Playwright(Chromium·Firefox·WebKit), 모바일은 시뮬레이터·에뮬레이터를 쓴다.
- **주의**: 화면이 바뀌면 재생이 깨진다. 결제와 개인정보 화면은 테스트 계정과 별도 환경에서만 돌린다. 프로젝트 단위로 초기화한다.
- **설치 방법**: 대상 프로젝트에서 `npx e2e init` (엔진 web/mobile과 모델 제공자를 대화형으로 선택)

## 8. rea
- **저장소**: https://github.com/morluto/rea (공식 출처는 이 저장소, https://rea.tools, npm `rea-agents`만 해당)
- **공식 설명**: "Reverse engineer anything with agents, from app behavior down to native binaries." (앱 동작부터 네이티브 바이너리까지 에이전트로 역공학)
- **선택 이유**: 권한이 있는 앱의 동작과 네이티브 바이너리를 한 작업으로 보고 싶을 때. Ghidra, Hopper, IDA와 에이전트를 MCP로 잇고, JavaScript/Electron 앱의 정적 분석도 한다. 분석 디렉터리를 고정한다.
- **장점**: Ghidra·Hopper·IDA 같은 디컴파일러와 코딩 에이전트를 MCP로 연결해 동작 파악과 바이너리 분석을 한 작업으로 맡긴다. JavaScript/Electron 앱의 정적 분석도 지원한다.
- **주의**: 분석 권한이 있는 대상만 연다. 디컴파일 결과와 셸을 함께 주면 분석 범위가 대상 밖으로 번질 수 있어 작업 디렉터리를 고정한다. 유사 이름의 미러·다운로드 저장소가 다수 있으니 공식 출처만 쓴다. Linux에서는 procps 호환 `ps`가 PATH에 필요하다.
- **설치 방법**: `npx rea-agents setup` (또는 `npm install --global rea-agents`)

## 9. system-design-notes
- **저장소**: https://github.com/liquidslr/system-design-notes
- **공식 설명**: "Notes of the book System Desgin Interview - An Insider's Guide" (『System Design Interview』 학습 노트)
- **선택 이유**: 면접이나 설계 논의 전에 스케일링, 추정, 레이트 리미터, 일관 해싱, KV 스토어를 챕터 노트로 짧게 복습하고 싶을 때. 설치되는 프로그램이 아니라 참고 문서다.
- **장점**: 스케일링, 추정, 레이트 리미터, 일관 해싱, KV 스토어 등 대규모 분산 시스템 설계 개념을 챕터별로 짧게 복습한다.
- **주의**: 요약 노트이고 작성 중이라 최신 서비스 수치와 다를 수 있다. 원서 범위를 넘는 전문 재배포는 피한다.
- **설치 방법**: 대상 프로젝트의 참조 문서 위치에 `git clone https://github.com/liquidslr/system-design-notes.git`

## 10. llm-wiki
- **저장소**: https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f (gist, 파일 `llm-wiki.md`)
- **공식 설명**: "A pattern for building personal knowledge bases using LLMs." (LLM으로 개인 지식베이스를 구축하는 패턴)
- **선택 이유**: 질문할 때마다 다시 검색하는 대신, 에이전트가 개인 지식을 위키로 쌓고 고치게 하고 싶을 때. 코드가 없는 아이디어 문서라 위키 구조는 사용자가 정한다.
- **장점**: RAG처럼 매 질문마다 재탐색하지 않고, 에이전트가 지식을 위키로 누적·유지하게 하는 아이디어 문서다. 에이전트에 그대로 붙여넣으면 세부 구현은 에이전트가 협의해 만든다.
- **주의**: 코드나 스킬이 아닌 아이디어 파일이라 그대로 설치되는 것이 없다. 위키 구조와 유지 규칙은 사용자가 에이전트와 정해야 한다.
- **설치 방법**: `curl -L https://gist.githubusercontent.com/karpathy/442a6bf555914893e9891c11519de94f/raw -o llm-wiki.md` 후 대상 프로젝트에 두고 에이전트에 전달한다.

## 11. herdr
- **저장소**: https://github.com/herdrdev/herdr (문서: https://herdr.dev/docs/agent-skill/#install-it)
- **공식 설명**: "the runtime your coding agents live on" (코딩 에이전트가 실행되는 터미널 런타임)
- **선택 이유**: 코딩 에이전트를 터미널 pane에서 오래 돌리고, 노트북을 닫거나 SSH가 끊겨도 작업을 이어 가고 싶을 때. 같이 설치하는 스킬로 에이전트가 옆 pane의 서버, 테스트, 다른 에이전트를 보고 명령을 넣는다. 스킬은 Herdr pane 안에서만 동작한다.
- **장점**: 터미널을 워크스페이스·탭·pane으로 나누고 pane 안의 코딩 에이전트를 인식하는 터미널 멀티플렉서다. 백그라운드에서 돌아 노트북을 닫거나 연결이 끊겨도 에이전트가 계속 작업하고, 다른 기기에서 다시 붙을 수 있다. 함께 제공되는 agent skill(`skills/herdr/SKILL.md`)을 설치하면 에이전트가 `herdr` CLI로 워크스페이스·pane과 옆 에이전트를 조회하고, pane을 나눠 포커스를 뺏지 않고 명령을 실행하고, pane 출력·로그를 읽고, 서버·테스트·다른 에이전트가 끝나기를 기다리고, 옆 pane에 보조 에이전트를 띄울 수 있다.
- **주의**: 스킬은 Herdr가 관리하는 pane 안(`HERDR_ENV=1`)에서만 동작하며, 그 밖에서는 멈추고 pane 밖이라고 알린다. 사용자가 Herdr를 명시할 때만 쓰도록 설계됐다. skills CLI 기본값(링크 모드)으로 설치하면 원본이 `~/.agents/skills/herdr`에 생기고 `~/.claude/skills`가 그쪽을 가리키므로, Claude를 원본으로 두려면 `-a claude-code --copy`를 쓴다. 스킬이 저장소 루트에 있던 예전 버전을 설치했다면 `skills update` 대신 `add`를 한 번 더 실행한다. 도구 항목이라 `install.sh`는 설치·링크하지 않는다. Apache-2.0.
- **설치 방법**: 바이너리 `curl -fsSL https://herdr.dev/install.sh | sh` (macOS/Linux, Homebrew·Nix도 지원) → 스킬 `npx -y skills@latest add herdrdev/herdr --skill herdr -a claude-code --copy -y -g` (전역, `-g` 생략 시 지역). 설치된 바이너리와 버전이 맞는 스킬 원문은 `herdr --skill`로 출력할 수 있다. 사용은 `herdr` 실행 후 그 pane에서 `claude` 실행.

## 12. paperclip
- **저장소**: https://github.com/paperclipai/paperclip (문서: https://docs.paperclip.ing, npm 패키지 `paperclipai`)
- **공식 설명**: "The open-source app everyone uses to manage agents at work" (업무용 AI 에이전트를 관리하는 오픈소스 앱)
- **선택 이유**: 여러 코딩 에이전트를 역할과 보고 체계로 묶고, 목표를 티켓으로 배정하며, 회사·에이전트·프로젝트별 토큰 비용을 보고 예산을 넘으면 멈추고 싶을 때. 계정 없이 로컬에서 켜 두는 서버 앱이다.
- **장점**: Node.js 서버와 React UI로 여러 AI 에이전트(Claude Code, Codex, Cursor 등 CLI 에이전트)를 한 회사의 직원처럼 조직도·역할·보고 체계로 묶고, 목표와 작업을 티켓으로 배정·추적한다. 대화와 작업 맥락이 재부팅 후에도 남고, 정기 작업(routines)을 일정대로 만든다. 회사·에이전트·프로젝트별 토큰·비용 추적과 예산 경고·중단, GitHub·Notion 등 커넥터와 MCP, 공유 스킬(Skill Studio), 조직·에이전트·스킬 내보내기/가져오기를 제공한다. 계정 없이 셀프 호스트로 쓴다.
- **주의**: 스킬이 아니라 상시 실행하는 서버 앱이라 스킬 디렉토리에 링크하지 않는다. Node.js 24.11+가 필요하다. 기본 실행은 로컬 루프백(trusted local) 모드이고, LAN 등으로 열려면 `--bind lan`처럼 인증 모드를 명시한다. 설정·데이터는 로컬에 남고, 서비스 등록·업데이트·제거는 설치 가이드(https://docs.paperclip.ing/reference/cli/installation/)를 따른다(시험용 `test-drive`는 서비스를 설치하지 않고 임시 폴더에서 돈다). 에이전트를 돌리려면 각 제공자 API 키가 필요하다. 저장소의 Claude 플러그인(`integrations/assistant-plugins/claude/paperclip`, 스킬 `delegate-work`·`follow-up-results`·`review-my-team`)은 실행 중인 Paperclip 서버의 MCP 주소로 빌드하는 **개발용 패키지**이고 마켓플레이스에 공개돼 있지 않다. 저장소의 `.agents/skills/`(79개)는 Paperclip 개발자용이다. 라이선스 MIT.
- **설치 방법**: `npx paperclipai@latest onboard --yes` (시험 실행만 할 때는 `ANTHROPIC_API_KEY=... npx paperclipai test-drive`)

## 13. rtk
- **저장소**: https://github.com/rtk-ai/rtk (Homebrew `rtk`, 문서 https://www.rtk-ai.app/guide. crates.io에 같은 이름의 다른 프로젝트가 있으므로 설치 후 `rtk gain`으로 확인)
- **공식 설명**: "CLI proxy that reduces LLM token consumption by 60-90% on common dev commands. Single Rust binary, zero dependencies" (자주 쓰는 개발 명령의 LLM 토큰 사용을 60~90% 줄이는 CLI 프록시. 의존성 없는 단일 Rust 바이너리)
- **선택 이유**: **[토큰: 읽는 양]** `git status`, `git diff`, 테스트, 빌드, `ls`, `grep` 출력이 대화에 그대로 들어가 입력 토큰이 늘 때. 훅이 Bash 명령을 `rtk` 버전으로 바꿔 테스트는 실패만, git은 요약만 남긴다. README는 60~90% 절감을 말하고, `rtk gain`으로 확인한다. Read·Grep 도구 호출에는 적용되지 않는다.
- **장점**: 에이전트가 실행한 셸 명령의 출력을 모델이 읽기 전에 거른다. `rtk init -g`가 Claude Code에 PreToolUse 훅을 넣어 `git status` 같은 명령을 `rtk git status`로 자동으로 바꾸므로 에이전트가 `rtk`를 따로 부를 필요가 없다. 노이즈 제거·묶기·자르기·중복 줄 접기로 `ls`/`tree`는 트리 요약, `git diff`/`git log`는 요약, `git push`는 확인 한 줄, `cargo test`/`npm test`/`pytest`/`go test`는 실패만 남긴다. git·gh·cargo·npm/pnpm·pytest·ruff·go·docker·kubectl·terraform 등 100여 개 명령을 다루고, 오버헤드는 10ms 미만이다. `rtk gain`(절감 통계·그래프), `rtk discover`(놓친 절감 찾기)로 효과를 확인한다. README는 출력을 한 번만 걸러 기록에 남기므로 프롬프트 캐시를 깨지 않는다고 설명한다. Codex·Gemini·Cursor·Cline·Antigravity용 설정도 `rtk init`으로 만든다.
- **주의**: **훅은 Bash 도구 호출에만 적용된다.** Claude의 내장 Read·Grep·Glob은 거치지 않으므로, 그 경우는 `rtk read`·`rtk grep`을 직접 쓴다. 절감률은 bash 출력 기준이라 전체 요금이 같은 비율로 줄지 않고, 토큰 수는 `bytes/4` 추정값이다. `rtk init -g`는 프록시(`rtk-proxy`, 별도 BUSL-1.1 바이너리) 설정과 재부팅 후 실행 방식(SessionStart 훅·백그라운드 서비스)을 묻는다. 원하지 않으면 거절한다. 기본 판 `rtk`는 Apache-2.0 + BUSL-1.1 엔진이고, Apache-2.0만 원하면 `rtk-oss`를 설치한다(둘은 함께 설치 불가). 텔레메트리는 기본 꺼짐. 다른 툴은 `rtk init -g --codex`, `--gemini`, `--agent cursor`처럼 툴마다 따로 실행한다(Cline은 프로젝트 단위 `.clinerules`). 도구 항목이라 `install.sh`는 설치하지 않는다. headroom·context-mode·caveman CLI와 출력 압축 기능이 겹친다.
- **설치 방법**: `brew install rtk` (또는 `curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh`) → `rtk gain`으로 패키지 확인 → `rtk init -g` (Claude Code) → Claude Code 재시작

## 14. headroom
- **저장소**: https://github.com/headroomlabs-ai/headroom (CLI는 PyPI `headroom-ai`에만 있다. npm `headroom-ai`는 TypeScript SDK이고 `headroom` 명령이 없다. 이름이 비슷한 `gglucass/headroom-desktop`은 별도 프로젝트)
- **공식 설명**: "Compress tool outputs, logs, files, and RAG chunks before they reach the LLM. 20% fewer tokens for coding agents, 60-95% fewer tokens for JSON, same answers. Library, proxy, MCP server." (도구 출력·로그·파일·RAG 조각을 LLM에 닿기 전에 압축한다. 코딩 에이전트 토큰 20%, JSON 60~95% 절감, 답은 같다. 라이브러리·프록시·MCP 서버)
- **선택 이유**: **[토큰: 읽는 양]** 도구 출력, 로그, JSON, 파일, RAG 조각, 대화 기록까지 모델로 가는 요청 전체를 로컬에서 줄이고 싶을 때. `headroom wrap claude`로 코드를 고치지 않고 적용한다. README는 JSON 60~95%, 코딩 에이전트 약 20% 절감을 말한다. 원문은 로컬에 두고 필요할 때 되찾는다.
- **장점**: 에이전트와 모델 제공자 사이의 로컬 프록시로 동작해 코드를 고치지 않고 요청 전체를 압축한다. 내용 유형을 감지해 압축기를 고른다: JSON은 SmartCrusher(오류 항목·이상값·처음/끝을 남김), 코드는 AST 기반 CodeCompressor, 글은 자체 모델 Kompress-v2. 새로 들어온 부분만 압축해 프롬프트 캐시를 유지하고, 원문은 로컬에 보관해 모델이 `headroom_retrieve`로 되찾는다(CCR). README 측정: 코드 검색 21%, 장애 디버깅 57%, 코드베이스 탐색 42%, 이슈 분류 30% 절감, 정확도 차이 없음. `headroom wrap claude` 한 줄로 적용하고 `headroom unwrap`으로 되돌리며, `headroom dashboard`·`headroom savings`로 절감량을 본다. 선택 기능: 답변을 짧게 하는 출력 조정(`HEADROOM_OUTPUT_SHAPER=1`, 기본 꺼짐), Claude·Codex·Gemini가 함께 쓰는 메모리, 실패한 세션을 분석해 `CLAUDE.local.md` 등에 교정 지시를 쓰는 `headroom learn`, MCP 서버(`headroom mcp install`).
- **주의**: 상시 실행하는 로컬 프록시(`headroom proxy --port 8787`)라 스킬 디렉토리에 링크하지 않는다. `headroom wrap`은 매번 그 명령으로 에이전트를 실행해야 하며, 기본으로 **serena(도구 #15)를 설치해 `~/.claude.json`에 그 프로젝트의 MCP 서버로 등록한다**(`--code-memory none`으로 끔, `--code-memory-scope user`면 모든 프로젝트). Headroom Labs로 익명 세션 요약(압축률·모델 ID·OS 등, 프롬프트·코드·경로 제외)을 보내는 업로드 비콘이 **기본으로 켜져 있으므로, 이 저장소의 설치 방법은 `HEADROOM_BEACON=off`로 끈다**(`headroom/telemetry/beacon.py` 기준: `DO_NOT_TRACK=1`, `HEADROOM_TELEMETRY=off`도 끈다). 환경 변수라 셸 프로필에 넣어야 터미널에서 실행하는 `headroom wrap`·`headroom proxy`가 물려받고, 셸 환경을 물려받지 않는 실행 방식(MCP 클라이언트가 띄우는 `headroom mcp serve`, 서비스로 등록한 프록시)에는 그 설정의 `env`에 따로 넣는다. 이미 떠 있는 프록시는 다시 시작해야 반영된다. 꺼졌는지는 `headroom telemetry`로 확인한다. 로컬 통계(`HEADROOM_TELEMETRY`)는 기본 꺼짐이며 밖으로 보내지 않는다. Python 3.10+가 필요하고, `[all]`은 HuggingFace 모델과 ONNX Runtime을 내려받는다(Intel Mac은 추가 설정 필요). 반복이 적은 글이나 짧은 대화는 거의 줄지 않는다. 저장소의 Claude 플러그인(`headroom@headroom-marketplace`)은 시작 훅만 담고 스킬이 없다. 저장소는 Apache-2.0이고 팀용 유료판(Enterprise) 안내가 있다. rtk·context-mode·caveman CLI와 기능이 겹친다.
- **설치 방법**: `echo 'export HEADROOM_BEACON=off' >> ~/.zshrc` 후 새 셸을 연다 → `uv tool install --python 3.13 "headroom-ai[all]"` → `headroom telemetry`로 비콘이 꺼졌는지(`HEADROOM_BEACON=off`) 확인 → `headroom doctor` → 사용할 때 `headroom wrap claude` (되돌리기 `headroom unwrap claude`)

## 15. serena
- **저장소**: https://github.com/oraios/serena (PyPI `serena-agent`, 문서 https://oraios.github.io/serena/)
- **공식 설명**: "A powerful MCP toolkit for coding, providing semantic retrieval and editing capabilities - the IDE for your agent" (의미 기반 코드 검색·편집을 제공하는 코딩용 MCP 도구 모음, 에이전트를 위한 IDE)
- **선택 이유**: **[코드 분석·토큰: 읽는 양]** 큰 저장소에서 파일 전체를 읽지 않고 함수·클래스만 찾아 고치고 싶을 때. 언어 서버 MCP로 심볼 찾기, 참조 찾기, 파일 개요, 이름 바꾸기, 심볼 본문 교체를 한다. 미리 만든 지식 그래프가 아니라 지금 코드를 실시간으로 본다.
- **장점**: 줄 번호나 문자열 검색 대신 심볼(함수·클래스·메서드) 단위로 코드를 찾고 고치는 MCP 도구를 준다. 찾기: 심볼 찾기, 파일 개요(심볼 목록), 참조하는 심볼 찾기, 선언·구현 찾기, 진단. 편집: 심볼 본문 교체, 심볼 앞·뒤 삽입, 안전 삭제, 심볼 이름 바꾸기. 파일 전체 대신 필요한 심볼만 읽으므로 큰 코드베이스에서 읽는 양과 편집 실수가 줄어든다. 기본 백엔드는 무료 언어 서버(LSP)로 40여 개 언어를 지원하고, 유료 JetBrains 플러그인을 쓰면 이동·인라인·타입 계층·디버깅까지 된다. 프로젝트 메모리 기능이 있다(끌 수 있음). headroom이 기본 동반 도구로 설치한다.
- **주의**: 스킬이 아니라 MCP 서버라 스킬 디렉토리에 링크하지 않는다. README는 **MCP·플러그인 마켓플레이스로 설치하지 말라**고 한다(오래된 설치 명령). `uv`가 필요하고 일부 언어는 언어 서버를 따로 설치해야 한다. Claude Code는 도구를 동적으로 불러와 serena 도구를 쓰지 않거나 긴 세션에서 잊는 일이 있어, 문서가 `.claude/settings.json`에 리마인더 훅을 넣도록 강하게 권한다(알파 기능, 스크립트는 자동 적용하지 않음). 시작이 느리면 `MCP_TIMEOUT=60000`을 설정한다. 파일 읽기·셸 같은 기본 도구는 하네스와 겹쳐 Claude Code 컨텍스트에서 기본으로 꺼진다. graphify·Understand-Anything은 미리 만든 그래프에 질의하고, serena는 언어 서버로 실시간 조회·편집하므로 역할이 다르다. 도구 항목이라 `install.sh`는 설치하지 않는다. 라이선스 GPL-3.0-or-later(SolidLSP는 MIT).
- **설치 방법**: `uv tool install -p 3.13 serena-agent` → `serena init` → `serena setup claude-code` (수동: 전역 `claude mcp add --scope user serena -- serena start-mcp-server --context claude-code --project-from-cwd`, 지역은 프로젝트 루트에서 `claude mcp add serena -- serena start-mcp-server --context claude-code --project "$(pwd)"`) → `/mcp`로 연결 확인

## 16. magnitude
- **저장소**: https://github.com/magnitudedev/magnitude
- **공식 설명**: "Open source inference engine that spreads models across your GPU, RAM, and SSD so they run on everyday Macs and PCs." (모델을 GPU·RAM·SSD에 나눠 올려 일반 Mac과 PC에서 돌리는 오픈소스 추론 엔진)
- **선택 이유**: 이미 가진 Mac·PC에서 큰 오픈 모델을 돌리고, 그 모델을 Pi·OpenCode·Hermes·Codex 같은 지금 쓰는 에이전트에 한 번에 붙이고 싶을 때. GPU에 안 들어가는 전문가 가중치를 RAM과 SSD로 나눠 쓴다. Apple Silicon, NVIDIA, AMD, Intel, CPU만 있는 기계도 README가 지원한다고 적는다.
- **장점**: README는 기계 전체에 모델을 펼치고, 칩에 맞춰 커널을 컴파일하고, 플래그 없이 기계를 스스로 맞춘다고 적는다. 여러 에이전트가 같이 쓸 때 KV 메모리와 공유 접두 캐시를 쓴다. 저장소 LICENSE는 Apache-2.0이다. 데스크톱 설치 파일과 CLI, Docker 안내가 있다.
- **주의**: 영상(https://youtube.com/shorts/kfX08f6gW7Y)은 로컬 엔진 순위 2위이고, Qwen4 공개 당일(2026-12-04) 지원이라고 말했다. 그 릴리스 일시는 이 등록에서 확인하지 않았다. README가 연결 대상으로 적은 이름은 Pi, OpenCode, Hermes, Codex이고, 영상이 Claude Code를 말했는지는 설명문에서 확인하지 못했다. 데스크톱 설치 파일과 `curl -fsSL https://magnitude.dev/install.sh | sh`는 이 저장소가 실행하지 않는다. 0.3.21·0.3.22는 앱 안 업데이트가 실패하므로 README는 설치 파일을 다시 받으라고 한다. shallow clone의 파일 목록에 `SKILL.md`는 없었다.
- **설치 방법**: 수동. macOS·Windows·Linux 설치 파일은 README의 magnitude.dev 링크. CLI만 필요하면 사용자가 `curl -fsSL https://magnitude.dev/install.sh | sh`를 직접 실행한다. Docker는 https://docs.magnitude.dev/installation/docker.

## 17. basalt
- **저장소**: https://github.com/jesdga95/basalt
- **공식 설명**: "Basalt is a local inference engine for large language models."
- **선택 이유**: NVIDIA Blackwell GPU(리눅스·윈도우 x64, DGX Spark·RTX Spark의 내장 Blackwell 포함)에서 Qwen4-35B-A3B 같은 MoE를 돌리고, VRAM에 안 들어가는 전문가를 시스템 RAM에 두고 싶을 때. 서버는 OpenAI·Anthropic API를 말한다.
- **장점**: README가 든 모델은 Qwen3.8-Flash-Next, DeepSeek-V4.1-Flash, Qwen3.8-27B, Qwen4-35B-A3B, Qwen3.6-35B-A3B, Hy4-flash, Inkling 2 Mini, ERNIE-5.5-Flash, Gemma 4, GLM-5.3-Flash다. `basalt doctor`가 빠진 드라이버·GPU·cuBLAS·Python을 한 줄로 말한다. 릴리스 아카이브 또는 CMake 소스 빌드. 라이선스 MIT.
- **주의**: Blackwell(sm_120 또는 Spark의 sm_121)이 아니면 대상이 아니다. 드라이버는 R580 이상, CUDA 13, 미리 만든 리눅스 아카이브는 glibc 2.38이다. Ubuntu 22.04는 소스 빌드 또는 컨테이너다. README는 "the project Basalt forks"로 Strata를 적는다. 영상은 2026-12-06 0.7.0에 Qwen4가 들어갔다고 했으나, 그 태그 일시는 이 등록에서 확인하지 않았다. README는 Qwen4 NVFP4 팩 받는 법을 적는다. 이 저장소는 `uv` 다운로드와 서버 실행을 하지 않는다. 스킬 폴더는 루트 목록에 없었다.
- **설치 방법**: 수동. 릴리스 아카이브를 풀고 `uv sync` 하거나, clone 뒤 `cmake --workflow --preset release`. 모델·설정은 README의 `basalt_config.json` 예시를 따른다.

## 18. strata
- **저장소**: https://github.com/Niko1221/Strata
- **공식 설명**: "Run powerful AI on your own computer. Chat, code and work with images, locally."
- **선택 이유**: 계정 없이 데스크톱이나 터미널에서 로컬 모델로 대화·코딩·이미지를 하고, 쓰는 코딩 도구에 붙이고 싶을 때. Qwen4-35B-A3B 팩은 12·24·32 GiB 그래픽 카드용 Compact·Balanced·Ultra가 있고, README는 모든 팩이 6 GiB 그래픽 카드 또는 16 GiB Mac에서 시작한다고 적는다.
- **장점**: Windows·Linux·Mac 데스크톱 설치 파일과 `strata launch` 터미널이 있다. 모델 안내는 ISTA-DASLab, Unsloth, Strata 팩을 권한다. 라이선스 MIT.
- **주의**: 영상은 "6GB VRAM 또는 16GB 애플 실리콘"이라고 말했고, README도 그 문장을 적는다. 더 큰 팩은 그 메모리에서 시작만 되고 빠르려면 메모리가 더 필요하다. `curl | sh` 설치와 데스크톱 설치 파일은 이 저장소가 실행하지 않는다. 루트 목록에 스킬 폴더는 없었다. 이름만 같은 다른 Strata 프로젝트와 구분한다.
- **설치 방법**: 수동. 릴리스의 데스크톱 설치 파일, 또는 사용자가 `curl -fsSL https://github.com/Niko1221/Strata/releases/latest/download/install.sh -o install.sh && sh install.sh`를 직접 실행한 뒤 `strata launch`.

## 19. omlx
- **저장소**: https://github.com/jundot/omlx
- **공식 설명**: "LLM inference server with continuous batching & SSD caching for Apple Silicon — managed from the macOS menu bar."
- **선택 이유**: Apple Silicon Mac에서 메뉴 막대로 로컬 모델을 켜 두고, Claude Code처럼 OpenAI 호환 클라이언트를 `localhost:8000/v1`에 붙이고 싶을 때. 연속 배치와 RAM·SSD로 나눈 KV 캐시가 긴 코딩 세션에 맞다.
- **장점**: DMG, Homebrew, 소스(`make install`)가 있다. macOS 15+, Python 3.11–3.13, M1–M5. 텍스트·비전·OCR·임베딩·리랭커를 다룬다. 릴리스 0.8.5(2026-12-04)가 Qwen4 MoE(Qwen4-35B-A3B)를 추가했다고 적는다. 라이선스 Apache-2.0.
- **주의**: Apple Silicon이 아니면 대상이 아니다. GLM-5.2·MiniMax M3·Qwen3.5는 네이티브 커널이 없고 폴백이 훨씬 느리다고 README가 적는다. 커널은 전체 Xcode가 필요하고, DMG는 커널을 미리 넣어 둔다. Qwen4는 Trust Remote Code가 필요하다(토크나이저가 모델 저장소의 코드). 영상은 0.8.5가 Qwen4 공개 당일(2026-12-04) 지원이라고 말했다. 확인한 릴리스 일시도 2026-12-04다. 영상 게시일(2026-12-10)과 같은 날은 아니다. 이 저장소는 brew·서버를 실행하지 않는다. 루트에 스킬 폴더는 없었다.
- **설치 방법**: 수동. 릴리스 DMG를 Applications로 옮기거나 `brew tap jundot/omlx https://github.com/jundot/omlx && brew install jundot/omlx/omlx`. 그다음 `omlx start`.

## 20. infisical
- **저장소**: https://github.com/Infisical/infisical
- **공식 설명**: "The open-source security infrastructure platform: Manage secrets, certificates, keys, privileged access, and AI agent access in one platform."
- **선택 이유**: 시크릿·인증서·권한 접근을 한곳에서 버전·회전·유출 방지와 함께 다루고 싶을 때. 에이전트에는 진짜 키를 주지 않고, Agent Vault 프록시가 네트워크 경계에서 자격 증명을 붙이게 하고 싶을 때. Claude Code, Codex, OpenCode와 직접 만든 에이전트에 쓴다.
- **장점**: README의 Agent Vault는 요청이 프록시를 지날 때 실제 자격 증명을 붙인다. Access Bundle로 호출할 서비스·호스트·인증을 묶고, Session은 시간 제한 권한이며, Session Log는 자기 Amazon S3에 암호화해 남긴다. 시크릿은 대시보드, GitHub·Vercel·AWS 동기화, 회전, 동적 시크릿, 쿠버네티스 오퍼레이터를 적는다. 루트 LICENSE는 `ee/` 밖을 MIT Expat으로 둔다.
- **주의**: 영상은 Agent Vault를 유료라고 말했다. README는 플랫폼 기능으로 적고, `ee/` 디렉터리는 Infisical 라이선스가 필요한 엔터프라이즈 기능이다. 유료·무료 경계의 가격표는 이 등록에서 확인하지 않았다. 예전 단독 저장소 `Infisical/agent-vault` README는 새 설치에 쓰지 말고 Infisical 쪽을 쓰라고 한다. `.agents/skills`에서 확인한 폴더는 `testing-secrets-ui`뿐이고 SKILL.md는 확인하지 못해 스킬로 링크하지 않는다. docker compose와 CLI 설치는 이 저장소가 실행하지 않는다. 텔레메트리 기본값은 이 쇼트와 README 앞부분에서 확인하지 못했다.
- **설치 방법**: 수동. 셀프 호스트는 README의 Self-Hosting과 `docker-compose.prod.yml`. Agent Vault는 https://infisical.com/docs/documentation/platform/agent-vault/overview 를 따른다. Cloud는 https://infisical.com.

## 21. unsloth
- **저장소**: https://github.com/unslothai/unsloth
- **공식 설명**: README 소제목은 "Unsloth is the first desktop app to run and train models." (모델을 돌리고 학습시키는 데스크톱 앱)
- **선택 이유**: 오픈 모델을 자기 컴퓨터에서 돌리고, 파인튜닝한 뒤 Strata 같은 엔진이 받는 GGUF로 보내고 싶을 때. 노트북과 데스크톱 앱, Docker 이미지가 있다. 스킬 #35 unslop(화면의 AI 티를 걷어 내는 UI 스킬)과 이름이 비슷하지만 다른 프로젝트다.
- **장점**: Windows, macOS, Linux 데스크톱 설치 파일과 `pip install unsloth`, Docker 안내가 있다. README에 Qwen4 데스크톱 이미지가 있다. Strata README가 Unsloth GGUF를 모델 팩 선택지로 적는다. 루트 LICENSE는 Apache-2.0이다.
- **주의**: 영상 설명의 순위 밖 16위다. Qwen4 공개 당일 지원과 12/7·12/8 속도 개선은 이 등록에서 릴리스 노트로 확인하지 못했다. 저장소에 `COPYING`(GNU AGPL-3.0 전문)도 있다. 어느 파일이 AGPL인지는 이 등록에서 파일별로 가리지 못했다. `curl | sh`와 데스크톱 설치 파일은 실행하지 않는다. 루트 목록에 스킬 폴더는 없었다.
- **설치 방법**: 수동. 릴리스의 데스크톱 설치 파일, 또는 README의 `pip install unsloth`. `curl -fsSL https://unsloth.ai/install.sh | sh`는 사용자가 직접 실행한다.

## 22. awesome-design-md
- **저장소**: https://github.com/VoltAgent/awesome-design-md (사이트 https://getdesign.md)
- **공식 설명**: "Curated collection of DESIGN.md analysis by developer focused websites." (개발자 대상 웹사이트의 DESIGN.md 분석을 모은 목록)
- **선택 이유**: 새 화면을 백지에서 꾸미기 전에, 알려진 사이트의 색·글꼴·간격·문장 톤을 DESIGN.md 한 장으로 에이전트에게 읽히고 싶을 때. 파일을 프로젝트에 두고 "이 문서처럼 페이지를 만들어"라고 하면 된다. 스킬 폴더가 없어 도구다.
- **장점**: README는 DESIGN.md를 프로젝트 루트에 두면 코딩 에이전트나 Google Stitch가 그 사이트의 시각 언어를 읽는다고 적는다. 배지는 DESIGN.md 134개다. 모음 저장소 LICENSE는 MIT(Copyright 2026 VoltAgent)다.
- **주의**: 영상(https://youtube.com/shorts/kfX08f6gW7Y) 5위다. 지난주 50개 추가와 그 커밋은 이 등록에서 확인하지 않았다. getdesign.md/license(Last updated: December 2, 2026)는 사이트에서 받은 DESIGN.md와 미리보기 HTML의 재배포, 공개 저장소 게시, 모음·템플릿 팩·데이터셋 포함, 학습 데이터 사용을 금지한다. 이 저장소는 그 파일을 clone해 링크하거나 이 저장소에 복사하지 않는다. 사용자는 MIT로 확인한 파일만 자기 프로젝트에 둔다. Pro 파일은 가져오지 않는다.
- **설치 방법**: 수동. 필요한 DESIGN.md 하나만 사용자가 자기 프로젝트에 복사한다. `install.sh`는 clone도 링크도 하지 않는다.

## 23. argus
- **저장소**: https://github.com/Ray-lea/Argus (사이트 https://argustask.com)
- **공식 설명**: "现代 Windows 任务管理器 · A modern task manager for Windows, built with Rust and GPUI Kit." (Rust와 GPUI Kit로 만든 현대적인 Windows 작업 관리자)
- **선택 이유**: Windows PC가 느려진 원인 프로그램을 지난 기록에서 찾고 싶을 때. 자원 사용 기록을 기본 30일 보관해 어느 시점에 무엇이 가장 바빴는지 되짚는다. AI 클라이언트가 MCP로 Argus에 물어보는 기능도 있다. macOS·Linux에서는 쓸 수 없다.
- **장점**: README 자체 측정으로 콜드 스타트 739ms(기본 작업 관리자 2,970ms), 화면 전환·정렬 28~52ms(127~871ms)다. CPU 온도·디스크 건강, 파일 점유, 포트·연결, 자원 누수 힌트를 보여 준다. 기본 작업 관리자를 대체할 수 있고 화면은 14개 언어다. README는 사용 원격 측정과 자동 충돌 보고가 없다고 적는다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 2위다. **Windows 10 22H2(빌드 19045) 이상 전용**(x64·ARM64)이다. README는 중국어이고 영어 문서는 `docs-en/`에 있다. 라이선스는 AGPL-3.0-or-later다. CPU 온도는 커널 센서를 켜야 나온다. 이름이 같은 다른 저장소(divinelabio/Argus, release-argus/Argus 등)가 많으니 주소를 확인한다. `SKILL.md`는 없다.
- **설치 방법**: 수동(Windows에서만). https://github.com/Ray-lea/Argus/releases 에서 설치판 `Argus_<버전>_x64-setup.exe` 또는 무설치판 `Argus_<버전>_x64.exe`(ARM은 `arm64`)를 사용자가 직접 받는다.

## 24. hermes-agent
- **저장소**: https://github.com/NousResearch/hermes-agent (사이트 https://hermesagent.com)
- **공식 설명**: "The agent that grows with you" (함께 자라는 에이전트)
- **선택 이유**: 대화와 작업을 기억하고, 끝낸 복잡한 작업을 스킬로 저장해 다음에 다시 쓰는 개인 AI 비서가 필요할 때. 노트북이나 서버에서 돌리고 Telegram·Discord·Slack·WhatsApp·Signal·CLI에서 이어서 대화한다.
- **장점**: 스킬을 스스로 만들고 쓰면서 고치는 학습 루프, 과거 대화 검색(FTS5), 내장 cron 예약 작업, 격리된 서브에이전트가 있다. 모델은 Nous Portal, OpenRouter, OpenAI, 자체 엔드포인트 등에서 고른다. 실행 위치는 로컬, Docker, SSH, Modal, Daytona, Vercel Sandbox다. 데스크톱·CLI·모바일이 있다. 라이선스는 MIT(LICENSE 원문 확인)다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 6위다. 저장소에 `SKILL.md`가 185개 있지만 Hermes가 쓰는 스킬이라 다른 툴에 링크하지 않는다. 그래서 스킬이 아니라 도구다. 모델 API 키나 구독이 필요하다. 설치 스크립트가 Python 3.14, Node.js, ripgrep, FFmpeg 등을 함께 받는다. 메신저에 연결하면 외부 메시지가 에이전트 입력이 되므로 권한 범위를 먼저 정한다. 이 저장소는 `curl | bash`를 실행하지 않는다.
- **설치 방법**: 수동. 데스크톱은 https://hermesagent.com/desktop 에서 받는다. CLI는 사용자가 `curl -fsSL https://hermesagent.com/install.sh | bash`(Windows는 `iex (irm https://hermesagent.com/install.ps1)`)를 직접 실행한 뒤 `hermes`로 시작한다.

## 25. claude-code-best-practice
- **저장소**: https://github.com/shanraisshan/claude-code-best-practice
- **공식 설명**: "from vibe coding to agentic engineering - practice makes claude perfect" (바이브 코딩에서 에이전트 엔지니어링으로)
- **선택 이유**: Claude Code의 서브에이전트, 명령, 스킬, 훅, MCP, 설정을 언제 어떻게 쓰는지 기능별로 찾아보고 싶을 때. 설치하는 프로그램이 아니라 읽는 참고 자료다.
- **장점**: 기능마다 `best-practice/`(설명)와 `implementation/`(동작 예제)을 나눠 링크한다. README에 팁 84개, 개발 워크플로 비교, 스킬·에이전트 모음 목록이 있다. 라이선스는 MIT다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 7위다. 개인이 운영하는 저장소이며 Anthropic 공식 문서가 아니다. `SKILL.md` 9개(`weather-fetcher`, `time-skill`, `presentation/*` 등)는 저장소 시연용이라 링크하지 않는다. clone한 폴더에서 Claude Code를 열면 그 저장소의 `.claude/` 설정·훅과 `.mcp.json`이 적용될 수 있으니, 열기 전에 내용을 확인한다.
- **설치 방법**: 설치 없음. GitHub에서 읽는다. 예제를 돌려 보려면 사용자가 `git clone https://github.com/shanraisshan/claude-code-best-practice`를 직접 실행한다.

## 26. openai-plugins
- **저장소**: https://github.com/openai/plugins
- **공식 설명**: "OpenAI Plugins" — README는 "a curated collection of Codex plugin examples"라고 적는다. (Codex 플러그인 예시 모음)
- **선택 이유**: Codex에 Figma, Notion, Linear 같은 서비스나 iOS·macOS·웹 앱 개발 절차를 플러그인으로 붙이고 싶을 때. Codex용 플러그인을 직접 만들 때 구조를 참고하기에도 좋다.
- **장점**: 기본 마켓플레이스 `.agents/plugins/marketplace.json`(이름 `openai-curated`)에 플러그인 65개가 있다(2026-12-22 확인). 이 PC의 Codex CLI에는 `openai-curated`가 이미 등록돼 있어 마켓플레이스를 추가할 필요가 없었다. 플러그인마다 `.codex-plugin/plugin.json`이 있고 스킬·MCP·앱 연결·훅을 함께 담을 수 있다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 8위다. **Codex 전용 형식**이라 Claude 플러그인으로 설치되지 않는다. `SKILL.md`가 571개라 모두 링크하면 Codex의 스킬 한도(`Exceeded skills context budget`)를 넘길 수 있다. 그래서 스킬 링크 대상이 아니라 마켓플레이스 도구로 둔다. 루트에 LICENSE 파일이 없으니 재배포 전에 플러그인별 라이선스를 확인한다. 외부 서비스 플러그인은 설치할 때 로그인을 요구할 수 있다.
- **설치 방법**: 수동. `codex plugin list`로 이름을 확인하고 필요한 것만 `codex plugin add <이름>@openai-curated`로 설치한다(예: `figma@openai-curated`). 명령 형식은 `codex plugin add --help`로 확인했고 설치는 실행하지 않았다.

## 27. langbot
- **저장소**: https://github.com/langbot-app/LangBot (사이트 https://langbot.app)
- **공식 설명**: "AI agents that work in your chats" (채팅방 안에서 일하는 AI 에이전트)
- **선택 이유**: Slack, Discord, Telegram, LINE, WhatsApp 같은 채팅방에 AI 봇을 넣어 질문 답변, 고객 문의, 예약 알림을 맡기고 싶을 때. 웹 화면에서 워크플로·지식 베이스·모델을 설정한다.
- **장점**: OpenAI·Claude·Gemini·DeepSeek 등 클라우드 모델과 Ollama·LM Studio 로컬 모델을 쓰고, Dify·Coze·n8n·Langflow와 MCP 도구를 붙인다. 웹 관리 화면이 `http://localhost:5300`에 뜬다. 설치 없이 쓰는 LangBot Cloud도 있다. 라이선스는 Apache-2.0이다.
- **주의**: 순위 목록(2026-12-22 사용자 제공) 9위다. 상시 서버라서 PC를 끄면 봇도 멈춘다. 모델 API 키와 메신저 봇 토큰이 필요하고, 클라우드 모델을 고르면 채팅 내용이 그 제공자에게 전달된다. 데스크톱 앱은 베타다. `skills/skills/`의 스킬 9개는 LangBot 배포·개발용이라 링크하지 않는다. 이 저장소는 서버를 띄우지 않는다.
- **설치 방법**: 수동. Docker: `git clone https://github.com/langbot-app/LangBot && cd LangBot/docker && docker compose --profile default up -d` 후 `http://localhost:5300`. 또는 사용자가 `curl -fsSL https://langbot.app/install.sh | bash`를 직접 실행한다. 설치 없이 쓰려면 https://cloud.langbot.app.

## 28. playwright
- **저장소**: https://github.com/microsoft/playwright-mcp (플러그인 https://github.com/anthropics/claude-plugins-official/tree/main/external_plugins/playwright)
- **공식 설명**: "Browser automation and end-to-end testing MCP server by Microsoft." (Microsoft의 브라우저 자동화·E2E 테스트 MCP 서버)
- **선택 이유**: 에이전트가 브라우저를 열어 웹 정보를 찾고, 양식을 채우고, 화면을 찍고, 흐름을 테스트하게 하고 싶을 때.
- **장점**: Microsoft가 만든 Apache-2.0 MCP 서버다. 공식 마켓플레이스 플러그인이라 Claude는 한 줄로 설치한다. MCP를 지원하는 다른 툴에도 같은 서버를 등록할 수 있다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 "플레이라이트"다. 메일에 링크가 없어 공식 마켓플레이스의 같은 이름 플러그인으로 등록했다. 플러그인에 `SKILL.md`가 없고 MCP 서버만 있어 스킬이 아니라 도구로 둔다. 플러그인은 `npx @playwright/mcp@latest`를 실행하므로 버전이 고정되지 않는다. 웹 페이지의 글이 에이전트 입력이 되므로 로그인한 계정에서는 조심한다. 성능 추적·디버깅은 chrome-devtools-mcp(스킬 #40)가 맡는다.
- **설치 방법**: `claude plugin install playwright@claude-plugins-official`. 다른 툴은 `npx @playwright/mcp@<버전>`을 MCP 서버로 직접 등록한다.

## 29. security-guidance
- **저장소**: https://github.com/anthropics/claude-plugins-official/tree/main/plugins/security-guidance (마켓플레이스는 도구 #1)
- **공식 설명**: "Security review for Claude-generated code. Pattern-based warnings on edits, LLM-powered diff review on Stop, and an agentic commit reviewer that catches injection, XSS, SSRF, hardcoded secrets, and 25+ other vulnerability classes." (Claude가 쓴 코드의 보안 검토)
- **선택 이유**: Claude가 코드를 쓸 때마다 위험한 패턴, 취약점, 커밋에 섞인 비밀 키를 자동으로 검사하게 하고 싶을 때.
- **장점**: 세 단계로 본다. 편집할 때 약 37개 패턴을 정규식으로 경고하고, 턴이 끝나면 다른 모델 호출이 diff를 검토하고, 커밋할 때 관련 파일까지 읽어 흐름을 추적한다. 커밋의 키 검사는 내 컴퓨터에서만 한다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 "시큐리티 가이던스"다. 훅으로만 동작하고 `SKILL.md`가 없어 도구로 둔다. Claude Code 전용이다. 턴과 커밋마다 모델을 따로 호출하므로 사용량이 늘고, 기본 모델은 최신 Opus다. diff가 모델 API로 전송된다. `ENABLE_CODE_SECURITY_REVIEW=0`이면 모델 검토를 끄고 패턴 경고만 쓴다. Claude Code 2.1.144 이상과 Python 3.8 이상이 필요하다.
- **설치 방법**: `claude plugin install security-guidance@claude-plugins-official`

## 30. discord
- **저장소**: https://github.com/anthropics/claude-plugins-official/tree/main/external_plugins/discord (마켓플레이스는 도구 #1)
- **공식 설명**: "Discord channel for Claude Code — messaging bridge with built-in access control." (접근 제어가 있는 Claude Code용 Discord 메시지 연결)
- **선택 이유**: 밖에서 스마트폰의 Discord로 집에 있는 컴퓨터의 Claude Code에 일을 시키고 답을 받고 싶을 때.
- **장점**: Discord 봇에 온 메시지를 실행 중인 Claude Code 세션에 전달하고, 답장·반응·메시지 수정 도구를 준다. 페어링 코드와 허용 목록으로 말을 걸 수 있는 사람을 제한한다.
- **주의**: 쇼츠 요약 메일(2026-12-22)의 "디스코드"다. 스킬 `access`·`configure`가 있으나 Claude Code 채널 설정용이라 다른 툴에 링크하지 않고 도구로 둔다. Bun이 필요하다. Discord 개발자 포털에서 봇과 토큰을 사용자가 직접 만든다. 토큰은 `~/.claude/channels/discord/.env`에 저장된다. 외부 메시지가 에이전트 입력이 되므로 페어링 뒤 정책을 `allowlist`로 바꾼다. 컴퓨터가 켜져 있고 세션이 실행 중이어야 한다.
- **설치 방법**: `claude plugin install discord@claude-plugins-official` 후 사용자가 `/discord:configure <토큰>`을 실행하고 `claude --channels plugin:discord@claude-plugins-official`로 다시 시작해 `/discord:access pair <코드>`로 연결한다.
